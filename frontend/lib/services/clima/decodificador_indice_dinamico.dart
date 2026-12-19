// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:isolate';
import 'dart:typed_data';

import '../../aresta_api/proto/generated/dinamico.pb.dart';
import '../../data/modelos/modelos_clima_pico.dart';

/// Decodificador canônico de `IndiceDinamico` (Protobuf servido em `v1/indice.binarypb`)
/// para o modelo de domínio [SnapshotClimaAltimetria].
///
/// Delega a desserialização binária e as validações Fail-Fast para um Isolate dedicado via
/// [Isolate.run], garantindo que o UI Isolate permaneça abaixo do orçamento de meio frame
/// (Princípio IX) sem jamais fabricar zeros sobre sentinelas IEEE-754 `NaN`.
abstract final class DecodificadorIndiceDinamico {

  /// Decodifica [bytes] em segundo plano via [Isolate.run] preservando [etagIndiceDinamico]
  /// (aparado com `.trim()`, mantendo aspas duplas e eventual prefixo `W/` conforme RFC 9110).
  static Future<SnapshotClimaAltimetria> decodificarEmSegundoPlano(
    Uint8List bytes, {
    String? etagIndiceDinamico,
  }) {
    final copiaSegura = Uint8List.fromList(bytes);
    final etag = etagIndiceDinamico;
    return Isolate.run(
      () => decodificarSincrono(copiaSegura, etagIndiceDinamico: etag),
    );
  }

  /// Executa a desserialização Protobuf e validação estrita Fail-Fast de [bytes].
  ///
  /// Lança [FormatException] para violações de invariantes de contrato e propaga
  /// `InvalidProtocolBufferException` quando o buffer binário estiver truncado ou corrompido.
  static SnapshotClimaAltimetria decodificarSincrono(
    Uint8List bytes, {
    String? etagIndiceDinamico,
  }) {
    if (bytes.isEmpty) {
      throw const FormatException('Payload binário de IndiceDinamico vazio.');
    }

    final indice = IndiceDinamico.fromBuffer(bytes);
    final gerado = DateTime.tryParse(indice.geradoEm);
    if (indice.geradoEm.isEmpty || gerado == null) {
      throw const FormatException(
        'Timestamp gerado_em inválido em IndiceDinamico.',
      );
    }

    final bolhasChuva = indice.bolhasChuva
        .map(_converterBolhaChuva)
        .toList(growable: false);
    final bolhasIncendio = indice.bolhasIncendio
        .map(_converterBolhaIncendio)
        .toList(growable: false);

    final chuva24hPorPico = <String, Chuva24hPico>{};
    for (final registro in indice.chuva24hPorPico) {
      if (registro.picoId.isEmpty) {
        throw const FormatException(
          'pico_id vazio em Chuva24hPicoDinamico.',
        );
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
