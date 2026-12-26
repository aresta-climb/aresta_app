// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/widgets/croqui/componentes_hub_pico.dart';
import 'package:frontend/widgets/pico_menu_card.dart';

void main() {
  testWidgets(
    'CabecalhoSliverHubPico e ListaCartoesSecoesHubPico renderizam cabeçalho do pico e acionam as 4 seções',
    (tester) async {
      EditorDeCroqui();
      final clicados = <String>[];

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: Scaffold(
            body: CustomScrollView(
              slivers: [
                CabecalhoSliverHubPico(
                  alturaExpandida: 260,
                  topPadding: 0,
                  nomePico: 'Serra do Cipó',
                  caminhoThumbnail: '',
                  cragId: 'cipo',
                  checksumSha256: null,
                  aoResolverProporcao: (_) {},
                ),
                SliverToBoxAdapter(
                  child: ListaCartoesSecoesHubPico(
                    temRegras: true,
                    temExplorarLocal: true,
                    temComunidade: true,
                    textoUltimaAtualizacao: 'Atualizado hoje',
                    aoAbrirRegras: () => clicados.add('regras'),
                    aoAbrirSetores: () => clicados.add('setores'),
                    aoAbrirExplorarLocal: () => clicados.add('explorar'),
                    aoAbrirComunidade: () => clicados.add('comunidade'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('SERRA DO CIPÓ'), findsOneWidget);
      expect(find.byType(PicoMenuCard), findsNWidgets(4));
      expect(find.text('Atualizado hoje'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.warning_amber_rounded));
      await tester.tap(find.byIcon(Icons.landscape));
      await tester.tap(find.byIcon(Icons.explore));
      await tester.ensureVisible(find.byIcon(Icons.people_outline));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.people_outline));
      expect(
        clicados,
        equals(['regras', 'setores', 'explorar', 'comunidade']),
      );
    },
  );
}
