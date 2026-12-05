// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter_test/flutter_test.dart';
import 'seletor_foto_perfil_fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SeletorFotoPerfilFake', () {
    test(
      'retorna Data URI WebP decodificável pela engine gráfica do Flutter por padrão e incrementa contador',
      () async {
        final fake = SeletorFotoPerfilFake();

        final dataUri = await fake.selecionarFotoComoDataUri();

        expect(dataUri, isNotNull);
        expect(dataUri, startsWith('data:image/webp;base64,'));
        expect(fake.totalSelecoesConcluidas, 1);
        expect(fake.totalChamadas, 1);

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

        final primeira = await fake.selecionarFotoComoDataUri();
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
        expect(fake.totalChamadas, 1);
        expect(fake.totalSelecoesConcluidas, 0);
      },
    );
  });
}
