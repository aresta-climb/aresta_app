// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter_test/flutter_test.dart';
import 'seletor_foto_perfil_fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SeletorFotoPerfilFake', () {
    test(
      'retorna bytes WebP e Data URI WebP decodificáveis pela engine gráfica do Flutter e converte bytes arbitrários',
      () async {
        final fake = SeletorFotoPerfilFake();

        final dataUri = await fake.selecionarFotoComoDataUri();
        expect(dataUri, isNotNull);
        expect(dataUri, startsWith('data:image/webp;base64,'));
        expect(fake.totalSelecoesConcluidas, 1);
        expect(fake.totalChamadas, 1);

        final bytesDiretos = await fake.selecionarFotoWebpBytes();
        expect(bytesDiretos, equals(SeletorFotoPerfilFake.webpMinimoValido));

        final convertido = await fake.converterBytesParaWebp(
          Uint8List.fromList([1, 2, 3]),
        );
        expect(convertido, equals(SeletorFotoPerfilFake.webpMinimoValido));

        final fakeUriSemBase64 = SeletorFotoPerfilFake(
          dataUriRetorno: 'https://exemplo.com/foto.webp',
        );
        expect(
          await fakeUriSemBase64.selecionarFotoWebpBytes(),
          equals(SeletorFotoPerfilFake.webpMinimoValido),
        );

        final base64Parte = dataUri!.split(',').last;
        final bytes = base64Decode(base64Parte);
        final codec = await ui.instantiateImageCodec(bytes);
        final quadro = await codec.getNextFrame();
        expect(quadro.image.width, greaterThan(0));
        expect(quadro.image.height, greaterThan(0));
      },
    );

    test(
      'simula cancelamento voluntário da galeria retornando null uma vez quando cancelarApenasUmaVez é verdadeiro',
      () async {
        final fake = SeletorFotoPerfilFake(
          cancelarProximaSelecao: true,
          cancelarApenasUmaVez: true,
        );

        final primeira = await fake.selecionarFotoWebpBytes();
        final segunda = await fake.selecionarFotoComoDataUri();

        expect(primeira, isNull);
        expect(segunda, startsWith('data:image/webp;base64,'));
        expect(fake.totalChamadas, 2);
        expect(fake.totalSelecoesConcluidas, 1);
      },
    );

    test(
      'mantém cancelamento contínuo quando cancelarProximaSelecao permanece ativo sem cancelarApenasUmaVez',
      () async {
        final fake = SeletorFotoPerfilFake(cancelarProximaSelecao: true);

        expect(await fake.selecionarFotoComoDataUri(), isNull);
        expect(await fake.selecionarFotoComoDataUri(), isNull);
        expect(fake.totalSelecoesConcluidas, 0);
      },
    );

    test(
      'lança erro determinístico configurado em erroSimulado',
      () async {
        final fake = SeletorFotoPerfilFake(
          erroSimulado: StateError('Falha determinística ao abrir galeria'),
        );

        await expectLater(
          fake.selecionarFotoComoDataUri(),
          throwsA(isA<StateError>()),
        );
        await expectLater(
          () => fake.converterBytesParaWebp(Uint8List.fromList([1])),
          throwsA(isA<StateError>()),
        );
        expect(fake.totalChamadas, 1);
        expect(fake.totalSelecoesConcluidas, 0);
      },
    );
  });
}
