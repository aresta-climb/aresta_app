// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/widgets/croqui/cabecalho_exploracao_croqui.dart';

void main() {
  testWidgets(
    'CabecalhoSliverExploracaoCroqui e SecaoIntroducaoExploracaoCroqui renderizam título, descrição Markdown, abas e compartilhamento',
    (tester) async {
      EditorDeCroqui();
      var compartilhou = false;
      var tocouAba = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: DefaultTabController(
            length: 2,
            child: Builder(
              builder: (context) {
                final tabCtrl = DefaultTabController.of(context);
                return Scaffold(
                  body: CustomScrollView(
                    slivers: [
                      CabecalhoSliverExploracaoCroqui(
                        titulo: 'Setor Farofa',
                        temCapa: false,
                        coverProviderFuture: null,
                        mostrarCompartilhar: true,
                        tooltipCompartilhar: 'Compartilhar',
                        aoCompartilhar: () => compartilhou = true,
                      ),
                      SliverToBoxAdapter(
                        child: SecaoIntroducaoExploracaoCroqui(
                          cragId: 'cipo',
                          entidadeUid: 'uid_farofa',
                          nomeContexto: 'Setor Farofa',
                          descricaoOriginal: 'Calcário **clássico**',
                          estadoTraducao: null,
                          aoAlternarOriginal: null,
                          mapasValidos: const [],
                          tabController: tabCtrl,
                          rotulosAbas: const ['Esportivas (5)', 'Boulders (2)'],
                          aoTocarAba: () => tocouAba = true,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      );

      expect(find.text('SETOR FAROFA'), findsOneWidget);
      expect(find.text('Esportivas (5)'), findsOneWidget);
      expect(find.text('Boulders (2)'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.share_outlined));
      expect(compartilhou, isTrue);

      await tester.tap(find.text('Boulders (2)'));
      await tester.pumpAndSettle();
      expect(tocouAba, isTrue);

      // Capa corrompida aciona errorBuilder sem quebrar o layout
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: Scaffold(
            body: CustomScrollView(
              slivers: [
                CabecalhoSliverExploracaoCroqui(
                  titulo: 'Capa Inválida',
                  temCapa: true,
                  coverProviderFuture: Future<ImageProvider?>.value(
                    MemoryImage(Uint8List.fromList(const [1, 2, 3])),
                  ),
                  mostrarCompartilhar: false,
                  tooltipCompartilhar: '',
                  aoCompartilhar: () {},
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
