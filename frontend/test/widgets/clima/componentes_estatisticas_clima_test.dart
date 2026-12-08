// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/modelos_estatisticas_clima.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/widgets/clima/componentes_estatisticas_clima.dart';

void main() {
  testWidgets(
    'renderiza cartão de seção com cartão de fonte (nome, resolução e descrição) sem overflow',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: Scaffold(
            body: ListView(
              children: [
                CartaoSecaoEstatisticaClima(
                  icone: Icons.satellite_alt_rounded,
                  titulo: 'Seção de Teste',
                  filho: CartaoFonteDadosClima(
                    fonte: FontesDadosClimaAresta.fontesMeteorologicas
                        .firstWhere((f) => f.id == 'rainviewer'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Seção de Teste'), findsOneWidget);
      expect(find.text('RainViewer'), findsOneWidget);
      expect(find.text('~1,1 km / 10min'), findsOneWidget);
      expect(find.byIcon(Icons.satellite_alt_rounded), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
