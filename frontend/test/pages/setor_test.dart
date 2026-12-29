// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:frontend/main.dart';
import 'package:frontend/navigation/arvore_navegacao.dart';
import 'package:frontend/pages/setor.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/aresta_api/proto/generated/indice.pb.dart';
import 'package:frontend/services/compartilhamento/servico_compartilhamento.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/widgets/card_indice_escalada.dart';
import 'package:frontend/widgets/compartilhamento/modal_compartilhamento_entidade.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/gerenciador_filtros_croqui.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/utils/filtro_grau_escalada.dart';
import 'package:frontend/widgets/painel_filtros_indice.dart';
import '../fakes/servico_compartilhamento_fake.dart';

void main() {
  setUp(() {
    if (DatasetRepository.instance == null) {
      DatasetRepository(editorDeCroqui: EditorDeCroqui());
    }
  });

  tearDown(() {
    ServicoCompartilhamento.restaurarPadrao();
  });

  testWidgets('SetorPage should wrap body in SafeArea', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SetorPage(setor: Setor()..nome = 'Setor Teste', cragId: 'crag1'),
      ),
    );

    final scaffoldFinder = find.byType(Scaffold);
    expect(scaffoldFinder, findsOneWidget);

    expect(find.byType(SafeArea), findsWidgets);
    final safeAreas = tester.widgetList<SafeArea>(find.byType(SafeArea));
    expect(safeAreas.any((sa) => sa.bottom == true), isTrue);
  });

  testWidgets('SetorPage should handle scrollToEscalada gracefully without crashing', (tester) async {
    final via1 = Escalada(viaEsportiva: ViaEsportiva(nome: 'Via 1'));
    final via2 = Escalada(viaEsportiva: ViaEsportiva(nome: 'Via 2'));
    final setor = Setor()
      ..nome = 'Setor Teste'
      ..escaladas.addAll([via1, via2]);

    await tester.pumpWidget(
      MaterialApp(
        home: SetorPage(
          setor: setor,
          cragId: 'crag1',
          scrollToEscalada: via2,
        ),
      ),
    );

    // Avança o timer de 400ms do delay do scroll e processa o post-frame callback
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(find.text('Via 2'), findsOneWidget);

    // Atualiza o widget com outra via para exercitar o didUpdateWidget
    await tester.pumpWidget(
      MaterialApp(
        home: SetorPage(
          setor: setor,
          cragId: 'crag1',
          scrollToEscalada: via1,
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(find.text('Via 1'), findsOneWidget);
  });

  testWidgets('SetorPage re-resolve imagem de capa no didUpdateWidget durante Hot Reload', (tester) async {
    final setor1 = Setor()
      ..nome = 'Setor 1'
      ..caminhoImagemCapa = 'imagens/capa1.webp';
    final setor2 = Setor()
      ..nome = 'Setor 1'
      ..caminhoImagemCapa = 'imagens/capa2.webp';

    await tester.pumpWidget(
      MaterialApp(
        home: SetorPage(setor: setor1, cragId: 'crag1'),
      ),
    );
    await tester.pump();

    // Re-pump simulando hot reload com novo setor
    await tester.pumpWidget(
      MaterialApp(
        home: SetorPage(setor: setor2, cragId: 'crag1'),
      ),
    );
    await tester.pump();
  });

  testWidgets('SetorPage renderiza SliverAppBar expandido de 300px quando caminhoImagemCapa estiver preenchido', (tester) async {
    final setor = Setor()
      ..nome = 'Setor Com Capa'
      ..caminhoImagemCapa = 'imagens/capa.webp';

    await tester.pumpWidget(
      MaterialApp(
        home: SetorPage(setor: setor, cragId: 'crag1'),
      ),
    );
    await tester.pump();

    final sliverAppBarFinder = find.byType(SliverAppBar);
    expect(sliverAppBarFinder, findsOneWidget);
    final sliverAppBar = tester.widget<SliverAppBar>(sliverAppBarFinder);
    expect(sliverAppBar.expandedHeight, 300.0);
  });

  testWidgets('SetorPage renderiza SliverAppBar compacto quando não possui caminhoImagemCapa', (tester) async {
    final setor = Setor()
      ..nome = 'Setor Sem Capa';

    await tester.pumpWidget(
      MaterialApp(
        home: SetorPage(setor: setor, cragId: 'crag1'),
      ),
    );
    await tester.pump();

    final sliverAppBarFinder = find.byType(SliverAppBar);
    expect(sliverAppBarFinder, findsOneWidget);
    final sliverAppBar = tester.widget<SliverAppBar>(sliverAppBarFinder);
    expect(sliverAppBar.expandedHeight, isNull);
    expect(find.text('SETOR SEM CAPA'), findsOneWidget);
  });

  testWidgets('SetorPage exibe descrição sem o cabeçalho "Descrição"', (tester) async {
    final setor = Setor()
      ..nome = 'Setor Cachoeira'
      ..descricao = 'Acesso fácil pela trilha principal.';

    await tester.pumpWidget(
      MaterialApp(
        theme: construirTemaEscuro(),
        home: SetorPage(setor: setor, cragId: 'crag1'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Descrição'), findsNothing);
    expect(find.text('Acesso fácil pela trilha principal.'), findsOneWidget);
  });

  testWidgets('SetorPage com múltiplas modalidades exibe abas ordenadas por volume decrescente sem aba Todas', (tester) async {
    final via1 = Escalada(viaEsportiva: ViaEsportiva(nome: 'Esportiva 1', dificuldade: GrauVia_GrauVia.BR_6));
    final via2 = Escalada(viaEsportiva: ViaEsportiva(nome: 'Esportiva 2', dificuldade: GrauVia_GrauVia.BR_7A));
    final via3 = Escalada(viaEsportiva: ViaEsportiva(nome: 'Esportiva 3', dificuldade: GrauVia_GrauVia.BR_7B));
    final boulder = Escalada(boulder: Boulder(nome: 'Boulder Único', dificuldade: GrauBoulder_GrauBoulder.V4));

    final setor = Setor()
      ..nome = 'Setor Misto'
      ..escaladas.addAll([boulder, via1, via2, via3]);

    await tester.pumpWidget(
      MaterialApp(
        theme: construirTemaEscuro(),
        home: SetorPage(setor: setor, cragId: 'crag-misto'),
      ),
    );
    await tester.pumpAndSettle();

    // Deve exibir TabBar com abas Esportivas (3) e Boulders (1), nessa ordem (volume decrescente)
    expect(find.byType(TabBar), findsOneWidget);
    expect(find.text('Esportivas (3)'), findsOneWidget);
    expect(find.text('Boulders (1)'), findsOneWidget);
    expect(find.text('Todas'), findsNothing);

    // Na aba inicial (Esportivas), exibe as vias esportivas e não o boulder
    expect(find.text('Esportiva 1'), findsOneWidget);
    expect(find.text('Esportiva 2'), findsOneWidget);
    expect(find.text('Esportiva 3'), findsOneWidget);
    expect(find.text('Boulder Único'), findsNothing);

    // Alterna para Boulders
    await tester.tap(find.text('Boulders (1)'));
    await tester.pumpAndSettle();

    expect(find.text('Boulder Único'), findsOneWidget);
    expect(find.text('Esportiva 1'), findsNothing);
  });

  testWidgets('SetorPage com modalidade única oculta a barra de abas e exibe vias diretamente', (tester) async {
    final via1 = Escalada(viaEsportiva: ViaEsportiva(nome: 'Via Só Esportiva 1'));
    final via2 = Escalada(viaEsportiva: ViaEsportiva(nome: 'Via Só Esportiva 2'));

    final setor = Setor()
      ..nome = 'Falésia Monomodal'
      ..escaladas.addAll([via1, via2]);

    await tester.pumpWidget(
      MaterialApp(
        theme: construirTemaEscuro(),
        home: SetorPage(setor: setor, cragId: 'crag-mono'),
      ),
    );
    await tester.pumpAndSettle();

    // Sem barra de abas
    expect(find.byType(TabBar), findsNothing);
    expect(find.text('Via Só Esportiva 1'), findsOneWidget);
    expect(find.text('Via Só Esportiva 2'), findsOneWidget);
  });

  testWidgets('SetorPage herda e reflete filtros reativos do GerenciadorFiltrosCroqui', (tester) async {
    final via1 = Escalada(
      viaEsportiva: ViaEsportiva(
        nome: 'Via Fácil',
        dificuldade: GrauVia_GrauVia.BR_5,
        destaque: false,
      ),
    );
    final via2 = Escalada(
      viaEsportiva: ViaEsportiva(
        nome: 'Via Clássica Difícil',
        dificuldade: GrauVia_GrauVia.BR_8A,
        destaque: true,
      ),
    );

    final setor = Setor()
      ..nome = 'Setor Filtravel'
      ..escaladas.addAll([via1, via2]);

    final cragId = 'crag-filtros';
    GerenciadorFiltrosCroqui.instance.atualizarFiltros(
      cragId,
      EstadoFiltrosUnificado(),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: construirTemaEscuro(),
        home: SetorPage(setor: setor, cragId: cragId),
      ),
    );
    await tester.pumpAndSettle();

    // Ambas aparecem inicialmente
    expect(find.text('Via Fácil'), findsOneWidget);
    expect(find.text('Via Clássica Difícil'), findsOneWidget);
    expect(find.byType(PainelFiltrosIndice), findsOneWidget);

    // Aplica filtro global de apenas clássicas
    GerenciadorFiltrosCroqui.instance.atualizarFiltros(
      cragId,
      EstadoFiltrosUnificado(apenasClassicas: true),
    );
    await tester.pumpAndSettle();

    // Apenas a clássica permanece visível
    expect(find.text('Via Fácil'), findsNothing);
    expect(find.text('Via Clássica Difícil'), findsOneWidget);
    expect(find.textContaining('Clássicas'), findsWidgets);
  });

  testWidgets('SetorPage seleciona automaticamente a aba correspondente quando scrollToEscalada for modalidade secundária', (tester) async {
    final via1 = Escalada(viaEsportiva: ViaEsportiva(nome: 'Esportiva 1'));
    final via2 = Escalada(viaEsportiva: ViaEsportiva(nome: 'Esportiva 2'));
    final boulder = Escalada(boulder: Boulder(nome: 'Boulder Alvo'));

    final setor = Setor()
      ..nome = 'Setor com Alvo'
      ..escaladas.addAll([via1, via2, boulder]);

    await tester.pumpWidget(
      MaterialApp(
        theme: construirTemaEscuro(),
        home: SetorPage(
          setor: setor,
          cragId: 'crag-alvo',
          scrollToEscalada: boulder,
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    // A aba Boulders deve estar selecionada automaticamente
    expect(find.text('Boulder Alvo'), findsOneWidget);
  });

  testWidgets('SetorPage exibe botão de compartilhamento quando setor possui uid, abre modal e usa nome do croqui em vez do slug', (tester) async {
    final fakeServico = ServicoCompartilhamentoFake();
    ServicoCompartilhamento.instancia = fakeServico;
    DatasetRepository.instance?.indiceData.value = Indice(
      croquis: [
        ResumoCroqui(
          id: 'br_mg_igarape_pedra_grande',
          nome: 'Pedra Grande',
        ),
      ],
    );

    final setor = Setor()
      ..uid = 'uidSetorShare99'
      ..nome = 'Setor Estacionamento';
    final grupo = Grupo()..nome = 'Grupo Principal';

    await tester.pumpWidget(
      MaterialApp(
        theme: construirTemaEscuro(),
        home: SetorPage(
          setor: setor,
          grupoContext: grupo,
          cragId: 'br_mg_igarape_pedra_grande',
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
        matching: find.textContaining('@arestaclimb'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('btn_compartilhar_link_rapido')));
    await tester.pumpAndSettle();

    expect(fakeServico.textosCompartilhados, hasLength(1));
    expect(
      fakeServico.textosCompartilhados.single,
      contains('Confira o Setor Estacionamento, em Pedra Grande, no Aresta:'),
    );
    expect(
      fakeServico.textosCompartilhados.single,
      isNot(contains('br_mg_igarape_pedra_grande')),
    );
    expect(
      fakeServico.textosCompartilhados.single,
      contains('https://aresta.cc/s/uidSetorShare99'),
    );

    await tester.tap(botaoShare);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('btn_compartilhar_imagem_stories')));
    await tester.pumpAndSettle();

    expect(fakeServico.imagensCompartilhadas, hasLength(1));
  });

  testWidgets('SetorPage renderiza imagem de capa e gradientes sem erro de argumentos LinearGradient', (tester) async {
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

    final setor = Setor()
      ..nome = 'Setor Com Capa e Gradiente'
      ..caminhoImagemCapa = 'imagens/capa.webp';

    await tester.pumpWidget(
      MaterialApp(
        theme: construirTemaEscuro(),
        home: SetorPage(
          setor: setor,
          cragId: 'crag_capa_test',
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

  testWidgets('SetorPage exibe Aplicar (X resultados) reativo no modal de filtros e fecha mantendo filtros', (tester) async {
    GerenciadorFiltrosCroqui.instance.redefinir();
    final via1 = Escalada()
      ..viaEsportiva = (ViaEsportiva()
        ..nome = 'Via Clássica'
        ..dificuldade = GrauVia_GrauVia.BR_6
        ..destaque = true);
    final via2 = Escalada()
      ..viaEsportiva = (ViaEsportiva()
        ..nome = 'Via Normal'
        ..dificuldade = GrauVia_GrauVia.BR_7A
        ..destaque = false);

    final setor = Setor()
      ..nome = 'Setor Principal'
      ..escaladas.addAll([via1, via2]);

    await tester.pumpWidget(
      MaterialApp(
        theme: construirTemaEscuro(),
        home: SetorPage(
          setor: setor,
          cragId: 'crag-setor-aplicar',
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Filtros e Ordenação'));
    await tester.pumpAndSettle();

    expect(find.text('Aplicar (2 resultados)'), findsOneWidget);

    await tester.ensureVisible(find.text('Apenas Clássicas (★)'));
    await tester.tap(find.text('Apenas Clássicas (★)'));
    await tester.pumpAndSettle();

    expect(find.text('Aplicar (1 resultado)'), findsOneWidget);

    await tester.tap(find.text('Aplicar (1 resultado)'));
    await tester.pumpAndSettle();

    expect(find.text('Via Clássica'), findsOneWidget);
    expect(find.text('Via Normal'), findsNothing);
  });

  testWidgets('SetorPage com múltiplas modalidades isola filtro de grau de Via mantendo contador Boulders (total) limpo e listando todos os boulders', (tester) async {
    final cragId = 'crag-setor-isolamento';
    GerenciadorFiltrosCroqui.instance.atualizarFiltros(
      cragId,
      const EstadoFiltrosUnificado(
        minGrauPorModalidade: {'Via': 810}, // 7a+
      ),
    );

    final via1 = Escalada(
      viaEsportiva: ViaEsportiva(
        nome: 'Esportiva 6º',
        dificuldade: GrauVia_GrauVia.BR_6,
      ),
    );
    final via2 = Escalada(
      viaEsportiva: ViaEsportiva(
        nome: 'Esportiva 7a',
        dificuldade: GrauVia_GrauVia.BR_7A,
      ),
    );
    final via3 = Escalada(
      viaEsportiva: ViaEsportiva(
        nome: 'Esportiva 7b',
        dificuldade: GrauVia_GrauVia.BR_7B,
      ),
    );
    final boulder = Escalada(
      boulder: Boulder(
        nome: 'Boulder V4',
        dificuldade: GrauBoulder_GrauBoulder.V4,
      ),
    );

    final setor = Setor()
      ..nome = 'Setor Misto Isolado'
      ..escaladas.addAll([via1, via2, via3, boulder]);

    await tester.pumpWidget(
      MaterialApp(
        theme: construirTemaEscuro(),
        home: SetorPage(setor: setor, cragId: cragId),
      ),
    );
    await tester.pumpAndSettle();

    // Aba Esportivas exibe contador filtrado (2/3), enquanto Boulders exibe contador limpo (1)
    expect(find.text('Esportivas (2/3)'), findsOneWidget);
    expect(find.text('Boulders (1)'), findsOneWidget);
    expect(find.text('Boulders (1/1)'), findsNothing);

    // Na aba Esportivas, apenas 7a e 7b aparecem
    expect(find.text('Esportiva 6º'), findsNothing);
    expect(find.text('Esportiva 7a'), findsOneWidget);
    expect(find.text('Esportiva 7b'), findsOneWidget);

    // Ao tocar na aba Boulders (1), exibe o boulder sem interferência do filtro de Via
    await tester.tap(find.text('Boulders (1)'));
    await tester.pumpAndSettle();

    expect(find.text('Boulder V4'), findsOneWidget);
  });

  testWidgets(
    'SetorPage com capa não produz NaN no cabeçalho colapsável quando padding superior iguala ou excede expandedHeight',
    (WidgetTester tester) async {
      final setor = Setor()
        ..nome = 'Setor Topo Alto'
        ..caminhoImagemCapa = 'imagens/capa_setor.webp';

      await tester.pumpWidget(
        MaterialApp(
          theme: construirTemaEscuro(),
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 640),
              padding: EdgeInsets.only(top: 300.0 - kToolbarHeight),
            ),
            child: SetorPage(
              setor: setor,
              cragId: 'crag_setor_safe',
              coverProviderFutureOverride: Future<ImageProvider?>.value(null),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text('SETOR TOPO ALTO'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('SETOR TOPO ALTO')).dx.isFinite,
        isTrue,
      );
    },
  );

  testWidgets(
    'SetorPage atualiza croqui em didUpdateWidget e navega para ViaNode via AppNav.toVia ao tocar em uma escalada',
    (tester) async {
      final repo = DatasetRepository.instance!;
      final sync = SyncService(
        datasetRepository: repo,
        registrarComoInstanciaGlobal: false,
      );
      final via = Escalada(
        uid: 'uid_via_s1',
        viaEsportiva: ViaEsportiva(
          nome: 'Via Setor 1',
          dificuldade: GrauVia_GrauVia.BR_6,
        ),
      );
      final setor = Setor(uid: 's_1', nome: 'Setor 1', escaladas: [via]);

      await tester.pumpWidget(
        MaterialApp(
          theme: construirTemaEscuro(),
          home: SetorPage(
            setor: setor,
            cragId: 'crag_s_nav',
            croqui: Croqui(id: 'crag_s_nav_v1'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.pumpWidget(
        MaterialApp(
          theme: construirTemaEscuro(),
          home: SetorPage(
            setor: setor,
            cragId: 'crag_s_nav',
            croqui: Croqui(id: 'crag_s_nav_v2'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final pico = Pico(
        nome: 'Pico Setor',
        setoresOuGrupos: [SetorOuGrupo(setor: ArquivoSetor(conteudo: setor))],
      );
      final croqui = Croqui(id: 'crag_s_nav', picos: [pico]);
      repo.gerenciadorSessaoOnline.registrarCroquiOnline('crag_s_nav', croqui);
      final ctrl = TreeNavigationController();
      ctrl.navigateTo(
        SetorNode(
          setorNome: 'Setor 1',
          cragId: 'crag_s_nav',
          parent: PicoNode(cragId: 'crag_s_nav', parent: HomeNode()),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: construirTemaEscuro(),
          home: TreeNavigationWrapper(
            key: TreeNavigationWrapper.navKey,
            datasetRepo: repo,
            syncService: sync,
            treeController: ctrl,
            child: SetorPage(
              setor: setor,
              cragId: 'crag_s_nav',
              croqui: croqui,
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byType(CardIndiceEscalada).first);
      await tester.pump();
      expect(ctrl.currentNode, isA<ViaNode>());

      // Empate de contagem entre duas modalidades (1 Boulder vs 1 Esportiva) desempata alfabeticamente
      final setorEmpate = Setor(
        nome: 'Setor Empate',
        escaladas: [
          Escalada(viaEsportiva: ViaEsportiva(nome: 'Via 1')),
          Escalada(boulder: Boulder(nome: 'Boulder 1')),
        ],
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: SetorPage(setor: setorEmpate, cragId: 'crag_empate'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Boulders (1)'), findsOneWidget);
      expect(find.text('Esportivas (1)'), findsOneWidget);
    },
  );
}

