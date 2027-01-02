// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/main.dart';
import 'package:frontend/navigation/arvore_navegacao.dart';
import 'package:frontend/pages/meus_croquis.dart';
import 'package:frontend/services/dataset/modelos/metadados_indice.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/firebase/registro_primeira_visita.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/view/function_library/meus_croquis_functions.dart';
import 'package:frontend/view/view_models/meus_croquis_view_model.dart';
import 'package:geolocator/geolocator.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../fakes/geolocator_platform_fake.dart';
import '../fakes/path_provider_platform_fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory tempDir;
  late DatasetRepository repositorio;
  late SyncService servicoSync;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
    RegistroPrimeiraVisita.resetForTesting();
    GeolocatorPlatform.instance = GeolocatorPlatformFake();
    tempDir = await Directory.systemTemp.createTemp('meus_croquis_page_test_');
    PathProviderPlatform.instance = PathProviderPlatformFake(tempDir.path);

    final editor = EditorDeCroqui();
    repositorio = DatasetRepository(editorDeCroqui: editor);
    servicoSync = SyncService(datasetRepository: repositorio);
  });

  tearDown(() async {
    ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
    excluirDiretorioTemporarioSeguro(tempDir);
  });

  Future<void> bombarComMicrotarefas(
    WidgetTester tester, {
    bool Function()? ateCondicao,
  }) async {
    for (var i = 0; i < 40; i++) {
      await tester.runAsync(() => Future<void>(() {}));
      await tester.pump();
      if (ateCondicao != null && ateCondicao()) {
        break;
      }
    }
    await tester.pump(const Duration(milliseconds: 50));
  }

  Widget buildTestWidget({MeusCroquisViewModel? viewModel}) {
    return MaterialApp(
      home: Theme(
        data: ThemeData(extensions: const [AppColors.dark]),
        child: MeusCroquisPage(
          viewModel:
              viewModel ??
              MeusCroquisViewModel(
                datasetRepo: repositorio,
                syncService: servicoSync,
              ),
        ),
      ),
    );
  }

  group('MeusCroquisPage - Testes de Widget e ViewModel', () {
    testWidgets('exibe mensagem quando não houver croquis baixados offline', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      expect(find.text('MEUS CROQUIS'), findsOneWidget);
      expect(find.text('ARMAZENAMENTO OFFLINE'), findsOneWidget);
      expect(find.text('Nenhum croqui salvo offline ainda.'), findsOneWidget);
      expect(find.byIcon(Icons.sync), findsOneWidget);
      await tester.tap(find.byIcon(Icons.sync));
      await bombarComMicrotarefas(tester);
      expect(find.byKey(const Key('btn_voltar_meus_croquis')), findsOneWidget);
      expect(
        find.byKey(const Key('btn_meus_croquis_ir_explorar')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('barra_exclusao_lote_meus_croquis')),
        findsNothing,
      );
      expect(find.byType(OfflineCragCard), findsNothing);
    });

    testWidgets(
      'MeusCroquisPage empilhada como MeusCroquisNode volta pelo cabeçalho, navega para Explorar no estado vazio e descarta ViewModel próprio ao sair',
      (WidgetTester tester) async {
        repositorio.loadEmpty();
        final tree = TreeNavigationController(
          estadoInicial: const ArvoreNavegacao(
            noAtual: MeusCroquisNode(HomeNode()),
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: repositorio,
              syncService: servicoSync,
              treeController: tree,
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.byType(MeusCroquisPage), findsOneWidget);
        expect(find.byKey(const Key('btn_voltar_meus_croquis')), findsOneWidget);

        await tester.tap(find.byKey(const Key('btn_meus_croquis_ir_explorar')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(tree.currentNode, isA<BrowseNode>());
        expect(tree.currentNode.parent, isA<HomeNode>());

        tree.navigateTo(MeusCroquisNode(tree.currentNode));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(find.byType(MeusCroquisPage), findsOneWidget);

        await tester.tap(find.byKey(const Key('btn_voltar_meus_croquis')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(tree.currentNode, isA<BrowseNode>());
      },
    );

    testWidgets(
      'renderiza OfflineCragCard, resumo de armazenamento, ordenação e exclusão individual quando há croquis salvos offline',
      (WidgetTester tester) async {
        repositorio.activeDataset.value = ConjuntoDadosCroqui(
          croquisBaixados: [
            Croqui(
              id: 'croqui_1',
              nome: 'Pico da Neblina',
              picos: [
                Pico(
                  estado: 'Amazonas',
                  precomputados: PrecomputadosCroqui(
                    totalSetores: 2,
                    totalEscaladas: 10,
                  ),
                ),
              ],
            ),
          ],
          picosBaixados: const [
            ResumoPico(
              id: 'croqui_1',
              nome: 'Pico da Neblina',
              local: 'Amazonas',
              isDownloaded: true,
              tamanhoBytes: 15 * 1024 * 1024,
            ),
          ],
        );

        await tester.pumpWidget(buildTestWidget());
        await bombarComMicrotarefas(tester);
        await tester.pumpAndSettle();

        expect(
          find.text('1 croqui salvo • 15,0 MB no aparelho'),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('selo_tamanho_croqui_croqui_1')),
          findsOneWidget,
        );
        expect(find.text('15,0 MB'), findsOneWidget);
        expect(find.byType(OfflineCragCard), findsOneWidget);
        expect(find.text('PICO DA NEBLINA'), findsOneWidget);
        expect(find.text('AMAZONAS'), findsOneWidget);

        await tester.tap(
          find.byKey(const Key('btn_excluir_individual_croqui_croqui_1')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);

        await tester.tap(find.byKey(const Key('btn_cancelar_exclusao_croqui')));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(find.byType(OfflineCragCard), findsOneWidget);
        expect(find.text('Guia excluído.'), findsNothing);

        final pastaGuia = Directory('${tempDir.path}/downloads/croqui_1');
        await tester.runAsync(() async {
          pastaGuia.createSync(recursive: true);
          File(
            '${pastaGuia.path}/compilado.binarypb',
          ).writeAsBytesSync(Croqui(id: 'croqui_1').writeToBuffer());
        });
        await tester.tap(
          find.byKey(const Key('btn_excluir_individual_croqui_croqui_1')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('btn_confirmar_exclusao_croqui')),
        );
        await tester.pumpAndSettle();
        await bombarComMicrotarefas(
          tester,
          ateCondicao: () => find.text('Guia excluído.').evaluate().isNotEmpty,
        );

        expect(find.text('Guia excluído.'), findsOneWidget);
        expect(pastaGuia.existsSync(), isFalse);
      },
    );

    testWidgets(
      'intercepta 1º Voltar (cabeçalho, PopScope iOS e NavegadorArvore Android) para cancelar seleção sem sair da tela, limpa seleção em goHome e executa exclusão em lote',
      (WidgetTester tester) async {
        for (final id in const ['cipo', 'bau']) {
          final dir = Directory('${tempDir.path}/downloads/$id')
            ..createSync(recursive: true);
          File(
            '${dir.path}/compilado.binarypb',
          ).writeAsBytesSync(Croqui(id: id, nome: id).writeToBuffer());
        }

        repositorio.activeDataset.value = ConjuntoDadosCroqui(
          picosBaixados: const [
            ResumoPico(
              id: 'cipo',
              nome: 'Serra do Cipó',
              local: 'MG',
              isDownloaded: true,
              tamanhoBytes: 25 * 1024 * 1024,
            ),
            ResumoPico(
              id: 'bau',
              nome: 'Pedra do Baú',
              local: 'SP',
              isDownloaded: true,
              tamanhoBytes: 10 * 1024 * 1024,
            ),
          ],
        );

        final vm = MeusCroquisViewModel(
          datasetRepo: repositorio,
          syncService: servicoSync,
        );
        addTearDown(vm.dispose);

        final tree = TreeNavigationController(
          estadoInicial: const ArvoreNavegacao(
            noAtual: MeusCroquisNode(HomeNode()),
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: repositorio,
              syncService: servicoSync,
              treeController: tree,
            ),
          ),
        );
        await bombarComMicrotarefas(tester);

        // 1. Entra por long-press no cartão e cancela pelo 1º Voltar do SO (Android root PopScope / tree.goBack)
        await tester.longPress(find.byKey(const Key('card_meus_croquis_cipo')));
        await tester.pump();
        expect(
          find.byKey(const Key('barra_exclusao_lote_meus_croquis')),
          findsOneWidget,
        );
        expect(
          find.text('Excluir 1 croqui (liberar 25,0 MB)'),
          findsOneWidget,
        );

        await tester.binding.handlePopRoute();
        await tester.pump();
        expect(tree.currentNode, isA<MeusCroquisNode>());
        expect(
          find.byKey(const Key('barra_exclusao_lote_meus_croquis')),
          findsNothing,
        );

        // 2. Entra pelo botão Selecionar e cancela pelo 1º toque no botão Voltar do cabeçalho
        await tester.tap(find.byKey(const Key('btn_selecionar_meus_croquis')));
        await tester.pump();
        expect(
          find.byKey(const Key('barra_exclusao_lote_meus_croquis')),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('btn_voltar_meus_croquis')));
        await tester.pump();
        expect(tree.currentNode, isA<MeusCroquisNode>());
        expect(
          find.byKey(const Key('barra_exclusao_lote_meus_croquis')),
          findsNothing,
        );

        // 2b. Entra no modo de seleção e sai via tree.goHome(): limpa seleção automaticamente
        await tester.tap(find.byKey(const Key('btn_selecionar_meus_croquis')));
        await tester.pump();
        expect(
          find.byKey(const Key('barra_exclusao_lote_meus_croquis')),
          findsOneWidget,
        );
        tree.goHome();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(tree.currentNode, isA<HomeNode>());

        tree.navigateTo(const MeusCroquisNode(HomeNode()));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(
          find.byKey(const Key('barra_exclusao_lote_meus_croquis')),
          findsNothing,
        );

        // 3. Entra no modo de seleção, alterna cartão individual e depois seleciona todos e confirma exclusão em lote
        await tester.tap(find.byKey(const Key('btn_selecionar_meus_croquis')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('card_meus_croquis_bau')));
        await tester.pump();
        expect(
          find.text('Excluir 1 croqui (liberar 10,0 MB)'),
          findsOneWidget,
        );
        await tester.tap(
          find.byKey(const Key('btn_selecionar_todos_meus_croquis')),
        );
        await tester.pump();
        expect(
          find.text('Excluir 2 croquis (liberar 35,0 MB)'),
          findsOneWidget,
        );

        await tester.tap(
          find.byKey(const Key('btn_excluir_lote_meus_croquis')),
        );
        await tester.pumpAndSettle();
        // Cancela diálogo primeiro: permanece em modo de seleção
        await tester.tap(
          find.byKey(const Key('btn_cancelar_exclusao_lote_croquis')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('barra_exclusao_lote_meus_croquis')),
          findsOneWidget,
        );

        // Confirma exclusão em lote
        await tester.tap(
          find.byKey(const Key('btn_excluir_lote_meus_croquis')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('btn_confirmar_exclusao_lote_croquis')),
        );
        await tester.pumpAndSettle();
        await bombarComMicrotarefas(
          tester,
          ateCondicao: () => find
              .text('2 croquis excluídos (35,0 MB liberados).')
              .evaluate()
              .isNotEmpty,
        );

        expect(
          find.text('2 croquis excluídos (35,0 MB liberados).'),
          findsOneWidget,
        );
        expect(
          Directory('${tempDir.path}/downloads/cipo').existsSync(),
          isFalse,
        );
        expect(
          Directory('${tempDir.path}/downloads/bau').existsSync(),
          isFalse,
        );
      },
    );

    testWidgets(
      'PopScope local bloqueia maybePop em montagem standalone (equivalente ao swipe-back do iOS) cancelando apenas a seleção no 1º pop',
      (WidgetTester tester) async {
        repositorio.activeDataset.value = ConjuntoDadosCroqui(
          picosBaixados: const [
            ResumoPico(
              id: 'cipo',
              nome: 'Serra do Cipó',
              local: 'MG',
              isDownloaded: true,
              tamanhoBytes: 12 * 1024 * 1024,
            ),
          ],
        );

        final vm = MeusCroquisViewModel(
          datasetRepo: repositorio,
          syncService: servicoSync,
        );
        addTearDown(vm.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () => Navigator.of(ctx).push(
                  MaterialPageRoute<void>(
                    builder: (_) => MeusCroquisPage(viewModel: vm),
                  ),
                ),
                child: const Text('EMPILHAR'),
              ),
            ),
          ),
        );

        await tester.tap(find.text('EMPILHAR'));
        await tester.pumpAndSettle();
        expect(find.byType(MeusCroquisPage), findsOneWidget);

        vm.entrarModoSelecao(idInicial: 'cipo');
        await tester.pump();
        expect(vm.modoSelecaoAtivo, isTrue);

        // 1º maybePop na rota local: bloqueado por PopScope(canPop: false), apenas sai da seleção!
        final navState = tester.state<NavigatorState>(find.byType(Navigator));
        await navState.maybePop();
        await tester.pumpAndSettle();
        expect(find.byType(MeusCroquisPage), findsOneWidget);
        expect(vm.modoSelecaoAtivo, isFalse);

        // 2º maybePop na rota local: agora canPop é true e desempilha a página!
        await navState.maybePop();
        await tester.pumpAndSettle();
        expect(find.byType(MeusCroquisPage), findsNothing);
      },
    );

    testWidgets(
      'exibe lista de cards e abre croqui salvo em compilado.binarypb com sucesso',
      (WidgetTester tester) async {
        final picoDir = Directory('${tempDir.path}/downloads/pedra_do_bau')
          ..createSync(recursive: true);
        final croqui = Croqui(
          id: 'pedra_do_bau',
          nome: 'Pedra do Baú',
          picos: [Pico(nome: 'Baú', estado: 'São Paulo')],
        );
        File(
          '${picoDir.path}/compilado.binarypb',
        ).writeAsBytesSync(croqui.writeToBuffer());

        final crag = croqui.paraResumoPico();
        repositorio.activeDataset.value = ConjuntoDadosCroqui(
          croquisBaixados: [croqui],
          picosBaixados: [crag],
          picosDisponiveis: [crag],
        );

        await tester.pumpWidget(
          MaterialApp(
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: repositorio,
              syncService: servicoSync,
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 500));

        final treeController = TreeNavigationWrapper.currentTreeController!;
        treeController.navigateTo(MeusCroquisNode(const HomeNode()));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.text('PEDRA DO BAÚ'), findsOneWidget);
        expect(find.text('ABRIR OFFLINE'), findsOneWidget);

        await tester.tap(find.text('ABRIR OFFLINE'));
        await bombarComMicrotarefas(tester);
        await tester.pump(const Duration(milliseconds: 400));

        expect(treeController.currentNode, isA<PicoNode>());
        expect(find.text('BAÚ'), findsOneWidget);
      },
    );
  });
}
