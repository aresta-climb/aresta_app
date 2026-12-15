// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/navigation/arvore_navegacao.dart';

void main() {
  group('Nós Modais e de Carrossel (nos_modais.dart)', () {
    const raiz = HomeNode();

    test('TextNode diferencia cragId e title em isSameNode e toString', () {
      const textoPicoA = TextNode(
        title: 'Regras de Acesso',
        content: 'Conteúdo A',
        cragId: 'pico_a',
        icon: Icons.warning_amber_rounded,
        parent: raiz,
      );
      const textoPicoAAtualizado = TextNode(
        title: 'Regras de Acesso',
        content: 'Conteúdo A2',
        cragId: 'pico_a',
        parent: textoPicoA,
      );
      const textoPicoB = TextNode(
        title: 'Regras de Acesso',
        content: 'Conteúdo B',
        cragId: 'pico_b',
        parent: raiz,
      );

      expect(textoPicoA.isSameNode(textoPicoAAtualizado), isTrue);
      expect(textoPicoA.isSameNode(textoPicoB), isFalse);
      expect(textoPicoA.isSameNode(raiz), isFalse);
      expect(textoPicoA.toString(), contains('pico_a'));
      expect(textoPicoA.toString(), isNot(equals(textoPicoB.toString())));
      expect(textoPicoA.rotuloAmigavel, equals('Texto (Regras de Acesso)'));
      expect(
        textoPicoA.obterCaminhoCurto(),
        equals('Início -> Texto (Regras de Acesso)'),
      );

      final mesclado =
          textoPicoAAtualizado.copyWithMergedAncestor(textoPicoA) as TextNode;
      expect(mesclado.parent, same(raiz));
      expect(mesclado.content, equals('Conteúdo A2'));
    });


    test('ControlesNode diferencia cragId, mescla com ancestral e formata caminho curto', () {
      const controlesA = ControlesNode(cragId: 'pico_a', parent: raiz);
      const controlesSemId = ControlesNode(parent: controlesA);
      const controlesB = ControlesNode(cragId: 'pico_b', parent: raiz);

      expect(controlesA.isSameNode(controlesB), isFalse);
      expect(controlesA.isSameNode(raiz), isFalse);
      expect(controlesA.rotuloAmigavel, equals('Filtros e Ordenação'));
      expect(
        controlesA.obterCaminhoCurto(),
        equals('Início -> Filtros e Ordenação'),
      );
      expect(controlesA.toString(), equals('ControlesNode(pico_a)'));

      const controlesSemPai = ControlesNode(cragId: 'pico_a', parent: null);
      expect(
        controlesSemPai.obterCaminhoCurto(),
        equals('Início -> Filtros e Ordenação'),
      );

      final mesclado =
          controlesSemId.copyWithMergedAncestor(controlesA) as ControlesNode;
      expect(mesclado.cragId, equals('pico_a'));
      expect(mesclado.parent, same(raiz));
    });
  });
}
