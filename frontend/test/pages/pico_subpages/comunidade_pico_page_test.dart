// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/main.dart';
import 'package:frontend/navigation/arvore_navegacao.dart';
import 'package:frontend/pages/pico_subpages/comunidade_pico_page.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/view/view_models/subpaginas_pico_view_model.dart';
import '../../fakes/telemetria_service_fake.dart';

void main() {
  setUp(() {
    TelemetryService.instance = TelemetriaServiceFake();
  });

  group('ComunidadePicoPage', () {
    testWidgets(
      'renderiza páginas de comunidade na exata ordem do Protobuf, abre TextNode único e exibe Associação Local quando configurada',
      (tester) async {
        String? urlAberta;
        final pico = Pico()
          ..nome = 'Serra do Cipó'
          ..nomeAssociacao = 'AMEC'
          ..urlFiliacaoAssociacao = 'https://amec.org.br/filiacao';

        final croqui = Croqui(
          paginas: PaginasCroqui(
            comunidade: SecaoPaginas(
              conteudo: ArquivoMarkdown(conteudo: 'Apresentação da comunidade local.'),
              subpaginas: [
                PaginaTexto(
                  uid: 'com1',
                  titulo: 'Créditos e Autores',
                  subtitulo: 'Quem construiu este croqui',
                  conteudo: ArquivoMarkdown(conteudo: 'Equipe do Cipó.'),
                ),
                PaginaTexto(
                  uid: 'com2',
                  titulo: 'Patrocinadores',
                  conteudo: ArquivoMarkdown(conteudo: 'Apoiadores locais.'),
                ),
                PaginaTexto(
                  uid: 'com3',
                  titulo: 'Comércio Local',
                  subtitulo: 'Pousadas e restaurantes',
                  conteudo: ArquivoMarkdown(conteudo: 'Lista de pousadas.'),
                ),
              ],
            ),
          ),
        );

        final repo = DatasetRepository(editorDeCroqui: EditorDeCroqui());
        final sync = SyncService(datasetRepository: repo);
        final tree = TreeNavigationController(
          estadoInicial: ArvoreNavegacao(
            noAtual: const ComunidadePicoNode(
              cragId: 'serra_cipo',
              parent: PicoNode(cragId: 'serra_cipo', parent: HomeNode()),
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
              child: ComunidadePicoPage(
                pico: pico,
                cragId: 'serra_cipo',
                croqui: croqui,
                aoAbrirLinkExterno: (url, nome, {required origem}) async {
                  urlAberta = url;
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final posBase =
            tester.getTopLeft(find.text('Apresentação da comunidade local.')).dy;
        final pos1 = tester.getTopLeft(find.text('Créditos e Autores')).dy;
        final pos2 = tester.getTopLeft(find.text('Patrocinadores')).dy;
        final pos3 = tester.getTopLeft(find.text('Comércio Local')).dy;
        final posAssoc = tester.getTopLeft(find.text('Associação Local')).dy;

        expect(posBase, lessThan(pos1));
        expect(pos1, lessThan(pos2));
        expect(pos2, lessThan(pos3));
        expect(pos3, lessThan(posAssoc));
        expect(find.text('AMEC'), findsOneWidget);

        await tester.tap(find.text('Associação Local'));
        await tester.pumpAndSettle();
        expect(urlAberta, equals('https://amec.org.br/filiacao'));

        await tester.tap(find.text('Patrocinadores'));
        await tester.pumpAndSettle();

        expect(tree.currentNode, isA<TextNode>());
        final textNode = tree.currentNode as TextNode;
        expect(textNode.title, equals('Patrocinadores'));
        expect(textNode.content, equals('Apoiadores locais.'));
      },
    );

    testWidgets(
      'omite card Associação Local quando nome ou URL estão vazios',
      (tester) async {
        final pico = Pico()
          ..nome = 'Pico sem Associação'
          ..nomeAssociacao = 'Apenas Nome';
        final croqui = Croqui(
          paginas: PaginasCroqui(
            comunidade: SecaoPaginas(
              subpaginas: [
                PaginaTexto(
                  uid: 'c1',
                  titulo: 'Contato',
                  conteudo: ArquivoMarkdown(conteudo: 'Contato local.'),
                ),
              ],
            ),
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(extensions: const [AppColors.dark]),
            home: ComunidadePicoPage(
              pico: pico,
              cragId: 'sem_assoc',
              croqui: croqui,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Contato'), findsOneWidget);
        expect(find.text('Associação Local'), findsNothing);
      },
    );

    testWidgets(
      'aciona abrirLinkExterno padrão ao tocar em Associação Local sem callback injetado e registra telemetria',
      (tester) async {
        final mockTelemetria = TelemetriaServiceFake();
        TelemetryService.instance = mockTelemetria;

        final pico = Pico()
          ..nome = 'Pedra Grande'
          ..nomeAssociacao = 'AMEC'
          ..urlFiliacaoAssociacao = 'https://amec.org.br/filiacao';

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(extensions: const [AppColors.dark]),
            home: ComunidadePicoPage(
              pico: pico,
              cragId: 'pedra_grande',
              croqui: Croqui(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Associação Local'));
        await tester.pumpAndSettle();

        expect(mockTelemetria.recordedEvents, contains('link_externo'));
        expect(
          mockTelemetria.recordedParams['link_externo']!['url'],
          equals('https://amec.org.br/filiacao'),
        );
        expect(
          mockTelemetria.recordedParams['link_externo']!['origem'],
          equals('comunidade_pico'),
        );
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
            home: ComunidadePicoPage(
              pico: Pico()..nome = 'P1',
              cragId: 'p1',
              croqui: Croqui(),
            ),
          ),
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(extensions: const [AppColors.dark]),
            home: ComunidadePicoPage(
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
            home: ComunidadePicoPage(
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
