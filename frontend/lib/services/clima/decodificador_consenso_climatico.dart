// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:isolate';
import 'dart:typed_data';

import 'package:fixnum/fixnum.dart';

import '../../aresta_api/openapi/generated/dart/clima_dinamico.dart';
import '../../aresta_api/proto/generated/dinamico.pb.dart';
import '../../utils/gerador_uid.dart';

/// Metadado validado de um shard de consenso climático extraído de [MetadadoShardConsenso].
typedef MetadadoShardConsensoSeguro = ({
  int shardId,
  String caminhoLimpo,
  String nomeArquivo,
  String checksumSha256,
});

/// Decodificador e validador Fail-Fast de `ShardConsensoClima`, `ConsensoClimaPico`,
/// `MetadadoShardConsenso` e `ResumoConsensoPicoMapa` (PMA-0068).
///
/// Executa desserialização Protobuf e checagens de contrato, integridade de caminhos derivados
/// de `clima_dinamico.dart`, monotonicidade temporal, datas civis reais e faixas físicas em
/// [Isolate.run], preservando `NaN` IEEE-754 como ausência honesta e emitindo contexto
/// diagnóstico estruturado `[shard=..., pico=..., campo=..., valor=...]` nas exceções.
abstract final class DecodificadorConsensoClimatico {
  static final RegExp _regexDataLocal = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');
  static final RegExp _regexSha256Hex = RegExp(r'^[0-9a-f]{64}$');

  static String _caminhoRelativoEsperadoParaShard(
    String rotaContrato,
    int shardId,
  ) {
    final etiqueta = 's${shardId.toString().padLeft(2, '0')}';
    return rotaContrato
        .replaceFirst(RegExp(r'^/+'), '')
        .replaceAll('{shard_id}', etiqueta);
  }

  /// Verifica se [dataIso] representa uma data civil real no formato `YYYY-MM-DD`.
  static bool ehDataLocalIsoValida(String dataIso) {
    final match = _regexDataLocal.firstMatch(dataIso);
    if (match == null) return false;
    final ano = int.parse(match.group(1)!);
    final mes = int.parse(match.group(2)!);
    final dia = int.parse(match.group(3)!);
    if (mes < 1 || mes > 12 || dia < 1 || dia > 31) return false;
    final dt = DateTime.utc(ano, mes, dia);
    return dt.year == ano && dt.month == mes && dt.day == dia;
  }

