// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/aresta_api/proto/generated/dinamico.pb.dart';
import 'package:frontend/aresta_api/proto/generated/indice.pb.dart';
import 'package:frontend/navigation/arvore_navegacao.dart';
import 'package:frontend/navigation/wrapper_navegacao_arvore.dart';
import 'package:frontend/pages/explorar.dart';
import 'package:frontend/services/clima/armazenamento_clima_local.dart';
import 'package:frontend/data/modelos/modelos_clima_pico.dart';
import 'package:frontend/services/clima/servico_clima_altimetria.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/services/http/armazem_artefato_sha256.dart';
import 'package:frontend/services/http/buscador_indice_etag.dart';
import 'package:frontend/services/http/cliente_http_aresta.dart';
import 'package:frontend/services/http/sync_armazenamento.dart';
import 'package:frontend/services/http/sync_dinamico_service.dart';
import 'package:frontend/services/http/sync_rede.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:frontend/services/preferencias/controlador_exploracao_clima_beta.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/view/view_models/card_croqui_view_model.dart';
import 'package:frontend/view/view_models/explorar_view_model.dart';
import 'package:frontend/widgets/card_pico.dart';
import 'package:frontend/widgets/explorar/barra_busca_filtros_explorar.dart';
import 'package:frontend/widgets/explorar/gaveta_deslizante_explorar.dart';
import 'package:frontend/widgets/explorar/lista_catalogo_explorar_classica.dart';
import 'package:frontend/widgets/explorar/malha_relevo_lod.dart';
import 'package:frontend/widgets/explorar/superficie_globo_explorar.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../fakes/cliente_clima_altimetria_fake.dart';
import '../mocks/mock_geolocator_platform.dart';
import '../mocks/mock_telemetria.dart';

class FakeDatasetRepository extends DatasetRepository {
  FakeDatasetRepository({
    required super.editorDeCroqui,
    required super.repositorioCatalogo,
  });

  @override
  Future<void> init({bool force = false}) async {}

  @override
  Future<Croqui?> getCroqui(
    String id, {
    bool indiceJaSincronizado = false,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 80));
    return null;
  }
}

class FakeSyncService extends SyncService {
  FakeSyncService(DatasetRepository repo, {super.syncDinamicoService})
      : super(datasetRepository: repo);
  bool mockResult = true;
  bool downloadCragCalled = false;
  bool syncIndexCalled = false;
  bool forceBypassCacheUsed = false;

  @override
  Future<bool> downloadCrag(
    ResumoCroqui resumo, {
    Future<void> Function()? antesDeIniciar,
  }) async {
    await antesDeIniciar?.call();
    downloadCragCalled = true;
    return mockResult;
  }

  @override
  Future<List<String>> syncIndex({
    bool auto = true,
    bool forceBypassCache = false,
  }) async {
    syncIndexCalled = true;
    forceBypassCacheUsed = forceBypassCache;
    syncStatus.value = SyncStatus.justUpdated;
    return [];
  }
}

