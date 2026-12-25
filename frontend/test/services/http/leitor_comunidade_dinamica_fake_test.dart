// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/dinamico.pb.dart';
import 'leitor_comunidade_dinamica_fake.dart';

void main() {
  group('LeitorComunidadeDinamicaFake', () {
    test(
      'armazena pacotes por pico, notifica ouvintes ao atualizar índice/comunidade e remove pacote quando nulo',
      () async {
        final comunidade = ComunidadePico(
          picoId: 'serra_cipo',
          geradoEm: '2026-12-24T05:00:00Z',
        );
        final fake = LeitorComunidadeDinamicaFake(
          pacotesIniciais: {'serra_cipo': comunidade},
        );
        addTearDown(fake.dispose);

        var notificacoes = 0;
        fake.addListener(() => notificacoes++);

        expect(await fake.obterComunidadePico('serra_cipo'), same(comunidade));
        expect(fake.consultas, equals(['serra_cipo']));

        final indice = IndiceDinamico(geradoEm: '2026-12-24T05:10:00Z');
        fake.definirIndice(indice);
        expect(fake.indiceAtual, same(indice));
        expect(notificacoes, equals(1));

        fake.definirComunidadePico('serra_cipo', null);
        expect(await fake.obterComunidadePico('serra_cipo'), isNull);
        expect(notificacoes, equals(2));
      },
    );

    test('propaga erroSimulado deterministicamente ao consultar comunidade', () {
      final fake = LeitorComunidadeDinamicaFake()
        ..erroSimulado = StateError('falha simulada');
      addTearDown(fake.dispose);

      expect(
        () => fake.obterComunidadePico('serra_cipo'),
        throwsA(isA<StateError>()),
      );
    });
  });
}
