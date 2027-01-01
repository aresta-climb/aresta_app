// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/data/modelos/cadena.dart';
import 'package:frontend/data/modelos/perfil_escalador.dart';
import 'package:frontend/data/modelos/tipo_ascensao.dart';
import 'package:frontend/navigation/arvore_navegacao.dart';
import 'package:frontend/navigation/wrapper_navegacao_arvore.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/view/view_models/secao_caderneta_via_view_model.dart';
import 'package:frontend/widgets/caderneta/secao_caderneta_via.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late RepositorioCadernetaLocal repositorio;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    repositorio = RepositorioCadernetaLocal(preferencias: prefs);
    await repositorio.inicializar();
    await repositorio.salvarPerfil(
      PerfilEscalador(
        autorIdPublico: 'u1SecaoCad0001',
        autorNomePublico: 'Escalador Teste',
        userId: 'uuid-secao',
        accessToken: 'jwt-secao',
      ),
    );
  });

  group('SecaoCadernetaVia', () {
    testWidgets(
      'abre modal de registro ao tocar no botão, exibe snackbar e atualiza selo após salvar cadena ou tentativa',
      (tester) async {
        final escalada = Escalada()
          ..uid = 'via_interativa'
          ..viaEsportiva = (ViaEsportiva()..nome = 'Fenda da Esperança');
        final vm = SecaoCadernetaViaViewModel(
          escalada: escalada,
          cragId: 'serra_do_cipo',
          repositorio: repositorio,
        );
        addTearDown(vm.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: Scaffold(
              body: SecaoCadernetaVia(
                escalada: escalada,
                cragId: 'serra_do_cipo',
                viewModel: vm,
              ),
            ),
          ),
        );

        expect(find.text('Registrar Cadena / Tentativa'), findsOneWidget);

        await tester.tap(find.byKey(const Key('btn_registrar_cadena')));
        await tester.pumpAndSettle();

        expect(find.text('Registrar Ascensão'), findsOneWidget);
        expect(find.text('Fenda da Esperança'), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('campo_notas_privadas')),
          'Crux no reglete',
        );
        await tester.tap(find.byKey(const Key('btn_salvar_cadena')));
        await tester.pumpAndSettle();

        expect(find.text('Cadena salva na caderneta!'), findsOneWidget);
        expect(find.textContaining('Encadenada em'), findsOneWidget);
        expect(find.text('“Crux no reglete”'), findsOneWidget);
        expect(find.text('Nova Ascensão / Tentativa'), findsOneWidget);

        ScaffoldMessenger.of(
          tester.element(find.byType(SecaoCadernetaVia)),
        ).clearSnackBars();
        await tester.pumpAndSettle();

        // Registra uma tentativa e valida snackbar específica de tentativa
        await tester.tap(find.byKey(const Key('btn_registrar_cadena')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Tentativa'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('btn_salvar_cadena')));
        await tester.pumpAndSettle();

        expect(find.text('Tentativa salva na caderneta!'), findsOneWidget);
      },
    );

    testWidgets(
      'renderiza estado visual de tentativa e instancia viewModel interno quando omitido',
      (tester) async {
        RepositorioCadernetaLocal.instancia = repositorio;

        await repositorio.salvarCadena(
          Cadena.criar(
            escaladaUid: 'via_tentativa',
            dataAscensao: DateTime(2026, 8, 10),
            tipoAscensao: TipoAscensao.tentativa,
          ),
        );

        final escalada = Escalada()
          ..uid = 'via_tentativa'
          ..viaEsportiva = (ViaEsportiva()..nome = 'Via Projeto');

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: Scaffold(
              body: SecaoCadernetaVia(
                escalada: escalada,
                cragId: 'serra_do_cipo',
              ),
            ),
          ),
        );

        expect(find.text('Tentativa em 10/08'), findsOneWidget);
        expect(find.byIcon(Icons.refresh_rounded), findsOneWidget);
        expect(find.byKey(const Key('btn_ver_caderneta_via')), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
      },
    );

    testWidgets(
      'fechar modal de registro da SecaoCadernetaVia enquanto teclado recolhe na animação de saída não usa ViewModel descartado',
      (tester) async {
        addTearDown(tester.view.resetViewInsets);
        final escalada = Escalada()
          ..uid = 'via_ciclo_vida_secao'
          ..viaEsportiva = (ViaEsportiva()..nome = 'Via Ciclo Secao');
        final vm = SecaoCadernetaViaViewModel(
          escalada: escalada,
          cragId: 'serra_do_cipo',
          repositorio: repositorio,
        );
        addTearDown(vm.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: Scaffold(
              body: SecaoCadernetaVia(
                escalada: escalada,
                cragId: 'serra_do_cipo',
                viewModel: vm,
              ),
            ),
          ),
        );

        await tester.tap(find.byKey(const Key('btn_registrar_cadena')));
        await tester.pumpAndSettle();
        expect(find.text('Registrar Ascensão'), findsOneWidget);

        tester.view.viewInsets = const FakeViewPadding(bottom: 280);
        await tester.pump();

        Navigator.of(
          tester.element(find.text('Registrar Ascensão')),
        ).pop();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        tester.view.viewInsets = FakeViewPadding.zero;
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Registrar Ascensão'), findsNothing);
      },
    );

    testWidgets(
      'atalho Ver na caderneta no cartão e na ação do SnackBar navegam para CadernetaNode',
      (tester) async {
        RepositorioCadernetaLocal.instancia = repositorio;
        final datasetRepo = DatasetRepository(editorDeCroqui: EditorDeCroqui());
        final syncService = SyncService(datasetRepository: datasetRepo);
        final treeController = TreeNavigationController();

        final escalada = Escalada()
          ..uid = 'via_atalho_caderneta'
          ..viaEsportiva = (ViaEsportiva()..nome = 'Via Atalho');

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: datasetRepo,
              syncService: syncService,
              treeController: treeController,
              child: Scaffold(
                body: SecaoCadernetaVia(
                  escalada: escalada,
                  cragId: 'serra_do_cipo',
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.byKey(const Key('btn_registrar_cadena')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('btn_salvar_cadena')));
        await tester.pumpAndSettle();

        // Aciona a SnackBarAction "Ver na caderneta"
        final acaoSnack = tester.widget<SnackBarAction>(
          find.byType(SnackBarAction),
        );
        acaoSnack.onPressed();
        await tester.pump();
        expect(treeController.currentNode, isA<CadernetaNode>());

        // Volta e aciona o botão direto btn_ver_caderneta_via no cartão
        treeController.goBack();
        await tester.pump();
        expect(treeController.currentNode, isA<HomeNode>());

        await tester.tap(find.byKey(const Key('btn_ver_caderneta_via')));
        await tester.pump();
        expect(treeController.currentNode, isA<CadernetaNode>());
      },
    );

    testWidgets(
      'didUpdateWidget atualiza ViewModel interno ou externo ao trocar escalada ou viewModel sem vazar instância anterior',
      (tester) async {
        RepositorioCadernetaLocal.instancia = repositorio;

        await repositorio.salvarCadena(
          Cadena.criar(
            escaladaUid: 'via_swap_a',
            dataAscensao: DateTime(2026, 7, 1),
            tipoAscensao: TipoAscensao.aVista,
          ),
        );
        await repositorio.salvarCadena(
          Cadena.criar(
            escaladaUid: 'via_swap_b',
            dataAscensao: DateTime(2026, 7, 15),
            tipoAscensao: TipoAscensao.tentativa,
          ),
        );

        final escaladaA = Escalada()
          ..uid = 'via_swap_a'
          ..viaEsportiva = (ViaEsportiva()..nome = 'Via A');
        final escaladaB = Escalada()
          ..uid = 'via_swap_b'
          ..viaEsportiva = (ViaEsportiva()..nome = 'Via B');
        final escaladaC = Escalada()
          ..uid = 'via_swap_c'
          ..viaEsportiva = (ViaEsportiva()..nome = 'Via C');
        final vmExternoC = SecaoCadernetaViaViewModel(
          cragId: 'serra_do_cipo',
          escalada: escaladaC,
          repositorio: repositorio,
        );
        addTearDown(vmExternoC.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: Scaffold(
              body: SecaoCadernetaVia(
                key: const ValueKey('secao_swap'),
                cragId: 'serra_do_cipo',
                escalada: escaladaA,
              ),
            ),
          ),
        );
        expect(find.textContaining('Encadenada em 01/07'), findsOneWidget);

        // Troca escalada mantendo gerenciamento interno de ViewModel
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: Scaffold(
              body: SecaoCadernetaVia(
                key: const ValueKey('secao_swap'),
                cragId: 'serra_do_cipo',
                escalada: escaladaB,
              ),
            ),
          ),
        );
        expect(find.text('Tentativa em 15/07'), findsOneWidget);

        // Troca para ViewModel injetado externamente (descartando o interno anterior)
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: Scaffold(
              body: SecaoCadernetaVia(
                key: const ValueKey('secao_swap'),
                cragId: 'serra_do_cipo',
                escalada: escaladaC,
                viewModel: vmExternoC,
              ),
            ),
          ),
        );
        expect(find.text('Registrar Cadena / Tentativa'), findsOneWidget);

        // Desmonta sem descartar vmExternoC
        await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
        void noop() {}
        expect(() => vmExternoC.addListener(noop), returnsNormally);
        vmExternoC.removeListener(noop);
      },
    );

    testWidgets(
      'redireciona para LoginNode ao tocar em registrar cadena sem usuário autenticado',
      (tester) async {
        final prefs = await SharedPreferences.getInstance();
        final repoDeslogado = RepositorioCadernetaLocal(preferencias: prefs);
        await repoDeslogado.salvarPerfil(PerfilEscalador.criarPadrao());

        final escalada = Escalada()
          ..uid = 'via_deslogada'
          ..viaEsportiva = (ViaEsportiva()..nome = 'Via Deslogada');
        final vm = SecaoCadernetaViaViewModel(
          escalada: escalada,
          cragId: 'serra_do_cipo',
          repositorio: repoDeslogado,
        );
        final datasetRepo = DatasetRepository(editorDeCroqui: EditorDeCroqui());
        final syncService = SyncService(datasetRepository: datasetRepo);
        final tree = TreeNavigationController(
          estadoInicial: const ArvoreNavegacao(noAtual: HomeNode()),
        );
        addTearDown(vm.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: datasetRepo,
              syncService: syncService,
              treeController: tree,
              child: Scaffold(
                body: SecaoCadernetaVia(
                  escalada: escalada,
                  cragId: 'serra_do_cipo',
                  viewModel: vm,
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.byKey(const Key('btn_registrar_cadena')));
        await tester.pump();

        expect(find.text('Registrar Ascensão'), findsNothing);
        expect(tree.currentNode, isA<LoginNode>());
      },
    );
  });
}
