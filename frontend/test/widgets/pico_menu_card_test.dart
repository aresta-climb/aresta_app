// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/widgets/pico_menu_card.dart';

void main() {
  Widget envolverComTema(Widget child) {
    return MaterialApp(
      theme: ThemeData(extensions: const [AppColors.dark]),
      home: Scaffold(body: child),
    );
  }

  group('PicoMenuCard', () {
    testWidgets('exibe título, subtítulo e ícone e aciona onTap ao tocar', (
      tester,
    ) async {
      var tocou = false;

      await tester.pumpWidget(
        envolverComTema(
          PicoMenuCard(
            title: 'Como chegar',
            subtitle: 'Instruções de acesso até a base.',
            icon: Icons.explore_outlined,
            iconColor: Colors.amber,
            backgroundColor: Colors.black,
            titleColor: Colors.white,
            subtitleColor: Colors.grey,
            onTap: () => tocou = true,
          ),
        ),
      );

      expect(find.text('Como chegar'), findsOneWidget);
      expect(find.text('Instruções de acesso até a base.'), findsOneWidget);
      expect(find.byIcon(Icons.explore_outlined), findsOneWidget);

      await tester.tap(find.text('Como chegar'));
      expect(tocou, isTrue);
    });

    testWidgets('omite texto de subtítulo quando vazio ou apenas espaços', (
      tester,
    ) async {
      await tester.pumpWidget(
        envolverComTema(
          Column(
            children: [
              PicoMenuCard(
                title: 'Página sem subtítulo',
                subtitle: '   ',
                icon: Icons.article_outlined,
                iconColor: Colors.amber,
                backgroundColor: Colors.black,
                titleColor: Colors.white,
                subtitleColor: Colors.grey,
                onTap: () {},
              ),
              PicoMenuCard(
                title: 'Compacto sem subtítulo',
                icon: Icons.article_outlined,
                iconColor: Colors.amber,
                backgroundColor: Colors.black,
                titleColor: Colors.white,
                subtitleColor: Colors.grey,
                isCompact: true,
                onTap: () {},
              ),
            ],
          ),
        ),
      );

      expect(find.text('Página sem subtítulo'), findsOneWidget);
      expect(find.text('Compacto sem subtítulo'), findsOneWidget);
      // Apenas os 2 textos de título devem existir (nenhum widget Text vazio para subtítulo).
      expect(find.byType(Text), findsNWidgets(2));
    });

    testWidgets('exibe subtítulo corretamente no modo compacto quando preenchido', (
      tester,
    ) async {
      await tester.pumpWidget(
        envolverComTema(
          PicoMenuCard(
            title: 'Compacto com subtítulo',
            subtitle: 'Descrição curta',
            icon: Icons.explore,
            iconColor: Colors.amber,
            backgroundColor: Colors.black,
            titleColor: Colors.white,
            subtitleColor: Colors.grey,
            isCompact: true,
            onTap: () {},
          ),
        ),
      );

      expect(find.text('Compacto com subtítulo'), findsOneWidget);
      expect(find.text('Descrição curta'), findsOneWidget);
    });
  });
}
