// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:frontend/services/http/cliente_http_aresta.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/aresta_api/proto/generated/indice.pb.dart';
import 'package:frontend/services/dataset/modelos/metadados_indice.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/view/function_library/funcoes_home.dart';
import 'package:frontend/view/view_models/home_view_model.dart';
import 'package:frontend/view/view_models/pico_proximo_view_model.dart';
import 'package:frontend/widgets/busca_global.dart';
import 'package:frontend/view/function_library/funcoes_explorar.dart';
import 'package:frontend/widgets/carrossel_picos_proximos.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:geolocator/geolocator.dart';
import '../../fakes/geolocator_platform_fake.dart';
import '../../fakes/telemetria_service_fake.dart';
import '../../fakes/app_logger_fake.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:frontend/main.dart';
import 'package:frontend/navigation/arvore_navegacao.dart';
import 'package:frontend/services/firebase/registro_primeira_visita.dart';

class MockPathProviderPlatform extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  final String tempPath;
  MockPathProviderPlatform(this.tempPath);

  @override
  Future<String?> getApplicationDocumentsPath() async => tempPath;
  @override
  Future<String?> getApplicationSupportPath() async => tempPath;
  @override
  Future<String?> getLibraryPath() async => tempPath;
  @override
  Future<String?> getTemporaryPath() async => '$tempPath/temp_cache';
}

