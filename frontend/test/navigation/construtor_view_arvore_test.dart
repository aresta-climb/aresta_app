// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:frontend/aresta_api/openapi/generated/dart/catalogo.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/data/modelos/cadena.dart';
import 'package:frontend/data/modelos/tipo_ascensao.dart';
import 'package:frontend/data/modelos/tipo_escalada.dart';
import 'package:frontend/navigation/arvore_navegacao.dart';
import 'package:frontend/navigation/construtor_reativo_pagina.dart';
import 'package:frontend/navigation/construtor_view_arvore.dart';
import 'package:frontend/pages/mapa_global.dart';
import 'package:frontend/pages/pico.dart';
import 'package:frontend/pages/setor.dart';
import 'package:frontend/pages/configuracoes.dart';
import 'package:frontend/pages/hub_perfil_caderneta.dart';
import 'package:frontend/pages/caderneta.dart';
import 'package:frontend/pages/login.dart';
import 'package:frontend/pages/sobre_time.dart';
import 'package:frontend/pages/estatisticas_clima.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/theme/cores_app.dart';
import '../fakes/path_provider_platform_fake.dart';
class DummyNavNode extends NavNode {
  const DummyNavNode();

  @override
  String get rotuloAmigavel => 'Dummy';
}

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  group('Construtor de Rotas da Árvore (construirPaginaParaNo)', () {
    late Directory tempDir;
    late DatasetRepository repo;
    late SyncService syncService;
    late EditorDeCroqui editor;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      RepositorioCadernetaLocal.instancia = null;
      tempDir = await Directory.systemTemp.createTemp('construtor_view_arvore_test_');
      PathProviderPlatform.instance = PathProviderPlatformFake(tempDir.path, caminhoTemporario: '${tempDir.path}/temp_cache');
      editor = EditorDeCroqui();
      repo = DatasetRepository(
        editorDeCroqui: editor,
        repositorioCatalogo: RepositorioCatalogo(
          provedorCaminhoBanco: () async => '${tempDir.path}/catalogo.db',
          fabricaBanco: databaseFactoryFfi,
        ),
      );
      syncService = SyncService(datasetRepository: repo);
    });

    tearDown(() {
      RepositorioCadernetaLocal.instancia = null;
      if (tempDir.existsSync()) {
        try {
          tempDir.deleteSync(recursive: true);
        } catch (_) {}
      }
    });

    testWidgets('resolve SettingsNode para SettingsPage', (tester) async {
      final widget = construirPaginaParaNo(
        node: const SettingsNode(HomeNode()),
        datasetRepo: repo,
        syncService: syncService,
      );

      expect(widget, isA<SettingsPage>());
    });

    testWidgets('resolve SobreTimeNode para SobreTimePage', (tester) async {
      final widget = construirPaginaParaNo(
        node: const SobreTimeNode(HomeNode()),
        datasetRepo: repo,
        syncService: syncService,
      );

      expect(widget, isA<SobreTimePage>());
    });

    testWidgets('resolve EstatisticasClimaNode para PaginaEstatisticasClima', (tester) async {
      final widget = construirPaginaParaNo(
        node: const EstatisticasClimaNode(BrowseNode(HomeNode())),
        datasetRepo: repo,
        syncService: syncService,
      );

      expect(widget, isA<PaginaEstatisticasClima>());
    });

    testWidgets('resolve MapaGlobalNode para MapaGlobalPage preservando picoIds', (tester) async {
      final widget = construirPaginaParaNo(
        node: const MapaGlobalNode(
          picoIds: ['bau', 'cipo'],
          parent: BrowseNode(HomeNode()),
        ),
        datasetRepo: repo,
        syncService: syncService,
      );

      expect(widget, isA<MapaGlobalPage>());
      final pagina = widget as MapaGlobalPage;
      final vm = pagina.construtorViewModel!();
      addTearDown(vm.dispose);
      expect(vm.picoIdsIniciais, ['bau', 'cipo']);
    });

    testWidgets('resolve LoginNode para LoginPage', (tester) async {
      final widget = construirPaginaParaNo(
        node: const LoginNode(HomeNode()),
        datasetRepo: repo,
        syncService: syncService,
      );

      expect(widget, isA<LoginPage>());
    });

    testWidgets('resolve PerfilNode para HubPerfilCadernetaPage', (tester) async {
      final widget = construirPaginaParaNo(
        node: const PerfilNode(HomeNode()),
        datasetRepo: repo,
        syncService: syncService,
      );

      expect(widget, isA<HubPerfilCadernetaPage>());
    });

    testWidgets('resolve CadernetaNode para CadernetaPage', (tester) async {
      final widget = construirPaginaParaNo(
        node: const CadernetaNode(PerfilNode(HomeNode())),
        datasetRepo: repo,
        syncService: syncService,
      );

      expect(widget, isA<CadernetaPage>());
    });

    testWidgets(
      'PerfilNode e CadernetaNode exibem contagem real de picos distintos, nomes de vias e pirâmide hidratados do catalogo.db',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.runAsync(() async {
          await RepositorioCadernetaLocal.instancia.inicializar();
          await repo.repositorioCatalogo.aplicarDelta(
            const RespostaSyncCatalogo(
              acao: 'apply_delta',
              versaoDestino: 'v1',
              upserts: UpsertsSyncCatalogo(
                croquis: [
                  CatalogoCroqui(
                    croquiUid: 'croquiPedraR14',
                    idSlug: 'br_mg_pedra_rachada',
                    nome: 'Pedra Rachada',
                  ),
                  CatalogoCroqui(
                    croquiUid: 'croquiSerraC14',
                    idSlug: 'br_mg_serra_cipo',
                    nome: 'Serra do Cipó',
                  ),
                ],
                entidades: [
                  CatalogoEntidade(
                    uid: 'viaPedra1NanoX',
                    tipo: 'escalada',
                    croquiUid: 'croquiPedraR14',
                    nome: 'Via Deslize',
                    escaladaGrau: '6sup',
                    escaladaTipo: 'esportiva',
                  ),
                  CatalogoEntidade(
                    uid: 'viaCipo1NanoXY',
                    tipo: 'escalada',
                    croquiUid: 'croquiSerraC14',
                    nome: 'Fenda do Cipó',
                    escaladaGrau: '7b',
                    escaladaTipo: 'tradicional',
                  ),
                ],
              ),
            ),
          );
          await RepositorioCadernetaLocal.instancia.salvarCadena(
            Cadena.criar(
              escaladaUid: 'viaPedra1NanoX',
              dataAscensao: DateTime(2026, 10, 10),
              tipoAscensao: TipoAscensao.aVista,
              tipoEscalada: TipoEscalada.guiado,
            ),
          );
          await RepositorioCadernetaLocal.instancia.salvarCadena(
            Cadena.criar(
              escaladaUid: 'viaCipo1NanoXY',
              dataAscensao: DateTime(2026, 10, 11),
              tipoAscensao: TipoAscensao.flash,
              tipoEscalada: TipoEscalada.guiado,
            ),
          );
        });

        final widgetPerfil = construirPaginaParaNo(
          node: const PerfilNode(HomeNode()),
          datasetRepo: repo,
          syncService: syncService,
        );

        await tester.runAsync(() async {
          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData.dark().copyWith(
                extensions: const [AppColors.dark],
              ),
              home: widgetPerfil,
            ),
          );
          await Future<void>.delayed(const Duration(milliseconds: 50));
        });
        await tester.pumpAndSettle();

        // Desautenticado inicialmente: exibe convite de login sem barra de métricas autenticadas
        expect(
          find.byKey(const Key('item_menu_entrar_conta')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('card_metrica_picos')), findsNothing);

        // Ao autenticar reativamente, exibe cabeçalho e hidrata card_metrica_picos = '2' via datasetRepo
        await RepositorioCadernetaLocal.instancia.salvarPerfil(
          RepositorioCadernetaLocal.instancia.obterPerfil().copyWith(
            userId: 'usr-catalogo-1',
            autorNomePublico: 'Escalador Catálogo',
            perfilRemotoConfirmado: true,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: find.byKey(const Key('card_metrica_picos')),
            matching: find.text('2'),
          ),
          findsOneWidget,
        );

        final widgetCaderneta = construirPaginaParaNo(
          node: const CadernetaNode(PerfilNode(HomeNode())),
          datasetRepo: repo,
          syncService: syncService,
        );

        await tester.runAsync(() async {
          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData.dark().copyWith(
                extensions: const [AppColors.dark],
              ),
              home: widgetCaderneta,
            ),
          );
          await Future<void>.delayed(const Duration(milliseconds: 50));
        });
        await tester.pumpAndSettle();

        expect(find.text('Via Deslize'), findsOneWidget);
        expect(find.text('Fenda do Cipó'), findsOneWidget);
        expect(
          find.text('Nenhuma ascensão registrada nesta modalidade.'),
          findsNothing,
        );
        expect(find.text('6ºsup'), findsAtLeastNWidgets(1));
        expect(find.text('7b'), findsAtLeastNWidgets(1));
      },
    );

    testWidgets('resolve SetoresNode para PageListenableBuilder', (tester) async {
      final widget = construirPaginaParaNo(
        node: const SetoresNode(cragId: 'pico_1', parent: HomeNode()),
        datasetRepo: repo,
        syncService: syncService,
      );

      expect(widget, isA<PageListenableBuilder>());
    });

    testWidgets('resolve IndiceEscaladasNode para PageListenableBuilder', (tester) async {
      final widget = construirPaginaParaNo(
        node: const IndiceEscaladasNode(cragId: 'pico_1', parent: HomeNode()),
        datasetRepo: repo,
        syncService: syncService,
      );

      expect(widget, isA<PageListenableBuilder>());
    });

    testWidgets('resolve PicoNode com returnToSetorNome e SetorNode com scrollToEscaladaNome via DatasetResolver compartilhado', (tester) async {
      final via = Escalada(
        uid: 'via_alvo',
        viaEsportiva: ViaEsportiva(nome: 'Via Alvo'),
      );
      final setor = Setor(
        uid: 'setor_alvo',
        nome: 'Setor Alvo',
        escaladas: [via],
      );
      final pico = Pico(
        nome: 'Pico Alvo',
        setoresOuGrupos: [
          SetorOuGrupo(setor: ArquivoSetor(conteudo: setor)),
        ],
      );
      final croqui = Croqui(id: 'pico_alvo', nome: 'Pico Alvo', picos: [pico]);

      repo.activeDataset.value = ConjuntoDadosCroqui(
        picosBaixados: [
          ResumoPico(
            id: 'pico_alvo',
            nome: 'Pico Alvo',
            local: 'MG',
            isDownloaded: true,
            pico: pico,
            croqui: croqui,
          ),
        ],
        picosDisponiveis: const [],
        croquisBaixados: [croqui],
      );

      final widgetPico = construirPaginaParaNo(
        node: const PicoNode(
          cragId: 'pico_alvo',
          returnToSetorNome: 'Setor Alvo',
          parent: HomeNode(),
        ),
        datasetRepo: repo,
        syncService: syncService,
      );

      await tester.pumpWidget(MaterialApp(home: widgetPico));
      await tester.pump();

      final picoPage = tester.widget<PicoDetailsPage>(find.byType(PicoDetailsPage));
      expect(picoPage.returnToSetor?.nome, equals('Setor Alvo'));

      final widgetSetor = construirPaginaParaNo(
        node: const SetorNode(
          cragId: 'pico_alvo',
          setorNome: 'Setor Alvo',
          scrollToEscaladaNome: 'Via Alvo',
          parent: HomeNode(),
        ),
        datasetRepo: repo,
        syncService: syncService,
      );

      await tester.pumpWidget(MaterialApp(home: widgetSetor));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      final setorPage = tester.widget<SetorPage>(find.byType(SetorPage));
      expect(setorPage.scrollToEscalada?.viaEsportiva.nome, equals('Via Alvo'));
    });

    testWidgets('resolve e monta todas as subpáginas de PicoContextNode (Regras, Indice, Explorar, Comunidade, Apoie, Grupo e Via)', (tester) async {
      final via = Escalada()
        ..viaEsportiva = (ViaEsportiva()..nome = 'Via Teste');
      final setor = Setor()
        ..nome = 'Setor 1'
        ..escaladas.add(via);
      final grupo = Grupo()
        ..nome = 'Grupo 1'
        ..setores.add(ArquivoSetor()..conteudo = setor);
      final pico = Pico()
        ..nome = 'Pico Completo'
        ..setoresOuGrupos.add(
          SetorOuGrupo()..grupo = (ArquivoGrupo()..conteudo = grupo),
        );
      final croqui = Croqui()
        ..id = 'pico_1'
        ..picos.add(pico);
      repo.activeDataset.value = TopoDataset(
        picosDisponiveis: [],
        downloadedPicos: [],
        croquisBaixados: [croqui],
      );

      for (final no in <NavNode>[
        const MeusCroquisNode(HomeNode()),
        const IndiceEscaladasNode(cragId: 'pico_1', parent: HomeNode()),
        const RegrasPicoNode(cragId: 'pico_1', parent: HomeNode()),
        const ExplorarLocalNode(cragId: 'pico_1', parent: HomeNode()),
        const ComunidadePicoNode(cragId: 'pico_1', parent: HomeNode()),
        const ApoiePicoNode(cragId: 'pico_1', parent: HomeNode()),
        const GrupoNode(cragId: 'pico_1', grupoNome: 'Grupo 1', parent: HomeNode()),
        const ViaNode(
          cragId: 'pico_1',
          escaladaNome: 'Via Teste',
          setorNome: 'Setor 1',
          grupoNome: 'Grupo 1',
          parent: HomeNode(),
        ),
        const SetorNode(
          cragId: 'pico_1',
          setorNome: 'Setor 1',
          grupoNome: 'Grupo 1',
          scrollToEscaladaNome: 'Via Teste',
          parent: HomeNode(),
        ),
      ]) {
        final w = construirPaginaParaNo(
          node: no,
          datasetRepo: repo,
          syncService: syncService,
        );
        await tester.pumpWidget(MaterialApp(home: w));
        await tester.pump(const Duration(milliseconds: 550));
      }
    });

    testWidgets('resolve ControlesNode para widget defensivo sem Unknown Node', (tester) async {
      final widget = construirPaginaParaNo(
        node: const ControlesNode(cragId: 'pico_1', parent: HomeNode()),
        datasetRepo: repo,
        syncService: syncService,
      );

      await tester.pumpWidget(MaterialApp(home: widget));
      expect(find.text('Unknown Node'), findsNothing);
    });

    testWidgets('retorna mensagem para nó desconhecido', (tester) async {
      final widget = construirPaginaParaNo(
        node: const DummyNavNode(),
        datasetRepo: repo,
        syncService: syncService,
      );

      await tester.pumpWidget(MaterialApp(home: widget));
      expect(find.text('Unknown Node'), findsOneWidget);
    });
  });

  group('Construtor de Modais da Árvore (construirModalParaNo)', () {
    testWidgets('cria e renderiza página modal para TextNode com ícone', (tester) async {
      const node = TextNode(
        title: 'Ajuda',
        content: 'Conteúdo explicativo',
        cragId: 'pico_1',
        icon: Icons.info_outline,
        parent: HomeNode(),
      );

      final page = construirPaginaModalParaNo(node)!;
      var removeuPagina = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Navigator(
            pages: [
              const MaterialPage(child: Scaffold()),
              page,
            ],
            onDidRemovePage: (_) => removeuPagina = true,
          ),
        ),
      );
      await tester.pump();
      expect(find.byIcon(Icons.info_outline), findsOneWidget);
      final btnFechar = find.byKey(const Key('btn_fechar_modal_texto_arvore'));
      expect(btnFechar, findsOneWidget);
      expect(
        find.descendant(of: find.byType(ListView), matching: btnFechar),
        findsNothing,
      );
      final tam = tester.getSize(btnFechar);
      expect(tam.width, greaterThanOrEqualTo(48.0));
      expect(tam.height, greaterThanOrEqualTo(48.0));
      await tester.tap(btnFechar);
      await tester.pump();
      expect(removeuPagina, isTrue);
    });

    testWidgets('retorna nulo se o nó não for modal', (tester) async {
      final page = construirPaginaModalParaNo(const HomeNode());
      expect(page, isNull);
    });
  });
}
