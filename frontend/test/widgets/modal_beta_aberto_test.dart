// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';
import 'package:frontend/application_managers/feedback/caso_uso_enviar_feedback.dart';
import 'package:frontend/application_managers/feedback/orquestrador_feedback.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/services/avaliacao_loja/armazenamento_avaliacao_loja.dart';
import 'package:frontend/services/avaliacao_loja/resolvedor_url_loja.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:feedback/feedback.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/widgets/modal_beta_aberto.dart';
import '../fakes/app_logger_fake.dart';
import '../fakes/fabrica_servicos_reais_teste.dart';
import '../fakes/telemetria_service_fake.dart';
import '../fakes/path_provider_platform_fake.dart';
import '../fakes/plataforma_lancador_url_fake.dart';

void main() {
  late AppLoggerFake mockLogger;
  late PlataformaLancadorUrlFake mockLauncher;
  late TelemetriaServiceFake mockTelemetry;
  late Directory diretorioTemp;

  setUp(() {
    PackageInfo.setMockInitialValues(
      appName: 'Aresta Climb',
      packageName: 'com.arestaclimb.app',
      version: '0.6.3',
      buildNumber: '103',
      buildSignature: '',
    );
    diretorioTemp = Directory.systemTemp.createTempSync('modal_beta_test_');
    PathProviderPlatform.instance = PathProviderPlatformFake(diretorioTemp.path);
    FeedbackOrchestrator.debugIsConfiguredOverride = null;
    SubmitFeedbackUseCase.ultimoEnvioConcluido = false;
    mockTelemetry = TelemetriaServiceFake();
    TelemetryService.instance = mockTelemetry;
    mockLogger = AppLoggerFake();
    AppLogger.instance = mockLogger;
    mockLauncher = PlataformaLancadorUrlFake();
    UrlLauncherPlatform.instance = mockLauncher;
    criarRemoteConfigRealTeste(
      whatsappCommunityUrl: 'https://chat.whatsapp.com/JmxWeLSmGTT66AREtrKyjA',
      instalarComoInstanciaGlobal: true,
    );
  });

  tearDown(() {
    FeedbackOrchestrator.debugIsConfiguredOverride = null;
    if (diretorioTemp.existsSync()) {
      diretorioTemp.deleteSync(recursive: true);
    }
  });

  Widget criarWidgetTeste({
    VoidCallback? onFeedbackSolicitado,
    VoidCallback? onAbrirWhatsapp,
    VoidCallback? onAbrirInstagram,
  }) {
    return MaterialApp(
      home: Theme(
        data: ThemeData(
          extensions: const [AppColors.dark],
        ),
        child: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () {
                  exibirModalBetaAberto(
                    context,
                    onFeedbackSolicitado: onFeedbackSolicitado,
                    onAbrirWhatsapp: onAbrirWhatsapp,
                    onAbrirInstagram: onAbrirInstagram,
                  );
                },
                child: const Text('Abrir Modal'),
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('Renderiza modal informativo de Beta Aberto com título branco e botões sociais na ordem instagram -> whatsapp -> feedback', (tester) async {
    await tester.pumpWidget(criarWidgetTeste());
    await tester.tap(find.text('Abrir Modal'));
    await tester.pumpAndSettle();

    expect(find.text('Fase Beta Aberta'), findsOneWidget);
    expect(find.textContaining('iniciativa independente', findRichText: true), findsOneWidget);
    expect(find.textContaining('Novos setores', findRichText: true), findsOneWidget);

    final finderInstagram = find.text('Instagram Oficial');
    final finderWhatsapp = find.text('Comunidade no WhatsApp');
    final finderFeedback = find.text('Enviar Sugestão');

    expect(finderInstagram, findsOneWidget);
    expect(finderWhatsapp, findsOneWidget);
    expect(finderFeedback, findsOneWidget);

    // Valida que a ordem vertical é: Instagram -> WhatsApp -> Feedback
    final dyInstagram = tester.getTopLeft(finderInstagram).dy;
    final dyWhatsapp = tester.getTopLeft(finderWhatsapp).dy;
    final dyFeedback = tester.getTopLeft(finderFeedback).dy;

    expect(dyInstagram, lessThan(dyWhatsapp));
    expect(dyWhatsapp, lessThan(dyFeedback));
  });

  testWidgets('Fecha o modal ao clicar no botão de fechar', (tester) async {
    await tester.pumpWidget(criarWidgetTeste());
    await tester.tap(find.text('Abrir Modal'));
    await tester.pumpAndSettle();

    expect(find.byType(ModalBetaAberto), findsOneWidget);

    final botaoFechar = find.byKey(const Key('btn_fechar_modal_beta_aberto'));
    expect(botaoFechar, findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(SingleChildScrollView),
        matching: botaoFechar,
      ),
      findsNothing,
    );
    final tam = tester.getSize(botaoFechar);
    expect(tam.width, greaterThanOrEqualTo(48.0));
    expect(tam.height, greaterThanOrEqualTo(48.0));
    await tester.tap(botaoFechar);
    await tester.pumpAndSettle();

    expect(find.byType(ModalBetaAberto), findsNothing);
  });

  testWidgets('Aciona o callback de feedback e fecha o modal ao clicar no botão de feedback', (tester) async {
    bool feedbackDisparado = false;

    await tester.pumpWidget(criarWidgetTeste(
      onFeedbackSolicitado: () {
        feedbackDisparado = true;
      },
    ));

    await tester.tap(find.text('Abrir Modal'));
    await tester.pumpAndSettle();

    final botaoFeedback = find.text('Enviar Sugestão');
    expect(botaoFeedback, findsOneWidget);
    await tester.tap(botaoFeedback);
    await tester.pumpAndSettle();

    expect(feedbackDisparado, isTrue);
    expect(find.byType(ModalBetaAberto), findsNothing);
  });

  testWidgets('Aciona o fluxo padrão do BetterFeedback e conclui o envio de feedback após fechar o modal', (tester) async {
    await tester.pumpWidget(
      BetterFeedback(
        child: criarWidgetTeste(),
      ),
    );
    await tester.tap(find.text('Abrir Modal'));
    await tester.pumpAndSettle();

    final botaoFeedback = find.text('Enviar Sugestão');
    await tester.tap(botaoFeedback);
    await tester.pumpAndSettle();

    expect(find.byType(ModalBetaAberto), findsNothing);

    final contextoHospedeiro = tester.element(find.byType(Scaffold));
    final controladorFeedback = BetterFeedback.of(contextoHospedeiro);
    expect(controladorFeedback.isVisible, isTrue);
    expect(controladorFeedback.onFeedback, isNotNull);

    await tester.runAsync(() async {
      await controladorFeedback.onFeedback!(
        UserFeedback(
          text: 'Sugestão enviada a partir do botão Beta',
          screenshot: Uint8List.fromList([1, 2, 3, 4]),
          extra: {'tipo_feedback': 'app'},
        ),
      );
    });
    await tester.pumpAndSettle();

    expect(controladorFeedback.isVisible, isFalse);
    expect(SubmitFeedbackUseCase.ultimoEnvioConcluido, isTrue);
    expect(
      find.text('Feedback recebido! Muito obrigado por ajudar a melhorar o app.'),
      findsOneWidget,
    );
    final diretorioFila = Directory('${diretorioTemp.path}/feedback_queue');
    expect(diretorioFila.existsSync(), isTrue);
    final prazo = DateTime.now().add(const Duration(seconds: 3));
    await tester.runAsync(() async {
      while (!mockTelemetry.recordedEventEntries.any(
            (e) =>
                e['evento'] == 'acao_feedback' &&
                (e['parametros'] as Map<String, dynamic>)['acao'] ==
                    'despacho_feedback',
          ) &&
          DateTime.now().isBefore(prazo)) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    });
    expect(
      mockTelemetry.recordedEventEntries.any(
        (e) =>
            e['evento'] == 'acao_feedback' &&
            (e['parametros'] as Map<String, dynamic>)['acao'] ==
                'enviar_feedback',
      ),
      isTrue,
    );
    expect(
      mockTelemetry.recordedEventEntries.any(
        (e) =>
            e['evento'] == 'acao_feedback' &&
            (e['parametros'] as Map<String, dynamic>)['acao'] ==
                'despacho_feedback' &&
            (e['parametros'] as Map<String, dynamic>)['dispatcher'] ==
                'foreground_imediato',
      ),
      isTrue,
    );
  });

  testWidgets('Exibe SnackBar de indisponibilidade quando o serviço de feedback não está configurado', (tester) async {
    FeedbackOrchestrator.debugIsConfiguredOverride = false;

    await tester.pumpWidget(criarWidgetTeste());
    await tester.tap(find.text('Abrir Modal'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Enviar Sugestão'));
    await tester.pumpAndSettle();

    expect(find.byType(ModalBetaAberto), findsNothing);
    expect(
      find.text('Envio de feedback indisponível neste ambiente de desenvolvimento.'),
      findsOneWidget,
    );
  });

  testWidgets('Aciona o callback de WhatsApp customizado ao clicar no botão de comunidade', (tester) async {
    bool whatsappDisparado = false;

    await tester.pumpWidget(criarWidgetTeste(
      onAbrirWhatsapp: () {
        whatsappDisparado = true;
      },
    ));

    await tester.tap(find.text('Abrir Modal'));
    await tester.pumpAndSettle();

    final botaoWhatsapp = find.text('Comunidade no WhatsApp');
    expect(botaoWhatsapp, findsOneWidget);
    await tester.tap(botaoWhatsapp);
    await tester.pumpAndSettle();

    expect(whatsappDisparado, isTrue);
  });

  testWidgets('Aciona o callback de Instagram customizado ao clicar no botão de Instagram', (tester) async {
    bool instagramDisparado = false;

    await tester.pumpWidget(criarWidgetTeste(
      onAbrirInstagram: () {
        instagramDisparado = true;
      },
    ));

    await tester.tap(find.text('Abrir Modal'));
    await tester.pumpAndSettle();

    final botaoInstagram = find.text('Instagram Oficial');
    expect(botaoInstagram, findsOneWidget);
    await tester.tap(botaoInstagram);
    await tester.pumpAndSettle();

    expect(instagramDisparado, isTrue);
  });

  testWidgets('Abre URL nativa do WhatsApp por padrão quando nenhum callback é fornecido', (tester) async {
    await tester.pumpWidget(criarWidgetTeste());
    await tester.tap(find.text('Abrir Modal'));
    await tester.pumpAndSettle();

    final botaoWhatsapp = find.text('Comunidade no WhatsApp');
    await tester.tap(botaoWhatsapp);
    await tester.pumpAndSettle();

    expect(mockLauncher.ultimaUrl, equals('https://chat.whatsapp.com/JmxWeLSmGTT66AREtrKyjA'));
  });

  testWidgets('Abre URL nativa do Instagram por padrão quando nenhum callback é fornecido', (tester) async {
    await tester.pumpWidget(criarWidgetTeste());
    await tester.tap(find.text('Abrir Modal'));
    await tester.pumpAndSettle();

    final botaoInstagram = find.text('Instagram Oficial');
    await tester.tap(botaoInstagram);
    await tester.pumpAndSettle();

    expect(mockLauncher.ultimaUrl, equals('https://www.instagram.com/arestaclimb/'));
  });

  testWidgets('Registra erro no AppLogger caso ocorra falha ao abrir links nativos', (tester) async {
    mockLauncher.erroSimulado = Exception('Falha ao abrir URL nativa');

    await tester.pumpWidget(criarWidgetTeste());
    await tester.tap(find.text('Abrir Modal'));
    await tester.pumpAndSettle();

    final botaoWhatsapp = find.text('Comunidade no WhatsApp');
    await tester.tap(botaoWhatsapp);
    await tester.pumpAndSettle();

    expect(mockLogger.recordedErrors.length, equals(1));
    expect(mockLogger.recordedErrors.first['contextMessage'], contains('WhatsApp'));

    final botaoInstagram = find.text('Instagram Oficial');
    await tester.tap(botaoInstagram);
    await tester.pumpAndSettle();

    expect(mockLogger.recordedErrors.length, equals(2));
    expect(mockLogger.recordedErrors.last['contextMessage'], contains('Instagram'));
  });

  group('ModalBetaAberto - Telemetria', () {
    testWidgets('dispara logAcaoBetaAberto ao abrir o modal', (tester) async {
      await tester.pumpWidget(criarWidgetTeste());
      await tester.tap(find.text('Abrir Modal'));
      await tester.pumpAndSettle();

      expect(mockTelemetry.recordedEvents, contains('acao_beta_aberto'));
      final params = mockTelemetry.recordedParams['acao_beta_aberto']!;
      expect(params['acao'], 'abrir_modal_beta');
      expect(params['origem'], 'home_header');
    });

    testWidgets('dispara logAcaoBetaAberto ao clicar no Instagram', (tester) async {
      await tester.pumpWidget(criarWidgetTeste());
      await tester.tap(find.text('Abrir Modal'));
      await tester.pumpAndSettle();

      mockTelemetry.clear();
      await tester.tap(find.text('Instagram Oficial'));
      await tester.pumpAndSettle();

      expect(mockTelemetry.recordedEvents, contains('acao_beta_aberto'));
      final params = mockTelemetry.recordedParams['acao_beta_aberto']!;
      expect(params['acao'], 'clique_instagram');
      expect(params['origem'], 'modal_beta');
      expect(params['detalhe'], 'instagram');
    });

    testWidgets('dispara logAcaoBetaAberto ao clicar no WhatsApp', (tester) async {
      await tester.pumpWidget(criarWidgetTeste());
      await tester.tap(find.text('Abrir Modal'));
      await tester.pumpAndSettle();

      mockTelemetry.clear();
      await tester.tap(find.text('Comunidade no WhatsApp'));
      await tester.pumpAndSettle();

      expect(mockTelemetry.recordedEvents, contains('acao_beta_aberto'));
      final params = mockTelemetry.recordedParams['acao_beta_aberto']!;
      expect(params['acao'], 'clique_whatsapp');
      expect(params['origem'], 'modal_beta');
      expect(params['detalhe'], 'whatsapp');
    });

    testWidgets('dispara logAcaoBetaAberto ao clicar em Enviar Sugestão', (tester) async {
      await tester.pumpWidget(criarWidgetTeste(onFeedbackSolicitado: () {}));
      await tester.tap(find.text('Abrir Modal'));
      await tester.pumpAndSettle();

      mockTelemetry.clear();
      await tester.tap(find.text('Enviar Sugestão'));
      await tester.pumpAndSettle();

      expect(mockTelemetry.recordedEvents, contains('acao_beta_aberto'));
      final params = mockTelemetry.recordedParams['acao_beta_aberto']!;
      expect(params['acao'], 'clique_feedback');
      expect(params['origem'], 'modal_beta');
      expect(params['detalhe'], 'feedback');

      expect(mockTelemetry.recordedEvents, contains('acao_feedback'));
      final feedbackParams = mockTelemetry.recordedParams['acao_feedback']!;
      expect(feedbackParams['acao'], 'abrir_feedback');
      expect(feedbackParams['origem'], 'modal_beta');
      expect(feedbackParams['tem_croqui'], 'false');
    });

    testWidgets('botão Avaliar o Aresta na Loja executa callback customizado, abre loja com origem modal_beta mantendo modal aberto e renderiza em 320 dp RTL árabe', (tester) async {
      var callbackExecutado = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Theme(
            data: ThemeData(extensions: const [AppColors.dark]),
            child: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () {
                      exibirModalBetaAberto(
                        context,
                        onAvaliarLoja: () => callbackExecutado = true,
                      );
                    },
                    child: const Text('Abrir Modal Custom'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Abrir Modal Custom'));
      await tester.pumpAndSettle();

      final botaoAvaliar = find.byKey(const Key('btn_avaliar_loja_modal_beta'));
      expect(botaoAvaliar, findsOneWidget);
      await tester.ensureVisible(botaoAvaliar);
      await tester.pumpAndSettle();
      await tester.tap(botaoAvaliar);
      await tester.pumpAndSettle();
      expect(callbackExecutado, isTrue);
      expect(find.byType(ModalBetaAberto), findsOneWidget);

      await tester.tap(find.byKey(const Key('btn_fechar_modal_beta_aberto')));
      await tester.pumpAndSettle();

      // Fluxo padrão com fallback HTTPS no Android + SnackBar quando SO recusa
      mockLauncher.aoAbrirUrl = (url, _) async =>
          url == ResolvedorUrlLoja.urlPlayStoreHttpsAndroid;
      await tester.pumpWidget(criarWidgetTeste());
      await tester.tap(find.text('Abrir Modal'));
      await tester.pumpAndSettle();

      mockTelemetry.clear();
      await tester.ensureVisible(botaoAvaliar);
      await tester.pumpAndSettle();
      await tester.tap(botaoAvaliar);
      await tester.pumpAndSettle();
      expect(find.byType(ModalBetaAberto), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      expect(mockLauncher.urlsAbertas, [
        ResolvedorUrlLoja.urlPlayStoreMarketAndroid,
        ResolvedorUrlLoja.urlPlayStoreHttpsAndroid,
      ]);
      expect(
        mockTelemetry.recordedParams['acao_avaliacao_loja'],
        {
          'acao': 'abrir_loja_manual',
          'origem': 'modal_beta',
          'plataforma': 'android',
          'sucesso': 'true',
        },
      );
      final estado = await ArmazenamentoAvaliacaoLoja().carregarEstado();
      expect(estado.ultimoCliqueManualMs, isNotNull);

      // Quando SO recusa ambos, exibe SnackBar informativo sem fechar o modal
      mockLauncher.aoAbrirUrl = null;
      mockLauncher.resultadoSimulado = false;
      await tester.tap(botaoAvaliar);
      await tester.pumpAndSettle();
      expect(find.byType(ModalBetaAberto), findsOneWidget);
      expect(find.byType(SnackBar), findsOneWidget);

      await tester.tap(find.byKey(const Key('btn_fechar_modal_beta_aberto')));
      await tester.pumpAndSettle();

      // 320 dp em idioma árabe (RTL) sem overflow
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      await ControladorIdiomaApp.instancia.definirIdioma(IdiomaApp.arabe);
      await tester.pumpWidget(
        MaterialApp(
          locale: IdiomaApp.arabe.locale,
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: const Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(body: ModalBetaAberto()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('btn_avaliar_loja_modal_beta')), findsOneWidget);
    });
  });
}
