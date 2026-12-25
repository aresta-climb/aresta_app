// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pbenum.dart';
import 'package:frontend/data/modelos/interacao_via.dart';
import 'package:frontend/data/modelos/item_fila_interacao.dart';
import 'package:frontend/data/modelos/tipo_ascensao.dart';

void main() {
  const pico = 'serra_do_cipo';
  const via = 'viaConsolida01';
  const autorA = 'autConsolida01';
  const autorB = 'autConsolida02';

  group('ConsolidadorInteracoesFila', () {
    test('consolida votos, comentários e alertas propagando picoId e deduplicando confirmações', () {
      final dados = consolidarItensFilaEmDadosComunidade(
        [
          ItemFilaInteracao.votoGrau(
            picoId: pico,
            autorIdPublico: autorA,
            autorNomePublico: 'Ana',
            escaladaUid: via,
            deltaGrau: 1,
            tipoAscensao: TipoAscensao.aVista,
            criadoEm: DateTime.utc(2026, 12, 1, 10),
          ),
          ItemFilaInteracao.comentario(
            id: 'com-1',
            picoId: pico,
            autorIdPublico: autorA,
            autorNomePublico: 'Ana',
            escaladaUid: via,
            textoComentario: 'Agarra boa na esquerda',
            criadoEm: DateTime.utc(2026, 12, 1, 11),
          ),
          ItemFilaInteracao.alertaSeguranca(
            picoId: pico,
            autorIdPublico: autorA,
            autorNomePublico: 'Ana',
            escaladaUid: via,
            alertaAlvoUid: 'altConsolida01',
            categoriaAlerta: CategoriaAlertaSeguranca.fauna,
            detalhe: 'Vespas',
            criadoEm: DateTime.utc(2026, 12, 1, 12),
          ),
          ItemFilaInteracao.confirmacaoAlerta(
            picoId: pico,
            autorIdPublico: autorB,
            autorNomePublico: 'Beto',
            escaladaUid: via,
            alertaAlvoUid: 'altConsolida01',
            alertaAtivo: true,
            criadoEm: DateTime.utc(2026, 12, 1, 13),
          ),
        ],
        codigoGrauOficial: GrauVia_GrauVia.BR_7A.value,
        ehBoulder: false,
      );

      expect(dados.consensoGrau.totalVotos, 1);
      expect(dados.comentarios.single.texto, 'Agarra boa na esquerda');
      expect(dados.alertasAtivos.single.picoId, pico);
      expect(dados.alertasAtivos.single.confirmacoesAtivas, 2);
    });

    test('ordena alertas contribuídos pelo autor com ativos primeiro e distingue papel', () {
      final alertas = consolidarAlertasContribuidosPeloAutor(
        [
          ItemFilaInteracao.alertaSeguranca(
            picoId: pico,
            autorIdPublico: autorA,
            autorNomePublico: 'Ana',
            escaladaUid: via,
            alertaAlvoUid: 'altResolvido01',
            categoriaAlerta: CategoriaAlertaSeguranca.fauna,
            criadoEm: DateTime.utc(2026, 12, 1, 10),
          ),
          ItemFilaInteracao.confirmacaoAlerta(
            picoId: pico,
            autorIdPublico: autorB,
            autorNomePublico: 'Beto',
            escaladaUid: via,
            alertaAlvoUid: 'altResolvido01',
            alertaAtivo: false,
            criadoEm: DateTime.utc(2026, 12, 1, 11),
          ),
          ItemFilaInteracao.alertaSeguranca(
            picoId: pico,
            autorIdPublico: autorB,
            autorNomePublico: 'Beto',
            escaladaUid: via,
            alertaAlvoUid: 'altTerceiro001',
            categoriaAlerta: CategoriaAlertaSeguranca.protecaoPrecaria,
            criadoEm: DateTime.utc(2026, 12, 1, 12),
          ),
          ItemFilaInteracao.confirmacaoAlerta(
            picoId: pico,
            autorIdPublico: autorA,
            autorNomePublico: 'Ana',
            escaladaUid: via,
            alertaAlvoUid: 'altTerceiro001',
            alertaAtivo: true,
            criadoEm: DateTime.utc(2026, 12, 1, 13),
          ),
        ],
        autorIdPublico: autorA,
      );

      expect(alertas, hasLength(2));
      expect(alertas.first.ativo, isTrue);
      expect(alertas.first.papel, PapelContribuicaoAlerta.confirmadoPorMim);
      expect(alertas.last.ativo, isFalse);
      expect(alertas.last.papel, PapelContribuicaoAlerta.criadoPorMim);
      expect(
        consolidarAlertasContribuidosPeloAutor(const [], autorIdPublico: ' '),
        isEmpty,
      );
    });
  });
}
