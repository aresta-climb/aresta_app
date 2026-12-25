// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:isolate';
import 'dart:typed_data';

import 'package:protobuf/protobuf.dart' show PbFieldType;

import '../../aresta_api/proto/generated/dinamico.pb.dart';
import '../../utils/gerador_uid.dart';

/// Decodificador e validador Fail-Fast de `PrevisaoPicoDetalhada`
/// (`v1/picos/{pico_id}/previsao.binarypb`) e `ResumoDiaPrevisao`.
///
/// Executa desserialização Protobuf e checagens de contrato, metadados, alertas INMET e
/// faixas físicas em [Isolate.run], protegendo o orçamento de meio frame do UI Isolate
/// (Princípio IX), preservando `NaN` e `-1` como ausências honestas e emitindo contexto
/// diagnóstico estruturado `[pico=..., data/fonte=..., campo=..., valor=...]` nas exceções.
abstract final class DecodificadorPrevisaoDinamica {
  static final RegExp _regexDataLocal = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  /// Faixas físicas canônicas por número de tag Protobuf em `SeriePrevisaoFonte`
  /// (`dinamico.proto`): percentuais `0..100` (tags 11, 13, 21), grandezas não-negativas
  /// `>= 0` (tags 12, 14, 15, 17, 19, 20) e direção angular `0..360` (tag 16).
  static const Map<int, ({double? minimo, double? maximo})>
      _faixasFisicasPorTag = <int, ({double? minimo, double? maximo})>{
    11: (minimo: 0.0, maximo: 100.0), // umidade_pct
    12: (minimo: 0.0, maximo: null), // chuva_mm
    13: (minimo: 0.0, maximo: 100.0), // prob_chuva_pct
    14: (minimo: 0.0, maximo: null), // velocidade do vento a 10 m
    15: (minimo: 0.0, maximo: null), // rajada_kmh
    16: (minimo: 0.0, maximo: 360.0), // vento_dir_graus
    17: (minimo: 0.0, maximo: null), // radiacao_solar_wm2
    19: (minimo: 0.0, maximo: null), // indice_uv
    20: (minimo: 0.0, maximo: null), // indice_uv_ceu_limpo
    21: (minimo: 0.0, maximo: 100.0), // neblina_pct
  };

  /// Decodifica e valida `PrevisaoPicoDetalhada` em segundo plano via [Isolate.run].
  static Future<PrevisaoPicoDetalhada> decodificarEmSegundoPlano(
    Uint8List bytes,
  ) {
    final copiaSegura = Uint8List.fromList(bytes);
    return Isolate.run(() => decodificarSincrono(copiaSegura));
  }

  /// Executa desserialização Protobuf e validação estrita Fail-Fast de `PrevisaoPicoDetalhada`.
  static PrevisaoPicoDetalhada decodificarSincrono(Uint8List bytes) {
    if (bytes.isEmpty) {
      throw const FormatException(
        'Payload binário de PrevisaoPicoDetalhada vazio.',
      );
    }

    final previsao = PrevisaoPicoDetalhada.fromBuffer(bytes);
    validarPicoIdSeguro(previsao.picoId);

    final gerado = DateTime.tryParse(previsao.geradoEm);
    if (previsao.geradoEm.isEmpty || gerado == null) {
      throw FormatException(
        'Timestamp gerado_em inválido em PrevisaoPicoDetalhada '
        '[pico=${previsao.picoId}].',
      );
    }

    for (final alerta in previsao.alertasInmet) {
      _validarAlertaInmet(alerta, picoId: previsao.picoId);
    }
    for (final serie in previsao.series) {
      _validarSeriePrevisao(serie, picoId: previsao.picoId);
    }
    return previsao;
  }

