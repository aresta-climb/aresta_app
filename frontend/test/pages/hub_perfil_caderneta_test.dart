// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/cadena.dart';
import 'package:frontend/data/modelos/tipo_ascensao.dart';
import 'package:frontend/data/modelos/tipo_escalada.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/navigation/arvore_navegacao.dart';
import 'package:frontend/navigation/wrapper_navegacao_arvore.dart';
import 'package:frontend/pages/hub_perfil_caderneta.dart';
import 'package:frontend/pages/caderneta.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/view/view_models/hub_perfil_caderneta_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';
import '../fakes/backend_auth_http_fake.dart';
import '../fakes/fabrica_servicos_reais_teste.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late RepositorioCadernetaLocal repositorio;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    repositorio = RepositorioCadernetaLocal(preferencias: prefs);
    await repositorio.inicializar();
  });

  Widget criarHubWidget({HubPerfilCadernetaViewModel? viewModel}) {
    final vm = viewModel ?? HubPerfilCadernetaViewModel(repositorio: repositorio);

    return MaterialApp(
      theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
      home: HubPerfilCadernetaPage(viewModel: vm),
    );
  }

  group('HubPerfilCadernetaPage', () {
    testWidgets('renderiza o cabeçalho, as 4 métricas e os itens de menu', (tester) async {
      tester.view.physicalSize = const Size(800, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final c1 = Cadena.criar(
        escaladaUid: 'via-1',
        dataAscensao: DateTime(2026, 9, 20),
        tipoAscensao: TipoAscensao.flash,
        tipoEscalada: TipoEscalada.guiado,
      );
      final c2 = Cadena.criar(
        escaladaUid: 'via-2',
        dataAscensao: DateTime(2026, 9, 21),
        tipoAscensao: TipoAscensao.tentativa,
        tipoEscalada: TipoEscalada.boulder,
      );
      await repositorio.salvarCadena(c1);
      await repositorio.salvarCadena(c2);

      await tester.pumpWidget(criarHubWidget());
      await tester.pumpAndSettle();

      // Cabeçalho
      expect(find.text('Escalador'), findsNWidgets(2));
      expect(find.text('Editar perfil'), findsOneWidget);

      // 4 métricas específicas
      expect(
        find.descendant(
          of: find.byKey(const Key('card_metrica_cadenas')),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );
      expect(find.text('CADENAS'), findsOneWidget);

      expect(
        find.descendant(
          of: find.byKey(const Key('card_metrica_tentativas')),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );
      expect(find.text('TENTATIVAS'), findsOneWidget);

      expect(find.text('PICOS'), findsOneWidget);
      expect(find.text('VIAS'), findsOneWidget);

      // Itens de menu
      expect(find.text('Entrar na conta'), findsOneWidget);
      expect(find.text('Minha caderneta'), findsOneWidget);
      expect(find.text('Configurações'), findsOneWidget);
      expect(find.text('Dados e privacidade'), findsOneWidget);
      expect(find.text('Sair'), findsOneWidget);
    });

    testWidgets('ao tocar em Minha caderneta, navega para CadernetaNode na árvore de navegação', (tester) async {
      tester.view.physicalSize = const Size(800, 1000);
      tester.view.devicePixelRatio = 1.0;
      RepositorioCadernetaLocal.instancia = repositorio;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final datasetRepo = DatasetRepository(editorDeCroqui: EditorDeCroqui());
      final syncService = SyncService(datasetRepository: datasetRepo);
      final treeController = TreeNavigationController(
        estadoInicial: const ArvoreNavegacao(
          noAtual: PerfilNode(HomeNode()),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: TreeNavigationWrapper(
            key: TreeNavigationWrapper.navKey,
            datasetRepo: datasetRepo,
            syncService: syncService,
            treeController: treeController,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('item_menu_minha_caderneta')));
      await tester.pumpAndSettle();

      expect(treeController.currentNode, isA<CadernetaNode>());
      expect(find.byType(CadernetaPage), findsOneWidget);
      expect(find.text('MINHA CADERNETA'), findsOneWidget);

      treeController.navigateTo(const PerfilNode(HomeNode()));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('item_menu_meus_croquis_offline')));
      await tester.pumpAndSettle();
      expect(treeController.currentNode, isA<MeusCroquisNode>());
      expect(find.text('MEUS CROQUIS'), findsOneWidget);
    });

    testWidgets('ao tocar em Editar perfil, abre diálogo e permite alterar o nome e a foto de perfil', (tester) async {
      tester.view.physicalSize = const Size(800, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(criarHubWidget());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('btn_alterar_foto_perfil_hub')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('btn_editar_perfil_hub')));
      await tester.pumpAndSettle();

      expect(find.text('Editar Perfil'), findsOneWidget);

      await tester.tap(find.byKey(const Key('btn_alterar_foto_dialogo')));
      await tester.pumpAndSettle();

      final campoNome = find.byKey(const Key('campo_editar_perfil_nome'));
      await tester.enterText(campoNome, 'Fernanda Rocha');
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('btn_salvar_editar_perfil')));
      await tester.pumpAndSettle();

      expect(find.text('Fernanda Rocha'), findsOneWidget);
      expect(repositorio.obterPerfil().autorNomePublico, 'Fernanda Rocha');
    });

    testWidgets('ao tocar em Dados e privacidade, abre modal exibindo o NanoID 14c e permite copiar', (tester) async {
      tester.view.physicalSize = const Size(800, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (MethodCall methodCall) async {
          return null;
        },
      );

      await tester.pumpWidget(criarHubWidget());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('item_menu_dados_privacidade')));
      await tester.pumpAndSettle();

      expect(find.text('Dados e Privacidade'), findsOneWidget);
      expect(find.text(repositorio.obterPerfil().autorIdPublico), findsOneWidget);

      await tester.tap(find.byKey(const Key('btn_copiar_id_privacidade')));
      await tester.pumpAndSettle();

      expect(find.text('ID público copiado!'), findsOneWidget);
    });

    testWidgets('ao tocar em Sair, exibe diálogo de confirmação', (tester) async {
      tester.view.physicalSize = const Size(800, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(criarHubWidget());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('item_menu_sair')));
      await tester.pumpAndSettle();

      expect(find.text('Deseja realmente sair?'), findsOneWidget);

      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      expect(find.text('Deseja realmente sair?'), findsNothing);
    });

    testWidgets('ao tocar em Sair e confirmar, encerra a sessão autenticada e fecha a tela', (tester) async {
      tester.view.physicalSize = const Size(800, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await repositorio.salvarPerfil(
        repositorio.obterPerfil().copyWith(
          userId: 'usr-logado-99',
          autorNomePublico: 'Escalador Logado',
          perfilRemotoConfirmado: true,
        ),
      );
      final vm = HubPerfilCadernetaViewModel(repositorio: repositorio);
      expect(vm.estaAutenticado, isTrue);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: Builder(
            builder: (context) {
              return ElevatedButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => HubPerfilCadernetaPage(viewModel: vm),
                    ),
                  );
                },
                child: const Text('Abrir Hub'),
              );
            },
          ),
        ),
      );

      await tester.tap(find.text('Abrir Hub'));
      await tester.pumpAndSettle();

      expect(find.byType(HubPerfilCadernetaPage), findsOneWidget);
      expect(find.byKey(const Key('item_menu_entrar_conta')), findsNothing);

      await tester.tap(find.byKey(const Key('item_menu_sair')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('btn_confirmar_saida')));
      await tester.pumpAndSettle();

      expect(find.byType(HubPerfilCadernetaPage), findsNothing);
      expect(find.text('Abrir Hub'), findsOneWidget);
      expect(repositorio.obterPerfil().estaAutenticado, isFalse);
    });

    testWidgets('HubPerfilCadernetaPage instancia e descarta viewModel interno quando não injetado', (tester) async {
      RepositorioCadernetaLocal.instancia = repositorio;

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(
            extensions: const [AppColors.dark],
          ),
          home: const HubPerfilCadernetaPage(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Editar perfil'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('ao tocar no botão voltar do topo, desempilha a HubPerfilCadernetaPage', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: Builder(
            builder: (context) {
              return ElevatedButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => HubPerfilCadernetaPage(
                        viewModel: HubPerfilCadernetaViewModel(repositorio: repositorio),
                      ),
                    ),
                  );
                },
                child: const Text('Abrir Hub'),
              );
            },
          ),
        ),
      );

      await tester.tap(find.text('Abrir Hub'));
      await tester.pumpAndSettle();

      expect(find.byType(HubPerfilCadernetaPage), findsOneWidget);

      await tester.tap(find.byKey(const Key('btn_voltar_hub_perfil')));
      await tester.pumpAndSettle();

      expect(find.byType(HubPerfilCadernetaPage), findsNothing);
      expect(find.text('Abrir Hub'), findsOneWidget);
    });

    testWidgets('não causa overflow em tela ultracompacta (320x568) com escala de fonte aumentada (1.5x)', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.5),
            ),
            child: child!,
          ),
          home: HubPerfilCadernetaPage(
            viewModel: HubPerfilCadernetaViewModel(repositorio: repositorio),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('CADENAS'), findsOneWidget);
      expect(find.text('TENTATIVAS'), findsOneWidget);
      expect(find.text('PICOS'), findsOneWidget);
      expect(find.text('VIAS'), findsOneWidget);
      expect(find.text('Minha caderneta'), findsOneWidget);
    });

    testWidgets(
      'ao tocar em Entrar na conta e Configurações, aciona navegação padrão sem erro',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(criarHubWidget());
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('item_menu_entrar_conta')));
        await tester.pump();

        await tester.tap(find.byKey(const Key('item_menu_configuracoes')));
        await tester.pump();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'exibe Excluir conta quando autenticado, mostra erro em falha e fecha Hub após exclusão confirmada',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final auth = await criarAutenticacaoRealTeste(
          repositorio: repositorio,
        );
        await auth.servico.entrarComGoogle();
        final vm = HubPerfilCadernetaViewModel(
          repositorio: repositorio,
          servicoAutenticacao: auth.servico,
        );
        addTearDown(vm.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => HubPerfilCadernetaPage(viewModel: vm),
                      ),
                    );
                  },
                  child: const Text('Abrir Hub Logado'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Abrir Hub Logado'));
        await tester.pumpAndSettle();

        // Excluir conta não aparece diretamente no menu principal do Hub
        expect(find.byKey(const Key('item_menu_excluir_conta')), findsNothing);

        Future<void> abrirTelaExclusaoPelaPrivacidade() async {
          await tester.tap(find.byKey(const Key('item_menu_dados_privacidade')));
          await tester.pumpAndSettle();
          expect(
            find.byKey(const Key('btn_abrir_exclusao_conta')),
            findsOneWidget,
          );
          await tester.tap(find.byKey(const Key('btn_abrir_exclusao_conta')));
          await tester.pumpAndSettle();
          expect(find.byKey(const Key('pagina_excluir_conta')), findsOneWidget);
        }

        // 1. Cancelar na tela dedicada não exclui conta
        await abrirTelaExclusaoPelaPrivacidade();
        await tester.ensureVisible(
          find.byKey(const Key('btn_cancelar_exclusao_conta')),
        );
        await tester.tap(find.byKey(const Key('btn_cancelar_exclusao_conta')));
        await tester.pumpAndSettle();
        expect(repositorio.obterPerfil().estaAutenticado, isTrue);

        // 2. Falha de rede ao confirmar exibe banner inline na própria tela de exclusão
        await ControladorIdiomaApp.garantirFormatacaoDatasInicializada();
        auth.backend.erroAoAgendarExclusaoConta = const SocketException(
          'Sem conexão com a internet',
        );
        await abrirTelaExclusaoPelaPrivacidade();
        final nomePerfil = repositorio.obterPerfil().autorNomePublico;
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
          nomePerfil.toLowerCase(),
        );
        await tester.pump();
        await tester.ensureVisible(
          find.byKey(const Key('btn_confirmar_exclusao_conta')),
        );
        await tester.tap(find.byKey(const Key('btn_confirmar_exclusao_conta')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('pagina_excluir_conta')), findsOneWidget);
        expect(
          find.byKey(const Key('banner_erro_exclusao_conta')),
          findsOneWidget,
        );
        expect(find.textContaining('conexão'), findsOneWidget);

        // 3. Tentar novamente com sucesso agenda exclusão, exibe confirmação com data e desempilha o Hub
        auth.backend.erroAoAgendarExclusaoConta = null;
        auth.backend.exclusaoAgendadaEm = DateTime.utc(2026, 12, 31, 4, 15);
        await tester.ensureVisible(
          find.byKey(const Key('btn_confirmar_exclusao_conta')),
        );
        await tester.tap(find.byKey(const Key('btn_confirmar_exclusao_conta')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('pagina_excluir_conta')), findsNothing);
        expect(find.byType(HubPerfilCadernetaPage), findsNothing);
        expect(repositorio.obterPerfil().estaAutenticado, isFalse);
        expect(find.textContaining('a partir de'), findsOneWidget);
      },
    );

    testWidgets(
      'aciona onboarding obrigatório ao abrir com sessão pendente de perfil e encerra sessão se cancelado',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final auth = await criarAutenticacaoRealTeste(
          repositorio: repositorio,
          backend: BackendAuthHttpFake(simularPrimeiroLoginSemPerfil: true),
        );
        final authFake = auth.servico;
        await authFake.verificarCodigoOtpEmail(
          email: 'novo@aresta.com',
          codigo: '123456',
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => HubPerfilCadernetaPage(
                        viewModel: HubPerfilCadernetaViewModel(
                          repositorio: repositorio,
                          servicoAutenticacao: authFake,
                        ),
                      ),
                    ),
                  );
                },
                child: const Text('Abrir Hub Pendente'),
              ),
            ),
          ),
        );

        // 1. Cancelar/Sair encerra sessão e desempilha o Hub
        await tester.tap(find.text('Abrir Hub Pendente'));
        await tester.pumpAndSettle();
        expect(find.text('Completar Perfil'), findsOneWidget);

        await tester.tap(find.byKey(const Key('btn_cancelar_editar_perfil')));
        await tester.pumpAndSettle();
        expect(authFake.estaAutenticado, isFalse);
        expect(find.byType(HubPerfilCadernetaPage), findsNothing);

        // 2. Confirmar cadastro salva perfil e permanece no Hub
        await authFake.verificarCodigoOtpEmail(
          email: 'novo@aresta.com',
          codigo: '123456',
        );
        await tester.tap(find.text('Abrir Hub Pendente'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('campo_editar_perfil_nome')),
          'Tonico Hub',
        );
        await tester.tap(find.byKey(const Key('btn_salvar_editar_perfil')));
        await tester.pumpAndSettle();
        expect(find.text('Tonico Hub'), findsOneWidget);
        expect(authFake.obterPerfil().precisaCompletarPerfil, isFalse);
      },
    );
  });
}
