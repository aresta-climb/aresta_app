// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'plataforma_seletor_imagem_fake.dart';

void main() {
  group('PlataformaSeletorImagemFake', () {
    test('registra origens/opções e retorna XFile com bytes configurados ou null ao cancelar', () async {
      final bytes = Uint8List.fromList(<int>[1, 2, 3, 4]);
      final fake = PlataformaSeletorImagemFake(bytesRetorno: bytes);

      expect(fake.ultimaOrigem, isNull);
      expect(fake.ultimasOpcoes, isNull);

      final arquivo = await fake.getImageFromSource(
        source: ImageSource.camera,
        options: const ImagePickerOptions(
          maxWidth: 2048,
          maxHeight: 2048,
          imageQuality: 95,
        ),
      );

      expect(arquivo, isNotNull);
      expect(await arquivo!.readAsBytes(), equals(bytes));
      expect(fake.ultimaOrigem, ImageSource.camera);
      expect(fake.ultimasOpcoes?.maxWidth, 2048);

      fake.bytesRetorno = null;
      final cancelado = await fake.getImageFromSource(
        source: ImageSource.gallery,
      );
      expect(cancelado, isNull);
      expect(fake.origensSolicitadas, const <ImageSource>[
        ImageSource.camera,
        ImageSource.gallery,
      ]);
    });

    test('suporta gancho assíncrono determinístico e erroSimulado', () async {
      final bloqueio = Completer<void>();
      final fake = PlataformaSeletorImagemFake(
        erroSimulado: PlatformException(code: 'camera_access_denied'),
        aoAntesDeRetornar: () => bloqueio.future,
      );

      final futuro = fake.getImageFromSource(source: ImageSource.camera);
      bloqueio.complete();

      await expectLater(futuro, throwsA(isA<PlatformException>()));
    });
  });
}
