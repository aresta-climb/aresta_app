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

    test('MapasCarrosselNode inclui cragId na chave toString e preserva imageProviderOverride ao mesclar', () {
      const overrideImg = AssetImage('assets/teste.png');
      const mapas = [
        CarrosselItemData(
          mapaCaminhoImagem: 'imagens/mapa_setor.webp',
          setorContextNome: 'Vale',
          grupoContextNome: 'Norte',
          escaladaContextNome: 'Via 1',
          initialSelectedId: 'm1',
        ),
      ];
      const carrosselA = MapasCarrosselNode(
        cragId: 'pico_a',
        initialIndex: 0,
        mapas: mapas,
        imageProviderOverride: overrideImg,
        parent: raiz,
      );
      const carrosselB = MapasCarrosselNode(
        cragId: 'pico_b',
        initialIndex: 0,
        mapas: mapas,
        parent: raiz,
      );
      const carrosselAIndiceNovo = MapasCarrosselNode(
        cragId: 'pico_a',
        initialIndex: 1,
        mapas: mapas,
        parent: carrosselA,
      );
      const carrosselVazioA = MapasCarrosselNode(
        cragId: 'pico_a',
        initialIndex: 0,
        mapas: [],
        parent: raiz,
      );
      const carrosselVazioA2 = MapasCarrosselNode(
        cragId: 'pico_a',
        initialIndex: 0,
        mapas: [],
        parent: raiz,
      );

      expect(carrosselA.isSameNode(carrosselAIndiceNovo), isTrue);
      expect(carrosselA.isSameNode(carrosselB), isFalse);
      expect(carrosselA.isSameNode(raiz), isFalse);
      expect(carrosselVazioA.isSameNode(carrosselVazioA2), isTrue);
      expect(carrosselA.toString(), contains('pico_a'));
      expect(carrosselA.toString(), isNot(equals(carrosselB.toString())));
      expect(carrosselA.rotuloAmigavel, equals('Mapa'));
      expect(carrosselA.obterCaminhoCurto(), equals('Início -> Mapa'));

      final carrosselSemPai = MapasCarrosselNode(
        cragId: 'pico_a',
        initialIndex: 0,
        mapas: mapas,
        parent: null,
      );
      expect(
        carrosselSemPai.obterCaminhoCurto(),
        equals('Início -> Pico (pico_a) -> Mapa'),
      );

      final mesclado = carrosselAIndiceNovo.copyWithMergedAncestor(carrosselA)
          as MapasCarrosselNode;
      expect(mesclado.initialIndex, equals(1));
      expect(mesclado.imageProviderOverride, same(overrideImg));
      expect(mesclado.parent, same(raiz));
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

    test('expõe cragIdAssociado para TextNode, MapasCarrosselNode e ControlesNode', () {
      const texto = TextNode(
        title: 'Acesso',
        content: 'Trilha',
        cragId: 'pico_a',
        parent: raiz,
      );
      const carrossel = MapasCarrosselNode(
        cragId: 'pico_a',
        initialIndex: 0,
        mapas: [],
        parent: raiz,
      );
      const controlesComId = ControlesNode(cragId: 'pico_a', parent: raiz);
      const controlesSemId = ControlesNode(parent: raiz);

      expect(texto.cragIdAssociado, equals('pico_a'));
      expect(carrossel.cragIdAssociado, equals('pico_a'));
      expect(controlesComId.cragIdAssociado, equals('pico_a'));
      expect(controlesSemId.cragIdAssociado, isNull);
    });

    test(
      'MapasCarrosselNode inclui caminho relativo completo em toString e preserva ViaNode intermediário em isSameNode',
      () {
        const mapaPastaA = MapasCarrosselNode(
          cragId: 'pico_a',
          initialIndex: 0,
          mapas: [CarrosselItemData(mapaCaminhoImagem: 'setor_a/mapa.webp')],
          parent: raiz,
        );
        const mapaPastaB = MapasCarrosselNode(
          cragId: 'pico_a',
          initialIndex: 0,
          mapas: [CarrosselItemData(mapaCaminhoImagem: 'setor_b/mapa.webp')],
          parent: raiz,
        );
        expect(mapaPastaA.toString(), contains('setor_a/mapa.webp'));
        expect(mapaPastaA.toString(), isNot(equals(mapaPastaB.toString())));
        expect(mapaPastaA.isSameNode(mapaPastaB), isFalse);

        // Fluxo Setor -> Mapa (sem foco em via) -> Via -> Mapa (focado na Via 1): preserva ViaNode na pilha!
        const noSetor = SetorNode(
          cragId: 'pico_a',
          setorNome: 'Vale',
          parent: PicoNode(cragId: 'pico_a', parent: raiz),
        );
        const mapaDoSetor = MapasCarrosselNode(
          cragId: 'pico_a',
          initialIndex: 0,
          mapas: [
            CarrosselItemData(
              mapaCaminhoImagem: 'setor_a/mapa.webp',
              setorContextNome: 'Vale',
            ),
          ],
          parent: noSetor,
        );
        const noVia = ViaNode(
          cragId: 'pico_a',
          setorNome: 'Vale',
          escaladaNome: 'Via 1',
          parent: mapaDoSetor,
        );
        const mapaDaVia = MapasCarrosselNode(
          cragId: 'pico_a',
          initialIndex: 0,
          mapas: [
            CarrosselItemData(
              mapaCaminhoImagem: 'setor_a/mapa.webp',
              setorContextNome: 'Vale',
              escaladaContextNome: 'Via 1',
            ),
          ],
          parent: noVia,
        );

        expect(mapaDoSetor.isSameNode(mapaDaVia), isFalse);
        final arvore = const ArvoreNavegacao(noAtual: noVia).navegarPara(mapaDaVia);
        expect(arvore.noAtual.parent, isA<ViaNode>());
      },
    );
  });
}
