// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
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
      bundle.registrarAsset('assets/extra.bin', [99]);
      bundle.registrarTexto('assets/extra.txt', 'extra');

      final byteData = await bundle.load('assets/bin.dat');
      expect(
        byteData.buffer.asUint8List(byteData.offsetInBytes, byteData.lengthInBytes),
        [10, 20, 30],
      );

      final byteDataExtra = await bundle.load('assets/extra.bin');
      expect(
        byteDataExtra.buffer.asUint8List(
          byteDataExtra.offsetInBytes,
          byteDataExtra.lengthInBytes,
        ),
        [99],
      );

      final byteDataDeTexto = await bundle.load('assets/doc.md');
      expect(byteDataDeTexto.lengthInBytes, greaterThan(0));

      expect(await bundle.loadString('assets/doc.md'), '# Título');
      expect(await bundle.loadString('assets/utf8.txt'), 'olá');
      expect(await bundle.loadString('assets/extra.txt'), 'extra');
      expect(
        bundle.chavesRequisitadas,
        [
          'assets/bin.dat',
          'assets/extra.bin',
          'assets/doc.md',
          'assets/doc.md',
          'assets/utf8.txt',
          'assets/extra.txt',
        ],
      );
    });

    test('suporta conteúdo padrão, ganchos assíncronos e erro global determinístico', () async {
      final bundleTextoPadrao = AssetBundleFake(textoPadrao: '# Padrão');
      expect(await bundleTextoPadrao.loadString('qualquer'), '# Padrão');
      expect((await bundleTextoPadrao.load('qualquer')).lengthInBytes, greaterThan(0));

      final bundleBinPadrao = AssetBundleFake(binarioPadrao: utf8.encode('abc'));
      expect(await bundleBinPadrao.loadString('qualquer'), 'abc');
      expect((await bundleBinPadrao.load('qualquer')).lengthInBytes, 3);

      final completer = Completer<String>();
      final bundleAsync = AssetBundleFake(
        aoCarregarString: (_) => completer.future,
        aoCarregar: (_) async => ByteData.sublistView(Uint8List.fromList([7])),
      );
      final futuroTexto = bundleAsync.loadString('legal');
      completer.complete('pronto');
      expect(await futuroTexto, 'pronto');
      expect((await bundleAsync.load('x')).getUint8(0), 7);

      final erro = Exception('falha total');
      final bundleErro = AssetBundleFake(erroPadrao: erro);
      await expectLater(bundleErro.load('x'), throwsA(same(erro)));
      await expectLater(bundleErro.loadString('x'), throwsA(same(erro)));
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
