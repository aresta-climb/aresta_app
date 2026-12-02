// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/modelos_clima_pico.dart';

void main() {
  group('EventoChuvaPico', () {
    test('serializa e desserializa evento com e sem bolha associada', () {
      final comBolha = EventoChuvaPico.deMapa({
        'data': '2026-11-25',
        'mm': 14.5,
        'bolha_id': 'tempestade_1',
      });
      expect(comBolha.data, equals(DateTime.utc(2026, 11, 25)));
      expect(comBolha.milimetros, closeTo(14.5, 1e-6));
      expect(comBolha.bolhaId, equals('tempestade_1'));
      expect(comBolha.paraMapa(), equals({
        'data': '2026-11-25',
        'mm': 14.5,
        'bolha_id': 'tempestade_1',
      }));

      final semBolha = EventoChuvaPico.deMapa({'data': '2026-03-04', 'mm': 2});
      expect(semBolha.bolhaId, isNull);
      expect(semBolha.paraMapa().containsKey('bolha_id'), isFalse);
    });

    test('rejeita mapa com campos ausentes ou data inválida', () {
      expect(
        () => EventoChuvaPico.deMapa({'data': 123, 'mm': 4.0}),
        throwsFormatException,
      );
      expect(
        () => EventoChuvaPico.deMapa({'data': 'data-invalida', 'mm': 4.0}),
        throwsFormatException,
      );
    });
  });

  group('CotaAltimetricaPico', () {
    test('serializa e desserializa cotas com e sem grade DEM', () {
      final simples = CotaAltimetricaPico.deMapa({
        'altitude_base_m': 820,
        'altitude_pico_m': 1240,
      });
      expect(simples.altitudeBaseMetros, equals(820));
      expect(simples.altitudePicoMetros, equals(1240));
      expect(simples.gradeDemMetros, isEmpty);
      expect(simples.paraMapa().containsKey('grade_dem_m'), isFalse);

      final comGrade = CotaAltimetricaPico.deMapa({
        'altitude_base_m': 900,
        'altitude_pico_m': 1350,
        'altitude_ponto_m': 1120,
        'grade_dem_m': [900, 960, 1100, 1350],
      });
      expect(comGrade.dimensaoGradeDem, equals(2));
      expect(comGrade.altitudePontoMetros, equals(1120));
      expect(comGrade.paraMapa()['dimensao_grade'], equals(2));

      final comRaioExplicito = CotaAltimetricaPico.deMapa({
        'altitude_base_m': 700,
        'altitude_pico_m': 950,
        'dimensao_grade': 2,
        'raio_grade_graus': 0.03,
        'grade_dem_m': [700, 750, 820, 950],
      });
      expect(comRaioExplicito.raioGradeDemGraus, closeTo(0.03, 1e-6));
    });

    test('preservandoGradeSeAusente herda malha DEM anterior apenas quando ausente', () {
      const anteriorComGrade = CotaAltimetricaPico(
        altitudeBaseMetros: 800,
        altitudePicoMetros: 1200,
        altitudePontoMetros: 950,
        dimensaoGradeDem: 2,
        raioGradeDemGraus: 0.025,
        gradeDemMetros: [800, 900, 1000, 1200],
      );
      const novaSemGrade = CotaAltimetricaPico(
        altitudeBaseMetros: 810,
        altitudePicoMetros: 1210,
      );
      final combinada = novaSemGrade.preservandoGradeSeAusente(anteriorComGrade);
      expect(combinada.gradeDemMetros, equals([800, 900, 1000, 1200]));
      expect(combinada.altitudePontoMetros, equals(950));

      expect(novaSemGrade.preservandoGradeSeAusente(null), same(novaSemGrade));
      expect(
        novaSemGrade.preservandoGradeSeAusente(
          const CotaAltimetricaPico(
            altitudeBaseMetros: 800,
            altitudePicoMetros: 900,
          ),
        ),
        same(novaSemGrade),
      );
      expect(
        anteriorComGrade.preservandoGradeSeAusente(novaSemGrade),
        same(anteriorComGrade),
      );
    });

    test('rejeita cotas ou grades DEM fora das invariantes físicas', () {
      expect(
        () => CotaAltimetricaPico.deMapa({
          'altitude_base_m': 1200,
          'altitude_pico_m': 900,
        }),
        throwsFormatException,
      );
      expect(
        () => CotaAltimetricaPico.deMapa({
          'altitude_base_m': 800,
          'altitude_pico_m': 900,
          'grade_dem_m': [800, 900],
        }),
        throwsFormatException,
      );
      expect(
        () => CotaAltimetricaPico.deMapa({
          'altitude_base_m': 800,
          'altitude_pico_m': 900,
          'dimensao_grade': 3,
          'grade_dem_m': [800, 820, 850, 900],
        }),
        throwsFormatException,
      );
      expect(
        () => CotaAltimetricaPico.deMapa({
          'altitude_base_m': 800,
          'altitude_pico_m': 900,
          'raio_grade_graus': 0,
          'grade_dem_m': [800, 820, 850, 900],
        }),
        throwsFormatException,
      );
      expect(
        () => CotaAltimetricaPico.deMapa({
          'altitude_base_m': 800,
          'altitude_pico_m': 900,
          'grade_dem_m': [800, 'invalido', 850, 900],
        }),
        throwsFormatException,
      );
    });
  });

  group('EstadoUmidadePico e SnapshotClimaAltimetria', () {
    test('formata data curta apenas quando há umidade ativa com data conhecida', () {
      const seco = EstadoUmidadePico.seco();
      expect(seco.dataChuvaFormatadaCurta, isNull);
      expect(seco.diasDesdeChuva, equals(0));

      const umidoSemData = EstadoUmidadePico(
        nivel: NivelUmidadePico.possivelmenteUmido,
        diasParaSecar: 2,
        diasDesdeChuva: 2,
      );
      expect(umidoSemData.dataChuvaFormatadaCurta, isNull);

      final umidoComData = EstadoUmidadePico(
        nivel: NivelUmidadePico.possivelmenteUmido,
        diasParaSecar: 4,
        diasDesdeChuva: 0,
        dataUltimaChuva: DateTime.utc(2026, 9, 5),
        milimetrosEvento: 22.0,
      );
      expect(umidoComData.dataChuvaFormatadaCurta, equals('05/09'));
    });

    test('serializa e restaura SnapshotClimaAltimetria completo e rejeita timestamp inválido', () {
      final original = SnapshotClimaAltimetria(
        geradoEm: DateTime.utc(2026, 11, 26, 6),
        bolhasChuva: const [
          BolhaChuvaRegional(
            id: 'b1',
            latitude: -20.0,
            longitude: -44.0,
            intensidadeMmHora: 3.2,
            ventoRumoGraus: 120.0,
            ventoVelocidadeKmh: 18.0,
            contornoExterno: [
              PontoContornoGeo(longitude: -44.1, latitude: -20.1),
              PontoContornoGeo(longitude: -43.9, latitude: -20.1),
              PontoContornoGeo(longitude: -44.0, latitude: -19.9),
            ],
          ),
        ],
        bolhasIncendio: const [
          BolhaIncendioRegional(
            id: 'f1',
            latitude: -19.5,
            longitude: -43.5,
            potenciaFrpMw: 32.0,
            totalFocos: 4,
            ventoRumoGraus: 270.0,
            ventoVelocidadeKmh: 15.0,
            contornoExterno: [
              PontoContornoGeo(longitude: -43.6, latitude: -19.6),
              PontoContornoGeo(longitude: -43.4, latitude: -19.6),
              PontoContornoGeo(longitude: -43.5, latitude: -19.4),
            ],
          ),
        ],
        chuvaPorPico: {
          'p1': [
            EventoChuvaPico(data: DateTime.utc(2026, 11, 25), milimetros: 12.0),
          ],
        },
        altimetriaPorPico: const {
          'p1': CotaAltimetricaPico(
            altitudeBaseMetros: 800,
            altitudePicoMetros: 1200,
          ),
        },
      );

      final restaurado = SnapshotClimaAltimetria.deMapa(original.paraMapa());
      expect(restaurado.bolhasChuva.single.id, equals('b1'));
      expect(restaurado.bolhasIncendio.single.id, equals('f1'));
      expect(restaurado.chuvaPorPico['p1']!.single.milimetros, equals(12.0));
      expect(
        restaurado.altimetriaPorPico['p1']!.altitudePicoMetros,
        equals(1200),
      );

      final semIncendio = SnapshotClimaAltimetria(
        geradoEm: DateTime.utc(2026, 11, 26),
        bolhasChuva: const [],
        chuvaPorPico: const {},
        altimetriaPorPico: const {},
      );
      expect(semIncendio.paraMapa().containsKey('bolhas_incendio'), isFalse);

      expect(
        () => SnapshotClimaAltimetria.deMapa({'gerado_em': 'invalido'}),
        throwsFormatException,
      );
    });

    test(
      'serializa saude_fontes por fonte, avalia EstadoObservabilidadeClimaMapa e identifica vento desconhecido na pluma de incendio',
      () {
        final snapshotComSaude = SnapshotClimaAltimetria.deMapa({
          'gerado_em': '2026-12-02T05:30:00Z',
          'bolhas_chuva': const [],
          'bolhas_incendio': const [
            {
              'id': 'fogo_sem_vento',
              'lat': -19.34,
              'lon': -43.62,
              'potencia_frp_mw': 28.0,
              'total_focos': 3,
              'vento_rumo_graus': 0.0,
              'vento_kmh': 0.0,
              'contorno_externo': [
                [-43.7, -19.4],
                [-43.5, -19.4],
                [-43.6, -19.2],
              ],
            },
          ],
          'chuva_por_pico': const {},
          'altimetria_por_pico': const {},
          'saude_fontes': {
            'radar_rainviewer': {
              'status': 'falha',
              'verificado_em': '2026-12-02T05:29:00Z',
              'detalhe': 'HTTP 503',
            },
            'cobertura_radar': {
              'status': 'parcial',
              'verificado_em': '2026-12-02T05:29:10Z',
              'detalhe': '1 tile ausente',
            },
            'open_meteo_historico': {
              'status': 'ok',
              'verificado_em': '2026-12-02T05:29:20Z',
              'detalhe': '31 picos',
            },
          },
        });

        expect(
          snapshotComSaude.bolhasIncendio.single.possuiVentoConhecido,
          isFalse,
        );
        expect(
          snapshotComSaude.saudeFontes['radar_rainviewer']?.status,
          equals(StatusSaudeFonteClima.falha),
        );
        expect(
          snapshotComSaude.saudeFontes['cobertura_radar']?.status,
          equals(StatusSaudeFonteClima.parcial),
        );
        expect(
          snapshotComSaude.saudeFontes['open_meteo_historico']?.status,
          equals(StatusSaudeFonteClima.ok),
        );

        final restaurado =
            SnapshotClimaAltimetria.deMapa(snapshotComSaude.paraMapa());
        expect(
          restaurado.saudeFontes['radar_rainviewer']?.detalhe,
          equals('HTTP 503'),
        );

        final obsDegradada = EstadoObservabilidadeClimaMapa.avaliar(
          geradoEmUtc: snapshotComSaude.geradoEm,
          agoraUtc: DateTime.utc(2026, 12, 2, 5, 45),
          saudeFontes: snapshotComSaude.saudeFontes,
        );
        expect(obsDegradada.idadeDados, equals(const Duration(minutes: 15)));
        expect(obsDegradada.dadosDesatualizados, isFalse);
        expect(obsDegradada.radarIndisponivel, isTrue);
        expect(obsDegradada.possuiAlertaDegradacao, isTrue);
        expect(
          obsDegradada.radarFalhouEmUtc,
          equals(DateTime.utc(2026, 12, 2, 5, 29)),
        );

        final obsDefasada = EstadoObservabilidadeClimaMapa.avaliar(
          geradoEmUtc: DateTime.utc(2026, 12, 2, 4, 0),
          agoraUtc: DateTime.utc(2026, 12, 2, 5, 10),
          saudeFontes: const {},
        );
        expect(obsDefasada.dadosDesatualizados, isTrue);
        expect(obsDefasada.radarIndisponivel, isFalse);
        expect(obsDefasada.possuiAlertaDegradacao, isTrue);

        expect(
          () => EstadoSaudeFonteClima.deMapa({
            'status': 'desconhecido',
            'verificado_em': '2026-12-02T05:29:00Z',
          }),
          throwsFormatException,
        );
        expect(
          () => EstadoSaudeFonteClima.deMapa({
            'status': 'ok',
            'verificado_em': 'data-invalida',
          }),
          throwsFormatException,
        );
      },
    );
  });
}
