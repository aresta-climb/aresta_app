// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/theme/cores_app.dart';

void main() {
  group('AppColors', () {
    test('copyWith preserva valores atuais quando omitidos e substitui todos os 19 campos quando informados', () {
      final copiaIdentica = AppColors.dark.copyWith();
      expect(copiaIdentica.beastHide, equals(AppColors.dark.beastHide));
      expect(copiaIdentica.fishBone, equals(AppColors.dark.fishBone));
      expect(copiaIdentica.leatherWork, equals(AppColors.dark.leatherWork));
      expect(copiaIdentica.obsidianBrown, equals(AppColors.dark.obsidianBrown));
      expect(copiaIdentica.slateStone, equals(AppColors.dark.slateStone));
      expect(copiaIdentica.mossRock, equals(AppColors.dark.mossRock));
      expect(copiaIdentica.clayEarth, equals(AppColors.dark.clayEarth));
      expect(copiaIdentica.weatheredIron, equals(AppColors.dark.weatheredIron));
      expect(copiaIdentica.deepBasalt, equals(AppColors.dark.deepBasalt));
      expect(copiaIdentica.dryMoss, equals(AppColors.dark.dryMoss));
      expect(copiaIdentica.ashGrey, equals(AppColors.dark.ashGrey));
      expect(copiaIdentica.chalkWhite, equals(AppColors.dark.chalkWhite));
      expect(copiaIdentica.slateBlue, equals(AppColors.dark.slateBlue));
      expect(copiaIdentica.clayDust, equals(AppColors.dark.clayDust));
      expect(copiaIdentica.rustIron, equals(AppColors.dark.rustIron));
      expect(copiaIdentica.darkPine, equals(AppColors.dark.darkPine));
      expect(copiaIdentica.fernGreen, equals(AppColors.dark.fernGreen));
      expect(copiaIdentica.graniteEdge, equals(AppColors.dark.graniteEdge));
      expect(copiaIdentica.caveShadow, equals(AppColors.dark.caveShadow));

      const novaCor = Color(0xFFABCDEF);
      final substituida = AppColors.light.copyWith(
        beastHide: novaCor,
        fishBone: novaCor,
        leatherWork: novaCor,
        obsidianBrown: novaCor,
        slateStone: novaCor,
        mossRock: novaCor,
        clayEarth: novaCor,
        weatheredIron: novaCor,
        deepBasalt: novaCor,
        dryMoss: novaCor,
        ashGrey: novaCor,
        chalkWhite: novaCor,
        slateBlue: novaCor,
        clayDust: novaCor,
        rustIron: novaCor,
        darkPine: novaCor,
        fernGreen: novaCor,
        graniteEdge: novaCor,
        caveShadow: novaCor,
      );
      expect(substituida.beastHide, equals(novaCor));
      expect(substituida.caveShadow, equals(novaCor));
      expect(AppColors.brandColor, equals(const Color(0xFFE25844)));
    });

    test('lerp interpola entre duas paletas AppColors e retorna a prÃ³pria instÃ¢ncia quando other nÃ£o Ã© AppColors', () {
      expect(identical(AppColors.dark.lerp(null, 0.5), AppColors.dark), isTrue);

      final inicio = AppColors.dark.lerp(AppColors.light, 0.0);
      final meio = AppColors.dark.lerp(AppColors.light, 0.5);
      final fim = AppColors.dark.lerp(AppColors.light, 1.0);

      expect(inicio.beastHide, equals(AppColors.dark.beastHide));
      expect(fim.beastHide, equals(AppColors.light.beastHide));
      expect(
        meio.obsidianBrown,
        equals(Color.lerp(AppColors.dark.obsidianBrown, AppColors.light.obsidianBrown, 0.5)),
      );
    });

    testWidgets('context.colors retorna extensÃ£o do ThemeData ou AppColors.dark como padrÃ£o', (
      WidgetTester tester,
    ) async {
      late AppColors coresComExtensao;
      late AppColors coresSemExtensao;

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: const [AppColors.light]),
          home: Builder(
            builder: (context) {
              coresComExtensao = context.colors;
              return Theme(
                data: ThemeData(),
                child: Builder(
                  builder: (innerContext) {
                    coresSemExtensao = innerContext.colors;
                    return const SizedBox.shrink();
                  },
                ),
              );
            },
          ),
        ),
      );

      expect(coresComExtensao.obsidianBrown, equals(AppColors.light.obsidianBrown));
      expect(coresSemExtensao.obsidianBrown, equals(AppColors.dark.obsidianBrown));
    });
  });
}
