// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/navigation/arvore_navegacao.dart';

void main() {
  group('Nós de Contexto de Pico (nos_pico.dart)', () {
    const raiz = HomeNode();

    test('PicoNode preserva parâmetros em copyWithMergedAncestor e diferencia cragId', () {
      const ancestral = PicoNode(
        cragId: 'serra_cipo',
        parent: raiz,
      );
      const atualizado = PicoNode(
        cragId: 'serra_cipo',
        scrollToMapaGeral: true,
        returnToSetorNome: 'Vale',
        parent: ancestral,
      );
      const outroPico = PicoNode(
        cragId: 'pedra_rachada',
        parent: raiz,
      );

      expect(atualizado.isSameNode(ancestral), isTrue);
      expect(atualizado.isSameNode(outroPico), isFalse);
      expect(atualizado.isSameNode(raiz), isFalse);

      final mesclado = atualizado.copyWithMergedAncestor(ancestral) as PicoNode;
      expect(mesclado.parent, same(raiz));
      expect(mesclado.scrollToMapaGeral, isTrue);
      expect(mesclado.returnToSetorNome, equals('Vale'));
      expect(mesclado.rotuloAmigavel, equals('Pico (serra_cipo)'));
      expect(mesclado.obterCaminhoCurto(), equals('Início -> Pico (serra_cipo)'));
      expect(mesclado.toString(), isNot(equals(outroPico.toString())));
    });

    test('SetoresNode e IndiceEscaladasNode geram chaves toString únicas por cragId e mesclam modalidadeInicial', () {
      const setoresA = SetoresNode(
        cragId: 'pico_a',
        modalidadeInicial: 'Boulder',
        parent: raiz,
      );
      const setoresASemModalidade = SetoresNode(
        cragId: 'pico_a',
        parent: setoresA,
      );
      const setoresB = SetoresNode(
        cragId: 'pico_b',
        parent: raiz,
      );

      expect(setoresA.isSameNode(setoresASemModalidade), isTrue);
      expect(setoresA.isSameNode(setoresB), isFalse);
      expect(setoresA.toString(), contains('pico_a'));
      expect(setoresA.toString(), isNot(equals(setoresB.toString())));
      expect(setoresA.rotuloAmigavel, equals('Setores & Escaladas'));
      expect(
        setoresA.obterCaminhoCurto(),
        equals('Início -> Pico (pico_a) -> Setores & Escaladas'),
      );

      final setoresMesclado =
          setoresASemModalidade.copyWithMergedAncestor(setoresA) as SetoresNode;
      expect(setoresMesclado.modalidadeInicial, equals('Boulder'));
      expect(setoresMesclado.parent, same(raiz));

      const indiceA = IndiceEscaladasNode(
        cragId: 'pico_a',
        modalidadeInicial: 'Esportiva',
        parent: raiz,
      );
      const indiceASemModalidade = IndiceEscaladasNode(
        cragId: 'pico_a',
        parent: indiceA,
      );
      const indiceB = IndiceEscaladasNode(
        cragId: 'pico_b',
        parent: raiz,
      );

      expect(indiceA.toString(), contains('pico_a'));
      expect(indiceA.toString(), isNot(equals(indiceB.toString())));
      expect(indiceA.rotuloAmigavel, equals('Índice de Escaladas'));
      expect(
        indiceA.obterCaminhoCurto(),
        equals('Início -> Pico (pico_a) -> Índice de Escaladas'),
      );
      final indiceMesclado = indiceASemModalidade
          .copyWithMergedAncestor(indiceA) as IndiceEscaladasNode;
      expect(indiceMesclado.modalidadeInicial, equals('Esportiva'));
    });

    test('SetorNode, GrupoNode e ViaNode validam igualdade, caminhos curtos e fusão com ancestral', () {
      const grupoA = GrupoNode(
        grupoNome: 'Grupo Norte',
        cragId: 'pico_a',
        parent: raiz,
      );
      const grupoB = GrupoNode(
        grupoNome: 'Grupo Sul',
        cragId: 'pico_a',
        parent: raiz,
      );
      expect(grupoA.isSameNode(grupoB), isFalse);
      expect(grupoA.isSameNode(raiz), isFalse);
      expect(grupoA.rotuloAmigavel, equals('Grupo (Grupo Norte)'));
      expect(
        grupoA.obterCaminhoCurto(),
        equals('Início -> Pico (pico_a) -> Grupo (Grupo Norte)'),
      );
      expect(
        (grupoA.copyWithMergedAncestor(grupoA) as GrupoNode).parent,
        same(raiz),
      );
      expect(grupoA.toString(), contains('Grupo Norte'));

      const setorAncestral = SetorNode(
        setorNome: 'Falésia',
        grupoNome: 'Grupo Norte',
        scrollToEscaladaNome: 'Via Antiga',
        cragId: 'pico_a',
        parent: grupoA,
      );
      const setorNovoSemScroll = SetorNode(
        setorNome: 'Falésia',
        grupoNome: 'Grupo Norte',
        cragId: 'pico_a',
        parent: setorAncestral,
      );
      const setorNovoComScroll = SetorNode(
        setorNome: 'Falésia',
        grupoNome: 'Grupo Norte',
        scrollToEscaladaNome: 'Via Nova',
        cragId: 'pico_a',
        parent: setorAncestral,
      );
      const setorSemGrupo = SetorNode(
        setorNome: 'Isolado',
        cragId: 'pico_a',
        parent: raiz,
      );

      expect(setorAncestral.isSameNode(setorNovoSemScroll), isTrue);
      expect(setorAncestral.isSameNode(setorSemGrupo), isFalse);
      expect(setorAncestral.isSameNode(raiz), isFalse);
      expect(setorAncestral.rotuloAmigavel, equals('Setor (Falésia)'));
      expect(
        setorAncestral.obterCaminhoCurto(),
        equals('Início -> Pico (pico_a) -> Grupo (Grupo Norte) -> Setor (Falésia)'),
      );
      expect(
        setorSemGrupo.obterCaminhoCurto(),
        equals('Início -> Pico (pico_a) -> Setor (Isolado)'),
      );
      expect(
        (setorNovoSemScroll.copyWithMergedAncestor(setorAncestral) as SetorNode)
            .scrollToEscaladaNome,
        equals('Via Antiga'),
      );
      expect(
        (setorNovoComScroll.copyWithMergedAncestor(setorAncestral) as SetorNode)
            .scrollToEscaladaNome,
        equals('Via Nova'),
      );

      const viaComGrupo = ViaNode(
        escaladaNome: 'Aresta Clássica',
        setorNome: 'Falésia',
        grupoNome: 'Grupo Norte',
        cragId: 'pico_a',
        parent: setorAncestral,
      );
      const viaSoSetor = ViaNode(
        escaladaNome: 'Aresta Clássica',
        setorNome: 'Falésia',
        cragId: 'pico_a',
        parent: setorSemGrupo,
      );
      const viaDireta = ViaNode(
        escaladaNome: 'Aresta Clássica',
        cragId: 'pico_a',
        parent: raiz,
      );

      expect(viaComGrupo.isSameNode(viaSoSetor), isFalse);
      expect(viaComGrupo.isSameNode(raiz), isFalse);
      expect(viaComGrupo.rotuloAmigavel, equals('Via (Aresta Clássica)'));
      expect(
        viaComGrupo.obterCaminhoCurto(),
        equals(
          'Início -> Pico (pico_a) -> Grupo (Grupo Norte) -> Setor (Falésia) -> Via (Aresta Clássica)',
        ),
      );
      expect(
        viaSoSetor.obterCaminhoCurto(),
        equals('Início -> Pico (pico_a) -> Setor (Falésia) -> Via (Aresta Clássica)'),
      );
      expect(
        viaDireta.obterCaminhoCurto(),
        equals('Início -> Pico (pico_a) -> Via (Aresta Clássica)'),
      );
      expect(
        (viaComGrupo.copyWithMergedAncestor(viaComGrupo) as ViaNode).parent,
        same(setorAncestral),
      );
      expect(viaComGrupo.toString(), contains('Aresta Clássica'));
    });

    test('Subpáginas do Pico (Regras, ExplorarLocal, Comunidade, Apoie e GPS) possuem chaves toString únicas por cragId', () {
      const regrasA = RegrasPicoNode(cragId: 'pico_a', parent: raiz);
      const regrasB = RegrasPicoNode(cragId: 'pico_b', parent: raiz);
      expect(regrasA.toString(), contains('pico_a'));
      expect(regrasA.toString(), isNot(equals(regrasB.toString())));
      expect(regrasA.rotuloAmigavel, equals('Regras e recomendações'));
      expect(regrasA.obterCaminhoCurto(), equals('Início -> Pico (pico_a) -> Regras'));
      expect(regrasA.copyWithMergedAncestor(regrasA).parent, same(raiz));

      const explorarA = ExplorarLocalNode(cragId: 'pico_a', parent: raiz);
      const explorarB = ExplorarLocalNode(cragId: 'pico_b', parent: raiz);
      expect(explorarA.toString(), contains('pico_a'));
      expect(explorarA.toString(), isNot(equals(explorarB.toString())));
      expect(explorarA.rotuloAmigavel, equals('Explorar Local'));
      expect(
        explorarA.obterCaminhoCurto(),
        equals('Início -> Pico (pico_a) -> Explorar Local'),
      );
      expect(explorarA.copyWithMergedAncestor(explorarA).parent, same(raiz));

      const comunidadeA = ComunidadePicoNode(cragId: 'pico_a', parent: raiz);
      const comunidadeB = ComunidadePicoNode(cragId: 'pico_b', parent: raiz);
      expect(comunidadeA.toString(), contains('pico_a'));
      expect(comunidadeA.toString(), isNot(equals(comunidadeB.toString())));
      expect(comunidadeA.rotuloAmigavel, equals('Comunidade'));
      expect(
        comunidadeA.obterCaminhoCurto(),
        equals('Início -> Pico (pico_a) -> Comunidade'),
      );
      expect(comunidadeA.copyWithMergedAncestor(comunidadeA).parent, same(raiz));

      const apoieA = ApoiePicoNode(cragId: 'pico_a', parent: raiz);
      const apoieB = ApoiePicoNode(cragId: 'pico_b', parent: raiz);
      expect(apoieA.toString(), contains('pico_a'));
      expect(apoieA.toString(), isNot(equals(apoieB.toString())));
      expect(apoieA.rotuloAmigavel, equals('Apoie'));
      expect(apoieA.obterCaminhoCurto(), equals('Início -> Pico (pico_a) -> Apoie'));
      expect(apoieA.copyWithMergedAncestor(apoieA).parent, same(raiz));

      const gpsA = GPSNode(cragId: 'pico_a', parent: raiz);
      const gpsB = GPSNode(cragId: 'pico_b', parent: raiz);
      expect(gpsA.toString(), equals('GPSNode(pico_a)'));
      expect(gpsA.toString(), isNot(equals(gpsB.toString())));
      expect(gpsA.rotuloAmigavel, equals('GPS'));
      expect(gpsA.obterCaminhoCurto(), equals('Início -> Pico (pico_a) -> GPS'));
      expect(gpsA.copyWithMergedAncestor(gpsA).parent, same(raiz));
    });
  });
}
