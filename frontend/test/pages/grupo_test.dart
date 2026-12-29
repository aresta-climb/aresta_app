// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:frontend/navigation/arvore_navegacao.dart';
import 'package:frontend/navigation/wrapper_navegacao_arvore.dart';
import 'package:frontend/pages/grupo.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/i18n/generated/strings.g.dart';
import 'package:frontend/widgets/painel_filtros_indice.dart';
import 'package:frontend/widgets/barra_ordenacao_exploracao.dart';
import 'package:frontend/widgets/card_indice_escalada.dart';
import 'package:frontend/services/compartilhamento/servico_compartilhamento.dart';
import 'package:frontend/widgets/compartilhamento/modal_compartilhamento_entidade.dart';
import 'package:frontend/services/gerenciador_filtros_croqui.dart';
import 'package:frontend/utils/filtro_grau_escalada.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import '../fakes/fabrica_servicos_reais_teste.dart';
import '../fakes/servico_compartilhamento_fake.dart';
import '../fakes/telemetria_service_fake.dart';

void main() {
  tearDown(() {
    ServicoCompartilhamento.restaurarPadrao();
  });

  testWidgets('GrupoPage should wrap body in SafeArea', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: GrupoPage(grupo: Grupo()..nome = 'Grupo Teste', cragId: 'crag1'),
      ),
    );

    final scaffoldFinder = find.byType(Scaffold);
    expect(scaffoldFinder, findsOneWidget);
    expect(find.byType(SafeArea), findsWidgets);

    final safeAreas = tester.widgetList<SafeArea>(find.byType(SafeArea));
    expect(safeAreas.any((sa) => sa.bottom == true), isTrue);
  });

  testWidgets('GrupoPage re-resolve imagem de capa no didUpdateWidget durante Hot Reload', (tester) async {
    final grupo1 = Grupo()
      ..nome = 'Grupo 1'
      ..caminhoImagemCapa = 'imagens/capa1.webp';
    final grupo2 = Grupo()
      ..nome = 'Grupo 1'
      ..caminhoImagemCapa = 'imagens/capa2.webp';

    await tester.pumpWidget(
      MaterialApp(
        home: GrupoPage(grupo: grupo1, cragId: 'crag1'),
      ),
    );
    await tester.pump();

    // Re-pump simulando hot reload com novo grupo
    await tester.pumpWidget(
      MaterialApp(
        home: GrupoPage(grupo: grupo2, cragId: 'crag1'),
      ),
    );
    await tester.pump();
  });

  testWidgets('GrupoPage renderiza SliverAppBar expandido de 300px quando caminhoImagemCapa estiver preenchido', (tester) async {
    final grupo = Grupo()
      ..nome = 'Grupo Com Capa'
      ..caminhoImagemCapa = 'imagens/capa_grupo.webp';

    await tester.pumpWidget(
      MaterialApp(
        home: GrupoPage(grupo: grupo, cragId: 'crag1'),
      ),
    );
    await tester.pump();

    final sliverAppBarFinder = find.byType(SliverAppBar);
    expect(sliverAppBarFinder, findsOneWidget);
    final sliverAppBar = tester.widget<SliverAppBar>(sliverAppBarFinder);
    expect(sliverAppBar.expandedHeight, 300.0);
  });

  testWidgets('GrupoPage renderiza SliverAppBar compacto quando não possui caminhoImagemCapa', (tester) async {
    final grupo = Grupo()
      ..nome = 'Grupo Sem Capa';

    await tester.pumpWidget(
      MaterialApp(
        home: GrupoPage(grupo: grupo, cragId: 'crag1'),
      ),
    );
    await tester.pump();

    final sliverAppBarFinder = find.byType(SliverAppBar);
    expect(sliverAppBarFinder, findsOneWidget);
    final sliverAppBar = tester.widget<SliverAppBar>(sliverAppBarFinder);
    expect(sliverAppBar.expandedHeight, isNull);
    expect(find.text('GRUPO SEM CAPA'), findsOneWidget);
  });

  testWidgets('GrupoPage dispara logAlterarOrdenacao ao alternar critérios de ordenação', (tester) async {
    final mockTelemetria = TelemetriaServiceFake();
    TelemetryService.instance = mockTelemetria;

    final grupo = Grupo()
      ..nome = 'Grupo Ordenação'
      ..setores.addAll([
        ArquivoSetor(conteudo: Setor(nome: 'Setor B')),
        ArquivoSetor(conteudo: Setor(nome: 'Setor A')),
      ]);

    await tester.pumpWidget(
      MaterialApp(
        home: GrupoPage(grupo: grupo, cragId: 'crag1'),
      ),
    );
    await tester.pumpAndSettle();

    mockTelemetria.clear();
    await tester.tap(find.text('Filtros e Ordenação'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ALFABÉTICO'));
    await tester.pumpAndSettle();

    expect(mockTelemetria.recordedEvents, contains('alterar_ordenacao'));
    final params = mockTelemetria.recordedParams['alterar_ordenacao']!;
    expect(params['acao'], 'alterar_ordenacao');
    expect(params['origem'], 'grupo');
    expect(params['detalhe'], 'alphaAsc');
  });

  group('GrupoPage - UI Unificada de Exploração', () {
    late Grupo grupo;

    setUp(() {
      GerenciadorFiltrosCroqui.instance.redefinir();

      final viaEsportiva1 = ViaEsportiva()
        ..nome = 'Via Alpha'
        ..dificuldade = GrauVia_GrauVia.BR_6
        ..destaque = true
        ..conquistadores.add('Renato');

      final viaEsportiva2 = ViaEsportiva()
        ..nome = 'Via Beta'
        ..dificuldade = GrauVia_GrauVia.BR_8A
        ..destaque = false
        ..conquistadores.add('Lucas');

      final setor1 = Setor()
        ..nome = 'Setor Sol'
        ..escaladas.addAll([
          Escalada()..viaEsportiva = viaEsportiva1,
          Escalada()..viaEsportiva = viaEsportiva2,
        ]);

      final boulder1 = Boulder()
        ..nome = 'Bloco Raiz'
        ..dificuldade = GrauBoulder_GrauBoulder.V4
        ..destaque = false
        ..conquistadores.add('Bruno');

      final setor2 = Setor()
        ..nome = 'Setor das Pedras'
        ..escaladas.add(Escalada()..boulder = boulder1);

      grupo = Grupo()
        ..nome = 'Complexo Serra'
        ..descricao = 'Descrição detalhada do complexo'
        ..setores.addAll([
          ArquivoSetor(conteudo: setor1),
          ArquivoSetor(conteudo: setor2),
        ]);
    });

    testWidgets('renderiza abas dinâmicas de Setores e modalidades existentes no grupo', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: GrupoPage(grupo: grupo, cragId: 'crag-serra'),
        ),
      );
      await tester.pumpAndSettle();

      // Deve exibir a aba de Setores com contagem total (2 setores)
      expect(find.text('Setores (2)'), findsOneWidget);

      // Deve exibir as abas das modalidades presentes no grupo
      expect(find.text('Esportivas (2)'), findsOneWidget);
      expect(find.text('Boulders (1)'), findsOneWidget);
    });

    testWidgets('renderiza PainelFiltrosIndice com botão Filtros e Ordenação e sem barra de ordenação solta', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: GrupoPage(grupo: grupo, cragId: 'crag-serra'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(PainelFiltrosIndice), findsOneWidget);
      expect(find.text('Filtros e Ordenação'), findsOneWidget);
      expect(find.byType(BarraOrdenacaoExploracao), findsNothing);
    });

    testWidgets('alterna entre aba de Setores e aba de modalidade exibindo escaladas individuais', (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: GrupoPage(grupo: grupo, cragId: 'crag-serra'),
        ),
      );
      await tester.pumpAndSettle();

      // Na aba Setores, exibe os nomes dos setores
      expect(find.text('Setor Sol'), findsOneWidget);
      expect(find.text('Setor das Pedras'), findsOneWidget);

      // Alterna para a aba Esportivas
      await tester.tap(find.text('Esportivas (2)'));
      await tester.pumpAndSettle();

      // Deve exibir os cards de escalada das vias esportivas
      expect(find.text('Via Alpha'), findsOneWidget);
      expect(find.text('Via Beta'), findsOneWidget);
      expect(find.byType(CardIndiceEscalada), findsNWidgets(2));
    });

    testWidgets('preserva e sincroniza filtros globalmente com GerenciadorFiltrosCroqui', (tester) async {
      // Configura filtro prévio no croqui
      GerenciadorFiltrosCroqui.instance.atualizarFiltros(
        'crag-serra',
        const EstadoFiltrosUnificado(apenasClassicas: true),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: GrupoPage(grupo: grupo, cragId: 'crag-serra'),
        ),
      );
      await tester.pumpAndSettle();

      // Como apenas Via Alpha é destaque no Setor Sol, e Setor das Pedras não tem clássicas:
      // O contador de Setores deve ser (1/2) e Esportivas (1/2)
      expect(find.text('Setores (1/2)'), findsOneWidget);
      expect(find.text('Esportivas (1/2)'), findsOneWidget);
      expect(find.text('Setor Sol'), findsOneWidget);
      expect(find.text('Setor das Pedras'), findsNothing);

      // Ao alternar ordenação por GRAU na GrupoPage através de Filtros e Ordenação, sincroniza com GerenciadorFiltrosCroqui
      await tester.tap(find.text('Filtros e Ordenação'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('GRAU'));
      await tester.pumpAndSettle();

      final filtrosGlobais = GerenciadorFiltrosCroqui.instance.obterFiltros('crag-serra');
      expect(filtrosGlobais.tipoOrdenacao, TipoOrdenacaoExploracao.grau);
    });

    testWidgets('modal de filtros na GrupoPage exibe Aplicar (X resultados) reativo para setores e escaladas', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: GrupoPage(grupo: grupo, cragId: 'crag-serra'),
        ),
      );
      await tester.pumpAndSettle();

      // Na aba Setores (2 setores), abre o modal
      await tester.tap(find.text('Filtros e Ordenação'));
      await tester.pumpAndSettle();

      expect(find.text('Aplicar (2 resultados)'), findsOneWidget);

      // Ativa Apenas Clássicas (★), reduzindo para 1 setor
      await tester.ensureVisible(find.text('Apenas Clássicas (★)'));
      await tester.tap(find.text('Apenas Clássicas (★)'));
      await tester.pumpAndSettle();

      expect(find.text('Aplicar (1 resultado)'), findsOneWidget);

      // Fecha pelo botão Aplicar (1 resultado)
      await tester.tap(find.text('Aplicar (1 resultado)'));
      await tester.pumpAndSettle();

      expect(find.text('Setores (1/2)'), findsOneWidget);

      // Muda para aba Esportivas (1/2) e reabre o modal
      await tester.tap(find.text('Esportivas (1/2)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Filtros e Ordenação'));
      await tester.pumpAndSettle();

      expect(find.text('Aplicar (1 resultado)'), findsOneWidget);
    });

    testWidgets('filtrar grau de via na GrupoPage oculta setor de boulders na aba Setores, mantém contador Boulders (1) limpo e lista boulders na aba dedicada', (tester) async {
      GerenciadorFiltrosCroqui.instance.atualizarFiltros(
        'crag-serra',
        const EstadoFiltrosUnificado(
          minGrauPorModalidade: {'Via': 800}, // 7a+
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: GrupoPage(grupo: grupo, cragId: 'crag-serra'),
        ),
      );
      await tester.pumpAndSettle();

      // Na aba Setores: Setor das Pedras (apenas boulder) fica oculto; Setor Sol permanece
      expect(find.text('Setor Sol'), findsOneWidget);
      expect(find.text('Setor das Pedras'), findsNothing);

      // Contadores: Setores (1/2), Esportivas (1/2), e Boulders (1) limpo (sem 1/1)
      expect(find.text('Setores (1/2)'), findsOneWidget);
      expect(find.text('Esportivas (1/2)'), findsOneWidget);
      expect(find.text('Boulders (1)'), findsOneWidget);
      expect(find.text('Boulders (1/1)'), findsNothing);

      // Ao alternar para Boulders (1), lista normalmente o boulder do grupo
      await tester.tap(find.text('Boulders (1)'));
      await tester.pumpAndSettle();

      expect(find.text('Bloco Raiz'), findsOneWidget);
    });
  });

  testWidgets('GrupoPage exibe botão de compartilhamento quando grupo possui uid, abre modal e dispara link ou imagem Stories', (tester) async {
    final fakeServico = ServicoCompartilhamentoFake();
    ServicoCompartilhamento.instancia = fakeServico;

    final grupoComUid = Grupo()
      ..uid = 'uidGrupoShare55'
      ..nome = 'Grupo Sherpa';
    final croqui = Croqui(picos: [Pico(nome: 'Pedra Grande')]);

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: GrupoPage(
          grupo: grupoComUid,
          cragId: 'br_mg_igarape_pedra_grande',
          croqui: croqui,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final botaoShare = find.byIcon(Icons.share_outlined);
    expect(botaoShare, findsOneWidget);

    await tester.tap(botaoShare);
    await tester.pumpAndSettle();

    expect(find.byType(ModalCompartilhamentoEntidade), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(ModalCompartilhamentoEntidade),
        matching: find.textContaining('arestaclimb.com'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('btn_compartilhar_link_rapido')));
    await tester.pumpAndSettle();

    expect(fakeServico.textosCompartilhados, hasLength(1));
    expect(fakeServico.textosCompartilhados.single, contains('Grupo Sherpa'));
    expect(fakeServico.textosCompartilhados.single, contains('Pedra Grande'));
    expect(
      fakeServico.textosCompartilhados.single,
      contains('https://aresta.cc/s/uidGrupoShare55'),
    );

    await tester.tap(botaoShare);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('btn_compartilhar_imagem_stories')));
    await tester.pumpAndSettle();

    expect(fakeServico.imagensCompartilhadas, hasLength(1));
    expect(
      fakeServico.textosCopiadosClipboard,
      equals(['https://aresta.cc/s/uidGrupoShare55']),
    );
  });

  testWidgets('GrupoPage renderiza imagem de capa e gradientes sem erro de argumentos LinearGradient', (tester) async {
    final imagemProvider = MemoryImage(
      Uint8List.fromList(const [
        0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
        0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
        0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
        0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
        0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
        0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
      ]),
    );

    final grupo = Grupo()
      ..nome = 'Grupo Com Capa e Gradiente'
      ..caminhoImagemCapa = 'imagens/capa_grupo.webp';

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: GrupoPage(
          grupo: grupo,
          cragId: 'crag_grupo_test',
          coverProviderFutureOverride: Future.value(imagemProvider),
        ),
      ),
    );

    // Aguarda a resolução do Future da imagem e a renderização completa do layout
    await tester.pumpAndSettle();

    // Confirma que os containers de gradiente foram construídos na árvore dentro do FlexibleSpaceBar
    final containersComGradiente = tester
        .widgetList<Container>(
          find.descendant(
            of: find.byType(FlexibleSpaceBar),
            matching: find.byType(Container),
          ),
        )
        .where(
          (c) =>
              c.decoration is BoxDecoration &&
              (c.decoration as BoxDecoration).gradient is LinearGradient,
        )
        .toList();

    expect(containersComGradiente.length, greaterThanOrEqualTo(2));
    for (final container in containersComGradiente) {
      final gradiente =
          (container.decoration as BoxDecoration).gradient as LinearGradient;
      expect(
        gradiente.colors.length,
        equals(gradiente.stops?.length),
        reason:
            'LinearGradient exige que colors e stops tenham rigorosamente o mesmo tamanho para evitar crashes',
      );
    }
  });

  testWidgets(
    'GrupoPage com capa não produz NaN no cabeçalho colapsável quando padding superior iguala ou excede expandedHeight',
    (WidgetTester tester) async {
      final grupo = Grupo()
        ..nome = 'Grupo Topo Alto'
        ..caminhoImagemCapa = 'imagens/capa_grupo.webp';

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 640),
              padding: EdgeInsets.only(top: 300.0 - kToolbarHeight),
            ),
            child: GrupoPage(
              grupo: grupo,
              cragId: 'crag_grupo_safe',
              coverProviderFutureOverride: Future<ImageProvider?>.value(null),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text('GRUPO TOPO ALTO'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('GRUPO TOPO ALTO')).dx.isFinite,
        isTrue,
      );
    },
  );

  testWidgets(
    'GrupoPage cobre mapas válidos, ordenação decrescente de setores, didUpdateWidget de croqui e abertura de via (callback e AppNav.toVia)',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final bundle = (await tester.runAsync(
        () => criarSyncEDatasetReaisTeste(
          prefixoDir: 'grupo_test_',
          registrarComoInstanciaGlobal: false,
        ),
      ))!;
      addTearDown(bundle.limpar);
      final repo = bundle.datasetRepo;
      final sync = bundle.syncService;

      final via = Escalada(
        uid: 'uid_via_g1',
        viaEsportiva: ViaEsportiva(
          nome: 'Via Grupo 1',
          dificuldade: GrauVia_GrauVia.BR_6,
        ),
      );
      final setorA = Setor(uid: 's_a', nome: 'Setor A', escaladas: [via]);
      final setorB = Setor(uid: 's_b', nome: 'Setor B', escaladas: [via]);
      final grupoCompleto = Grupo(
        uid: 'g_comp',
        nome: 'Grupo Completo',
        mapas: [
          Mapa(
            caminhoImagemMapa: 'mapas/g.webp',
            larguraMapa: 800,
            alturaMapa: 600,
          ),
        ],
        setores: [
          ArquivoSetor(conteudo: setorA),
          ArquivoSetor(conteudo: setorB),
        ],
      );

      GerenciadorFiltrosCroqui.instance.atualizarFiltros(
        'crag_g_full',
        const EstadoFiltrosUnificado(
          tipoOrdenacao: TipoOrdenacaoExploracao.padrao,
          direcaoCrescente: false,
        ),
      );
      addTearDown(
        () => GerenciadorFiltrosCroqui.instance.atualizarFiltros(
          'crag_g_full',
          const EstadoFiltrosUnificado(),
        ),
      );

      String? viaTocada;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: GrupoPage(
            grupo: grupoCompleto,
            cragId: 'crag_g_full',
            croqui: Croqui(id: 'crag_g_full'),
            onViaTap: (item) => viaTocada = item.nome,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // didUpdateWidget trocando apenas croqui
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: GrupoPage(
            grupo: grupoCompleto,
            cragId: 'crag_g_full',
            croqui: Croqui(id: 'crag_g_full_v2'),
            onViaTap: (item) => viaTocada = item.nome,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.text('Esportivas (2)'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byType(CardIndiceEscalada).first);
      await tester.pump();
      expect(viaTocada, equals('Via Grupo 1'));

      // Sem onViaTap: navega para ViaNode via AppNav.toVia
      final pico = Pico(
        nome: 'Pico Grupo',
        setoresOuGrupos: [
          SetorOuGrupo(grupo: ArquivoGrupo(conteudo: grupoCompleto)),
        ],
      );
      final croqui = Croqui(id: 'crag_g_nav', picos: [pico]);
      repo.gerenciadorSessaoOnline.registrarCroquiOnline('crag_g_nav', croqui);
      final ctrl = TreeNavigationController();
      ctrl.navigateTo(
        GrupoNode(
          grupoNome: 'Grupo Completo',
          cragId: 'crag_g_nav',
          parent: PicoNode(cragId: 'crag_g_nav', parent: HomeNode()),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: TreeNavigationWrapper(
            key: TreeNavigationWrapper.navKey,
            datasetRepo: repo,
            syncService: sync,
            treeController: ctrl,
            child: GrupoPage(
              grupo: grupoCompleto,
              cragId: 'crag_g_nav',
              croqui: croqui,
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Esportivas (2)'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byType(CardIndiceEscalada).first);
      await tester.pump();
      expect(ctrl.currentNode, isA<ViaNode>());
    },
  );

  testWidgets(
    'GrupoPage inclui modalidade Outras, ordena setores por mediana de grau com desempate alfabético e exibe estado vazio na aba de modalidade filtrada',
    (tester) async {
      final grupoVariado = Grupo()
        ..nome = 'Grupo Ordenação Grau'
        ..setores.addAll([
          ArquivoSetor()
            ..conteudo = (Setor()
              ..nome = 'Setor Beta'
              ..escaladas.addAll([
                Escalada()
                  ..viaEsportiva = (ViaEsportiva()
                    ..nome = 'Via Dura'
                    ..dificuldade = GrauVia_GrauVia.BR_8A),
                Escalada(), // sem modalidade -> 'Outras'
              ])),
          ArquivoSetor()
            ..conteudo = (Setor()
              ..nome = 'Setor Alfa'
              ..escaladas.add(
                Escalada()
                  ..viaEsportiva = (ViaEsportiva()
                    ..nome = 'Via Igual'
                    ..dificuldade = GrauVia_GrauVia.BR_8A),
              )),
          ArquivoSetor()
            ..conteudo = (Setor()
              ..nome = 'Setor Fácil'
              ..escaladas.add(
                Escalada()
                  ..viaEsportiva = (ViaEsportiva()
                    ..nome = 'Via Leve'
                    ..dificuldade = GrauVia_GrauVia.BR_5),
              )),
        ]);

      GerenciadorFiltrosCroqui.instance.atualizarFiltros(
        'crag_grupo_grau',
        const EstadoFiltrosUnificado(
          tipoOrdenacao: TipoOrdenacaoExploracao.grau,
          direcaoCrescente: true,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: GrupoPage(grupo: grupoVariado, cragId: 'crag_grupo_grau'),
        ),
      );
      await tester.pumpAndSettle();

      // Ordem crescente por grau com desempate alfabético: Setor Fácil -> Setor Alfa -> Setor Beta
      final yFacil = tester.getTopLeft(find.text('Setor Fácil')).dy;
      final yAlfa = tester.getTopLeft(find.text('Setor Alfa')).dy;
      final yBeta = tester.getTopLeft(find.text('Setor Beta')).dy;
      expect(yFacil, lessThan(yAlfa));
      expect(yAlfa, lessThan(yBeta));

      // Ordem decrescente por grau
      GerenciadorFiltrosCroqui.instance.atualizarFiltros(
        'crag_grupo_grau',
        const EstadoFiltrosUnificado(
          tipoOrdenacao: TipoOrdenacaoExploracao.grau,
          direcaoCrescente: false,
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text('Setor Alfa')).dy,
        lessThan(tester.getTopLeft(find.text('Setor Fácil')).dy),
      );

      // Filtra por conquistador inexistente e alterna para aba Esportivas para exibir estado vazio
      GerenciadorFiltrosCroqui.instance.atualizarFiltros(
        'crag_grupo_grau',
        const EstadoFiltrosUnificado(conquistadores: {'Conquistador Inexistente'}),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Esportivas'));
      await tester.pumpAndSettle();

      expect(
        find.text(t.pico.setorNenhumaEscaladaFiltrosAtuais),
        findsOneWidget,
      );
    },
  );
}



