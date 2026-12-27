// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

/// Suíte de testes de funções utilitárias.
/// Cobre safeString e isBoulderArea.
library;

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:frontend/aresta_api/proto/generated/dinamico.pb.dart';
import 'package:frontend/data/modelos/tipo_feedback.dart';
import 'package:frontend/view/function_library/biblioteca_funcoes_comuns.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/application_managers/feedback/orquestrador_feedback.dart';
import 'package:feedback/feedback.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import '../../fakes/telemetria_service_fake.dart';
import 'package:flutter/services.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/http/armazem_artefato_sha256.dart';
import 'package:frontend/services/http/buscador_indice_etag.dart';
import 'package:frontend/services/http/cliente_http_aresta.dart';
import 'package:frontend/services/http/sync_armazenamento.dart';
import 'package:frontend/services/http/sync_dinamico_service.dart';
import 'package:frontend/services/http/sync_rede.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:http/http.dart' as http;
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

class _CasoUsoEnviarFeedbackRastreador extends SubmitFeedbackUseCase {
  UserFeedback? ultimoFeedback;
  int chamadas = 0;

  @override
  Future<void> execute(BuildContext context, UserFeedback feedback) async {
    chamadas++;
    ultimoFeedback = feedback;
  }
}

class _SyncServiceControlado extends SyncService {
  bool networkDisabled = false;
  List<String> mockFailed = [];
  void Function()? onSyncIndex;

  _SyncServiceControlado(
    DatasetRepository datasetRepository, {
    super.syncDinamicoService,
  }) : super(datasetRepository: datasetRepository) {
    syncStatus.value = SyncStatus.updated;
  }

  @override
  Future<bool> isNetworkDisabled() async => networkDisabled;

  @override
  Future<List<String>> syncIndex({
    bool auto = true,
    bool forceBypassCache = false,
  }) async {
    onSyncIndex?.call();
    return mockFailed;
  }

  @override
  Future<List<String>>? get tarefaMidiasEmSegundoPlano =>
      Future.value(mockFailed);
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
      late BuildContext contextoCapturado;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              contextoCapturado = context;
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      final casoUsoRastreador = _CasoUsoEnviarFeedbackRastreador();
      final dummyFeedback = UserFeedback(
        text: 'Test text',
        screenshot: Uint8List(0),
      );

      await processFeedbackSubmission(
        contextoCapturado,
        dummyFeedback,
        useCase: casoUsoRastreador,
      );

