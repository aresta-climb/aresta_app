// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/main.dart';
import 'package:frontend/navigation/arvore_navegacao.dart';
import 'package:frontend/pages/pico_subpages/explorar_local_page.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/view/view_models/subpaginas_pico_view_model.dart';
import '../../fakes/telemetria_service_fake.dart';

void main() {
  late TelemetriaServiceFake mockTelemetria;

  setUp(() {
    mockTelemetria = TelemetriaServiceFake();
    TelemetryService.instance = mockTelemetria;
  });

  Widget criarWidgetTeste({
    required Pico pico,
    required String cragId,
    required Croqui croqui,
    Future<void> Function(String url, String nomeServico, {required String origem})? aoAbrirLinkExterno,
    TreeNavigationController? treeController,
  }) {
    final page = ExplorarLocalPage(
      pico: pico,
      cragId: cragId,
      croqui: croqui,
      aoAbrirLinkExterno: aoAbrirLinkExterno,
    );
    if (treeController != null) {
      final repo = DatasetRepository(editorDeCroqui: EditorDeCroqui());
      final sync = SyncService(datasetRepository: repo);
      return MaterialApp(
        theme: ThemeData(extensions: const [AppColors.dark]),
        home: TreeNavigationWrapper(
          datasetRepo: repo,
          syncService: sync,
          treeController: treeController,
          child: page,
        ),
      );
    }
    return MaterialApp(
      theme: ThemeData(extensions: const [AppColors.dark]),
      home: page,
    );
  }

  group('ExplorarLocalPage - Capa, Google Maps primeiro e ordem declarada no Protobuf', () {
    testWidgets(
      'exibe card Abrir no Google Maps priorizando urlGoogleMaps quando preenchida',
      (tester) async {
        String? urlAberta;
        final pico = Pico()
          ..nome = 'Pedra da Tartaruga'
          ..urlGoogleMaps = 'https://maps.app.goo.gl/exemploTartaruga'
          ..localizacao = (Coordenada()
            ..latitude = -198960870
            ..longitude = -436547850);

        await tester.pumpWidget(
          criarWidgetTeste(
            pico: pico,
            cragId: 'tartaruga',
            croqui: Croqui(),
            aoAbrirLinkExterno: (url, nome, {required origem}) async {
              urlAberta = url;
            },
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Abrir no Google Maps'), findsOneWidget);
        expect(
          find.text('Ver localização e traçar rota até o pico.'),
          findsOneWidget,
        );

        await tester.tap(find.text('Abrir no Google Maps'));
        await tester.pumpAndSettle();

        expect(urlAberta, equals('https://maps.app.goo.gl/exemploTartaruga'));
      },
    );

    testWidgets(
      'exibe card Abrir no Google Maps usando coordenadas como fallback',
      (tester) async {
        String? urlAberta;
        final pico = Pico()
          ..nome = 'Pedra Filha'
          ..localizacao = (Coordenada()
            ..latitude = -198960870
            ..longitude = -436547850);

        await tester.pumpWidget(
          criarWidgetTeste(
            pico: pico,
            cragId: 'pedra_filha',
            croqui: Croqui(),
            aoAbrirLinkExterno: (url, nome, {required origem}) async {
              urlAberta = url;
            },
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Abrir no Google Maps'), findsOneWidget);

        await tester.tap(find.text('Abrir no Google Maps'));
        await tester.pumpAndSettle();

        expect(
          urlAberta,
          equals('https://www.google.com/maps/search/?api=1&query=-19.896087,-43.654785'),
        );
      },
    );

    testWidgets(
      'não exibe card Abrir no Google Maps quando urlGoogleMaps e coordenadas estão ausentes ou zeradas',
      (tester) async {
        final pico = Pico()..nome = 'Pico Sem Localização';

        await tester.pumpWidget(
          criarWidgetTeste(
            pico: pico,
            cragId: 'sem_loc',
            croqui: Croqui(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Abrir no Google Maps'), findsNothing);
      },
    );

    testWidgets(
      'renderiza capa inline no topo, Google Maps em primeiro lugar e cada página de paginas.explorar como card individual na ordem do Protobuf',
      (tester) async {
        final pico = Pico()
          ..nome = 'Pedra Bela'
          ..descricao = 'Descrição estruturada do pico.'
          ..urlGoogleMaps = 'https://maps.app.goo.gl/pedraBela';

        final croqui = Croqui(
          paginas: PaginasCroqui(
            explorar: SecaoPaginas(
              conteudo: ArquivoMarkdown(conteudo: 'Bem-vindo à Pedra Bela'),
              subpaginas: [
                PaginaTexto(
                  uid: 'exp1',
                  titulo: 'Como chegar',
                  subtitulo: 'Acesso principal',
                  conteudo: ArquivoMarkdown(conteudo: 'Siga pela estrada principal.'),
                ),
                PaginaTexto(
                  uid: 'exp2',
                  titulo: 'Como chegar (Trilha Alternativa)',
                  conteudo: ArquivoMarkdown(conteudo: 'Trilha pela mata.'),
                ),
                PaginaTexto(
                  uid: 'exp3',
                  titulo: 'História do Local',
                  conteudo: ArquivoMarkdown(conteudo: 'Primeiras conquistas em 1990.'),
                ),
              ],
            ),
          ),
        );

        final tree = TreeNavigationController(
          estadoInicial: ArvoreNavegacao(
            noAtual: const ExplorarLocalNode(
              cragId: 'pedra_bela',
              parent: PicoNode(cragId: 'pedra_bela', parent: HomeNode()),
            ),
          ),
        );

        await tester.pumpWidget(
          criarWidgetTeste(
            pico: pico,
            cragId: 'pedra_bela',
            croqui: croqui,
            treeController: tree,
          ),
        );
        await tester.pumpAndSettle();

        final posCapa = tester.getTopLeft(find.text('Bem-vindo à Pedra Bela')).dy;
        final posGoogleMaps = tester.getTopLeft(find.text('Abrir no Google Maps')).dy;
        final posExp1 = tester.getTopLeft(find.text('Como chegar')).dy;
        final posExp2 = tester
            .getTopLeft(find.text('Como chegar (Trilha Alternativa)'))
            .dy;
        final posExp3 = tester.getTopLeft(find.text('História do Local')).dy;
        final posDescricao = tester.getTopLeft(find.text('Sobre o local')).dy;

        expect(posCapa, lessThan(posGoogleMaps));
        expect(posGoogleMaps, lessThan(posExp1));
        expect(posExp1, lessThan(posExp2));
        expect(posExp2, lessThan(posExp3));
        expect(posExp3, lessThan(posDescricao));
        expect(find.text('Acesso principal'), findsOneWidget);

        // Tocar na segunda página de "Como chegar" abre TextNode único (sem carrossel lateral)
        await tester.tap(find.text('Como chegar (Trilha Alternativa)'));
        await tester.pumpAndSettle();

        expect(tree.currentNode, isA<TextNode>());
        final textNode = tree.currentNode as TextNode;
        expect(textNode.title, equals('Como chegar (Trilha Alternativa)'));
        expect(textNode.content, equals('Trilha pela mata.'));

        // Tocar no card estruturado "Sobre o local" abre TextNode com pico.descricao
        tree.goBack();
        await tester.pumpAndSettle();
        await tester.tap(find.text('Sobre o local'));
        await tester.pumpAndSettle();

        expect(tree.currentNode, isA<TextNode>());
        final sobreNode = tree.currentNode as TextNode;
        expect(sobreNode.title, equals('Sobre o local'));
        expect(sobreNode.content, equals('Descrição estruturada do pico.'));
      },
    );

    testWidgets(
      'aciona abrirLinkExterno padrão quando nenhum callback é injetado e registra telemetria',
      (tester) async {
        final pico = Pico()
          ..nome = 'Pedra do Baú'
          ..urlGoogleMaps = 'https://maps.app.goo.gl/pedraDoBau';

        await tester.pumpWidget(
          criarWidgetTeste(
            pico: pico,
            cragId: 'pedra_do_bau',
            croqui: Croqui(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Abrir no Google Maps'));
        await tester.pumpAndSettle();

        expect(mockTelemetria.recordedEvents, contains('link_externo'));
        expect(
          mockTelemetria.recordedParams['link_externo']!['url'],
          'https://maps.app.goo.gl/pedraDoBau',
        );
        expect(
          mockTelemetria.recordedParams['link_externo']!['origem'],
          equals('explorar_local'),
        );
      },
    );

    testWidgets(
      'gerencia ciclo de vida do ViewModel em initState, didUpdateWidget e dispose',
      (tester) async {
        final pico1 = Pico()..nome = 'Pico 1';
        final pico2 = Pico()..nome = 'Pico 2';
        final vmExterno = SubpaginasPicoViewModel(
          pico: pico2,
          cragId: 'p2',
          croqui: Croqui(),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(extensions: const [AppColors.dark]),
            home: ExplorarLocalPage(
              pico: pico1,
              cragId: 'p1',
              croqui: Croqui(),
            ),
          ),
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(extensions: const [AppColors.dark]),
            home: ExplorarLocalPage(
              pico: pico2,
              cragId: 'p2',
              croqui: Croqui(),
            ),
          ),
        );
        expect(find.text('Pico 2'), findsOneWidget);

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(extensions: const [AppColors.dark]),
            home: ExplorarLocalPage(
              pico: pico2,
              cragId: 'p2',
              croqui: Croqui(),
              viewModel: vmExterno,
            ),
          ),
        );
        await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
        expect(vmExterno.descartado, isFalse);
      },
    );
  });
}