  /// Valida invariantes temporais, de contagem e físicas de [dia] em `ResumoDinamicoPico`.
  static void validarResumoDiaPrevisao(
    ResumoDiaPrevisao dia, {
    required String picoId,
  }) {
    if (!_regexDataLocal.hasMatch(dia.dataLocal) ||
        DateTime.tryParse(dia.dataLocal) == null) {
      throw FormatException(
        'data_local inválida em ResumoDiaPrevisao '
        '[pico=$picoId, data=${dia.dataLocal}].',
      );
    }
    if (dia.totalModelos < 0 ||
        dia.modelosComChuva < 0 ||
        dia.modelosComChuva > dia.totalModelos) {
      throw FormatException(
        'Contagem de modelos inválida em ResumoDiaPrevisao '
        '[pico=$picoId, data=${dia.dataLocal}, '
        'modelos_com_chuva=${dia.modelosComChuva}, '
        'total_modelos=${dia.totalModelos}].',
      );
    }
    final camposChuva = <(String, double)>[
      ('chuva_min_mm', dia.chuvaMinMm),
      ('chuva_mediana_mm', dia.chuvaMedianaMm),
      ('chuva_max_mm', dia.chuvaMaxMm),
    ];
    for (final (campo, chuva) in camposChuva) {
      if (chuva.isInfinite || (chuva.isFinite && chuva < 0)) {
        throw FormatException(
          'Valor de chuva inválido em ResumoDiaPrevisao '
          '[pico=$picoId, data=${dia.dataLocal}, campo=$campo, valor=$chuva].',
        );
      }
    }
    final camposTemp = <(String, double)>[
      ('temp_min_c', dia.tempMinC),
      ('temp_max_c', dia.tempMaxC),
    ];
    for (final (campo, temp) in camposTemp) {
      if (temp.isInfinite) {
        throw FormatException(
          'Valor de temperatura infinito em ResumoDiaPrevisao '
          '[pico=$picoId, data=${dia.dataLocal}, campo=$campo, valor=$temp].',
        );
      }
    }
  }

  static void _validarAlertaInmet(
    AlertaOficialInmet alerta, {
    required String picoId,
  }) {
    if (alerta.idAviso.isEmpty ||
        alerta.evento.isEmpty ||
        alerta.nivel == NivelAlertaInmet_Enum.INDEFINIDO) {
      throw FormatException(
        'Campos obrigatórios ou nível inválidos em AlertaOficialInmet '
        '[pico=$picoId].',
      );
    }
    for (final ts in [alerta.inicioUtc, alerta.fimUtc]) {
      if (ts.isNotEmpty && DateTime.tryParse(ts) == null) {
        throw FormatException(
          'Timestamp inválido em AlertaOficialInmet '
          '[pico=$picoId, id_aviso=${alerta.idAviso}].',
        );
      }
    }
  }

  static void _validarSeriePrevisao(
    SeriePrevisaoFonte serie, {
    required String picoId,
  }) {
    final fonteId = serie.fonteId;
    if (fonteId.isEmpty ||
        serie.passoHoras <= 0 ||
        serie.horizonteHoras < 0 ||
        serie.resolucaoNativaHoras <= 0 ||
        DateTime.tryParse(serie.coletadoEm) == null ||
        DateTime.tryParse(serie.inicioUtc) == null) {
      throw FormatException(
        'Metadados inválidos em SeriePrevisaoFonte '
        '[pico=$picoId, fonte=$fonteId].',
      );
    }
    for (final codigo in serie.codigoWmo) {
      if (codigo != -1 && (codigo < 0 || codigo > 99)) {
        throw FormatException(
          'codigo_wmo fora do intervalo válido em SeriePrevisaoFonte '
          '[pico=$picoId, fonte=$fonteId, valor=$codigo].',
        );
      }
    }
    for (final fi in serie.info_.fieldInfo.values) {
      if (fi.isRepeated && (fi.type & PbFieldType.FLOAT_BIT) != 0) {
        final faixa = _faixasFisicasPorTag[fi.tagNumber];
        for (final valor in serie.getField(fi.tagNumber) as List<double>) {
          if (valor.isNaN) continue;
          if (valor.isInfinite) {
            throw FormatException(
              'Valor IEEE-754 infinito inválido em SeriePrevisaoFonte '
              '[pico=$picoId, fonte=$fonteId, campo=${fi.protoName}, valor=$valor].',
            );
          }
          if (faixa != null &&
              ((faixa.minimo != null && valor < faixa.minimo!) ||
                  (faixa.maximo != null && valor > faixa.maximo!))) {
            throw FormatException(
              'Valor fora da faixa física em SeriePrevisaoFonte '
              '[pico=$picoId, fonte=$fonteId, campo=${fi.protoName}, valor=$valor].',
            );
          }
        }
      }
    }
  }
}
