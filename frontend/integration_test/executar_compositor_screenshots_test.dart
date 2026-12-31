// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../tool/release_tools/compositor_screenshots_loja.dart';

/// Runner de CI invocável exclusivamente via `flutter test` para compor os 90 PNGs
/// oficiais das lojas (`dart:ui` + `ui.loadFontFromList` com fontes reais).
///
/// Parâmetros via `--dart-define`:
/// - `DIR_METADADOS`: caminho para `lojas/metadados` (padrão `../lojas/metadados`);
/// - `DIR_BRUTOS`: diretório contendo `<bcp47>/<telaId>.png` capturados no KVM;
/// - `DIR_SAIDA`: diretório de destino (`google_play/screenshots` e `app_store/screenshots`);
/// - `DIR_FONTES_APP`: caminho para `fonts` (padrão `fonts`);
/// - `DIR_FONTES_CJK`: caminho opcional para `NotoSansJP-{Regular,Bold}.ttf` verificadas no CI.
void main() {
  testWidgets(
    'compõe todos os screenshots oficiais das lojas via dart:ui',
    (WidgetTester tester) async {
      const dirMetadados = String.fromEnvironment(
        'DIR_METADADOS',
        defaultValue: '../lojas/metadados',
      );
      const dirBrutos = String.fromEnvironment('DIR_BRUTOS');
      const dirSaida = String.fromEnvironment('DIR_SAIDA');
      const dirFontesApp = String.fromEnvironment(
        'DIR_FONTES_APP',
        defaultValue: 'fonts',
      );
      const dirFontesCjk = String.fromEnvironment('DIR_FONTES_CJK');

      if (dirBrutos.isEmpty || dirSaida.isEmpty) {
        fail(
          'Defina --dart-define=DIR_BRUTOS=<dir> e --dart-define=DIR_SAIDA=<dir> '
          'ao executar integrar compositor de screenshots.',
        );
      }

      final total = await tester.runAsync(
        () => comporLoteScreenshotsLojas(
          dirMetadados: Directory(dirMetadados),
          dirBrutos: Directory(dirBrutos),
          dirSaida: Directory(dirSaida),
          dirFontesApp: Directory(dirFontesApp),
          dirFontesCjk: dirFontesCjk.isEmpty ? null : Directory(dirFontesCjk),
        ),
      );
      expect(total, equals(90));
    },
    timeout: const Timeout(Duration(minutes: 15)),
  );
}
