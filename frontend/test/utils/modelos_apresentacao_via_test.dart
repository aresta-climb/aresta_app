// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/data/modelos/interacao_via.dart';
import 'package:frontend/utils/modelos_apresentacao_via.dart';

void main() {
  test(
    'ApresentacaoConsensoGrauVia.deConsenso exige mínimo de 3 votos para exibir grau comunitário e faixas estáticas',
    () {
      // ignore: prefer_const_constructors
      final semVotos = ApresentacaoConsensoGrauVia.semVotos();
      expect(semVotos.possuiVotos, isFalse);
      expect(semVotos.rotuloEstadoSemConsenso, 'Sem votos');

      final vazio = ApresentacaoConsensoGrauVia.deConsenso(
        const ConsensoGrauVia.vazio(),
        codigoGrauOficial: GrauVia_GrauVia.BR_7A.value,
        ehBoulder: false,
      );
      expect(vazio.possuiVotos, isFalse);
      expect(vazio.grauSugerido, isNull);
      expect(vazio.rotuloEstadoSemConsenso, 'Sem votos');
      expect(vazio.subtituloTendencia, 'Registre sua ascensão para avaliar');
      expect(vazio.faixasDistribuicao, isEmpty);

      // Com 1 ou 2 votos (< 3), oculta o grau sugerido e exibe consenso em formação
      final apenasUmVoto = ApresentacaoConsensoGrauVia.deConsenso(
        const ConsensoGrauVia(
          grauSugerido: '7b',
          totalVotos: 1,
          distribuicaoDeltas: {1: 1},
        ),
        codigoGrauOficial: GrauVia_GrauVia.BR_7A.value,
        ehBoulder: false,
      );
      expect(apenasUmVoto.possuiVotos, isFalse);
      expect(apenasUmVoto.grauSugerido, isNull);
      expect(apenasUmVoto.rotuloEstadoSemConsenso, 'Em formação');
      expect(apenasUmVoto.subtituloTendencia, 'Mínimo de 3 votos (1/3)');
      expect(apenasUmVoto.faixasDistribuicao, isEmpty);

      final apenasDoisVotos = ApresentacaoConsensoGrauVia.deConsenso(
        const ConsensoGrauVia(
          grauSugerido: '7b',
          totalVotos: 2,
          distribuicaoDeltas: {1: 2},
        ),
        codigoGrauOficial: GrauVia_GrauVia.BR_7A.value,
        ehBoulder: false,
      );
      expect(apenasDoisVotos.possuiVotos, isFalse);
      expect(apenasDoisVotos.grauSugerido, isNull);
      expect(apenasDoisVotos.rotuloEstadoSemConsenso, 'Em formação');
      expect(apenasDoisVotos.subtituloTendencia, 'Mínimo de 3 votos (2/3)');
      expect(apenasDoisVotos.faixasDistribuicao, isEmpty);

      // Exatamente no limiar de 3 votos, desbloqueia grau sugerido e barras de distribuição
      final exatamenteTresVotos = ApresentacaoConsensoGrauVia.deConsenso(
        const ConsensoGrauVia(
          grauSugerido: '7a',
          totalVotos: 3,
          distribuicaoDeltas: {0: 3},
        ),
        codigoGrauOficial: GrauVia_GrauVia.BR_7A.value,
        ehBoulder: false,
      );
      expect(exatamenteTresVotos.possuiVotos, isTrue);
      expect(exatamenteTresVotos.grauSugerido, '7a');
      expect(exatamenteTresVotos.rotuloEstadoSemConsenso, isEmpty);
      expect(exatamenteTresVotos.faixasDistribuicao, hasLength(5));

      // A partir de 3 votos, revela o grau sugerido e a distribuição estática
      final apresentacao = ApresentacaoConsensoGrauVia.deConsenso(
        const ConsensoGrauVia(
          grauSugerido: '7b',
          totalVotos: 10,
          distribuicaoDeltas: {-1: 1, 0: 2, 1: 7},
        ),
        codigoGrauOficial: GrauVia_GrauVia.BR_7A.value,
        ehBoulder: false,
      );

      expect(apresentacao.possuiVotos, isTrue);
      expect(apresentacao.grauSugerido, '7b');
      expect(apresentacao.rotuloEstadoSemConsenso, isEmpty);
      expect(apresentacao.votosSuaves, 1);
      expect(apresentacao.votosJustos, 2);
      expect(apresentacao.votosDuros, 7);
      expect(apresentacao.faixasDistribuicao, hasLength(5));
      expect(
        apresentacao.faixasDistribuicao.firstWhere((f) => f.delta == 1).ehModa,
        isTrue,
      );

      final semDeltas = ApresentacaoConsensoGrauVia.deConsenso(
        const ConsensoGrauVia(grauSugerido: '7b', totalVotos: 3),
        codigoGrauOficial: null,
        ehBoulder: false,
      );
      expect(semDeltas.possuiVotos, isTrue);
      expect(semDeltas.subtituloTendencia, '3 avaliações');
    },
  );

  test(
    'EstadoCroquiVia.resolver mapeia miniaturas próprias, mapas de setor referenciados e rótulo da linha',
    () {
      final viaPropria = Escalada(
        viaEsportiva: ViaEsportiva(nome: 'Via Própria'),
        mapas: [
          Mapa(
            caminhoImagemMapa: 'mapas/proprio.webp',
            larguraMapa: 1000,
            alturaMapa: 500,
          ),
        ],
      );

      final semPico = EstadoCroquiVia.resolver(
        escalada: viaPropria,
        setor: Setor(nome: 'Setor Sol'),
        grupo: Grupo(nome: 'Grupo Leste'),
      );
      expect(semPico.possuiCroqui, isTrue);
      expect(semPico.aspectRatioMiniatura, 2.0);
      expect(semPico.itensCarrosselMiniatura.single.setorContextNome, 'Setor Sol');
      expect(semPico.itensCarrosselMiniatura.single.grupoContextNome, 'Grupo Leste');

      final viaNoMapaSetor = Escalada(
        uid: 'viaSetorFoto01',
        viaEsportiva: ViaEsportiva(nome: 'Esticãozinho'),
      );
      final mapaDoSetor = Mapa(
        caminhoImagemMapa: 'mapas/setor_onca.webp',
        larguraMapa: 1200,
        alturaMapa: 800,
        pontosDeInteresse: [
          Mapa_PontoDeInteresse(uid: 'pt4', rotulo: '4'),
        ],
        referencias: [
          Mapa_Referencia(alvoUid: 'viaSetorFoto01', pontosUids: ['pt4']),
        ],
      );
      final setorOnca = Setor(
        uid: 'setorOncaUid01',
        nome: 'Setor Onça',
        escaladas: [viaNoMapaSetor],
        mapas: [mapaDoSetor],
      );
      final pico = Pico(
        nome: 'Serra do Cipó',
        setoresOuGrupos: [
          SetorOuGrupo(setor: ArquivoSetor(conteudo: setorOnca)),
        ],
      );
      final resolvidoSetor = EstadoCroquiVia.resolver(
        escalada: viaNoMapaSetor,
        pico: pico,
        setor: setorOnca,
      );
      expect(resolvidoSetor.possuiCroqui, isTrue);
      expect(resolvidoSetor.mapasMiniatura, hasLength(1));
      expect(resolvidoSetor.possuiMapaExclusivoEscalada, isFalse);
      expect(resolvidoSetor.exibirMiniaturaDestaque, isFalse);
      expect(resolvidoSetor.aspectRatioMiniatura, 1.5);
      expect(resolvidoSetor.rotuloLinhaNoMapa, '4');

      // Referência em mapa sem dimensões positivas preserva navegação sem miniatura
      final mapaSemDimensao = Mapa(
        caminhoImagemMapa: 'mapas/sem_dim.webp',
        larguraMapa: 0,
        alturaMapa: 0,
        referencias: [Mapa_Referencia(alvoUid: 'viaSetorFoto01')],
      );
      final setorSemDim = Setor(
        nome: 'Setor Sem Dim',
        escaladas: [viaNoMapaSetor],
        mapas: [mapaSemDimensao],
      );
      final resolvidoSemDim = EstadoCroquiVia.resolver(
        escalada: viaNoMapaSetor,
        pico: Pico(
          nome: 'Pico',
          setoresOuGrupos: [
            SetorOuGrupo(setor: ArquivoSetor(conteudo: setorSemDim)),
          ],
        ),
        setor: setorSemDim,
      );
      expect(resolvidoSemDim.mapasMiniatura, isEmpty);
      expect(resolvidoSemDim.itensNavegacaoCroqui, hasLength(1));
    },
  );
}
