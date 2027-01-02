// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../fakes/fabrica_servicos_reais_teste.dart';
import 'package:frontend/main.dart';
import 'package:frontend/pages/home.dart';
import 'package:frontend/pages/pico.dart';
import 'package:frontend/navigation/funcoes_navegacao.dart';
import 'package:frontend/navigation/arvore_navegacao.dart';
import 'package:frontend/aresta_api/openapi/generated/dart/catalogo.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/aresta_api/proto/generated/indice.pb.dart';
import 'package:frontend/services/autenticacao/servico_autenticacao.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';
import 'package:frontend/services/http/cliente_http_aresta.dart';
import 'package:frontend/services/http/sync_rede.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/preferencias/controlador_exploracao_clima_beta.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:http/http.dart' as http;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../fakes/cliente_http_fake.dart';
import '../fakes/path_provider_platform_fake.dart';
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  late Directory tempDir;
  late DatasetRepository repo;
  late SyncService syncService;
  late EditorDeCroqui editor;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    tempDir = await Directory.systemTemp.createTemp('funcoes_navegacao_test_');
    PathProviderPlatform.instance = PathProviderPlatformFake(tempDir.path);

    editor = EditorDeCroqui();
    repo = DatasetRepository(
      editorDeCroqui: editor,
      repositorioCatalogo: RepositorioCatalogo(
        provedorCaminhoBanco: () async => '${tempDir.path}/catalogo.db',
        fabricaBanco: databaseFactoryFfi,
      ),
    );
    syncService = SyncService(datasetRepository: repo);
    syncService.syncStatus.value = SyncStatus.updated;

    final via = ViaEsportiva()..nome = 'Via Teste';
    final escalada = Escalada()..viaEsportiva = via;
    final setor = Setor()
      ..nome = 'Setor Teste'
      ..escaladas.add(escalada);
    final arquivoSetor = ArquivoSetor()..conteudo = setor;

    final grupo = Grupo()
      ..nome = 'Grupo Teste'
      ..setores.add(arquivoSetor);
    final arquivoGrupo = ArquivoGrupo()..conteudo = grupo;

    final grupoNode = SetorOuGrupo()..grupo = arquivoGrupo;

    final pico = Pico()
      ..nome = 'Pico Teste'
      ..setoresOuGrupos.add(grupoNode);
    final croqui = Croqui()
      ..id = 'test_crag'
      ..nome = 'Pico Teste'
      ..picos.add(pico);

    repo.activeDataset.value = ConjuntoDadosCroqui(
      picosDisponiveis: [
        ResumoPico(
          id: 'test_crag',
          nome: 'Pico Teste',
          local: 'MG',
          isDownloaded: true,
          pico: pico,
          croqui: croqui,
        ),
      ],
      picosBaixados: [
        ResumoPico(
          id: 'test_crag',
          nome: 'Pico Teste',
          local: 'MG',
          isDownloaded: true,
          pico: pico,
          croqui: croqui,
        ),
      ],
      croquisBaixados: [croqui],
    );
  });

  tearDown(() {
    ServicoAutenticacaoLocal.redefinirParaTestes();
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  group('AppNav - Funções de Navegação', () {
    testWidgets('toVia empilha ViaNode no TreeNavigationController para todas as modalidades de escalada', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: TreeNavigationWrapper(
            key: TreeNavigationWrapper.navKey,
            datasetRepo: repo,
            syncService: syncService,
            child: const Scaffold(body: Text('Host')),
          ),
        ),
      );
      await tester.pump();

      final BuildContext context = tester.element(find.text('Host'));
      final controller =
          TreeNavigationWrapper.navKey.currentState!.treeController;

      controller.navigateTo(PicoNode(cragId: 'test_crag', parent: HomeNode()));
      await tester.pump();

      final setor = Setor()..nome = 'Setor Teste';
      final grupo = Grupo()..nome = 'Grupo Teste';

      // 1. Via Esportiva
      AppNav.toVia(
        context,
        escalada: Escalada()..viaEsportiva = (ViaEsportiva()..nome = 'Via Teste'),
        setor: setor,
        grupo: grupo,
      );
      expect((controller.currentNode as ViaNode).escaladaNome, 'Via Teste');

      // 2. Via Móvel
      AppNav.toVia(
        context,
        escalada: Escalada()..viaMovel = (ViaMovel()..nome = 'Via Movel Teste'),
      );
      expect((controller.currentNode as ViaNode).escaladaNome, 'Via Movel Teste');

      // 3. Boulder
      AppNav.toVia(
        context,
        escalada: Escalada()..boulder = (Boulder()..nome = 'Boulder Teste'),
      );
      expect((controller.currentNode as ViaNode).escaladaNome, 'Boulder Teste');

      // 4. Múltiplas Enfiadas
      AppNav.toVia(
        context,
        escalada: Escalada()
          ..viaMultiplasEnfiadas = (ViaMultiplasEnfiadas()..nome = 'Multi Teste'),
      );
      expect((controller.currentNode as ViaNode).escaladaNome, 'Multi Teste');

      // 5. Highline
      AppNav.toVia(
        context,
        escalada: Escalada()..highline = (Highline()..nome = 'Highline Teste'),
      );
      expect((controller.currentNode as ViaNode).escaladaNome, 'Highline Teste');

      // 6. Escalada vazia
      AppNav.toVia(context, escalada: Escalada());
      expect((controller.currentNode as ViaNode).escaladaNome, '');
    });

    testWidgets('toSetor, toGrupo e toIndiceEscaladas empilham os respectivos nós herdando o contexto do pico', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: TreeNavigationWrapper(
            key: TreeNavigationWrapper.navKey,
            datasetRepo: repo,
            syncService: syncService,
            child: const Scaffold(body: Text('Host')),
          ),
        ),
      );
      await tester.pump();

      final BuildContext context = tester.element(find.text('Host'));
      final controller =
          TreeNavigationWrapper.navKey.currentState!.treeController;

      // Sem contexto de pico, chamadas sem cragId não alteram o nó atual
      AppNav.toPico(context);
      AppNav.toSetor(context, setor: Setor()..nome = 'S');
      AppNav.toGrupo(context, grupo: Grupo()..nome = 'G');
      AppNav.toIndiceEscaladas(context);
      AppNav.toVia(context, escalada: Escalada());
      expect(controller.currentNode, isA<HomeNode>());

      // Navega para PicoNode
      AppNav.toPico(
        context,
        cragId: 'test_crag',
        returnToSetor: Setor()..nome = 'Setor Retorno',
      );
      expect(controller.currentNode, isA<PicoNode>());

      // toPico sem cragId explícito herda do contexto do pico atual
      AppNav.toPico(context);
      expect(controller.currentNode, isA<PicoNode>());

      final setor = Setor()..nome = 'Setor Teste';
      final escalada = Escalada()..viaEsportiva = (ViaEsportiva()..nome = 'Via Alvo');
      AppNav.toSetor(
        context,
        setor: setor,
        grupoContext: Grupo()..nome = 'Grupo Pai',
        scrollToEscalada: escalada,
      );
      expect(controller.currentNode, isA<SetorNode>());
      expect((controller.currentNode as SetorNode).scrollToEscaladaNome, 'Via Alvo');

      AppNav.toGrupo(context, grupo: Grupo()..nome = 'Grupo Teste');
      expect(controller.currentNode, isA<GrupoNode>());

      AppNav.toIndiceEscaladas(context);
      expect(controller.currentNode, isA<IndiceEscaladasNode>());
    });

    testWidgets(
      'toMapas empilha o nó MapasCarrosselNode com cragId e índice inicial',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: repo,
              syncService: syncService,
              child: const Scaffold(body: Text('Host')),
            ),
          ),
        );
        await tester.pump();

        final BuildContext context = tester.element(find.text('Host'));
        final controller =
            TreeNavigationWrapper.navKey.currentState!.treeController;

        controller.navigateTo(
          PicoNode(cragId: 'test_crag', parent: HomeNode()),
        );
        await tester.pump();

        AppNav.toMapas(
          context,
          cragId: 'test_crag',
          initialIndex: 1,
          mapas: const [
            CarrosselItemData(
              mapaCaminhoImagem: 'assets/map1.png',
              initialSelectedId: 'a',
            ),
            CarrosselItemData(
              mapaCaminhoImagem: 'assets/map2.png',
              initialSelectedId: 'b',
            ),
          ],
        );

        expect(controller.currentNode, isA<MapasCarrosselNode>());
      },
    );

    testWidgets(
      'toBrowse, home, back e canGoBack operam sobre o controlador e suportam fallback sem TreeNavigationWrapper',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: repo,
              syncService: syncService,
              child: const Scaffold(body: Text('Host')),
            ),
          ),
        );
        await tester.pump();

        final BuildContext context = tester.element(find.text('Host'));
        final controller =
            TreeNavigationWrapper.navKey.currentState!.treeController;

        expect(AppNav.canGoBack(context), isFalse);

        AppNav.toBrowse(context);
        expect(controller.currentNode, isA<BrowseNode>());
        expect(AppNav.canGoBack(context), isTrue);

        AppNav.back(context);
        expect(controller.currentNode, isA<HomeNode>());

        AppNav.toBrowse(context);
        AppNav.home(context);
        expect(controller.currentNode, isA<HomeNode>());
      },
    );

    testWidgets(
      'AppNav resolve controlador via TreeNavigationWrapper.currentTreeController quando chamado de diálogo/overlay',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: repo,
              syncService: syncService,
              child: const Scaffold(body: Text('Host')),
            ),
          ),
        );
        await tester.pump();

        final BuildContext context = tester.element(find.text('Host'));

        late BuildContext dialogContext;
        showDialog(
          context: context,
          builder: (ctx) {
            dialogContext = ctx;
            return const AlertDialog(title: Text('Overlay'));
          },
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        AppNav.toPico(dialogContext, cragId: 'test_crag');
        await tester.pump();

        final controller = TreeNavigationWrapper.currentTreeController;
        expect(controller?.currentNode, isA<PicoNode>());
        expect((controller?.currentNode as PicoNode).cragId, 'test_crag');
      },
    );

    testWidgets(
      'AppNav.toLogin, toPerfil, toCaderneta e canGoBack operam como no-op seguro quando não há TreeNavigationWrapper montado',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(extensions: const [AppColors.dark]),
            home: const Scaffold(body: Text('Tela Inicial')),
          ),
        );
        await tester.pump();

        final context = tester.element(find.text('Tela Inicial'));
        expect(AppNav.canGoBack(context), isFalse);
        AppNav.toMapas(context, cragId: 'test_crag', mapas: const []);

        AppNav.toLogin(context);
        AppNav.toPerfil(context);
        AppNav.toCaderneta(context);
        await tester.pumpAndSettle();
        expect(find.text('Tela Inicial'), findsOneWidget);
        expect(AppNav.canGoBack(context), isFalse);
      },
    );

    testWidgets(
      'AppNav.toPerfil, toLogin, toCaderneta, toSettings e toMeusCroquis preservam PerfilNode sem salto deslogado e propagam origemEntrada (PMA-0014)',
      (tester) async {
        final prefs = await SharedPreferences.getInstance();
        final repoCaderneta = RepositorioCadernetaLocal(preferencias: prefs);
        await repoCaderneta.inicializar();
        final auth = await criarAutenticacaoRealTeste(
          repositorio: repoCaderneta,
          instalarComoInstanciaGlobal: true,
        );
        final servicoAuth = auth.servico;

        await tester.pumpWidget(
          MaterialApp(
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: repo,
              syncService: syncService,
              child: const Scaffold(body: Text('Host')),
            ),
          ),
        );
        await tester.pump();

        final context = tester.element(find.text('Host'));
        final controller = TreeNavigationWrapper.currentTreeController!;

        // 1. A partir da HomeNode: toMeusCroquis registra origem 'home_salvos_offline'
        AppNav.toMeusCroquis(context);
        expect(controller.currentNode, isA<MeusCroquisNode>());
        expect(
          (controller.currentNode as MeusCroquisNode).origemEntrada,
          'home_salvos_offline',
        );
        AppNav.back(context);
        expect(controller.currentNode, isA<HomeNode>());

        // 2. Desautenticado em PerfilNode: toSettings, toMeusCroquis e toLogin preservam PerfilNode como pai
        AppNav.toPerfil(context);
        expect(controller.currentNode, isA<PerfilNode>());
        expect(controller.currentNode.parent, isA<HomeNode>());

        AppNav.toSettings(context);
        expect(controller.currentNode, isA<SettingsNode>());
        expect(controller.currentNode.parent, isA<PerfilNode>());
        AppNav.back(context);
        expect(controller.currentNode, isA<PerfilNode>());

        AppNav.toMeusCroquis(context);
        expect(controller.currentNode, isA<MeusCroquisNode>());
        expect(controller.currentNode.parent, isA<PerfilNode>());
        expect(
          (controller.currentNode as MeusCroquisNode).origemEntrada,
          'perfil_meus_croquis',
        );
        AppNav.back(context);
        expect(controller.currentNode, isA<PerfilNode>());

        // 3. A partir de PerfilNode, toLogin empilha LoginNode sobre PerfilNode (cancelar com Voltar retorna ao Perfil)
        AppNav.toLogin(context);
        expect(controller.currentNode, isA<LoginNode>());
        expect(controller.currentNode.parent, isA<PerfilNode>());

        // No Login desautenticado: toMeusCroquis registra 'login_offline' e toSettings empilha sobre LoginNode
        AppNav.toMeusCroquis(context);
        expect(controller.currentNode, isA<MeusCroquisNode>());
        expect(controller.currentNode.parent, isA<LoginNode>());
        expect(
          (controller.currentNode as MeusCroquisNode).origemEntrada,
          'login_offline',
        );
        AppNav.back(context);
        expect(controller.currentNode, isA<LoginNode>());

        AppNav.toSettings(context);
        expect(controller.currentNode, isA<SettingsNode>());
        expect(controller.currentNode.parent, isA<LoginNode>());
        AppNav.back(context);
        expect(controller.currentNode, isA<LoginNode>());

        // Cancelar login retorna para PerfilNode
        AppNav.back(context);
        expect(controller.currentNode, isA<PerfilNode>());

        // Concluir autenticação a partir de LoginNode(PerfilNode(HomeNode())) poda de volta para PerfilNode(HomeNode()) sem ciclo
        AppNav.toLogin(context);
        await servicoAuth.entrarComGoogle();
        AppNav.concluirPosAutenticacao(context);
        expect(controller.currentNode, isA<PerfilNode>());
        expect(controller.currentNode.parent, isA<HomeNode>());

        // A partir de outro nó (ex.: BrowseNode), toMeusCroquis usa 'meus_croquis'
        AppNav.toBrowse(context, naRaiz: true);
        expect(controller.currentNode, isA<BrowseNode>());
        AppNav.toMeusCroquis(context);
        expect(
          (controller.currentNode as MeusCroquisNode).origemEntrada,
          'meus_croquis',
        );
        AppNav.back(context);
        expect(controller.currentNode, isA<BrowseNode>());

        AppNav.toPerfil(context);
        AppNav.toCaderneta(context);
        expect(controller.currentNode, isA<CadernetaNode>());
        expect(controller.currentNode.parent, isA<PerfilNode>());
      },
    );

    testWidgets(
      'AppNav.minimizarAplicativo invoca minimizarTarefa no canal de ciclo de vida sem chamar SystemNavigator.pop quando suportado',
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

        await AppNav.minimizarAplicativo();

        expect(chamadasCicloVida, equals(['minimizarTarefa']));
        expect(chamadasPlataforma, isNot(contains('SystemNavigator.pop')));
      },
    );

    testWidgets(
      'AppNav.minimizarAplicativo realiza fallback para SystemNavigator.pop quando o canal retorna false ou não está registrado',
      (tester) async {
        final chamadasPlataforma = <String>[];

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

        // Caso 1: canal lança MissingPluginException / falha
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          AppNav.canalCicloVida,
          (MethodCall call) async => throw MissingPluginException('Canal indisponível'),
        );
        await AppNav.minimizarAplicativo();
        expect(chamadasPlataforma, contains('SystemNavigator.pop'));

        // Caso 2: canal registrado, porém retorna false
        chamadasPlataforma.clear();
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          AppNav.canalCicloVida,
          (MethodCall call) async => false,
        );

        await AppNav.minimizarAplicativo();
        expect(chamadasPlataforma, contains('SystemNavigator.pop'));
      },
    );

    testWidgets(
      'AppNav.back em página declarativa da árvore delega para treeController.goBack respeitando onBackInterceptor sem desmontar a página',
      (tester) async {
        final treeController = TreeNavigationController(
          estadoInicial: const ArvoreNavegacao(
            noAtual: PicoNode(cragId: 'test_crag', parent: HomeNode()),
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: construirTemaEscuro(),
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: repo,
              syncService: syncService,
              treeController: treeController,
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        final picoFinder = find.text('PICO TESTE');
        expect(picoFinder, findsOneWidget);

        var interceptorAcionado = false;
        treeController.onBackInterceptor = () {
          interceptorAcionado = true;
          return true;
        };

        final pageContext = tester.element(picoFinder);
        AppNav.back(pageContext);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        // O interceptor bloqueou a saída: a página declarativa NÃO pode ter sido arrancada do Navigator!
        expect(interceptorAcionado, isTrue);
        expect(treeController.currentNode, isA<PicoNode>());
        expect(find.text('PICO TESTE'), findsOneWidget);

        // Quando o interceptor é liberado, AppNav.back retrocede normalmente para a HomeNode
        treeController.onBackInterceptor = null;
        AppNav.back(tester.element(find.text('PICO TESTE')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(treeController.currentNode, isA<HomeNode>());
        expect(find.byType(PicoDetailsPage), findsNothing);
        expect(find.byType(HomePage), findsOneWidget);
      },
    );

    testWidgets(
      'AppNav.back em rota imperativa sobreposta desempilha apenas o overlay sem retroceder o nó da árvore',
      (tester) async {
        final treeController = TreeNavigationController(
          estadoInicial: const ArvoreNavegacao(
            noAtual: PicoNode(cragId: 'test_crag', parent: HomeNode()),
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: construirTemaEscuro(),
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: repo,
              syncService: syncService,
              treeController: treeController,
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        final pageContext = tester.element(find.text('PICO TESTE'));
        late BuildContext overlayContext;
        showDialog<void>(
          context: pageContext,
          useRootNavigator: false,
          builder: (ctx) {
            overlayContext = ctx;
            return const AlertDialog(title: Text('Dialog Imperativo'));
          },
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text('Dialog Imperativo'), findsOneWidget);

        AppNav.back(overlayContext);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.text('Dialog Imperativo'), findsNothing);
        expect(treeController.currentNode, isA<PicoNode>());
        expect(find.text('PICO TESTE'), findsOneWidget);
      },
    );

    testWidgets(
      'AppNav.toLogin, toPerfil e toCaderneta estão sempre ativos por padrão na árvore',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: repo,
              syncService: syncService,
              child: const Scaffold(body: Text('Host')),
            ),
          ),
        );
        await tester.pump();

        final context = tester.element(find.text('Host'));
        final controller =
            TreeNavigationWrapper.navKey.currentState!.treeController;

        AppNav.toLogin(context);
        expect(controller.currentNode, isA<LoginNode>());

        AppNav.toPerfil(context);
        expect(controller.currentNode, isA<PerfilNode>());

        AppNav.toCaderneta(context);
        expect(controller.currentNode, isA<CadernetaNode>());
      },
    );

    testWidgets(
      'AppNav.toViaPorUid resolve via em memória ou sob demanda via LocalizadorDestinoUid (online/offline) reancorando no nó atual',
      (tester) async {
        final viaComUid = ViaEsportiva()..nome = 'Via Com UID';
        final escaladaComUid = Escalada()
          ..uid = 'uidViaTeste001'
          ..viaEsportiva = viaComUid;
        final setor = Setor()
          ..nome = 'Setor UID'
          ..escaladas.add(escaladaComUid);
        final pico = Pico()
          ..nome = 'Pico UID'
          ..setoresOuGrupos.add(
            SetorOuGrupo()..setor = (ArquivoSetor()..conteudo = setor),
          );
        final croqui = Croqui()
          ..id = 'crag_uid'
          ..uid = 'uidCroquiTeste'
          ..nome = 'Pico UID'
          ..picos.add(pico);

        final croquiOnline = Croqui()
          ..id = 'crag_online_uid'
          ..uid = 'uidCroquiOnl01'
          ..nome = 'Pico Online'
          ..picos.add(
            Pico()
              ..nome = 'Pico Online'
              ..setoresOuGrupos.add(
                SetorOuGrupo()
                  ..setor = (ArquivoSetor()
                    ..conteudo = (Setor()
                      ..uid = 'uidSetorOnl001'
                      ..nome = 'Setor Online'
                      ..escaladas.add(
                        Escalada()
                          ..uid = 'uidViaOnline01'
                          ..viaEsportiva = (ViaEsportiva()
                            ..nome = 'Via Online Sob Demanda'),
                      ))),
              ),
          );

        final shaCroquiOnline =
            sha256.convert(croquiOnline.writeToBuffer()).toString();
        final clienteFake = ClienteHttpFake(
          manipulador: (req) async {
            if (req.url.path.endsWith('/indice.binarypb')) {
              final indice = Indice()
                ..croquis.add(
                  ResumoCroqui()
                    ..id = 'crag_online_uid'
                    ..croquiUid = 'uidCroquiOnl01'
                    ..nome = 'Pico Online'
                    ..caminhoRelativo = 'picos/crag_online_uid/compilado.binarypb'
                    ..checksumSha256Croqui = shaCroquiOnline,
                );
              return http.Response.bytes(indice.writeToBuffer(), 200);
            }
            if (req.url.path.endsWith('/compilado.binarypb')) {
              return http.Response.bytes(croquiOnline.writeToBuffer(), 200);
            }
            return http.Response('Not Found', 404);
          },
        );
        final clienteAresta = ClienteHttpAresta.paraTestes(clienteFake);
        final sessaoOnline = GerenciadorSessaoOnline();
        final repoLocal = DatasetRepository(
          editorDeCroqui: editor,
          gerenciadorSessaoOnline: sessaoOnline,
          servicoCroquiOnline: ServicoCroquiOnline(
            client: clienteAresta,
            sessaoOnline: sessaoOnline,
            intervaloEntreTentativas: Duration.zero,
          ),
          repositorioCatalogo: RepositorioCatalogo(
            provedorCaminhoBanco: () async => '${tempDir.path}/catalogo_uid.db',
            fabricaBanco: databaseFactoryFfi,
          ),
        );
        addTearDown(() async {
          await repoLocal.repositorioCatalogo.fechar();
        });
        final syncLocal = SyncService(
          datasetRepository: repoLocal,
          client: clienteAresta,
          network: SyncNetwork(clienteAresta, Duration.zero),
        );
        syncLocal.syncStatus.value = SyncStatus.updated;

        await tester.runAsync(() async {
          await repoLocal.repositorioCatalogo.aplicarDelta(
            const RespostaSyncCatalogo(
              acao: 'apply_delta',
              versaoDestino: 'v_uid_nav',
              upserts: UpsertsSyncCatalogo(
                croquis: [
                  CatalogoCroqui(
                    croquiUid: 'uidCroquiOnl01',
                    idSlug: 'crag_online_uid',
                    nome: 'Pico Online',
                  ),
                  CatalogoCroqui(
                    croquiUid: 'uidCroquiOff01',
                    idSlug: 'crag_offline_uid',
                    nome: 'Pico Offline',
                  ),
                ],
                entidades: [
                  CatalogoEntidade(
                    uid: 'uidViaOnline01',
                    tipo: 'escalada',
                    croquiUid: 'uidCroquiOnl01',
                    nome: 'Via Online Sob Demanda',
                  ),
                  CatalogoEntidade(
                    uid: 'uidViaOffline1',
                    tipo: 'escalada',
                    croquiUid: 'uidCroquiOff01',
                    nome: 'Via Sem Rede',
                  ),
                ],
              ),
            ),
          );
        });

        repoLocal.activeDataset.value = ConjuntoDadosCroqui(
          picosBaixados: [
            ResumoPico(
              id: 'crag_uid',
              nome: 'Pico UID',
              local: 'MG',
              isDownloaded: true,
              pico: pico,
              croqui: croqui,
            ),
          ],
          croquisBaixados: [croqui],
          metadadosDisponiveis: [
            ResumoCroqui()
              ..id = 'crag_online_uid'
              ..croquiUid = 'uidCroquiOnl01'
              ..nome = 'Pico Online'
              ..caminhoRelativo = 'picos/crag_online_uid/compilado.binarypb'
              ..checksumSha256Croqui = shaCroquiOnline,
          ],
        );

        Future<T> aguardarComIo<T>(Future<T> futuro) async {
          var concluido = false;
          late T resultado;
          Object? erro;
          StackTrace? stack;
          unawaited(
            futuro.then(
              (v) {
                resultado = v;
                concluido = true;
              },
              onError: (Object e, StackTrace st) {
                erro = e;
                stack = st;
                concluido = true;
              },
            ),
          );
          for (var i = 0; i < 300 && !concluido; i++) {
            await tester.runAsync(() {
              final turno = Completer<void>();
              Timer.run(turno.complete);
              return turno.future;
            });
            await tester.pump(const Duration(milliseconds: 10));
          }
          if (erro != null) {
            Error.throwWithStackTrace(erro!, stack!);
          }
          expect(concluido, isTrue);
          return resultado;
        }

        // Sem TreeNavigationWrapper (sem controlador) -> retorna não encontrado
        await tester.pumpWidget(
          const MaterialApp(home: Scaffold(body: Text('Orfao'))),
        );
        final ctxOrfao = tester.element(find.text('Orfao'));
        final resOrfao = await aguardarComIo(
          AppNav.toViaPorUid(
            ctxOrfao,
            'uidViaTeste001',
            datasetRepo: repoLocal,
          ),
        );
        expect(resOrfao.encontrado, isFalse);

        final treeController = TreeNavigationController(
          estadoInicial: const ArvoreNavegacao(
            noAtual: CadernetaNode(HomeNode()),
          ),
        );
        await tester.pumpWidget(
          MaterialApp(
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: repoLocal,
              syncService: syncLocal,
              treeController: treeController,
              child: const Scaffold(body: Text('HostUid')),
            ),
          ),
        );
        await tester.pump();
        final ctx = tester.element(find.text('HostUid'));

        // 1. UID válido já em memória -> navega diretamente com CadernetaNode como parent
        final resMemoria = await aguardarComIo(
          AppNav.toViaPorUid(ctx, 'uidViaTeste001', datasetRepo: repoLocal),
        );
        expect(resMemoria.encontrado, isTrue);
        expect(treeController.currentNode, isA<ViaNode>());
        final viaNode = treeController.currentNode as ViaNode;
        expect(viaNode.escaladaNome, 'Via Com UID');
        expect(viaNode.parent, isA<CadernetaNode>());
        treeController.goBack();

        // 2. UID de entidade que não é uma Via (ex.: Croqui/Pico) -> ignora sem navegar
        final resNaoVia = await aguardarComIo(
          AppNav.toViaPorUid(ctx, 'uidCroquiTeste', datasetRepo: repoLocal),
        );
        expect(resNaoVia.encontrado, isFalse);
        expect(treeController.currentNode, isA<CadernetaNode>());

        // 3. UID inexistente -> dispara syncIndex e retorna não encontrado sem navegar
        final resInexistente = await aguardarComIo(
          AppNav.toViaPorUid(ctx, 'uidInexistente'),
        );
        await aguardarComIo(syncLocal.tarefaMidiasEmSegundoPlano);
        expect(resInexistente.encontrado, isFalse);
        expect(treeController.currentNode, isA<CadernetaNode>());

        // 4. UID no catálogo mas croqui indisponível offline -> retorna bloqueadoSemConexao
        final resOffline = await aguardarComIo(
          AppNav.toViaPorUid(ctx, 'uidViaOffline1', datasetRepo: repoLocal),
        );
        expect(resOffline.bloqueadoSemConexao, isTrue);
        expect(resOffline.itemSemConexao?.idSlug, 'crag_offline_uid');
        expect(treeController.currentNode, isA<CadernetaNode>());

        // 5. UID de via em croqui NÃO baixado -> carrega sob demanda via LocalizadorDestinoUid
        final resOnline = await aguardarComIo(
          AppNav.toViaPorUid(ctx, 'uidViaOnline01', datasetRepo: repoLocal),
        );
        expect(resOnline.encontrado, isTrue);
        expect(treeController.currentNode, isA<ViaNode>());
        final viaOnline = treeController.currentNode as ViaNode;
        expect(viaOnline.escaladaNome, 'Via Online Sob Demanda');
        expect(viaOnline.cragId, 'crag_online_uid');
        expect(viaOnline.parent, isA<CadernetaNode>());

        await aguardarComIo(syncLocal.syncIndex());
        await aguardarComIo(syncLocal.tarefaMidiasEmSegundoPlano);
        await tester.pump(const Duration(seconds: 5));
        await tester.runAsync(() => repoLocal.repositorioCatalogo.fechar());
      },
    );

    testWidgets(
      'AppNav.home desempilha rotas imperativas sobrepostas local e raiz e retorna a árvore para HomeNode',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final treeController = TreeNavigationController(
          estadoInicial: const ArvoreNavegacao(
            noAtual: SobreTimeNode(HomeNode()),
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: repo,
              syncService: syncService,
              treeController: treeController,
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(treeController.currentNode, isA<SobreTimeNode>());
        final contextoInterno = tester.element(find.text('SOBRE O TIME'));

        // Empilha uma rota imperativa no Navigator raiz (distinto do Navigator declarativo interno)
        Navigator.of(contextoInterno, rootNavigator: true).push(
          MaterialPageRoute<void>(
            builder: (_) => Scaffold(
              body: ElevatedButton(
                onPressed: () => AppNav.home(contextoInterno),
                child: const Text('Ir Inicio Imperativo'),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
        expect(find.text('Ir Inicio Imperativo'), findsOneWidget);

        await tester.tap(find.text('Ir Inicio Imperativo'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
        await tester.pump();

        expect(find.text('Ir Inicio Imperativo'), findsNothing);
        expect(treeController.currentNode, isA<HomeNode>());
      },
    );

    testWidgets(
      'AppNav.toEstatisticasClima navega exclusivamente pela árvore de nós (EstatisticasClimaNode), preserva idempotência e retorna via AppNav.back',
      (tester) async {
        // Sem TreeNavigationWrapper montado: opera como no-op seguro sem empilhar rota imperativa
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: const Scaffold(body: Text('OrfaoEstat')),
          ),
        );
        await tester.pump();
        AppNav.toEstatisticasClima(tester.element(find.text('OrfaoEstat')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('pagina_estatisticas_clima')), findsNothing);

        final treeController = TreeNavigationController(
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
              treeController: treeController,
            ),
          ),
        );
        await tester.pump();

        final ctx = tester.element(find.byType(TreeNavigationWrapper));
        AppNav.toEstatisticasClima(ctx);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(treeController.currentNode, isA<EstatisticasClimaNode>());
        expect(treeController.currentNode.parent, isA<BrowseNode>());
        expect(find.byKey(const Key('pagina_estatisticas_clima')), findsOneWidget);
        final primeiroNo = treeController.currentNode;

        // Chamada repetida permanece idempotente no mesmo nó
        AppNav.toEstatisticasClima(ctx);
        expect(identical(treeController.currentNode, primeiroNo), isTrue);

        // AppNav.back retorna pela árvore de nós para BrowseNode
        AppNav.back(tester.element(find.byKey(const Key('pagina_estatisticas_clima'))));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 550));
        await tester.pump();
        expect(treeController.currentNode, isA<BrowseNode>());
        expect(find.byKey(const Key('pagina_estatisticas_clima')), findsNothing);
      },
    );

    testWidgets(
      'AppNav expõe helpers declarativos para subpáginas do pico, TextNode modal, SobreTime e retorno atômico ao mapa do setor',
      (tester) async {
        final treeController = TreeNavigationController(
          estadoInicial: const ArvoreNavegacao(
            noAtual: PicoNode(cragId: 'test_crag', parent: HomeNode()),
          ),
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: repo,
              syncService: syncService,
              treeController: treeController,
              child: const Scaffold(body: Text('HostAppNav')),
            ),
          ),
        );
        await tester.pump();
        final ctx = tester.element(find.text('HostAppNav'));

        AppNav.toSetores(ctx, modalidadeInicial: 'Boulder');
        expect(treeController.currentNode, isA<SetoresNode>());
        expect(
          (treeController.currentNode as SetoresNode).modalidadeInicial,
          equals('Boulder'),
        );

        treeController.goBack();
        AppNav.toRegrasPico(ctx);
        expect(treeController.currentNode, isA<RegrasPicoNode>());

        treeController.goBack();
        AppNav.toExplorarLocal(ctx);
        expect(treeController.currentNode, isA<ExplorarLocalNode>());

        treeController.goBack();
        AppNav.toComunidadePico(ctx);
        expect(treeController.currentNode, isA<ComunidadePicoNode>());

        treeController.goBack();
        AppNav.toApoiePico(ctx);
        expect(treeController.currentNode, isA<ApoiePicoNode>());

        treeController.goBack();
        AppNav.toTextoModal(
          ctx,
          titulo: 'Regra 1',
          conteudo: 'Conteúdo',
          icone: Icons.warning_amber_rounded,
        );
        expect(treeController.currentNode, isA<TextNode>());
        expect((treeController.currentNode as TextNode).cragId, equals('test_crag'));

        treeController.goBack();
        AppNav.toSobreTime(ctx);
        expect(treeController.currentNode, isA<SobreTimeNode>());

        treeController.goBack();
        final setorComMapa = Setor()
          ..nome = 'Setor Mapa'
          ..mapas.add(Mapa()..caminhoImagemMapa = 'setor_mapa.webp');
        AppNav.voltarParaMapaSetor(ctx, setor: setorComMapa);
        expect(treeController.currentNode, isA<MapasCarrosselNode>());
        expect(treeController.currentNode.parent, isA<SetorNode>());

        treeController.goBack();
        treeController.goBack();
        AppNav.voltarParaMapaSetor(ctx, setor: Setor()..nome = 'Setor Sem Mapa');
        expect(treeController.currentNode, isA<SetorNode>());
      },
    );

    testWidgets(
      'toMapaGlobal navega com picoIds quando globoClimaBetaAtivo está desativado e ignora quando ativado',
      (tester) async {
        final preferenciaDesativada =
            ControladorExploracaoClimaBeta.criarIsolado(ativoInicial: false);
        final preferenciaAtivada =
            ControladorExploracaoClimaBeta.criarIsolado(ativoInicial: true);

        await tester.pumpWidget(
          MaterialApp(
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: repo,
              syncService: syncService,
              child: const Scaffold(body: Text('Host')),
            ),
          ),
        );
        await tester.pump();

        final ctx = tester.element(find.text('Host'));
        final controller =
            TreeNavigationWrapper.navKey.currentState!.treeController;
        controller.navigateTo(const BrowseNode(HomeNode()));

        // Com Mapa 3D experimental ligado, abertura do Mapa Global clássico é bloqueada
        AppNav.toMapaGlobal(
          ctx,
          picoIds: const ['bau'],
          preferenciaBeta: preferenciaAtivada,
        );
        expect(controller.currentNode, isA<BrowseNode>());

        // Com Mapa 3D experimental desligado, navega normalmente para MapaGlobalNode
        AppNav.toMapaGlobal(
          ctx,
          picoIds: const ['bau', 'cipo'],
          preferenciaBeta: preferenciaDesativada,
        );
        expect(controller.currentNode, isA<MapaGlobalNode>());
        expect(
          (controller.currentNode as MapaGlobalNode).picoIds,
          ['bau', 'cipo'],
        );
      },
    );
  });
}
