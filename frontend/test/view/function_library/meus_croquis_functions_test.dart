// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/main.dart';
import 'package:frontend/navigation/arvore_navegacao.dart';
import 'package:frontend/services/dataset/modelos/metadados_indice.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/firebase/registro_primeira_visita.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/view/function_library/meus_croquis_functions.dart';
import 'package:frontend/view/view_models/card_croqui_view_model.dart';
import 'package:frontend/view/view_models/meus_croquis_view_model.dart';
import 'package:geolocator/geolocator.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../fakes/geolocator_platform_fake.dart';
import '../../fakes/path_provider_platform_fake.dart';
import '../../fakes/telemetria_service_fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory tempDir;
  late DatasetRepository repositorio;
  late SyncService servicoSync;

  final bytesPng1 = <int>[
    137, 80, 78, 71, 13, 10, 26, 10, 0, 0, 0, 13, 73, 72, 68, 82,
    0, 0, 0, 1, 0, 0, 0, 1, 8, 6, 0, 0, 0, 31, 21, 196, 137, 0, 0,
    0, 13, 73, 68, 65, 84, 120, 156, 99, 100, 248, 207, 80, 15, 0, 3,
    134, 1, 128, 90, 52, 125, 107, 0, 0, 0, 0, 73, 69, 78, 68, 174,
    66, 96, 130,
  ];

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
    RegistroPrimeiraVisita.resetForTesting();
    GeolocatorPlatform.instance = GeolocatorPlatformFake();
    tempDir = await Directory.systemTemp.createTemp('meus_croquis_test_');
    PathProviderPlatform.instance = PathProviderPlatformFake(tempDir.path);
    final editor = EditorDeCroqui();
    repositorio = DatasetRepository(editorDeCroqui: editor);
    servicoSync = SyncService(datasetRepository: repositorio);
  });

  tearDown(() async {
    ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
    excluirDiretorioTemporarioSeguro(tempDir);
  });

  Future<void> bombarComMicrotarefas(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(() async {
        await pumpEventQueue();
      });
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  group('OfflineCragCard - Renderização, Tamanho, Seleção e Bloqueio', () {
    testWidgets(
      'renderiza miniatura via ProvedorImagemAresta com ResizeImage e larguraAlvo 300',
      (WidgetTester tester) async {
        final picoDir = Directory('${tempDir.path}/downloads/pico_1/imagens')
          ..createSync(recursive: true);
        File('${picoDir.path}/thumbnail.webp').writeAsBytesSync(bytesPng1);

        final crag = Croqui(
          id: 'pico_1',
          nome: 'Pico da Falésia',
          caminhoThumbnail: 'imagens/thumbnail.webp',
          picos: [
            Pico(
              estado: 'Serra do Cipó',
              precomputados: PrecomputadosCroqui(
                totalSetores: 3,
                totalEscaladas: 15,
              ),
            ),
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: OfflineCragCard.deCroqui(
                crag: crag,
                onAbrir: () {},
                onExcluir: () {},
              ),
            ),
          ),
        );
        await bombarComMicrotarefas(tester);
        await tester.pumpAndSettle();

        final imageFinder = find.byType(Image);
        expect(imageFinder, findsOneWidget);

        final Image imageWidget = tester.widget(imageFinder);
        expect(imageWidget.image, isA<ResizeImage>());
        final resize = imageWidget.image as ResizeImage;
        expect(resize.width, equals(300));
      },
    );

    testWidgets(
      'exibe logo_in_app.jpg sobre fundo Colors.black sem padding quando croqui não possui miniatura',
      (WidgetTester tester) async {
        final crag = Croqui(
          id: 'pico_sem_thumb',
          nome: 'Pico Sem Foto',
          picos: [Pico(estado: 'Itatiaia')],
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: OfflineCragCard.deCroqui(
                crag: crag,
                onAbrir: () {},
                onExcluir: () {},
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.terrain), findsNothing);
        expect(find.byIcon(Icons.broken_image), findsNothing);
        final imageFinder = find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName == 'assets/logo_in_app.jpg' &&
              w.fit == BoxFit.contain,
        );
        expect(imageFinder, findsOneWidget);

        final containerFinder = find.ancestor(
          of: imageFinder,
          matching: find.byWidgetPredicate(
            (w) => w is Container && w.color == Colors.black,
          ),
        );
        expect(containerFinder, findsOneWidget);
        expect(
          find.descendant(of: containerFinder, matching: find.byType(Padding)),
          findsNothing,
        );
      },
    );

    testWidgets(
      'exibe Icons.broken_image quando croqui possui miniatura declarada mas arquivo está indisponível',
      (WidgetTester tester) async {
        final crag = Croqui(
          id: 'pico_thumb_inexistente',
          nome: 'Pico Com Foto Ausente',
          caminhoThumbnail: 'thumbnails/pico_thumb_inexistente.webp',
          picos: [Pico(estado: 'Itatiaia')],
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: OfflineCragCard.deCroqui(
                crag: crag,
                onAbrir: () {},
                onExcluir: () {},
              ),
            ),
          ),
        );
        await bombarComMicrotarefas(tester);
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.broken_image), findsOneWidget);
        final Icon brokenIcon = tester.widget(find.byIcon(Icons.broken_image));
        expect(brokenIcon.color, equals(Colors.grey));
        expect(brokenIcon.size, equals(24));

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: OfflineCragCard(
                dados: const CardCroquiViewModel(
                  id: '',
                  titulo: 'ID VAZIO',
                  textoEstatisticas: '',
                  caminhoMiniatura: 'imagens/capa.webp',
                ),
                onAbrir: () {},
                onExcluir: () {},
              ),
            ),
          ),
        );
        await bombarComMicrotarefas(tester);
        expect(find.byIcon(Icons.broken_image), findsOneWidget);
      },
    );

    testWidgets(
      'exibe container neutro no OfflineCragCard durante ConnectionState.waiting',
      (WidgetTester tester) async {
        final crag = Croqui(
          id: 'pico_thumb_waiting',
          nome: 'Pico Aguardando',
          caminhoThumbnail: 'thumbnails/pico_thumb_waiting.webp',
          picos: [Pico(estado: 'Itatiaia')],
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: OfflineCragCard.deCroqui(
                crag: crag,
                onAbrir: () {},
                onExcluir: () {},
              ),
            ),
          ),
        );
        await tester.pump();

        expect(find.byIcon(Icons.broken_image), findsNothing);
      },
    );

    testWidgets(
      'exibe selo de tamanho quando tamanhoFormatado é positivo e omite selo honestamente quando null',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: Scaffold(
              body: Column(
                children: [
                  OfflineCragCard(
                    dados: const CardCroquiViewModel(
                      id: 'com_selo',
                      titulo: 'PICO COM SELO',
                      localizacao: 'MG',
                      textoEstatisticas: '2 setores • 10 escaladas',
                      caminhoMiniatura: '',
                      salvoOffline: true,
                      tamanhoBytes: 42 * 1024 * 1024,
                    ),
                    onAbrir: () {},
                    onExcluir: () {},
                  ),
                  OfflineCragCard(
                    dados: const CardCroquiViewModel(
                      id: 'sem_selo',
                      titulo: 'PICO EXPERIMENTAL',
                      localizacao: 'SP',
                      textoEstatisticas: '1 setor • 3 escaladas',
                      caminhoMiniatura: '',
                      salvoOffline: true,
                    ),
                    onAbrir: () {},
                    onExcluir: () {},
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pump();

        expect(
          find.byKey(const Key('selo_tamanho_croqui_com_selo')),
          findsOneWidget,
        );
        expect(find.text('42,0 MB'), findsOneWidget);
        expect(
          find.byKey(const Key('selo_tamanho_croqui_sem_selo')),
          findsNothing,
        );
      },
    );

    testWidgets(
      'suporta long-press para entrar na seleção, alternância por toque/checkbox e bloqueio completo de download ativo (seleção e lixeira individual)',
      (WidgetTester tester) async {
        var acionouLongPress = 0;
        var acionouAlternar = 0;
        var acionouExcluir = 0;

        const cardDados = CardCroquiViewModel(
          id: 'cipo',
          titulo: 'SERRA DO CIPÓ',
          localizacao: 'MG',
          textoEstatisticas: '5 setores • 40 escaladas',
          caminhoMiniatura: '',
          salvoOffline: true,
          tamanhoBytes: 12 * 1024 * 1024,
        );

        // 1. Modo normal elegível: long-press dispara entrada em seleção e lixeira funciona.
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: Scaffold(
              body: OfflineCragCard(
                dados: cardDados,
                onAbrir: () {},
                onExcluir: () => acionouExcluir++,
                onLongPressSelecionar: () => acionouLongPress++,
              ),
            ),
          ),
        );
        await tester.longPress(find.byKey(const Key('card_meus_croquis_cipo')));
        expect(acionouLongPress, equals(1));
        await tester.tap(
          find.byKey(const Key('btn_excluir_individual_croqui_cipo')),
        );
        expect(acionouExcluir, equals(1));

        // 2. Modo normal com download ativo: exibe selo de atualização, desabilita lixeira individual e ignora long-press.
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: Scaffold(
              body: OfflineCragCard(
                dados: cardDados,
                emDownloadAtivo: true,
                onAbrir: () {},
                onExcluir: () => acionouExcluir++,
                onLongPressSelecionar: () => acionouLongPress++,
              ),
            ),
          ),
        );
        expect(
          find.byKey(const Key('selo_download_ativo_croqui_cipo')),
          findsOneWidget,
        );
        expect(find.text('Atualizando agora'), findsOneWidget);
        final btnLixeiraBloqueado = tester.widget<IconButton>(
          find.byKey(const Key('btn_excluir_individual_croqui_cipo')),
        );
        expect(btnLixeiraBloqueado.onPressed, isNull);
        await tester.longPress(find.byKey(const Key('card_meus_croquis_cipo')));
        expect(acionouLongPress, equals(1));

        // 3. Modo de seleção elegível: oculta barra ABRIR OFFLINE/lixeira e alterna seleção no toque do cartão ou checkbox.
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: Scaffold(
              body: OfflineCragCard(
                dados: cardDados,
                modoSelecao: true,
                selecionado: true,
                onAbrir: () {},
                onExcluir: () {},
                onAlternarSelecao: () => acionouAlternar++,
              ),
            ),
          ),
        );
        expect(find.text('ABRIR OFFLINE'), findsNothing);
        expect(
          find.byKey(const Key('checkbox_selecao_croqui_cipo')),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('card_meus_croquis_cipo')));
        expect(acionouAlternar, equals(1));
        await tester.tap(find.byKey(const Key('checkbox_selecao_croqui_cipo')));
        expect(acionouAlternar, equals(2));

        // 4. Modo de seleção com download ativo: checkbox fica desabilitado.
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: Scaffold(
              body: OfflineCragCard(
                dados: cardDados,
                modoSelecao: true,
                selecionado: false,
                emDownloadAtivo: true,
                onAbrir: () {},
                onExcluir: () {},
                onAlternarSelecao: () => acionouAlternar++,
              ),
            ),
          ),
        );
        final cbBloqueado = tester.widget<Checkbox>(
          find.byKey(const Key('checkbox_selecao_croqui_cipo')),
        );
        expect(cbBloqueado.onChanged, isNull);
      },
    );

    testWidgets(
      'ao clicar em ABRIR OFFLINE carrega croqui de compilado.binarypb e abre tela do pico sem piscar/voltar',
      (WidgetTester tester) async {
        TelemetryService.instance = TelemetriaServiceFake();

        final picoOfflineDir = Directory(
          '${tempDir.path}/downloads/pico_offline_teste',
        )..createSync(recursive: true);
        final croqui = Croqui(
          id: 'pico_offline_teste',
          nome: 'Pico Offline Sucesso',
          picos: [Pico(nome: 'Pico Offline Sucesso', estado: 'Minas Gerais')],
        );
        File(
          '${picoOfflineDir.path}/compilado.binarypb',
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
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.text('ABRIR OFFLINE'), findsOneWidget);

        await tester.tap(find.text('ABRIR OFFLINE'));
        await bombarComMicrotarefas(tester);
        await tester.pump(const Duration(milliseconds: 400));

        expect(treeController.currentNode, isA<PicoNode>());
        expect(find.text('PICO OFFLINE SUCESSO'), findsOneWidget);
      },
    );

    testWidgets(
      'ao clicar em ABRIR OFFLINE quando o croqui não pode ser carregado exibe SnackBar amigável de erro',
      (WidgetTester tester) async {
        const cragInexistente = ResumoPico(
          id: 'pico_inexistente',
          nome: 'Pico Inexistente',
          local: 'Local',
          isDownloaded: true,
        );

        repositorio.activeDataset.value = ConjuntoDadosCroqui(
          picosBaixados: [cragInexistente],
          picosDisponiveis: [cragInexistente],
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
        await tester.pump(const Duration(milliseconds: 500));

        await tester.tap(find.text('ABRIR OFFLINE'));
        await bombarComMicrotarefas(tester);
        await tester.pump(const Duration(milliseconds: 400));

        expect(treeController.currentNode, isA<MeusCroquisNode>());
        expect(find.text('Erro ao abrir o guia offline.'), findsOneWidget);
      },
    );

    testWidgets(
      'diálogos e feedbacks individual e em lote usam rootNavigator e distinguem sucesso com/sem tamanho, falha parcial e falha total',
      (WidgetTester tester) async {
        final resultados = <bool>[];
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: Scaffold(
              body: Builder(
                builder: (context) => SingleChildScrollView(
                  child: Column(
                    children: [
                      TextButton(
                        onPressed: () async => resultados.add(
                          await exibirDialogoConfirmarExclusaoCroqui(
                            context,
                            'Pedra do Baú',
                          ),
                        ),
                        child: const Text('DIALOGO_INDIVIDUAL'),
                      ),
                      TextButton(
                        onPressed: () async => resultados.add(
                          await exibirDialogoConfirmarExclusaoLoteCroquis(
                            context,
                            quantidade: 3,
                            tamanhoFormatado: '85,4 MB',
                          ),
                        ),
                        child: const Text('DIALOGO_LOTE_TAMANHO'),
                      ),
                      TextButton(
                        onPressed: () async => resultados.add(
                          await exibirDialogoConfirmarExclusaoLoteCroquis(
                            context,
                            quantidade: 2,
                          ),
                        ),
                        child: const Text('DIALOGO_LOTE_SEM_TAMANHO'),
                      ),
                      TextButton(
                        onPressed: () => exibirResultadoExclusaoCroqui(
                          context,
                          sucesso: false,
                        ),
                        child: const Text('TOAST_IND_FALHA'),
                      ),
                      TextButton(
                        onPressed: () => exibirResultadoExclusaoCroqui(
                          context,
                          sucesso: true,
                        ),
                        child: const Text('TOAST_IND_SUCESSO'),
                      ),
                      TextButton(
                        onPressed: () => exibirResultadoExclusaoLoteCroquis(
                          context,
                          const ResultadoLimpezaLoteViewModel(
                            resultado: ResultadoExclusaoLoteCroquis(
                              idsExcluidos: {'a', 'b'},
                              idsIgnoradosEmDownload: {},
                              idsComFalha: {},
                            ),
                            bytesEfetivamenteLiberados: 20 * 1024 * 1024,
                            bytesEfetivamenteLiberadosFormatado: '20,0 MB',
                          ),
                        ),
                        child: const Text('TOAST_LOTE_COM_TAMANHO'),
                      ),
                      TextButton(
                        onPressed: () => exibirResultadoExclusaoLoteCroquis(
                          context,
                          const ResultadoLimpezaLoteViewModel(
                            resultado: ResultadoExclusaoLoteCroquis(
                              idsExcluidos: {'a'},
                              idsIgnoradosEmDownload: {},
                              idsComFalha: {},
                            ),
                            bytesEfetivamenteLiberados: null,
                            bytesEfetivamenteLiberadosFormatado: null,
                          ),
                        ),
                        child: const Text('TOAST_LOTE_SEM_TAMANHO'),
                      ),
                      TextButton(
                        onPressed: () => exibirResultadoExclusaoLoteCroquis(
                          context,
                          const ResultadoLimpezaLoteViewModel(
                            resultado: ResultadoExclusaoLoteCroquis(
                              idsExcluidos: {'a'},
                              idsIgnoradosEmDownload: {},
                              idsComFalha: {'b'},
                            ),
                            bytesEfetivamenteLiberados: 10 * 1024 * 1024,
                            bytesEfetivamenteLiberadosFormatado: '10,0 MB',
                          ),
                        ),
                        child: const Text('TOAST_LOTE_PARCIAL'),
                      ),
                      TextButton(
                        onPressed: () => exibirResultadoExclusaoLoteCroquis(
                          context,
                          const ResultadoLimpezaLoteViewModel(
                            resultado: ResultadoExclusaoLoteCroquis(
                              idsExcluidos: {},
                              idsIgnoradosEmDownload: {},
                              idsComFalha: {'b'},
                            ),
                            bytesEfetivamenteLiberados: null,
                            bytesEfetivamenteLiberadosFormatado: null,
                          ),
                        ),
                        child: const Text('TOAST_LOTE_ERRO_TOTAL'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('DIALOGO_INDIVIDUAL'));
        await tester.pumpAndSettle();
        expect(
          find.text('Deseja excluir o guia de Pedra do Baú?'),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('btn_cancelar_exclusao_croqui')));
        await tester.pumpAndSettle();

        await tester.tap(find.text('DIALOGO_LOTE_TAMANHO'));
        await tester.pumpAndSettle();
        expect(
          find.text(
            'Deseja excluir 3 croquis salvos e liberar 85,4 MB no aparelho?',
          ),
          findsOneWidget,
        );
        await tester.tap(
          find.byKey(const Key('btn_confirmar_exclusao_lote_croquis')),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('DIALOGO_LOTE_SEM_TAMANHO'));
        await tester.pumpAndSettle();
        expect(
          find.text('Deseja excluir 2 croquis salvos do aparelho?'),
          findsOneWidget,
        );
        await tester.tap(
          find.byKey(const Key('btn_cancelar_exclusao_lote_croquis')),
        );
        await tester.pumpAndSettle();
        expect(resultados, equals([false, true, false]));

        await tester.tap(find.text('TOAST_IND_FALHA'));
        await tester.pump();
        expect(find.text('Erro ao excluir guia.'), findsOneWidget);

        await tester.tap(find.text('TOAST_IND_SUCESSO'));
        await tester.pump();
        expect(find.text('Guia excluído.'), findsOneWidget);

        await tester.tap(find.text('TOAST_LOTE_COM_TAMANHO'));
        await tester.pump();
        expect(
          find.text('2 croquis excluídos (20,0 MB liberados).'),
          findsOneWidget,
        );

        await tester.tap(find.text('TOAST_LOTE_SEM_TAMANHO'));
        await tester.pump();
        expect(find.text('1 croqui excluído.'), findsOneWidget);

        await tester.tap(find.text('TOAST_LOTE_PARCIAL'));
        await tester.pump();
        expect(
          find.text('Alguns guias não puderam ser excluídos (1 com falha).'),
          findsOneWidget,
        );

        await tester.tap(find.text('TOAST_LOTE_ERRO_TOTAL'));
        await tester.pump();
        expect(find.text('Erro ao excluir guia.'), findsOneWidget);
      },
    );
  });
}
