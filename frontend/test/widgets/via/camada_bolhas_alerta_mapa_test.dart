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
      // mantendo dimensão compacta (~1/3 do tamanho legado).
      final retanguloBolha = tester.getRect(find.byType(BolhaEmojiAlertaVia));
      expect(retanguloBolha.width, lessThanOrEqualTo(16.0));
      expect(retanguloBolha.height, lessThanOrEqualTo(16.0));
      final pontaCaudaX = retanguloBolha.left + retanguloBolha.width * 0.24;
      final pontaCaudaY = retanguloBolha.bottom;
      expect(pontaCaudaX, closeTo(205.0, 2.0));
      expect(pontaCaudaY, closeTo(190.0, 2.0));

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
}
