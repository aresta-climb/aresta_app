// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

/// Suíte de testes de funções utilitárias.
/// Cobre safeString e isBoulderArea.
library;

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:fuzzy/fuzzy.dart';
import 'package:frontend/aresta_api/proto/generated/dinamico.pb.dart';
import 'package:frontend/data/modelos/tipo_feedback.dart';
import 'package:frontend/view/function_library/biblioteca_funcoes_comuns.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/application_managers/feedback/orquestrador_feedback.dart';
import 'package:feedback/feedback.dart';
import 'package:frontend/services/feedback/feedback_local_repository.dart';
import 'package:frontend/services/feedback/feedback_queue_service.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import '../../fakes/app_logger_fake.dart';
import '../../fakes/fabrica_servicos_reais_teste.dart';
import '../../fakes/path_provider_platform_fake.dart';
import '../../fakes/telemetria_service_fake.dart';
import '../../fakes/workmanager_fake.dart';
import 'package:flutter/services.dart';
import 'package:frontend/aresta_api/proto/generated/indice.pb.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/http/armazem_artefato_sha256.dart';
import 'package:frontend/services/http/buscador_indice_etag.dart';
import 'package:frontend/services/http/cliente_http_aresta.dart';
import 'package:frontend/services/http/sync_armazenamento.dart';
import 'package:frontend/services/http/sync_dinamico_service.dart';
import 'package:frontend/services/http/sync_isolate.dart';
import 'package:frontend/services/http/sync_rede.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/application_managers/feedback/caso_uso_enviar_feedback.dart';
import 'package:frontend/navigation/arvore_navegacao.dart';
import 'package:frontend/navigation/wrapper_navegacao_arvore.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/widgets/feedback/construtor_feedback_usuario.dart';
import 'package:frontend/widgets/navegacao/botao_voltar_com_retorno_inicio.dart';
import '../../fakes/cliente_http_fake.dart';

DatasetRepository _criarRepositorioComPicoBaixado() {
  final repo = DatasetRepository(editorDeCroqui: EditorDeCroqui());
  repo.activeDataset.value = TopoDataset(
    availablePicos: [],
    downloadedPicos: [{}],
  );
  return repo;
}

