// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/main.dart';
import 'package:frontend/navigation/arvore_navegacao.dart';
import 'package:frontend/pages/pico_subpages/regras_pico_page.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/view/view_models/subpaginas_pico_view_model.dart';

void main() {
  group('RegrasPicoPage', () {
    testWidgets(
      'renderiza conteúdo base inline no topo seguido das subpáginas de regras na ordem exata do Protobuf e abre TextNode único ao tocar',
      (tester) async {
        final pico = Pico()..nome = 'Pedra Grande';
        final croqui = Croqui(
          paginas: PaginasCroqui(
            regras: SecaoPaginas(
              conteudo: ArquivoMarkdown(conteudo: 'Texto base das regras gerais.'),
              subpaginas: [
                PaginaTexto(
                  uid: 'regra1',
                  titulo: 'Conduta na Rocha',
                  subtitulo: 'Preservação e mínimo impacto',
                  conteudo: ArquivoMarkdown(conteudo: '# Conduta\nRecolha seu lixo.'),
                ),
                PaginaTexto(
                  uid: 'regra2',
                  titulo: 'Acesso à Propriedade Privada',
                  conteudo: ArquivoMarkdown(conteudo: 'Respeite as porteiras.'),
                ),
              ],
            ),
          ),
        );

        final repo = DatasetRepository(editorDeCroqui: EditorDeCroqui());
        final sync = SyncService(datasetRepository: repo);
        final tree = TreeNavigationController(
          estadoInicial: ArvoreNavegacao(
            noAtual: RegrasPicoNode(
              cragId: 'pedra_grande',
              parent: const PicoNode(
                cragId: 'pedra_grande',
                parent: HomeNode(),
              ),
            ),
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(extensions: const [AppColors.dark]),
            home: TreeNavigationWrapper(
              datasetRepo: repo,
              syncService: sync,
              treeController: tree,
              child: RegrasPicoPage(
                pico: pico,
                cragId: 'pedra_grande',
                croqui: croqui,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Texto base das regras gerais.'), findsOneWidget);
        expect(find.text('Conduta na Rocha'), findsOneWidget);
        expect(find.text('Preservação e mínimo impacto'), findsOneWidget);
        expect(find.text('Acesso à Propriedade Privada'), findsOneWidget);

        final posBase =
            tester.getTopLeft(find.text('Texto base das regras gerais.')).dy;
        final posPrimeira = tester.getTopLeft(find.text('Conduta na Rocha')).dy;
        final posSegunda = tester
            .getTopLeft(find.text('Acesso à Propriedade Privada'))
            .dy;
        expect(posBase, lessThan(posPrimeira));
        expect(posPrimeira, lessThan(posSegunda));

        await tester.tap(find.text('Acesso à Propriedade Privada'));
        await tester.pumpAndSettle();

        expect(tree.currentNode, isA<TextNode>());
        final textNode = tree.currentNode as TextNode;
        expect(textNode.title, equals('Acesso à Propriedade Privada'));
        expect(textNode.content, equals('Respeite as porteiras.'));
        expect(textNode.cragId, equals('pedra_grande'));
      },
    );

    testWidgets(
      'gerencia ciclo de vida do ViewModel em initState, didUpdateWidget e dispose',
      (tester) async {
        final vmExterno = SubpaginasPicoViewModel(
          pico: Pico()..nome = 'P2',
          cragId: 'p2',
          croqui: Croqui(),
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(extensions: const [AppColors.dark]),
            home: RegrasPicoPage(
              pico: Pico()..nome = 'P1',
              cragId: 'p1',
              croqui: Croqui(),
            ),
          ),
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(extensions: const [AppColors.dark]),
            home: RegrasPicoPage(
              pico: Pico()..nome = 'P2',
              cragId: 'p2',
              croqui: Croqui(),
            ),
          ),
        );
        expect(find.text('P2'), findsOneWidget);

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(extensions: const [AppColors.dark]),
            home: RegrasPicoPage(
              pico: Pico()..nome = 'P2',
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
