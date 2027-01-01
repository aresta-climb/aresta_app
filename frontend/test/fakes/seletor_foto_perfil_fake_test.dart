// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/origem_foto_perfil.dart';
import 'seletor_foto_perfil_fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SeletorFotoPerfilFake', () {
    test(
      'captura bytes decodificáveis registrando a origem (câmera/galeria) e converte para WebP e Data URI',
      () async {
        final fake = SeletorFotoPerfilFake();
        expect(fake.ultimaOrigem, isNull);

        final bytes = await fake.capturarImagemBruta(
          origem: OrigemFotoPerfil.camera,
        );
        expect(bytes, equals(SeletorFotoPerfilFake.webpMinimoValido));
        expect(fake.ultimaOrigem, OrigemFotoPerfil.camera);
        expect(fake.totalSelecoesConcluidas, 1);
        expect(fake.totalChamadas, 1);

        final dataUri = await fake.converterBytesParaDataUriWebp(bytes!);
        expect(dataUri, startsWith('data:image/webp;base64,'));

        final convertido = await fake.converterBytesParaWebp(
          Uint8List.fromList(<int>[1, 2, 3]),
        );
        expect(convertido, equals(SeletorFotoPerfilFake.webpMinimoValido));

        final base64Parte = dataUri.split(',').last;
        final bytesDecodificados = base64Decode(base64Parte);
        final codec = await ui.instantiateImageCodec(bytesDecodificados);
        final quadro = await codec.getNextFrame();
        expect(quadro.image.width, greaterThan(0));
        expect(quadro.image.height, greaterThan(0));
      },
    );

    test(
      'simula cancelamento voluntário retornando null uma vez quando cancelarApenasUmaVez é verdadeiro',
      () async {
        final fake = SeletorFotoPerfilFake(
          cancelarProximaSelecao: true,
          cancelarApenasUmaVez: true,
        );

        final primeira = await fake.capturarImagemBruta();
        final segunda = await fake.capturarImagemBruta(
          origem: OrigemFotoPerfil.galeria,
        );

        expect(primeira, isNull);
        expect(segunda, equals(SeletorFotoPerfilFake.webpMinimoValido));
        expect(fake.totalChamadas, 2);
        expect(fake.totalSelecoesConcluidas, 1);
      },
    );

    test(
      'mantém cancelamento contínuo quando cancelarProximaSelecao permanece ativo sem cancelarApenasUmaVez',
      () async {
        final fake = SeletorFotoPerfilFake(cancelarProximaSelecao: true);

        expect(await fake.capturarImagemBruta(), isNull);
        expect(await fake.capturarImagemBruta(), isNull);
        expect(fake.totalSelecoesConcluidas, 0);
      },
    );

    test('lança erro determinístico configurado em erroSimulado', () async {
      final fake = SeletorFotoPerfilFake(
        erroSimulado: StateError('Falha determinística ao abrir galeria'),
      );

      await expectLater(
        fake.capturarImagemBruta(),
        throwsA(isA<StateError>()),
      );
      await expectLater(
        () => fake.converterBytesParaWebp(Uint8List.fromList(<int>[1])),
        throwsA(isA<StateError>()),
      );
      await expectLater(
        () => fake.converterBytesParaDataUriWebp(Uint8List.fromList(<int>[1])),
        throwsA(isA<StateError>()),
      );
      expect(fake.totalChamadas, 1);
      expect(fake.totalSelecoesConcluidas, 0);
    });
  });
}
