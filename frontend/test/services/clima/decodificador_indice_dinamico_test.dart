// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/dinamico.pb.dart';
import 'package:frontend/data/modelos/modelos_clima_pico.dart';
import 'package:frontend/services/clima/decodificador_indice_dinamico.dart';
import 'package:protobuf/protobuf.dart';

/// Constrói bytes brutos de um `ArtefatoDinamicoPico` com wire controlado para testar
/// compatibilidade de enum aberto (`unknownFields`) e rejeição Fail-Fast de wire corrompido.
Uint8List _codificarArtefatoComCampoTipoBruto({
  required List<int> bytesCampoTipo,
  required String caminhoRelativo,
  required String checksumSha256,
}) {
  final base = ArtefatoDinamicoPico(
    caminhoRelativo: caminhoRelativo,
    checksumSha256: checksumSha256,
  ).writeToBuffer();
  return Uint8List.fromList(<int>[...bytesCampoTipo, ...base]);
}

/// Constrói um `IndiceDinamico` contendo exatamente um `ResumoDinamicoPico` cujo campo `arquivos`
/// (tag 6, length-delimited) recebe os bytes brutos fornecidos.
Uint8List _codificarIndiceComArtefatoBruto(Uint8List bytesArtefatoBruto) {
  final resumo = ResumoDinamicoPico(
    picoId: 'cipo',
    atualizadoEm: '2026-12-19T14:00:00Z',
    alertaInmetMaximo: NivelAlertaInmet_Enum.NENHUM,
    arquivos: [
      ArtefatoDinamicoPico(
        tipo: TipoArtefatoDinamico_Enum.PREVISAO,
        caminhoRelativo: 'v1/picos/cipo/previsao.binarypb',
        checksumSha256: 'a' * 64,
      ),
    ],
  );
  // Anexa um segundo elemento no campo repeated 6 (wire type 2 => tag byte 0x32).
  final resumoBytes = <int>[
    ...resumo.writeToBuffer(),
    0x32,
    ..._codificarVarint(bytesArtefatoBruto.length),
    ...bytesArtefatoBruto,
  ];
  final indiceBase = IndiceDinamico(geradoEm: '2026-12-19T14:30:00Z');
  // Anexa campo repeated 7 (resumos_picos, wire type 2 => tag byte 0x3A).
  return Uint8List.fromList(<int>[
    ...indiceBase.writeToBuffer(),
    0x3A,
    ..._codificarVarint(resumoBytes.length),
    ...resumoBytes,
  ]);
}

