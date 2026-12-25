// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/widgets/banner_modo_experimental.dart';

void main() {
  late EditorDeCroqui editorDeCroqui;

  setUp(() {
    editorDeCroqui = EditorDeCroqui();
  });

  testWidgets('deve retornar SizedBox.shrink quando não estiver no modo experimental', (
    WidgetTester tester,
  ) async {
    editorDeCroqui.isExperimentalMode.value = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Stack(
            children: [
              BannerModoExperimental(
                editorDeCroqui: editorDeCroqui,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.byType(BannerModoExperimental), findsOneWidget);
    expect(find.textContaining('MODO EXPERIMENTAL'), findsNothing);
  });

  testWidgets(
      'deve renderizar o banner de forma limpa sem temporizador quando em modo experimental',
      (WidgetTester tester) async {
    editorDeCroqui.isExperimentalMode.value = true;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Stack(
            children: [
              BannerModoExperimental(
                editorDeCroqui: editorDeCroqui,
                onSairModoExperimental: () {},
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('MODO EXPERIMENTAL ATIVO'), findsOneWidget);
    expect(find.textContaining('('), findsNothing);
    expect(find.textContaining('SAIR'), findsOneWidget);
  });

  testWidgets('deve chamar onSairModoExperimental ao clicar no botão de sair', (
    WidgetTester tester,
  ) async {
    editorDeCroqui.isExperimentalMode.value = true;
    bool saiu = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Stack(
            children: [
              BannerModoExperimental(
                editorDeCroqui: editorDeCroqui,
                onSairModoExperimental: () {
                  saiu = true;
                },
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.textContaining('SAIR'), findsOneWidget);
    await tester.tap(find.textContaining('SAIR'));
    await tester.pump();

    expect(saiu, isTrue);
  });

  testWidgets('deve acionar a animação de pulso ao disparar recarregamento', (
    WidgetTester tester,
  ) async {
    editorDeCroqui.isExperimentalMode.value = true;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Stack(
            children: [
              BannerModoExperimental(
                editorDeCroqui: editorDeCroqui,
              ),
            ],
          ),
        ),
      ),
    );

    // Dispara pulso
    editorDeCroqui.dispararPulsoRecarregamento();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.byType(BannerModoExperimental), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 400));
  });

  testWidgets(
    'didUpdateWidget migra ouvinte de pulso ao substituir instância de EditorDeCroqui',
    (WidgetTester tester) async {
      final editorA = EditorDeCroqui()..isExperimentalMode.value = true;
      final editorB = EditorDeCroqui()..isExperimentalMode.value = true;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: [
                BannerModoExperimental(
                  key: const ValueKey('banner_swap'),
                  editorDeCroqui: editorA,
                ),
              ],
            ),
          ),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: [
                BannerModoExperimental(
                  key: const ValueKey('banner_swap'),
                  editorDeCroqui: editorB,
                ),
              ],
            ),
          ),
        ),
      );

      Color obterCorFundoAtual() {
        final container = tester.widgetList<Container>(find.byType(Container)).first;
        return container.color!;
      }

      final corRepouso = obterCorFundoAtual();

      // Pulso no editor antigo não deve animar o banner
      editorA.dispararPulsoRecarregamento();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      expect(obterCorFundoAtual(), equals(corRepouso));

      // Pulso no novo editor deve animar o banner
      editorB.dispararPulsoRecarregamento();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      expect(obterCorFundoAtual(), isNot(equals(corRepouso)));
      await tester.pump(const Duration(milliseconds: 500));
    },
  );
}
