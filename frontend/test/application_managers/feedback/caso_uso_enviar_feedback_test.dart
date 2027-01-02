// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:feedback/feedback.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:frontend/application_managers/feedback/caso_uso_enviar_feedback.dart';
import 'package:frontend/main.dart';
import 'package:frontend/services/avaliacao_loja/armazenamento_avaliacao_loja.dart';
import 'package:frontend/services/avaliacao_loja/orquestrador_avaliacao_loja.dart';
import 'package:frontend/services/feedback/feedback_metadata_collector.dart';
import 'package:frontend/services/feedback/feedback_queue_service.dart';
import 'package:frontend/services/firebase/validador_app.dart';
import '../../fakes/firebase_app_check_fake.dart';
import '../../fakes/path_provider_platform_fake.dart';
import '../../fakes/telemetria_service_fake.dart';
import '../../fakes/workmanager_fake.dart';

void main() {
  group('SubmitFeedbackUseCase', () {
    late Directory diretorioTemp;
    late FeedbackMetadataCollector coletorMetadados;
    late FeedbackQueueService servicoFila;
    late TelemetriaServiceFake mockTelemetryService;
    late SubmitFeedbackUseCase useCase;
    String? cragIdSimulado;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      diretorioTemp = Directory.systemTemp.createTempSync(
        'caso_uso_feedback_test_',
      );
      cragIdSimulado = null;
      SubmitFeedbackUseCase.ultimoEnvioConcluido = false;
      SubmitFeedbackUseCase.isFeedbackOpen.value = false;
      AppCheckService.instance.limparCacheParaTestes();

      coletorMetadados = FeedbackMetadataCollector(
        getNavigationTreeOverride: () => 'Home',
        getUuidOverride: () => 'uuid-123',
        getAppInstanceIdOverride: () async => 'instancia-teste',
        getPackageInfoOverride: () async => PackageInfo(
          appName: 'Aresta Climb',
          packageName: 'com.arestaclimb.app',
          version: '1.0.0',
          buildNumber: '1',
        ),
        getConnectivityOverride: () async => [ConnectivityResult.wifi],
        getOSOverride: () => 'android',
        getCragIdOverride: () => cragIdSimulado,
        getDocsPathOverride: () async => diretorioTemp.path,
        getTempCachePathOverride: () async => diretorioTemp.path,
      );
      servicoFila = FeedbackQueueService(
        getSupportDirectoryOverride: () async => diretorioTemp,
        workmanager: WorkmanagerFake(),
      );
      mockTelemetryService = TelemetriaServiceFake();

      useCase = SubmitFeedbackUseCase(
        metadataCollector: coletorMetadados,
        queueService: servicoFila,
        telemetryService: mockTelemetryService,
        processarFilaImediatamente: () async => true,
      );
    });

    tearDown(() {
      AppCheckService.instance.limparCacheParaTestes();
      AppCheckService.instance.debugAppCheck = null;
      if (diretorioTemp.existsSync()) {
        diretorioTemp.deleteSync(recursive: true);
      }
    });

    testWidgets(
      'execute oculta o BetterFeedback, empacota na fila local e exibe SnackBar imediatamente sem consultar AppCheck na UI',
      (tester) async {
        final appCheckTravado = Completer<String?>();
        final appCheckFake = FirebaseAppCheckFake(
          aoObterToken: (_) => appCheckTravado.future,
        );
        AppCheckService.instance.debugAppCheck = appCheckFake;

        var disparoImediatoAcionado = false;
        final casoUso = SubmitFeedbackUseCase(
          metadataCollector: coletorMetadados,
          queueService: servicoFila,
          telemetryService: mockTelemetryService,
          processarFilaImediatamente: () async {
            disparoImediatoAcionado = true;
            return true;
          },
        );

        final fakeFeedback = UserFeedback(
          text: 'Relato de bug de teste',
          screenshot: Uint8List.fromList([1, 2, 3]),
          extra: {},
        );

        late BuildContext contextoTeste;

        await tester.pumpWidget(
          BetterFeedback(
            child: MaterialApp(
              home: Builder(
                builder: (context) {
                  contextoTeste = context;
                  return const Scaffold(body: Text('Tela Inicial'));
                },
              ),
            ),
          ),
        );

        BetterFeedback.of(contextoTeste).show((_) {});
        await tester.pumpAndSettle();
        final ctrl = BetterFeedback.of(contextoTeste);
        expect(ctrl.isVisible, isTrue);

        bool? envioConcluidoNoInstanteDoHide;
        void ouvinteHide() {
          if (!ctrl.isVisible) {
            envioConcluidoNoInstanteDoHide =
                SubmitFeedbackUseCase.ultimoEnvioConcluido;
          }
        }
        ctrl.addListener(ouvinteHide);
        addTearDown(() => ctrl.removeListener(ouvinteHide));

        await tester.runAsync(
          () => casoUso.execute(contextoTeste, fakeFeedback),
        );
        await tester.pumpAndSettle();

        expect(appCheckFake.totalChamadasGetToken, 0);
        expect(disparoImediatoAcionado, isTrue);
        expect(envioConcluidoNoInstanteDoHide, isTrue);
        expect(BetterFeedback.of(contextoTeste).isVisible, isFalse);
        expect(SubmitFeedbackUseCase.isFeedbackOpen.value, isFalse);
        expect(SubmitFeedbackUseCase.ultimoEnvioConcluido, isTrue);

        expect(mockTelemetryService.recordedEvents, contains('acao_feedback'));
        final params = mockTelemetryService.recordedParams['acao_feedback']!;
        expect(params['acao'], 'enviar_feedback');
        expect(params['tipo_feedback'], 'app');
        expect(params['qtd_caracteres'], 'Relato de bug de teste'.length);

        final arquivoJson = File(
          '${diretorioTemp.path}/feedback_queue/uuid-123.json',
        );
        expect(arquivoJson.existsSync(), isTrue);
        final conteudoFila =
            jsonDecode(arquivoJson.readAsStringSync()) as Map<String, dynamic>;
        expect(conteudoFila['description'], 'Relato de bug de teste');

        expect(find.byType(SnackBar), findsOneWidget);
        expect(find.textContaining('Feedback recebido!'), findsOneWidget);
      },
    );

    testWidgets(
      'execute propaga tipo_feedback: croqui dos extras para os metadados persistidos',
      (tester) async {
        cragIdSimulado = 'pedra-do-bau';

        final fakeFeedback = UserFeedback(
          text: 'Via com linha errada',
          screenshot: Uint8List.fromList([1, 2]),
          extra: {'tipo_feedback': 'croqui'},
        );

        late BuildContext contextoTeste;
        await tester.pumpWidget(
          BetterFeedback(
            child: MaterialApp(
              home: Builder(
                builder: (context) {
                  contextoTeste = context;
                  return const Scaffold(body: Text('Tela Croqui'));
                },
              ),
            ),
          ),
        );

        await tester.runAsync(
          () => useCase.execute(contextoTeste, fakeFeedback),
        );
        await tester.pumpAndSettle();

        final arquivoJson = File(
          '${diretorioTemp.path}/feedback_queue/uuid-123.json',
        );
        expect(arquivoJson.existsSync(), isTrue);
        final conteudoFila =
            jsonDecode(arquivoJson.readAsStringSync()) as Map<String, dynamic>;
        final metadadosSalvos =
            conteudoFila['metadata'] as Map<String, dynamic>;
        expect(metadadosSalvos['tipo_feedback'], 'croqui');
        expect(metadadosSalvos['croqui_id'], 'pedra-do-bau');

        expect(mockTelemetryService.recordedEvents, contains('acao_feedback'));
        final params = mockTelemetryService.recordedParams['acao_feedback']!;
        expect(params['acao'], 'enviar_feedback');
        expect(params['tipo_feedback'], 'croqui');
        expect(params['id_croqui'], 'pedra-do-bau');
        expect(params['tem_croqui'], 'true');
        expect(params['qtd_caracteres'], 'Via com linha errada'.length);
        expect(SubmitFeedbackUseCase.ultimoEnvioConcluido, isTrue);
      },
    );

    testWidgets(
      'execute conclui o envio usando o contexto ativo do navegador quando o contexto de origem foi desmontado',
      (tester) async {
        BuildContext? contextoModalDesmontado;

        await tester.pumpWidget(
          BetterFeedback(
            child: MaterialApp(
              navigatorKey: appNavigatorKey,
              home: Builder(
                builder: (context) {
                  return Scaffold(
                    body: ElevatedButton(
                      onPressed: () {
                        showModalBottomSheet<void>(
                          context: context,
                          builder: (modalContext) {
                            contextoModalDesmontado = modalContext;
                            return const SizedBox(height: 100);
                          },
                        );
                      },
                      child: const Text('Abrir Modal Temporário'),
                    ),
                  );
                },
              ),
            ),
          ),
        );

        await tester.tap(find.text('Abrir Modal Temporário'));
        await tester.pumpAndSettle();
        expect(contextoModalDesmontado, isNotNull);

        final contextoRaiz = appNavigatorKey.currentContext!;
        BetterFeedback.of(contextoRaiz).show((_) {});
        Navigator.of(contextoModalDesmontado!).pop();
        await tester.pumpAndSettle();

        expect(contextoModalDesmontado!.mounted, isFalse);
        expect(BetterFeedback.of(contextoRaiz).isVisible, isTrue);

        final fakeFeedback = UserFeedback(
          text: 'Feedback após fechar modal',
          screenshot: Uint8List.fromList([7, 8, 9]),
          extra: {'tipo_feedback': 'app'},
        );

        await tester.runAsync(
          () => useCase.execute(contextoModalDesmontado!, fakeFeedback),
        );
        await tester.pumpAndSettle();

        expect(BetterFeedback.of(contextoRaiz).isVisible, isFalse);
        expect(SubmitFeedbackUseCase.ultimoEnvioConcluido, isTrue);
        final arquivoJson = File(
          '${diretorioTemp.path}/feedback_queue/uuid-123.json',
        );
        expect(arquivoJson.existsSync(), isTrue);
        expect(find.textContaining('Feedback recebido!'), findsOneWidget);

        final instanciaPadrao = SubmitFeedbackUseCase();
        expect(instanciaPadrao, isA<SubmitFeedbackUseCase>());
      },
    );

    testWidgets(
      'sem callback customizado, execute exibe SnackBar imediato mesmo com despacho lento e aciona FeedbackOrchestrator em foreground',
      (tester) async {
        PathProviderPlatform.instance = PathProviderPlatformFake(
          diretorioTemp.path,
          caminhoDocumentos: '${diretorioTemp.path}/docs',
          caminhoTemporario: '${diretorioTemp.path}/temp',
        );
        final appCheckFake = FirebaseAppCheckFake(tokenParaRetornar: null);
        AppCheckService.instance.debugAppCheck = appCheckFake;

        final useCasePadrao = SubmitFeedbackUseCase(
          metadataCollector: coletorMetadados,
          queueService: servicoFila,
          telemetryService: mockTelemetryService,
        );

        late BuildContext contextoTeste;
        await tester.pumpWidget(
          BetterFeedback(
            child: MaterialApp(
              home: Builder(
                builder: (context) {
                  contextoTeste = context;
                  return const Scaffold(body: Text('Tela Envio Padrao'));
                },
              ),
            ),
          ),
        );

        await tester.runAsync(() async {
          await useCasePadrao.execute(
            contextoTeste,
            UserFeedback(
              text: 'Envio imediato padrão',
              screenshot: Uint8List.fromList([1, 2, 3]),
              extra: {'tipo_feedback': 'app'},
            ),
          );
          final arquivo = File(
            '${diretorioTemp.path}/feedback_queue/uuid-123.json',
          );
          final prazo = DateTime.now().add(const Duration(seconds: 3));
          while (arquivo.existsSync() && DateTime.now().isBefore(prazo)) {
            await Future<void>.delayed(const Duration(milliseconds: 10));
          }
        });
        await tester.pumpAndSettle();

        expect(
          File('${diretorioTemp.path}/feedback_queue/uuid-123.json').existsSync(),
          isFalse,
        );
        expect(find.textContaining('Feedback recebido!'), findsOneWidget);
      },
    );

    testWidgets(
      'em modo release quando SharedPreferences marca ultima falha de atestação, bloqueia na hora sem esperar RPC, exibe SnackBar vermelho e dispara re-verificação em background',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          AppCheckService.chaveUltimaFalhaAtestacao: true,
        });
        AppCheckService.instance.limparCacheParaTestes();

        final completerReverificacao = Completer<String?>();
        final appCheckFake = FirebaseAppCheckFake(
          aoObterToken: (_) => completerReverificacao.future,
        );
        AppCheckService.instance.debugAppCheck = appCheckFake;

        var disparoFilaAcionado = false;
        final useCaseRelease = SubmitFeedbackUseCase(
          metadataCollector: coletorMetadados,
          queueService: servicoFila,
          telemetryService: mockTelemetryService,
          emModoReleaseOverride: true,
          processarFilaImediatamente: () async {
            disparoFilaAcionado = true;
            return true;
          },
        );

        late BuildContext contextoTeste;
        await tester.pumpWidget(
          BetterFeedback(
            child: MaterialApp(
              home: Builder(
                builder: (context) {
                  contextoTeste = context;
                  return const Scaffold(body: Text('Tela Bloqueio Local'));
                },
              ),
            ),
          ),
        );

        // Conclui instantaneamente MESMO com completerReverificacao ainda pendente (zero RPC bloqueando a UI!)
        await tester.runAsync(
          () => useCaseRelease.execute(
            contextoTeste,
            UserFeedback(
              text: 'Tentativa em aparelho desbloqueado',
              screenshot: Uint8List.fromList([1, 2, 3]),
              extra: {'tipo_feedback': 'app'},
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(disparoFilaAcionado, isFalse);
        expect(
          Directory('${diretorioTemp.path}/feedback_queue').existsSync(),
          isFalse,
        );
        expect(
          find.textContaining('Verificação automática indisponível'),
          findsOneWidget,
        );
        expect(
          mockTelemetryService.recordedParams['acao_feedback']!['acao'],
          'bloqueado_atestacao',
        );
        // Re-verificação silenciosa foi disparada em segundo plano
        expect(appCheckFake.totalChamadasGetToken, 1);

        // Se a re-verificação em background voltar a funcionar, limpa o bit e próximo envio funciona normalmente!
        await tester.runAsync(() async {
          completerReverificacao.complete('jwt-corrigido');
          await Future<void>.delayed(Duration.zero);
        });
        expect(AppCheckService.instance.ultimaExecucaoFalhou, isFalse);
      },
    );

    testWidgets(
      'execute registra atrito no OrquestradorAvaliacaoLoja tanto no envio comum quanto no bloqueio por atestação',
      (tester) async {
        final agoraUtc = DateTime.utc(2026, 12, 20, 15, 0);
        final armazenamento = ArmazenamentoAvaliacaoLoja(
          relogioLocal: () => agoraUtc.toLocal(),
        );
        final orq = OrquestradorAvaliacaoLoja(
          armazenamento: armazenamento,
          relogioLocal: () => agoraUtc.toLocal(),
          relogioUtc: () => agoraUtc,
        );

        final casoUsoComOrq = SubmitFeedbackUseCase(
          metadataCollector: coletorMetadados,
          queueService: servicoFila,
          telemetryService: mockTelemetryService,
          orquestradorAvaliacao: orq,
          processarFilaImediatamente: () async => true,
        );

        late BuildContext contextoTeste;
        await tester.pumpWidget(
          BetterFeedback(
            child: MaterialApp(
              home: Builder(
                builder: (context) {
                  contextoTeste = context;
                  return const Scaffold(body: Text('Tela Atrito Feedback'));
                },
              ),
            ),
          ),
        );

        await tester.runAsync(
          () => casoUsoComOrq.execute(
            contextoTeste,
            UserFeedback(
              text: 'Encontrei erro no mapa',
              screenshot: Uint8List.fromList([1, 2]),
              extra: {'tipo_feedback': 'app'},
            ),
          ),
        );
        await tester.pumpAndSettle();

        final estado = await armazenamento.carregarEstado();
        expect(estado.ultimoAtritoMs, agoraUtc.millisecondsSinceEpoch);

        // Também registra atrito quando bloqueado por falha de atestação em release
        SharedPreferences.setMockInitialValues({
          AppCheckService.chaveUltimaFalhaAtestacao: true,
        });
        AppCheckService.instance.limparCacheParaTestes();
        AppCheckService.instance.debugAppCheck = FirebaseAppCheckFake(
          tokenParaRetornar: null,
        );
        final agora2Utc = DateTime.utc(2026, 12, 21, 12, 0);
        final orq2 = OrquestradorAvaliacaoLoja(
          armazenamento: ArmazenamentoAvaliacaoLoja(
            relogioLocal: () => agora2Utc.toLocal(),
          ),
          relogioLocal: () => agora2Utc.toLocal(),
          relogioUtc: () => agora2Utc,
        );
        final casoUsoRelease = SubmitFeedbackUseCase(
          metadataCollector: coletorMetadados,
          queueService: servicoFila,
          telemetryService: mockTelemetryService,
          orquestradorAvaliacao: orq2,
          emModoReleaseOverride: true,
        );

        await tester.runAsync(
          () => casoUsoRelease.execute(
            contextoTeste,
            UserFeedback(
              text: 'Tentativa bloqueada',
              screenshot: Uint8List.fromList([1, 2]),
              extra: {'tipo_feedback': 'app'},
            ),
          ),
        );
        await tester.pumpAndSettle();

        final estado2 = await ArmazenamentoAvaliacaoLoja().carregarEstado();
        expect(estado2.ultimoAtritoMs, agora2Utc.millisecondsSinceEpoch);
      },
    );
  });
}