void main() {
  // ---------------------------------------------------------------------------
  // isBoulderArea
  // ---------------------------------------------------------------------------

  group('isBoulderArea', () {
    test('deve retornar false para lista vazia', () {
      expect(isBoulderArea([]), isFalse);
    });

    test('deve retornar true quando metade ou mais são boulders', () {
      // 2 boulders, 1 via esportiva → 66% boulder
      final escaladas = [
        Escalada()..boulder = Boulder(),
        Escalada()..boulder = Boulder(),
        Escalada()..viaEsportiva = ViaEsportiva(),
      ];
      expect(isBoulderArea(escaladas), isTrue);
    });

    test('deve retornar false quando menos da metade são boulders', () {
      // 1 boulder, 2 vias esportivas → 33% boulder
      final escaladas = [
        Escalada()..boulder = Boulder(),
        Escalada()..viaEsportiva = ViaEsportiva(),
        Escalada()..viaEsportiva = ViaEsportiva(),
      ];
      expect(isBoulderArea(escaladas), isFalse);
    });

    test('deve retornar true quando todas são boulders', () {
      final escaladas = [
        Escalada()..boulder = Boulder(),
        Escalada()..boulder = Boulder(),
      ];
      expect(isBoulderArea(escaladas), isTrue);
    });

    test('deve retornar false quando nenhuma é boulder', () {
      final escaladas = [
        Escalada()..viaEsportiva = ViaEsportiva(),
        Escalada()..viaEsportiva = ViaEsportiva(),
      ];
      expect(isBoulderArea(escaladas), isFalse);
    });

    test('caso de empate (50%) deve retornar true', () {
      final escaladas = [
        Escalada()..boulder = Boulder(),
        Escalada()..viaEsportiva = ViaEsportiva(),
      ];
      expect(isBoulderArea(escaladas), isTrue);
    });

    test('deve tratar viaMovel como não-boulder', () {
      final escaladas = [
        Escalada()..viaMovel = ViaMovel(),
        Escalada()..boulder = Boulder(),
      ];
      // 1 de 2 → 50% → retorna true
      expect(isBoulderArea(escaladas), isTrue);
    });
  });

  // ---------------------------------------------------------------------------
  // normalizeSearchString
  // ---------------------------------------------------------------------------

  group('normalizeSearchString', () {
    test('deve converter string para letras minúsculas', () {
      expect(normalizeSearchString('PICO'), 'pico');
    });

    test('deve remover acentos e diacríticos corretamente', () {
      expect(normalizeSearchString('Píco'), 'pico');
      expect(normalizeSearchString('Coração'), 'coracao');
      expect(
        normalizeSearchString('Áéíóú Ãõ Âêîôû Àèìòù Çç Ññ'),
        'aeiou ao aeiou aeiou cc nn',
      );
    });

    test('deve retornar string vazia caso o input seja vazio', () {
      expect(normalizeSearchString(''), '');
    });

    test('não deve alterar caracteres especiais não mapeados e números', () {
      expect(normalizeSearchString('123@#%'), '123@#%');
    });
  });

  // ---------------------------------------------------------------------------
  // buildCommonAppBar
  // ---------------------------------------------------------------------------

  group('buildCommonAppBar', () {
    testWidgets('deve conter o botão de feedback (warning_amber_rounded)', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            appBar: PreferredSize(
              preferredSize: const Size.fromHeight(kToolbarHeight),
              child: Builder(
                builder: (context) => buildCommonAppBar(context, 'Test Title'),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Test Title'), findsOneWidget);
      expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
    });

    testWidgets(
      'deve manter as actions passadas e adicionar o botão de feedback',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              appBar: PreferredSize(
                preferredSize: const Size.fromHeight(kToolbarHeight),
                child: Builder(
                  builder: (context) => buildCommonAppBar(
                    context,
                    'Test Title',
                    actions: [
                      IconButton(
                        icon: const Icon(Icons.settings),
                        onPressed: () {},
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );

        expect(find.byIcon(Icons.settings), findsOneWidget);
        expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
      },
    );

    testWidgets('deve mostrar SnackBar de erro se não estiver configurado', (
      WidgetTester tester,
    ) async {
      FeedbackOrchestrator.debugIsConfiguredOverride = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            appBar: PreferredSize(
              preferredSize: const Size.fromHeight(kToolbarHeight),
              child: Builder(
                builder: (context) => buildCommonAppBar(context, 'Test'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byIcon(Icons.warning_amber_rounded));
      await tester.pumpAndSettle();

      expect(find.byType(SnackBar), findsOneWidget);
      expect(
        find.text(
          'Envio de feedback indisponível neste ambiente de desenvolvimento.',
        ),
        findsOneWidget,
      );

      FeedbackOrchestrator.debugIsConfiguredOverride = null; // cleanup
    });

    testWidgets(
      'NÃO deve mostrar SnackBar de erro se ESTIVER configurado (abre a UI)',
      (WidgetTester tester) async {
        FeedbackOrchestrator.debugIsConfiguredOverride = true;
        final mockTelemetry = TelemetriaServiceFake();
        TelemetryService.instance = mockTelemetry;

        await tester.pumpWidget(
          MaterialApp(
            home: BetterFeedback(
              // <-- Adicionado wrapper BetterFeedback
              child: Scaffold(
                appBar: PreferredSize(
                  preferredSize: const Size.fromHeight(kToolbarHeight),
                  child: Builder(
                    builder: (context) => buildCommonAppBar(context, 'Test'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.byIcon(Icons.warning_amber_rounded));
        await tester
            .pumpAndSettle(); // Aguarda a animação de abertura do BetterFeedback terminar

        // Apenas garantimos que o SnackBar de erro NÃO apareceu
        expect(
          find.text(
            'Envio de feedback indisponível neste ambiente de desenvolvimento.',
          ),
          findsNothing,
        );

        // Fecha o feedback para a animação de dismiss ocorrer e a árvore ser destruída limpa
        // O plugin BetterFeedback coloca um botão de fechar, mas como estamos apenas testando,
        // podemos destruir explicitamente passando null no override.
        final ScaffoldState scaffoldState = tester.state(find.byType(Scaffold));
        BetterFeedback.of(scaffoldState.context).hide();
        await tester.pumpAndSettle();

        FeedbackOrchestrator.debugIsConfiguredOverride = null; // cleanup
        TelemetryService.resetForTesting();
      },
    );

    // Teste de telemetria
    testWidgets('deve registrar telemetria ao clicar no botão de feedback', (
      WidgetTester tester,
    ) async {
      FeedbackOrchestrator.debugIsConfiguredOverride = true;
      final mockTelemetry = TelemetriaServiceFake();
      TelemetryService.instance = mockTelemetry;

      await tester.pumpWidget(
        MaterialApp(
          home: BetterFeedback(
            child: Scaffold(
              appBar: PreferredSize(
                preferredSize: const Size.fromHeight(kToolbarHeight),
                child: Builder(
                  builder: (context) => buildCommonAppBar(context, 'Test'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byIcon(Icons.warning_amber_rounded));
      await tester.pumpAndSettle();

      expect(mockTelemetry.recordedEvents.contains('acao_feedback'), isTrue);
      expect(
        mockTelemetry.recordedParams['acao_feedback']?['acao'],
        'abrir_feedback',
      );
      expect(
        mockTelemetry.recordedParams['acao_feedback']?['origem'],
        'app_bar',
      );
      expect(
        mockTelemetry.recordedParams['acao_feedback']?['tem_croqui'],
        'false',
      );

      final ScaffoldState scaffoldState = tester.state(find.byType(Scaffold));
      BetterFeedback.of(scaffoldState.context).hide();
      await tester.pumpAndSettle();

      FeedbackOrchestrator.debugIsConfiguredOverride = null; // cleanup
    });

    testWidgets('deve delegar para SubmitFeedbackUseCase em processFeedbackSubmission', (
      WidgetTester tester,
    ) async {
      final dirTemp = Directory.systemTemp.createTempSync('feedback_submit_');
      addTearDown(() => excluirDiretorioTemporarioSeguro(dirTemp));
      final telemetria = TelemetriaServiceFake();
      TelemetryService.instance = telemetria;
      addTearDown(TelemetryService.resetForTesting);
      PackageInfo.setMockInitialValues(
        appName: 'Aresta',
        packageName: 'com.aresta.climb',
        version: '1.0.0',
        buildNumber: '10',
        buildSignature: '',
      );

      late BuildContext contextoCapturado;
      await tester.pumpWidget(
        BetterFeedback(
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  contextoCapturado = context;
                  return const SizedBox.shrink();
                },
              ),
            ),
          ),
        ),
      );

      final repoLocal = FeedbackLocalRepository(
        getSupportDirectoryOverride: () async => dirTemp,
      );
      final casoUsoReal = SubmitFeedbackUseCase(
        queueService: FeedbackQueueService(
          getSupportDirectoryOverride: () async => dirTemp,
          workmanager: WorkmanagerFake(),
        ),
        telemetryService: telemetria,
        processarFilaImediatamente: () async => true,
      );
      final dummyFeedback = UserFeedback(
        text: 'Texto de teste real',
        screenshot: Uint8List(0),
      );

      await tester.runAsync(
        () => processFeedbackSubmission(
          contextoCapturado,
          dummyFeedback,
          useCase: casoUsoReal,
        ),
      );
      await tester.pump();

      expect(telemetria.recordedEvents, contains('acao_feedback'));
      expect(
        telemetria.recordedParams['acao_feedback']?['acao'],
        'enviar_feedback',
      );
      final enfileirados = await tester.runAsync(
        () => repoLocal.lockAndGetPendingTasks(),
      );
      expect(enfileirados, hasLength(1));
      expect(enfileirados!.first.description, 'Texto de teste real');
    });
  });

  // ---------------------------------------------------------------------------
  // showDeprecatedAppVersionSnackBar
  // ---------------------------------------------------------------------------

  group('showDeprecatedAppVersionSnackBar', () {
    testWidgets('deve exibir SnackBar com a mensagem de versão descontinuada', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) {
                return ElevatedButton(
                  onPressed: () => showDeprecatedAppVersionSnackBar(context),
                  child: const Text('Show'),
                );
              },
            ),
          ),
        ),
      );

      await tester.tap(find.text('Show'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.byType(SnackBar), findsOneWidget);
      expect(
        find.text(
          'Sua versão do Aresta está desatualizada. Atualize para continuar baixando croquis.',
        ),
        findsOneWidget,
      );
    });
  });



group('handleManualSync', () {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AppLogger.instance = AppLoggerFake();
    TelemetryService.instance = TelemetriaServiceFake();
    PackageInfo.setMockInitialValues(
      appName: 'Aresta',
      packageName: 'com.aresta.climb',
      version: '1.0.0',
      buildNumber: '10',
      buildSignature: '',
    );
  });

  tearDown(() {
    AppLogger.resetForTesting();
    TelemetryService.resetForTesting();
  });

  testWidgets('deve exibir SnackBar de erro de rede se offline (isNetworkDisabled = true)', (WidgetTester tester) async {
    final rcBundle = criarRemoteConfigRealTeste(softMinVersion: 999);
    final bundle = await tester.runAsync(
      () => criarSyncEDatasetReaisTeste(
        prefixoDir: 'manual_sync_outdated_',
        remoteConfigService: rcBundle.servico,
      ),
    );
    addTearDown(bundle!.limpar);

    Future<void>? futuroSync;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () {
              futuroSync = handleManualSync(context, bundle.datasetRepo, bundle.syncService);
            },
            child: const Text('Update'),
          ),
        ),
      ),
    ));

    await tester.runAsync(() async {
      await tester.tap(find.text('Update'));
      await futuroSync;
    });
    await tester.pump();

    expect(find.text('Sua versão do Aresta está desatualizada. Atualize para continuar baixando croquis.'), findsOneWidget);
  });

  testWidgets('deve exibir SnackBar de offline se syncStatus for offline', (WidgetTester tester) async {
    final bundle = await tester.runAsync(
      () => criarSyncEDatasetReaisTeste(
        prefixoDir: 'manual_sync_offline_',
        clienteHttp: ClienteHttpFake.comRequisicao(
          (_) async => throw const SocketException('Sem rede'),
        ),
      ),
    );
    addTearDown(bundle!.limpar);

    Future<void>? futuroSync;
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(extensions: const [AppColors.light]),
      home: Scaffold(
        body: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () {
              futuroSync = handleManualSync(context, bundle.datasetRepo, bundle.syncService);
            },
            child: const Text('Update'),
          ),
        ),
      ),
    ));

    await tester.runAsync(() async {
      await tester.tap(find.text('Update'));
      await futuroSync;
    });
    await tester.pumpAndSettle();

    expect(find.text('Sem conexão com a internet.'), findsOneWidget);
  });

  testWidgets('deve exibir SnackBar de falhas se failed.isNotEmpty', (WidgetTester tester) async {
    final indiceFalha = Indice(
      croquis: [
        ResumoCroqui(
          id: 'croqui_1',
          nome: 'Croqui 1',
          caminhoRelativo: 'picos/croqui_1/compilado.binarypb',
          checksumSha256Croqui: 'a' * 64,
        ),
      ],
    );
    final bundle = await tester.runAsync(
      () => criarSyncEDatasetReaisTeste(
        prefixoDir: 'manual_sync_failed_',
        clienteHttp: ClienteHttpFake.comRequisicao((req) async {
          if (req.url.path.endsWith('indice.binarypb')) {
            return http.Response.bytes(indiceFalha.writeToBuffer(), 200);
          }
          return http.Response('Não encontrado', 404);
        }),
      ),
    );
    addTearDown(bundle!.limpar);
    final dirCrag = Directory(
      '${bundle.editor.downloadsPath(bundle.dirTemp.path)}/croqui_1',
    )..createSync(recursive: true);
    File('${dirCrag.path}/compilado.binarypb').writeAsBytesSync(
      Croqui(id: 'croqui_1', nome: 'Croqui 1', picos: [Pico(nome: 'Croqui 1')])
          .writeToBuffer(),
    );
    bundle.syncService.executorIsolateDownload = (_, args) async {
      args.sendPort.send(
        DownloadIsolateResult(
          filesToDelete: const [],
          filesToRename: const {},
          error: 'Erro simulado',
        ),
      );
    };

    Future<void>? futuroSync;
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(extensions: const [AppColors.light]),
      home: Scaffold(
        body: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () {
              futuroSync = handleManualSync(context, bundle.datasetRepo, bundle.syncService);
            },
            child: const Text('Update'),
          ),
        ),
      ),
    ));

    await tester.runAsync(() async {
      await tester.tap(find.text('Update'));
      await futuroSync;
      await bundle.syncService.tarefaMidiasEmSegundoPlano;
    });
    await tester.pumpAndSettle();

    expect(find.text('Concluído com falhas: Croqui 1'), findsOneWidget);
  });

  testWidgets('deve exibir SnackBar de sucesso se status for updated', (WidgetTester tester) async {
    final indiceP1 = Indice(
      croquis: [
        ResumoCroqui(
          id: 'pico_1',
          nome: 'Pico 1',
          caminhoRelativo: 'picos/pico_1/compilado.binarypb',
        ),
      ],
    );
    final bundle = await tester.runAsync(
      () => criarSyncEDatasetReaisTeste(
        prefixoDir: 'manual_sync_updated_',
        clienteHttp: ClienteHttpFake.comRequisicao((req) async {
          if (req.url.path.endsWith('indice.binarypb')) {
            return http.Response.bytes(indiceP1.writeToBuffer(), 200);
          }
          return http.Response('Não encontrado', 404);
        }),
      ),
    );
    addTearDown(bundle!.limpar);
    final dirP1 = Directory(
      '${bundle.editor.downloadsPath(bundle.dirTemp.path)}/pico_1',
    )..createSync(recursive: true);
    File('${dirP1.path}/compilado.binarypb').writeAsBytesSync(
      Croqui(id: 'pico_1', nome: 'Pico 1', picos: [Pico(nome: 'Pico 1')])
          .writeToBuffer(),
    );
    bundle.datasetRepo.activeDataset.value = TopoDataset(
      availablePicos: [],
      downloadedPicos: [{'id': 'pico_1', 'nome': 'Pico 1'}],
    );
    bundle.syncService.executorIsolateDownload = (_, args) async {
      args.sendPort.send(
        DownloadIsolateResult(
          filesToDelete: const [],
          filesToRename: const {},
        ),
      );
    };

    Future<void>? futuroSync;
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(extensions: const [AppColors.light]),
      home: Scaffold(
        body: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () {
              futuroSync = handleManualSync(context, bundle.datasetRepo, bundle.syncService);
            },
            child: const Text('Update'),
          ),
        ),
      ),
    ));

    await tester.runAsync(() async {
      await tester.tap(find.text('Update'));
      await futuroSync;
      await bundle.syncService.tarefaMidiasEmSegundoPlano;
    });
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));

    expect(find.text('Croquis foram atualizados!'), findsOneWidget);
  });

  testWidgets('quando downloadedPicos for vazio e status for justUpdated, deve exibir Catálogo atualizado com sucesso!', (WidgetTester tester) async {
    final bundle = await tester.runAsync(
      () => criarSyncEDatasetReaisTeste(
        prefixoDir: 'manual_sync_cat_upd_',
        clienteHttp: ClienteHttpFake.comRequisicao((req) async {
          if (req.url.path.endsWith('indice.binarypb')) {
            return http.Response.bytes(Indice(croquis: const []).writeToBuffer(), 200);
          }
          return http.Response('Não encontrado', 404);
        }),
      ),
    );
    addTearDown(bundle!.limpar);
    bundle.datasetRepo.activeDataset.value = TopoDataset(
      availablePicos: [],
      downloadedPicos: [],
    );

    Future<void>? futuroSync;
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(extensions: const [AppColors.light]),
      home: Scaffold(
        body: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () {
              futuroSync = handleManualSync(context, bundle.datasetRepo, bundle.syncService);
            },
            child: const Text('Update'),
          ),
        ),
      ),
    ));

    await tester.runAsync(() async {
      await tester.tap(find.text('Update'));
      await futuroSync;
      await bundle.syncService.tarefaMidiasEmSegundoPlano;
    });
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));

    expect(find.text('Catálogo atualizado com sucesso!'), findsOneWidget);
  });

  testWidgets('quando downloadedPicos for vazio e status for noNewUpdates, deve exibir Catálogo já está atualizado.', (WidgetTester tester) async {
    final bundle = await tester.runAsync(
      () => criarSyncEDatasetReaisTeste(
        prefixoDir: 'manual_sync_cat_304_',
        clienteHttp: ClienteHttpFake.comRequisicao(
          (_) async => http.Response('', 304),
        ),
      ),
    );
    addTearDown(bundle!.limpar);
    bundle.datasetRepo.activeDataset.value = TopoDataset(
      availablePicos: [],
      downloadedPicos: [],
    );

    Future<void>? futuroSync;
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(extensions: const [AppColors.light]),
      home: Scaffold(
        body: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () {
              futuroSync = handleManualSync(context, bundle.datasetRepo, bundle.syncService);
            },
            child: const Text('Update'),
          ),
        ),
      ),
    ));

    await tester.runAsync(() async {
      await tester.tap(find.text('Update'));
      await futuroSync;
      await bundle.syncService.tarefaMidiasEmSegundoPlano;
    });
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));

    expect(find.text('Catálogo já está atualizado.'), findsOneWidget);
  });

  testWidgets('não deve exibir SnackBar de resultado quando a sessão experimental expira e é encerrada durante handleManualSync', (WidgetTester tester) async {
    final bundle = await tester.runAsync(
      () => criarSyncEDatasetReaisTeste(
        prefixoDir: 'manual_sync_exp_404_',
        clienteHttp: ClienteHttpFake.comRequisicao(
          (_) async => http.Response('Not found', 404),
        ),
      ),
    );
    addTearDown(bundle!.limpar);
    await tester.runAsync(() async {
      bundle.editor.editorUrl.value = 'http://192.168.1.50:8080';
      bundle.editor.isExperimentalMode.value = true;
      await bundle.datasetRepo.init();
    });

    Future<void>? futuroSync;
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(extensions: const [AppColors.light]),
      home: Scaffold(
        body: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () {
              futuroSync = handleManualSync(
                context,
                bundle.datasetRepo,
                bundle.syncService,
              );
            },
            child: const Text('Update'),
          ),
        ),
      ),
    ));

    await tester.runAsync(() async {
      await tester.tap(find.text('Update'));
      await futuroSync;
      await bundle.syncService.tarefaMidiasEmSegundoPlano;
    });
    await tester.pumpAndSettle();

    expect(futuroSync, isNotNull);
    expect(find.byType(SnackBar), findsNothing);
    expect(bundle.editor.isExperimentalMode.value, isFalse);
  });

  testWidgets(
    'buildCommonAppBar renderiza BotaoVoltarComRetornoInicio que volta um nível no toque e vai para HomeNode ao segurar',
    (WidgetTester tester) async {
      final repo = DatasetRepository(editorDeCroqui: EditorDeCroqui());
      final sync = SyncService(datasetRepository: repo);
      final tree = TreeNavigationController(
        estadoInicial: const ArvoreNavegacao(
          noAtual: SettingsNode(BrowseNode(HomeNode())),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: TreeNavigationWrapper(
            key: TreeNavigationWrapper.navKey,
            datasetRepo: repo,
            syncService: sync,
            treeController: tree,
            child: Scaffold(
              appBar: PreferredSize(
                preferredSize: const Size.fromHeight(kToolbarHeight),
                child: Builder(
                  builder: (context) => buildCommonAppBar(context, 'Ajustes'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(BotaoVoltarComRetornoInicio), findsOneWidget);

      // Toque simples volta exatamente um nível na árvore (SettingsNode -> BrowseNode)
      await tester.tap(find.byType(BotaoVoltarComRetornoInicio));
      await tester.pumpAndSettle();
      expect(tree.currentNode, isA<BrowseNode>());

      tree.navigateTo(const SettingsNode(BrowseNode(HomeNode())));
      await tester.pumpAndSettle();

      // Segurar retorna direto à raiz (HomeNode)
      final centro = tester.getCenter(find.byType(BotaoVoltarComRetornoInicio));
      final gesto = await tester.startGesture(centro);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      await gesto.up();
      await tester.pumpAndSettle();

      expect(tree.currentNode, isA<HomeNode>());
    },
  );

  testWidgets(
    'buildPrimaryBottomNav renderiza 3 abas (INÍCIO, EXPLORAR e PERFIL, sem COMUNIDADE nem CROQUIS), registra telemetria canônica e aciona toque longo na aba Perfil',
    (WidgetTester tester) async {
      final mockTelemetry = TelemetriaServiceFake();
      TelemetryService.instance = mockTelemetry;
      int? abaTocada;
      var acionouLongoPerfil = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: Scaffold(
            bottomNavigationBar: Builder(
              builder: (context) => buildPrimaryBottomNav(
                context,
                0,
                (idx) => abaTocada = idx,
                estaAutenticado: false,
                aoPressionarLongoPerfil: () => acionouLongoPerfil = true,
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('INÍCIO'), findsOneWidget);
      expect(find.text('EXPLORAR'), findsOneWidget);
      expect(find.text('PERFIL'), findsOneWidget);
      expect(find.text('CROQUIS'), findsNothing);
      expect(find.text('COMUNIDADE'), findsNothing);

      await tester.tap(find.text('INÍCIO'));
      await tester.pump();
      expect(abaTocada, 0);
      expect(mockTelemetry.recordedParams['navegar_aba']?['acao'], 'inicio');

      await tester.tap(find.text('EXPLORAR'));
      await tester.pump();
      expect(abaTocada, 1);
      expect(mockTelemetry.recordedParams['navegar_aba']?['acao'], 'explorar');

      await tester.tap(find.byKey(const Key('btn_nav_perfil')));
      await tester.pump();
      expect(abaTocada, 2);
      expect(mockTelemetry.recordedParams['navegar_aba']?['acao'], 'perfil');

      await tester.longPress(find.byKey(const Key('btn_nav_perfil')));
      await tester.pump();
      expect(acionouLongoPerfil, isTrue);
    },
  );

  testWidgets(
    'handleManualSync e handleSyncServing acionam SyncDinamicoService.sincronizar(forcar: true) junto com syncIndex',
    (WidgetTester tester) async {
      final dirTemp = await tester.runAsync(
        () => Directory.systemTemp.createTemp('manual_sync_dyn_'),
      );
      addTearDown(() async {
        if (dirTemp != null && dirTemp.existsSync()) {
          dirTemp.deleteSync(recursive: true);
        }
      });

      final queriesRecebidas = <Map<String, String>>[];
      final indiceBytes =
          IndiceDinamico(geradoEm: '2026-12-19T15:00:00Z').writeToBuffer();
      final clienteFake = ClienteHttpAresta.paraTestes(
        ClienteHttpFake.comRequisicao((req) async {
          queriesRecebidas.add(req.url.queryParameters);
          return http.Response.bytes(
            indiceBytes,
            200,
            headers: {'etag': '"etag-manual-${queriesRecebidas.length}"'},
          );
        }),
      );
      const storage = SyncStorage();
      final syncDinamico = SyncDinamicoService(
        uriBase: Uri.parse('http://127.0.0.1:9998'),
        buscadorIndice: BuscadorIndiceEtag(
          client: clienteFake,
          retryDelay: Duration.zero,
        ),
        armazemArtefato: ArmazemArtefatoSha256(
          storage: storage,
          network: SyncNetwork(clienteFake, Duration.zero),
        ),
        storage: storage,
        obterDiretorioDocumentos: () async => dirTemp!,
        obterDiretorioTemporario: () async =>
            Directory('${dirTemp!.path}/tmp')..createSync(recursive: true),
      );
      addTearDown(syncDinamico.dispose);

      final bundle = await tester.runAsync(
        () => criarSyncEDatasetReaisTeste(
          prefixoDir: 'manual_sync_dyn_bundle_',
          clienteHttp: ClienteHttpFake.comRequisicao(
            (_) async => http.Response('', 304),
          ),
          syncDinamicoService: syncDinamico,
        ),
      );
      addTearDown(bundle!.limpar);
      final repo = bundle.datasetRepo;
      final sync = bundle.syncService;

      late BuildContext capturedContext;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: Scaffold(
            body: Builder(
              builder: (context) {
                capturedContext = context;
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );

      await tester.runAsync(() => handleManualSync(capturedContext, repo, sync));
      expect(queriesRecebidas, hasLength(1));
      expect(queriesRecebidas.last.containsKey('t'), isTrue);

      await tester.runAsync(() => handleSyncServing(capturedContext, repo, sync));
      expect(queriesRecebidas, hasLength(2));
      expect(queriesRecebidas.last.containsKey('t'), isTrue);
      await tester.pump(const Duration(seconds: 5));
    },
  );

  testWidgets(
    'buildFeedbackButton sobre LoginNode empilhado acima de ViaNode abre folha neutra sem SegmentedButton',
    (WidgetTester tester) async {
      final mockTelemetry = TelemetriaServiceFake();
      TelemetryService.instance = mockTelemetry;
      FeedbackOrchestrator.debugIsConfiguredOverride = true;
      addTearDown(() {
        FeedbackOrchestrator.debugIsConfiguredOverride = null;
      });

      final repo = _criarRepositorioComPicoBaixado();
      final sync = SyncService(datasetRepository: repo);
      final tree = TreeNavigationController(
        estadoInicial: const ArvoreNavegacao(
          noAtual: LoginNode(
            ViaNode(
              escaladaNome: 'Via Central',
              cragId: 'bau',
              parent: PicoNode(cragId: 'bau', parent: HomeNode()),
            ),
          ),
        ),
      );

      await tester.pumpWidget(
        BetterFeedback(
          feedbackBuilder: (ctx, onSubmit, scroll) =>
              construtorFeedbackUsuario(ctx, onSubmit, scroll),
          child: MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: repo,
              syncService: sync,
              treeController: tree,
              child: Scaffold(
                appBar: AppBar(
                  actions: [
                    Builder(
                      builder: (context) => buildFeedbackButton(
                        context,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byIcon(Icons.warning_amber_rounded));
      await tester.pumpAndSettle();

      expect(
        mockTelemetry.recordedParams['acao_feedback']?['tem_croqui'],
        'false',
      );
      expect(find.byType(SegmentedButton<TipoFeedback>), findsNothing);
      expect(find.text('Sobre o Croqui'), findsNothing);

      // Fecha a folha atual e testa forcarModoNeutroApp: true mesmo com currentNode = ViaNode('bau')
      final feedbackCtrl = BetterFeedback.of(
        tester.element(find.byType(Scaffold).first),
      );
      feedbackCtrl.hide();
      await tester.pumpAndSettle();

      tree.navigateTo(
        const ViaNode(
          escaladaNome: 'Via Central',
          cragId: 'bau',
          parent: PicoNode(cragId: 'bau', parent: HomeNode()),
        ),
      );
      await tester.pumpWidget(
        BetterFeedback(
          feedbackBuilder: (ctx, onSubmit, scroll) =>
              construtorFeedbackUsuario(ctx, onSubmit, scroll),
          child: MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: repo,
              syncService: sync,
              treeController: tree,
              child: Scaffold(
                appBar: AppBar(
                  actions: [
                    Builder(
                      builder: (context) => buildFeedbackButton(
                        context,
                        color: Colors.white,
                        forcarModoNeutroApp: true,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      mockTelemetry.clear();
      await tester.tap(find.byIcon(Icons.warning_amber_rounded));
      await tester.pumpAndSettle();
      expect(GerenciadorFeedbackSheet.modoNeutroForcado.value, isTrue);
      expect(
        mockTelemetry.recordedParams['acao_feedback']?['tem_croqui'],
        'false',
      );
      expect(find.byType(SegmentedButton<TipoFeedback>), findsNothing);
      expect(find.text('Sobre o Croqui'), findsNothing);

      // Ao descartar o feedback, TreeNavigationWrapper reseta modoNeutroForcado para false
      BetterFeedback.of(tester.element(find.byType(Scaffold).first)).hide();
      await tester.pumpAndSettle();
      expect(GerenciadorFeedbackSheet.modoNeutroForcado.value, isFalse);
    },
  );

  test(
    'stripMarkdownForSubtitle remove imagens, preserva texto de links e limpa tabelas e formatação Markdown',
    () {
      expect(stripMarkdownForSubtitle(''), isEmpty);
      expect(
        stripMarkdownForSubtitle(
          '# Setor ![foto](img.png) com [Serra do Cipó](https://arestaclimb.com) e **calcário**',
        ),
        equals('Setor com Serra do Cipó e calcário'),
      );
      expect(
        stripMarkdownForSubtitle('| Via | Grau |\n|:---:|:---:|\n| Sol | 7a |'),
        equals('Via Grau Sol 7a'),
      );
    },
  );

  testWidgets(
    'buildCommonAppBar renderiza subtítulo e cores globais dark canônicas',
    (WidgetTester tester) async {
      expect(beastHide, equals(AppColors.dark.beastHide));
      expect(rustIron, equals(AppColors.dark.rustIron));
      expect(fishBone, equals(AppColors.dark.fishBone));

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: Scaffold(
            appBar: PreferredSize(
              preferredSize: const Size.fromHeight(kToolbarHeight),
              child: Builder(
                builder: (context) => buildCommonAppBar(
                  context,
                  'Serra do Cipó',
                  subtitle: 'Santana do Riacho',
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Serra do Cipó'), findsOneWidget);
      expect(find.text('Santana do Riacho'), findsOneWidget);
    },
  );

  testWidgets(
    'buildCommonAppBar usa AppNav.back por padrão quando onBack é omitido e stripMarkdownForSubtitle preserva rótulo de links',
    (tester) async {
      expect(
        stripMarkdownForSubtitle(
          'Confira [Guia do Aresta](https://arestaclimb.com) agora.',
        ),
        contains('Guia do Aresta'),
      );
      expect(
        stripMarkdownForSubtitle(
          'Confira [Guia do Aresta](https://arestaclimb.com) agora.',
        ),
        isNot(contains('https://arestaclimb.com')),
      );

      final repoLocal = DatasetRepository(editorDeCroqui: EditorDeCroqui());
      final syncLocal = SyncService(datasetRepository: repoLocal);
      final tree = TreeNavigationController();
      tree.navigateTo(const SettingsNode(HomeNode()));

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: TreeNavigationWrapper(
            key: TreeNavigationWrapper.navKey,
            datasetRepo: repoLocal,
            syncService: syncLocal,
            treeController: tree,
            child: Builder(
              builder: (ctx) => Scaffold(
                appBar: buildCommonAppBar(ctx, 'Tela Filha'),
                body: const SizedBox.shrink(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();
      expect(tree.currentNode, isA<HomeNode>());
    },
  );
});

  group('Lógica de Busca Difusa (normalizeSearchString + Fuzzy)', () {
    late Fuzzy<_ItemBuscaFuzzyTeste> fuse;

    setUp(() {
      final dados = [
        _ItemBuscaFuzzyTeste('Pão de Açúcar', 'Via • Rio de Janeiro'),
        _ItemBuscaFuzzyTeste('Corcovado', 'Via Esportiva • Rio de Janeiro'),
        _ItemBuscaFuzzyTeste('Pedra Bonita', 'Setor • Rio de Janeiro'),
        _ItemBuscaFuzzyTeste('Morro da Urca', 'Boulder • Rio de Janeiro'),
      ];

      fuse = Fuzzy<_ItemBuscaFuzzyTeste>(
        dados,
        options: FuzzyOptions(
          keys: [
            WeightedKey(
              name: 'title',
              getter: (_ItemBuscaFuzzyTeste i) =>
                  normalizeSearchString(i.titulo),
              weight: 1.0,
            ),
            WeightedKey(
              name: 'subtitle',
              getter: (_ItemBuscaFuzzyTeste i) =>
                  normalizeSearchString(i.subtitulo),
              weight: 0.5,
            ),
          ],
          threshold: 0.4,
        ),
      );
    });

    test(
      'deve encontrar correspondência exata independentemente de acentos',
      () {
        final result = fuse.search(normalizeSearchString('Pao'));
        expect(result.isNotEmpty, isTrue);
        expect(result.first.item.titulo, 'Pão de Açúcar');
      },
    );

    test('deve encontrar correspondência com erro de digitação (fuzzy)', () {
      final result = fuse.search(normalizeSearchString('corcqvado'));
      expect(result.isNotEmpty, isTrue);
      expect(result.first.item.titulo, 'Corcovado');
    });

    test('deve pesquisar no subtítulo também (devido ao peso secundário)', () {
      final result = fuse.search(normalizeSearchString('boulder'));
      expect(result.isNotEmpty, isTrue);
      expect(result.first.item.titulo, 'Morro da Urca');
    });

    test('deve lidar corretamente com busca vazia e sem resultados', () {
      final result = fuse.search(normalizeSearchString('zxywvuts'));
      expect(result.isEmpty, isTrue);
    });
  });
}

class _ItemBuscaFuzzyTeste {
  final String titulo;
  final String subtitulo;

  _ItemBuscaFuzzyTeste(this.titulo, this.subtitulo);
}