  /// Valida [shard] contra as rotas canônicas de `clima_dinamico.dart` e query estrita `?v=<64hex>`.
  static MetadadoShardConsensoSeguro extrairMetadadoShardSeguro(
    MetadadoShardConsenso shard,
  ) {
    final id = shard.shardId;
    final bruto = shard.caminhoRelativoVersionado;
    if (bruto.isEmpty ||
        bruto.contains('://') ||
        bruto.contains(r'\') ||
        bruto.startsWith('/') ||
        bruto.contains('#') ||
        bruto.contains('..')) {
      throw FormatException(
        'caminho_relativo_versionado inseguro em MetadadoShardConsenso '
        '[shard=$id, campo=caminho_relativo_versionado, valor=$bruto].',
      );
    }
    final partes = bruto.split('?');
    if (partes.length != 2) {
      throw FormatException(
        'Query ?v=<sha256> ausente ou malformada em MetadadoShardConsenso '
        '[shard=$id, campo=caminho_relativo_versionado, valor=$bruto].',
      );
    }
    final caminhoLimpo = partes[0];
    final query = partes[1];
    final esperadoComWn3 = _caminhoRelativoEsperadoParaShard(
      rotaObterShardConsensoBinarypb,
      id,
    );
    final esperadoSemWn3 = _caminhoRelativoEsperadoParaShard(
      rotaObterShardConsensoSemWn3Binarypb,
      id,
    );
    if (caminhoLimpo != esperadoComWn3 && caminhoLimpo != esperadoSemWn3) {
      throw FormatException(
        'Caminho de shard fora do contrato canônico ou divergente de shard_id '
        '[shard=$id, campo=caminho_relativo_versionado, valor=$caminhoLimpo].',
      );
    }
    if (!query.startsWith('v=')) {
      throw FormatException(
        'Parâmetro v obrigatório ausente em MetadadoShardConsenso '
        '[shard=$id, campo=query, valor=$query].',
      );
    }
    final checksum = query.substring(2);
    if (!_regexSha256Hex.hasMatch(checksum)) {
      throw FormatException(
        'Checksum SHA-256 inválido em query ?v= de MetadadoShardConsenso '
        '[shard=$id, campo=v, valor=$checksum].',
      );
    }
    return (
      shardId: id,
      caminhoLimpo: caminhoLimpo,
      nomeArquivo: 's${id.toString().padLeft(2, '0')}.binarypb',
      checksumSha256: checksum,
    );
  }

  /// Valida [resumo] de consenso no mapa e a integridade referencial de `shard_id`.
  static void validarResumoConsensoPicoMapa(
    ResumoConsensoPicoMapa resumo, {
    required Set<int> shardsDeclarados,
  }) {
    final uid = resumo.croquiUid;
    if (!validarUid(uid)) {
      throw FormatException(
        'croqui_uid inválido em ResumoConsensoPicoMapa '
        '[shard=${resumo.shardId}, pico=$uid, campo=croqui_uid, valor=$uid].',
      );
    }
    if (!shardsDeclarados.contains(resumo.shardId)) {
      throw FormatException(
        'Ponteiro shard_id ausente em shards_consenso '
        '[shard=${resumo.shardId}, pico=$uid, campo=shard_id, valor=${resumo.shardId}].',
      );
    }
    _validarNaoNegativo(
      resumo.chuvaPassada24hMm,
      shardId: resumo.shardId,
      picoUid: uid,
      campo: 'chuva_passada_24h_mm',
    );
    _validarNaoNegativo(
      resumo.chuvaPassada72hMm,
      shardId: resumo.shardId,
      picoUid: uid,
      campo: 'chuva_passada_72h_mm',
    );
    for (final dia in resumo.dias) {
      _validarFaixa(
        dia.probChuva2mm,
        minimo: 0.0,
        maximo: 1.0,
        shardId: resumo.shardId,
        picoUid: uid,
        campo: 'prob_chuva_2mm',
      );
      _validarNaoNegativo(
        dia.chuvaMm,
        shardId: resumo.shardId,
        picoUid: uid,
        campo: 'chuva_mm',
      );
      _validarFaixa(
        dia.probRaio25kmN2,
        minimo: 0.0,
        maximo: 1.0,
        shardId: resumo.shardId,
        picoUid: uid,
        campo: 'prob_raio_25km_n2',
      );
      _validarFinitoOuNan(
        dia.tempMinC,
        shardId: resumo.shardId,
        picoUid: uid,
        campo: 'temp_min_c',
      );
      _validarFinitoOuNan(
        dia.tempMaxC,
        shardId: resumo.shardId,
        picoUid: uid,
        campo: 'temp_max_c',
      );
      if (dia.tempMinC.isFinite &&
          dia.tempMaxC.isFinite &&
          dia.tempMinC > dia.tempMaxC) {
        throw FormatException(
          'temp_min_c acima de temp_max_c em ResumoDiaConsensoMapa '
          '[shard=${resumo.shardId}, pico=$uid, campo=temp_min_c, valor=${dia.tempMinC}].',
        );
      }
    }
  }

  /// Decodifica e valida `ShardConsensoClima` em segundo plano via [Isolate.run].
  static Future<ShardConsensoClima> decodificarShardEmSegundoPlano(
    Uint8List bytes,
  ) {
    final copiaSegura = Uint8List.fromList(bytes);
    return Isolate.run(() => decodificarShardSincrono(copiaSegura));
  }

  /// Executa desserialização Protobuf e validação Fail-Fast de `ShardConsensoClima`.
  static ShardConsensoClima decodificarShardSincrono(Uint8List bytes) {
    if (bytes.isEmpty) {
      throw const FormatException(
        'Payload binário de ShardConsensoClima vazio.',
      );
    }

    final shard = ShardConsensoClima.fromBuffer(bytes);
    final shardId = shard.shardId;
    if (shard.geradoEm.isEmpty || DateTime.tryParse(shard.geradoEm) == null) {
      throw FormatException(
        'Timestamp gerado_em inválido em ShardConsensoClima '
        '[shard=$shardId, campo=gerado_em, valor=${shard.geradoEm}].',
      );
    }
    if (shard.versaoModelos.trim().isEmpty) {
      throw FormatException(
        'versao_modelos vazia em ShardConsensoClima '
        '[shard=$shardId, campo=versao_modelos, valor=${shard.versaoModelos}].',
      );
    }

    final uidsVistos = <String>{};
    for (final pico in shard.picos) {
      _validarConsensoPico(pico, shardId: shardId);
      if (!uidsVistos.add(pico.croquiUid)) {
        throw FormatException(
          'croqui_uid duplicado em ShardConsensoClima '
          '[shard=$shardId, pico=${pico.croquiUid}, campo=croqui_uid, valor=${pico.croquiUid}].',
        );
      }
    }
    return shard;
  }

  static void _validarConsensoPico(
    ConsensoClimaPico pico, {
    required int shardId,
  }) {
    final uid = pico.croquiUid;
    if (!validarUid(uid)) {
      throw FormatException(
        'croqui_uid inválido em ConsensoClimaPico '
        '[shard=$shardId, pico=$uid, campo=croqui_uid, valor=$uid].',
      );
    }
    if (pico.geradoEm.isEmpty || DateTime.tryParse(pico.geradoEm) == null) {
      throw FormatException(
        'Timestamp gerado_em inválido em ConsensoClimaPico '
        '[shard=$shardId, pico=$uid, campo=gerado_em, valor=${pico.geradoEm}].',
      );
    }

    _validarNaoNegativo(
      pico.chuvaPassada24hMm,
      shardId: shardId,
      picoUid: uid,
      campo: 'chuva_passada_24h_mm',
    );
    _validarNaoNegativo(
      pico.chuvaPassada48hMm,
      shardId: shardId,
      picoUid: uid,
      campo: 'chuva_passada_48h_mm',
    );
    _validarNaoNegativo(
      pico.chuvaPassada72hMm,
      shardId: shardId,
      picoUid: uid,
      campo: 'chuva_passada_72h_mm',
    );
    _validarNaoNegativo(
      pico.chuvaPassada120hMm,
      shardId: shardId,
      picoUid: uid,
      campo: 'chuva_passada_120h_mm',
    );

    Int64? anteriorPassado;
    for (final bloco in pico.chuvaPassada6h) {
      anteriorPassado = _validarTimestampCrescente(
        bloco.inicioUtcS,
        anterior: anteriorPassado,
        shardId: shardId,
        picoUid: uid,
        campo: 'chuva_passada_6h.inicio_utc_s',
      );
      _validarNaoNegativo(
        bloco.mm,
        shardId: shardId,
        picoUid: uid,
        campo: 'chuva_passada_6h.mm',
      );
      _validarProbabilidadesChuva(
        bloco.prob0p2mm,
        bloco.prob2mm,
        bloco.prob10mm,
        shardId: shardId,
        picoUid: uid,
        prefixo: 'chuva_passada_6h',
      );
      if (bloco.proveniencia == SeloProvenienciaChuvaPassada_Enum.INDEFINIDO) {
        throw FormatException(
          'proveniencia INDEFINIDO em BlocoChuvaObservada6h '
          '[shard=$shardId, pico=$uid, campo=proveniencia, valor=INDEFINIDO].',
        );
      }
    }

    if (pico.hasAtmosferaPassada3h()) {
      _validarSerieAtmosfera(
        pico.atmosferaPassada3h,
        shardId: shardId,
        picoUid: uid,
        prefixo: 'atmosfera_passada_3h',
      );
    }

    Int64? anteriorChuva6h;
    for (final bloco in pico.chuvaFutura6h) {
      anteriorChuva6h = _validarTimestampCrescente(
        bloco.inicioUtcS,
        anterior: anteriorChuva6h,
        shardId: shardId,
        picoUid: uid,
        campo: 'chuva_futura_6h.inicio_utc_s',
      );
      _validarNaoNegativo(
        bloco.mmEsperado,
        shardId: shardId,
        picoUid: uid,
        campo: 'chuva_futura_6h.mm_esperado',
      );
      _validarNaoNegativo(
        bloco.mmP90,
        shardId: shardId,
        picoUid: uid,
        campo: 'chuva_futura_6h.mm_p90',
      );
      _validarProbabilidadesChuva(
        bloco.prob0p2mm,
        bloco.prob2mm,
        bloco.prob10mm,
        shardId: shardId,
        picoUid: uid,
        prefixo: 'chuva_futura_6h',
      );
    }

    String? dataAnteriorChuva;
    for (final dia in pico.chuvaFutura24h) {
      dataAnteriorChuva = _validarDataLocalCrescente(
        dia.dataLocal,
        anterior: dataAnteriorChuva,
        shardId: shardId,
        picoUid: uid,
        campo: 'chuva_futura_24h.data_local',
      );
      _validarNaoNegativo(
        dia.mmEsperado,
        shardId: shardId,
        picoUid: uid,
        campo: 'chuva_futura_24h.mm_esperado',
      );
      _validarNaoNegativo(
        dia.mmP90,
        shardId: shardId,
        picoUid: uid,
        campo: 'chuva_futura_24h.mm_p90',
      );
      _validarProbabilidadesChuva(
        dia.prob0p2mm,
        dia.prob2mm,
        dia.prob10mm,
        shardId: shardId,
        picoUid: uid,
        prefixo: 'chuva_futura_24h',
      );
    }

    if (pico.hasAtmosferaFutura()) {
      _validarSerieAtmosfera(
        pico.atmosferaFutura,
        shardId: shardId,
        picoUid: uid,
        prefixo: 'atmosfera_futura',
      );
    }

    Int64? anteriorRaios6h;
    for (final bloco in pico.raiosFuturos6h) {
      anteriorRaios6h = _validarTimestampCrescente(
        bloco.inicioUtcS,
        anterior: anteriorRaios6h,
        shardId: shardId,
        picoUid: uid,
        campo: 'raios_futuros_6h.inicio_utc_s',
      );
      _validarProbabilidadesRaios(
        bloco.probRaio25kmN2,
        bloco.probRaio15kmN2,
        bloco.probTempestade25kmN10,
        shardId: shardId,
        picoUid: uid,
        prefixo: 'raios_futuros_6h',
      );
    }

    String? dataAnteriorRaios;
    for (final dia in pico.raiosDiurnos) {
      dataAnteriorRaios = _validarDataLocalCrescente(
        dia.dataLocal,
        anterior: dataAnteriorRaios,
        shardId: shardId,
        picoUid: uid,
        campo: 'raios_diurnos.data_local',
      );
      _validarProbabilidadesRaios(
        dia.probRaio25kmN2,
        dia.probRaio15kmN2,
        dia.probTempestade25kmN10,
        shardId: shardId,
        picoUid: uid,
        prefixo: 'raios_diurnos',
      );
    }
  }

  static void _validarSerieAtmosfera(
    SerieAtmosferaSecagem serie, {
    required int shardId,
    required String picoUid,
    required String prefixo,
  }) {
    final totalPassos = serie.timestampUtcS.length;
    Int64? anterior;
    for (final ts in serie.timestampUtcS) {
      anterior = _validarTimestampCrescente(
        ts,
        anterior: anterior,
        shardId: shardId,
        picoUid: picoUid,
        campo: '$prefixo.timestamp_utc_s',
      );
    }

    void validarColuna(
      List<double> valores,
      String nome, {
      double? minimo,
      double? maximo,
    }) {
      if (valores.isEmpty) return;
      if (valores.length != totalPassos) {
        throw FormatException(
          'Coluna desalinhada com timestamp_utc_s em SerieAtmosferaSecagem '
          '[shard=$shardId, pico=$picoUid, campo=$prefixo.$nome, valor=${valores.length}].',
        );
      }
      for (final valor in valores) {
        _validarFaixa(
          valor,
          minimo: minimo,
          maximo: maximo,
          shardId: shardId,
          picoUid: picoUid,
          campo: '$prefixo.$nome',
        );
      }
    }

    validarColuna(serie.tempC, 'temp_c');
    validarColuna(serie.pontoOrvalhoC, 'ponto_orvalho_c');
    validarColuna(serie.umidadePct, 'umidade_pct', minimo: 0.0, maximo: 100.0);
    validarColuna(serie.vpdKpa, 'vpd_kpa', minimo: 0.0);
    validarColuna(serie.ventoKmh, 'vento_kmh', minimo: 0.0);
    validarColuna(
      serie.direcaoVentoGraus,
      'direcao_vento_graus',
      minimo: 0.0,
      maximo: 360.0,
    );
    validarColuna(serie.radiacaoSolarWm2, 'radiacao_solar_wm2', minimo: 0.0);
    validarColuna(
      serie.transmissividadeSolar,
      'transmissividade_solar',
      minimo: 0.0,
      maximo: 1.0,
    );
    validarColuna(
      serie.evaporacaoPotencialMmH,
      'evaporacao_potencial_mm_h',
      minimo: 0.0,
    );
  }

  static Int64 _validarTimestampCrescente(
    Int64 atual, {
    required Int64? anterior,
    required int shardId,
    required String picoUid,
    required String campo,
  }) {
    if (atual <= Int64.ZERO || (anterior != null && atual <= anterior)) {
      throw FormatException(
        'Timestamp UTC não positivo ou fora de ordem crescente '
        '[shard=$shardId, pico=$picoUid, campo=$campo, valor=$atual].',
      );
    }
    return atual;
  }

  static String _validarDataLocalCrescente(
    String dataLocal, {
    required String? anterior,
    required int shardId,
    required String picoUid,
    required String campo,
  }) {
    if (!ehDataLocalIsoValida(dataLocal) ||
        (anterior != null && dataLocal.compareTo(anterior) <= 0)) {
      throw FormatException(
        'data_local inválida, duplicada ou fora de ordem crescente '
        '[shard=$shardId, pico=$picoUid, campo=$campo, valor=$dataLocal].',
      );
    }
    return dataLocal;
  }

  static void _validarProbabilidadesChuva(
    double p0p2,
    double p2,
    double p10, {
    required int shardId,
    required String picoUid,
    required String prefixo,
  }) {
    _validarFaixa(
      p0p2,
      minimo: 0.0,
      maximo: 1.0,
      shardId: shardId,
      picoUid: picoUid,
      campo: '$prefixo.prob_0p2mm',
    );
    _validarFaixa(
      p2,
      minimo: 0.0,
      maximo: 1.0,
      shardId: shardId,
      picoUid: picoUid,
      campo: '$prefixo.prob_2mm',
    );
    _validarFaixa(
      p10,
      minimo: 0.0,
      maximo: 1.0,
      shardId: shardId,
      picoUid: picoUid,
      campo: '$prefixo.prob_10mm',
    );
  }

  static void _validarProbabilidadesRaios(
    double p25,
    double p15,
    double pTemp, {
    required int shardId,
    required String picoUid,
    required String prefixo,
  }) {
    _validarFaixa(
      p25,
      minimo: 0.0,
      maximo: 1.0,
      shardId: shardId,
      picoUid: picoUid,
      campo: '$prefixo.prob_raio_25km_n2',
    );
    _validarFaixa(
      p15,
      minimo: 0.0,
      maximo: 1.0,
      shardId: shardId,
      picoUid: picoUid,
      campo: '$prefixo.prob_raio_15km_n2',
    );
    _validarFaixa(
      pTemp,
      minimo: 0.0,
      maximo: 1.0,
      shardId: shardId,
      picoUid: picoUid,
      campo: '$prefixo.prob_tempestade_25km_n10',
    );
  }

  static void _validarNaoNegativo(
    double valor, {
    required int shardId,
    required String picoUid,
    required String campo,
  }) => _validarFaixa(
    valor,
    minimo: 0.0,
    shardId: shardId,
    picoUid: picoUid,
    campo: campo,
  );

  static void _validarFinitoOuNan(
    double valor, {
    required int shardId,
    required String picoUid,
    required String campo,
  }) => _validarFaixa(
    valor,
    shardId: shardId,
    picoUid: picoUid,
    campo: campo,
  );

  static void _validarFaixa(
    double valor, {
    double? minimo,
    double? maximo,
    required int shardId,
    required String picoUid,
    required String campo,
  }) {
    if (valor.isNaN) return;
    if (valor.isInfinite) {
      throw FormatException(
        'Valor IEEE-754 infinito inválido em consenso climático '
        '[shard=$shardId, pico=$picoUid, campo=$campo, valor=$valor].',
      );
    }
    if ((minimo != null && valor < minimo) ||
        (maximo != null && valor > maximo)) {
      throw FormatException(
        'Valor fora da faixa física em consenso climático '
        '[shard=$shardId, pico=$picoUid, campo=$campo, valor=$valor].',
      );
    }
  }
}
