// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pbenum.dart';
import 'package:frontend/aresta_api/proto/generated/dinamico.pb.dart';
import 'package:frontend/data/modelos/item_fila_interacao.dart';
import 'package:frontend/data/modelos/mutacao_fila_interacao.dart';
import 'package:frontend/data/modelos/tipo_ascensao.dart';
import 'package:frontend/services/comunidade/projetor_comunidade_borda.dart';

void main() {
  const pico = 'serra_do_cipo';
  const via = 'viaProjetor001';
  const autorA = 'autProjetor001';
  const autorB = 'autProjetor002';

  group('ProjetorComunidadeBorda', () {
    test('aplica precedência outbox > overlay > base preservando confirmadoresUids de terceiros', () {
      final base = ComunidadeEscalada(
        escaladaUid: via,
        votosGrau: [
          VotoGrauComunidade(
            autorIdPublico: autorA,
            deltaGrau: -1,
            criadoEm: '2026-12-24T10:00:00Z',
          ),
          VotoGrauComunidade(
            autorIdPublico: autorB,
            deltaGrau: 0,
            tipoAscensao: TipoAscensaoComunidade_Enum.TENTATIVA,
            criadoEm: '2026-12-24T10:00:00Z',
          ),
        ],
        comentarios: [
          ComentarioComunidade(
            uid: 'com-base',
            autorIdPublico: autorA,
            autorNomePublico: 'Ana',
            texto: 'Texto antigo da borda',
            criadoEm: '2026-12-24T10:00:00Z',
          ),
        ],
        alertasAtivos: [
          AlertaAtivoComunidade(
            uid: 'altBaseProto01',
            categoria: CategoriaAlertaComunidade_Enum.FAUNA,
            autorIdPublico: autorB,
            autorNomePublico: 'Beto',
            detalhe: 'Vespas',
            criadoEm: '2026-12-24T10:00:00Z',
            confirmadoresUids: ['autConfirm0003'],
          ),
        ],
      );

      final res = ProjetorComunidadeBorda.projetarEscalada(
        picoId: pico,
        uidVia: via,
        base: base,
        itensOverlay: [
          ItemFilaInteracao.votoGrau(
            picoId: pico,
            autorIdPublico: autorA,
            autorNomePublico: 'Ana',
            escaladaUid: via,
            deltaGrau: 1,
            tipoAscensao: TipoAscensao.aVista,
            criadoEm: DateTime.utc(2026, 12, 24, 9, 50), // clock skew anterior
          ),
          ItemFilaInteracao.confirmacaoAlerta(
            picoId: pico,
            autorIdPublico: autorA,
            autorNomePublico: 'Ana',
            escaladaUid: via,
            alertaAlvoUid: 'altBaseProto01',
            alertaAtivo: true,
          ),
        ],
        mutacoesOverlay: [
          MutacaoFilaInteracao.editarComentario(
            alvoUid: 'com-base',
            picoId: pico,
            escaladaUid: via,
            autorIdPublico: autorA,
            novoTexto: 'Texto editado no overlay',
          ),
        ],
        itensOutbox: [
          ItemFilaInteracao.votoGrau(
            picoId: pico,
            autorIdPublico: autorA,
            autorNomePublico: 'Ana',
            escaladaUid: via,
            deltaGrau: 2,
            tipoAscensao: TipoAscensao.flash,
            criadoEm: DateTime.utc(2026, 12, 24, 9, 40),
          ),
        ],
        mutacoesOutbox: const [],
        codigoGrauOficial: GrauVia_GrauVia.BR_7A.value,
        ehBoulder: false,
        avataresPorAutor: const {},
      );

      expect(res.votosPorAutor[autorA]?.deltaGrau, 2);
      expect(res.votosPorAutor.containsKey(autorB), isFalse);
      expect(res.dados.comentarios.single.texto, 'Texto editado no overlay');
      expect(
        res.dados.alertasAtivos.single.confirmadoresUids,
        containsAll([autorB, 'autConfirm0003', autorA]),
      );
      expect(res.dados.alertasAtivos.single.confirmacoesAtivas, 3);
    });

    test('rejeita categoria INDEFINIDO de alerta com FormatException', () {
      expect(
        () => ProjetorComunidadeBorda.converterCategoriaProto(
          CategoriaAlertaComunidade_Enum.INDEFINIDO,
        ),
        throwsFormatException,
      );
    });
  });
}
