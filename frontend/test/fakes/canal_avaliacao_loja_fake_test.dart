// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/avaliacao_loja/canal_avaliacao_loja.dart';

import 'canal_avaliacao_loja_fake.dart';

void main() {
  group('CanalAvaliacaoLojaFake', () {
    test('simula ambiente de teste, retorno solicitado, indisponivel e erro com contadores determinísticos', () async {
      final fake = CanalAvaliacaoLojaFake();

      expect(await fake.estaEmAmbienteTeste(), isFalse);
      expect(fake.chamadasAmbienteTeste, 1);

      final r1 = await fake.solicitarAvaliacaoNativa();
      expect(r1.status, StatusAvaliacaoLojaNativa.solicitado);
      expect(fake.chamadasSolicitar, 1);

      fake.ambienteTeste = true;
      expect(await fake.estaEmAmbienteTeste(), isTrue);

      fake.resultadoSolicitacao = const ResultadoAvaliacaoLojaNativa.indisponivel(
        codigoErro: 'play_store_indisponivel',
        mensagemErro: 'Sem Google Play',
      );
      final r2 = await fake.solicitarAvaliacaoNativa();
      expect(r2.status, StatusAvaliacaoLojaNativa.indisponivel);
      expect(r2.codigoErro, 'play_store_indisponivel');

      fake.resultadoSolicitacao = const ResultadoAvaliacaoLojaNativa.erro(
        codigoErro: 'INTERNAL_ERROR',
        mensagemErro: 'Falha simulada',
      );
      final r3 = await fake.solicitarAvaliacaoNativa();
      expect(r3.status, StatusAvaliacaoLojaNativa.erro);
      expect(r3.mensagemErro, 'Falha simulada');

      fake.aoSolicitar = () async => const ResultadoAvaliacaoLojaNativa.solicitado();
      final r4 = await fake.solicitarAvaliacaoNativa();
      expect(r4.status, StatusAvaliacaoLojaNativa.solicitado);
      expect(fake.chamadasSolicitar, 4);
    });
  });
}
