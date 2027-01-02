// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:feedback/feedback.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:frontend/application_managers/feedback/caso_uso_enviar_feedback.dart';
import 'package:frontend/navigation/arvore_navegacao.dart';
import 'package:frontend/navigation/funcoes_navegacao.dart';
import 'package:frontend/navigation/wrapper_navegacao_arvore.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/pages/excluir_conta.dart';
import 'package:frontend/pages/explorar.dart';
import 'package:frontend/pages/home.dart';
import 'package:frontend/pages/perfil.dart';
import 'package:frontend/pages/pico.dart';
import 'package:frontend/pages/pico_subpages/explorar_local_page.dart';
import 'package:frontend/widgets/modal_confirmacao_saida.dart';
import 'package:frontend/services/autenticacao/servico_autenticacao.dart';
import 'package:frontend/services/avaliacao_loja/armazenamento_avaliacao_loja.dart';
import 'package:frontend/services/avaliacao_loja/orquestrador_avaliacao_loja.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/theme/temas.dart';
import 'package:frontend/widgets/bottom_sheets/modal_croqui_sem_conexao.dart';
import 'package:frontend/widgets/compartilhamento/modal_compartilhamento_entidade.dart';
import 'package:frontend/widgets/folha_estimativa_viagem_pico.dart';
import 'package:frontend/widgets/perfil/dialogos_hub_perfil.dart';
import 'package:frontend/services/compartilhamento/construtor_cartao_compartilhamento.dart';
import 'package:frontend/pages/configuracoes.dart';
import 'package:frontend/pages/mapas_carrossel.dart';
import 'package:frontend/pages/pico_subpages/setores_page.dart';
import 'package:frontend/services/preferencias/controlador_exploracao_clima_beta.dart';
import '../fakes/canal_avaliacao_loja_fake.dart';
import '../fakes/telemetria_service_fake.dart';
import '../fakes/geolocator_platform_fake.dart';
import '../fakes/fabrica_servicos_reais_teste.dart';
import '../fakes/path_provider_platform_fake.dart';
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('TreeNavigationWrapper - Navegação em Árvore', () {
    late Directory tempDir;
    late DatasetRepository repo;
    late SyncService syncService;
    late EditorDeCroqui editor;
    late GeolocatorPlatformFake mockGeolocator;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      tempDir = await Directory.systemTemp.createTemp('tree_nav_wrapper_test_');
      PathProviderPlatform.instance = PathProviderPlatformFake(tempDir.path);
      mockGeolocator = GeolocatorPlatformFake();
      GeolocatorPlatform.instance = mockGeolocator;

      editor = EditorDeCroqui();
      repo = DatasetRepository(editorDeCroqui: editor);
      syncService = SyncService(datasetRepository: repo);
      syncService.syncStatus.value = SyncStatus.updated;
    });

    tearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    testWidgets('renderiza com sucesso e provê acesso a of e maybeOf', (tester) async {
      late TreeNavigationWrapperState stateOf;
      TreeNavigationWrapperState? stateMaybeOf;

      await tester.pumpWidget(
        MaterialApp(
          home: TreeNavigationWrapper(
            key: TreeNavigationWrapper.navKey,
            datasetRepo: repo,
            syncService: syncService,
            child: Builder(
              builder: (context) {
                stateOf = TreeNavigationWrapper.of(context);
                stateMaybeOf = TreeNavigationWrapper.maybeOf(context);
                return const Scaffold(body: Text('Conteúdo Teste'));
              },
            ),
          ),
        ),
      );

      expect(find.text('Conteúdo Teste'), findsOneWidget);
      expect(stateOf, isNotNull);
      expect(stateMaybeOf, isNotNull);
      expect(TreeNavigationWrapper.currentTreeController, isNotNull);
    });

    testWidgets('switchTab altera a navegação através do controlador', (tester) async {
      final controller = TreeNavigationController();

      await tester.pumpWidget(
        MaterialApp(
          home: TreeNavigationWrapper(
            key: TreeNavigationWrapper.navKey,
            datasetRepo: repo,
            syncService: syncService,
            treeController: controller,
          ),
        ),
      );

      expect(controller.currentNode, isA<HomeNode>());

      TreeNavigationWrapper.switchTab(1);
      await tester.pump(const Duration(milliseconds: 200));
      expect(controller.currentNode, isA<BrowseNode>());

      TreeNavigationWrapper.switchTab(2);
      await tester.pump(const Duration(milliseconds: 200));
      expect(controller.currentNode, isA<PerfilNode>());
    });

    testWidgets('navegar para ControlesNode não gera Unknown Node nem quebra Navigator', (tester) async {
      final controller = TreeNavigationController();

      await tester.pumpWidget(
        MaterialApp(
          home: TreeNavigationWrapper(
            key: TreeNavigationWrapper.navKey,
            datasetRepo: repo,
            syncService: syncService,
            treeController: controller,
          ),
        ),
      );
      await tester.pump();

      controller.navigateTo(ControlesNode(cragId: 'pedra_bela', parent: controller.currentNode));
      await tester.pump();

      expect(find.text('Unknown Node'), findsNothing);
    });

    testWidgets('registra telemetria de cancelar_feedback ao fechar feedback sem envio', (tester) async {
      final mockTelemetry = TelemetriaServiceFake();
      TelemetryService.instance = mockTelemetry;
      SubmitFeedbackUseCase.ultimoEnvioConcluido = false;

      late BuildContext buildContext;
      await tester.pumpWidget(
        MaterialApp(
          home: BetterFeedback(
            child: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: repo,
              syncService: syncService,
              child: Builder(
                builder: (context) {
                  buildContext = context;
                  return const Scaffold(body: Text('Base'));
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      BetterFeedback.of(buildContext).show((_) {});
      await tester.pumpAndSettle();
      expect(SubmitFeedbackUseCase.isFeedbackOpen.value, isTrue);

      BetterFeedback.of(buildContext).hide();
      await tester.pumpAndSettle();

      expect(mockTelemetry.recordedEvents, contains('acao_feedback'));
      final params = mockTelemetry.recordedParams['acao_feedback']!;
      expect(params['acao'], 'cancelar_feedback');
      expect(params['origem'], 'descarte_usuario');

      TelemetryService.resetForTesting();
    });

    testWidgets('não registra cancelar_feedback quando envio for concluído com sucesso', (tester) async {
      final mockTelemetry = TelemetriaServiceFake();
      TelemetryService.instance = mockTelemetry;

      late BuildContext buildContext;
      await tester.pumpWidget(
        MaterialApp(
          home: BetterFeedback(
            child: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: repo,
              syncService: syncService,
              child: Builder(
                builder: (context) {
                  buildContext = context;
                  return const Scaffold(body: Text('Base'));
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      BetterFeedback.of(buildContext).show((_) {});
      await tester.pumpAndSettle();

      SubmitFeedbackUseCase.ultimoEnvioConcluido = true;
      mockTelemetry.clear();

      BetterFeedback.of(buildContext).hide();
      await tester.pumpAndSettle();

      expect(mockTelemetry.recordedEvents, isNot(contains('acao_feedback')));

      TelemetryService.resetForTesting();
    });

    testWidgets(
      'tocar em VER MAIS -> no carrossel da Home alterna para aba Explorar sincronizada por distância e rola até o 7º pico',
      (tester) async {
        final controller = TreeNavigationController();
        final picos = List.generate(9, (i) {
          return <String, dynamic>{
            'id': 'pico_int_$i',
            'nome': 'Pico Integrado $i',
            'caminhoRelativo': 'picos/pico_int_$i/pico_int_$i.binarypb',
            'latitude': -20.0 - (i * 0.1),
            'longitude': -44.0,
            'isDownloaded': false,
            'thumbnailUrl': '',
          };
        });

        repo.activeDataset.value = TopoDataset(
          availablePicos: picos,
          downloadedPicos: [],
        );

        mockGeolocator.currentPositionResult = Position(
          latitude: -20.0,
          longitude: -44.0,
          timestamp: DateTime.now(),
          accuracy: 5.0,
          altitude: 1000.0,
          heading: 0.0,
          speed: 0.0,
          speedAccuracy: 0.0,
          altitudeAccuracy: 0.0,
          headingAccuracy: 0.0,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: repo,
              syncService: syncService,
              treeController: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(controller.currentNode, isA<HomeNode>());

        // Rola o carrossel horizontal na Home até o card VER MAIS ->
        final listViewFinder = find.byType(ListView).first;
        await tester.drag(listViewFinder, const Offset(-2500, 0));
        await tester.pumpAndSettle();

        expect(find.text('VER MAIS'), findsOneWidget);
        await tester.tap(find.text('VER MAIS'));
        await tester.pumpAndSettle();

        // Deve ter mudado para a aba Explorar (BrowseNode)
        expect(controller.currentNode, isA<BrowseNode>());

        // O 7º pico (PICO INTEGRADO 6) está visível na tela após o auto-scroll na lista clássica padrão
        expect(find.text('PICO INTEGRADO 6'), findsOneWidget);
        final scrollableLista = tester.state<ScrollableState>(
          find
              .descendant(
                of: find.byKey(
                  const Key('scroll_vertical_lista_classica_explorar'),
                ),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        expect(scrollableLista.position.pixels, greaterThan(500.0));
      },
    );

    testWidgets(
      'sincroniza picoAbertoId imediatamente ao montar já posicionado em um PicoNode e exibe SnackBar quando mensagemAvisoInicial for fornecida',
      (tester) async {
        final controller = TreeNavigationController();
        controller.navigateTo(
          const PicoNode(cragId: 'pico_cold_start', parent: HomeNode()),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: repo,
              syncService: syncService,
              treeController: controller,
              linkInicialProcessado: Uri.parse('https://aresta.cc/pQ9mRt2Kx1Vw8L'),
              mensagemAvisoInicial: 'Aviso de teste do Cold Start',
              child: const Scaffold(body: Text('Tela Inicial Direta')),
            ),
          ),
        );
        await tester.pump();

        expect(syncService.picoAbertoId.value, equals('pico_cold_start'));
        expect(find.text('Aviso de teste do Cold Start'), findsOneWidget);
      },
    );

    testWidgets(
      'Task 2.2: no Cold Start apenas a aba inicial (HomePage) é construída no IndexedStack, montando abas secundárias sob demanda e preservando-as após visitadas',
      (tester) async {
        final controller = TreeNavigationController();
        repo.loadEmpty();

        await tester.pumpWidget(
          MaterialApp(
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: repo,
              syncService: syncService,
              treeController: controller,
            ),
          ),
        );
        await tester.pump();

        expect(find.byType(HomePage, skipOffstage: false), findsOneWidget);
        expect(find.byType(ExplorarPage, skipOffstage: false), findsNothing);
        expect(find.byType(PerfilPage, skipOffstage: false), findsNothing);

        // Visita a aba Explorar (índice 1)
        TreeNavigationWrapper.switchTab(1);
        await tester.pump();

        expect(find.byType(ExplorarPage, skipOffstage: false), findsOneWidget);
        expect(find.byType(PerfilPage, skipOffstage: false), findsNothing);

        // Visita a aba Perfil (índice 2) mesmo desautenticado: monta PerfilPage sob demanda
        TreeNavigationWrapper.switchTab(2);
        await tester.pump();

        expect(find.byType(PerfilPage, skipOffstage: false), findsOneWidget);

        // Retorna para Home (índice 0): ExplorarPage e PerfilPage permanecem montadas
        TreeNavigationWrapper.switchTab(0);
        await tester.pump();

        expect(find.byType(HomePage, skipOffstage: false), findsOneWidget);
        expect(find.byType(ExplorarPage, skipOffstage: false), findsOneWidget);
        expect(find.byType(PerfilPage, skipOffstage: false), findsOneWidget);
      },
    );

    testWidgets(
      'Task 3.1: empilhar e desempilhar rotas filhas preserva a instância de Page e PicoViewModel das rotas subjacentes na pilha',
      (tester) async {
        final controller = TreeNavigationController();
        final setor = Setor(
          uid: 'setor_pilha',
          nome: 'Setor Pilha',
          escaladas: [
            Escalada(
              uid: 'via_pilha',
              viaEsportiva: ViaEsportiva(nome: 'Via Pilha'),
            ),
          ],
        );
        final pico = Pico(
          nome: 'Pico Pilha',
          setoresOuGrupos: [
            SetorOuGrupo(setor: ArquivoSetor(conteudo: setor)),
          ],
        );
        final croqui = Croqui(
          id: 'pico_pilha',
          nome: 'Pico Pilha',
          picos: [pico],
        );

        repo.activeDataset.value = ConjuntoDadosCroqui(
          picosDisponiveis: [
            ResumoPico(
              id: 'pico_pilha',
              nome: 'Pico Pilha',
              local: 'MG',
              isDownloaded: true,
              pico: pico,
              croqui: croqui,
            ),
          ],
          picosBaixados: [
            ResumoPico(
              id: 'pico_pilha',
              nome: 'Pico Pilha',
              local: 'MG',
              isDownloaded: true,
              pico: pico,
              croqui: croqui,
            ),
          ],
          croquisBaixados: [croqui],
        );

        await tester.pumpWidget(
          MaterialApp(
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: repo,
              syncService: syncService,
              treeController: controller,
            ),
          ),
        );
        await tester.pump();

        final picoNode = const PicoNode(cragId: 'pico_pilha', parent: HomeNode());
        controller.navigateTo(picoNode);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        final navAntes = tester.widget<Navigator>(find.byType(Navigator).last);
        final pagePicoAntes = navAntes.pages[1];
        final picoPageAntes = tester.widget<PicoDetailsPage>(
          find.byType(PicoDetailsPage, skipOffstage: false),
        );
        final viewModelAntes = picoPageAntes.viewModel;

        // Empilha SetorNode por cima de PicoNode
        final setorNode = SetorNode(
          cragId: 'pico_pilha',
          setorNome: 'Setor Pilha',
          parent: picoNode,
        );
        controller.navigateTo(setorNode);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        final navDurante = tester.widget<Navigator>(find.byType(Navigator).last);
        expect(navDurante.pages.length, equals(3));
        expect(identical(navDurante.pages[1], pagePicoAntes), isTrue);

        final picoPageDurante = tester.widget<PicoDetailsPage>(
          find.byType(PicoDetailsPage, skipOffstage: false),
        );
        expect(identical(picoPageDurante.viewModel, viewModelAntes), isTrue);

        // Desempilha SetorNode de volta para PicoNode via Navigator.pop (exercitando onDidRemovePage)
        tester.state<NavigatorState>(find.byType(Navigator).last).pop();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        final navDepois = tester.widget<Navigator>(find.byType(Navigator).last);
        expect(navDepois.pages.length, equals(2));
        expect(identical(navDepois.pages[1], pagePicoAntes), isTrue);

        final picoPageDepois = tester.widget<PicoDetailsPage>(
          find.byType(PicoDetailsPage, skipOffstage: false),
        );
        expect(identical(picoPageDepois.viewModel, viewModelAntes), isTrue);
      },
    );

    testWidgets(
      'acionar botão Voltar do sistema na raiz da HomeNode minimiza a tarefa via canal de ciclo de vida sem destruir a Engine',
      (tester) async {
        final chamadasCicloVida = <String>[];
        final chamadasPlataforma = <String>[];

        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          AppNav.canalCicloVida,
          (MethodCall call) async {
            chamadasCicloVida.add(call.method);
            return true;
          },
        );
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          (MethodCall call) async {
            chamadasPlataforma.add(call.method);
            return null;
          },
        );
        addTearDown(() {
          tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            AppNav.canalCicloVida,
            null,
          );
          tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            SystemChannels.platform,
            null,
          );
        });

        final controller = TreeNavigationController();
        repo.loadEmpty();

        await tester.pumpWidget(
          MaterialApp(
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: repo,
              syncService: syncService,
              treeController: controller,
            ),
          ),
        );
        await tester.pump();

        // Em uma aba secundária (Explorar), o primeiro Voltar retorna para a HomeNode
        TreeNavigationWrapper.switchTab(1);
        await tester.pump();
        expect(controller.currentNode, isA<BrowseNode>());

        await tester.binding.handlePopRoute();
        await tester.pump();
        expect(controller.currentNode, isA<HomeNode>());
        expect(chamadasCicloVida, isEmpty);

        // Na raiz da HomeNode, o Voltar invoca minimizarTarefa sem chamar SystemNavigator.pop
        await tester.binding.handlePopRoute();
        await tester.pump();

        expect(chamadasCicloVida, equals(['minimizarTarefa']));
        expect(chamadasPlataforma, isNot(contains('SystemNavigator.pop')));
      },
    );

    testWidgets(
      'cobre sincronização de picoAbertoId para modais textuais/mapas, reset da Home, SnackBars de sincronização e fechamento de feedback via Voltar',
      (tester) async {
        final controller = TreeNavigationController();
        repo.loadEmpty();

        late BuildContext ctxInterno;
        await tester.pumpWidget(
          BetterFeedback(
            child: MaterialApp(
              theme: ThemeData(extensions: const [AppColors.dark]),
              home: TreeNavigationWrapper(
                key: TreeNavigationWrapper.navKey,
                datasetRepo: repo,
                syncService: syncService,
                treeController: controller,
                child: Builder(
                  builder: (context) {
                    ctxInterno = context;
                    return const Scaffold(body: Text('Host'));
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        // 1. switchTab(0) já estando em HomeNode aciona triggerHomeReset
        final resetAntes = repo.homeResetTrigger.value;
        TreeNavigationWrapper.switchTab(0);
        await tester.pump();
        expect(repo.homeResetTrigger.value, equals(resetAntes + 1));

        // 2. _sincronizarPicoAbertoId para TextNode e MapasCarrosselNode
        controller.navigateTo(
          const TextNode(
            title: 'Aviso',
            content: 'Texto',
            cragId: 'pico_txt',
            parent: HomeNode(),
          ),
        );
        await tester.pump();
        expect(syncService.picoAbertoId.value, equals('pico_txt'));

        controller.navigateTo(
          const MapasCarrosselNode(
            cragId: 'pico_mapa_carrossel',
            initialIndex: 0,
            mapas: [],
            parent: HomeNode(),
          ),
        );
        await tester.pump();
        expect(syncService.picoAbertoId.value, equals('pico_mapa_carrossel'));
        controller.goHome();
        await tester.pump();

        // 3. SnackBars de atualização de croqui online e status de sincronização
        repo.editorDeCroqui.isExperimentalMode.value = false;
        repo.notificarCroquiOnlineAtualizadoNaUI('Serra do Cipó');
        await tester.pump();
        expect(find.text('O guia de Serra do Cipó foi atualizado!'), findsOneWidget);
        ScaffoldMessenger.of(ctxInterno).clearSnackBars();
        await tester.pump();

        syncService.lastSyncWasAuto.value = true;
        syncService.syncStatus.value = SyncStatus.error;
        await tester.pump();
        expect(
          find.text('Erro ao sincronizar os dados. Tente novamente mais tarde.'),
          findsOneWidget,
        );
        ScaffoldMessenger.of(ctxInterno).clearSnackBars();
        await tester.pump();

        syncService.quantidadeCroquisBaixadosAtualizadosNoUltimoSync.value = 1;
        syncService.syncStatus.value = SyncStatus.justUpdated;
        await tester.pump();
        expect(
          find.text('Seus croquis baixados foram atualizados!'),
          findsOneWidget,
        );

        // 4. Com SubmitFeedbackUseCase.isFeedbackOpen ativo, acionar Voltar no PopScope esconde o feedback
        SubmitFeedbackUseCase.isFeedbackOpen.value = true;
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(SubmitFeedbackUseCase.isFeedbackOpen.value, isFalse);
      },
    );

    testWidgets(
      'exibe ModalCroquiSemConexao quando itemSemConexaoInicial é fornecido no Cold Start e navega ao tentar novamente',
      (tester) async {
        final controller = TreeNavigationController();
        repo.loadEmpty();

        const itemOffline = ItemCatalogoBusca(
          uid: 'uidSetorCold14',
          tipo: 'setor',
          croquiUid: 'uidCroquiCold1',
          idSlug: 'br_mg_serra_cipo',
          nome: 'Setor Véu da Noiva',
          picoNome: 'Serra do Cipó',
          cidade: 'Santana do Riacho',
          estado: 'MG',
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(extensions: const [AppColors.dark]),
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: repo,
              syncService: syncService,
              treeController: controller,
              linkInicialProcessado: Uri.parse('https://aresta.cc/uidSetorCold14'),
              itemSemConexaoInicial: itemOffline,
              child: const Scaffold(body: Text('Home Cold Start')),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ModalCroquiSemConexao), findsOneWidget);
        expect(find.textContaining('Setor Véu da Noiva'), findsOneWidget);

        // Carrega o croqui em memória e toca em Tentar novamente
        final croquiCipo = Croqui()
          ..id = 'br_mg_serra_cipo'
          ..uid = 'uidCroquiCold1'
          ..picos.add(
            Pico()
              ..nome = 'Serra do Cipó'
              ..setoresOuGrupos.add(
                SetorOuGrupo()
                  ..setor = (ArquivoSetor()
                    ..conteudo = (Setor()
                      ..uid = 'uidSetorCold14'
                      ..nome = 'Setor Véu da Noiva')),
              ),
          );
        repo.activeDataset.value = TopoDataset(
          picosBaixados: [
            {
              'id': 'br_mg_serra_cipo',
              'data': {'pico': croquiCipo.picos.first, 'croqui': croquiCipo},
            },
          ],
          picosDisponiveis: [],
        );

        await tester.tap(find.text('Tentar novamente'));
        await tester.pumpAndSettle();

        expect(find.byType(ModalCroquiSemConexao), findsNothing);
        expect(controller.currentNode, isA<SetorNode>());
        expect(
          (controller.currentNode as SetorNode).setorNome,
          equals('Setor Véu da Noiva'),
        );
      },
    );

    testWidgets(
      'fluxo Home -> Perfil (deslogado) -> Entrar na conta -> Login -> Abrir configurações do app -> Configurações com retorno simétrico (PMA-0014)',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final repoCaderneta = RepositorioCadernetaLocal(preferencias: prefs);
        await repoCaderneta.inicializar();
        final auth = await criarAutenticacaoRealTeste(
          repositorio: repoCaderneta,
          instalarComoInstanciaGlobal: true,
        );
        final servicoAuth = auth.servico;
        addTearDown(() {
          ServicoAutenticacaoLocal.redefinirParaTestes();
        });

        final controller = TreeNavigationController();
        repo.loadEmpty();

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: repo,
              syncService: syncService,
              treeController: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Toca na 3ª aba (Perfil) na barra inferior enquanto deslogado -> PerfilNode(HomeNode) direto no IndexedStack
        await tester.tap(find.byKey(const Key('btn_nav_perfil')));
        await tester.pumpAndSettle();
        expect(controller.currentNode, isA<PerfilNode>());
        final bottomNavDeslogado = tester.widget<BottomNavigationBar>(
          find.byType(BottomNavigationBar),
        );
        expect(bottomNavDeslogado.currentIndex, equals(2));

        // 1b. Aciona "Entrar na conta" no Perfil deslogado -> empilha LoginNode(PerfilNode(HomeNode)) sem atalhos extras
        await tester.ensureVisible(
          find.byKey(const Key('item_menu_entrar_conta')),
        );
        await tester.tap(find.byKey(const Key('item_menu_entrar_conta')));
        await tester.pumpAndSettle();
        expect(controller.currentNode, isA<LoginNode>());
        expect(controller.currentNode.parent, isA<PerfilNode>());
        expect(find.byKey(const Key('btn_abrir_configuracoes_login')), findsNothing);
        expect(find.byKey(const Key('btn_abrir_croquis_offline_login')), findsNothing);

        // 2. Volta ao Perfil deslogado e abre Configurações direto do Hub do Perfil -> SettingsNode
        controller.goBack();
        await tester.pumpAndSettle();
        expect(controller.currentNode, isA<PerfilNode>());

        await tester.ensureVisible(
          find.byKey(const Key('item_menu_configuracoes')),
        );
        await tester.tap(
          find.byKey(const Key('item_menu_configuracoes')),
        );
        await tester.pumpAndSettle();
        expect(controller.currentNode, isA<SettingsNode>());
        expect(controller.currentNode.parent, isA<PerfilNode>());

        // 3. Ao voltar da SettingsPage -> PerfilNode -> HomeNode
        controller.goBack();
        await tester.pumpAndSettle();
        expect(controller.currentNode, isA<PerfilNode>());

        controller.goBack();
        await tester.pumpAndSettle();
        expect(controller.currentNode, isA<HomeNode>());
        expect(find.byKey(const Key('btn_nav_perfil')), findsOneWidget);

        // 4. Toque longo em btn_nav_perfil abre SettingsNode diretamente mesmo deslogado
        await tester.longPress(find.byKey(const Key('btn_nav_perfil')));
        await tester.pumpAndSettle();
        expect(controller.currentNode, isA<SettingsNode>());
        controller.goBack();
        await tester.pumpAndSettle();
        expect(controller.currentNode, isA<HomeNode>());

        // 5. Quando autenticado, tocar na 3ª aba exibe HubPerfilCadernetaPage integrada ao IndexedStack (selectedIndex = 2)
        await servicoAuth.entrarComGoogle();
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('btn_nav_perfil')));
        await tester.pumpAndSettle();
        expect(controller.currentNode, isA<PerfilNode>());
        final bottomNav = tester.widget<BottomNavigationBar>(
          find.byType(BottomNavigationBar),
        );
        expect(bottomNav.currentIndex, equals(2));
      },
    );

    testWidgets(
      'autenticar a partir de aba secundária (Explorar -> Login -> Perfil) mantém barra inferior ativa na 3ª aba, atualiza avatar reativamente e preserva Perfil no IndexedStack ao sair',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final repoCaderneta = RepositorioCadernetaLocal(preferencias: prefs);
        await repoCaderneta.inicializar();
        final auth = await criarAutenticacaoRealTeste(
          repositorio: repoCaderneta,
          instalarComoInstanciaGlobal: true,
        );
        final servicoAuth = auth.servico;
        addTearDown(() {
          ServicoAutenticacaoLocal.redefinirParaTestes();
        });

        final controller = TreeNavigationController();
        repo.loadEmpty();

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: repo,
              syncService: syncService,
              treeController: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Navega para a aba Explorar (BrowseNode)
        TreeNavigationWrapper.switchTab(1);
        await tester.pumpAndSettle();
        expect(controller.currentNode, isA<BrowseNode>());

        // 2. A partir de Explorar, abre LoginNode(BrowseNode) e conclui login:
        // PerfilNode(BrowseNode) DEVE ser reconhecido como aba base na barra inferior (selectedIndex = 2)!
        final contextoNav = TreeNavigationWrapper.navKey.currentContext!;
        AppNav.toLogin(contextoNav);
        await tester.pumpAndSettle();
        expect(controller.currentNode, isA<LoginNode>());
        expect(controller.currentNode.parent, isA<BrowseNode>());

        await servicoAuth.entrarComGoogle();
        AppNav.toPerfil(contextoNav);
        await tester.pumpAndSettle();

        expect(controller.currentNode, isA<PerfilNode>());
        expect(controller.currentNode.parent, isA<BrowseNode>());
        expect(find.byType(BottomNavigationBar), findsOneWidget);
        final barra = tester.widget<BottomNavigationBar>(
          find.byType(BottomNavigationBar),
        );
        expect(barra.currentIndex, equals(2));
        expect(find.byType(HubPerfilCadernetaPage), findsOneWidget);

        // 3. Quando o perfil recebe fotoUrl válida, o ícone da 3ª aba troca reativamente para o CircleAvatar 24x24
        expect(
          find.descendant(
            of: find.byKey(const Key('btn_nav_perfil')),
            matching: find.byIcon(Icons.person_rounded),
          ),
          findsOneWidget,
        );
        const pngTransparente1x1 =
            'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=';
        await repoCaderneta.salvarPerfil(
          repoCaderneta.obterPerfil().copyWith(fotoUrl: pngTransparente1x1),
        );
        await tester.pump();
        expect(
          find.descendant(
            of: find.byKey(const Key('btn_nav_perfil')),
            matching: find.byType(CircleAvatar),
          ),
          findsOneWidget,
        );

        // 4. Voltar a partir de PerfilNode(BrowseNode) retorna para BrowseNode (Explorar)
        controller.goBack();
        await tester.pumpAndSettle();
        expect(controller.currentNode, isA<BrowseNode>());

        // 5. Ao encerrar sessão, HubPerfilCadernetaPage permanece preservada no IndexedStack (acessível sem login)
        await servicoAuth.encerrarSessao();
        await tester.pumpAndSettle();
        expect(
          find.byType(HubPerfilCadernetaPage, skipOffstage: false),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'preserva chaves únicas entre picos distintos na pilha e atualiza Page cacheada quando campos do nó mudam',
      (tester) async {
        final croquiA = Croqui()
          ..id = 'pico_a'
          ..picos.add(
            Pico()
              ..nome = 'Serra A'
              ..setoresOuGrupos.add(
                SetorOuGrupo()
                  ..setor = (ArquivoSetor()
                    ..conteudo = (Setor()
                      ..nome = 'Setor Alfa'
                      ..mapas.add(Mapa()..caminhoImagemMapa = 'mapa1.png')
                      ..mapas.add(Mapa()..caminhoImagemMapa = 'mapa2.png'))),
              ),
          );
        final croquiB = Croqui()
          ..id = 'pico_b'
          ..picos.add(
            Pico()
              ..nome = 'Serra B'
              ..setoresOuGrupos.add(
                SetorOuGrupo()
                  ..setor = (ArquivoSetor()
                    ..conteudo = (Setor()..nome = 'Setor Beta')),
              ),
          );
        repo.gerenciadorSessaoOnline.registrarCroquiOnline('pico_a', croquiA);
        repo.gerenciadorSessaoOnline.registrarCroquiOnline('pico_b', croquiB);
        repo.activeDataset.value = TopoDataset(
          picosDisponiveis: [],
          downloadedPicos: [],
          croquisBaixados: [croquiA, croquiB],
        );

        final controller = TreeNavigationController();
        await tester.pumpWidget(
          MaterialApp(
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: repo,
              syncService: syncService,
              treeController: controller,
            ),
          ),
        );
        await tester.pump();

        // Empilha SetoresNode de dois picos distintos na mesma trilha sem colidir ValueKey
        const setoresA = SetoresNode(cragId: 'pico_a', parent: HomeNode());
        const setoresB = SetoresNode(cragId: 'pico_b', parent: setoresA);
        controller.navigateTo(setoresB);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(tester.takeException(), isNull);
        expect(find.byType(SetoresPage), findsOneWidget);
        expect(find.text('Serra B'), findsWidgets);

        // Navega para MapasCarrosselNode no índice 0 e em seguida atualiza para índice 1 no mesmo nó lógico
        const itensCarrossel = [
          CarrosselItemData(
            mapaCaminhoImagem: 'mapa1.png',
            setorContextNome: 'Setor Alfa',
          ),
          CarrosselItemData(
            mapaCaminhoImagem: 'mapa2.png',
            setorContextNome: 'Setor Alfa',
          ),
        ];
        final png1x1 = MemoryImage(
          Uint8List.fromList([
            0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
            0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
            0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
            0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
            0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
            0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
            0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
            0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
            0x42, 0x60, 0x82,
          ]),
        );
        controller.navigateTo(
          MapasCarrosselNode(
            cragId: 'pico_a',
            initialIndex: 0,
            mapas: itensCarrossel,
            imageProviderOverride: png1x1,
            parent: const HomeNode(),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(find.byType(MapasCarrosselPage), findsOneWidget);
        expect(find.text('01 de 02'), findsOneWidget);

        controller.navigateTo(
          MapasCarrosselNode(
            cragId: 'pico_a',
            initialIndex: 1,
            mapas: itensCarrossel,
            imageProviderOverride: png1x1,
            parent: controller.currentNode,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(find.text('02 de 02'), findsOneWidget);
      },
    );

    testWidgets(
      'preserva a mesma instância de PicoViewModel em atualizações de activeDataset, descarta SettingsViewModel ao sair e pausa TickerMode em abas cobertas',
      (tester) async {
        final croquiV1 = Croqui()
          ..id = 'pico_reativo'
          ..picos.add(Pico()..nome = 'Pico Versão 1');
        repo.activeDataset.value = TopoDataset(
          picosDisponiveis: [],
          downloadedPicos: [
            ResumoPico(
              id: 'pico_reativo',
              nome: 'Pico Versão 1',
              local: 'BH, MG',
              pico: croquiV1.picos.first,
              croqui: croquiV1,
            ),
          ],
          croquisBaixados: [croquiV1],
        );

        final controller = TreeNavigationController();
        await tester.pumpWidget(
          MaterialApp(
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: repo,
              syncService: syncService,
              treeController: controller,
            ),
          ),
        );
        await tester.pump();

        // Visita aba Explorar (índice 1): TickerMode ativo quando visível e descoberta
        TreeNavigationWrapper.switchTab(1);
        await tester.pump(const Duration(milliseconds: 200));
        final contextoExplorarAtivo = tester.element(find.byType(ExplorarPage));
        expect(TickerMode.of(contextoExplorarAtivo), isTrue);

        // Empilha PicoNode sobre BrowseNode: ExplorarPage fica coberta -> TickerMode pausado!
        controller.navigateTo(
          PicoNode(cragId: 'pico_reativo', parent: controller.currentNode),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        final contextoExplorarCoberto = tester.element(
          find.byType(ExplorarPage, skipOffstage: false),
        );
        expect(TickerMode.of(contextoExplorarCoberto), isFalse);

        final vmAntes = tester
            .state<PicoDetailsPageState>(find.byType(PicoDetailsPage))
            .viewModel;
        expect(find.text('PICO VERSÃO 1'), findsOneWidget);

        // Atualiza activeDataset com nova versão do croqui: ViewModel NÃO deve ser recriado, mas os dados devem atualizar
        final croquiV2 = Croqui()
          ..id = 'pico_reativo'
          ..picos.add(Pico()..nome = 'Pico Versão 2');
        repo.activeDataset.value = TopoDataset(
          picosDisponiveis: [],
          downloadedPicos: [
            ResumoPico(
              id: 'pico_reativo',
              nome: 'Pico Versão 2',
              local: 'BH, MG',
              pico: croquiV2.picos.first,
              croqui: croquiV2,
            ),
          ],
          croquisBaixados: [croquiV2],
        );
        await tester.pump();

        final vmDepois = tester
            .state<PicoDetailsPageState>(find.byType(PicoDetailsPage))
            .viewModel;
        expect(vmDepois, same(vmAntes));
        expect(find.text('PICO VERSÃO 2'), findsOneWidget);

        // Abre SettingsNode e verifica que ao voltar nenhum erro ocorre ao notificar preferências após o dispose de SettingsViewModel
        controller.navigateTo(SettingsNode(controller.currentNode));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(find.byType(SettingsPage), findsOneWidget);

        // Fecha PicoNode e SettingsNode voltando até HomeNode
        controller.goHome();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 450));
        expect(find.byType(SettingsPage), findsNothing);
        expect(find.byType(PicoDetailsPage), findsNothing);
        await ControladorExploracaoClimaBeta.instancia.definirAtivo(false);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'botão voltar do sistema fecha modais de compartilhamento, estimativa de viagem e privacidade sem desempilhar o nó da árvore',
      (tester) async {
        final controller = TreeNavigationController();
        await tester.pumpWidget(
          MaterialApp(
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: repo,
              syncService: syncService,
              treeController: controller,
            ),
          ),
        );
        await tester.pump();

        TreeNavigationWrapper.switchTab(2);
        await tester.pump(const Duration(milliseconds: 200));
        expect(controller.currentNode, isA<PerfilNode>());

        final ctxInterno = tester.element(find.byType(PerfilPage));

        // 1. FolhaEstimativaViagemPico
        unawaited(
          FolhaEstimativaViagemPico.exibir(
            ctxInterno,
            tituloPico: 'Serra do Cipó',
            tempoMedio: '~1h 20min',
            distanciaEstradaKm: '98.0 km',
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(FolhaEstimativaViagemPico), findsOneWidget);

        await tester.binding.handlePopRoute();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(FolhaEstimativaViagemPico), findsNothing);
        expect(controller.currentNode, isA<PerfilNode>());

        // 2. exibirModalDadosPrivacidade
        unawaited(
          exibirModalDadosPrivacidade(
            ctxInterno,
            autorIdPublico: 'x8siJek3FiG3aB',
            aoCopiarId: () {},
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(ModalDadosPrivacidade), findsOneWidget);

        await tester.binding.handlePopRoute();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(ModalDadosPrivacidade), findsNothing);
        expect(controller.currentNode, isA<PerfilNode>());

        // 3. exibirModalCompartilhamentoEntidade
        final pico = Pico()..nome = 'Serra do Cipó';
        final croqui = Croqui()
          ..id = 'serra_cipo'
          ..uid = 'x8siJek3FiG3aB'
          ..picos.add(pico);
        unawaited(
          exibirModalCompartilhamentoEntidade(
            ctxInterno,
            dados: ConstrutorCartaoCompartilhamento.dePico(
              idCroqui: 'serra_cipo',
              croqui: croqui,
              pico: pico,
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(ModalCompartilhamentoEntidade), findsOneWidget);

        await tester.binding.handlePopRoute();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(ModalCompartilhamentoEntidade), findsNothing);
        expect(controller.currentNode, isA<PerfilNode>());

        // 3b. abrirPaginaExcluirConta no Navigator raiz fecha apenas o modal no botão voltar do SO
        final completadorExclusao = Completer<String?>();
        unawaited(
          abrirPaginaExcluirConta(
            ctxInterno,
            nomePublico: 'Renato',
            aoExecutarExclusao: () => completadorExclusao.future,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byKey(const Key('pagina_excluir_conta')), findsOneWidget);

        await tester.binding.handlePopRoute();
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(find.byKey(const Key('pagina_excluir_conta')), findsNothing);
        expect(controller.currentNode, isA<PerfilNode>());

        // Enquanto exclusão está em andamento, botão voltar do SO permanece bloqueado sem recuar a árvore
        unawaited(
          abrirPaginaExcluirConta(
            ctxInterno,
            nomePublico: 'Renato',
            aoExecutarExclusao: () => completadorExclusao.future,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await tester.ensureVisible(
          find.byKey(const Key('checkbox_ciencia_exclusao_conta')),
        );
        await tester.tap(
          find.byKey(const Key('checkbox_ciencia_exclusao_conta')),
        );
        await tester.ensureVisible(
          find.byKey(const Key('campo_confirmacao_exclusao_conta')),
        );
        await tester.enterText(
          find.byKey(const Key('campo_confirmacao_exclusao_conta')),
          'renato',
        );
        await tester.pump();
        await tester.ensureVisible(
          find.byKey(const Key('btn_confirmar_exclusao_conta')),
        );
        await tester.tap(find.byKey(const Key('btn_confirmar_exclusao_conta')));
        await tester.pump();

        await tester.binding.handlePopRoute();
        await tester.pump();
        expect(find.byKey(const Key('pagina_excluir_conta')), findsOneWidget);
        expect(controller.currentNode, isA<PerfilNode>());

        completadorExclusao.complete(null);
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(find.byKey(const Key('pagina_excluir_conta')), findsNothing);
        expect(controller.currentNode, isA<PerfilNode>());

        // 4. Alternar idioma notifica TreeNavigationWrapper._aoMudarIdioma sem perder o nó atual
        ControladorIdiomaApp.instancia.definirIdioma(IdiomaApp.ingles);
        await tester.pump();
        ControladorIdiomaApp.instancia.definirIdioma(IdiomaApp.portugues);
        await tester.pump();
        expect(controller.currentNode, isA<PerfilNode>());

        // 5. PageListenableBuilder recua automaticamente via AppNav.back quando o pico foi removido do dataset
        repo.activeDataset.value = TopoDataset(
          picosDisponiveis: [],
          picosBaixados: [
            const ResumoPico(
              id: 'lazy_inexistente',
              nome: 'Lazy',
              local: 'MG',
              isDownloaded: true,
            ),
          ],
          croquisBaixados: [],
        );
        controller.navigateTo(
          PicoNode(cragId: 'pico_apagado', parent: controller.currentNode),
        );
        await tester.pump();
        await tester.pump();
        expect(controller.currentNode, isA<PerfilNode>());
      },
    );

    testWidgets(
      'poda MapaGlobalNode da pilha ativa quando globoClimaBetaAtivo transita de false para true',
      (tester) async {
        ControladorExploracaoClimaBeta.instancia.restaurarPadraoEmMemoria();
        addTearDown(
          ControladorExploracaoClimaBeta.instancia.restaurarPadraoEmMemoria,
        );

        final controller = TreeNavigationController(
          estadoInicial: const ArvoreNavegacao(
            noAtual: MapaGlobalNode(
              picoIds: ['bau'],
              parent: BrowseNode(HomeNode()),
            ),
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: repo,
              syncService: syncService,
              treeController: controller,
              child: const Scaffold(body: Text('HostPodaMapa')),
            ),
          ),
        );
        await tester.pump();
        expect(controller.currentNode, isA<MapaGlobalNode>());

        await ControladorExploracaoClimaBeta.instancia.definirAtivo(true);
        await tester.pump();

        expect(controller.currentNode, isA<BrowseNode>());
      },
    );

    testWidgets(
      'trocar de aba saindo de Explorar e voltar preserva o texto buscado sem reabrir foco na caixa de busca',
      (tester) async {
        ControladorExploracaoClimaBeta.instancia.restaurarPadraoEmMemoria();
        addTearDown(
          ControladorExploracaoClimaBeta.instancia.restaurarPadraoEmMemoria,
        );

        repo.activeDataset.value = TopoDataset(
          picosDisponiveis: [
            const ResumoPico(
              id: 'cipo',
              nome: 'Serra do Cipó',
              local: 'MG',
              isDownloaded: false,
            ),
          ],
          picosBaixados: const [],
          croquisBaixados: const [],
        );

        final controller = TreeNavigationController(
          estadoInicial: const ArvoreNavegacao(
            noAtual: BrowseNode(HomeNode()),
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: repo,
              syncService: syncService,
              treeController: controller,
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        final campoBusca = find.descendant(
          of: find.byType(ExplorarPage),
          matching: find.byType(TextField),
        );
        await tester.tap(campoBusca);
        await tester.pump();
        await tester.enterText(campoBusca, 'Cipó');
        await tester.pump();

        EditableText textoEditavelBusca() => tester.widget<EditableText>(
          find.descendant(
            of: find.byType(ExplorarPage, skipOffstage: false),
            matching: find.byType(EditableText, skipOffstage: false),
            skipOffstage: false,
          ),
        );
        expect(textoEditavelBusca().focusNode.hasFocus, isTrue);

        // Troca de aba via controlador (cobre inclusive mudanca sem toque externo, ex: botao voltar)
        controller.navigateTo(const PerfilNode(HomeNode()));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(textoEditavelBusca().focusNode.hasFocus, isFalse);

        // Retorna para a aba Explorar: texto permanece, mas foco NAO reabre
        controller.navigateTo(const BrowseNode(HomeNode()));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(textoEditavelBusca().controller.text, equals('Cipó'));
        expect(textoEditavelBusca().focusNode.hasFocus, isFalse);

        // A caixa continua aceitando foco normalmente quando o usuario tocar nela de novo
        await tester.tap(campoBusca);
        await tester.pump();
        expect(textoEditavelBusca().focusNode.hasFocus, isTrue);
        await tester.pump(const Duration(milliseconds: 600));
      },
    );

    testWidgets(
      'empilhar rota filha sobre Explorar e voltar preserva o texto buscado sem reabrir foco na caixa de busca',
      (tester) async {
        ControladorExploracaoClimaBeta.instancia.restaurarPadraoEmMemoria();
        addTearDown(
          ControladorExploracaoClimaBeta.instancia.restaurarPadraoEmMemoria,
        );

        final pico = Pico()..nome = 'Serra do Cipó';
        final croqui = Croqui()
          ..id = 'cipo'
          ..nome = 'Serra do Cipó'
          ..picos.add(pico);
        repo.activeDataset.value = TopoDataset(
          picosDisponiveis: [
            const ResumoPico(
              id: 'cipo',
              nome: 'Serra do Cipó',
              local: 'MG',
              isDownloaded: true,
            ),
          ],
          picosBaixados: [
            const ResumoPico(
              id: 'cipo',
              nome: 'Serra do Cipó',
              local: 'MG',
              isDownloaded: true,
            ),
          ],
          croquisBaixados: [croqui],
        );

        final controller = TreeNavigationController(
          estadoInicial: const ArvoreNavegacao(
            noAtual: BrowseNode(HomeNode()),
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: repo,
              syncService: syncService,
              treeController: controller,
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        final campoBusca = find.descendant(
          of: find.byType(ExplorarPage),
          matching: find.byType(TextField),
        );
        await tester.tap(campoBusca);
        await tester.pump();
        await tester.enterText(campoBusca, 'Cipó');
        await tester.pump();

        EditableText textoEditavelBusca() => tester.widget<EditableText>(
          find.descendant(
            of: find.byType(ExplorarPage, skipOffstage: false),
            matching: find.byType(EditableText, skipOffstage: false),
            skipOffstage: false,
          ),
        );
        expect(textoEditavelBusca().focusNode.hasFocus, isTrue);

        // Empilha PicoNode sobre Explorar sem toque externo (simula tambem teclado fechado pelo botao voltar do Android)
        controller.navigateTo(
          PicoNode(cragId: 'cipo', parent: controller.currentNode),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(find.byType(PicoDetailsPage), findsOneWidget);
        expect(textoEditavelBusca().focusNode.hasFocus, isFalse);

        // Volta para a aba Explorar: texto permanece, mas o foco NAO e restaurado no TextField
        controller.goBack();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(controller.currentNode, isA<BrowseNode>());
        expect(textoEditavelBusca().controller.text, equals('Cipó'));
        expect(textoEditavelBusca().focusNode.hasFocus, isFalse);
        await tester.pump(const Duration(milliseconds: 600));
      },
    );

    testWidgets(
      'voltar nativo do SO apos abrir ExplorarLocalPage em pico online exibe ModalConfirmacaoSaida, suprime no mesmo dia e reinicia no dia local seguinte',
      (tester) async {
        var dataAtual = DateTime(2026, 12, 20, 14, 0);
        ModalConfirmacaoSaida.resetarSessaoParaTestes(
          relogio: () => dataAtual,
        );
        addTearDown(ModalConfirmacaoSaida.resetarSessaoParaTestes);
        ControladorExploracaoClimaBeta.instancia.restaurarPadraoEmMemoria();
        addTearDown(
          ControladorExploracaoClimaBeta.instancia.restaurarPadraoEmMemoria,
        );

        final picoOnline = Pico()
          ..nome = 'Serra do Cipó Online'
          ..urlGoogleMaps = 'https://maps.google.com/?q=-19.34,-43.62';
        final croquiOnline = Croqui()
          ..id = 'cipo_online'
          ..nome = 'Serra do Cipó Online'
          ..picos.add(picoOnline);

        repo.activeDataset.value = TopoDataset(
          picosDisponiveis: [
            const ResumoPico(
              id: 'cipo_online',
              nome: 'Serra do Cipó Online',
              local: 'MG',
              isDownloaded: false,
            ),
          ],
          picosBaixados: const [],
          croquisBaixados: const [],
        );
        repo.gerenciadorSessaoOnline.registrarCroquiOnline(
          'cipo_online',
          croquiOnline,
        );

        final controller = TreeNavigationController(
          estadoInicial: const ArvoreNavegacao(
            noAtual: BrowseNode(HomeNode()),
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: repo,
              syncService: syncService,
              treeController: controller,
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        // 1. Abre pico online a partir da aba Explorar
        final noPico = PicoNode(
          cragId: 'cipo_online',
          parent: controller.currentNode,
        );
        controller.navigateTo(noPico);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(find.byType(PicoDetailsPage), findsOneWidget);

        // 2. Abre ExplorarLocalPage (onde fica o atalho para Google Maps)
        controller.navigateTo(
          ExplorarLocalNode(cragId: 'cipo_online', parent: noPico),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(find.byType(ExplorarLocalPage), findsOneWidget);

        // 3. Back nativo do SO sai de ExplorarLocalPage de volta para PicoDetailsPage sem abrir modal
        await tester.binding.handlePopRoute();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(controller.currentNode, isA<PicoNode>());
        expect(find.byType(PicoDetailsPage), findsOneWidget);
        expect(find.byType(ModalConfirmacaoSaida), findsNothing);

        // 4. Back nativo do SO na PicoDetailsPage intercepta saída e abre Guardião mantendo PicoDetailsPage montada
        await tester.binding.handlePopRoute();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(controller.currentNode, isA<PicoNode>());
        expect(find.byType(PicoDetailsPage), findsOneWidget);
        expect(find.byType(ModalConfirmacaoSaida), findsOneWidget);

        // 5. Confirma "Sair sem Salvar" e retorna para BrowseNode
        await tester.tap(find.text('Sair sem Salvar'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(find.byType(ModalConfirmacaoSaida), findsNothing);
        expect(controller.currentNode, isA<BrowseNode>());

        // 6. Mesmo dia local: reentra no pico online e aciona back nativo -> sai direto sem modal
        dataAtual = DateTime(2026, 12, 20, 23, 30);
        controller.navigateTo(
          PicoNode(cragId: 'cipo_online', parent: controller.currentNode),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(find.byType(PicoDetailsPage), findsOneWidget);

        await tester.binding.handlePopRoute();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(find.byType(ModalConfirmacaoSaida), findsNothing);
        expect(controller.currentNode, isA<BrowseNode>());

        // 7. Dia local seguinte (processo mantido vivo em RAM via moveTaskToBack):
        // reentra no pico online e aciona back nativo -> volta a exibir o Guardião
        dataAtual = DateTime(2026, 12, 21, 8, 0);
        controller.navigateTo(
          PicoNode(cragId: 'cipo_online', parent: controller.currentNode),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(find.byType(PicoDetailsPage), findsOneWidget);

        await tester.binding.handlePopRoute();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(controller.currentNode, isA<PicoNode>());
        expect(find.byType(ModalConfirmacaoSaida), findsOneWidget);
        await tester.pump(const Duration(milliseconds: 600));
      },
    );

    testWidgets(
      'AppNav.home a partir de subpágina profunda de croqui online aciona Guardião e conclui ida direta para HomeNode, e aba Perfil exibe contagem de croquis offline do datasetRepo injetado',
      (tester) async {
        ModalConfirmacaoSaida.resetarSessaoParaTestes(
          relogio: () => DateTime(2026, 12, 22, 10, 0),
        );
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final repoCaderneta = RepositorioCadernetaLocal(preferencias: prefs);
        await repoCaderneta.inicializar();
        final auth = await criarAutenticacaoRealTeste(
          repositorio: repoCaderneta,
          instalarComoInstanciaGlobal: true,
        );
        final servicoAuth = auth.servico;
        addTearDown(() {
          ServicoAutenticacaoLocal.redefinirParaTestes();
          ModalConfirmacaoSaida.resetarSessaoParaTestes();
        });

        final croquiOnline = Croqui(
          id: 'online_home_guard',
          nome: 'Pedra Online Guard',
          picos: [
            Pico(
              nome: 'Pedra Online Guard',
              descricao: 'Acesso trilha',
            ),
          ],
        );
        final croquiOfflineSalvo = Croqui(
          id: 'offline_salvo_1',
          nome: 'Salvo 1',
          picos: [Pico(nome: 'Salvo 1')],
        );
        repo.gerenciadorSessaoOnline.registrarCroquiOnline(
          'online_home_guard',
          croquiOnline,
        );
        repo.activeDataset.value = TopoDataset(
          picosDisponiveis: [
            ResumoPico(
              id: 'online_home_guard',
              nome: 'Pedra Online Guard',
              local: 'MG',
              isDownloaded: false,
            ),
          ],
          picosBaixados: [
            ResumoPico(
              id: 'offline_salvo_1',
              nome: 'Salvo 1',
              local: 'MG',
              isDownloaded: true,
              pico: croquiOfflineSalvo.picos.first,
              croqui: croquiOfflineSalvo,
            ),
          ],
          croquisBaixados: [croquiOfflineSalvo],
        );

        final controller = TreeNavigationController();
        await tester.pumpWidget(
          MaterialApp(
            theme: construirTemaEscuro(),
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: repo,
              syncService: syncService,
              treeController: controller,
            ),
          ),
        );
        await tester.pump();

        // 1. Entra em Browse -> Pico -> ExplorarLocalPage e aciona AppNav.home (retorno direto à Home)
        controller.navigateTo(const BrowseNode(HomeNode()));
        controller.navigateTo(
          PicoNode(cragId: 'online_home_guard', parent: controller.currentNode),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        controller.navigateTo(
          ExplorarLocalNode(
            cragId: 'online_home_guard',
            parent: controller.currentNode,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(find.byType(ExplorarLocalPage), findsOneWidget);

        final ctxSubpagina = tester.element(find.byType(ExplorarLocalPage));
        AppNav.home(ctxSubpagina);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        // Guardião intercepta antes de sair da árvore do croqui
        expect(find.byType(ModalConfirmacaoSaida), findsOneWidget);
        expect(controller.currentNode, isA<ExplorarLocalNode>());

        // Ao confirmar "Sair sem Salvar", vai DIRETO para HomeNode (e não apenas 1 nível para PicoNode!)
        await tester.tap(find.text('Sair sem Salvar'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(ModalConfirmacaoSaida), findsNothing);
        expect(controller.currentNode, isA<HomeNode>());

        // 2. Autentica e abre a aba Perfil (índice 2): deve exibir "(1)" vindo do datasetRepo injetado!
        await servicoAuth.entrarComGoogle();
        await tester.pump();
        TreeNavigationWrapper.switchTab(2);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(controller.currentNode, isA<PerfilNode>());
        expect(find.text('Meus croquis offline (1)'), findsOneWidget);
      },
    );

    testWidgets(
      'jornada ponta a ponta (PMA-0014): 3 abas, carrossel offline no Início, Perfil aberto em 2 seções (deslogado/logado), subpáginas com preservação de scroll, cancelamento/conclusão de login e logout',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final repoCaderneta = RepositorioCadernetaLocal(preferencias: prefs);
        await repoCaderneta.inicializar();
        RepositorioCadernetaLocal.instancia = repoCaderneta;
        final servicoAuth = (await criarAutenticacaoRealTeste(
          repositorio: repoCaderneta,
          instalarComoInstanciaGlobal: true,
        )).servico;
        addTearDown(() {
          ServicoAutenticacaoLocal.redefinirParaTestes();
        });

        final picoSalvo = Pico()
          ..nome = 'Serra do Cipó'
          ..cidade = 'Santana do Riacho'
          ..estado = 'MG'
          ..setoresOuGrupos.add(
            SetorOuGrupo()
              ..setor = (ArquivoSetor()
                ..conteudo = (Setor()..nome = 'Setor Véu')),
          );
        final croquiSalvo = Croqui()
          ..id = 'serra_cipo_e2e'
          ..picos.add(picoSalvo);
        final resumoSalvo = ResumoPico(
          id: 'serra_cipo_e2e',
          nome: 'Serra do Cipó',
          local: 'Santana do Riacho, MG',
          isDownloaded: true,
          pico: picoSalvo,
          croqui: croquiSalvo,
        );
        repo.activeDataset.value = ConjuntoDadosCroqui(
          picosDisponiveis: [resumoSalvo],
          picosBaixados: [resumoSalvo],
          croquisBaixados: [croquiSalvo],
        );

        final controller = TreeNavigationController();
        await tester.pumpWidget(
          MaterialApp(
            theme: construirTemaEscuro(),
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: repo,
              syncService: syncService,
              treeController: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Barra inferior de 3 abas (INÍCIO, EXPLORAR, PERFIL) e carrossel offline no Início
        final barraInicial = tester.widget<BottomNavigationBar>(
          find.byType(BottomNavigationBar),
        );
        expect(barraInicial.items.length, equals(3));
        expect(
          barraInicial.items.map((item) => item.label).toList(),
          equals(['INÍCIO', 'EXPLORAR', 'PERFIL']),
        );
        expect(find.text('COMUNIDADE'), findsNothing);
        expect(find.text('CROQUIS'), findsNothing);
        expect(
          find.byKey(const Key('secao_croquis_salvos_home')),
          findsOneWidget,
        );
        expect(find.text('SALVOS OFFLINE (1)'), findsOneWidget);

        // 2. Toque na 3ª aba (Perfil) desautenticado abre HubPerfilCadernetaPage em 2 seções sem muro de login
        await tester.tap(find.byKey(const Key('btn_nav_perfil')));
        await tester.pumpAndSettle();
        expect(controller.currentNode, isA<PerfilNode>());
        expect(
          tester
              .widget<BottomNavigationBar>(find.byType(BottomNavigationBar))
              .currentIndex,
          equals(2),
        );
        expect(find.text('CONTA E ESCALADAS'), findsOneWidget);
        expect(
          find.byKey(const Key('item_menu_entrar_conta')),
          findsOneWidget,
        );
        expect(find.text('Minha caderneta'), findsNothing);
        expect(find.text('Meus croquis offline (1)'), findsOneWidget);
        expect(find.text('Dados e privacidade'), findsNothing);
        expect(find.byKey(const Key('btn_editar_perfil_hub')), findsNothing);
        expect(find.byKey(const Key('item_menu_sair')), findsNothing);

        // 3. Rola até a Seção 2 (Aplicativo e Comunidade), abre subpáginas e valida retorno com preservação de scroll
        final scrollHubFinder = find.descendant(
          of: find.byType(HubPerfilCadernetaPage),
          matching: find.byType(Scrollable),
        );
        await tester.drag(scrollHubFinder, const Offset(0, -420));
        await tester.pumpAndSettle();

        final offsetAntesSubpagina = tester
            .state<ScrollableState>(scrollHubFinder)
            .position
            .pixels;
        expect(offsetAntesSubpagina, greaterThan(0));
        expect(find.text('APLICATIVO E COMUNIDADE'), findsOneWidget);
        expect(
          find.byKey(const Key('item_menu_configuracoes')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('item_comunidade_sobre_time')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('item_comunidade_whatsapp')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('item_comunidade_termos')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('item_comunidade_sobre_time')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(controller.currentNode, isA<SobreTimeNode>());
        expect(controller.currentNode.parent, isA<PerfilNode>());

        AppNav.back(TreeNavigationWrapper.navKey.currentContext!);
        await tester.pumpAndSettle();
        expect(controller.currentNode, isA<PerfilNode>());
        expect(
          tester
              .state<ScrollableState>(scrollHubFinder)
              .position
              .pixels,
          equals(offsetAntesSubpagina),
        );

        await tester.tap(find.byKey(const Key('item_menu_configuracoes')));
        await tester.pumpAndSettle();
        expect(controller.currentNode, isA<SettingsNode>());
        expect(controller.currentNode.parent, isA<PerfilNode>());

        AppNav.back(TreeNavigationWrapper.navKey.currentContext!);
        await tester.pumpAndSettle();
        expect(controller.currentNode, isA<PerfilNode>());
        expect(
          tester
              .state<ScrollableState>(scrollHubFinder)
              .position
              .pixels,
          equals(offsetAntesSubpagina),
        );

        // Volta ao topo da aba Perfil e valida abertura e retorno de Meus croquis offline
        await tester.drag(scrollHubFinder, const Offset(0, 500));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('item_menu_meus_croquis_offline')),
        );
        await tester.pumpAndSettle();
        expect(controller.currentNode, isA<MeusCroquisNode>());
        expect(
          (controller.currentNode as MeusCroquisNode).origemEntrada,
          equals('perfil_meus_croquis'),
        );
        AppNav.back(TreeNavigationWrapper.navKey.currentContext!);
        await tester.pumpAndSettle();
        expect(controller.currentNode, isA<PerfilNode>());

        // 4. Entrar na conta -> cancelar login devolve a PerfilNode; concluir login autentica PerfilNode
        await tester.tap(find.byKey(const Key('item_menu_entrar_conta')));
        await tester.pumpAndSettle();
        expect(controller.currentNode, isA<LoginNode>());
        expect(controller.currentNode.parent, isA<PerfilNode>());

        AppNav.back(TreeNavigationWrapper.navKey.currentContext!);
        await tester.pumpAndSettle();
        expect(controller.currentNode, isA<PerfilNode>());

        await tester.tap(find.byKey(const Key('item_menu_entrar_conta')));
        await tester.pumpAndSettle();
        expect(controller.currentNode, isA<LoginNode>());

        await servicoAuth.entrarComGoogle();
        AppNav.concluirPosAutenticacao(
          TreeNavigationWrapper.navKey.currentContext!,
        );
        await tester.pumpAndSettle();
        expect(controller.currentNode, isA<PerfilNode>());
        expect(
          tester
              .widget<BottomNavigationBar>(find.byType(BottomNavigationBar))
              .currentIndex,
          equals(2),
        );
        expect(find.byKey(const Key('item_menu_entrar_conta')), findsNothing);
        expect(find.byKey(const Key('btn_editar_perfil_hub')), findsOneWidget);
        expect(find.byKey(const Key('card_metrica_cadenas')), findsOneWidget);
        expect(find.text('Minha caderneta'), findsOneWidget);
        expect(find.text('Dados e privacidade'), findsOneWidget);
        expect(find.byKey(const Key('item_menu_sair')), findsOneWidget);

        // 5. Logout encerra sessão e retorna limpo, deixando Perfil novamente em modo deslogado
        await tester.ensureVisible(find.byKey(const Key('item_menu_sair')));
        await tester.tap(find.byKey(const Key('item_menu_sair')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('btn_confirmar_saida')));
        await tester.pumpAndSettle();

        expect(servicoAuth.estaAutenticado, isFalse);
        expect(controller.currentNode, isA<HomeNode>());

        await tester.tap(find.byKey(const Key('btn_nav_perfil')));
        await tester.pumpAndSettle();
        expect(controller.currentNode, isA<PerfilNode>());
        expect(
          find.byKey(const Key('item_menu_entrar_conta')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('item_menu_sair')), findsNothing);
      },
    );

    testWidgets(
      'isola HeroMode no Navigator aninhado evitando crash de _HeroFlight.divert ao alternar overlay rootNavigator com SnackBar ativo',
      (tester) async {
        final controller = TreeNavigationController();
        repo.loadEmpty();

        await tester.pumpWidget(
          MaterialApp(
            theme: construirTemaEscuro(),
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: repo,
              syncService: syncService,
              treeController: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Empilha MeusCroquisNode sobre a Home e exibe um SnackBar ativo no ScaffoldMessenger raiz
        controller.navigateTo(const MeusCroquisNode(HomeNode()));
        await tester.pumpAndSettle();

        final ctxRaiz = TreeNavigationWrapper.navKey.currentContext!;
        ScaffoldMessenger.of(ctxRaiz).showSnackBar(
          const SnackBar(content: Text('Sincronização em andamento')),
        );
        await tester.pump(const Duration(milliseconds: 50));

        // Abre uma rota imperativa com Scaffold no rootNavigator (como showSearch)
        final navRaiz = Navigator.of(ctxRaiz, rootNavigator: true);
        navRaiz.push<void>(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Center(child: Text('Overlay Busca'))),
          ),
        );
        await tester.pump(const Duration(milliseconds: 120));

        // Altera a pilha do Navigator aninhado enquanto o overlay ainda anima e fecha o overlay
        controller.goBack();
        await tester.pump(const Duration(milliseconds: 80));
        navRaiz.pop();
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(controller.currentNode, isA<HomeNode>());
      },
    );

    testWidgets(
      'dispara gatilho retorno_croqui apenas no retorno calmo de croqui para tela raiz e suprime quando Guardião de Saída interceptou',
      (tester) async {
        var dia = DateTime(2026, 12, 10, 9, 0);
        final armazenamento = ArmazenamentoAvaliacaoLoja(
          relogioLocal: () => dia,
        );
        final canalFake = CanalAvaliacaoLojaFake();
        final telemetriaFake = TelemetriaServiceFake();
        final rc = criarRemoteConfigRealTeste().servico;
        final orq = OrquestradorAvaliacaoLoja(
          armazenamento: armazenamento,
          remoteConfig: rc,
          telemetria: telemetriaFake,
          canal: canalFake,
          verificarOnline: () async => true,
          obterVersaoApp: () async => '0.8.0',
          relogioLocal: () => dia,
          relogioUtc: () => dia.toUtc(),
          ehIosOverride: false,
          emAmbienteTesteOverride: false,
        );
        OrquestradorAvaliacaoLoja.instancia = orq;

        // Torna o usuário elegível por 2 dias de app + 3 dias de croqui (limiares padrão PMA-0056)
        await orq.registrarDiaUsoApp();
        await orq.registrarDiaUsoCroqui();
        dia = DateTime(2026, 12, 11, 10, 0);
        await orq.registrarDiaUsoApp();
        await orq.registrarDiaUsoCroqui();
        dia = DateTime(2026, 12, 12, 10, 0);
        await orq.registrarDiaUsoCroqui();

        final controller = TreeNavigationController();
        repo.loadEmpty();

        await tester.pumpWidget(
          MaterialApp(
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: repo,
              syncService: syncService,
              treeController: controller,
              child: const Scaffold(body: Text('Host Retorno Croqui')),
            ),
          ),
        );
        await tester.pump();

        const picoNode = PicoNode(cragId: 'pico_ret', parent: HomeNode());
        const setorNode = SetorNode(
          cragId: 'pico_ret',
          setorNome: 'Setor 1',
          parent: picoNode,
        );

        // 1. Navegar dentro do croqui NÃO dispara retorno_croqui
        controller.navigateTo(picoNode);
        controller.navigateTo(setorNode);
        controller.goBack();
        await tester.runAsync(() => pumpEventQueue());
        expect(canalFake.chamadasSolicitar, 0);
        expect(telemetriaFake.recordedEvents, isNot(contains('acao_avaliacao_loja')));

        // 2. Saída interceptada pelo Guardião de Saída suprime com motivo guardiao_saida
        VoidCallback? prosseguirGuardiao;
        controller.registrarInterceptadorSaida(picoNode, (prosseguir) {
          prosseguirGuardiao = prosseguir;
          return true;
        });
        controller.goHome();
        prosseguirGuardiao!();
        await tester.runAsync(() => pumpEventQueue());
        expect(canalFake.chamadasSolicitar, 0);
        expect(
          telemetriaFake.recordedParams['acao_avaliacao_loja'],
          {
            'acao': 'suprimido_elegivel',
            'gatilho': 'retorno_croqui',
            'motivo': 'guardiao_saida',
            'plataforma': 'android',
          },
        );

        // 3. Retorno calmo direto do croqui para HomeNode dispara avaliação nativa
        telemetriaFake.clear();
        controller.navigateTo(picoNode);
        controller.goBack();
        await tester.runAsync(() => pumpEventQueue());
        expect(canalFake.chamadasSolicitar, 1);
        expect(
          telemetriaFake.recordedParams['acao_avaliacao_loja']?['acao'],
          'solicitar_nativo',
        );
        expect(
          telemetriaFake.recordedParams['acao_avaliacao_loja']?['gatilho'],
          'retorno_croqui',
        );
      },
    );
  });
}
