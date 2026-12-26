// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'asset_bundle_fake.dart';

void main() {
  group('AssetBundleFake', () {
    test('carrega assets binários e textuais em memória e registra chaves requisitadas', () async {
      final bundle = AssetBundleFake(
        binariosIniciais: {
          'assets/bin.dat': [10, 20, 30],
          'assets/utf8.txt': utf8.encode('olá'),
        },
        textosIniciais: {
          'assets/doc.md': '# Título',
        },
      );

      final byteData = await bundle.load('assets/bin.dat');
      expect(
        byteData.buffer.asUint8List(byteData.offsetInBytes, byteData.lengthInBytes),
        [10, 20, 30],
      );

      final byteDataDeTexto = await bundle.load('assets/doc.md');
      expect(byteDataDeTexto.lengthInBytes, greaterThan(0));

      expect(await bundle.loadString('assets/doc.md'), '# Título');
      expect(await bundle.loadString('assets/utf8.txt'), isNotEmpty);
      expect(
        bundle.chavesRequisitadas,
        ['assets/bin.dat', 'assets/doc.md', 'assets/doc.md', 'assets/utf8.txt'],
      );
    });

    test('lança FlutterError determinístico para chaves ausentes ou marcadas com erro', () async {
      final bundle = AssetBundleFake(
        binariosIniciais: {'assets/falha.bin': [1]},
        textosIniciais: {'assets/falha.txt': 'x'},
        chavesComErroIniciais: {'assets/falha.bin', 'assets/falha.txt'},
      );

      await expectLater(bundle.load('assets/falha.bin'), throwsA(isA<FlutterError>()));
      await expectLater(bundle.load('assets/inexistente.bin'), throwsA(isA<FlutterError>()));
      await expectLater(bundle.loadString('assets/falha.txt'), throwsA(isA<FlutterError>()));
      await expectLater(bundle.loadString('assets/inexistente.txt'), throwsA(isA<FlutterError>()));
    });
  });
}
