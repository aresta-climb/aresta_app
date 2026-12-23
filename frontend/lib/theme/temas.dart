// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:frontend/theme/cores_app.dart';

/// Constrói o tema visual claro da aplicação Aresta Climb.
///
/// Define explicitamente estilos base para [IconButtonThemeData], [MenuButtonThemeData]
/// e [PopupMenuThemeData] garantindo que operações de fusão de estilo ([ButtonStyle.merge])
/// nunca recebam referências nulas durante mudanças de estado ou variações de tema no Material 3.
ThemeData construirTemaClaro() {
  final cores = AppColors.light;
  return ThemeData(
    fontFamily: 'Montserrat',
    fontFamilyFallback: const ['NotoSansArabic'],
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: ColorScheme.fromSeed(
      seedColor: cores.beastHide,
      brightness: Brightness.light,
      primary: cores.beastHide,
    ),
    scaffoldBackgroundColor: cores.slateStone,
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: cores.fishBone,
      selectionColor: cores.beastHide.withValues(alpha: 0.3),
      selectionHandleColor: cores.beastHide,
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: cores.fishBone,
      ),
    ),
    menuButtonTheme: MenuButtonThemeData(
      style: MenuItemButton.styleFrom(
        foregroundColor: cores.fishBone,
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: cores.slateStone,
      surfaceTintColor: Colors.transparent,
      textStyle: TextStyle(
        fontFamily: 'Montserrat',
        fontFamilyFallback: const ['NotoSansArabic'],
        color: cores.fishBone,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: 16,
      ).copyWith(top: 8, bottom: 16),
      backgroundColor: cores.obsidianBrown,
      contentTextStyle: TextStyle(
        fontFamily: 'Montserrat',
        fontFamilyFallback: const ['NotoSansArabic'],
        color: cores.chalkWhite,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
      actionTextColor: cores.rustIron,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
    ),
    extensions: const [AppColors.light],
  );
}

/// Constrói o tema visual escuro da aplicação Aresta Climb.
///
/// Define explicitamente estilos base para [IconButtonThemeData], [MenuButtonThemeData]
/// e [PopupMenuThemeData] garantindo que operações de fusão de estilo ([ButtonStyle.merge])
/// nunca recebam referências nulas durante mudanças de estado ou variações de tema no Material 3.
ThemeData construirTemaEscuro() {
  final cores = AppColors.dark;
  return ThemeData(
    fontFamily: 'Montserrat',
    fontFamilyFallback: const ['NotoSansArabic'],
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: ColorScheme.fromSeed(
      seedColor: cores.beastHide,
      brightness: Brightness.dark,
      primary: cores.beastHide,
    ),
    scaffoldBackgroundColor: cores.deepBasalt,
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: cores.fishBone,
      selectionColor: cores.beastHide.withValues(alpha: 0.3),
      selectionHandleColor: cores.beastHide,
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: cores.fishBone,
      ),
    ),
    menuButtonTheme: MenuButtonThemeData(
      style: MenuItemButton.styleFrom(
        foregroundColor: cores.fishBone,
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: cores.deepBasalt,
      surfaceTintColor: Colors.transparent,
      textStyle: TextStyle(
        fontFamily: 'Montserrat',
        fontFamilyFallback: const ['NotoSansArabic'],
        color: cores.fishBone,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: 16,
      ).copyWith(top: 8, bottom: 16),
      backgroundColor: cores.caveShadow,
      contentTextStyle: TextStyle(
        fontFamily: 'Montserrat',
        fontFamilyFallback: const ['NotoSansArabic'],
        color: cores.chalkWhite,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
      actionTextColor: cores.rustIron,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: cores.graniteEdge),
      ),
    ),
    extensions: const [AppColors.dark],
  );
}
