// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'provedor_imagem_teste_fake.dart';

Future<ui.Image> _criarImagem1x1() {
  final completer = Completer<ui.Image>();
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawRect(
    const ui.Rect.fromLTWH(0, 0, 1, 1),
    ui.Paint()..color = const ui.Color(0xFFFFFFFF),
  );
  completer.complete(recorder.endRecording().toImage(1, 1));
  return completer.future;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ProvedorImagemTesteFake', () {
    test('entrega ImageInfo clonado sincronamente', () async {
      final img = await _criarImagem1x1();
      final infoOriginal = ImageInfo(image: img);
      final provedor = ProvedorImagemTesteFake(infoOriginal);

      final completer = Completer<ImageInfo>();
      final stream = provedor.resolve(ImageConfiguration.empty);
      final listener = ImageStreamListener(
        (info, _) => completer.complete(info),
      );
      stream.addListener(listener);
      final entregue = await completer.future;
      stream.removeListener(listener);

      expect(entregue.image.width, 1);
      entregue.dispose();
      infoOriginal.dispose();
    });

    test('emite erro determinístico via construtor comFalha', () async {
      const provedor = ProvedorImagemTesteFake.comFalha();
      final erroCompleter = Completer<Object>();
      final stream = provedor.resolve(ImageConfiguration.empty);
      final listener = ImageStreamListener(
        (_, _) {},
        onError: (erro, _) => erroCompleter.complete(erro),
      );
      stream.addListener(listener);
      final erro = await erroCompleter.future;
      stream.removeListener(listener);

      expect(erro, isA<SocketException>());
    });
  });
}
