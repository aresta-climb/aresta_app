// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/modelos_contribuicoes_time.dart';
import 'package:frontend/idioma/tradutor_app.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/widgets/sobre_time/item_no_linha_tempo_contribuidor.dart';

void main() {
  testWidgets(
    'anima o desenho progressivo do eixo vertical, o pulso do ponto e o clique elástico nos botões sociais',
    (tester) async {
      final controlador = AnimationController(
        vsync: tester,
        duration: const Duration(milliseconds: 400),
      );
      addTearDown(controlador.dispose);
      var tocouSocial = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: const [AppColors.dark]),
          home: Scaffold(
            body: Column(
              children: [
                BotaoRedeSocialDestacado(
                  chave: const Key('btn_social_teste'),
                  rotulo: 'GitHub',
                  icone: Icons.code_rounded,
                  corFundo: const Color(0xFFF1F5F9),
                  corTexto: const Color(0xFF0F172A),
                  corBorda: Colors.white,
                  aoTocar: () => tocouSocial = true,
                ),
                NoLinhaTempoContribuidor(
                  rotuloData: 'set 2026',
                  contribuicoes: [
                    ContribuicaoGit(
                      data: DateTime.utc(2026, 9),
                      repositorio: 'aresta_app',
                      totalCommits: 12,
                      escopos: const ['explorar'],
                    ),
                  ],
                  idioma: IdiomaApp.portugues,
                  progressoEntrada: controlador,
                  ultimo: false,
                ),
              ],
            ),
          ),
        ),
      );

      controlador.forward();
      await tester.pump(const Duration(milliseconds: 160));
      await tester.pumpAndSettle();

      expect(find.text('set 2026'), findsOneWidget);
      expect(find.text('12 contribuições em aresta_app'), findsOneWidget);

      // Exercita press/cancel e toque completo no botão social destacado
      final gesto = await tester.startGesture(
        tester.getCenter(find.byKey(const Key('btn_social_teste'))),
      );
      await tester.pump(const Duration(milliseconds: 50));
      await gesto.cancel();
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('btn_social_teste')));
      await tester.pumpAndSettle();
      expect(tocouSocial, isTrue);
    },
  );
}
