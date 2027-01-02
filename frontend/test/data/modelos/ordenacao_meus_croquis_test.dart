// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/ordenacao_meus_croquis.dart';

class _ItemTeste {
  final String id;
  final String titulo;
  final int? tamanhoBytes;

  const _ItemTeste(this.id, this.titulo, [this.tamanhoBytes]);
}

void main() {
  group('OrdenacaoMeusCroquis e normalizarChaveOrdenacaoTexto', () {
    test('normaliza diacríticos NFC e NFD, espaços e caixa para comparação alfabética', () {
      expect(
        normalizarChaveOrdenacaoTexto('  Águas   Claras — Cipó '),
        equals('aguas claras — cipo'),
      );
      // Unicode NFD incluindo os limites exatos U+0300 e U+036F (preservando U+02FF e U+0370 fora da faixa)
      expect(
        normalizarChaveOrdenacaoTexto('E\u0300A\u0301c\u0327a\u0303o\u036F'),
        equals('eacao'),
      );
      expect(
        normalizarChaveOrdenacaoTexto('\u02FFx\u0370'),
        equals('\u02ffx\u0371'),
      );
      expect(normalizarChaveOrdenacaoTexto(''), isEmpty);
    });

    test('recentes preserva a ordem original recebida de picosBaixados', () {
      const itens = [
        _ItemTeste('z', 'Zebra', 100),
        _ItemTeste('a', 'Águas Claras', 500),
        _ItemTeste('c', 'Cipó', null),
      ];

      final ordenados = ordenarItensMeusCroquis<_ItemTeste>(
        itens: itens,
        ordenacao: OrdenacaoMeusCroquis.recentes,
        obterId: (i) => i.id,
        obterTitulo: (i) => i.titulo,
        obterTamanhoBytes: (i) => i.tamanhoBytes,
      );

      expect(ordenados.map((i) => i.id).toList(), equals(['z', 'a', 'c']));
    });

    test('maiorTamanho ordena decrescente por bytes colocando tamanhos nulos/não-positivos ao final com desempate alfabético', () {
      const itens = [
        _ItemTeste('sem_2', 'Zebra Experimental', null),
        _ItemTeste('pequeno', 'Itatiaia', 850 * 1024),
        _ItemTeste('empate_b', ' Serra do Cipó ', 40 * 1024 * 1024),
        _ItemTeste('sem_1', 'Águas Claras Experimental', 0),
        _ItemTeste('empate_a', 'Águas Claras', 40 * 1024 * 1024),
      ];

      final ordenados = ordenarItensMeusCroquis<_ItemTeste>(
        itens: itens,
        ordenacao: OrdenacaoMeusCroquis.maiorTamanho,
        obterId: (i) => i.id,
        obterTitulo: (i) => i.titulo,
        obterTamanhoBytes: (i) => i.tamanhoBytes,
      );

      expect(
        ordenados.map((i) => i.id).toList(),
        equals(['empate_a', 'empate_b', 'pequeno', 'sem_1', 'sem_2']),
      );
    });

    test('alfabetica ordena crescente sem diacríticos com desempate determinístico por id', () {
      const itens = [
        _ItemTeste('id_2', 'Serra do Cipó'),
        _ItemTeste('id_3', 'Águas Claras'),
        _ItemTeste('id_1', 'aguas claras'),
        _ItemTeste('id_4', 'Baú'),
      ];

      final ordenados = ordenarItensMeusCroquis<_ItemTeste>(
        itens: itens,
        ordenacao: OrdenacaoMeusCroquis.alfabetica,
        obterId: (i) => i.id,
        obterTitulo: (i) => i.titulo,
        obterTamanhoBytes: (i) => i.tamanhoBytes,
      );

      expect(
        ordenados.map((i) => i.id).toList(),
        equals(['id_1', 'id_3', 'id_4', 'id_2']),
      );
    });
  });
}
