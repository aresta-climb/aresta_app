// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/navigation/pagina_modal_bottom_sheet.dart';

void main() {
  group('ModalBottomSheetPage', () {
    testWidgets(
      'renderiza conteúdo declarativo via ModalBottomSheetRoute com cor e borda padrão do tema',
      (WidgetTester tester) async {
        const corFundoTema = Color(0xFF112233);
        var aberto = true;

        await tester.pumpWidget(
          StatefulBuilder(
            builder: (context, setState) {
              return MaterialApp(
                theme: ThemeData(scaffoldBackgroundColor: corFundoTema),
                home: Navigator(
                  onDidRemovePage: (_) => setState(() => aberto = false),
                  pages: [
                    const MaterialPage<void>(
                      child: Scaffold(body: Text('Fundo Base')),
                    ),
                    if (aberto)
                      ModalBottomSheetPage<String>(
                        key: const ValueKey<String>('modal_padrao'),
                        name: '/modal-padrao',
                        builder: (_) => const Text('Conteúdo do Modal Padrão'),
                      ),
                  ],
                ),
              );
            },
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Fundo Base'), findsOneWidget);
        expect(find.text('Conteúdo do Modal Padrão'), findsOneWidget);

        final pagina = ModalBottomSheetPage<void>(
          builder: (_) => const SizedBox.shrink(),
        );
        final elemento = tester.element(find.text('Fundo Base'));
        final rota = pagina.createRoute(elemento) as ModalBottomSheetRoute<void>;
        expect(rota.isScrollControlled, isFalse);
        expect(rota.backgroundColor, equals(corFundoTema));
        expect(
          rota.shape,
          equals(
            const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
          ),
        );
      },
    );

    testWidgets(
      'propaga isScrollControlled, backgroundColor e shape customizados para a rota criada',
      (WidgetTester tester) async {
        const corCustomizada = Color(0xFF445566);
        const bordaCustomizada = RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(8)),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Navigator(
              onDidRemovePage: (_) {},
              pages: [
                const MaterialPage<void>(child: Scaffold()),
                ModalBottomSheetPage<void>(
                  key: const ValueKey<String>('modal_custom'),
                  name: '/modal-custom',
                  arguments: const {'origem': 'teste'},
                  isScrollControlled: true,
                  backgroundColor: corCustomizada,
                  shape: bordaCustomizada,
                  builder: (_) => const Text('Conteúdo Customizado'),
                ),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Conteúdo Customizado'), findsOneWidget);

        final pagina = ModalBottomSheetPage<void>(
          isScrollControlled: true,
          backgroundColor: corCustomizada,
          shape: bordaCustomizada,
          builder: (_) => const SizedBox.shrink(),
        );
        final elemento = tester.element(find.byType(Scaffold).first);
        final rota = pagina.createRoute(elemento) as ModalBottomSheetRoute<void>;
        expect(rota.isScrollControlled, isTrue);
        expect(rota.backgroundColor, equals(corCustomizada));
        expect(rota.shape, equals(bordaCustomizada));
      },
    );
  });
}