List<int> _codificarVarint(int valor) {
  final out = <int>[];
  var v = valor;
  while (v >= 0x80) {
    out.add((v & 0x7F) | 0x80);
    v >>= 7;
  }
  out.add(v);
  return out;
}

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
          arquivos: [
            ArtefatoDinamicoPico(
              tipo: TipoArtefatoDinamico_Enum.PREVISAO,
              caminhoRelativo: 'v1/picos/cipo/previsao.binarypb',
              checksumSha256: 'a' * 64,
            ),
          ],
        ),
        ResumoDinamicoPico(
          picoId: 'urca',
          atualizadoEm: '',
          alertaInmetMaximo: NivelAlertaInmet_Enum.NENHUM,
          diasPrevisao: const [],
          arquivos: const [],
        ),
      ],
    );
  }

  PrevisaoPicoDetalhada criarPrevisaoValidaBase() {
    return PrevisaoPicoDetalhada(
      picoId: 'cipo',
      geradoEm: '2026-12-19T14:30:00Z',
      alertasInmet: [
        AlertaOficialInmet(
          idAviso: 'inmet-2026-01',
          nivel: NivelAlertaInmet_Enum.PERIGO_POTENCIAL,
          evento: 'Chuvas Intensas',
          inicioUtc: '2026-12-19T12:00:00Z',
          fimUtc: '2026-12-20T12:00:00Z',
          descricao: 'Chuva entre 20 e 30 mm/h.',
          riscos: ['Corte de energia elétrica'],
        ),
      ],
      series: [
        SeriePrevisaoFonte(
          fonteId: 'open_meteo_ecmwf',
          nomeFonte: 'ECMWF IFS',
          coletadoEm: '2026-12-19T14:00:00Z',
          rodadaModeloUtc: '2026-12-19T12:00:00Z',
          inicioUtc: '2026-12-19T12:00:00Z',
          passoHoras: 1,
          horizonteHoras: 24,
          resolucaoNativaHoras: 1,
          tempC: [21.5, double.nan],
          chuvaMm: [0.0, 2.4],
          codigoWmo: [0, -1, 61],
        ),
      ],
    );
  }

  group('DecodificadorIndiceDinamico', () {
    test(
      'decodifica IndiceDinamico completo em Isolate.run preservando snapshot, resumos_picos, NaN e artefatos tipados',
      () async {
        final bytes = Uint8List.fromList(criarIndiceValidoBase().writeToBuffer());

        final indice = await DecodificadorIndiceDinamico
            .decodificarIndiceEmSegundoPlano(bytes);
        final snapshot = DecodificadorIndiceDinamico.extrairSnapshotClima(
          indice,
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

        // Resumos por pico e artefatos tipados direto no Protobuf IndiceDinamico
        final resumosPorPico = {
          for (final r in indice.resumosPicos) r.picoId: r,
        };
        expect(resumosPorPico.keys, containsAll(['cipo', 'urca']));
        final resumoCipo = resumosPorPico['cipo']!;
        expect(resumoCipo.atualizadoEm, equals('2026-12-19T14:00:00Z'));
        expect(
          resumoCipo.alertaInmetMaximo,
          equals(NivelAlertaInmet_Enum.PERIGO_POTENCIAL),
        );
        expect(resumoCipo.diasPrevisao, hasLength(2));
        final artefatoPrev = resumoCipo.obterArtefato(
          TipoArtefatoDinamico_Enum.PREVISAO,
        );
        expect(artefatoPrev, isNotNull);
        expect(
          artefatoPrev!.caminhoRelativo,
          equals('v1/picos/cipo/previsao.binarypb'),
        );
        expect(
          DecodificadorIndiceDinamico.extrairNomeArquivoSeguro(
            artefatoPrev.caminhoRelativo,
          ),
          equals('previsao.binarypb'),
        );
        expect(artefatoPrev.checksumSha256, equals('a' * 64));

        final resumoUrca = resumosPorPico['urca']!;
        expect(resumoUrca.atualizadoEm, isEmpty);
        expect(resumoUrca.arquivos, isEmpty);
        expect(
          resumoUrca.obterArtefato(TipoArtefatoDinamico_Enum.PREVISAO),
          isNull,
        );

        // Atalhos de compatibilidade decodificarEmSegundoPlano e decodificarSincrono mantêm contrato
        final apenasSnapshot =
            await DecodificadorIndiceDinamico.decodificarEmSegundoPlano(
          bytes,
          etagIndiceDinamico: 'W/"etag-123"',
        );
        expect(apenasSnapshot.geradoEm, equals(snapshot.geradoEm));
        final snapshotSincrono =
            DecodificadorIndiceDinamico.decodificarSincrono(
          bytes,
          etagIndiceDinamico: 'W/"etag-123"',
        );
        expect(snapshotSincrono.geradoEm, equals(snapshot.geradoEm));
      },
    );

    test(
      'ignora silenciosamente artefato com tipo futuro desconhecido em unknownFields (varint puro) mantendo artefatos conhecidos',
      () async {
        // Campo 1, wire type 0 (varint) => tag 0x08, valor 0x02 (ex.: futuro COMUNIDADE = 2)
        final artefatoFuturo = _codificarArtefatoComCampoTipoBruto(
          bytesCampoTipo: const [0x08, 0x02],
          caminhoRelativo: 'v1/picos/cipo/comunidade.binarypb',
          checksumSha256: 'b' * 64,
        );
        final bytes = _codificarIndiceComArtefatoBruto(artefatoFuturo);

        final indice = await DecodificadorIndiceDinamico
            .decodificarIndiceEmSegundoPlano(bytes);

        final resumo = indice.resumosPicos.singleWhere((r) => r.picoId == 'cipo');
        expect(resumo.arquivos, hasLength(1));
        expect(
          resumo.arquivos.single.tipo,
          equals(TipoArtefatoDinamico_Enum.PREVISAO),
        );
      },
    );

    test(
      'rejeita Fail-Fast artefato com tipo INDEFINIDO (0), ausente ou wire corrompido em unknownFields',
      () {
        // Tipo explicitamente INDEFINIDO (0) no modelo
        final tipoZero = criarIndiceValidoBase();
        tipoZero.resumosPicos.first.arquivos.first.tipo =
            TipoArtefatoDinamico_Enum.INDEFINIDO;
        expect(
          () => DecodificadorIndiceDinamico.decodificarIndiceSincrono(
            Uint8List.fromList(tipoZero.writeToBuffer()),
          ),
          throwsFormatException,
        );

        // Tipo explicitamente codificado na wire como varint 0 (0x08, 0x00)
        final wireZero = _codificarIndiceComArtefatoBruto(
          _codificarArtefatoComCampoTipoBruto(
            bytesCampoTipo: const [0x08, 0x00],
            caminhoRelativo: 'v1/picos/cipo/outro.binarypb',
            checksumSha256: 'b' * 64,
          ),
        );
        expect(
          () => DecodificadorIndiceDinamico.decodificarIndiceSincrono(
            wireZero,
          ),
          throwsFormatException,
        );

        // Tipo ausente (0 bytes de campo 1)
        final semCampoTipo = _codificarIndiceComArtefatoBruto(
          _codificarArtefatoComCampoTipoBruto(
            bytesCampoTipo: const [],
            caminhoRelativo: 'v1/picos/cipo/outro.binarypb',
            checksumSha256: 'b' * 64,
          ),
        );
        expect(
          () => DecodificadorIndiceDinamico.decodificarIndiceSincrono(
            semCampoTipo,
          ),
          throwsFormatException,
        );

        // Wire corrompido no campo 1: wire type 5 (fixed32 => tag 0x0D + 4 bytes)
        final wireFixed32 = _codificarIndiceComArtefatoBruto(
          _codificarArtefatoComCampoTipoBruto(
            bytesCampoTipo: const [0x0D, 0x01, 0x02, 0x03, 0x04],
            caminhoRelativo: 'v1/picos/cipo/outro.binarypb',
            checksumSha256: 'b' * 64,
          ),
        );
        expect(
          () => DecodificadorIndiceDinamico.decodificarIndiceSincrono(
            wireFixed32,
          ),
          throwsFormatException,
        );

        // Wire corrompido no campo 1: wire type 1 (fixed64 => tag 0x09 + 8 bytes)
        final wireFixed64 = _codificarIndiceComArtefatoBruto(
          _codificarArtefatoComCampoTipoBruto(
            bytesCampoTipo: const [
              0x09,
              0x01,
              0x02,
              0x03,
              0x04,
              0x05,
              0x06,
              0x07,
              0x08,
            ],
            caminhoRelativo: 'v1/picos/cipo/outro.binarypb',
            checksumSha256: 'b' * 64,
          ),
        );
        expect(
          () => DecodificadorIndiceDinamico.decodificarIndiceSincrono(
            wireFixed64,
          ),
          throwsFormatException,
        );

        // Wire misto: varint futuro + fixed32 no campo 1 (tag 0x0D + 4 bytes)
        final wireMisto = _codificarIndiceComArtefatoBruto(
          _codificarArtefatoComCampoTipoBruto(
            bytesCampoTipo: const [0x08, 0x02, 0x0D, 0x01, 0x02, 0x03, 0x04],
            caminhoRelativo: 'v1/picos/cipo/outro.binarypb',
            checksumSha256: 'b' * 64,
          ),
        );
        expect(
          () => DecodificadorIndiceDinamico.decodificarIndiceSincrono(
            wireMisto,
          ),
          throwsFormatException,
        );
      },
    );

    test(
      'rejeita Fail-Fast violações de segurança e unicidade em resumos_picos e arquivos',
      () {
        Uint8List bytes(IndiceDinamico indice) =>
            Uint8List.fromList(indice.writeToBuffer());

        // pico_id inválido (traversal / barra / vazio)
        for (final idRuim in ['', '../etc', 'cipo/sub', 'cipo com espaco']) {
          final idx = criarIndiceValidoBase();
          idx.resumosPicos.first.picoId = idRuim;
          expect(
            () => DecodificadorIndiceDinamico.decodificarIndiceSincrono(
              bytes(idx),
            ),
            throwsFormatException,
            reason: 'deveria rejeitar pico_id="$idRuim"',
          );
        }

        // pico_id duplicado em resumos_picos
        final picoDuplicado = criarIndiceValidoBase();
        picoDuplicado.resumosPicos.add(
          ResumoDinamicoPico(
            picoId: 'cipo',
            alertaInmetMaximo: NivelAlertaInmet_Enum.NENHUM,
          ),
        );
        expect(
          () => DecodificadorIndiceDinamico.decodificarIndiceSincrono(
            bytes(picoDuplicado),
          ),
          throwsFormatException,
        );

        // tipo conhecido duplicado no mesmo pico (nomes distintos)
        final tipoDuplicado = criarIndiceValidoBase();
        tipoDuplicado.resumosPicos.first.arquivos.add(
          ArtefatoDinamicoPico(
            tipo: TipoArtefatoDinamico_Enum.PREVISAO,
            caminhoRelativo: 'v1/picos/cipo/previsao_v2.binarypb',
            checksumSha256: 'b' * 64,
          ),
        );
        expect(
          () => DecodificadorIndiceDinamico.decodificarIndiceSincrono(
            bytes(tipoDuplicado),
          ),
          throwsFormatException,
        );

        // nomeArquivo duplicado no mesmo pico
        final nomeDuplicado = criarIndiceValidoBase();
        nomeDuplicado.resumosPicos.first.arquivos.add(
          ArtefatoDinamicoPico(
            tipo: TipoArtefatoDinamico_Enum.PREVISAO,
            caminhoRelativo: 'v2/picos/cipo/previsao.binarypb',
            checksumSha256: 'c' * 64,
          ),
        );
        expect(
          () => DecodificadorIndiceDinamico.decodificarIndiceSincrono(
            bytes(nomeDuplicado),
          ),
          throwsFormatException,
        );

        // caminho_relativo inseguro (esquema, barra invertida, traversal, barra inicial/final, query, fragmento, .tmp)
        const caminhosRuins = <String>[
          '',
          'https://evil.example/previsao.binarypb',
          r'v1\picos\cipo\previsao.binarypb',
          '/v1/picos/cipo/previsao.binarypb',
          'v1/picos/cipo/previsao.binarypb/',
          'v1/picos/../segredo/previsao.binarypb',
          'v1/./picos/cipo/previsao.binarypb',
          'v1//picos/cipo/previsao.binarypb',
          'v1/picos/cipo/previsao.binarypb?v=1',
          'v1/picos/cipo/previsao.binarypb#frag',
          'v1/picos/cipo/previsao.tmp',
          'v1/picos/cipo/previsao.TMP',
        ];
        for (final caminho in caminhosRuins) {
          final idx = criarIndiceValidoBase();
          idx.resumosPicos.first.arquivos.first.caminhoRelativo = caminho;
          expect(
            () => DecodificadorIndiceDinamico.decodificarIndiceSincrono(
              bytes(idx),
            ),
            throwsFormatException,
            reason: 'deveria rejeitar caminho_relativo="$caminho"',
          );
        }

        // checksum_sha256 fora de ^[0-9a-f]{64}$
        for (final hashRuim in ['', 'abc', 'A' * 64, 'g' * 64, 'a' * 63]) {
          final idx = criarIndiceValidoBase();
          idx.resumosPicos.first.arquivos.first.checksumSha256 = hashRuim;
          expect(
            () => DecodificadorIndiceDinamico.decodificarIndiceSincrono(
              bytes(idx),
            ),
            throwsFormatException,
            reason: 'deveria rejeitar checksum="$hashRuim"',
          );
        }

        // atualizado_em inválido quando preenchido
        final atualizadoRuim = criarIndiceValidoBase();
        atualizadoRuim.resumosPicos.first.atualizadoEm = 'nao-iso';
        expect(
          () => DecodificadorIndiceDinamico.decodificarIndiceSincrono(
            bytes(atualizadoRuim),
          ),
          throwsFormatException,
        );

        // alerta_inmet_maximo INDEFINIDO
        final alertaIndef = criarIndiceValidoBase();
        alertaIndef.resumosPicos.first.alertaInmetMaximo =
            NivelAlertaInmet_Enum.INDEFINIDO;
        expect(
          () => DecodificadorIndiceDinamico.decodificarIndiceSincrono(
            bytes(alertaIndef),
          ),
          throwsFormatException,
        );

        // dias_previsao: data_local inválida, modelos_com_chuva > total_modelos, chuva negativa ou infinita
        final diaDataRuim = criarIndiceValidoBase();
        diaDataRuim.resumosPicos.first.diasPrevisao.first.dataLocal =
            '19/12/2026';
        expect(
          () => DecodificadorIndiceDinamico.decodificarIndiceSincrono(
            bytes(diaDataRuim),
          ),
          throwsFormatException,
        );

        final diaContagemRuim = criarIndiceValidoBase();
        diaContagemRuim.resumosPicos.first.diasPrevisao.first.modelosComChuva =
            8;
        expect(
          () => DecodificadorIndiceDinamico.decodificarIndiceSincrono(
            bytes(diaContagemRuim),
          ),
          throwsFormatException,
        );

        final diaChuvaInfinita = criarIndiceValidoBase();
        diaChuvaInfinita.resumosPicos.first.diasPrevisao.first.chuvaMaxMm =
            double.infinity;
        expect(
          () => DecodificadorIndiceDinamico.decodificarIndiceSincrono(
            bytes(diaChuvaInfinita),
          ),
          throwsFormatException,
        );

        final diaChuvaNegativa = criarIndiceValidoBase();
        diaChuvaNegativa.resumosPicos.first.diasPrevisao.first.chuvaMinMm =
            -0.5;
        expect(
          () => DecodificadorIndiceDinamico.decodificarIndiceSincrono(
            bytes(diaChuvaNegativa),
          ),
          throwsFormatException,
        );

        final diaTempInfinita = criarIndiceValidoBase();
        diaTempInfinita.resumosPicos.first.diasPrevisao.first.tempMaxC =
            double.negativeInfinity;
        expect(
          () => DecodificadorIndiceDinamico.decodificarIndiceSincrono(
            bytes(diaTempInfinita),
          ),
          throwsFormatException,
        );
      },
    );

    test(
      'decodifica e valida PrevisaoPicoDetalhada em Isolate.run preservando NaN e -1 e rejeitando corrupção Fail-Fast',
      () async {
        final previsaoValida = criarPrevisaoValidaBase();
        final bytesValidos = Uint8List.fromList(previsaoValida.writeToBuffer());

        final decodificada = await DecodificadorIndiceDinamico
            .decodificarPrevisaoEmSegundoPlano(bytesValidos);

        expect(decodificada.picoId, equals('cipo'));
        expect(decodificada.geradoEm, equals('2026-12-19T14:30:00Z'));
        expect(decodificada.alertasInmet, hasLength(1));
        expect(decodificada.series, hasLength(1));
        expect(decodificada.series.single.tempC[1].isNaN, isTrue);
        expect(decodificada.series.single.codigoWmo, equals([0, -1, 61]));

        // Buffer vazio -> FormatException
        expect(
          () => DecodificadorIndiceDinamico.decodificarPrevisaoSincrono(
            Uint8List(0),
          ),
          throwsFormatException,
        );

        // Buffer truncado/corrompido -> InvalidProtocolBufferException
        await expectLater(
          DecodificadorIndiceDinamico.decodificarPrevisaoEmSegundoPlano(
            Uint8List.fromList([0xFF, 0xFF, 0xFF, 0xFF, 0xFF]),
          ),
          throwsA(isA<InvalidProtocolBufferException>()),
        );

        // pico_id inválido
        final picoRuim = criarPrevisaoValidaBase()..picoId = '../invalido';
        expect(
          () => DecodificadorIndiceDinamico.decodificarPrevisaoSincrono(
            Uint8List.fromList(picoRuim.writeToBuffer()),
          ),
          throwsFormatException,
        );

        // gerado_em inválido
        final geradoRuim = criarPrevisaoValidaBase()..geradoEm = 'invalido';
        expect(
          () => DecodificadorIndiceDinamico.decodificarPrevisaoSincrono(
            Uint8List.fromList(geradoRuim.writeToBuffer()),
          ),
          throwsFormatException,
        );

        // alerta INMET com nivel INDEFINIDO ou timestamp inválido
        final alertaRuim = criarPrevisaoValidaBase();
        alertaRuim.alertasInmet.first.nivel = NivelAlertaInmet_Enum.INDEFINIDO;
        expect(
          () => DecodificadorIndiceDinamico.decodificarPrevisaoSincrono(
            Uint8List.fromList(alertaRuim.writeToBuffer()),
          ),
          throwsFormatException,
        );
        final alertaDataRuim = criarPrevisaoValidaBase();
        alertaDataRuim.alertasInmet.first.inicioUtc = 'nao-e-data';
        expect(
          () => DecodificadorIndiceDinamico.decodificarPrevisaoSincrono(
            Uint8List.fromList(alertaDataRuim.writeToBuffer()),
          ),
          throwsFormatException,
        );

        // série com fonte_id vazio, passo_horas <= 0, codigo_wmo fora de {-1, 0..99} ou float infinito
        final serieSemFonte = criarPrevisaoValidaBase();
        serieSemFonte.series.first.fonteId = '';
        expect(
          () => DecodificadorIndiceDinamico.decodificarPrevisaoSincrono(
            Uint8List.fromList(serieSemFonte.writeToBuffer()),
          ),
          throwsFormatException,
        );
        final seriePassoZero = criarPrevisaoValidaBase();
        seriePassoZero.series.first.passoHoras = 0;
        expect(
          () => DecodificadorIndiceDinamico.decodificarPrevisaoSincrono(
            Uint8List.fromList(seriePassoZero.writeToBuffer()),
          ),
          throwsFormatException,
        );
        final serieWmoRuim = criarPrevisaoValidaBase();
        serieWmoRuim.series.first.codigoWmo.add(100);
        expect(
          () => DecodificadorIndiceDinamico.decodificarPrevisaoSincrono(
            Uint8List.fromList(serieWmoRuim.writeToBuffer()),
          ),
          throwsFormatException,
        );
        final serieInfinita = criarPrevisaoValidaBase();
        serieInfinita.series.first.tempC.add(double.infinity);
        expect(
          () => DecodificadorIndiceDinamico.decodificarPrevisaoSincrono(
            Uint8List.fromList(serieInfinita.writeToBuffer()),
          ),
          throwsFormatException,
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
