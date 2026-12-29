// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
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
import 'package:frontend/services/http/sync_isolate.dart';
import 'package:frontend/services/http/sync_rede.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:http/http.dart' as http;
import 'package:frontend/services/preferencias/controlador_exploracao_clima_beta.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/view/view_models/card_croqui_view_model.dart';
import 'package:frontend/view/view_models/explorar_view_model.dart';
import 'package:frontend/widgets/card_pico.dart';
import 'package:frontend/widgets/explorar/barra_busca_filtros_explorar.dart';
import 'package:frontend/widgets/explorar/gaveta_deslizante_explorar.dart';
import 'package:frontend/widgets/explorar/lista_catalogo_explorar_classica.dart';
import 'package:frontend/services/clima/carregador_ativos_globo.dart';
import 'package:frontend/widgets/explorar/superficie_globo_explorar.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fakes/cliente_clima_altimetria_fake.dart';
import '../fakes/cliente_http_fake.dart';
import '../fakes/fabrica_servicos_reais_teste.dart';
import '../fakes/geolocator_platform_fake.dart';
import '../fakes/path_provider_platform_fake.dart';
import '../fakes/telemetria_service_fake.dart';

void main() {
  late Directory dirTemp;
  late PathProviderPlatformFake pathProviderFake;
  late DatasetRepository mockRepo;
  late SyncService mockSync;
  late Future<void> Function() limparSync;
  late EditorDeCroqui mockEditor;
  late TelemetriaServiceFake mockTelemetry;
  late ServicoClimaAltimetria servicoClima;
  late bool downloadResultadoSimulado;
  late bool downloadCragChamado;
  late bool syncIndexChamado;
  late bool forceBypassCacheUsado;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    downloadResultadoSimulado = true;
    downloadCragChamado = false;
    syncIndexChamado = false;
    forceBypassCacheUsado = false;

    final bundle = await criarSyncEDatasetReaisTeste(
      prefixoDir: 'explorar_page_test_',
      clienteHttp: ClienteHttpFake.comRequisicao((req) async {
        if (req.url.path.endsWith('indice.binarypb')) {
          syncIndexChamado = true;
          if (req.url.queryParameters.containsKey('t')) {
            forceBypassCacheUsado = true;
          }
          final indiceAtual = mockRepo.indiceData.value ?? Indice(croquis: const []);
          return http.Response.bytes(indiceAtual.writeToBuffer(), 200);
        }
        return http.Response('Não encontrado', 404);
      }),
    );
    dirTemp = bundle.dirTemp;
    pathProviderFake = bundle.pathProvider;
    mockEditor = bundle.editor;
    mockRepo = bundle.datasetRepo;
    mockSync = bundle.syncService;
    limparSync = bundle.limpar;
    mockSync.executorIsolateDownload = (_, args) async {
      downloadCragChamado = true;
      final resumo = ResumoCroqui.fromBuffer(args.newResumoBytes);
      if (!downloadResultadoSimulado) {
        args.sendPort.send(
          DownloadIsolateResult(
            filesToDelete: const [],
            filesToRename: const {},
            error: 'Falha simulada no download',
          ),
        );
        return;
      }
      args.sendPort.send(
        DownloadIsolateResult(
          filesToDelete: const [],
          filesToRename: const {},
          newPicoDataBytes: Croqui(
            id: resumo.id,
            nome: resumo.nome,
            picos: [Pico(nome: resumo.nome)],
          ).writeToBuffer(),
        ),
      );
    };
    mockTelemetry = TelemetriaServiceFake();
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
    await servicoClima.sincronizarSeNecessario(
      idsPicosCatalogo: const ['br_mg_igarape'],
    );
  });

  tearDown(() async {
    servicoClima.dispose();
    await limparSync();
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

  /// Aciona o botão de sincronizar com serving e aguarda de forma determinística
  /// o ciclo completo do [SyncService] (Fases 1 e 2) e a exibição do texto esperado.
  Future<void> sincronizarServingEAguardar(
    WidgetTester tester, {
    String? textoEsperado,
  }) async {
    syncIndexChamado = false;
    await tester.runAsync(() async {
      final statusConcluido = Completer<void>();

      void aoMudarStatus() {
        if (syncIndexChamado &&
            mockSync.syncStatus.value != SyncStatus.updating &&
            !statusConcluido.isCompleted) {
          statusConcluido.complete();
        }
      }

      mockSync.syncStatus.addListener(aoMudarStatus);
      try {
        await tester.tap(find.byTooltip('Sincronizar com serving'));
        aoMudarStatus();
        await statusConcluido.future.timeout(const Duration(seconds: 10));
        await mockSync.tarefaMidiasEmSegundoPlano;
        if (textoEsperado != null) {
          for (var i = 0; i < 500; i++) {
            await tester.pump();
            if (find.text(textoEsperado).evaluate().isNotEmpty) {
              break;
            }
            await Future<void>.delayed(const Duration(milliseconds: 10));
          }
        }
      } finally {
        mockSync.syncStatus.removeListener(aoMudarStatus);
      }
    });
  }

  testWidgets(
    'ExplorarPage inicia por padrao na lista classica com a nova barra de filtros (beta=false) e aciona callbacks de abrir, baixar, sincronizar e trocar serving',
    (WidgetTester tester) async {
      mockEditor.editorUrl.value = 'http://127.0.0.1:8080';
      mockEditor.isExperimentalMode.value = true;
      mockRepo.activeDataset.value = ConjuntoDadosCroqui(
        metadadosDisponiveis: [
          ResumoCroqui(
            id: 'pico_1',
            nome: 'Pico Classico',
            caminhoRelativo: 'picos/pico_1/compilado.binarypb',
          ),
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
            ..nome = 'Pico Classico'
            ..caminhoRelativo = 'picos/pico_1/compilado.binarypb',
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

      downloadResultadoSimulado = true;
      final card = tester.widget<CragCard>(find.byType(CragCard).first);
      await tester.runAsync(() async {
        card.onDownload();
        for (var i = 0; i < 500; i++) {
          await tester.pump();
          if (downloadCragChamado &&
              find.textContaining('baixado').evaluate().isNotEmpty) {
            break;
          }
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(downloadCragChamado, isTrue);
      expect(find.textContaining('baixado'), findsOneWidget);

      await sincronizarServingEAguardar(tester);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));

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
        await CarregadorAtivosGlobo.carregarMalha();
        await CarregadorAtivosGlobo.carregarTexturaNasa();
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
    await tester.runAsync(() => CarregadorAtivosGlobo.carregarMalha());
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
          ..nome = 'Pico Teste'
          ..caminhoRelativo = 'picos/pico_1/compilado.binarypb',
      );
    await tester.pumpAndSettle();

    expect(find.byType(SuperficieGloboExplorar), findsOneWidget);
    expect(find.byType(GavetaDeslizanteExplorar), findsOneWidget);
    expect(find.byType(BarraBuscaFiltrosExplorar), findsOneWidget);

    final browse = tester.widget<ExplorarPage>(find.byType(ExplorarPage));
    final element = tester.element(find.byType(ExplorarPage));

    // Sucesso via Map
    downloadResultadoSimulado = true;
    await tester.runAsync(
      () => browse.baixarPicoComFeedback(element, {'id': 'pico_1', 'nome': 'Pico Teste'}),
    );
    await tester.pump();
    expect(find.text('Pico Teste baixado'), findsOneWidget);
    ScaffoldMessenger.of(element).clearSnackBars();
    await tester.pump();

    // Falha via CardCroquiViewModel e via String
    downloadResultadoSimulado = false;
    await tester.runAsync(
      () => browse.baixarPicoComFeedback(
        element,
        const CardCroquiViewModel.deValores(
          id: 'pico_1',
          titulo: '',
          textoEstatisticas: '',
          caminhoMiniatura: '',
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Falha ao baixar Pico'), findsOneWidget);
    ScaffoldMessenger.of(element).clearSnackBars();
    await tester.pump();

    await tester.runAsync(() => browse.baixarPicoComFeedback(element, 'pico_1'));
    await tester.pump();
    expect(find.text('Falha ao baixar Pico'), findsOneWidget);
    ScaffoldMessenger.of(element).clearSnackBars();
    await tester.pump();
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('ExplorarPage filtra por busca, abre croqui baixado e voa no globo ao focar pico na lista ou tocar no mapa', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 820));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.runAsync(() => CarregadorAtivosGlobo.carregarMalha());

    final dirPedraGrande = Directory(
      '${mockEditor.downloadsPath(dirTemp.path)}/br_mg_igarape',
    )..createSync(recursive: true);
    File('${dirPedraGrande.path}/compilado.binarypb').writeAsBytesSync(
      Croqui(
        id: 'br_mg_igarape',
        nome: 'Pedra Grande',
        picos: [Pico(nome: 'Pedra Grande')],
      ).writeToBuffer(),
    );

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
      croquisBaixados: [
        Croqui(
          id: 'br_mg_igarape',
          nome: 'Pedra Grande',
          picos: [Pico(nome: 'Pedra Grande')],
        ),
      ],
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
    downloadCragChamado = false;
    mockRepo.indiceData.value = Indice(
      croquis: [
        ResumoCroqui(
          id: 'br_mg_igarape',
          nome: 'Pedra Grande',
          caminhoRelativo: 'picos/br_mg_igarape/compilado.binarypb',
          localizacao: Coordenada(latitude: -200700000, longitude: -443200000),
        ),
        ResumoCroqui(
          id: 'br_rj_urca',
          nome: 'Pão de Açúcar',
          caminhoRelativo: 'picos/br_rj_urca/compilado.binarypb',
          localizacao: Coordenada(latitude: -229500000, longitude: -431600000),
        ),
      ],
    );
    final bloqOnline = Completer<void>();
    pathProviderFake.bloqueadorDocumentos = bloqOnline;
    await tester.ensureVisible(find.text('PÃO DE AÇÚCAR'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('PÃO DE AÇÚCAR'));
    await tester.pump();
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    pathProviderFake.bloqueadorDocumentos = null;
    bloqOnline.complete();
    for (var i = 0;
        i < 40 &&
            find
                .textContaining('ainda não está salvo offline')
                .evaluate()
                .isEmpty;
        i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 300));
    expect(downloadCragChamado, isFalse);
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
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets(
    'ExplorarPage ordena por Mais proximos, Alfabetico (A-Z) e Mais escaladas pelo modal unificado e exibe badges de distancia',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 860));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.runAsync(() => CarregadorAtivosGlobo.carregarMalha());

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
      await tester.runAsync(() => CarregadorAtivosGlobo.carregarMalha());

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

      mockEditor.editorUrl.value = 'http://127.0.0.1:8080';
      mockEditor.isExperimentalMode.value = true;
      final vm = (await criarVmAssincrono(tester))
        ..atualizarLocalizacaoUsuario(-20.0, -44.0);

      mockRepo.activeDataset.value = ConjuntoDadosCroqui(
        metadadosDisponiveis: picos,
        croquisBaixados: const [],
      );
      mockRepo.indiceData.value = Indice(croquis: picos);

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
      forceBypassCacheUsado = false;
      await sincronizarServingEAguardar(
        tester,
        textoEsperado: 'Catálogo atualizado com o serving!',
      );
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));
      expect(syncIndexChamado, isTrue);
      expect(forceBypassCacheUsado, isTrue);
      expect(find.text('Catálogo atualizado com o serving!'), findsOneWidget);

      // Botao Minha Localizacao voa e faz zoom ate o GPS real (e exibe SnackBar se GPS desligado)
      final geo = GeolocatorPlatformFake()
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
      await tester.runAsync(() => CarregadorAtivosGlobo.carregarMalha());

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
      await tester.runAsync(() => CarregadorAtivosGlobo.carregarMalha());

      var requisicoesIndiceDinamico = 0;
      final indiceBytes =
          IndiceDinamico(geradoEm: '2026-12-19T16:00:00Z').writeToBuffer();
      final clienteFake = ClienteHttpAresta.paraTestes(
        ClienteHttpFake.comRequisicao((req) async {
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
      var syncPrincipalChamado = false;
      final clientePrincipalSync = ClienteHttpAresta.paraTestes(
        ClienteHttpFake.comRequisicao((req) async {
          if (req.url.path.endsWith('indice.binarypb')) {
            syncPrincipalChamado = true;
            return http.Response.bytes(Indice(croquis: const []).writeToBuffer(), 200);
          }
          return http.Response('Não encontrado', 404);
        }),
      );
      final syncComDinamico = SyncService(
        datasetRepository: mockRepo,
        client: clientePrincipalSync,
        network: SyncNetwork(clientePrincipalSync, Duration.zero),
        syncDinamicoService: syncDinamico,
        registrarComoInstanciaGlobal: false,
      );
      addTearDown(() async => syncComDinamico.tarefaMidiasEmSegundoPlano);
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
      await tester.pump(const Duration(seconds: 5));

      expect(syncPrincipalChamado, isTrue);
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
