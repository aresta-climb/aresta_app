// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/dinamico.pb.dart';
import 'package:frontend/services/clima/decodificador_comunidade_dinamica.dart';

void main() {
  group('DecodificadorComunidadeDinamica', () {
    test('decodifica ComunidadePico válida em Isolate.run preservando delta_grau = 0 explícito', () async {
      final proto = ComunidadePico(
        picoId: 'serra_do_cipo',
        geradoEm: '2026-12-24T10:00:00Z',
        escaladas: [
          ComunidadeEscalada(
            escaladaUid: 'viaComunidade1',
            votosGrau: [
              VotoGrauComunidade(
                autorIdPublico: 'autComunidade1',
                deltaGrau: 0,
                criadoEm: '2026-12-24T09:00:00Z',
              ),
            ],
            comentarios: [
              ComentarioComunidade(
                uid: 'com-001',
                autorIdPublico: 'autComunidade1',
                autorNomePublico: 'Ana',
                texto: 'Crux técnico na saída',
                criadoEm: '2026-12-24T09:05:00Z',
              ),
            ],
            alertasAtivos: [
              AlertaAtivoComunidade(
                uid: 'altComunidade1',
                categoria: CategoriaAlertaComunidade_Enum.FAUNA,
                autorIdPublico: 'autComunidade1',
                autorNomePublico: 'Ana',
                detalhe: 'Abelhas no P1',
                criadoEm: '2026-12-24T09:10:00Z',
                confirmadoresUids: ['autComunidade2'],
              ),
            ],
          ),
        ],
      );

      final decodificada =
          await DecodificadorComunidadeDinamica.decodificarEmSegundoPlano(
            Uint8List.fromList(proto.writeToBuffer()),
          );

      expect(decodificada.picoId, 'serra_do_cipo');
      expect(decodificada.escaladas.single.votosGrau.single.hasDeltaGrau(), isTrue);
      expect(decodificada.escaladas.single.votosGrau.single.deltaGrau, 0);
      expect(
        decodificada.escaladas.single.alertasAtivos.single.confirmadoresUids,
        ['autComunidade2'],
      );
    });

    test('rejeita Fail-Fast payload vazio, limites violados ou chaves duplicadas', () {
      expect(
        () => DecodificadorComunidadeDinamica.decodificarSincrono(Uint8List(0)),
        throwsFormatException,
      );
      expect(
        () => DecodificadorComunidadeDinamica.validarUidNanoId('curto', 'ctx'),
        throwsFormatException,
      );
      expect(
        () => DecodificadorComunidadeDinamica.validarUidNanoId(
          'viaComun-de001',
          'ctx',
        ),
        throwsFormatException,
      );
      expect(
        () => DecodificadorComunidadeDinamica.validarUidNanoId(
          'viaComun_de001',
          'ctx',
        ),
        throwsFormatException,
      );
      final semDeltaNemGrau = ComunidadePico(
        picoId: 'serra_do_cipo',
        geradoEm: '2026-12-24T10:00:00Z',
        escaladas: [
          ComunidadeEscalada(
            escaladaUid: 'viaComunidade1',
            votosGrau: [
              VotoGrauComunidade(
                autorIdPublico: 'autComunidade1',
                criadoEm: '2026-12-24T09:00:00Z',
              ),
            ],
          ),
        ],
      );
      expect(
        () => DecodificadorComunidadeDinamica.decodificarSincrono(
          Uint8List.fromList(semDeltaNemGrau.writeToBuffer()),
        ),
        throwsFormatException,
      );
    });
  });
}
