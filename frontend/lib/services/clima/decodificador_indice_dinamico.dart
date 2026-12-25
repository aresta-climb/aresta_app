// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:isolate';
import 'dart:typed_data';

import 'package:protobuf/protobuf.dart' show PbFieldType;

import '../../aresta_api/proto/generated/dinamico.pb.dart';
import '../../data/modelos/modelos_clima_pico.dart';
import '../../utils/gerador_uid.dart' as gerador_uid;
import 'decodificador_comunidade_dinamica.dart';

/// Utilitários de acesso sobre [ResumoDinamicoPico] validado pelo [DecodificadorIndiceDinamico].
extension ResumoDinamicoPicoExtensao on ResumoDinamicoPico {
  /// Retorna o artefato declarado para [tipo], ou `null` quando o pico não o anuncia.
  ArtefatoDinamicoPico? obterArtefato(TipoArtefatoDinamico_Enum tipo) {
    for (final artefato in arquivos) {
      if (artefato.tipo == tipo) return artefato;
    }
    return null;
  }
}

/// Decodificador e validador canônico de `IndiceDinamico` (`v1/indice.binarypb`),
/// `PrevisaoPicoDetalhada` (`v1/picos/{pico_id}/previsao.binarypb`) e
/// `ComunidadePico` (`v1/picos/{pico_id}/comunidade.binarypb`) com validação Fail-Fast.
///
/// Delega a desserialização Protobuf e as checagens de contrato, unicidade e segurança para
/// um Isolate dedicado via [Isolate.run], preservando o orçamento de meio frame do UI Isolate
/// (Princípio IX), devolvendo diretamente os próprios Protobufs validados sem wrappers
/// redundantes e jamais fabricando zeros sobre sentinelas IEEE-754 `NaN` ou `-1`.
abstract final class DecodificadorIndiceDinamico {
  /// Padrão seguro exigido para identificadores de pico usados em caminhos de disco e URLs.
  static final RegExp regexPicoIdValido = gerador_uid.regexPicoIdValido;

  /// Padrão canônico para checksums SHA-256 hexadecimais minúsculos (64 caracteres).
  static final RegExp regexSha256Hex = RegExp(r'^[0-9a-f]{64}$');

  static final RegExp _regexDataLocal = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  /// Limite máximo de caracteres para comentários públicos de beta.
  static const int limiteTextoComentarioComunidade =
      DecodificadorComunidadeDinamica.limiteTextoComentarioComunidade;

  /// Limite máximo de caracteres para detalhe textual de alertas de segurança.
  static const int limiteDetalheAlertaComunidade =
      DecodificadorComunidadeDinamica.limiteDetalheAlertaComunidade;

  /// Valida [picoId] contra [regexPicoIdValido], lançando [FormatException] se inseguro.
  static void validarPicoId(String picoId) =>
      gerador_uid.validarPicoIdSeguro(picoId);

