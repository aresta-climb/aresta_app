// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:typed_data';

import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/dinamico.pb.dart';
import 'package:frontend/services/clima/decodificador_consenso_climatico.dart';
import 'package:protobuf/protobuf.dart';

const String _uidA = 'aBcDeFgHiJkLm1';
const String _uidB = 'aBcDeFgHiJkLm2';
final String _shaValido = 'a' * 64;

ConsensoClimaPico _criarConsensoPicoValido({
  String croquiUid = _uidA,
  bool comNan = false,
}) {
  return ConsensoClimaPico(
    croquiUid: croquiUid,
    geradoEm: '2026-12-31T14:00:00Z',
    degradado: false,
    chuvaPassada24hMm: comNan ? double.nan : 0.0,
    chuvaPassada48hMm: comNan ? double.nan : 1.5,
    chuvaPassada72hMm: comNan ? double.nan : 4.2,
    chuvaPassada120hMm: comNan ? double.nan : 12.0,
    chuvaPassada6h: [
      BlocoChuvaObservada6h(
        inicioUtcS: Int64(1798600000),
        mm: comNan ? double.nan : 0.0,
        prob0p2mm: comNan ? double.nan : 0.0,
        prob2mm: comNan ? double.nan : 0.25,
        prob10mm: comNan ? double.nan : 1.0,
        proveniencia: SeloProvenienciaChuvaPassada_Enum.HIBRIDO_CEMADEN,
      ),
      BlocoChuvaObservada6h(
        inicioUtcS: Int64(1798621600),
        mm: 2.3,
        prob0p2mm: 0.9,
        prob2mm: 0.6,
        prob10mm: 0.05,
        proveniencia: SeloProvenienciaChuvaPassada_Enum.SATELITE_COMPLETO,
      ),
    ],
    atmosferaPassada3h: SerieAtmosferaSecagem(
      timestampUtcS: [Int64(1798600000), Int64(1798610800)],
      tempC: [18.5, comNan ? double.nan : 24.0],
      pontoOrvalhoC: [14.0, comNan ? double.nan : 15.2],
      umidadePct: [0.0, 100.0],
      vpdKpa: [0.0, 1.4],
      ventoKmh: [0.0, 15.0],
      direcaoVentoGraus: [0.0, 360.0],
      radiacaoSolarWm2: [0.0, 620.0],
      transmissividadeSolar: [comNan ? double.nan : 0.0, 1.0],
      evaporacaoPotencialMmH: [0.0, 0.45],
    ),
    chuvaFutura6h: [
      BlocoChuvaConsenso6h(
        inicioUtcS: Int64(1798643200),
        mmEsperado: comNan ? double.nan : 0.0,
        mmP90: comNan ? double.nan : 1.2,
        prob0p2mm: 0.0,
        prob2mm: 0.5,
        prob10mm: 1.0,
      ),
      BlocoChuvaConsenso6h(
        inicioUtcS: Int64(1798664800),
        mmEsperado: 3.1,
        mmP90: 8.4,
        prob0p2mm: 0.8,
        prob2mm: 0.4,
        prob10mm: 0.1,
      ),
    ],
    chuvaFutura24h: [
      DiaChuvaConsenso24h(
        dataLocal: '2026-12-31',
        mmEsperado: 0.0,
        mmP90: 2.0,
        prob0p2mm: 0.2,
        prob2mm: 0.1,
        prob10mm: 0.0,
      ),
      DiaChuvaConsenso24h(
        dataLocal: '2027-01-01',
        mmEsperado: comNan ? double.nan : 5.0,
        mmP90: comNan ? double.nan : 12.0,
        prob0p2mm: comNan ? double.nan : 0.7,
        prob2mm: comNan ? double.nan : 0.5,
        prob10mm: comNan ? double.nan : 0.2,
      ),
    ],
    atmosferaFutura: SerieAtmosferaSecagem(
      timestampUtcS: [Int64(1798643200), Int64(1798646800)],
      tempC: [21.0, 22.5],
      pontoOrvalhoC: [15.0, 15.5],
      umidadePct: [65.0, 62.0],
      vpdKpa: [0.8, 0.95],
      ventoKmh: [8.0, 10.5],
      direcaoVentoGraus: [90.0, 180.0],
      radiacaoSolarWm2: [400.0, 550.0],
      transmissividadeSolar: [0.65, 0.72],
      evaporacaoPotencialMmH: [0.3, 0.4],
    ),
    raiosFuturos6h: [
      BlocoRaiosConsenso6h(
        inicioUtcS: Int64(1798643200),
        probRaio25kmN2: 0.0,
        probRaio15kmN2: 0.5,
        probTempestade25kmN10: 1.0,
      ),
      BlocoRaiosConsenso6h(
        inicioUtcS: Int64(1798664800),
        probRaio25kmN2: comNan ? double.nan : 0.3,
        probRaio15kmN2: comNan ? double.nan : 0.2,
        probTempestade25kmN10: comNan ? double.nan : 0.05,
      ),
    ],
    raiosDiurnos: [
      ResumoRaiosDiurno(
        dataLocal: '2026-12-31',
        probRaio25kmN2: 0.15,
        probRaio15kmN2: 0.08,
        probTempestade25kmN10: 0.02,
      ),
      ResumoRaiosDiurno(
        dataLocal: '2027-01-01',
        probRaio25kmN2: comNan ? double.nan : 0.4,
        probRaio15kmN2: comNan ? double.nan : 0.25,
        probTempestade25kmN10: comNan ? double.nan : 0.1,
      ),
    ],
  );
}

