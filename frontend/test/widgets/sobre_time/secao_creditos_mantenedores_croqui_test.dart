// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/modelos_contribuicoes_time.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/widgets/sobre_time/secao_creditos_mantenedores_croqui.dart';

void main() {
  testWidgets(
    'exibe cada croqui com seus mantenedores reais e aciona o link de reivindicação de autoria',
    (tester) async {
      final linksAbertos = <(String, String)>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: const [AppColors.dark]),
          home: Scaffold(
            body: SingleChildScrollView(
              child: SecaoCreditosMantenedoresCroqui(
                creditos: const [
                  CreditoCroqui(
                    id: 'br_mg_cipo',
                    nomeCroqui: 'Serra do Cipó - Setor Rock Master',
                    mantenedores: [
                      'Associação de Escaladores da Serra do Cipó (AESC)',
                    ],
                  ),
                  CreditoCroqui(
                    id: 'br_mg_pedra_branca',
                    nomeCroqui: 'Pedra Branca',
                    mantenedores: ['Mauricio Juntolli', 'Danilo Stehling'],
                  ),
                ],
                aoAbrirLink: (url, servico) => linksAbertos.add((url, servico)),
              ),
            ),
          ),
        ),
      );

      expect(
        find.text('MANTENEDORES E AUTORES DE CROQUIS'),
        findsOneWidget,
      );
      expect(
        find.text('Serra do Cipó - Setor Rock Master'),
        findsOneWidget,
      );
      expect(
        find.text('Associação de Escaladores da Serra do Cipó (AESC)'),
        findsOneWidget,
      );
      expect(find.text('Pedra Branca'), findsOneWidget);
      expect(
        find.text('Mauricio Juntolli • Danilo Stehling'),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(const Key('botao_reivindicar_autoria_croqui')),
      );
      expect(linksAbertos, [
        (
          SecaoCreditosMantenedoresCroqui.urlGuiaAutoresArestaDb,
          'Autores Aresta',
        ),
      ]);
    },
  );

  testWidgets('omite a listagem quando a lista de créditos está vazia', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: const [AppColors.dark]),
        home: Scaffold(
          body: SecaoCreditosMantenedoresCroqui(
            creditos: const [],
            aoAbrirLink: (_, _) {},
          ),
        ),
      ),
    );
    expect(find.byType(SecaoCreditosMantenedoresCroqui), findsOneWidget);
    expect(find.text('MANTENEDORES E AUTORES DE CROQUIS'), findsNothing);
  });
}
