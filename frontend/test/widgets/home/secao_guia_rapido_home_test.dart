// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/idioma/tradutor_app.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/widgets/home/secao_guia_rapido_home.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await ControladorIdiomaApp.instancia.definirIdioma(IdiomaApp.portugues);
  });

  tearDown(() async {
    await ControladorIdiomaApp.instancia.definirIdioma(IdiomaApp.portugues);
  });

  testWidgets(
    'alinha os 4 emojis de alerta (🐝, 🪨, 🔩, ⚠️) na mesma linha horizontal e com espaçamento uniforme nos 5 idiomas e múltiplas larguras',
    (WidgetTester tester) async {
      const largurasTela = <double>[320, 360, 390];

      for (final idioma in IdiomaApp.values) {
        await ControladorIdiomaApp.instancia.definirIdioma(idioma);

        for (final largura in largurasTela) {
          await tester.binding.setSurfaceSize(Size(largura, 900));
          addTearDown(() => tester.binding.setSurfaceSize(null));

          await tester.pumpWidget(
            EscopoIdiomaApp(
              notificador: ControladorIdiomaApp.instancia.notificadorIdioma,
              child: MaterialApp(
                theme: ThemeData.dark().copyWith(
                  extensions: const [AppColors.dark],
                ),
                home: const Scaffold(
                  body: SingleChildScrollView(
                    child: SecaoGuiaRapidoHome(),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(
            tester.takeException(),
            isNull,
            reason: 'Sem overflow em ${idioma.name} na largura $largura',
          );

          final rectAbelha = tester.getRect(find.text('🐝'));
          final rectRocha = tester.getRect(find.text('🪨'));
          final rectProtecao = tester.getRect(find.text('🔩'));
          final rectExposicao = tester.getRect(find.text('⚠️'));

          // Todos os 4 emojis na exata mesma linha horizontal (sem quebrar ⚠️ para baixo e sem desalinhamento vertical)
          expect(
            (rectAbelha.center.dy - rectRocha.center.dy).abs(),
            lessThan(0.01),
            reason: 'Alinhamento vertical 🐝 vs 🪨 falhou em ${idioma.name} ($largura px)',
          );
          expect(
            (rectAbelha.center.dy - rectProtecao.center.dy).abs(),
            lessThan(0.01),
            reason: 'Alinhamento vertical 🐝 vs 🔩 falhou em ${idioma.name} ($largura px)',
          );
          expect(
            (rectAbelha.center.dy - rectExposicao.center.dy).abs(),
            lessThan(0.01),
            reason: 'Alinhamento vertical 🐝 vs ⚠️ falhou em ${idioma.name} ($largura px)',
          );

          // Ordem estrita da esquerda para a direita e passo horizontal idêntico entre todos os pares
          expect(rectAbelha.center.dx, lessThan(rectRocha.center.dx));
          expect(rectRocha.center.dx, lessThan(rectProtecao.center.dx));
          expect(rectProtecao.center.dx, lessThan(rectExposicao.center.dx));

          final passo1 = rectRocha.center.dx - rectAbelha.center.dx;
          final passo2 = rectProtecao.center.dx - rectRocha.center.dx;
          final passo3 = rectExposicao.center.dx - rectProtecao.center.dx;
          expect(
            (passo2 - passo1).abs(),
            lessThan(0.01),
            reason: 'Passo horizontal irregular em ${idioma.name} ($largura px)',
          );
          expect(
            (passo3 - passo2).abs(),
            lessThan(0.01),
            reason: 'Passo horizontal irregular em ${idioma.name} ($largura px)',
          );
        }
      }
    },
  );
}
