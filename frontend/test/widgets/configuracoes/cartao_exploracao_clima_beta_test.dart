// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/i18n/generated/strings.g.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/widgets/configuracoes/cartao_exploracao_clima_beta.dart';

void main() {
  tearDown(() {
    ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
  });

  testWidgets(
    'CartaoExploracaoClimaBeta renderiza nos 9 idiomas sem overflow em 320px e alterna Switch',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      var estado = false;
      await tester.pumpWidget(
        TranslationProvider(
          child: MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: StatefulBuilder(
              builder: (context, setState) => Scaffold(
                body: Padding(
                  padding: const EdgeInsets.all(16),
                  child: CartaoExploracaoClimaBeta(
                    ativo: estado,
                    aoAlterar: (novo) => setState(() => estado = novo),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      expect(
        find.byKey(const Key('cartao_exploracao_clima_beta')),
        findsOneWidget,
      );
      expect(find.text('MAPA 3D E CLIMA (EXPERIMENTAL)'), findsOneWidget);
      expect(find.textContaining('(BETA)'), findsNothing);
      expect(estado, isFalse);

      // Mesmas cores do Switch do card Aparência na tela de Configurações
      final switchWidget = tester.widget<Switch>(
        find.byKey(const Key('switch_exploracao_clima_beta')),
      );
      expect(switchWidget.activeThumbColor, equals(Colors.white));
      expect(
        switchWidget.activeTrackColor,
        equals(Colors.white.withValues(alpha: 0.5)),
      );
      expect(switchWidget.inactiveThumbColor, equals(AppColors.dark.ashGrey));
      expect(
        switchWidget.inactiveTrackColor,
        equals(AppColors.dark.graniteEdge),
      );

      await tester.tap(find.byKey(const Key('switch_exploracao_clima_beta')));
      await tester.pumpAndSettle();
      expect(estado, isTrue);

      // Tocar no proprio card tambem alterna a preferencia
      await tester.tap(find.byKey(const Key('cartao_exploracao_clima_beta')));
      await tester.pumpAndSettle();
      expect(estado, isFalse);

      for (final idioma in IdiomaApp.values) {
        ControladorIdiomaApp.instancia.notificadorIdioma.value = idioma;
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.textContaining('BETA'), findsNothing);
        expect(
          find.text(t.configuracoes.exploracaoClimaBetaTitulo),
          findsOneWidget,
        );
      }
    },
  );
}