void main() {
  late DatasetRepository mockRepo;
  late EditorDeCroqui mockEditor;
  late SyncService mockSync;
  late HomeViewModel homeViewModel;
  late Directory tempDir;

  setUpAll(() {
    SharedPreferences.setMockInitialValues({});
  });

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    AppLogger.resetForTesting();
    SharedPreferences.setMockInitialValues({});
    RegistroPrimeiraVisita.resetForTesting();
    GeolocatorPlatform.instance = GeolocatorPlatformFake();
    tempDir = await Directory.systemTemp.createTemp('home_fn_test');
    PathProviderPlatform.instance = MockPathProviderPlatform(tempDir.path);

    mockEditor = EditorDeCroqui();
    mockRepo = DatasetRepository(editorDeCroqui: mockEditor);
    mockSync = SyncService(datasetRepository: mockRepo);
    mockSync.syncStatus.value = SyncStatus.updated;
    homeViewModel = HomeViewModel(
      datasetRepo: mockRepo,
      syncService: mockSync,
    );
  });

  tearDown(() async {
    homeViewModel.dispose();
    AppLogger.resetForTesting();
    try {
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    } catch (_) {}
  });

  Widget buildTestableWidget() {
    return MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) {
            return buildHomeBody(
              context,
              homeViewModel,
              (index) {}, // onSwitchTab
            );
          },
        ),
      ),
    );
  }

  testWidgets(
    'buildHomeBody renders the new layout including NearbyCragsCarousel and header buttons',
    (WidgetTester tester) async {
      mockRepo.activeDataset.value = TopoDataset(availablePicos: [], downloadedPicos: []);

      await tester.pumpWidget(buildTestableWidget());
      await tester.pump();

      // O acesso ao Perfil vive exclusivamente na 5ª aba da barra inferior (sem duplicidade no topo da Home)
      expect(find.byKey(const Key('btn_home_perfil')), findsNothing);
      expect(find.byIcon(Icons.settings), findsNothing);
      expect(find.byIcon(Icons.sync), findsOneWidget);
      expect(find.byIcon(Icons.search), findsNWidgets(2));
      expect(find.text('Buscar picos, setores ou vias...'), findsOneWidget);

      // Verify Welcome and H1 text
      expect(find.text('BEM VINDO!'), findsOneWidget);
      expect(find.text('BORA PRA PEDRA?'), findsOneWidget);
      expect(
        find.text(
          'O guia definitivo para facilitar a sua escalada. Explore setores, vias e boulders locais e salve os croquis para acessar totalmente offline.',
        ),
        findsOneWidget,
      );

      // Verify NearbyCragsCarousel exists
      expect(find.byType(NearbyCragsCarousel), findsOneWidget);

      // Verify Guia Rápido em Dark Mode atualizado com as novas ferramentas e atalho de voltar ao início
      expect(find.text('GUIA RÁPIDO DO ARESTA'), findsOneWidget);
      expect(
        find.text('Tudo o que você precisa pra sair do app direto pro paredão.'),
        findsOneWidget,
      );
      expect(find.text('ENCONTRE O PICO'), findsOneWidget);
      expect(find.text('SALVE OFFLINE'), findsOneWidget);
      expect(find.text('CROQUI INTERATIVO'), findsOneWidget);
      expect(find.text('CADERNETA & COMUNIDADE'), findsOneWidget);
      expect(find.text('ATALHO PARA O INÍCIO'), findsOneWidget);
      expect(find.text('COMPARTILHE'), findsOneWidget);
      expect(find.byIcon(Icons.share_outlined), findsOneWidget);

      // Validação do novo layout refinado:
      // 1. Container externo do Guia Rápido tem fundo transparente/cor do app
      final guiaTitleFinder = find.text('GUIA RÁPIDO DO ARESTA');
      final guiaOuterContainerFinder = find.ancestor(
        of: guiaTitleFinder,
        matching: find.byType(Container),
      ).first;
      final Container guiaOuterContainer = tester.widget(guiaOuterContainerFinder);
      final BoxDecoration outerBox = guiaOuterContainer.decoration as BoxDecoration;
      expect(outerBox.color, equals(Colors.transparent));

      // 2. O card de texto (ao redor de 'ENCONTRE O PICO') tem fundo caveShadow e NÃO engloba o ícone
      final stepTitleFinder = find.text('ENCONTRE O PICO');
      final textCardFinder = find.ancestor(
        of: stepTitleFinder,
        matching: find.byType(Container),
      ).first;
      final Container textCard = tester.widget(textCardFinder);
      final BoxDecoration textBox = textCard.decoration as BoxDecoration;
      expect(textBox.color, equals(AppColors.dark.caveShadow));

      // O ícone de busca NÃO é descendente do textCard
      expect(
        find.descendant(of: textCardFinder, matching: find.byIcon(Icons.search)),
        findsNothing,
      );
    },
  );

  testWidgets(
    'appbar permanece visível e fixa fora da rolagem ao rolar a página inicial',
    (WidgetTester tester) async {
      mockRepo.activeDataset.value = TopoDataset(availablePicos: [], downloadedPicos: []);
      await tester.pumpWidget(buildTestableWidget());
      await tester.pump();

      // A AppBar permanece fixa fora de SingleChildScrollView sem botão redundante de perfil
      expect(find.byKey(const Key('btn_home_perfil')), findsNothing);
      expect(
        find.descendant(
          of: find.byType(SingleChildScrollView),
          matching: find.byIcon(Icons.sync),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byType(SingleChildScrollView),
          matching: find.text('ARESTA CLIMB'),
        ),
        findsNothing,
      );

      // Ao rolar a página para baixo
      await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -500));
      await tester.pump();

      // A AppBar continua visível na tela
      expect(find.byKey(const Key('btn_home_perfil')), findsNothing);
      expect(find.byIcon(Icons.settings), findsNothing);
      expect(find.byIcon(Icons.sync), findsOneWidget);
      expect(find.text('ARESTA CLIMB'), findsOneWidget);
    },
  );

  testWidgets(
    'handlePicoSelection dispara telemetria de abrir_croqui exatamente uma vez com origem, modoAcesso, duracaoMs e primeiraVisita',
    (WidgetTester tester) async {
      final mockTelemetry = TelemetriaServiceFake();
      TelemetryService.instance = mockTelemetry;

      final croqui = Croqui(
        id: 'test-pico-1',
        nome: 'Pico Teste 1',
        picos: [Pico(nome: 'Pico Teste 1')],
      );
      final dirDownloads = Directory('${tempDir.path}/downloads/test-pico-1')
        ..createSync(recursive: true);
      File('${dirDownloads.path}/compilado.binarypb')
          .writeAsBytesSync(croqui.writeToBuffer());
      mockRepo.activeDataset.value = TopoDataset(
        availablePicos: [],
        downloadedPicos: [
          const ResumoPico(
            id: 'test-pico-1',
            nome: 'Pico Teste 1',
            local: 'MG',
            isDownloaded: true,
          ),
        ],
      );

      final dummyPico = {'id': 'test-pico-1'};

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Container(),
          ),
        ),
      );

      final context = tester.element(find.byType(Container));

      await tester.runAsync(() async {
        await handlePicoSelection(context, mockRepo, dummyPico, source: 'home');
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(
        mockTelemetry.recordedEvents.where((e) => e == 'acao_croqui').length,
        equals(1),
      );
      expect(
        mockTelemetry.recordedParams['acao_croqui']!['acao'],
        'abrir_croqui',
      );
      expect(mockTelemetry.recordedParams['acao_croqui']!['origem'], 'home');
      expect(
        mockTelemetry.recordedParams['acao_croqui']!['modo_acesso'],
        'offline',
      );
      expect(
        mockTelemetry.recordedParams['acao_croqui']!['detalhe'],
        'offline',
      );
      expect(
        mockTelemetry.recordedParams['acao_croqui']!['primeira_visita'],
        'true',
      );
      expect(
        mockTelemetry.recordedParams['acao_croqui']!['duracao_ms'],
        isA<int>(),
      );

      // Segunda visita ao mesmo pico na mesma sessão: dispara novamente apenas 1 vez,
      // com primeira_visita 'false', camada de resolução 'memoria' e detalhe preservado como 'offline'
      mockTelemetry.clear();
      await tester.runAsync(() async {
        await handlePicoSelection(context, mockRepo, dummyPico, source: 'home');
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(
        mockTelemetry.recordedEvents.where((e) => e == 'acao_croqui').length,
        equals(1),
      );
      expect(
        mockTelemetry.recordedParams['acao_croqui']!['primeira_visita'],
        'false',
      );
      expect(
        mockTelemetry.recordedParams['acao_croqui']!['modo_acesso'],
        'memoria',
      );
      expect(
        mockTelemetry.recordedParams['acao_croqui']!['detalhe'],
        'offline',
      );
    },
  );

  testWidgets(
    'handlePicoSelection registra croqui online na sessao e navega para PicoNode',
    (WidgetTester tester) async {
      final mockTelemetry = TelemetriaServiceFake();
      TelemetryService.instance = mockTelemetry;

      final dummyCroqui = Croqui(
        id: 'pico_online_1',
        nome: 'Pico Online',
        picos: [Pico(nome: 'Pico Online')],
      );

      mockRepo.indiceData.value = Indice(
        croquis: [
          ResumoCroqui(
            id: 'pico_online_1',
            nome: 'Pico Online',
            checksumSha256Croqui: 'hash123',
            caminhoRelativo: 'picos/pico_online_1/compilado.binarypb',
          ),
        ],
      );

      final tempCacheDir = Directory(
        '${(await mockRepo.servicoCroquiOnline.obterDiretorioCache())}/pico_online_1',
      )..createSync(recursive: true);
      File('${tempCacheDir.path}/compilado.binarypb.hash123')
          .writeAsBytesSync(dummyCroqui.writeToBuffer());

      const dummyPico = ResumoPico(
        id: 'pico_online_1',
        nome: 'Pico Online',
        local: '',
        url: 'https://serving.arestaclimb.com/v4/picos/pico_online_1/compilado.binarypb?v=hash123',
        checksum: 'hash123',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: TreeNavigationWrapper(
            key: TreeNavigationWrapper.navKey,
            datasetRepo: mockRepo,
            syncService: mockSync,
          ),
        ),
      );
      await tester.pump();

      final context = tester.element(find.byType(TreeNavigationWrapper));
      await tester.runAsync(() async {
        await handlePicoSelection(
          context,
          mockRepo,
          dummyPico,
          source: 'explorar',
        );
        await Future<void>.delayed(const Duration(milliseconds: 350));
      });

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(
        mockRepo.gerenciadorSessaoOnline.obterCroquiOnline('pico_online_1')?.nome,
        equals('Pico Online'),
      );
      expect(
        TreeNavigationWrapper.navKey.currentState?.treeController.currentNode,
        isA<PicoNode>(),
      );
      expect(
        mockTelemetry.recordedEvents.where((e) => e == 'acao_croqui').length,
        equals(1),
      );
      expect(
        mockTelemetry.recordedParams['acao_croqui']!['modo_acesso'],
        equals('temp_cache'),
      );
      expect(
        mockTelemetry.recordedParams['acao_croqui']!['detalhe'],
        equals('online'),
      );
      expect(
        mockTelemetry.recordedParams['acao_croqui']!['duracao_ms'],
        isA<int>(),
      );
    },
  );

  testWidgets(
    'handlePicoSelection funciona com ResumoPico e dispara telemetria exatamente uma vez',
    (WidgetTester tester) async {
      final mockTelemetry = TelemetriaServiceFake();
      TelemetryService.instance = mockTelemetry;

      final croquiTipado = Croqui(
        id: 'pico-tipado-1',
        nome: 'Pico Tipado',
        picos: [Pico(nome: 'Pico Tipado')],
      );
      mockRepo.gerenciadorSessaoOnline.registrarCroquiOnline(
        'pico-tipado-1',
        croquiTipado,
      );

      const dummyPico = ResumoPico(
        id: 'pico-tipado-1',
        nome: 'Pico Tipado',
        local: 'Local Tipado',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) {
                return ElevatedButton(
                  onPressed: () =>
                      handlePicoSelection(context, mockRepo, dummyPico),
                  child: const Text('Go'),
                );
              },
            ),
          ),
        ),
      );

      await tester.runAsync(() async {
        await tester.tap(find.text('Go'));
        await Future<void>.delayed(const Duration(milliseconds: 350));
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(
        mockTelemetry.recordedEvents.where((e) => e == 'acao_croqui').length,
        equals(1),
      );
      expect(
        mockTelemetry.recordedParams['acao_croqui']!['acao'],
        'abrir_croqui',
      );
      expect(mockTelemetry.recordedParams['acao_croqui']!['origem'], 'home');
    },
  );

  testWidgets(
    'Downloads from activeDataset update Home download cards reactively',
    (WidgetTester tester) async {
      mockRepo.activeDataset.value = TopoDataset(
        availablePicos: [
          {
            'id': 'pico_sync_1',
            'nome': 'Pico Sync',
            'local': 'Local Sync',
            'latitude': -20.0,
            'longitude': -40.0,
          },
        ],
        downloadedPicos: [],
      );

      // Renderiza diretamente o mesmo padrão do NearbyCragsCarousel para evitar
      // dependência em chamadas do Geolocator que rodam infinitamente em testes.
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ValueListenableBuilder<TopoDataset?>(
              valueListenable: mockRepo.activeDataset,
              builder: (context, dataset, child) {
                final isDownloaded =
                    dataset?.downloadedPicos.any(
                      (p) => p.id == 'pico_sync_1',
                    ) ??
                    false;
                return CragCard.deMetadados(
                  metadados: MetadadosIndice(
                    id: 'pico_sync_1',
                    nome: 'Pico Browse',
                  ),
                  isDownloaded: isDownloaded,
                  downloadingCrags: mockSync.downloadingCrags,
                  onDownload: () {},
                  onOpen: () {},
                );
              },
            ),
          ),
        ),
      );

      await tester.pump();

      // No início, não deve estar salvo offline
      expect(find.text('SALVO OFFLINE'), findsNothing);

      // 2. Atualiza para mostrar que foi baixado (simula o fim do download)
      mockRepo.activeDataset.value = TopoDataset(
        availablePicos: mockRepo.activeDataset.value!.availablePicos,
        downloadedPicos: [
          {'id': 'pico_sync_1', 'data': {}},
        ],
      );

      await tester.pump();

      // O widget foi reconstruído e o CragCard mostra salvo offline?
      expect(find.text('SALVO OFFLINE'), findsOneWidget);
    },
  );

  testWidgets(
    'buildHomeBody renders unified search bar regardless of downloaded picos',
    (WidgetTester tester) async {
      mockRepo.activeDataset.value = TopoDataset(
        availablePicos: [],
        downloadedPicos: [],
      );

      await tester.pumpWidget(buildTestableWidget());
      await tester.pump();

      // Search icon is visible in search bar and in quick guide (2 total)
      expect(find.byIcon(Icons.search), findsNWidgets(2));
      expect(find.text('Buscar picos, setores ou vias...'), findsOneWidget);

      mockRepo.activeDataset.value = TopoDataset(
        availablePicos: [],
        downloadedPicos: [{'id': 'pico_1', 'nome': 'Pico 1'}],
      );

      await tester.pump();

      expect(find.byIcon(Icons.search), findsNWidgets(2));
      expect(find.text('Buscar picos, setores ou vias...'), findsOneWidget);

      // Tocar na barra de busca empilha rota de Busca Global com buildFeedbackButton na AppBar
      await tester.tap(find.text('Buscar picos, setores ou vias...'));
      await tester.pumpAndSettle();
      expect(find.byType(GlobalSearch), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.byIcon(Icons.warning_amber_rounded),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'handlePicoSelection para croqui não salvo offline registra apenas logAviso (sem logError/logCrash) e exibe SnackBar contextual com Tentar novamente',
    (WidgetTester tester) async {
      final mockLogger = AppLoggerFake();
      final mockTelemetry = TelemetriaServiceFake();
      AppLogger.instance = mockLogger;
      TelemetryService.instance = mockTelemetry;

      const dummyPico = ResumoPico(
        id: 'pico_offline_nao_salvo',
        nome: 'Pedra Grande',
        local: 'Igarapé - MG',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: const Scaffold(
            body: SizedBox(),
          ),
        ),
      );
      await tester.pump();

      final context = tester.element(find.byType(Scaffold));
      await tester.runAsync(() async {
        await handlePicoSelection(
          context,
          mockRepo,
          dummyPico,
          source: 'explorar',
        );
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(
        find.text('Este croqui ainda não está salvo offline. Conecte-se à internet para abri-lo.'),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.cloud_off_outlined), findsOneWidget);
      expect(find.text('Tentar novamente'), findsOneWidget);

      expect(mockLogger.recordedErrors, isEmpty);
      expect(
        mockLogger.recordedWarnings.any((msg) => msg.contains('pico_offline_nao_salvo')),
        isTrue,
      );
      expect(mockTelemetry.recordedEvents, isNot(contains('acao_croqui')));
    },
  );

  testWidgets(
    'handlePicoSelection reexecuta abertura ao tocar em Tentar novamente na SnackBar',
    (WidgetTester tester) async {
      final mockLogger = AppLoggerFake();
      AppLogger.instance = mockLogger;

      const dummyPico = ResumoPico(
        id: 'pico_retry_1',
        nome: 'Pico Retry',
        local: 'MG',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: TreeNavigationWrapper(
            key: TreeNavigationWrapper.navKey,
            datasetRepo: mockRepo,
            syncService: mockSync,
          ),
        ),
      );
      await tester.pump();

      final context = tester.element(find.byType(TreeNavigationWrapper));

      // 1ª tentativa: sem croqui em memória/cache/rede -> exibe SnackBar
      await tester.runAsync(() async {
        await handlePicoSelection(
          context,
          mockRepo,
          dummyPico,
          source: 'explorar',
        );
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Tentar novamente'), findsOneWidget);

      // Agora o croqui fica disponível (ex: reconectou ou entrou na sessão)
      final croquiCarregado = Croqui(
        id: 'pico_retry_1',
        nome: 'Pico Retry',
        picos: [Pico(nome: 'Pico Retry')],
      );
      mockRepo.gerenciadorSessaoOnline.registrarCroquiOnline('pico_retry_1', croquiCarregado);

      // Toca na SnackBarAction "Tentar novamente"
      await tester.tap(find.text('Tentar novamente'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(
        TreeNavigationWrapper.navKey.currentState?.treeController.currentNode,
        isA<PicoNode>(),
      );
    },
  );

  testWidgets(
    'handlePicoSelection registra logError de integridade quando croqui marcado como salvo offline retorna nulo',
    (WidgetTester tester) async {
      final mockLogger = AppLoggerFake();
      AppLogger.instance = mockLogger;

      mockRepo.activeDataset.value = TopoDataset(
        availablePicos: [],
        downloadedPicos: [
          const ResumoPico(
            id: 'pico_corrompido_local',
            nome: 'Pico Corrompido',
            local: 'MG',
            isDownloaded: true,
          ),
        ],
      );

      const dummyPico = ResumoPico(
        id: 'pico_corrompido_local',
        nome: 'Pico Corrompido',
        local: 'MG',
        isDownloaded: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: const Scaffold(
            body: SizedBox(),
          ),
        ),
      );
      await tester.pump();

      final context = tester.element(find.byType(Scaffold));
      await tester.runAsync(() async {
        await handlePicoSelection(
          context,
          mockRepo,
          dummyPico,
          source: 'meus_croquis',
        );
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(
        find.text('Erro ao abrir o croqui salvo. Tente sincronizar novamente.'),
        findsOneWidget,
      );
      expect(mockLogger.recordedErrors, isNotEmpty);
      expect(
        mockLogger.recordedErrors.any(
          (e) => e['contextMessage'].toString().contains('pico_corrompido_local'),
        ),
        isTrue,
      );
    },
  );

  testWidgets(
    'handlePicoSelection permite abrir múltiplos croquis online consecutivamente após retorno à tela inicial',
    (WidgetTester tester) async {
      final dummyCroqui1 = Croqui(
        id: 'pico_consec_1',
        nome: 'Pico 1',
        picos: [Pico(nome: 'Pico 1')],
      );
      final dummyCroqui2 = Croqui(
        id: 'pico_consec_2',
        nome: 'Pico 2',
        picos: [Pico(nome: 'Pico 2')],
      );

      mockRepo.indiceData.value = Indice(
        croquis: [
          ResumoCroqui(
            id: 'pico_consec_1',
            nome: 'Pico 1',
            checksumSha256Croqui: 'hash1',
            caminhoRelativo: 'picos/pico_consec_1/compilado.binarypb',
          ),
          ResumoCroqui(
            id: 'pico_consec_2',
            nome: 'Pico 2',
            checksumSha256Croqui: 'hash2',
            caminhoRelativo: 'picos/pico_consec_2/compilado.binarypb',
          ),
        ],
      );

      final tempDir1 = Directory(
        '${(await mockRepo.servicoCroquiOnline.obterDiretorioCache())}/pico_consec_1',
      )..createSync(recursive: true);
      File('${tempDir1.path}/compilado.binarypb.hash1')
          .writeAsBytesSync(dummyCroqui1.writeToBuffer());

      final tempDir2 = Directory(
        '${(await mockRepo.servicoCroquiOnline.obterDiretorioCache())}/pico_consec_2',
      )..createSync(recursive: true);
      File('${tempDir2.path}/compilado.binarypb.hash2')
          .writeAsBytesSync(dummyCroqui2.writeToBuffer());

      const pico1 = ResumoPico(
        id: 'pico_consec_1',
        nome: 'Pico 1',
        local: '',
      );
      const pico2 = ResumoPico(
        id: 'pico_consec_2',
        nome: 'Pico 2',
        local: '',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: TreeNavigationWrapper(
            key: TreeNavigationWrapper.navKey,
            datasetRepo: mockRepo,
            syncService: mockSync,
          ),
        ),
      );
      await tester.pump();

      final context = tester.element(find.byType(TreeNavigationWrapper));

      // 1. Abre primeiro pico
      await tester.runAsync(() async {
        await handlePicoSelection(context, mockRepo, pico1, source: 'home');
        await Future<void>.delayed(const Duration(milliseconds: 350));
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(
        TreeNavigationWrapper.navKey.currentState?.treeController.currentNode,
        isA<PicoNode>(),
      );

      // Simula retorno para a Home
      TreeNavigationWrapper.navKey.currentState?.treeController.navigateTo(const HomeNode());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // 2. Abre segundo pico online consecutivamente
      await tester.runAsync(() async {
        await handlePicoSelection(context, mockRepo, pico2, source: 'home');
        await Future<void>.delayed(const Duration(milliseconds: 350));
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(
        TreeNavigationWrapper.navKey.currentState?.treeController.currentNode,
        isA<PicoNode>(),
      );
      final currentNode =
          TreeNavigationWrapper.navKey.currentState?.treeController.currentNode as PicoNode;
      expect(currentNode.cragId, equals('pico_consec_2'));
    },
  );

  group('Cálculo geodésico e formatação compartilhada de distância', () {
    test('calcularPicosMaisProximos com limite nulo retorna todos os picos ordenados por distância', () {
      final picos = List.generate(
        8,
        (i) => MetadadosIndice(
          id: 'pico_$i',
          nome: 'Pico $i',
          localizacao: Coordenada(
            latitude: (-20.0 - i * 0.5 * 10000000).round() + (-200000000 - (-20)),
            longitude: -440000000,
          ),
        ),
      );

      final comLimitePadrao = calcularPicosMaisProximos(
        userLat: -20.0,
        userLon: -44.0,
        picosDisponiveis: picos,
      );
      expect(comLimitePadrao.length, equals(6));

      final semLimite = calcularPicosMaisProximos(
        userLat: -20.0,
        userLon: -44.0,
        picosDisponiveis: picos,
        limite: null,
      );
      expect(semLimite.length, equals(8));
      expect(
        semLimite.take(6).map((p) => p.id).toList(),
        equals(comLimitePadrao.map((p) => p.id).toList()),
      );
    });

    test('formatarDistanciaKm formata distâncias em metros (< 1km) e quilômetros (>= 1km)', () {
      expect(formatarDistanciaKm(null), equals(''));
      expect(formatarDistanciaKm(0.45), equals('450 m'));
      expect(formatarDistanciaKm(1.0), equals('1.0 km'));
      expect(formatarDistanciaKm(12.34), equals('12.3 km'));
    });

    test(
      'calcularPicosMaisProximos inverte a ordem em relação à linha reta quando a malha rodoviária indica contorno de serra',
      () {
        final picos = [
          MetadadosIndice(
            id: 'pico_atras_serra',
            nome: 'Pico Atrás da Serra',
            localizacao: Coordenada(
              latitude: -201350000,
              longitude: -440000000,
            ),
          ),
          MetadadosIndice(
            id: 'pico_acesso_rodovia',
            nome: 'Pico Acesso Rodovia',
            localizacao: Coordenada(
              latitude: -202250000,
              longitude: -440000000,
            ),
          ),
        ];

        final calculadora = CalculadoraDistanciaEstrada(
          nos: const <NoEstrada>[
            NoEstrada(
              noOsmId: 1,
              latitude: -20.0010,
              longitude: -44.0000,
              distanciasPorCroquiMetros: <String, int>{
                'pico_atras_serra': 62000,
                'pico_acesso_rodovia': 28000,
              },
            ),
          ],
        );

        final resultado = calcularPicosMaisProximos(
          userLat: -20.0000,
          userLon: -44.0000,
          picosDisponiveis: picos,
          calculadoraDistancia: calculadora,
        );

        expect(resultado.map((p) => p.id).toList(), <String>[
          'pico_acesso_rodovia',
          'pico_atras_serra',
        ]);
        expect(resultado.first.distanciaKm, closeTo(28.14, 0.2));
        expect(resultado.last.distanciaKm, closeTo(62.14, 0.2));
      },
    );

    test(
      'calcularPicosMaisProximos aceita ResumoPico, Map, MetadadosIndice com croquiUid e desempata por nome em ordem alfabética',
      () {
        final picos = <dynamic>[
          const ResumoPico(
            id: 'resumo_z',
            nome: 'Zeta Pico',
            local: 'MG',
            latitude: -20.01,
            longitude: -44.00,
          ),
          <String, dynamic>{
            'id': 'mapa_a',
            'nome': 'Alfa Pico',
            'latitude': -20.01,
            'longitude': -44.00,
          },
          ResumoCroqui(
            id: '',
            croquiUid: 'uid_apenas',
            nome: 'Beta Pico',
            localizacao: Coordenada(
              latitude: -200200000,
              longitude: -440000000,
            ),
          ),
          'item_invalido_ignorado',
        ];

        final resultado = calcularPicosMaisProximos(
          userLat: -20.00,
          userLon: -44.00,
          picosDisponiveis: picos,
        );

        expect(resultado.length, equals(3));
        // Mesma coordenada (-20.01, -44.00): Alfa Pico vem antes de Zeta Pico
        expect(resultado[0].nome, equals('Alfa Pico'));
        expect(resultado[1].nome, equals('Zeta Pico'));
        expect(resultado[2].nome, equals('Beta Pico'));
      },
    );

    testWidgets(
      'buildHomeBody abre GlobalSearch ao tocar na barra de busca, aceita HomeViewModel diretamente e aciona onVerMais',
      (WidgetTester tester) async {
        mockRepo.activeDataset.value = TopoDataset(
          availablePicos: [],
          downloadedPicos: [],
        );
        final vm = HomeViewModel(
          datasetRepo: mockRepo,
          syncService: mockSync,
        );
        addTearDown(vm.dispose);

        int? abaSelecionada;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => buildHomeBody(
                  context,
                  vm,
                  (int idx) => abaSelecionada = idx,
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        final carrossel = tester.widget<NearbyCragsCarousel>(
          find.byType(NearbyCragsCarousel),
        );
        carrossel.onVerMais?.call();
        expect(abaSelecionada, equals(1));

        await tester.tap(find.text('Buscar picos, setores ou vias...'));
        await tester.pumpAndSettle();

        expect(find.byType(GlobalSearch), findsOneWidget);
      },
    );

    testWidgets(
      'barra de busca da Home abre GlobalSearch no Root Navigator e botão Voltar do sistema fecha a busca sem minimizar na raiz',
      (WidgetTester tester) async {
        mockRepo.activeDataset.value = TopoDataset(
          availablePicos: [],
          downloadedPicos: [],
        );
        final tree = TreeNavigationController();

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: mockRepo,
              syncService: mockSync,
              treeController: tree,
            ),
          ),
        );
        await tester.pump();

        await tester.tap(find.text('Buscar picos, setores ou vias...'));
        await tester.pumpAndSettle();
        expect(find.byType(GlobalSearch), findsOneWidget);
        expect(tree.currentNode, isA<HomeNode>());

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        expect(find.byType(GlobalSearch), findsNothing);
        expect(tree.currentNode, isA<HomeNode>());

        // Sem croquis baixados: seção Salvos Offline fica oculta
        expect(
          find.byKey(const Key('secao_croquis_salvos_home')),
          findsNothing,
        );

        // Ao baixar 1 croqui: seção aparece reativamente, toque no card registra origem 'home_salvos_offline'
        // e "VER TODOS ->" empilha MeusCroquisNode
        final mockTelemetry = TelemetriaServiceFake();
        TelemetryService.instance = mockTelemetry;
        final croquiSalvo = Croqui(
          id: 'serra_cipo',
          nome: 'Serra do Cipó',
          picos: [Pico(nome: 'Serra do Cipó', estado: 'MG')],
        );
        final dirSalvo = Directory('${tempDir.path}/downloads/serra_cipo')
          ..createSync(recursive: true);
        File('${dirSalvo.path}/compilado.binarypb')
            .writeAsBytesSync(croquiSalvo.writeToBuffer());
        mockRepo.activeDataset.value = TopoDataset(
          availablePicos: [],
          croquisBaixados: [croquiSalvo],
          downloadedPicos: [croquiSalvo.paraResumoPico()],
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('secao_croquis_salvos_home')),
          findsOneWidget,
        );
        await tester.runAsync(() async {
          await tester.tap(
            find.byKey(const Key('card_home_croqui_salvo_serra_cipo')),
          );
          await Future<void>.delayed(const Duration(milliseconds: 50));
        });
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(
          mockTelemetry.recordedParams['acao_croqui']?['origem'],
          equals('home_salvos_offline'),
        );
        expect(
          mockTelemetry.recordedParams['acao_croqui']?['detalhe'],
          equals('offline'),
        );

        tree.navigateTo(const HomeNode());
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const Key('btn_home_ver_todos_croquis_salvos')),
        );
        await tester.pumpAndSettle();
        expect(tree.currentNode, isA<MeusCroquisNode>());
      },
    );

    testWidgets(
      'handlePicoSelection aceita CardCroquiViewModel, PicoProximoViewModel, MetadadosIndice, String e ignora id vazio',
      (WidgetTester tester) async {
        final mockTelemetry = TelemetriaServiceFake();
        TelemetryService.instance = mockTelemetry;

        for (final idValido in ['id_proximo_vm', 'id_meta', 'id_string_direta']) {
          mockRepo.gerenciadorSessaoOnline.registrarCroquiOnline(
            idValido,
            Croqui(
              id: idValido,
              nome: idValido,
              picos: [Pico(nome: idValido)],
            ),
          );
        }

        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(body: SizedBox()),
          ),
        );
        final context = tester.element(find.byType(Scaffold));

        await tester.runAsync(() async {
          await handlePicoSelection(context, mockRepo, '');
          expect(mockTelemetry.recordedEvents, isEmpty);

          final proximoVm = PicoProximoViewModel.deValores(
            id: 'id_proximo_vm',
            nome: 'Proximo VM',
            localizacao: 'MG',
            caminhoMiniatura: '',
            distanciaKm: 1.0,
            estaBaixado: false,
          );
          await handlePicoSelection(
            context,
            mockRepo,
            proximoVm.paraCardCroquiViewModel(),
          );
          await handlePicoSelection(
            context,
            mockRepo,
            proximoVm,
          );
          await handlePicoSelection(
            context,
            mockRepo,
            MetadadosIndice(id: 'id_meta', nome: 'Meta'),
          );
          await handlePicoSelection(context, mockRepo, 'id_string_direta');
          await Future<void>.delayed(const Duration(milliseconds: 350));
        });
        await tester.pump();
        await tester.pump();

        // Verifica que o diálogo de carregamento (CircularProgressIndicator) é exibido durante a abertura
        final liberarRede = Completer<http.Response>();
        final clienteLento = ClienteHttpAresta.paraTestes(
          MockClient((_) => liberarRede.future),
        );
        final repoLento = DatasetRepository(
          editorDeCroqui: mockEditor,
          servicoCroquiOnline: ServicoCroquiOnline(
            client: clienteLento,
            sessaoOnline: mockRepo.gerenciadorSessaoOnline,
          ),
        );
        repoLento.indiceData.value = Indice(
          croquis: [
            ResumoCroqui(
              id: 'id_com_dialog',
              nome: 'Pico Dialog',
              caminhoRelativo: 'picos/id_com_dialog/compilado.binarypb',
            ),
          ],
        );

        late Future<void> futuroDialog;
        await tester.runAsync(() async {
          futuroDialog = handlePicoSelection(
            context,
            repoLento,
            'id_com_dialog',
          );
          await Future<void>.delayed(const Duration(milliseconds: 30));
        });
        await tester.pump();
        expect(find.byType(CircularProgressIndicator), findsOneWidget);

        await tester.runAsync(() async {
          liberarRede.complete(http.Response('Not Found', 404));
          await futuroDialog;
        });
        await tester.pump();

        // 4 aberturas bem-sucedidas (1 evento cada); a 5ª falhou com 404 e não dispara abrir_croqui
        expect(mockTelemetry.recordedEvents.length, equals(4));
      },
    );

    test(
      'compararPicosPorProximidade prioriza picos com duracaoMinutos e desempata por distância quando minutos empatam',
      () {
        final comTempoCurto = PicoProximo(
          pico: {'id': 'a', 'nome': 'Alfa'},
          distanciaKm: 25.0,
          duracaoMinutos: 30,
        );
        final comTempoEmpatadoMaisPerto = PicoProximo(
          pico: {'id': 'b', 'nome': 'Beta'},
          distanciaKm: 18.0,
          duracaoMinutos: 30,
        );
        final comTempoLongo = PicoProximo(
          pico: {'id': 'c', 'nome': 'Gama'},
          distanciaKm: 12.0,
          duracaoMinutos: 55,
        );
        final semTempo = PicoProximo(
          pico: {'id': 'd', 'nome': 'Delta'},
          distanciaKm: 5.0,
        );

        expect(compararPicosPorProximidade(comTempoCurto, semTempo), lessThan(0));
        expect(compararPicosPorProximidade(semTempo, comTempoCurto), greaterThan(0));
        expect(compararPicosPorProximidade(comTempoCurto, comTempoLongo), lessThan(0));
        expect(
          compararPicosPorProximidade(comTempoEmpatadoMaisPerto, comTempoCurto),
          lessThan(0),
        );
      },
    );

    testWidgets(
      'handlePicoSelection bloqueia botão Voltar durante carregamento e remove apenas sua DialogRoute via removeRoute mesmo se o contexto chamador desmontar',
      (WidgetTester tester) async {
        final liberarRede = Completer<http.Response>();
        final croquiRemoto = Croqui(
          id: 'pico_blindado',
          nome: 'Pico Blindado',
          picos: [Pico(nome: 'Pico Blindado')],
        );
        final clienteLento = ClienteHttpAresta.paraTestes(
          MockClient((_) => liberarRede.future),
        );
        final repoLento = DatasetRepository(
          editorDeCroqui: mockEditor,
          servicoCroquiOnline: ServicoCroquiOnline(
            client: clienteLento,
            sessaoOnline: mockRepo.gerenciadorSessaoOnline,
          ),
        );
        repoLento.indiceData.value = Indice(
          croquis: [
            ResumoCroqui(
              id: 'pico_blindado',
              nome: 'Pico Blindado',
              caminhoRelativo: 'picos/pico_blindado/compilado.binarypb',
            ),
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: repoLento,
              syncService: mockSync,
            ),
          ),
        );
        await tester.pump();

        // Monta um widget efêmero cujo BuildContext será desmontado enquanto getCroqui ainda aguarda
        final mostrarEfemero = ValueNotifier<bool>(true);
        addTearDown(mostrarEfemero.dispose);
        final navRaiz = Navigator.of(
          tester.element(find.byType(TreeNavigationWrapper)),
          rootNavigator: true,
        );
        late BuildContext ctxModalEfemero;
        final rotaModal = MaterialPageRoute<void>(
          builder: (_) => ValueListenableBuilder<bool>(
            valueListenable: mostrarEfemero,
            builder: (_, ativo, _) {
              if (!ativo) return const SizedBox.shrink();
              return Builder(
                builder: (ctx) {
                  ctxModalEfemero = ctx;
                  return const Scaffold(body: Text('Rota Efemera'));
                },
              );
            },
          ),
        );
        unawaited(navRaiz.push(rotaModal));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Rota Efemera'), findsOneWidget);

        late Future<void> futuroSelecao;
        await tester.runAsync(() async {
          futuroSelecao = handlePicoSelection(
            ctxModalEfemero,
            repoLento,
            'pico_blindado',
            source: 'busca_global',
          );
          await Future<void>.delayed(const Duration(milliseconds: 20));
        });
        await tester.pump();

        // 1. Spinner visível e protegido contra botão Voltar (PopScope(canPop: false))
        expect(find.byType(CircularProgressIndicator), findsWidgets);
        await tester.binding.handlePopRoute();
        await tester.pump();
        expect(find.byType(CircularProgressIndicator), findsWidgets);

        // 2. Desmonta o contexto chamador ANTES do término de getCroqui
        mostrarEfemero.value = false;
        navRaiz.removeRoute(rotaModal);
        await tester.pump();
        expect(ctxModalEfemero.mounted, isFalse);

        // 3. Libera a rede: o spinner DEVE ser removido (sem travar a tela nem dar pop na rota raiz '/') e navegar para PicoNode!
        await tester.runAsync(() async {
          liberarRede.complete(
            http.Response.bytes(croquiRemoto.writeToBuffer(), 200),
          );
          await futuroSelecao;
          await Future<void>.delayed(const Duration(milliseconds: 350));
        });
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.byType(TreeNavigationWrapper), findsOneWidget);
        expect(
          TreeNavigationWrapper.currentTreeController?.currentNode,
          isA<PicoNode>(),
        );

        // Exercita acionarAberturaPicoHome com Tentar novamente na SnackBar
        mockRepo.activeDataset.value = ConjuntoDadosCroqui.vazio();
        final homeVm = HomeViewModel(
          datasetRepo: mockRepo,
          syncService: mockSync,
        );
        addTearDown(homeVm.dispose);
        await tester.pumpWidget(
          MaterialApp(
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: mockRepo,
              syncService: mockSync,
            ),
          ),
        );
        await tester.pump();
        final ctxHome = tester.element(find.byType(TreeNavigationWrapper));
        await tester.runAsync(
          () => acionarAberturaPicoHome(
            ctxHome,
            homeVm,
            'pico_home_retry',
            origem: 'home',
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        mockRepo.gerenciadorSessaoOnline.registrarCroquiOnline(
          'pico_home_retry',
          Croqui(
            id: 'pico_home_retry',
            nome: 'Pico Home Retry',
            picos: [Pico(nome: 'Pico Home Retry')],
          ),
        );
        await tester.tap(find.text('Tentar novamente'));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 5));
      },
    );
  });
}