  /// Valida [caminho] contra traversal/esquemas/nomes reservados e retorna o nome-base seguro.
  static String extrairNomeArquivoSeguro(String caminho) {
    if (caminho.isEmpty ||
        caminho.contains('://') ||
        caminho.contains(r'\') ||
        caminho.startsWith('/') ||
        caminho.endsWith('/') ||
        caminho.contains('?') ||
        caminho.contains('#')) {
      throw FormatException(
        'caminho_relativo inseguro em ArtefatoDinamicoPico: "$caminho".',
      );
    }
    final segmentos = caminho.split('/');
    for (final seg in segmentos) {
      if (seg.isEmpty || seg == '.' || seg == '..') {
        throw FormatException(
          'Segmento inválido em caminho_relativo: "$caminho".',
        );
      }
    }
    final nomeArquivo = segmentos.last;
    if (nomeArquivo.toLowerCase().endsWith('.tmp')) {
      throw FormatException(
        'Nome de arquivo reservado (.tmp) em caminho_relativo: "$caminho".',
      );
    }
    return nomeArquivo;
  }

  /// Decodifica [bytes] de `v1/indice.binarypb` em [SnapshotClimaAltimetria] via [Isolate.run].
  static Future<SnapshotClimaAltimetria> decodificarEmSegundoPlano(
    Uint8List bytes, {
    String? etagIndiceDinamico,
  }) {
    final copiaSegura = Uint8List.fromList(bytes);
    final etag = etagIndiceDinamico;
    return Isolate.run(
      () => decodificarSincrono(
        copiaSegura,
        etagIndiceDinamico: etag,
      ),
    );
  }

  /// Decodifica e valida `IndiceDinamico` em segundo plano via [Isolate.run], devolvendo
  /// diretamente o Protobuf [IndiceDinamico] normalizado (tipos futuros desconhecidos removidos
  /// de `resumo.arquivos` sem erro).
  static Future<IndiceDinamico> decodificarIndiceEmSegundoPlano(
    Uint8List bytes,
  ) {
    final copiaSegura = Uint8List.fromList(bytes);
    return Isolate.run(() => decodificarIndiceSincrono(copiaSegura));
  }

  /// Atalho síncrono que valida [bytes] e devolve o [SnapshotClimaAltimetria] projetado.
  static SnapshotClimaAltimetria decodificarSincrono(
    Uint8List bytes, {
    String? etagIndiceDinamico,
  }) {
    return _decodificarEValidar(
      bytes,
      etagIndiceDinamico: etagIndiceDinamico,
    ).snapshot;
  }

  /// Executa desserialização Protobuf e validação estrita Fail-Fast de `IndiceDinamico`,
  /// devolvendo diretamente o Protobuf validado.
  ///
  /// Lança [FormatException] para violações de invariantes de contrato/segurança e propaga
  /// `InvalidProtocolBufferException` quando o buffer binário estiver truncado ou corrompido.
  static IndiceDinamico decodificarIndiceSincrono(Uint8List bytes) {
    return _decodificarEValidar(bytes).indice;
  }

  static ({IndiceDinamico indice, SnapshotClimaAltimetria snapshot})
      _decodificarEValidar(
    Uint8List bytes, {
    String? etagIndiceDinamico,
  }) {
    if (bytes.isEmpty) {
      throw const FormatException('Payload binário de IndiceDinamico vazio.');
    }

    final indice = IndiceDinamico.fromBuffer(bytes);
    final snapshot = extrairSnapshotClima(
      indice,
      etagIndiceDinamico: etagIndiceDinamico,
    );
    _validarENormalizarResumosPicos(indice);
    return (indice: indice, snapshot: snapshot);
  }

  /// Projeta um [IndiceDinamico] Protobuf para [SnapshotClimaAltimetria] validando todas as
  /// invariantes climáticas e de observabilidade (sem re-parsear bytes nem duplicar disco).
  static SnapshotClimaAltimetria extrairSnapshotClima(
    IndiceDinamico indice, {
    String? etagIndiceDinamico,
  }) {
    final gerado = DateTime.tryParse(indice.geradoEm);
    if (indice.geradoEm.isEmpty || gerado == null) {
      throw const FormatException(
        'Timestamp gerado_em inválido em IndiceDinamico.',
      );
    }

    final bolhasChuva =
        indice.bolhasChuva.map(_converterBolhaChuva).toList(growable: false);
    final bolhasIncendio = indice.bolhasIncendio
        .map(_converterBolhaIncendio)
        .toList(growable: false);

    final chuva24hPorPico = <String, Chuva24hPico>{};
    for (final registro in indice.chuva24hPorPico) {
      if (registro.picoId.isEmpty) {
        throw const FormatException('pico_id vazio em Chuva24hPicoDinamico.');
      }
      chuva24hPorPico[registro.picoId] = _converterChuva24h(registro);
    }

    final picosSobRadar = <String>{};
    for (final picoId in indice.picosSobRadar) {
      if (picoId.isEmpty) {
        throw const FormatException(
          'Identificador vazio em picos_sob_radar de IndiceDinamico.',
        );
      }
      picosSobRadar.add(picoId);
    }

    final saudeFontes = <String, EstadoSaudeFonteClima>{};
    for (final fonte in indice.saudeFontes) {
      if (fonte.fonteId.isEmpty) {
        throw const FormatException('fonte_id vazio em SaudeFonteDinamica.');
      }
      saudeFontes[fonte.fonteId] = _converterSaudeFonte(fonte);
    }

    final etagLimpo = etagIndiceDinamico?.trim();
    return SnapshotClimaAltimetria(
      geradoEm: gerado.toUtc(),
      bolhasChuva: List<BolhaChuvaRegional>.unmodifiable(bolhasChuva),
      bolhasIncendio: List<BolhaIncendioRegional>.unmodifiable(bolhasIncendio),
      chuva24hPorPico: Map<String, Chuva24hPico>.unmodifiable(chuva24hPorPico),
      picosSobRadar: Set<String>.unmodifiable(picosSobRadar),
      altimetriaPorPico: const {},
      saudeFontes: Map<String, EstadoSaudeFonteClima>.unmodifiable(saudeFontes),
      etagIndiceDinamico:
          etagLimpo != null && etagLimpo.isNotEmpty ? etagLimpo : null,
    );
  }

  /// Decodifica e valida `PrevisaoPicoDetalhada` em segundo plano via [Isolate.run].
  static Future<PrevisaoPicoDetalhada> decodificarPrevisaoEmSegundoPlano(
    Uint8List bytes,
  ) {
    final copiaSegura = Uint8List.fromList(bytes);
    return Isolate.run(() => decodificarPrevisaoSincrono(copiaSegura));
  }

  /// Executa desserialização Protobuf e validação estrita Fail-Fast de `PrevisaoPicoDetalhada`.
  static PrevisaoPicoDetalhada decodificarPrevisaoSincrono(Uint8List bytes) {
    if (bytes.isEmpty) {
      throw const FormatException('Payload binário de PrevisaoPicoDetalhada vazio.');
    }

    final previsao = PrevisaoPicoDetalhada.fromBuffer(bytes);
    validarPicoId(previsao.picoId);

    final gerado = DateTime.tryParse(previsao.geradoEm);
    if (previsao.geradoEm.isEmpty || gerado == null) {
      throw const FormatException('Timestamp gerado_em inválido em PrevisaoPicoDetalhada.');
    }

    for (final alerta in previsao.alertasInmet) {
      _validarAlertaInmet(alerta);
    }
    for (final serie in previsao.series) {
      _validarSeriePrevisao(serie);
    }
    return previsao;
  }

  /// Decodifica e valida `ComunidadePico` em segundo plano via [Isolate.run].
  static Future<ComunidadePico> decodificarComunidadeEmSegundoPlano(
    Uint8List bytes,
  ) => DecodificadorComunidadeDinamica.decodificarEmSegundoPlano(bytes);

  /// Executa desserialização Protobuf e validação estrita Fail-Fast de `ComunidadePico`.
  static ComunidadePico decodificarComunidadeSincrono(Uint8List bytes) =>
      DecodificadorComunidadeDinamica.decodificarSincrono(bytes);

  static void _validarENormalizarResumosPicos(IndiceDinamico indice) {
    final picosVistos = <String>{};
    for (final resumo in indice.resumosPicos) {
      validarPicoId(resumo.picoId);
      if (!picosVistos.add(resumo.picoId)) {
        throw FormatException(
          'pico_id duplicado em resumos_picos: "${resumo.picoId}".',
        );
      }
      if (resumo.atualizadoEm.isNotEmpty &&
          DateTime.tryParse(resumo.atualizadoEm) == null) {
        throw const FormatException(
          'Timestamp atualizado_em inválido em ResumoDinamicoPico.',
        );
      }
      if (resumo.alertaInmetMaximo == NivelAlertaInmet_Enum.INDEFINIDO) {
        throw const FormatException(
          'alerta_inmet_maximo INDEFINIDO em ResumoDinamicoPico.',
        );
      }
      for (final dia in resumo.diasPrevisao) {
        _validarResumoDiaPrevisao(dia);
      }

      final arquivosValidos = <ArtefatoDinamicoPico>[];
      final tiposVistos = <TipoArtefatoDinamico_Enum>{};
      final nomesVistos = <String>{};

      for (final artefato in resumo.arquivos) {
        if (!artefato.hasTipo() ||
            artefato.tipo == TipoArtefatoDinamico_Enum.INDEFINIDO) {
          final campoDesconhecido =
              artefato.hasTipo() ? null : artefato.unknownFields.getField(1);
          final ehTipoFuturoValido = campoDesconhecido != null &&
              campoDesconhecido.varints.isNotEmpty &&
              campoDesconhecido.fixed32s.isEmpty &&
              campoDesconhecido.fixed64s.isEmpty &&
              campoDesconhecido.lengthDelimited.isEmpty &&
              campoDesconhecido.groups.isEmpty;
          if (ehTipoFuturoValido) {
            continue;
          }
          throw const FormatException(
            'TipoArtefatoDinamico ausente, indefinido ou corrompido em ArtefatoDinamicoPico.',
          );
        }

        final nomeArquivo = extrairNomeArquivoSeguro(artefato.caminhoRelativo);
        if (!regexSha256Hex.hasMatch(artefato.checksumSha256)) {
          throw FormatException(
            'checksum_sha256 inválido em ArtefatoDinamicoPico: "${artefato.checksumSha256}".',
          );
        }
        if (!nomesVistos.add(nomeArquivo) || !tiposVistos.add(artefato.tipo)) {
          throw FormatException(
            'Artefato duplicado (tipo=${artefato.tipo.name}, arquivo=$nomeArquivo) em "${resumo.picoId}".',
          );
        }
        arquivosValidos.add(artefato);
      }

      if (arquivosValidos.length != resumo.arquivos.length) {
        resumo.arquivos
          ..clear()
          ..addAll(arquivosValidos);
      }
    }
  }

  static void _validarResumoDiaPrevisao(ResumoDiaPrevisao dia) {
    if (!_regexDataLocal.hasMatch(dia.dataLocal) ||
        DateTime.tryParse(dia.dataLocal) == null) {
      throw FormatException(
        'data_local inválida em ResumoDiaPrevisao: "${dia.dataLocal}".',
      );
    }
    if (dia.totalModelos < 0 ||
        dia.modelosComChuva < 0 ||
        dia.modelosComChuva > dia.totalModelos) {
      throw const FormatException(
        'Contagem de modelos inválida em ResumoDiaPrevisao.',
      );
    }
    for (final chuva in [dia.chuvaMinMm, dia.chuvaMedianaMm, dia.chuvaMaxMm]) {
      if (chuva.isInfinite || (chuva.isFinite && chuva < 0)) {
        throw const FormatException(
          'Valor de chuva inválido em ResumoDiaPrevisao.',
        );
      }
    }
    for (final temp in [dia.tempMinC, dia.tempMaxC]) {
      if (temp.isInfinite) {
        throw const FormatException(
          'Valor de temperatura infinito em ResumoDiaPrevisao.',
        );
      }
    }
  }

  static void _validarAlertaInmet(AlertaOficialInmet alerta) {
    if (alerta.idAviso.isEmpty ||
        alerta.evento.isEmpty ||
        alerta.nivel == NivelAlertaInmet_Enum.INDEFINIDO) {
      throw const FormatException(
        'Campos obrigatórios ou nível inválidos em AlertaOficialInmet.',
      );
    }
    for (final ts in [alerta.inicioUtc, alerta.fimUtc]) {
      if (ts.isNotEmpty && DateTime.tryParse(ts) == null) {
        throw const FormatException(
          'Timestamp inválido em AlertaOficialInmet.',
        );
      }
    }
  }

  static void _validarSeriePrevisao(SeriePrevisaoFonte serie) {
    if (serie.fonteId.isEmpty ||
        serie.passoHoras <= 0 ||
        serie.horizonteHoras < 0 ||
        serie.resolucaoNativaHoras <= 0 ||
        DateTime.tryParse(serie.coletadoEm) == null ||
        DateTime.tryParse(serie.inicioUtc) == null) {
      throw const FormatException(
        'Metadados inválidos em SeriePrevisaoFonte.',
      );
    }
    for (final codigo in serie.codigoWmo) {
      if (codigo != -1 && (codigo < 0 || codigo > 99)) {
        throw FormatException(
          'codigo_wmo fora do intervalo válido (-1 ou 0..99): $codigo.',
        );
      }
    }
    for (final fi in serie.info_.fieldInfo.values) {
      if (fi.isRepeated && (fi.type & PbFieldType.FLOAT_BIT) != 0) {
        for (final valor in serie.getField(fi.tagNumber) as List<double>) {
          if (valor.isInfinite) {
            throw const FormatException(
              'Valor IEEE-754 infinito inválido em SeriePrevisaoFonte.',
            );
          }
        }
      }
    }
  }

  static BolhaChuvaRegional _converterBolhaChuva(BolhaChuvaDinamica bolha) {
    _validarCoordenada(bolha.lat, bolha.lon, 'BolhaChuvaDinamica');
    if (bolha.id.isEmpty ||
        !bolha.intensidadeMmH.isFinite ||
        bolha.intensidadeMmH < 0 ||
        !bolha.deslocamentoRumoGraus.isFinite ||
        !bolha.deslocamentoKmh.isFinite ||
        bolha.deslocamentoKmh < 0) {
      throw const FormatException(
        'Atributos inválidos em BolhaChuvaDinamica.',
      );
    }

    final deslocamentoMedido = switch (bolha.fonteDeslocamento) {
      FonteDeslocamentoChuva_Enum.RADAR => true,
      FonteDeslocamentoChuva_Enum.INDISPONIVEL => false,
      _ => throw const FormatException(
          'fonte_deslocamento indefinida ou inválida em BolhaChuvaDinamica.',
        ),
    };

    final contornoExterno = _decodificarAnelGeo(
      bolha.contornoExternoLonLatGraus,
      'bolhas_chuva.contorno_externo',
    );
    final nucleos = bolha.nucleosIntensos
        .map(
          (anel) => _decodificarAnelGeo(
            anel.lonLatGraus,
            'bolhas_chuva.nucleos_intensos',
          ),
        )
        .toList(growable: false);

    final rastros = bolha.rastrosPassados.map((rastro) {
      if (rastro.horasAtras <= 0) {
        throw const FormatException(
          'horas_atras inválido em RastroPassadoDinamico.',
        );
      }
      return RastroPassadoTempestade(
        horasAtras: rastro.horasAtras,
        contorno: _decodificarAnelGeo(
          rastro.contornoLonLatGraus,
          'bolhas_chuva.rastros_passados',
        ),
      );
    }).toList(growable: false)
      ..sort((a, b) => b.horasAtras.compareTo(a.horasAtras));

    return BolhaChuvaRegional(
      id: bolha.id,
      latitude: bolha.lat,
      longitude: bolha.lon,
      intensidadeMmHora: bolha.intensidadeMmH,
      deslocamentoRumoGraus:
          ((bolha.deslocamentoRumoGraus % 360.0) + 360.0) % 360.0,
      deslocamentoKmh: bolha.deslocamentoKmh,
      deslocamentoMedido: deslocamentoMedido,
      contornoExterno: contornoExterno,
      nucleosIntensos: List<List<PontoContornoGeo>>.unmodifiable(nucleos),
      rastrosPassados: List<RastroPassadoTempestade>.unmodifiable(rastros),
    );
  }

  static BolhaIncendioRegional _converterBolhaIncendio(
    BolhaIncendioDinamica incendio,
  ) {
    _validarCoordenada(incendio.lat, incendio.lon, 'BolhaIncendioDinamica');
    if (incendio.id.isEmpty ||
        !incendio.potenciaFrpMw.isFinite ||
        incendio.potenciaFrpMw <= 0 ||
        incendio.totalFocos < 1) {
      throw const FormatException(
        'Atributos inválidos em BolhaIncendioDinamica.',
      );
    }

    final contornoExterno = _decodificarAnelGeo(
      incendio.contornoExternoLonLatGraus,
      'bolhas_incendio.contorno_externo',
    );
    final nucleos = incendio.nucleosIntensos
        .map(
          (anel) => _decodificarAnelGeo(
            anel.lonLatGraus,
            'bolhas_incendio.nucleos_intensos',
          ),
        )
        .toList(growable: false);

    return BolhaIncendioRegional(
      id: incendio.id,
      latitude: incendio.lat,
      longitude: incendio.lon,
      potenciaFrpMw: incendio.potenciaFrpMw,
      totalFocos: incendio.totalFocos,
      fonteSatelite: incendio.fonteSatelite.isNotEmpty
          ? incendio.fonteSatelite
          : 'INPE_BDQUEIMADAS_NASA_VIIRS_MODIS',
      contornoExterno: contornoExterno,
      nucleosIntensos: List<List<PontoContornoGeo>>.unmodifiable(nucleos),
    );
  }

  static Chuva24hPico _converterChuva24h(Chuva24hPicoDinamico registro) {
    final status = switch (registro.status) {
      StatusMedicaoChuvaDinamico_Enum.MEDIDO => StatusMedicaoChuva.medido,
      StatusMedicaoChuvaDinamico_Enum.SEM_MEDICAO =>
        StatusMedicaoChuva.semMedicao,
      StatusMedicaoChuvaDinamico_Enum.SEM_PLUVIOMETRO =>
        StatusMedicaoChuva.semPluviometro,
      _ => throw const FormatException(
          'Status de medição de chuva indefinido em Chuva24hPicoDinamico.',
        ),
    };

    double? milimetros;
    if (status == StatusMedicaoChuva.medido) {
      if (!registro.mm.isFinite || registro.mm < 0) {
        throw const FormatException(
          'Chuva medida sem milímetros válidos em Chuva24hPicoDinamico.',
        );
      }
      milimetros = registro.mm;
    }

    final estacaoLimpa = registro.estacaoNome.trim();
    final estacaoNome = estacaoLimpa.isEmpty ? null : estacaoLimpa;

    double? distanciaKm;
    if (registro.distanciaKm.isNaN ||
        (!registro.hasDistanciaKm() && estacaoNome == null)) {
      distanciaKm = null;
    } else if (!registro.distanciaKm.isFinite || registro.distanciaKm < 0) {
      throw const FormatException(
        'distancia_km inválida em Chuva24hPicoDinamico.',
      );
    } else {
      distanciaKm = registro.distanciaKm;
    }

    DateTime? leituraEm;
    if (registro.leituraEm.isNotEmpty) {
      final parsed = DateTime.tryParse(registro.leituraEm);
      if (parsed == null) {
        throw const FormatException(
          'Timestamp leitura_em inválido em Chuva24hPicoDinamico.',
        );
      }
      leituraEm = parsed.toUtc();
    }

    return Chuva24hPico(
      status: status,
      milimetros: milimetros,
      estacaoNome: estacaoNome,
      distanciaKm: distanciaKm,
      leituraEm: leituraEm,
    );
  }

  static EstadoSaudeFonteClima _converterSaudeFonte(SaudeFonteDinamica fonte) {
    final status = switch (fonte.status) {
      StatusSaudeFonteDinamica_Enum.OK => StatusSaudeFonteClima.ok,
      StatusSaudeFonteDinamica_Enum.PARCIAL => StatusSaudeFonteClima.parcial,
      StatusSaudeFonteDinamica_Enum.DEGRADADA ||
      StatusSaudeFonteDinamica_Enum.INDISPONIVEL =>
        StatusSaudeFonteClima.falha,
      _ => throw const FormatException(
          'Status de saúde indefinido em SaudeFonteDinamica.',
        ),
    };

    final verificado = DateTime.tryParse(fonte.verificadoEm);
    if (fonte.verificadoEm.isEmpty || verificado == null) {
      throw const FormatException(
        'Timestamp verificado_em inválido em SaudeFonteDinamica.',
      );
    }

    return EstadoSaudeFonteClima(
      status: status,
      verificadoEm: verificado.toUtc(),
      detalhe: fonte.detalhe,
    );
  }

  static List<PontoContornoGeo> _decodificarAnelGeo(
    List<double> paresLonLat,
    String contexto,
  ) {
    if (paresLonLat.length < 6 || paresLonLat.length.isOdd) {
      throw FormatException(
        'Anel geográfico inválido em $contexto: esperado número par >= 6 coordenadas.',
      );
    }
    final pontos = <PontoContornoGeo>[];
    for (var i = 0; i < paresLonLat.length; i += 2) {
      final lon = paresLonLat[i];
      final lat = paresLonLat[i + 1];
      _validarCoordenada(lat, lon, contexto);
      pontos.add(PontoContornoGeo(longitude: lon, latitude: lat));
    }
    return List<PontoContornoGeo>.unmodifiable(pontos);
  }

  static void _validarCoordenada(double lat, double lon, String contexto) {
    if (!lat.isFinite ||
        !lon.isFinite ||
        lat < -90.0 ||
        lat > 90.0 ||
        lon < -180.0 ||
        lon > 180.0) {
      throw FormatException(
        'Coordenadas fora dos limites WGS84 em $contexto.',
      );
    }
  }
}
