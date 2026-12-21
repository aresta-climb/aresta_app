// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/modelos_contribuicoes_time.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/widgets/sobre_time/barra_periodo_contribuidor.dart';

void main() {
  testWidgets(
    'anima a linha de período no projeto (ativo e encerrado) e o clique elástico nos botões sociais',
    (tester) async {
      final controlador = AnimationController(
        vsync: tester,
        duration: const Duration(milliseconds: 400),
      );
      addTearDown(controlador.dispose);
      var tocouSocial = false;

      final ativo = MembroContribuidor(
        id: 'eduardo',
        nome: 'Eduardo Utsch',
        foto: 'assets/team/eduardo.webp',
        linkedin: '',
        github: '',
        areas: const [AreaContribuicao.codigo],
        inicioProjeto: (
          data: DateTime.utc(2026, 1, 1),
          precisao: PrecisaoDataContribuicao.mes,
        ),
        resumo: const {'pt': 'Construiu o app.'},
      );
      final encerrado = MembroContribuidor(
        id: 'lorena',
        nome: 'Lorena Carla',
        foto: 'assets/team/lorena.webp',
        linkedin: '',
        github: '',
        areas: const [AreaContribuicao.design],
        inicioProjeto: (
          data: DateTime.utc(2026, 3, 1),
          precisao: PrecisaoDataContribuicao.mesAproximado,
        ),
        fimProjeto: (
          data: DateTime.utc(2026, 11, 1),
          precisao: PrecisaoDataContribuicao.mesAproximado,
        ),
        resumo: const {'pt': 'Definiu o design.'},
      );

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
                BarraPeriodoContribuidor(
                  membro: ativo,
                  idioma: IdiomaApp.portugues,
                  progressoEntrada: controlador,
                ),
                BarraPeriodoContribuidor(
                  membro: encerrado,
                  idioma: IdiomaApp.portugues,
                  progressoEntrada: controlador,
                ),
              ],
            ),
          ),
        ),
      );

      controlador.forward();
      await tester.pump(const Duration(milliseconds: 160));
      await tester.pumpAndSettle();

      expect(
        find.text('No projeto desde jan 2026 até o presente'),
        findsOneWidget,
      );
      expect(find.text('jan 2026'), findsOneWidget);
      expect(find.text('presente'), findsOneWidget);
      expect(
        find.text('No projeto de ≈ mar 2026 a ≈ nov 2026'),
        findsOneWidget,
      );
      expect(find.text('≈ mar 2026'), findsOneWidget);
      expect(find.text('≈ nov 2026'), findsOneWidget);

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