      expect(casoUsoRastreador.chamadas, 1);
      expect(casoUsoRastreador.ultimoFeedback, same(dummyFeedback));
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
  testWidgets('deve exibir SnackBar de erro de rede se offline (isNetworkDisabled = true)', (WidgetTester tester) async {
    final mockRepo = _criarRepositorioComPicoBaixado();
    final mockSync = _SyncServiceControlado(mockRepo);
    mockSync.networkDisabled = true;

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => handleManualSync(context, mockRepo, mockSync),
            child: const Text('Update'),
          ),
        ),
      ),
    ));

    await tester.tap(find.text('Update'));
    await tester.pump(); // Inicia a snacbkbar

    expect(find.text('Sua versão do Aresta está desatualizada. Atualize para continuar baixando croquis.'), findsOneWidget);
  });

  testWidgets('deve exibir SnackBar de offline se syncStatus for offline', (WidgetTester tester) async {
    final mockRepo = _criarRepositorioComPicoBaixado();
    final mockSync = _SyncServiceControlado(mockRepo);
    mockSync.syncStatus.value = SyncStatus.offline;

    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(extensions: const [AppColors.light]),
      home: Scaffold(
        body: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => handleManualSync(context, mockRepo, mockSync),
            child: const Text('Update'),
          ),
        ),
      ),
    ));

    await tester.tap(find.text('Update'));
    await tester.pumpAndSettle(); // Aguarda os asyncs

    expect(find.text('Sem conexão com a internet.'), findsOneWidget);
  });

  testWidgets('deve exibir SnackBar de falhas se failed.isNotEmpty', (WidgetTester tester) async {
    final mockRepo = _criarRepositorioComPicoBaixado();
    final mockSync = _SyncServiceControlado(mockRepo);
    mockSync.mockFailed = ['Croqui 1'];
    mockSync.syncStatus.value = SyncStatus.updated;

    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(extensions: const [AppColors.light]),
      home: Scaffold(
        body: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => handleManualSync(context, mockRepo, mockSync),
            child: const Text('Update'),
          ),
        ),
      ),
    ));

    await tester.tap(find.text('Update'));
    await tester.pumpAndSettle();

    expect(find.text('Concluído com falhas: Croqui 1'), findsOneWidget);
  });

  testWidgets('deve exibir SnackBar de sucesso se status for updated', (WidgetTester tester) async {
    final mockRepo = _criarRepositorioComPicoBaixado();
    final mockSync = _SyncServiceControlado(mockRepo);
    mockRepo.activeDataset.value = TopoDataset(
      availablePicos: [],
      downloadedPicos: [{'id': 'pico_1', 'nome': 'Pico 1'}],
    );
    mockSync.syncStatus.value = SyncStatus.justUpdated;

    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(extensions: const [AppColors.light]),
      home: Scaffold(
        body: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => handleManualSync(context, mockRepo, mockSync),
            child: const Text('Update'),
          ),
        ),
      ),
    ));

    await tester.tap(find.text('Update'));
    await tester.pumpAndSettle();

    expect(find.text('Croquis foram atualizados!'), findsOneWidget);
  });

  testWidgets('quando downloadedPicos for vazio e status for justUpdated, deve exibir Catálogo atualizado com sucesso!', (WidgetTester tester) async {
    final mockRepo = _criarRepositorioComPicoBaixado();
    final mockSync = _SyncServiceControlado(mockRepo);
    mockRepo.activeDataset.value = TopoDataset(
      availablePicos: [],
      downloadedPicos: [],
    );
    mockSync.syncStatus.value = SyncStatus.justUpdated;

    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(extensions: const [AppColors.light]),
      home: Scaffold(
        body: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => handleManualSync(context, mockRepo, mockSync),
            child: const Text('Update'),
          ),
        ),
      ),
    ));

    await tester.tap(find.text('Update'));
    await tester.pumpAndSettle();

    expect(find.text('Catálogo atualizado com sucesso!'), findsOneWidget);
  });

  testWidgets('quando downloadedPicos for vazio e status for noNewUpdates, deve exibir Catálogo já está atualizado.', (WidgetTester tester) async {
    final mockRepo = _criarRepositorioComPicoBaixado();
    final mockSync = _SyncServiceControlado(mockRepo);
    mockRepo.activeDataset.value = TopoDataset(
      availablePicos: [],
      downloadedPicos: [],
    );
    mockSync.syncStatus.value = SyncStatus.noNewUpdates;

    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(extensions: const [AppColors.light]),
      home: Scaffold(
        body: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => handleManualSync(context, mockRepo, mockSync),
            child: const Text('Update'),
          ),
        ),
      ),
    ));

    await tester.tap(find.text('Update'));
    await tester.pumpAndSettle();

    expect(find.text('Catálogo já está atualizado.'), findsOneWidget);
  });

  testWidgets('não deve exibir SnackBar de resultado quando a sessão experimental expira e é encerrada durante handleManualSync', (WidgetTester tester) async {
    final mockRepo = _criarRepositorioComPicoBaixado();
    final mockSync = _SyncServiceControlado(mockRepo);
    mockRepo.editorDeCroqui.isExperimentalMode.value = true;
    mockSync.onSyncIndex = () {
      // Simula o encerramento automático da sessão experimental durante o syncIndex
      mockRepo.editorDeCroqui.isExperimentalMode.value = false;
      mockSync.syncStatus.value = SyncStatus.updated;
    };

    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(extensions: const [AppColors.light]),
      home: Scaffold(
        body: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => handleManualSync(context, mockRepo, mockSync),
            child: const Text('Update'),
          ),
        ),
      ),
    ));

    await tester.tap(find.text('Update'));
    await tester.pumpAndSettle();

    expect(find.byType(SnackBar), findsNothing);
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

      final repo = _criarRepositorioComPicoBaixado();
      final sync = _SyncServiceControlado(
        repo,
        syncDinamicoService: syncDinamico,
      );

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
      final sync = _SyncServiceControlado(repo);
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
});

}
