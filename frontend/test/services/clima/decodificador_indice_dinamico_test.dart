// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/dinamico.pb.dart';
import 'package:frontend/data/modelos/modelos_clima_pico.dart';
import 'package:frontend/services/clima/decodificador_indice_dinamico.dart';
import 'package:protobuf/protobuf.dart';

void main() {
  IndiceDinamico criarIndiceValidoBase() {
    return IndiceDinamico(
      geradoEm: '2026-12-19T14:30:00Z',
      bolhasChuva: [
        BolhaChuvaDinamica(
          id: 'chuva_cipo',
          lat: -19.34,
          lon: -43.62,
          intensidadeMmH: 4.5,
          deslocamentoRumoGraus: -45.0,
          deslocamentoKmh: 22.5,
          fonteDeslocamento: FonteDeslocamentoChuva_Enum.RADAR,
          contornoExternoLonLatGraus: [
            -44.0, -19.8,
            -43.1, -19.7,
            -43.5, -18.9,
          ],
          nucleosIntensos: [
            AnelGeoDinamico(
              lonLatGraus: [
                -43.7, -19.5,
                -43.5, -19.5,
                -43.6, -19.2,
              ],
            ),
          ],
          rastrosPassados: [
            RastroPassadoDinamico(
              horasAtras: 2,
              contornoLonLatGraus: [
                -44.1, -19.9,
                -43.2, -19.8,
                -43.6, -19.0,
              ],
            ),
            RastroPassadoDinamico(
              horasAtras: 5,
              contornoLonLatGraus: [
                -44.3, -20.1,
                -43.4, -20.0,
                -43.8, -19.2,
              ],
            ),
          ],
        ),
        BolhaChuvaDinamica(
          id: 'chuva_sem_vetor',
          lat: -22.95,
          lon: -43.16,
          intensidadeMmH: 1.2,
          deslocamentoRumoGraus: 0.0,
          deslocamentoKmh: 0.0,
          fonteDeslocamento: FonteDeslocamentoChuva_Enum.INDISPONIVEL,
          contornoExternoLonLatGraus: [
            -43.2, -23.0,
            -43.1, -23.0,
            -43.15, -22.9,
          ],
        ),
      ],
      bolhasIncendio: [
        BolhaIncendioDinamica(
          id: 'fogo_serra',
          lat: -19.4,
          lon: -43.6,
          potenciaFrpMw: 42.5,
          totalFocos: 6,
          fonteSatelite: 'NASA_FIRMS_VIIRS_375M',
          contornoExternoLonLatGraus: [
            -43.7, -19.5,
            -43.5, -19.5,
            -43.6, -19.3,
          ],
          nucleosIntensos: [
            AnelGeoDinamico(
              lonLatGraus: [
                -43.65, -19.45,
                -43.55, -19.45,
                -43.6, -19.35,
              ],
            ),
          ],
        ),
        BolhaIncendioDinamica(
          id: 'fogo_fonte_padrao',
          lat: -20.0,
          lon: -44.0,
          potenciaFrpMw: 12.0,
          totalFocos: 2,
          contornoExternoLonLatGraus: [
            -44.1, -20.1,
            -43.9, -20.1,
            -44.0, -19.9,
          ],
        ),
      ],
      chuva24hPorPico: [
        Chuva24hPicoDinamico(
          picoId: 'cipo',
          status: StatusMedicaoChuvaDinamico_Enum.MEDIDO,
          mm: 12.5,
          estacaoNome: 'Santana do Riacho',
          distanciaKm: 7.2,
          leituraEm: '2026-12-19T14:20:00Z',
        ),
        // Simula exatamente o wire emitido pelo EscritorWire TS quando mm == 0.0 e distancia == 0.0:
        // ambos omitidos no buffer proto3 (hasMm() == false, hasDistanciaKm() == false), com estação real.
        Chuva24hPicoDinamico(
          picoId: 'pico_seco_no_pluviometro',
          status: StatusMedicaoChuvaDinamico_Enum.MEDIDO,
          estacaoNome: 'Base do Pico',
        ),
        Chuva24hPicoDinamico(
          picoId: 'urca',
          status: StatusMedicaoChuvaDinamico_Enum.SEM_MEDICAO,
          mm: double.nan,
          estacaoNome: '   ',
          distanciaKm: double.nan,
          leituraEm: '',
        ),
        Chuva24hPicoDinamico(
          picoId: 'remoto',
          status: StatusMedicaoChuvaDinamico_Enum.SEM_PLUVIOMETRO,
        ),
      ],
      picosSobRadar: ['cipo'],
      saudeFontes: [
        SaudeFonteDinamica(
          fonteId: 'rainviewer',
          status: StatusSaudeFonteDinamica_Enum.DEGRADADA,
          verificadoEm: '2026-12-19T14:29:00Z',
          ultimaColetaValidaEm: '2026-12-19T14:00:00Z',
          detalhe: 'HTTP 503',
        ),
        SaudeFonteDinamica(
          fonteId: 'cemaden',
          status: StatusSaudeFonteDinamica_Enum.OK,
          verificadoEm: '2026-12-19T14:29:00Z',
          detalhe: '32 picos',
        ),
        SaudeFonteDinamica(
          fonteId: 'pardig',
          status: StatusSaudeFonteDinamica_Enum.PARCIAL,
          verificadoEm: '2026-12-19T14:29:00Z',
          detalhe: 'Atraso 1 quadro',
        ),
        SaudeFonteDinamica(
          fonteId: 'inmet_avisos',
          status: StatusSaudeFonteDinamica_Enum.INDISPONIVEL,
          verificadoEm: '2026-12-19T14:29:00Z',
          detalhe: 'Timeout',
        ),
      ],
      resumosPicos: [
        ResumoDinamicoPico(
          picoId: 'cipo',
          checksumSha256Previsao: 'a' * 64,
          atualizadoEm: '2026-12-19T14:00:00Z',
          alertaInmetMaximo: NivelAlertaInmet_Enum.PERIGO_POTENCIAL,
          diasPrevisao: [
            ResumoDiaPrevisao(
              dataLocal: '2026-12-19',
              modelosComChuva: 3,
              totalModelos: 7,
              chuvaMinMm: 0.0,
              chuvaMedianaMm: 2.4,
              chuvaMaxMm: 9.1,
              tempMinC: 17.0,
              tempMaxC: 27.5,
            ),
            ResumoDiaPrevisao(
              dataLocal: '2026-12-20',
              modelosComChuva: 0,
              totalModelos: 0,
              chuvaMinMm: double.nan,
              chuvaMedianaMm: double.nan,
              chuvaMaxMm: double.nan,
              tempMinC: double.nan,
              tempMaxC: double.nan,
            ),
          ],
        ),
      ],
    );
  }

  group('DecodificadorIndiceDinamico', () {
    test(
      'decodifica IndiceDinamico completo em Isolate.run preservando invariantes proto3, NaN, ordenação de rastros e saude_fontes',
      () async {
        final bytes = Uint8List.fromList(criarIndiceValidoBase().writeToBuffer());

        final snapshot = await DecodificadorIndiceDinamico.decodificarEmSegundoPlano(
          bytes,
          etagIndiceDinamico: 'W/"etag-123"',
        );

        expect(snapshot.geradoEm, equals(DateTime.utc(2026, 12, 19, 14, 30)));
        expect(snapshot.etagIndiceDinamico, equals('W/"etag-123"'));
        expect(snapshot.altimetriaPorPico, isEmpty);

        // Bolhas de chuva
        expect(snapshot.bolhasChuva, hasLength(2));
        final chuvaCipo = snapshot.bolhasChuva.first;
        expect(chuvaCipo.id, equals('chuva_cipo'));
        expect(chuvaCipo.latitude, closeTo(-19.34, 1e-4));
        expect(chuvaCipo.longitude, closeTo(-43.62, 1e-4));
        expect(chuvaCipo.intensidadeMmHora, closeTo(4.5, 1e-4));
        expect(chuvaCipo.deslocamentoRumoGraus, closeTo(315.0, 1e-4));
        expect(chuvaCipo.deslocamentoKmh, closeTo(22.5, 1e-4));
        expect(chuvaCipo.deslocamentoMedido, isTrue);
        expect(chuvaCipo.contornoExterno, hasLength(3));
        expect(chuvaCipo.nucleosIntensos.single, hasLength(3));
        expect(chuvaCipo.rastrosPassados.map((r) => r.horasAtras), equals([5, 2]));

        final chuvaSemVetor = snapshot.bolhasChuva.last;
        expect(chuvaSemVetor.deslocamentoMedido, isFalse);

        // Bolhas de incêndio
        expect(snapshot.bolhasIncendio, hasLength(2));
        expect(
          snapshot.bolhasIncendio.first.fonteSatelite,
          equals('NASA_FIRMS_VIIRS_375M'),
        );
        expect(snapshot.bolhasIncendio.first.nucleosIntensos, hasLength(1));
        expect(
          snapshot.bolhasIncendio.last.fonteSatelite,
          equals('INPE_BDQUEIMADAS_NASA_VIIRS_MODIS'),
        );

        // Chuva 24h por pico (incluindo omissão wire proto3 de 0.0 mm e NaN)
        final cipoChuva = snapshot.chuva24hPorPico['cipo']!;
        expect(cipoChuva.status, equals(StatusMedicaoChuva.medido));
        expect(cipoChuva.milimetros, closeTo(12.5, 1e-4));
        expect(cipoChuva.estacaoNome, equals('Santana do Riacho'));
        expect(cipoChuva.distanciaKm, closeTo(7.2, 1e-4));
        expect(cipoChuva.leituraEm, equals(DateTime.utc(2026, 12, 19, 14, 20)));

        final secoNoPluviometro =
            snapshot.chuva24hPorPico['pico_seco_no_pluviometro']!;
        expect(secoNoPluviometro.status, equals(StatusMedicaoChuva.medido));
        expect(secoNoPluviometro.milimetros, equals(0.0));
        expect(secoNoPluviometro.estacaoNome, equals('Base do Pico'));
        expect(secoNoPluviometro.distanciaKm, equals(0.0));
        expect(secoNoPluviometro.leituraEm, isNull);

        final urcaChuva = snapshot.chuva24hPorPico['urca']!;
        expect(urcaChuva.status, equals(StatusMedicaoChuva.semMedicao));
        expect(urcaChuva.milimetros, isNull);
        expect(urcaChuva.estacaoNome, isNull);
        expect(urcaChuva.distanciaKm, isNull);

        final remotoChuva = snapshot.chuva24hPorPico['remoto']!;
        expect(remotoChuva.status, equals(StatusMedicaoChuva.semPluviometro));
        expect(remotoChuva.milimetros, isNull);
        expect(remotoChuva.estacaoNome, isNull);
        expect(remotoChuva.distanciaKm, isNull);

        // Picos sob radar e saúde das fontes
        expect(snapshot.picosSobRadar, equals({'cipo'}));
        expect(
          snapshot.saudeFontes['rainviewer']?.status,
          equals(StatusSaudeFonteClima.falha),
        );
        expect(
          snapshot.saudeFontes['cemaden']?.status,
          equals(StatusSaudeFonteClima.ok),
        );
        expect(
          snapshot.saudeFontes['pardig']?.status,
          equals(StatusSaudeFonteClima.parcial),
        );
        expect(
          snapshot.saudeFontes['inmet_avisos']?.status,
          equals(StatusSaudeFonteClima.falha),
        );
      },
    );

    test(
      'rejeita Fail-Fast payload vazio, binário Protobuf corrompido e gerado_em inválido',
      () async {
        expect(
          () => DecodificadorIndiceDinamico.decodificarSincrono(Uint8List(0)),
          throwsFormatException,
        );
        await expectLater(
          DecodificadorIndiceDinamico.decodificarEmSegundoPlano(
            Uint8List.fromList([0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF]),
          ),
          throwsA(isA<InvalidProtocolBufferException>()),
        );
        expect(
          () => DecodificadorIndiceDinamico.decodificarSincrono(
            Uint8List.fromList(
              IndiceDinamico(geradoEm: 'nao-e-data').writeToBuffer(),
            ),
          ),
          throwsFormatException,
        );
      },
    );

    test(
      'rejeita Fail-Fast bolhas de chuva, incêndios e anéis geográficos fora das invariantes físicas',
      () {
        Uint8List bytes(IndiceDinamico indice) =>
            Uint8List.fromList(indice.writeToBuffer());

        // Bolha de chuva: fonte_deslocamento INDEFINIDO
        final fonteIndefinida = criarIndiceValidoBase();
        fonteIndefinida.bolhasChuva.first.fonteDeslocamento =
            FonteDeslocamentoChuva_Enum.INDEFINIDO;
        expect(
          () => DecodificadorIndiceDinamico.decodificarSincrono(
            bytes(fonteIndefinida),
          ),
          throwsFormatException,
        );

        // Bolha de chuva: centroide lat fora de [-90..90]
        final latInvalida = criarIndiceValidoBase();
        latInvalida.bolhasChuva.first.lat = 95.0;
        expect(
          () => DecodificadorIndiceDinamico.decodificarSincrono(
            bytes(latInvalida),
          ),
          throwsFormatException,
        );

        // Bolha de chuva: rumo NaN
        final rumoNan = criarIndiceValidoBase();
        rumoNan.bolhasChuva.first.deslocamentoRumoGraus = double.nan;
        expect(
          () => DecodificadorIndiceDinamico.decodificarSincrono(bytes(rumoNan)),
          throwsFormatException,
        );

        // Bolha de chuva: contorno com número ímpar de coordenadas
        final anelImpar = criarIndiceValidoBase();
        anelImpar.bolhasChuva.first.contornoExternoLonLatGraus
          ..clear()
          ..addAll([-44.0, -19.8, -43.1, -19.7, -43.5]);
        expect(
          () => DecodificadorIndiceDinamico.decodificarSincrono(
            bytes(anelImpar),
          ),
          throwsFormatException,
        );

        // Bolha de chuva: vértice fora dos limites WGS84
        final verticeForaFaixa = criarIndiceValidoBase();
        verticeForaFaixa.bolhasChuva.first.contornoExternoLonLatGraus[0] = 181.0;
        expect(
          () => DecodificadorIndiceDinamico.decodificarSincrono(
            bytes(verticeForaFaixa),
          ),
          throwsFormatException,
        );

        // Rastro passado: horas_atras <= 0
        final rastroZero = criarIndiceValidoBase();
        rastroZero.bolhasChuva.first.rastrosPassados.first.horasAtras = 0;
        expect(
          () => DecodificadorIndiceDinamico.decodificarSincrono(
            bytes(rastroZero),
          ),
          throwsFormatException,
        );

        // Incêndio: potencia_frp_mw <= 0 ou total_focos < 1 ou centroide inválido
        final incendioFrpZero = criarIndiceValidoBase();
        incendioFrpZero.bolhasIncendio.first.potenciaFrpMw = 0.0;
        expect(
          () => DecodificadorIndiceDinamico.decodificarSincrono(
            bytes(incendioFrpZero),
          ),
          throwsFormatException,
        );
        final incendioLatInvalida = criarIndiceValidoBase();
        incendioLatInvalida.bolhasIncendio.first.lat = -91.0;
        expect(
          () => DecodificadorIndiceDinamico.decodificarSincrono(
            bytes(incendioLatInvalida),
          ),
          throwsFormatException,
        );
      },
    );

    test(
      'rejeita Fail-Fast registros inválidos em chuva_24h_por_pico, picos_sob_radar e saude_fontes',
      () {
        Uint8List bytes(IndiceDinamico indice) =>
            Uint8List.fromList(indice.writeToBuffer());

        // pico_id vazio
        final picoVazio = criarIndiceValidoBase();
        picoVazio.chuva24hPorPico.first.picoId = '';
        expect(
          () => DecodificadorIndiceDinamico.decodificarSincrono(bytes(picoVazio)),
          throwsFormatException,
        );

        // status INDEFINIDO
        final statusChuvaIndef = criarIndiceValidoBase();
        statusChuvaIndef.chuva24hPorPico.first.status =
            StatusMedicaoChuvaDinamico_Enum.INDEFINIDO;
        expect(
          () => DecodificadorIndiceDinamico.decodificarSincrono(
            bytes(statusChuvaIndef),
          ),
          throwsFormatException,
        );

        // MEDIDO com mm NaN ou negativo
        final medidoNan = criarIndiceValidoBase();
        medidoNan.chuva24hPorPico.first.mm = double.nan;
        expect(
          () => DecodificadorIndiceDinamico.decodificarSincrono(bytes(medidoNan)),
          throwsFormatException,
        );
        final medidoNegativo = criarIndiceValidoBase();
        medidoNegativo.chuva24hPorPico.first.mm = -0.5;
        expect(
          () => DecodificadorIndiceDinamico.decodificarSincrono(
            bytes(medidoNegativo),
          ),
          throwsFormatException,
        );

        // distancia_km negativa ou infinita
        final distanciaNegativa = criarIndiceValidoBase();
        distanciaNegativa.chuva24hPorPico.first.distanciaKm = -2.0;
        expect(
          () => DecodificadorIndiceDinamico.decodificarSincrono(
            bytes(distanciaNegativa),
          ),
          throwsFormatException,
        );

        // leitura_em inválida
        final leituraInvalida = criarIndiceValidoBase();
        leituraInvalida.chuva24hPorPico.first.leituraEm = 'data-ruim';
        expect(
          () => DecodificadorIndiceDinamico.decodificarSincrono(
            bytes(leituraInvalida),
          ),
          throwsFormatException,
        );

        // picos_sob_radar com entrada vazia
        final radarVazio = criarIndiceValidoBase();
        radarVazio.picosSobRadar.add('');
        expect(
          () => DecodificadorIndiceDinamico.decodificarSincrono(bytes(radarVazio)),
          throwsFormatException,
        );

        // saude_fontes: fonte_id vazio, status INDEFINIDO e verificado_em inválido
        final saudeIdVazio = criarIndiceValidoBase();
        saudeIdVazio.saudeFontes.first.fonteId = '';
        expect(
          () => DecodificadorIndiceDinamico.decodificarSincrono(
            bytes(saudeIdVazio),
          ),
          throwsFormatException,
        );
        final saudeIndef = criarIndiceValidoBase();
        saudeIndef.saudeFontes.first.status =
            StatusSaudeFonteDinamica_Enum.INDEFINIDO;
        expect(
          () => DecodificadorIndiceDinamico.decodificarSincrono(bytes(saudeIndef)),
          throwsFormatException,
        );
        final saudeDataInvalida = criarIndiceValidoBase();
        saudeDataInvalida.saudeFontes.first.verificadoEm = 'invalido';
        expect(
          () => DecodificadorIndiceDinamico.decodificarSincrono(
            bytes(saudeDataInvalida),
          ),
          throwsFormatException,
        );
      },
    );
  });
}
