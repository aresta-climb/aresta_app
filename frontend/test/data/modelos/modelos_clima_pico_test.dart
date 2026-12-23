// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/openapi/generated/dart/clima.dart';
import 'package:frontend/data/modelos/modelos_clima_pico.dart';

void main() {
  group('StatusMedicaoChuva, Chuva24hPico e RegistroHistoricoChuvaPico', () {
    test('serializa e desserializa acumulado 24h e registros diários respeitando invariantes de medição', () {
      expect(StatusMedicaoChuva.deTexto('medido'), StatusMedicaoChuva.medido);
      expect(
        StatusMedicaoChuva.deTexto('sem_medicao'),
        StatusMedicaoChuva.semMedicao,
      );
      expect(
        StatusMedicaoChuva.deTexto('sem_pluviometro'),
        StatusMedicaoChuva.semPluviometro,
      );
      expect(
        () => StatusMedicaoChuva.deTexto('desconhecido'),
        throwsFormatException,
      );

      final chuva24h = Chuva24hPico.deMapa({
        'status': 'medido',
        'mm': 6.4,
        'estacao_nome': 'Santana do Riacho',
        'distancia_km': 7.5,
        'leitura_em': '2026-12-16T11:50:00Z',
      });
      expect(chuva24h.milimetros, closeTo(6.4, 1e-6));
      expect(chuva24h.estacaoNome, equals('Santana do Riacho'));
      expect(chuva24h.distanciaKm, closeTo(7.5, 1e-6));
      expect(chuva24h.leituraEm, equals(DateTime.utc(2026, 12, 16, 11, 50)));
      expect(Chuva24hPico.deMapa(chuva24h.paraMapa()).milimetros, closeTo(6.4, 1e-6));

      final semMedicao = Chuva24hPico.deMapa({
        'status': 'sem_medicao',
        'mm': null,
      });
      expect(semMedicao.milimetros, isNull);
      expect(semMedicao.paraMapa().containsKey('mm'), isFalse);

      expect(
        () => Chuva24hPico.deMapa({'status': 'medido', 'mm': null}),
        throwsFormatException,
      );
      expect(
        () => Chuva24hPico.deMapa({'status': 'medido', 'mm': -1.0}),
        throwsFormatException,
      );

      final deContrato = RegistroHistoricoChuvaPico.deContrato(
        const LinhaHistoricoChuvaPico(
          picoId: 'cipo',
          data: '2026-12-15',
          status: 'medido',
          mm: 14.5,
          estacaoNome: 'Santana',
          distanciaKm: 8.1,
          registradoEm: '2026-12-16T03:05:00Z',
        ),
      );
      expect(deContrato.picoId, equals('cipo'));
      expect(deContrato.data, equals(DateTime.utc(2026, 12, 15)));
      expect(deContrato.milimetros, closeTo(14.5, 1e-6));
      expect(
        RegistroHistoricoChuvaPico.deMapa(deContrato.paraMapa()).estacaoNome,
        equals('Santana'),
      );

      expect(
        () => RegistroHistoricoChuvaPico.deMapa({
          'pico_id': '',
          'data': '2026-12-15',
          'status': 'medido',
          'mm': 1.0,
        }),
        throwsFormatException,
      );
      expect(
        () => RegistroHistoricoChuvaPico.deMapa({
          'pico_id': 'cipo',
          'data': 'invalida',
          'status': 'medido',
          'mm': 1.0,
        }),
        throwsFormatException,
      );

      final sincronizado = HistoricoChuvaSincronizado(
        registros: [deContrato],
        atualizadoEm: DateTime.utc(2026, 12, 16, 12),
      );
      final restaurado =
          HistoricoChuvaSincronizado.deMapa(sincronizado.paraMapa());
      expect(restaurado.registros.single.picoId, equals('cipo'));
      expect(restaurado.atualizadoEm, equals(DateTime.utc(2026, 12, 16, 12)));

      expect(
        () => HistoricoChuvaSincronizado.deMapa({'atualizado_em': 'invalido'}),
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

      final deContrato = CotaAltimetricaPico.deContrato(
        const CotaAltimetricaDem(
          altitudeBaseM: 810.4,
          altitudePicoM: 1120.6,
          altitudePontoM: 940.2,
          dimensaoGrade: 2,
          raioGradeGraus: 0.025,
          gradeDemM: [810.0, 900.0, 1000.0, 1121.0],
        ),
      );
      expect(deContrato.altitudeBaseMetros, equals(810));
      expect(deContrato.altitudePicoMetros, equals(1121));
      expect(deContrato.altitudePontoMetros, equals(940));
      expect(deContrato.dimensaoGradeDem, equals(2));
      expect(deContrato.raioGradeDemGraus, closeTo(0.025, 1e-6));
      expect(deContrato.gradeDemMetros, equals([810, 900, 1000, 1121]));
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
    test('formata data curta apenas quando há umidade ativa com data conhecida e expõe semMedicao', () {
      const seco = EstadoUmidadePico.seco();
      expect(seco.dataChuvaFormatadaCurta, isNull);
      expect(seco.diasDesdeChuva, equals(0));

      const semMedicao = EstadoUmidadePico.semMedicao();
      expect(semMedicao.nivel, equals(NivelUmidadePico.semMedicao));
      expect(semMedicao.dataChuvaFormatadaCurta, isNull);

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
            deslocamentoRumoGraus: 120.0,
            deslocamentoKmh: 18.0,
            deslocamentoMedido: true,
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
            contornoExterno: [
              PontoContornoGeo(longitude: -43.6, latitude: -19.6),
              PontoContornoGeo(longitude: -43.4, latitude: -19.6),
              PontoContornoGeo(longitude: -43.5, latitude: -19.4),
            ],
          ),
        ],
        chuva24hPorPico: const {
          'p1': Chuva24hPico(
            status: StatusMedicaoChuva.medido,
            milimetros: 12.0,
          ),
        },
        picosSobRadar: const {'p1'},
        altimetriaPorPico: const {
          'p1': CotaAltimetricaPico(
            altitudeBaseMetros: 800,
            altitudePicoMetros: 1200,
          ),
        },
        etagIndiceDinamico: 'W/"etag-v1"',
      );

      final restaurado = SnapshotClimaAltimetria.deMapa(original.paraMapa());
      expect(restaurado.bolhasChuva.single.id, equals('b1'));
      expect(restaurado.bolhasChuva.single.deslocamentoMedido, isTrue);
      expect(restaurado.bolhasIncendio.single.id, equals('f1'));
      expect(restaurado.chuva24hPorPico['p1']!.milimetros, equals(12.0));
      expect(restaurado.picosSobRadar, contains('p1'));
      expect(restaurado.etagIndiceDinamico, equals('W/"etag-v1"'));
      expect(
        restaurado.altimetriaPorPico['p1']!.altitudePicoMetros,
        equals(1200),
      );

      final semIncendio = SnapshotClimaAltimetria(
        geradoEm: DateTime.utc(2026, 11, 26),
        bolhasChuva: const [],
        altimetriaPorPico: const {},
      );
      expect(semIncendio.paraMapa().containsKey('bolhas_incendio'), isFalse);
      expect(
        semIncendio.paraMapa().containsKey('etag_indice_dinamico'),
        isFalse,
      );
      expect(
        SnapshotClimaAltimetria.deMapa({
          ...semIncendio.paraMapa(),
          'etag_indice_dinamico': '   ',
        }).etagIndiceDinamico,
        isNull,
      );

      expect(
        () => SnapshotClimaAltimetria.deMapa({'gerado_em': 'invalido'}),
        throwsFormatException,
      );
    });

    test(
      'serializa saude_fontes por fonte e avalia EstadoObservabilidadeClimaMapa',
      () {
        final snapshotComSaude = SnapshotClimaAltimetria.deMapa({
          'gerado_em': '2026-12-02T05:30:00Z',
          'bolhas_chuva': const [],
          'bolhas_incendio': const [
            {
              'id': 'fogo_satelite',
              'lat': -19.34,
              'lon': -43.62,
              'potencia_frp_mw': 28.0,
              'total_focos': 3,
              'contorno_externo': [
                [-43.7, -19.4],
                [-43.5, -19.4],
                [-43.6, -19.2],
              ],
            },
          ],
          'chuva_24h_por_pico': const {},
          'picos_sob_radar': const <String>[],
          'altimetria_por_pico': const {},
          'saude_fontes': {
            'rainviewer': {
              'status': 'falha',
              'verificado_em': '2026-12-02T05:29:00Z',
              'detalhe': 'HTTP 503',
            },
            'cemaden': {
              'status': 'ok',
              'verificado_em': '2026-12-02T05:29:20Z',
              'detalhe': '31 picos',
            },
          },
        });

        expect(
          snapshotComSaude.saudeFontes['rainviewer']?.status,
          equals(StatusSaudeFonteClima.falha),
        );
        expect(
          snapshotComSaude.saudeFontes['cemaden']?.status,
          equals(StatusSaudeFonteClima.ok),
        );

        final restaurado =
            SnapshotClimaAltimetria.deMapa(snapshotComSaude.paraMapa());
        expect(
          restaurado.saudeFontes['rainviewer']?.detalhe,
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

        // Chave legada 'radar_rainviewer' isolada NÃO dispara fallback (corte limpo Fase 2 PEA-0017)
        final obsSomenteChaveLegada = EstadoObservabilidadeClimaMapa.avaliar(
          geradoEmUtc: DateTime.utc(2026, 12, 2, 5, 30),
          agoraUtc: DateTime.utc(2026, 12, 2, 5, 40),
          saudeFontes: {
            'radar_rainviewer': EstadoSaudeFonteClima(
              status: StatusSaudeFonteClima.falha,
              verificadoEm: DateTime.utc(2026, 12, 2, 5, 25),
            ),
          },
        );
        expect(obsSomenteChaveLegada.radarIndisponivel, isFalse);

        final obsRainviewerOk = EstadoObservabilidadeClimaMapa.avaliar(
          geradoEmUtc: DateTime.utc(2026, 12, 2, 5, 30),
          agoraUtc: DateTime.utc(2026, 12, 2, 5, 40),
          saudeFontes: {
            'rainviewer': EstadoSaudeFonteClima(
              status: StatusSaudeFonteClima.ok,
              verificadoEm: DateTime.utc(2026, 12, 2, 5, 29),
            ),
          },
        );
        expect(obsRainviewerOk.radarIndisponivel, isFalse);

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

    test(
      'rejeita NaN e Infinity com FormatException em Chuva24hPico, RegistroHistoricoChuvaPico e CotaAltimetricaPico',
      () {
        expect(
          () => Chuva24hPico.deMapa({'status': 'medido', 'mm': double.nan}),
          throwsFormatException,
        );
        expect(
          () => Chuva24hPico.deMapa({
            'status': 'medido',
            'mm': double.infinity,
          }),
          throwsFormatException,
        );
        expect(
          () => Chuva24hPico.deMapa({
            'status': 'medido',
            'mm': 4.0,
            'distancia_km': double.nan,
          }),
          throwsFormatException,
        );
        expect(
          () => RegistroHistoricoChuvaPico.deMapa({
            'pico_id': 'p1',
            'data': '2026-11-25',
            'status': 'medido',
            'mm': 4.0,
            'distancia_km': double.infinity,
          }),
          throwsFormatException,
        );
        expect(
          () => CotaAltimetricaPico.deMapa({
            'altitude_base_m': double.nan,
            'altitude_pico_m': 1200,
          }),
          throwsFormatException,
        );
        expect(
          () => CotaAltimetricaPico.deMapa({
            'altitude_base_m': 800,
            'altitude_pico_m': 1200,
            'altitude_ponto_m': double.infinity,
          }),
          throwsFormatException,
        );
        expect(
          () => CotaAltimetricaPico.deMapa({
            'altitude_base_m': 800,
            'altitude_pico_m': 1200,
            'dimensao_grade': double.nan,
            'grade_dem_m': [800, 900, 1000, 1100],
          }),
          throwsFormatException,
        );
        expect(
          () => CotaAltimetricaPico.deMapa({
            'altitude_base_m': 800,
            'altitude_pico_m': 1200,
            'raio_grade_graus': double.infinity,
            'grade_dem_m': [800, 900, 1000, 1100],
          }),
          throwsFormatException,
        );
        expect(
          () => CotaAltimetricaPico.deMapa({
            'altitude_base_m': 800,
            'altitude_pico_m': 1200,
            'grade_dem_m': [double.nan, 900, 1000, 1100],
          }),
          throwsFormatException,
        );
      },
    );
  });
}
