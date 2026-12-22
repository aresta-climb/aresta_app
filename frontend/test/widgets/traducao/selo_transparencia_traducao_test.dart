// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/traducao_croqui.dart';
import 'package:frontend/i18n/generated/strings.g.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/widgets/traducao/selo_transparencia_traducao.dart';

void main() {
  Widget envolver(Widget child) {
    return TranslationProvider(
      child: MaterialApp(
        theme: ThemeData(extensions: const [AppColors.dark]),
        home: Scaffold(body: Center(child: child)),
      ),
    );
  }

  group('SeloTransparenciaTraducao', () {
    testWidgets('oculta-se completamente quando status é nenhum', (tester) async {
      await tester.pumpWidget(
        envolver(
          const SeloTransparenciaTraducao(
            status: StatusTransparenciaTraducao.nenhum,
            siglaIdiomaOriginal: 'PT',
          ),
        ),
      );

      expect(find.byType(InkWell), findsNothing);
      expect(find.byType(Text), findsNothing);
    });

    testWidgets('exibe selo de IA e aciona callback ao tocar para ver original', (tester) async {
      var alternou = false;
      await tester.pumpWidget(
        envolver(
          SeloTransparenciaTraducao(
            status: StatusTransparenciaTraducao.ia,
            siglaIdiomaOriginal: 'PT',
            aoAlternarOriginal: () => alternou = true,
          ),
        ),
      );

      expect(find.text('Traduzido por IA · Ver original'), findsOneWidget);
      await tester.tap(find.byKey(const Key('selo_transparencia_traducao_acao')));
      expect(alternou, isTrue);
    });

    testWidgets('exibe selo de tradução desatualizada e aciona callback ao tocar', (tester) async {
      var alternou = false;
      await tester.pumpWidget(
        envolver(
          SeloTransparenciaTraducao(
            status: StatusTransparenciaTraducao.desatualizada,
            siglaIdiomaOriginal: 'PT',
            aoAlternarOriginal: () => alternou = true,
          ),
        ),
      );

      expect(
        find.text('Tradução pode estar desatualizada · Ver original'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('selo_transparencia_traducao_acao')));
      expect(alternou, isTrue);
    });

    testWidgets('exibe selo Original (PT) · Ver tradução quando toggle exibirOriginal está ativo', (tester) async {
      var alternou = false;
      await tester.pumpWidget(
        envolver(
          SeloTransparenciaTraducao(
            status: StatusTransparenciaTraducao.exibindoOriginal,
            siglaIdiomaOriginal: 'PT',
            aoAlternarOriginal: () => alternou = true,
          ),
        ),
      );

      expect(find.text('Original (PT) · Ver tradução'), findsOneWidget);
      await tester.tap(find.byKey(const Key('selo_transparencia_traducao_acao')));
      expect(alternou, isTrue);
    });

    testWidgets('exibe aviso não interativo Original (FR) em fallback sem tradução', (tester) async {
      await tester.pumpWidget(
        envolver(
          const SeloTransparenciaTraducao(
            status: StatusTransparenciaTraducao.originalFallback,
            siglaIdiomaOriginal: 'FR',
          ),
        ),
      );

      expect(find.text('Original (FR)'), findsOneWidget);
      expect(find.byType(InkWell), findsNothing);
    });
  });
}