ShardConsensoClima _criarShardValido({
  int shardId = 0,
  List<ConsensoClimaPico>? picos,
}) {
  return ShardConsensoClima(
    shardId: shardId,
    geradoEm: '2026-12-31T14:00:00Z',
    incluiWeathernext3: true,
    versaoModelos: 'v2_abc1234',
    picos: picos ?? [_criarConsensoPicoValido(comNan: true)],
  );
}

void main() {
  group('DecodificadorConsensoClimatico - MetadadoShardConsenso', () {
    test(
      'aceita caminhos canônicos com e sem WeatherNext 3 (inclusive >= 100 shards) e extrai SHA-256 exato',
      () {
        final padrao = DecodificadorConsensoClimatico.extrairMetadadoShardSeguro(
          MetadadoShardConsenso(
            shardId: 0,
            caminhoRelativoVersionado:
                'v2/consenso/shards/s00.binarypb?v=$_shaValido',
          ),
        );
        expect(padrao.shardId, equals(0));
        expect(padrao.caminhoLimpo, equals('v2/consenso/shards/s00.binarypb'));
        expect(padrao.nomeArquivo, equals('s00.binarypb'));
        expect(padrao.checksumSha256, equals(_shaValido));

        final semWn3 = DecodificadorConsensoClimatico.extrairMetadadoShardSeguro(
          MetadadoShardConsenso(
            shardId: 105,
            caminhoRelativoVersionado:
                'v2/consenso/sem_wn3/shards/s105.binarypb?v=$_shaValido',
          ),
        );
        expect(semWn3.shardId, equals(105));
        expect(
          semWn3.caminhoLimpo,
          equals('v2/consenso/sem_wn3/shards/s105.binarypb'),
        );
        expect(semWn3.nomeArquivo, equals('s105.binarypb'));
        expect(semWn3.checksumSha256, equals(_shaValido));
      },
    );

    test(
      'rejeita caminhos inseguros, fora de rota canônica, divergentes de shard_id ou com query ?v= inválida',
      () {
        final casosInvalidos = <MetadadoShardConsenso>[
          MetadadoShardConsenso(shardId: 0, caminhoRelativoVersionado: ''),
          MetadadoShardConsenso(
            shardId: 0,
            caminhoRelativoVersionado:
                'https://atacante.exemplo/v2/consenso/shards/s00.binarypb?v=$_shaValido',
          ),
          MetadadoShardConsenso(
            shardId: 0,
            caminhoRelativoVersionado:
                '/v2/consenso/shards/s00.binarypb?v=$_shaValido',
          ),
          MetadadoShardConsenso(
            shardId: 0,
            caminhoRelativoVersionado:
                'v2/consenso/shards/s00.binarypb?v=$_shaValido#frag',
          ),
          MetadadoShardConsenso(
            shardId: 0,
            caminhoRelativoVersionado:
                r'v2\consenso\shards\s00.binarypb?v=' + _shaValido,
          ),
          MetadadoShardConsenso(
            shardId: 0,
            caminhoRelativoVersionado:
                'v2/consenso/../shards/s00.binarypb?v=$_shaValido',
          ),
          MetadadoShardConsenso(
            shardId: 0,
            caminhoRelativoVersionado: 'v2/consenso/shards/s00.binarypb',
          ),
          MetadadoShardConsenso(
            shardId: 0,
            caminhoRelativoVersionado:
                'v2/consenso/shards/s00.binarypb?v=$_shaValido?extra=1',
          ),
          MetadadoShardConsenso(
            shardId: 0,
            caminhoRelativoVersionado:
                'v2/consenso/shards/s00.binarypb?v=$_shaValido&outro=1',
          ),
          MetadadoShardConsenso(
            shardId: 0,
            caminhoRelativoVersionado:
                'v2/consenso/shards/s00.binarypb?x=$_shaValido',
          ),
          MetadadoShardConsenso(
            shardId: 0,
            caminhoRelativoVersionado:
                'v2/consenso/shards/s00.binarypb?v=${'A' * 64}',
          ),
          MetadadoShardConsenso(
            shardId: 0,
            caminhoRelativoVersionado:
                'v2/consenso/shards/s00.binarypb?v=${'a' * 63}',
          ),
          MetadadoShardConsenso(
            shardId: 1,
            caminhoRelativoVersionado:
                'v2/consenso/shards/s00.binarypb?v=$_shaValido',
          ),
          MetadadoShardConsenso(
            shardId: 0,
            caminhoRelativoVersionado:
                'v2/consenso/outro/s00.binarypb?v=$_shaValido',
          ),
        ];

        for (final caso in casosInvalidos) {
          expect(
            () => DecodificadorConsensoClimatico.extrairMetadadoShardSeguro(
              caso,
            ),
            throwsA(
              isA<FormatException>().having(
                (e) => e.message,
                'mensagem contextual',
                allOf(
                  contains('shard=${caso.shardId}'),
                  isNot(matches(RegExp(r'\(\d{3}'))),
                ),
              ),
            ),
            reason: 'Deveria rejeitar "${caso.caminhoRelativoVersionado}".',
          );
        }
      },
    );
  });

  group('DecodificadorConsensoClimatico - ResumoConsensoPicoMapa e Datas', () {
    test('valida datas civis reais e rejeita datas inexistentes no calendário', () {
      expect(
        DecodificadorConsensoClimatico.ehDataLocalIsoValida('2026-12-31'),
        isTrue,
      );
      expect(
        DecodificadorConsensoClimatico.ehDataLocalIsoValida('2028-02-29'),
        isTrue,
      );
      expect(
        DecodificadorConsensoClimatico.ehDataLocalIsoValida('2026-02-29'),
        isFalse,
      );
      expect(
        DecodificadorConsensoClimatico.ehDataLocalIsoValida('2026-02-30'),
        isFalse,
      );
      expect(
        DecodificadorConsensoClimatico.ehDataLocalIsoValida('2026-13-01'),
        isFalse,
      );
      expect(
        DecodificadorConsensoClimatico.ehDataLocalIsoValida('2026-00-10'),
        isFalse,
      );
      expect(
        DecodificadorConsensoClimatico.ehDataLocalIsoValida('2026-01-00'),
        isFalse,
      );
      expect(
        DecodificadorConsensoClimatico.ehDataLocalIsoValida('2026-1-01'),
        isFalse,
      );
    });

    test('aceita ResumoConsensoPicoMapa válido com valores extremos e NaN', () {
      final resumo = ResumoConsensoPicoMapa(
        croquiUid: _uidA,
        shardId: 0,
        chuvaPassada24hMm: double.nan,
        chuvaPassada72hMm: 0.0,
        dias: [
          ResumoDiaConsensoMapa(
            probChuva2mm: 0.0,
            chuvaMm: 0.0,
            probRaio25kmN2: 1.0,
            tempMinC: 15.0,
            tempMaxC: 15.0,
          ),
          ResumoDiaConsensoMapa(
            probChuva2mm: double.nan,
            chuvaMm: double.nan,
            probRaio25kmN2: double.nan,
            tempMinC: double.nan,
            tempMaxC: double.nan,
          ),
        ],
      );
      expect(
        () => DecodificadorConsensoClimatico.validarResumoConsensoPicoMapa(
          resumo,
          shardsDeclarados: const <int>{0},
        ),
        returnsNormally,
      );
    });

    test('rejeita violações em ResumoConsensoPicoMapa e ResumoDiaConsensoMapa', () {
      final invalidos = <ResumoConsensoPicoMapa>[
        ResumoConsensoPicoMapa(croquiUid: 'curto', shardId: 0),
        ResumoConsensoPicoMapa(croquiUid: _uidA, shardId: 9),
        ResumoConsensoPicoMapa(
          croquiUid: _uidA,
          shardId: 0,
          chuvaPassada24hMm: -0.1,
        ),
        ResumoConsensoPicoMapa(
          croquiUid: _uidA,
          shardId: 0,
          chuvaPassada24hMm: double.infinity,
        ),
        ResumoConsensoPicoMapa(
          croquiUid: _uidA,
          shardId: 0,
          chuvaPassada72hMm: -1.0,
        ),
        ResumoConsensoPicoMapa(
          croquiUid: _uidA,
          shardId: 0,
          dias: [ResumoDiaConsensoMapa(probChuva2mm: -0.01)],
        ),
        ResumoConsensoPicoMapa(
          croquiUid: _uidA,
          shardId: 0,
          dias: [ResumoDiaConsensoMapa(probChuva2mm: 1.01)],
        ),
        ResumoConsensoPicoMapa(
          croquiUid: _uidA,
          shardId: 0,
          dias: [ResumoDiaConsensoMapa(probChuva2mm: double.infinity)],
        ),
        ResumoConsensoPicoMapa(
          croquiUid: _uidA,
          shardId: 0,
          dias: [ResumoDiaConsensoMapa(chuvaMm: -0.01)],
        ),
        ResumoConsensoPicoMapa(
          croquiUid: _uidA,
          shardId: 0,
          dias: [ResumoDiaConsensoMapa(chuvaMm: double.infinity)],
        ),
        ResumoConsensoPicoMapa(
          croquiUid: _uidA,
          shardId: 0,
          dias: [ResumoDiaConsensoMapa(probRaio25kmN2: -0.1)],
        ),
        ResumoConsensoPicoMapa(
          croquiUid: _uidA,
          shardId: 0,
          dias: [ResumoDiaConsensoMapa(probRaio25kmN2: 1.1)],
        ),
        ResumoConsensoPicoMapa(
          croquiUid: _uidA,
          shardId: 0,
          dias: [ResumoDiaConsensoMapa(tempMinC: double.negativeInfinity)],
        ),
        ResumoConsensoPicoMapa(
          croquiUid: _uidA,
          shardId: 0,
          dias: [ResumoDiaConsensoMapa(tempMaxC: double.infinity)],
        ),
        ResumoConsensoPicoMapa(
          croquiUid: _uidA,
          shardId: 0,
          dias: [ResumoDiaConsensoMapa(tempMinC: 25.0, tempMaxC: 24.9)],
        ),
      ];

      for (final caso in invalidos) {
        expect(
          () => DecodificadorConsensoClimatico.validarResumoConsensoPicoMapa(
            caso,
            shardsDeclarados: const <int>{0},
          ),
          throwsA(isA<FormatException>()),
        );
      }
    });
  });

  group('DecodificadorConsensoClimatico - ShardConsensoClima em Isolate.run', () {
    test(
      'decodifica shard com 50 picos em Isolate.run preservando NaN IEEE-754 intacto',
      () async {
        final picos50 = List<ConsensoClimaPico>.generate(50, (i) {
          final uid = 'pkShard${i.toString().padLeft(7, '0')}';
          return _criarConsensoPicoValido(croquiUid: uid, comNan: true);
        });
        final shard = _criarShardValido(shardId: 2, picos: picos50);
        final bytes = Uint8List.fromList(shard.writeToBuffer());

        final decodificado =
            await DecodificadorConsensoClimatico.decodificarShardEmSegundoPlano(
              bytes,
            );
        expect(decodificado.shardId, equals(2));
        expect(decodificado.versaoModelos, equals('v2_abc1234'));
        expect(decodificado.picos, hasLength(50));
        final primeiro = decodificado.picos.first;
        expect(primeiro.chuvaPassada24hMm.isNaN, isTrue);
        expect(primeiro.atmosferaPassada3h.tempC[1].isNaN, isTrue);
        expect(
          primeiro.atmosferaPassada3h.transmissividadeSolar[0].isNaN,
          isTrue,
        );
        expect(primeiro.chuvaFutura6h.first.mmEsperado.isNaN, isTrue);
        expect(primeiro.raiosFuturos6h[1].probRaio25kmN2.isNaN, isTrue);
      },
    );

    test('rejeita payload vazio, truncado e metadados inválidos do shard', () {
      expect(
        () => DecodificadorConsensoClimatico.decodificarShardSincrono(
          Uint8List(0),
        ),
        throwsFormatException,
      );
      expect(
        () => DecodificadorConsensoClimatico.decodificarShardSincrono(
          Uint8List.fromList(const <int>[0x12, 0xFF, 0xFF]),
        ),
        throwsA(isA<InvalidProtocolBufferException>()),
      );

      final semGeradoEm = _criarShardValido()..geradoEm = '';
      final geradoInvalido = _criarShardValido()..geradoEm = 'nao-data';
      final semVersao = _criarShardValido()..versaoModelos = '   ';
      final uidDuplicado = _criarShardValido(
        picos: [
          _criarConsensoPicoValido(croquiUid: _uidA),
          _criarConsensoPicoValido(croquiUid: _uidA),
        ],
      );

      for (final invalido in [
        semGeradoEm,
        geradoInvalido,
        semVersao,
        uidDuplicado,
      ]) {
        expect(
          () => DecodificadorConsensoClimatico.decodificarShardSincrono(
            Uint8List.fromList(invalido.writeToBuffer()),
          ),
          throwsFormatException,
        );
      }
    });

    test('rejeita violações nos acumulados e blocos de chuva/raios de ConsensoClimaPico', () {
      final mutacoes = <void Function(ConsensoClimaPico)>[
        (p) => p.croquiUid = 'invalido!',
        (p) => p.geradoEm = '',
        (p) => p.geradoEm = 'invalido',
        (p) => p.chuvaPassada24hMm = -0.1,
        (p) => p.chuvaPassada48hMm = -0.1,
        (p) => p.chuvaPassada72hMm = -0.1,
        (p) => p.chuvaPassada120hMm = double.infinity,
        // chuva_passada_6h
        (p) => p.chuvaPassada6h.first.inicioUtcS = Int64.ZERO,
        (p) => p.chuvaPassada6h[1].inicioUtcS = p.chuvaPassada6h[0].inicioUtcS,
        (p) => p.chuvaPassada6h.first.mm = -0.5,
        (p) => p.chuvaPassada6h.first.prob0p2mm = 1.05,
        (p) => p.chuvaPassada6h.first.prob2mm = -0.05,
        (p) => p.chuvaPassada6h.first.prob10mm = double.infinity,
        (p) => p.chuvaPassada6h.first.proveniencia =
            SeloProvenienciaChuvaPassada_Enum.INDEFINIDO,
        // chuva_futura_6h
        (p) => p.chuvaFutura6h.first.inicioUtcS = Int64(-1),
        (p) => p.chuvaFutura6h[1].inicioUtcS = p.chuvaFutura6h[0].inicioUtcS,
        (p) => p.chuvaFutura6h.first.mmEsperado = -0.1,
        (p) => p.chuvaFutura6h.first.mmP90 = double.infinity,
        (p) => p.chuvaFutura6h.first.prob0p2mm = -0.1,
        (p) => p.chuvaFutura6h.first.prob2mm = 1.1,
        (p) => p.chuvaFutura6h.first.prob10mm = 2.0,
        // chuva_futura_24h
        (p) => p.chuvaFutura24h.first.dataLocal = '2026-02-30',
        (p) => p.chuvaFutura24h[1].dataLocal = p.chuvaFutura24h[0].dataLocal,
        (p) => p.chuvaFutura24h[1].dataLocal = '2026-12-30',
        (p) => p.chuvaFutura24h.first.mmEsperado = -1.0,
        (p) => p.chuvaFutura24h.first.mmP90 = -0.2,
        (p) => p.chuvaFutura24h.first.prob0p2mm = 1.2,
        (p) => p.chuvaFutura24h.first.prob2mm = -0.2,
        (p) => p.chuvaFutura24h.first.prob10mm = double.infinity,
        // raios_futuros_6h
        (p) => p.raiosFuturos6h.first.inicioUtcS = Int64.ZERO,
        (p) => p.raiosFuturos6h[1].inicioUtcS = p.raiosFuturos6h[0].inicioUtcS,
        (p) => p.raiosFuturos6h.first.probRaio25kmN2 = -0.01,
        (p) => p.raiosFuturos6h.first.probRaio15kmN2 = 1.01,
        (p) => p.raiosFuturos6h.first.probTempestade25kmN10 = double.infinity,
        // raios_diurnos
        (p) => p.raiosDiurnos.first.dataLocal = '2026-02-29',
        (p) => p.raiosDiurnos[1].dataLocal = p.raiosDiurnos[0].dataLocal,
        (p) => p.raiosDiurnos[1].dataLocal = '2026-12-30',
        (p) => p.raiosDiurnos.first.probRaio25kmN2 = 1.5,
        (p) => p.raiosDiurnos.first.probRaio15kmN2 = -0.1,
        (p) => p.raiosDiurnos.first.probTempestade25kmN10 = 1.1,
      ];

      for (var i = 0; i < mutacoes.length; i++) {
        final pico = _criarConsensoPicoValido();
        mutacoes[i](pico);
        final shard = _criarShardValido(picos: [pico]);
        expect(
          () => DecodificadorConsensoClimatico.decodificarShardSincrono(
            Uint8List.fromList(shard.writeToBuffer()),
          ),
          throwsA(
            isA<FormatException>().having(
              (e) => e.message,
              'mensagem sem padrão 3 dígitos',
              isNot(matches(RegExp(r'\(\d{3}'))),
            ),
          ),
          reason: 'Mutação #$i deveria ter lançado FormatException.',
        );
      }
    });

    test('rejeita desalinhamento temporal/colunar e violações físicas em SerieAtmosferaSecagem', () {
      final mutacoesSerie = <void Function(SerieAtmosferaSecagem)>[
        (s) => s.timestampUtcS[0] = Int64.ZERO,
        (s) => s.timestampUtcS[1] = s.timestampUtcS[0],
        (s) => s.tempC.removeLast(),
        (s) => s.tempC[0] = double.infinity,
        (s) => s.pontoOrvalhoC[0] = double.negativeInfinity,
        (s) => s.umidadePct[0] = -0.1,
        (s) => s.umidadePct[1] = 100.1,
        (s) => s.vpdKpa[0] = -0.01,
        (s) => s.ventoKmh[0] = -1.0,
        (s) => s.direcaoVentoGraus[0] = -0.1,
        (s) => s.direcaoVentoGraus[1] = 360.1,
        (s) => s.radiacaoSolarWm2[0] = -5.0,
        (s) => s.transmissividadeSolar[0] = -0.01,
        (s) => s.transmissividadeSolar[1] = 1.01,
        (s) => s.evaporacaoPotencialMmH[0] = -0.1,
        (s) => s.evaporacaoPotencialMmH[0] = double.infinity,
      ];

      for (var i = 0; i < mutacoesSerie.length; i++) {
        final picoPassado = _criarConsensoPicoValido();
        mutacoesSerie[i](picoPassado.atmosferaPassada3h);
        expect(
          () => DecodificadorConsensoClimatico.decodificarShardSincrono(
            Uint8List.fromList(
              _criarShardValido(picos: [picoPassado]).writeToBuffer(),
            ),
          ),
          throwsFormatException,
          reason: 'Mutação passado #$i deveria ter lançado FormatException.',
        );

        final picoFuturo = _criarConsensoPicoValido(croquiUid: _uidB);
        mutacoesSerie[i](picoFuturo.atmosferaFutura);
        expect(
          () => DecodificadorConsensoClimatico.decodificarShardSincrono(
            Uint8List.fromList(
              _criarShardValido(picos: [picoFuturo]).writeToBuffer(),
            ),
          ),
          throwsFormatException,
          reason: 'Mutação futuro #$i deveria ter lançado FormatException.',
        );
      }

      // Coluna vazia opcional (length == 0) permanece permitida quando ausente no wire
      final picoParcial = _criarConsensoPicoValido();
      picoParcial.atmosferaFutura.transmissividadeSolar.clear();
      expect(
        () => DecodificadorConsensoClimatico.decodificarShardSincrono(
          Uint8List.fromList(
            _criarShardValido(picos: [picoParcial]).writeToBuffer(),
          ),
        ),
        returnsNormally,
      );
    });
  });
}
