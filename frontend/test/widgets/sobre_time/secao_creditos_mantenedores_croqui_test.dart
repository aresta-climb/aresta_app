// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/modelos_contribuicoes_time.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/widgets/sobre_time/secao_creditos_mantenedores_croqui.dart';

void main() {
  testWidgets(
    'exibe cada croqui com seus mantenedores reais, anima expansão quando há mais de 6 croquis e aciona o link de autoria',
    (tester) async {
      final linksAbertos = <(String, String)>[];
      final creditos = List<CreditoCroqui>.generate(
        8,
        (i) => CreditoCroqui(
          id: 'br_mg_pico_$i',
          nomeCroqui: 'Pico Catalogado $i',
          mantenedores: ['Mantenedor $i', 'Associação $i'],
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: const [AppColors.dark]),
          home: Scaffold(
            body: SingleChildScrollView(
              child: SecaoCreditosMantenedoresCroqui(
                creditos: creditos,
                aoAbrirLink: (url, servico) => linksAbertos.add((url, servico)),
              ),
            ),
          ),
        ),
      );

      expect(find.text('MANTENEDORES E AUTORES DE CROQUIS'), findsOneWidget);
      expect(find.text('Pico Catalogado 0'), findsOneWidget);
      expect(find.text('Mantenedor 0 • Associação 0'), findsOneWidget);
      expect(find.text('Pico Catalogado 5'), findsOneWidget);
      expect(find.text('Pico Catalogado 7'), findsNothing);
      expect(find.text('Ver todos os 8 croquis'), findsOneWidget);

      // Expande animadamente para revelar todos os 8 croquis
      await tester.tap(
        find.byKey(const Key('botao_alternar_expansao_mantenedores')),
      );
      await tester.pump(const Duration(milliseconds: 140));
      await tester.pumpAndSettle();
      expect(find.text('Pico Catalogado 7'), findsOneWidget);
      expect(find.text('Mostrar menos'), findsOneWidget);

      // Recolhe novamente com animação suave
      await tester.tap(
        find.byKey(const Key('botao_alternar_expansao_mantenedores')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Pico Catalogado 7'), findsNothing);

      // Pressiona o botão de reivindicação (exercitando press-bounce e cancelamento)
      final gesto = await tester.startGesture(
        tester.getCenter(
          find.byKey(const Key('botao_reivindicar_autoria_croqui')),
        ),
      );
      await tester.pump(const Duration(milliseconds: 60));
      await gesto.cancel();
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const Key('botao_reivindicar_autoria_croqui')),
      );
      await tester.pumpAndSettle();
      expect(linksAbertos, [
        (
          SecaoCreditosMantenedoresCroqui.urlGuiaAutoresArestaDb,
          'Autores Aresta',
        ),
      ]);
    },
  );

  testWidgets('oculta botão de expansão quando há até 6 croquis e omite seção quando vazia', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: const [AppColors.dark]),
        home: Scaffold(
          body: SecaoCreditosMantenedoresCroqui(
            creditos: const [
              CreditoCroqui(
                id: 'br_mg_cipo',
                nomeCroqui: 'Serra do Cipó',
                mantenedores: ['AESC'],
              ),
            ],
            aoAbrirLink: (_, _) {},
          ),
        ),
      ),
    );
    expect(find.text('Serra do Cipó'), findsOneWidget);
    expect(
      find.byKey(const Key('botao_alternar_expansao_mantenedores')),
      findsNothing,
    );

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
    expect(find.text('MANTENEDORES E AUTORES DE CROQUIS'), findsNothing);
  });
}
