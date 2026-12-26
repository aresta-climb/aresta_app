// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/widgets/via/cartao_resumo_ascensao_via.dart';

void main() {
  testWidgets(
    'CartaoResumoAscensaoVia renderiza estados de cadena e tentativa, notas privadas e dispara ações',
    (tester) async {
      var editou = false;
      var compartilhou = false;
      var abriuCaderneta = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: Scaffold(
            body: Column(
              children: [
                CartaoResumoAscensaoVia(
                  resumoAscensao: 'Encadenada à vista',
                  citacaoNotas: '"Crux técnico no teto"',
                  isCadena: true,
                  possuiUidCompartilhavel: true,
                  aoEditarRegistro: () => editou = true,
                  aoCompartilharSelo: () => compartilhou = true,
                  aoAbrirCaderneta: () => abriuCaderneta = true,
                ),
                CartaoResumoAscensaoVia(
                  resumoAscensao: '2 tentativas',
                  citacaoNotas: null,
                  isCadena: false,
                  possuiUidCompartilhavel: false,
                  aoEditarRegistro: () {},
                  aoCompartilharSelo: () {},
                  aoAbrirCaderneta: () {},
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Encadenada à vista'), findsOneWidget);
      expect(find.text('"Crux técnico no teto"'), findsOneWidget);
      expect(find.text('2 tentativas'), findsOneWidget);

      await tester.tap(find.byKey(const Key('btn_compartilhar_selo_ascensao')));
      expect(compartilhou, isTrue);

      await tester.tap(find.byKey(const Key('btn_ver_caderneta_via')).first);
      expect(abriuCaderneta, isTrue);

      await tester.tap(find.text('Encadenada à vista'));
      expect(editou, isTrue);
    },
  );
}
