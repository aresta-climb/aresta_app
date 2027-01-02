// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/aresta_api/proto/generated/dinamico.pb.dart';
import 'package:frontend/data/modelos/interacao_via.dart';
import 'package:frontend/data/modelos/perfil_escalador.dart';
import 'package:frontend/navigation/arvore_navegacao.dart';
import 'package:frontend/navigation/wrapper_navegacao_arvore.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/utils/consulta_dataset.dart';
import 'package:frontend/view/view_models/alertas_mapa_interativo_view_model.dart';
import 'package:frontend/widgets/via/bolha_alerta_seguranca_via.dart';
import 'package:frontend/widgets/via/camada_bolhas_alerta_mapa.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../fakes/fabrica_servicos_reais_teste.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'CamadaBolhasAlertaMapa renderiza bolhas estilo Waze ancoradas no mapa e permite confirmar ou Desfazer',
    (tester) async {
      const uidVia = 'viaMapaAlerta1';
      final comunidade = await criarInteracoesViaRealTeste();
      final repo = comunidade.repositorio;
      semearComunidadeEscaladaNoLeitor(
        comunidade.leitorComunidade,
        picoId: 'serra_do_cipo',
        escaladaUid: uidVia,
        alertasAtivos: [
          AlertaAtivoComunidade(
            uid: 'alertaMapa0001',
            categoria: CategoriaAlertaComunidade_Enum.FAUNA,
            detalhe: 'Marimbondos no diedro',
            autorIdPublico: 'outroAutor0001',
            autorNomePublico: 'Outro Escalador',
            criadoEm: '2026-11-20T12:00:00Z',
            confirmadoresUids: const ['outroAutor0001'],
          ),
        ],
      );
      await repo.sincronizarEscalada(uidVia, picoId: 'serra_do_cipo');

      final ref = Mapa_Referencia(alvoUid: uidVia, pontosUids: ['p1']);
      final mapa = Mapa(
        caminhoImagemMapa: 'mapas/setor.webp',
        larguraMapa: 400,
        alturaMapa: 400,
        pontosDeInteresse: [
          Mapa_PontoDeInteresse(
            uid: 'p1',
            circulo: BoundingCirculo(x: 200, y: 200, raio: 20),
          ),
        ],
        referencias: [ref],
      );

      final vm = AlertasMapaInterativoViewModel(
        picoId: 'serra_do_cipo',
        mapa: mapa,
        referenciasResolvidas: {
          ref: ResolvedDataset(
            tipo: TipoEntidadeResolved.escalada,
            escalada: Escalada(
              uid: uidVia,
              viaEsportiva: ViaEsportiva(nome: 'Faraó'),
            ),
          ),
        },
        repositorioInteracoes: repo,
        duracaoJanelaDesfazer: const Duration(seconds: 4),
      );
      final transformController = TransformationController();
      addTearDown(() {
        transformController.dispose();
        vm.dispose();
      });

      // Dimensão zero retorna SizedBox.shrink
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: Scaffold(
            body: CamadaBolhasAlertaMapa(
              viewModel: vm,
              transformationController: transformController,
              larguraCanvas: 0,
              alturaCanvas: 400,
            ),
          ),
        ),
      );
      expect(find.byType(BolhaEmojiAlertaVia), findsNothing);

      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(400, 800);
      tester.view.viewPadding = const FakeViewPadding(bottom: 48);
      tester.view.padding = FakeViewPadding.zero;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.view.resetViewPadding();
        tester.view.resetPadding();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: Scaffold(
            body: SizedBox(
              width: 400,
              height: 400,
              child: Stack(
                children: [
                  CamadaBolhasAlertaMapa(
                    viewModel: vm,
                    transformationController: transformController,
                    larguraCanvas: 400,
                    alturaCanvas: 400,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(BolhaEmojiAlertaVia), findsOneWidget);
      expect(find.text('🐝'), findsOneWidget);

      // A ponta da cauda (0.24 * largura, base inferior) aponta para a borda superior-direita do nó (200, 200) sem cobri-lo,
      // com bolha mais legível e área de toque acessível (>= 48x44 dp) para facilitar o clique no mapa.
      final retanguloBolha = tester.getRect(find.byType(BolhaEmojiAlertaVia));
      expect(retanguloBolha.width, greaterThanOrEqualTo(18.0));
      expect(retanguloBolha.width, lessThanOrEqualTo(26.0));
      expect(retanguloBolha.height, greaterThanOrEqualTo(18.0));
      expect(retanguloBolha.height, lessThanOrEqualTo(26.0));
      final alvoToque = find.byKey(
        const Key('alvo_toque_bolha_mapa_${uidVia}_FAUNA'),
      );
      expect(alvoToque, findsOneWidget);
      final retanguloAlvo = tester.getRect(alvoToque);
      expect(retanguloAlvo.width, greaterThanOrEqualTo(42.0));
      expect(retanguloAlvo.height, greaterThanOrEqualTo(38.0));
      final pontaCaudaX = retanguloBolha.left + retanguloBolha.width * 0.24;
      final pontaCaudaY = retanguloBolha.bottom;
      expect(pontaCaudaX, closeTo(205.0, 2.0));
      expect(pontaCaudaY, closeTo(190.0, 2.0));

      // Com zoom 3x no InteractiveViewer, a bolha acompanha parcialmente o zoom
      // (crescendo de forma flexível na tela em vez de ficar travada) e continua clicável.
      final larguraSemZoom = retanguloBolha.width;
      transformController.value = Matrix4.diagonal3Values(3.0, 3.0, 1.0);
      await tester.pumpAndSettle();
      final retanguloComZoomNoCanvas = tester.getRect(
        find.byType(BolhaEmojiAlertaVia),
      );
      // Em coordenadas de tela (multiplicando pelo zoom 3x), o tamanho aparente cresce
      expect(retanguloComZoomNoCanvas.width * 3.0, greaterThan(larguraSemZoom * 1.25));
      expect(retanguloComZoomNoCanvas.width * 3.0, lessThanOrEqualTo(larguraSemZoom * 1.8));
      transformController.value = Matrix4.identity();
      await tester.pumpAndSettle();

      // Toque na borda ampliada do alvo (fora do desenho visual da bolha) também abre o modal
      await tester.tapAt(
        Offset(retanguloAlvo.right - 4.0, retanguloAlvo.top + 6.0),
      );
      await tester.pumpAndSettle();
      expect(find.text('Ainda está lá?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('btn_fechar_modal_inspecao_alerta')));
      await tester.pumpAndSettle();

      // 1. Confirmar que ainda está lá (+1)
      await tester.tap(find.byType(BolhaEmojiAlertaVia));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('btn_confirmar_alerta_ativo')));
      await tester.pumpAndSettle();
      expect(
        repo.obterDadosEscalada(uidVia).alertasAtivos.single.confirmacoesAtivas,
        2,
      );

      // 2. Resolver com Desfazer e restaurar (sem invadir os 48px inferiores do SO)
      await tester.tap(find.byType(BolhaEmojiAlertaVia));
      await tester.pumpAndSettle();
      expect(find.text('Ainda está lá?'), findsOneWidget);

      await tester.tap(find.byKey(const Key('btn_confirmar_alerta_resolvido')));
      await tester.pumpAndSettle();
      expect(find.byType(BolhaEmojiAlertaVia), findsNothing);
      expect(find.text('Desfazer'), findsOneWidget);
      final pillSnackMapa = tester.getRect(
        find
            .descendant(
              of: find.byType(SnackBar),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(pillSnackMapa.bottom, lessThanOrEqualTo(800.0 - 48.0 - 16.0));

      await tester.tap(find.text('Desfazer'));
      await tester.pumpAndSettle();
      expect(find.byType(BolhaEmojiAlertaVia), findsOneWidget);

      // 3. Alerta criado pelo próprio usuário no mapa permite editar categoria/detalhe e excluir com confirmação
      semearComunidadeEscaladaNoLeitor(
        comunidade.leitorComunidade,
        picoId: 'serra_do_cipo',
        escaladaUid: uidVia,
      );
      await repo.limparDadosContaLocal();
      await repo.reportarAlerta(
        picoId: 'serra_do_cipo',
        escaladaUid: uidVia,
        categoria: CategoriaAlertaSeguranca.fauna,
        detalhe: 'Vespas na parada',
      );
      await tester.pumpAndSettle();

      // Edição com falha mostra aviso amigável; edição com sucesso atualiza o emoji no mapa
      comunidade.prefsPlataforma.erroAoGravar = StateError('Conflito');
      await tester.tap(find.byType(BolhaEmojiAlertaVia));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('btn_editar_alerta_modal')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('btn_enviar_alerta_via')));
      await tester.pumpAndSettle();
      expect(find.text('Não foi possível atualizar este alerta.'), findsOneWidget);
      ScaffoldMessenger.of(tester.element(find.byType(CamadaBolhasAlertaMapa)))
          .clearSnackBars();
      await tester.pumpAndSettle();

      comunidade.prefsPlataforma.erroAoGravar = null;
      await tester.tap(find.byType(BolhaEmojiAlertaVia));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('btn_editar_alerta_modal')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('opcao_alerta_PROTECAO_PRECARIA')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('btn_enviar_alerta_via')));
      await tester.pumpAndSettle();
      expect(find.text('Alerta atualizado!'), findsOneWidget);
      expect(find.text('🔩'), findsOneWidget);
      ScaffoldMessenger.of(tester.element(find.byType(CamadaBolhasAlertaMapa)))
          .clearSnackBars();
      await tester.pumpAndSettle();

      // Exclusão pelo autor remove a bolha do mapa
      await tester.tap(find.byType(BolhaEmojiAlertaVia));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('btn_excluir_alerta_modal')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('btn_confirmar_exclusao_interacao_via')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Alerta excluído.'), findsOneWidget);
      expect(find.byType(BolhaEmojiAlertaVia), findsNothing);

      // 4. Sem conta autenticada: tocar na bolha do mapa exibe o alerta e botão "Entrar na conta" que redireciona para LoginNode
      await comunidade.repositorioCaderneta.salvarPerfil(
        PerfilEscalador.criarPadrao(),
      );
      semearComunidadeEscaladaNoLeitor(
        comunidade.leitorComunidade,
        picoId: 'serra_do_cipo',
        escaladaUid: uidVia,
        alertasAtivos: [
          AlertaAtivoComunidade(
            uid: 'alertaMapaLogin1',
            categoria: CategoriaAlertaComunidade_Enum.FAUNA,
            detalhe: 'Bloco solto na saída',
            autorIdPublico: 'outroAutor0001',
            autorNomePublico: 'Outro Escalador',
            criadoEm: '2026-11-20T12:00:00Z',
            confirmadoresUids: const ['outroAutor0001'],
          ),
        ],
      );
      await repo.sincronizarEscalada(uidVia, picoId: 'serra_do_cipo');
      final treeCtrl = TreeNavigationController(
        estadoInicial: const ArvoreNavegacao(noAtual: HomeNode()),
      );
      final datasetRepo = DatasetRepository(editorDeCroqui: EditorDeCroqui());
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: TreeNavigationWrapper(
            key: TreeNavigationWrapper.navKey,
            datasetRepo: datasetRepo,
            syncService: SyncService(datasetRepository: datasetRepo),
            treeController: treeCtrl,
            child: Scaffold(
              body: SizedBox(
                width: 400,
                height: 400,
                child: Stack(
                  children: [
                    CamadaBolhasAlertaMapa(
                      viewModel: vm,
                      transformationController: transformController,
                      larguraCanvas: 400,
                      alturaCanvas: 400,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BolhaEmojiAlertaVia));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('btn_entrar_alerta_via')));
      await tester.pumpAndSettle();
      expect(treeCtrl.currentNode, isA<LoginNode>());
    },
  );

  testWidgets(
    'CamadaBolhasAlertaMapa desvia bolha de via vizinha sem roubar clique do vizinho e mantém bolha clicável',
    (tester) async {
      const uidVia1 = 'viaAlertaCol01';
      const uidVia2 = 'viaVizinhaCol2';
      final comunidade = await criarInteracoesViaRealTeste();
      final repo = comunidade.repositorio;
      semearComunidadeEscaladaNoLeitor(
        comunidade.leitorComunidade,
        picoId: 'serra_do_cipo',
        escaladaUid: uidVia1,
        alertasAtivos: [
          AlertaAtivoComunidade(
            uid: 'alertaCol00001',
            categoria: CategoriaAlertaComunidade_Enum.FAUNA,
            autorIdPublico: 'outroAutor0001',
            autorNomePublico: 'Outro Escalador',
            criadoEm: '2026-11-20T12:00:00Z',
            confirmadoresUids: const ['outroAutor0001'],
          ),
        ],
      );
      await repo.sincronizarEscalada(uidVia1, picoId: 'serra_do_cipo');

      final ref1 = Mapa_Referencia(alvoUid: uidVia1, pontosUids: ['p1']);
      final ref2 = Mapa_Referencia(alvoUid: uidVia2, pontosUids: ['p2']);
      final mapa = Mapa(
        caminhoImagemMapa: 'mapas/setor.webp',
        larguraMapa: 400,
        alturaMapa: 400,
        pontosDeInteresse: [
          Mapa_PontoDeInteresse(
            uid: 'p1',
            circulo: BoundingCirculo(x: 200, y: 200, raio: 12),
          ),
          // Vizinha exatamente onde o quadrante NE colocaria a bolha
          Mapa_PontoDeInteresse(
            uid: 'p2',
            circulo: BoundingCirculo(x: 215, y: 178, raio: 12),
          ),
        ],
        referencias: [ref1, ref2],
      );

      final vm = AlertasMapaInterativoViewModel(
        picoId: 'serra_do_cipo',
        mapa: mapa,
        referenciasResolvidas: {
          ref1: ResolvedDataset(
            tipo: TipoEntidadeResolved.escalada,
            escalada: Escalada(
              uid: uidVia1,
              viaEsportiva: ViaEsportiva(nome: 'Via 1'),
            ),
          ),
          ref2: ResolvedDataset(
            tipo: TipoEntidadeResolved.escalada,
            escalada: Escalada(
              uid: uidVia2,
              viaEsportiva: ViaEsportiva(nome: 'Via 2 Vizinha'),
            ),
          ),
        },
        repositorioInteracoes: repo,
      );
      final transformController = TransformationController();
      addTearDown(() {
        transformController.dispose();
        vm.dispose();
      });

      var clicouVizinhoNoMapa = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: Scaffold(
            body: SizedBox(
              width: 400,
              height: 400,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapDown: (detalhes) {
                        if ((detalhes.localPosition - const Offset(215, 178))
                                .distance <
                            14) {
                          clicouVizinhoNoMapa = true;
                        }
                      },
                    ),
                  ),
                  CamadaBolhasAlertaMapa(
                    viewModel: vm,
                    transformationController: transformController,
                    larguraCanvas: 400,
                    alturaCanvas: 400,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final bolhaWidget = tester.widget<BolhaEmojiAlertaVia>(
        find.byType(BolhaEmojiAlertaVia),
      );
      expect(
        bolhaWidget.orientacaoCauda,
        isNot(OrientacaoCaudaBolhaAlerta.inferiorEsquerda),
      );

      final rectBolha = tester.getRect(find.byType(BolhaEmojiAlertaVia));
      expect(
        rectBolha.overlaps(
          Rect.fromCenter(center: const Offset(215, 178), width: 20, height: 20),
        ),
        isFalse,
      );

      // Tocar na via vizinha (215, 178) chega ao mapa sem ser interceptado pela bolha
      await tester.tapAt(const Offset(215, 178));
      await tester.pumpAndSettle();
      expect(clicouVizinhoNoMapa, isTrue);
      expect(find.text('Ainda está lá?'), findsNothing);

      // Tocar na bolha desviada abre o modal normalmente
      await tester.tap(find.byType(BolhaEmojiAlertaVia));
      await tester.pumpAndSettle();
      expect(find.text('Ainda está lá?'), findsOneWidget);
    },
  );
}
