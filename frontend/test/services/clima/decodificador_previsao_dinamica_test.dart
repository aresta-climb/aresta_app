// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/dinamico.pb.dart';
import 'package:frontend/services/clima/decodificador_previsao_dinamica.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:protobuf/protobuf.dart';

void main() {
  PrevisaoPicoDetalhada criarPrevisaoValidaBase() {
    return PrevisaoPicoDetalhada(
      picoId: 'br_mg_cipo',
      geradoEm: '2026-12-25T14:30:00Z',
      alertasInmet: [
        AlertaOficialInmet(
          idAviso: 'inmet-2026-01',
          nivel: NivelAlertaInmet_Enum.PERIGO_POTENCIAL,
          evento: 'Chuvas Intensas',
          inicioUtc: '2026-12-25T12:00:00Z',
          fimUtc: '2026-12-26T12:00:00Z',
          descricao: 'Chuva moderada.',
          riscos: ['Descargas elétricas'],
        ),
      ],
      series: [
        SeriePrevisaoFonte(
          fonteId: 'open_meteo_ecmwf_aifs',
          nomeFonte: 'ECMWF AIFS 0.25°',
          coletadoEm: '2026-12-25T10:13:01Z',
          rodadaModeloUtc: '',
          inicioUtc: '2026-12-25T10:00:00Z',
          passoHoras: 1,
          horizonteHoras: 3,
          resolucaoNativaHoras: 6,
          tempC: [-6.5, double.nan, 28.0],
          pontoOrvalhoC: [-10.0, double.nan, 15.0],
          umidadePct: [0.0, 100.0, double.nan],
          chuvaMm: [0.0, 2.4, double.nan],
          probChuvaPct: [0.0, 100.0, double.nan],
          ventoKmh: [0.0, 22.0, double.nan],
          rajadaKmh: [0.0, 45.0, double.nan],
          ventoDirGraus: [0.0, 360.0, double.nan],
          radiacaoSolarWm2: [0.0, 980.0, double.nan],
          codigoWmo: [0, -1, 99],
          indiceUv: [0.0, 11.0, double.nan],
          indiceUvCeuLimpo: [0.0, 12.0, double.nan],
          neblinaPct: [0.0, 100.0, double.nan],
        ),
      ],
    );
  }

  group('DecodificadorPrevisaoDinamica', () {
    test(
      'decodifica PrevisaoPicoDetalhada em Isolate.run preservando NaN, -1 e temperaturas negativas',
      () async {
        final bytes = Uint8List.fromList(
          criarPrevisaoValidaBase().writeToBuffer(),
        );

        final dec = await DecodificadorPrevisaoDinamica.decodificarEmSegundoPlano(
          bytes,
        );
        expect(dec.picoId, equals('br_mg_cipo'));
        expect(dec.series.single.tempC.first, closeTo(-6.5, 1e-4));
        expect(dec.series.single.tempC[1].isNaN, isTrue);
        expect(dec.series.single.codigoWmo, equals([0, -1, 99]));
      },
    );

    test(
      'rejeita Fail-Fast payload vazio, corrompido, metadados/alertas inválidos e violações físicas com contexto diagnóstico',
      () async {
        Uint8List bytes(PrevisaoPicoDetalhada p) =>
            Uint8List.fromList(p.writeToBuffer());

        expect(
          () => DecodificadorPrevisaoDinamica.decodificarSincrono(Uint8List(0)),
          throwsFormatException,
        );
        await expectLater(
          DecodificadorPrevisaoDinamica.decodificarEmSegundoPlano(
            Uint8List.fromList([0xFF, 0xFF, 0xFF, 0xFF, 0xFF]),
          ),
          throwsA(isA<InvalidProtocolBufferException>()),
        );

        final geradoRuim = criarPrevisaoValidaBase()..geradoEm = 'invalido';
        expect(
          () => DecodificadorPrevisaoDinamica.decodificarSincrono(
            bytes(geradoRuim),
          ),
          throwsA(
            isA<FormatException>().having(
              (e) => e.message,
              'message',
              contains('pico=br_mg_cipo'),
            ),
          ),
        );

        final alertaNivel = criarPrevisaoValidaBase();
        alertaNivel.alertasInmet.first.nivel = NivelAlertaInmet_Enum.INDEFINIDO;
        expect(
          () => DecodificadorPrevisaoDinamica.decodificarSincrono(
            bytes(alertaNivel),
          ),
          throwsFormatException,
        );

        final alertaTs = criarPrevisaoValidaBase();
        alertaTs.alertasInmet.first.fimUtc = 'ruim';
        expect(
          () => DecodificadorPrevisaoDinamica.decodificarSincrono(
            bytes(alertaTs),
          ),
          throwsFormatException,
        );

        final metaRuim = criarPrevisaoValidaBase();
        metaRuim.series.first.passoHoras = 0;
        expect(
          () => DecodificadorPrevisaoDinamica.decodificarSincrono(
            bytes(metaRuim),
          ),
          throwsFormatException,
        );

        final wmoRuim = criarPrevisaoValidaBase();
        wmoRuim.series.first.codigoWmo.add(100);
        expect(
          () => DecodificadorPrevisaoDinamica.decodificarSincrono(
            bytes(wmoRuim),
          ),
          throwsFormatException,
        );

        final infRuim = criarPrevisaoValidaBase();
        infRuim.series.first.tempC.add(double.infinity);
        expect(
          () => DecodificadorPrevisaoDinamica.decodificarSincrono(
            bytes(infRuim),
          ),
          throwsA(
            isA<FormatException>().having(
              (e) => e.message,
              'message',
              allOf(
                contains('pico=br_mg_cipo'),
                contains('fonte=open_meteo_ecmwf_aifs'),
                contains('campo=temp_c'),
              ),
            ),
          ),
        );

        void esperarForaFaixa(
          void Function(SeriePrevisaoFonte s) corromper,
          String campoEsperado,
        ) {
          final p = criarPrevisaoValidaBase();
          corromper(p.series.first);
          expect(
            () => DecodificadorPrevisaoDinamica.decodificarSincrono(bytes(p)),
            throwsA(
              isA<FormatException>().having(
                (e) => e.message,
                'message',
                allOf(
                  contains('pico=br_mg_cipo'),
                  contains('fonte=open_meteo_ecmwf_aifs'),
                  contains('campo=$campoEsperado'),
                ),
              ),
            ),
          );
        }

        esperarForaFaixa((s) => s.chuvaMm.add(-0.02), 'chuva_mm');
        esperarForaFaixa((s) => s.ventoKmh.add(-0.5), 'vento_kmh');
        esperarForaFaixa((s) => s.rajadaKmh.add(-1.0), 'rajada_kmh');
        esperarForaFaixa(
          (s) => s.radiacaoSolarWm2.add(-2.0),
          'radiacao_solar_wm2',
        );
        esperarForaFaixa((s) => s.indiceUv.add(-0.1), 'indice_uv');
        esperarForaFaixa(
          (s) => s.indiceUvCeuLimpo.add(-0.1),
          'indice_uv_ceu_limpo',
        );
        esperarForaFaixa((s) => s.umidadePct.add(-0.1), 'umidade_pct');
        esperarForaFaixa((s) => s.umidadePct.add(101.0), 'umidade_pct');
        esperarForaFaixa((s) => s.probChuvaPct.add(-0.1), 'prob_chuva_pct');
        esperarForaFaixa((s) => s.probChuvaPct.add(101.0), 'prob_chuva_pct');
        esperarForaFaixa((s) => s.neblinaPct.add(-0.1), 'neblina_pct');
        esperarForaFaixa((s) => s.neblinaPct.add(101.0), 'neblina_pct');
        esperarForaFaixa((s) => s.ventoDirGraus.add(-1.0), 'vento_dir_graus');
        esperarForaFaixa((s) => s.ventoDirGraus.add(360.5), 'vento_dir_graus');
      },
    );

    test(
      'validarResumoDiaPrevisao inclui contexto diagnóstico sem afetar fingerprint do Sentry',
      () {
        DecodificadorPrevisaoDinamica.validarResumoDiaPrevisao(
          ResumoDiaPrevisao(
            dataLocal: '2026-12-25',
            modelosComChuva: 1,
            totalModelos: 3,
            chuvaMinMm: 0.0,
            chuvaMedianaMm: 1.2,
            chuvaMaxMm: 4.5,
            tempMinC: 15.0,
            tempMaxC: 28.0,
          ),
          picoId: 'br_mg_araxa_bocaina_boulders',
        );

        expect(
          () => DecodificadorPrevisaoDinamica.validarResumoDiaPrevisao(
            ResumoDiaPrevisao(dataLocal: '25/12/2026'),
            picoId: 'br_mg_araxa_bocaina_boulders',
          ),
          throwsFormatException,
        );
        expect(
          () => DecodificadorPrevisaoDinamica.validarResumoDiaPrevisao(
            ResumoDiaPrevisao(
              dataLocal: '2026-12-25',
              modelosComChuva: 4,
              totalModelos: 2,
            ),
            picoId: 'br_mg_araxa_bocaina_boulders',
          ),
          throwsFormatException,
        );

        FormatException? erro;
        try {
          DecodificadorPrevisaoDinamica.validarResumoDiaPrevisao(
            ResumoDiaPrevisao(
              dataLocal: '2026-12-29',
              modelosComChuva: 0,
              totalModelos: 7,
              chuvaMinMm: -500.0,
              chuvaMedianaMm: 0.0,
              chuvaMaxMm: 1.0,
              tempMinC: 15.0,
              tempMaxC: 25.0,
            ),
            picoId: 'br_mg_araxa_bocaina_boulders',
          );
        } on FormatException catch (e) {
          erro = e;
        }
        expect(erro, isNotNull);
        expect(erro!.message, contains('pico=br_mg_araxa_bocaina_boulders'));
        expect(erro.message, contains('data=2026-12-29'));
        expect(erro.message, contains('campo=chuva_min_mm'));
        expect(
          AppLogger.gerarFingerprintFalhaSync(
            servico: 'sync-dinamico',
            error: erro,
            uri: Uri.parse('https://dinamico.arestaclimb.com/v1/indice.binarypb'),
          ),
          equals(<String>[
            'sync-dinamico',
            'FormatException',
            'dinamico.arestaclimb.com/v1/indice.binarypb',
            'sem-status',
          ]),
        );

        expect(
          () => DecodificadorPrevisaoDinamica.validarResumoDiaPrevisao(
            ResumoDiaPrevisao(
              dataLocal: '2026-12-29',
              tempMaxC: double.infinity,
            ),
            picoId: 'br_mg_araxa_bocaina_boulders',
          ),
          throwsA(
            isA<FormatException>().having(
              (e) => e.message,
              'message',
              contains('campo=temp_max_c'),
            ),
          ),
        );
      },
    );
  });
}