void main() {
  sqfliteFfiInit();
  late Directory dirTemp;
  late RepositorioCatalogo catalogo;
  late FakeDatasetRepository mockRepo;
  late FakeSyncService mockSync;
  late EditorDeCroqui mockEditor;
  late MockTelemetryService mockTelemetry;
  late ServicoClimaAltimetria servicoClima;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    dirTemp = await Directory.systemTemp.createTemp('explorar_page_test_');
    catalogo = RepositorioCatalogo(
      fabricaBanco: databaseFactoryFfi,
      provedorCaminhoBanco: () async => '${dirTemp.path}/catalogo.db',
    );
    mockEditor = EditorDeCroqui();
    mockRepo = FakeDatasetRepository(
      editorDeCroqui: mockEditor,
      repositorioCatalogo: catalogo,
    );
    mockSync = FakeSyncService(mockRepo);
    mockTelemetry = MockTelemetryService();
    TelemetryService.instance = mockTelemetry;

    servicoClima = ServicoClimaAltimetria(
      armazenamento: ArmazenamentoClimaLocal(
        provedorDiretorioBase: () async => dirTemp.path,
      ),
      fonteRemota: ClienteClimaAltimetriaFake(
        snapshotInicial: SnapshotClimaAltimetria(
          geradoEm: DateTime.utc(2026, 11, 25, 12),
          bolhasChuva: const [
            BolhaChuvaRegional(
              id: 'frente_mg',
              latitude: -20.07,
              longitude: -44.32,
              intensidadeMmHora: 4.5,
              deslocamentoRumoGraus: 45.0,
              deslocamentoKmh: 20.0,
              deslocamentoMedido: true,
              contornoExterno: [
                PontoContornoGeo(longitude: -44.6, latitude: -20.3),
                PontoContornoGeo(longitude: -44.0, latitude: -20.3),
                PontoContornoGeo(longitude: -44.3, latitude: -19.8),
              ],
            ),
          ],
          altimetriaPorPico: const {
            'br_mg_igarape': CotaAltimetricaPico(
              altitudeBaseMetros: 960,
              altitudePicoMetros: 1430,
            ),
          },
        ),
        historicoInicial: [
          RegistroHistoricoChuvaPico(
            picoId: 'br_mg_igarape',
            data: DateTime.utc(2026, 11, 24),
            status: StatusMedicaoChuva.medido,
            milimetros: 20.0,
          ),
        ],
      ),
      relogioUtc: () => DateTime.utc(2026, 11, 25, 14),
    );
    await servicoClima.inicializar();
    await servicoClima.sincronizarSeNecessario();
  });

  tearDown(() async {
    servicoClima.dispose();
    await catalogo.fechar();
    if (await dirTemp.exists()) {
      try {
        await dirTemp.delete(recursive: true);
      } catch (_) {}
    }
  });

  ExplorarViewModel criarVm({bool betaAtivo = true}) => ExplorarViewModel(
        repositorioDataset: mockRepo,
        servicoSincronizacao: mockSync,
        telemetria: mockTelemetry,
        servicoClima: servicoClima,
        preferenciaBeta: ControladorExploracaoClimaBeta.criarIsolado(
          ativoInicial: betaAtivo,
        ),
      );

  Future<ExplorarViewModel> criarVmAssincrono(
    WidgetTester tester, {
    bool betaAtivo = true,
  }) async {
    late ExplorarViewModel vm;
    await tester.runAsync(() async {
      vm = criarVm(betaAtivo: betaAtivo);
      await Future<void>.delayed(const Duration(milliseconds: 25));
    });
    addTearDown(vm.dispose);
    return vm;
  }

  testWidgets(
    'ExplorarPage inicia por padrao na lista classica com a nova barra de filtros (beta=false) e aciona callbacks de abrir, baixar, sincronizar e trocar serving',
    (WidgetTester tester) async {
      mockEditor.isExperimentalMode.value = true;
      mockRepo.activeDataset.value = ConjuntoDadosCroqui(
        metadadosDisponiveis: [
          ResumoCroqui(id: 'pico_1', nome: 'Pico Classico'),
        ],
        croquisBaixados: [
          Croqui(
            id: 'pico_1',
            nome: 'Pico Classico',
          ),
        ],
      );
      mockRepo.indiceData.value = Indice()
        ..croquis.add(
          ResumoCroqui()
            ..id = 'pico_1'
            ..nome = 'Pico Classico',
        );

      final vmClassico = await criarVmAssincrono(tester, betaAtivo: false);
      await tester.pumpWidget(MaterialApp(home: ExplorarPage(viewModel: vmClassico)));
      await tester.pumpAndSettle();

      expect(find.byType(ListaCatalogoExplorarClassica), findsOneWidget);
      expect(
        find.byKey(const Key('botao_ver_no_mapa_classico')),
        findsOneWidget,
      );
      expect(find.byType(SuperficieGloboExplorar), findsNothing);
      expect(find.byType(GavetaDeslizanteExplorar), findsNothing);
      expect(find.byType(BarraBuscaFiltrosExplorar), findsOneWidget);

      mockSync.mockResult = true;
      final card = tester.widget<CragCard>(find.byType(CragCard).first);
      card.onDownload();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(mockSync.downloadCragCalled, isTrue);
      expect(find.textContaining('baixado'), findsOneWidget);

      await tester.tap(find.byTooltip('Sincronizar com serving'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Trocar serving'));
      await tester.pumpAndSettle();
      expect(find.text('Trocar serving'), findsWidgets);
      Navigator.of(tester.element(find.byType(AlertDialog))).pop();
      await tester.pumpAndSettle();

      vmClassico.atualizarLocalizacaoUsuario(-19.92, -43.94);
      vmClassico.selecionarCroquiNaBuscaComLocalizacao('pico_1');
      await tester.pumpAndSettle();

      card.onOpen?.call();
      await tester.pumpAndSettle();

      // Alternar o toggle beta em tempo real monta o Globo 3D e, ao desligar novamente, descarta a cena 3D e volta para a lista clássica
      final prefCompartilhada = ControladorExploracaoClimaBeta.criarIsolado(
        ativoInicial: false,
      );
      late ExplorarViewModel vmAlternancia;
      await tester.runAsync(() async {
        await MalhaGeograficaGlobo.carregarDoAssetBundle();
        await TexturaGloboNasa.carregarDoAssetBundle();
        vmAlternancia = ExplorarViewModel(
          repositorioDataset: mockRepo,
          servicoSincronizacao: mockSync,
          telemetria: mockTelemetry,
          servicoClima: servicoClima,
          preferenciaBeta: prefCompartilhada,
        );
        await Future<void>.delayed(const Duration(milliseconds: 25));
      });
      addTearDown(vmAlternancia.dispose);

      await tester.pumpWidget(
        MaterialApp(home: ExplorarPage(viewModel: vmAlternancia)),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ListaCatalogoExplorarClassica), findsOneWidget);
      expect(find.byType(SuperficieGloboExplorar), findsNothing);

      await tester.runAsync(() async {
        await prefCompartilhada.definirAtivo(true);
      });
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 60)),
      );
      await tester.pump();
      expect(find.byType(SuperficieGloboExplorar), findsOneWidget);
      expect(find.byType(ListaCatalogoExplorarClassica), findsNothing);
      expect(find.byKey(const Key('botao_ver_no_mapa_classico')), findsNothing);

      await tester.runAsync(() async {
        await prefCompartilhada.definirAtivo(false);
      });
      await tester.pumpAndSettle();
      expect(find.byType(ListaCatalogoExplorarClassica), findsOneWidget);
      expect(
        find.byKey(const Key('botao_ver_no_mapa_classico')),
        findsOneWidget,
      );
      expect(find.byType(SuperficieGloboExplorar), findsNothing);

      // Tocar em VER NO MAPA na lista clássica navega para MapaGlobalNode levando os picoIds filtrados
      final treeCtrl = TreeNavigationController(
        estadoInicial: const ArvoreNavegacao(noAtual: BrowseNode(HomeNode())),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: TreeNavigationWrapper(
            key: TreeNavigationWrapper.navKey,
            datasetRepo: mockRepo,
            syncService: mockSync,
            treeController: treeCtrl,
            child: ExplorarPage(viewModel: vmAlternancia),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('botao_ver_no_mapa_classico')));
      await tester.pumpAndSettle();
      expect(treeCtrl.currentNode, isA<MapaGlobalNode>());
      expect((treeCtrl.currentNode as MapaGlobalNode).picoIds, ['pico_1']);
    },
  );

  testWidgets('ExplorarPage exibe estado carregando quando dataset e nulo e SnackBars de download (Map, Card e String)', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() => MalhaGeograficaGlobo.carregarDoAssetBundle());
    mockRepo.activeDataset.value = null;
    final vm = await criarVmAssincrono(tester);

    await tester.pumpWidget(MaterialApp(home: ExplorarPage(viewModel: vm)));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    mockRepo.activeDataset.value = TopoDataset(
      availablePicos: [
        {'id': 'pico_1', 'nome': 'Pico Teste', 'url': 'fake.url'},
      ],
      downloadedPicos: [],
    );
    mockRepo.indiceData.value = Indice()
      ..croquis.add(
        ResumoCroqui()
          ..id = 'pico_1'
          ..nome = 'Pico Teste',
      );
    await tester.pumpAndSettle();

    expect(find.byType(SuperficieGloboExplorar), findsOneWidget);
    expect(find.byType(GavetaDeslizanteExplorar), findsOneWidget);
    expect(find.byType(BarraBuscaFiltrosExplorar), findsOneWidget);

    final browse = tester.widget<ExplorarPage>(find.byType(ExplorarPage));
    final element = tester.element(find.byType(ExplorarPage));

    // Sucesso via Map
    mockSync.mockResult = true;
    await browse.baixarPicoComFeedback(element, {'id': 'pico_1', 'nome': 'Pico Teste'});
    await tester.pumpAndSettle();
    expect(find.text('Pico Teste baixado'), findsOneWidget);

    // Falha via CardCroquiViewModel e via String
    mockSync.mockResult = false;
    await browse.baixarPicoComFeedback(
      element,
      const CardCroquiViewModel.deValores(
        id: 'pico_1',
        titulo: '',
        textoEstatisticas: '',
        caminhoMiniatura: '',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Falha ao baixar Pico'), findsOneWidget);

    await browse.baixarPicoComFeedback(element, 'pico_1');
    await tester.pumpAndSettle();
    expect(find.text('Falha ao baixar Pico'), findsOneWidget);
  });

  testWidgets('ExplorarPage filtra por busca, abre croqui baixado e voa no globo ao focar pico na lista ou tocar no mapa', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 820));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.runAsync(() => MalhaGeograficaGlobo.carregarDoAssetBundle());

    mockRepo.activeDataset.value = ConjuntoDadosCroqui(
      metadadosDisponiveis: [
        ResumoCroqui(
          id: 'br_mg_igarape',
          nome: 'Pedra Grande',
          localizacao: Coordenada(latitude: -200700000, longitude: -443200000),
        ),
        ResumoCroqui(
          id: 'br_rj_urca',
          nome: 'Pão de Açúcar',
          localizacao: Coordenada(latitude: -229500000, longitude: -431600000),
        ),
      ],
      croquisBaixados: [Croqui(id: 'br_mg_igarape', nome: 'Pedra Grande')],
    );

    final vm = await criarVmAssincrono(tester);

    await tester.pumpWidget(MaterialApp(home: ExplorarPage(viewModel: vm)));
    await tester.pumpAndSettle();

    expect(find.text('PEDRA GRANDE'), findsOneWidget);
    expect(find.text('PÃO DE AÇÚCAR'), findsOneWidget);

    // Alerta conservador de chuva próxima aparece apenas para Pedra Grande
    expect(find.byKey(const Key('alerta_umidade_br_mg_igarape')), findsOneWidget);
    expect(find.byKey(const Key('alerta_umidade_br_rj_urca')), findsNothing);

    // Botão opcional de Clima e Fogo no Mapa inicia desligado e exige confirmação do aviso de uso
    expect(vm.radarClimaMapaAtivo, isFalse);
    expect(find.byKey(const Key('camada_atmosfera_clima_globo')), findsNothing);
    await tester.tap(find.byKey(const Key('botao_camada_clima_mapa')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('dialogo_aviso_precisao_clima')), findsOneWidget);
    await tester.tap(find.byKey(const Key('botao_confirmar_aviso_clima')));
    await tester.pump();
    expect(vm.radarClimaMapaAtivo, isTrue);
    expect(find.byKey(const Key('camada_atmosfera_clima_globo')), findsOneWidget);
    await tester.tap(find.byKey(const Key('botao_camada_clima_mapa')));
    await tester.pumpAndSettle();
    expect(vm.radarClimaMapaAtivo, isFalse);
    expect(find.byKey(const Key('camada_atmosfera_clima_globo')), findsNothing);

    // Toque no botao de foco no globo no card dispara voo parabolico
    await tester.tap(find.byKey(const Key('botao_ver_no_globo_br_mg_igarape')));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 45));
    }
    expect(vm.picoSelecionadoId, equals('br_mg_igarape'));

    // Toque em card nao baixado tenta abrir diretamente no modo exploracao online (sem auto-download)
    mockSync.downloadCragCalled = false;
    await tester.ensureVisible(find.text('PÃO DE AÇÚCAR'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('PÃO DE AÇÚCAR'));
    await tester.pump();
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpAndSettle();
    expect(mockSync.downloadCragCalled, isFalse);
    expect(
      find.textContaining('ainda não está salvo offline'),
      findsOneWidget,
    );
    ScaffoldMessenger.of(tester.element(find.byType(ExplorarPage)))
        .clearSnackBars();
    await tester.pumpAndSettle();

    // Pesquisa filtra lista e marcadores do globo
    await tester.enterText(find.byType(TextField), 'Pedra');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();

    expect(find.text('PEDRA GRANDE'), findsOneWidget);
    expect(find.text('PÃO DE AÇÚCAR'), findsNothing);

    // Toque no card baixado abre o croqui
    await tester.tap(find.text('PEDRA GRANDE'));
    await tester.pump();
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets(
    'ExplorarPage ordena por Mais proximos, Alfabetico (A-Z) e Mais escaladas pelo modal unificado e exibe badges de distancia',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 860));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.runAsync(() => MalhaGeograficaGlobo.carregarDoAssetBundle());

      mockRepo.activeDataset.value = TopoDataset(
        availablePicos: [
          {
            'id': 'pico_c',
            'nome': 'C Pico',
            'latitude': -20.01,
            'longitude': -44.01,
            'estatisticas': {'totalVias': 10},
          },
          {
            'id': 'pico_a',
            'nome': 'A Pico',
            'latitude': -21.0,
            'longitude': -45.0,
            'estatisticas': {'totalVias': 5},
          },
          {
            'id': 'pico_b',
            'nome': 'B Pico',
            'latitude': -20.5,
            'longitude': -44.5,
            'estatisticas': {'totalVias': 50},
          },
        ],
        downloadedPicos: [],
      );
      mockRepo.indiceData.value = Indice();

      final vm = (await criarVmAssincrono(tester))
        ..atualizarLocalizacaoUsuario(-20.0, -44.0);

      await tester.pumpWidget(MaterialApp(home: ExplorarPage(viewModel: vm)));
      await tester.pumpAndSettle();

      // Expande a gaveta para Lista para inspecionar os 3 cards simultaneamente
      await tester.tap(find.byKey(const Key('encaixe_gaveta_lista')));
      await tester.pumpAndSettle();

      double getPos(String text) => tester.getTopLeft(find.text(text)).dy;

      expect(getPos('C PICO') < getPos('B PICO'), isTrue);
      expect(getPos('B PICO') < getPos('A PICO'), isTrue);
      expect(find.byIcon(Icons.place), findsNWidgets(3));

      // Abre modal de Filtros e Ordenacao e seleciona Alfabetico (A-Z)
      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pumpAndSettle();
      mockTelemetry.clear();
      await tester.tap(find.text('Alfabético (A-Z)'));
      await tester.pump();
      await tester.tap(find.byKey(const Key('botao_aplicar_filtros_explorar')));
      await tester.pumpAndSettle();

      expect(mockTelemetry.recordedEvents, contains('alterar_ordenacao'));
      expect(getPos('A PICO') < getPos('B PICO'), isTrue);
      expect(getPos('B PICO') < getPos('C PICO'), isTrue);

      // Seleciona Mais escaladas
      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mais escaladas'));
      await tester.pump();
      await tester.tap(find.byKey(const Key('botao_aplicar_filtros_explorar')));
      await tester.pumpAndSettle();

      expect(getPos('B PICO') < getPos('C PICO'), isTrue);
      expect(getPos('C PICO') < getPos('A PICO'), isTrue);
    },
  );

  testWidgets(
    'ExplorarPage rola ate o 7o pico, sincroniza serving e expoe botao de trocar serving em modo experimental',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 820));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.runAsync(() => MalhaGeograficaGlobo.carregarDoAssetBundle());

      final picos = List.generate(10, (i) {
        return ResumoCroqui(
          id: 'br_mg_pico_$i',
          nome: 'Pico Ordem $i',
          localizacao: Coordenada(
            latitude: ((-19.2 - i * 0.08) * 1e7).round(),
            longitude: (-44.0 * 1e7).round(),
          ),
          precomputados: PrecomputadosResumoCroqui(totalEscaladas: 10),
        );
      });

      mockEditor.isExperimentalMode.value = true;
      final vm = (await criarVmAssincrono(tester))
        ..atualizarLocalizacaoUsuario(-20.0, -44.0);

      mockRepo.activeDataset.value = ConjuntoDadosCroqui(
        metadadosDisponiveis: picos,
        croquisBaixados: const [],
      );
      mockRepo.indiceData.value = Indice();

      await tester.pumpWidget(MaterialApp(home: ExplorarPage(viewModel: vm)));
      await tester.pumpAndSettle();

      // Toque no cluster MG no globo aciona selecionarPico(origemMapa: true)
      await tester.tap(find.byKey(const Key('cluster_uf_MG')));
      for (var i = 0; i < 16; i++) {
        await tester.pump(const Duration(milliseconds: 45));
      }

      // Focar 7o pico rola a gaveta ate PICO ORDEM 6
      vm.focarSetimoPicoProximo();
      await tester.pumpAndSettle();
      expect(find.text('PICO ORDEM 6'), findsOneWidget);

      // Botao de sincronizar serving
      await tester.tap(find.byTooltip('Sincronizar com serving'));
      await tester.pumpAndSettle();
      expect(mockSync.syncIndexCalled, isTrue);
      expect(mockSync.forceBypassCacheUsed, isTrue);
      expect(find.text('Catálogo atualizado com o serving!'), findsOneWidget);

      // Botao Minha Localizacao voa e faz zoom ate o GPS real (e exibe SnackBar se GPS desligado)
      final geo = MockGeolocatorPlatform()
        ..isLocationServiceEnabledResult = true
        ..checkPermissionResult = LocationPermission.always;
      GeolocatorPlatform.instance = geo;
      await tester.tap(find.byKey(const Key('botao_minha_localizacao')));
      for (var i = 0; i < 16; i++) {
        await tester.pump(const Duration(milliseconds: 45));
      }
      expect(
        find.byKey(const Key('marcador_localizacao_usuario')),
        findsOneWidget,
      );

      geo.isLocationServiceEnabledResult = false;
      await tester.tap(find.byKey(const Key('botao_minha_localizacao')));
      await tester.pumpAndSettle();
      expect(find.textContaining('GPS'), findsOneWidget);

      // Botao de trocar serving visivel em modo experimental
      await tester.tap(find.byTooltip('Trocar serving'));
      await tester.pumpAndSettle();
      expect(find.text('Trocar serving'), findsWidgets);
    },
  );

  testWidgets(
    'ExplorarPage forca modo Dividir, faz auto-scroll ate o croqui clicado na busca e anima rota BR (ignorando rota se usuario estiver em outro estado distante)',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 820));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.runAsync(() => MalhaGeograficaGlobo.carregarDoAssetBundle());

      final picos = List.generate(8, (i) {
        return ResumoCroqui(
          id: i == 6 ? 'br_mg_igarape' : 'br_mg_rota_$i',
          nome: i == 6 ? 'Serra do Cipó Alvo' : 'Pico Regional $i',
          localizacao: Coordenada(
            latitude: ((i == 6 ? -19.3156 : -20.05 - i * 0.12) * 1e7).round(),
            longitude: ((i == 6 ? -43.6135 : -44.10) * 1e7).round(),
          ),
          precomputados: PrecomputadosResumoCroqui(totalEscaladas: 15),
        );
      });
      mockRepo.activeDataset.value = ConjuntoDadosCroqui(
        metadadosDisponiveis: picos,
        croquisBaixados: const [],
      );

      final vmPerto = (await criarVmAssincrono(tester))
        ..atualizarLocalizacaoUsuario(-19.9191, -43.9386);

      await tester.pumpWidget(MaterialApp(home: ExplorarPage(viewModel: vmPerto)));
      await tester.pumpAndSettle();

      // Entra no modo Lista (tela cheia) antes de pesquisar
      await tester.tap(find.byKey(const Key('encaixe_gaveta_lista')));
      await tester.pumpAndSettle();

      // Digita o nome do croqui na barra de busca e clica na sugestão
      await tester.enterText(find.byType(TextField), 'Cipó Alvo');
      await tester.pump();
      expect(
        find.byKey(const Key('sugestao_busca_croqui_br_mg_igarape')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const Key('sugestao_busca_croqui_br_mg_igarape')),
      );
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 45));
      }
      await tester.pumpAndSettle();

      // 1. Forçou modo Dividir e rolou a lista inferior até o card selecionado
      expect(vmPerto.picoSelecionadoId, equals('br_mg_igarape'));
      expect(find.text('SERRA DO CIPÓ ALVO'), findsOneWidget);
      final scrollable = tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byType(GavetaDeslizanteExplorar),
              matching: find.byType(Scrollable),
            )
            .last,
      );
      expect(scrollable.position.pixels, greaterThan(200.0));

      // Seleção repetida já estando no modo Dividir também rola/destaca sem reanimar altura
      await tester.enterText(find.byType(TextField), 'Cipó Alvo');
      await tester.pump();
      await tester.tap(
        find.byKey(const Key('sugestao_busca_croqui_br_mg_igarape')),
      );
      await tester.pumpAndSettle();

      // 2. Troca ViewModel para usuário em outro estado distante (Salvador/BA): força Dividir + scroll sem quebrar
      final vmLonge = (await criarVmAssincrono(tester))
        ..atualizarLocalizacaoUsuario(-12.9714, -38.5014);
      await tester.pumpWidget(MaterialApp(home: ExplorarPage(viewModel: vmLonge)));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('encaixe_gaveta_mapa')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Cipó Alvo');
      await tester.pump();
      await tester.tap(
        find.byKey(const Key('sugestao_busca_croqui_br_mg_igarape')),
      );
      await tester.pumpAndSettle();
      expect(vmLonge.picoSelecionadoId, equals('br_mg_igarape'));
    },
  );

  testWidgets(
    'ExplorarPage com Clima Beta ativo dispara exatamente 1 GET /v1/indice.binarypb ao tocar em Sincronizar com serving',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 820));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.runAsync(() => MalhaGeograficaGlobo.carregarDoAssetBundle());

      var requisicoesIndiceDinamico = 0;
      final indiceBytes =
          IndiceDinamico(geradoEm: '2026-12-19T16:00:00Z').writeToBuffer();
      final clienteFake = ClienteHttpAresta.paraTestes(
        MockClient((req) async {
          if (req.url.path == '/v1/indice.binarypb') {
            requisicoesIndiceDinamico++;
            return http.Response.bytes(
              indiceBytes,
              200,
              headers: {'etag': '"etag-exp-$requisicoesIndiceDinamico"'},
            );
          }
          return http.Response('not found', 404);
        }),
      );
      const storage = SyncStorage();
      final dirDocs = Directory('${dirTemp.path}/exp_dyn_docs')
        ..createSync(recursive: true);
      final dirTmp = Directory('${dirTemp.path}/exp_dyn_tmp')
        ..createSync(recursive: true);
      final syncDinamico = SyncDinamicoService(
        uriBase: Uri.parse('http://127.0.0.1:9999'),
        buscadorIndice: BuscadorIndiceEtag(
          client: clienteFake,
          retryDelay: Duration.zero,
        ),
        armazemArtefato: ArmazemArtefatoSha256(
          storage: storage,
          network: SyncNetwork(clienteFake, Duration.zero),
        ),
        storage: storage,
        obterDiretorioDocumentos: () async => dirDocs,
        obterDiretorioTemporario: () async => dirTmp,
      );
      addTearDown(syncDinamico.dispose);

      final fakeSupabase = ClienteClimaAltimetriaFake(
        snapshotInicial: SnapshotClimaAltimetria(
          geradoEm: DateTime.utc(2026, 12, 19, 16, 0),
          bolhasChuva: const [],
          altimetriaPorPico: const {},
        ),
      );
      final servicoClimaAcoplado = ServicoClimaAltimetria(
        armazenamento: ArmazenamentoClimaMemoriaFake(),
        fonteRemota: fakeSupabase,
        syncDinamicoService: syncDinamico,
      );
      addTearDown(servicoClimaAcoplado.dispose);

      final prefBeta =
          ControladorExploracaoClimaBeta.criarIsolado(ativoInicial: true);
      final syncComDinamico = FakeSyncService(
        mockRepo,
        syncDinamicoService: syncDinamico,
      );
      mockRepo.activeDataset.value = ConjuntoDadosCroqui(
        metadadosDisponiveis: [
          ResumoCroqui(
            id: 'br_mg_igarape',
            nome: 'Pedra Grande',
            localizacao: Coordenada(latitude: -200700000, longitude: -443200000),
            precomputados: PrecomputadosResumoCroqui(totalEscaladas: 10),
          ),
        ],
        croquisBaixados: const [],
      );
      mockRepo.indiceData.value = Indice();
      final vm = ExplorarViewModel(
        repositorioDataset: mockRepo,
        servicoSincronizacao: syncComDinamico,
        preferenciaBeta: prefBeta,
        servicoClima: servicoClimaAcoplado,
      );
      addTearDown(vm.dispose);

      await tester.runAsync(() => servicoClimaAcoplado.inicializar());
      await tester.pumpWidget(MaterialApp(home: ExplorarPage(viewModel: vm)));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 80)),
      );
      await tester.pumpAndSettle();

      final reqsAntesDoToque = requisicoesIndiceDinamico;
      final altAntesDoToque = fakeSupabase.totalChamadasComAltimetria;

      await tester.tap(find.byTooltip('Sincronizar com serving'));
      for (var i = 0; i < 40; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 25)),
        );
        await tester.pump();
        if (fakeSupabase.totalChamadasComAltimetria > altAntesDoToque &&
            !syncDinamico.sincronizando) {
          break;
        }
      }
      await tester.pumpAndSettle();

      expect(syncComDinamico.syncIndexCalled, isTrue);
      // Exatamente 1 GET forçado ao R2 (handleSyncServing) sem duplicação em sincronizarClimaForcado
      expect(requisicoesIndiceDinamico - reqsAntesDoToque, equals(1));
      expect(fakeSupabase.totalChamadas, equals(0));
      expect(
        fakeSupabase.totalChamadasComAltimetria,
        greaterThan(altAntesDoToque),
      );
    },
  );
}
