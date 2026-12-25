// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:math' as math;
import '../../aresta_api/openapi/generated/dart/clima.dart';
import 'modelos_fenomenos_clima.dart';

export 'modelos_fenomenos_clima.dart';

/// Situação da medição de chuva por pluviômetro de um pico em um dia ou janela (PEA-0015).
enum StatusMedicaoChuva {
  medido('medido'),
  semMedicao('sem_medicao'),
  semPluviometro('sem_pluviometro');

  /// Identificador literal publicado no contrato `clima.yaml`.
  final String codigo;

  const StatusMedicaoChuva(this.codigo);

  /// Converte o texto do contrato validando estritamente os 3 estados.
  static StatusMedicaoChuva deTexto(Object? valor) => switch (valor) {
        'medido' => StatusMedicaoChuva.medido,
        'sem_medicao' => StatusMedicaoChuva.semMedicao,
        'sem_pluviometro' => StatusMedicaoChuva.semPluviometro,
        _ => throw const FormatException('Status de medição de chuva inválido.'),
      };
}

/// Lê `mm` exigindo valor numérico não negativo apenas quando [status] é `medido`;
/// nos demais estados o valor é sempre ausente (nunca `0 mm` inventado).
double? _lerMilimetrosConformeStatus(
  StatusMedicaoChuva status,
  Object? mm,
) {
  if (status != StatusMedicaoChuva.medido) return null;
  if (mm is! num || !mm.toDouble().isFinite || mm < 0) {
    throw const FormatException('Chuva medida sem milímetros válidos.');
  }
  return mm.toDouble();
}

double? _lerDistanciaKmOpcional(Object? distancia) {
  if (distancia == null) return null;
  if (distancia is! num || !distancia.toDouble().isFinite || distancia < 0) {
    throw const FormatException('Distância de pluviômetro inválida.');
  }
  return distancia.toDouble();
}

/// Acumulado das últimas 24 h medido pelo pluviômetro CEMADEN associado ao pico.
class Chuva24hPico {
  final StatusMedicaoChuva status;
  final double? milimetros;
  final String? estacaoNome;
  final double? distanciaKm;
  final DateTime? leituraEm;

  const Chuva24hPico({
    required this.status,
    this.milimetros,
    this.estacaoNome,
    this.distanciaKm,
    this.leituraEm,
  });

  factory Chuva24hPico.deMapa(Map<String, dynamic> mapa) {
    final status = StatusMedicaoChuva.deTexto(mapa['status']);
    final leitura = mapa['leitura_em'];
    final distancia = mapa['distancia_km'];
    return Chuva24hPico(
      status: status,
      milimetros: _lerMilimetrosConformeStatus(status, mapa['mm']),
      estacaoNome: mapa['estacao_nome'] as String?,
      distanciaKm: _lerDistanciaKmOpcional(distancia),
      leituraEm: leitura is String ? DateTime.parse(leitura).toUtc() : null,
    );
  }

  Map<String, dynamic> paraMapa() => <String, dynamic>{
        'status': status.codigo,
        if (milimetros != null) 'mm': milimetros,
        if (estacaoNome != null) 'estacao_nome': estacaoNome,
        if (distanciaKm != null) 'distancia_km': distanciaKm,
        if (leituraEm != null) 'leitura_em': leituraEm!.toIso8601String(),
      };
}

/// Registro diário do histórico de chuva observada de um pico (`historico_chuva_picos`).
class RegistroHistoricoChuvaPico {
  final String picoId;

  /// Data civil (`America/Sao_Paulo`) do registro, representada à meia-noite UTC.
  final DateTime data;
  final StatusMedicaoChuva status;
  final double? milimetros;
  final String? estacaoNome;
  final double? distanciaKm;

  const RegistroHistoricoChuvaPico({
    required this.picoId,
    required this.data,
    required this.status,
    this.milimetros,
    this.estacaoNome,
    this.distanciaKm,
  });

  /// Constrói o registro a partir do DTO canônico gerado em `aresta_api`.
  factory RegistroHistoricoChuvaPico.deContrato(LinhaHistoricoChuvaPico linha) =>
      RegistroHistoricoChuvaPico.deMapa(linha.toJson());

  factory RegistroHistoricoChuvaPico.deMapa(Map<String, dynamic> mapa) {
    final picoId = mapa['pico_id'];
    final dataTxt = mapa['data'];
    final parsed = dataTxt is String ? DateTime.tryParse(dataTxt) : null;
    if (picoId is! String || picoId.isEmpty || parsed == null) {
      throw const FormatException('RegistroHistoricoChuvaPico inválido.');
    }
    final status = StatusMedicaoChuva.deTexto(mapa['status']);
    final distancia = mapa['distancia_km'];
    return RegistroHistoricoChuvaPico(
      picoId: picoId,
      data: DateTime.utc(parsed.year, parsed.month, parsed.day),
      status: status,
      milimetros: _lerMilimetrosConformeStatus(status, mapa['mm']),
      estacaoNome: mapa['estacao_nome'] as String?,
      distanciaKm: _lerDistanciaKmOpcional(distancia),
    );
  }

  Map<String, dynamic> paraMapa() => <String, dynamic>{
        'pico_id': picoId,
        'data': _formatarDataIsoCurta(data),
        'status': status.codigo,
        if (milimetros != null) 'mm': milimetros,
        if (estacaoNome != null) 'estacao_nome': estacaoNome,
        if (distanciaKm != null) 'distancia_km': distanciaKm,
      };
}

/// Histórico de chuva observada sincronizado do servidor, com o instante da sincronização
/// (exibido como "Atualizado em" quando o app está offline).
class HistoricoChuvaSincronizado {
  final List<RegistroHistoricoChuvaPico> registros;
  final DateTime atualizadoEm;

  const HistoricoChuvaSincronizado({
    required this.registros,
    required this.atualizadoEm,
  });

  factory HistoricoChuvaSincronizado.deMapa(Map<String, dynamic> mapa) {
    final atualizadoTxt = mapa['atualizado_em'];
    final registrosBrutos = mapa['registros'];
    final atualizado =
        atualizadoTxt is String ? DateTime.tryParse(atualizadoTxt) : null;
    if (atualizado == null || registrosBrutos is! List) {
      throw const FormatException('HistoricoChuvaSincronizado inválido.');
    }
    return HistoricoChuvaSincronizado(
      registros: List<RegistroHistoricoChuvaPico>.unmodifiable(
        registrosBrutos.map(
          (r) => RegistroHistoricoChuvaPico.deMapa(
            Map<String, dynamic>.from(r as Map),
          ),
        ),
      ),
      atualizadoEm: atualizado.toUtc(),
    );
  }

  Map<String, dynamic> paraMapa() => <String, dynamic>{
        'atualizado_em': atualizadoEm.toUtc().toIso8601String(),
        'registros': registros.map((r) => r.paraMapa()).toList(growable: false),
      };
}

/// Cotas altimétricas e grade DEM local extraídas de satélite (NASA SRTM 30m / NASADEM).
class CotaAltimetricaPico {
  final int altitudeBaseMetros;
  final int altitudePicoMetros;
  final int? altitudePontoMetros;
  final int dimensaoGradeDem;
  final double raioGradeDemGraus;
  final List<int> gradeDemMetros;

  const CotaAltimetricaPico({
    required this.altitudeBaseMetros,
    required this.altitudePicoMetros,
    this.altitudePontoMetros,
    this.dimensaoGradeDem = 0,
    this.raioGradeDemGraus = 0.024,
    this.gradeDemMetros = const [],
  });

  /// Retorna nova instância preservando a grade DEM de [anterior] caso esta instância não traga grade.
  CotaAltimetricaPico preservandoGradeSeAusente(
    CotaAltimetricaPico? anterior,
  ) {
    if (gradeDemMetros.isNotEmpty ||
        anterior == null ||
        anterior.gradeDemMetros.isEmpty) {
      return this;
    }
    return CotaAltimetricaPico(
      altitudeBaseMetros: altitudeBaseMetros,
      altitudePicoMetros: altitudePicoMetros,
      altitudePontoMetros: altitudePontoMetros ?? anterior.altitudePontoMetros,
      dimensaoGradeDem: anterior.dimensaoGradeDem,
      raioGradeDemGraus: anterior.raioGradeDemGraus,
      gradeDemMetros: anterior.gradeDemMetros,
    );
  }

  /// Constrói a cota altimétrica a partir do DTO canônico gerado em `aresta_api`.
  factory CotaAltimetricaPico.deContrato(CotaAltimetricaDem cota) =>
      CotaAltimetricaPico.deMapa(cota.toJson());

  factory CotaAltimetricaPico.deMapa(Map<String, dynamic> mapa) {
    final base = mapa['altitude_base_m'];
    final pico = mapa['altitude_pico_m'];
    if (base is! num ||
        pico is! num ||
        !base.toDouble().isFinite ||
        !pico.toDouble().isFinite ||
        base < -50 ||
        pico > 4500 ||
        pico < base) {
      throw const FormatException(
        'CotaAltimetricaPico fora dos limites válidos.',
      );
    }

    final pontoRaw = mapa['altitude_ponto_m'];
    int? ponto;
    if (pontoRaw != null) {
      if (pontoRaw is! num || !pontoRaw.toDouble().isFinite) {
        throw const FormatException(
          'altitude_ponto_m inválida em CotaAltimetricaPico.',
        );
      }
      ponto = pontoRaw.round();
    }

    var dimGrade = 0;
    var raioGraus = 0.024;
    var grade = const <int>[];

    final gradeBruta = mapa['grade_dem_m'];
    if (gradeBruta != null) {
      if (gradeBruta is! List || gradeBruta.length < 4) {
        throw const FormatException(
          'Grade DEM inválida em CotaAltimetricaPico.',
        );
      }
      final dimRaw = mapa['dimensao_grade'];
      if (dimRaw != null && (dimRaw is! num || !dimRaw.toDouble().isFinite)) {
        throw const FormatException(
          'Dimensão da grade DEM inválida em CotaAltimetricaPico.',
        );
      }
      dimGrade = dimRaw is num
          ? dimRaw.round()
          : math.sqrt(gradeBruta.length).round();
      if (dimGrade < 2 || dimGrade * dimGrade != gradeBruta.length) {
        throw const FormatException(
          'Dimensão da grade DEM incompatível com o número de amostras.',
        );
      }
      final raioRaw = mapa['raio_grade_graus'];
      if (raioRaw != null) {
        if (raioRaw is! num ||
            !raioRaw.toDouble().isFinite ||
            raioRaw <= 0) {
          throw const FormatException('Raio angular da grade DEM inválido.');
        }
        raioGraus = raioRaw.toDouble();
      }
      final convertida = <int>[];
      for (final item in gradeBruta) {
        if (item is! num || !item.toDouble().isFinite) {
          throw const FormatException('Amostra não numérica na grade DEM.');
        }
        convertida.add(item.round());
      }
      grade = List<int>.unmodifiable(convertida);
    }

    return CotaAltimetricaPico(
      altitudeBaseMetros: base.round(),
      altitudePicoMetros: pico.round(),
      altitudePontoMetros: ponto,
      dimensaoGradeDem: dimGrade,
      raioGradeDemGraus: raioGraus,
      gradeDemMetros: grade,
    );
  }

  Map<String, dynamic> paraMapa() => <String, dynamic>{
        'altitude_base_m': altitudeBaseMetros,
        'altitude_pico_m': altitudePicoMetros,
        if (altitudePontoMetros != null)
          'altitude_ponto_m': altitudePontoMetros,
        if (gradeDemMetros.isNotEmpty) ...<String, dynamic>{
          'dimensao_grade': dimensaoGradeDem,
          'raio_grade_graus': raioGradeDemGraus,
          'grade_dem_m': gradeDemMetros,
        },
      };
}

/// Estado conservador resultante calculado para um pico na data civil atual do dispositivo.
class EstadoUmidadePico {
  final NivelUmidadePico nivel;
  final int diasParaSecar;
  final int diasDesdeChuva;
  final DateTime? dataUltimaChuva;
  final double milimetrosEvento;
  final String? bolhaIdAssociada;

  const EstadoUmidadePico({
    required this.nivel,
    required this.diasParaSecar,
    this.diasDesdeChuva = 0,
    this.dataUltimaChuva,
    this.milimetrosEvento = 0.0,
    this.bolhaIdAssociada,
  });

  const EstadoUmidadePico.seco()
      : nivel = NivelUmidadePico.seco,
        diasParaSecar = 0,
        diasDesdeChuva = 0,
        dataUltimaChuva = null,
        milimetrosEvento = 0.0,
        bolhaIdAssociada = null;

  /// Nenhuma observação disponível (sem pluviômetro medido e sem célula de radar).
  const EstadoUmidadePico.semMedicao()
      : nivel = NivelUmidadePico.semMedicao,
        diasParaSecar = 0,
        diasDesdeChuva = 0,
        dataUltimaChuva = null,
        milimetrosEvento = 0.0,
        bolhaIdAssociada = null;

  /// Formata a data da chuva em `DD/MM` quando houver janela conservadora ativa.
  String? get dataChuvaFormatadaCurta {
    final dt = dataUltimaChuva;
    if (dt == null || !nivel.estaUmido) return null;
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    return '$d/$m';
  }
}

/// Status reportado por cada fonte externa em `saude_fontes` do índice dinâmico climático.
enum StatusSaudeFonteClima {
  ok('ok'),
  parcial('parcial'),
  falha('falha');

  /// Identificador literal gravado no JSON do Supabase.
  final String codigo;

  const StatusSaudeFonteClima(this.codigo);

  /// Converte o texto do JSON validando estritamente os 3 estados do contrato.
  static StatusSaudeFonteClima deTexto(Object? valor) => switch (valor) {
        'ok' => StatusSaudeFonteClima.ok,
        'parcial' => StatusSaudeFonteClima.parcial,
        'falha' => StatusSaudeFonteClima.falha,
        _ => throw const FormatException(
            'Status inválido em EstadoSaudeFonteClima.',
          ),
      };
}

/// Diagnóstico de disponibilidade e proveniência de uma fonte externa em uma execução do coletor.
class EstadoSaudeFonteClima {
  final StatusSaudeFonteClima status;
  final DateTime verificadoEm;
  final String detalhe;

  const EstadoSaudeFonteClima({
    required this.status,
    required this.verificadoEm,
    this.detalhe = '',
  });

  factory EstadoSaudeFonteClima.deMapa(Map<String, dynamic> mapa) {
    final status = StatusSaudeFonteClima.deTexto(mapa['status']);
    final verificadoTxt = mapa['verificado_em'];
    final verificado =
        verificadoTxt is String ? DateTime.tryParse(verificadoTxt) : null;
    if (verificado == null) {
      throw const FormatException(
        'Timestamp verificado_em inválido em EstadoSaudeFonteClima.',
      );
    }
    final det = mapa['detalhe'];
    return EstadoSaudeFonteClima(
      status: status,
      verificadoEm: verificado.toUtc(),
      detalhe: det is String ? det : '',
    );
  }

  Map<String, dynamic> paraMapa() => <String, dynamic>{
        'status': status.codigo,
        'verificado_em': verificadoEm.toUtc().toIso8601String(),
        'detalhe': detalhe,
      };
}

/// Projeção imutável da idade dos dados e integridade do radar Doppler para exibição honesta no mapa.
class EstadoObservabilidadeClimaMapa {
  static const Duration limiteDefasagem = Duration(minutes: 60);

  final DateTime geradoEmUtc;
  final Duration idadeDados;
  final bool radarIndisponivel;
  final DateTime? radarFalhouEmUtc;

  const EstadoObservabilidadeClimaMapa({
    required this.geradoEmUtc,
    required this.idadeDados,
    this.radarIndisponivel = false,
    this.radarFalhouEmUtc,
  });

  /// Avalia a frescura do snapshot e eventual falha da fonte de radar (`rainviewer` canônico
  /// da PEA-0017) no instante [agoraUtc].
  factory EstadoObservabilidadeClimaMapa.avaliar({
    required DateTime geradoEmUtc,
    required DateTime agoraUtc,
    required Map<String, EstadoSaudeFonteClima> saudeFontes,
  }) {
    final diferenca = agoraUtc.toUtc().difference(geradoEmUtc.toUtc());
    final idade = diferenca.isNegative ? Duration.zero : diferenca;
    final radar = saudeFontes['rainviewer'];
    final falhou = radar?.status == StatusSaudeFonteClima.falha;
    return EstadoObservabilidadeClimaMapa(
      geradoEmUtc: geradoEmUtc.toUtc(),
      idadeDados: idade,
      radarIndisponivel: falhou,
      radarFalhouEmUtc: falhou ? radar?.verificadoEm : null,
    );
  }

  /// Verdadeiro quando o snapshot tem mais de 60 minutos sem atualização no servidor ou cache.
  bool get dadosDesatualizados => idadeDados > limiteDefasagem;

  /// Verdadeiro quando há falha no radar Doppler ou defasagem superior a 60 minutos.
  bool get possuiAlertaDegradacao => radarIndisponivel || dadosDesatualizados;
}

/// Estado consolidado de clima regional, incêndios florestais, altimetria e saúde das fontes.
class SnapshotClimaAltimetria {
  final DateTime geradoEm;
  final List<BolhaChuvaRegional> bolhasChuva;
  final List<BolhaIncendioRegional> bolhasIncendio;
  final Map<String, Chuva24hPico> chuva24hPorPico;
  final Set<String> picosSobRadar;
  final Map<String, CotaAltimetricaPico> altimetriaPorPico;
  final Map<String, EstadoSaudeFonteClima> saudeFontes;

  /// `ETag` HTTP do último `v1/indice.binarypb` obtido em borda (preservado com aspas e
  /// eventual prefixo `W/` conforme RFC 9110) para validação condicional via `If-None-Match`.
  final String? etagIndiceDinamico;

  const SnapshotClimaAltimetria({
    required this.geradoEm,
    required this.bolhasChuva,
    this.bolhasIncendio = const [],
    this.chuva24hPorPico = const {},
    this.picosSobRadar = const {},
    required this.altimetriaPorPico,
    this.saudeFontes = const {},
    this.etagIndiceDinamico,
  });

  factory SnapshotClimaAltimetria.deMapa(Map<String, dynamic> mapa) {
    final geradoTxt = mapa['gerado_em'];
    final gerado = geradoTxt is String ? DateTime.tryParse(geradoTxt) : null;
    if (gerado == null) {
      throw const FormatException('Timestamp gerado_em inválido no snapshot.');
    }

    final bolhasBrutas = mapa['bolhas_chuva'] as List<dynamic>? ?? const [];
    final bolhas = bolhasBrutas
        .map(
          (e) => BolhaChuvaRegional.deMapa(Map<String, dynamic>.from(e as Map)),
        )
        .toList();

    final incendiosBrutos =
        mapa['bolhas_incendio'] as List<dynamic>? ?? const [];
    final incendios = incendiosBrutos
        .map(
          (e) =>
              BolhaIncendioRegional.deMapa(Map<String, dynamic>.from(e as Map)),
        )
        .toList();

    final chuva24hBruta = mapa['chuva_24h_por_pico'];
    final chuva24hMap = <String, Chuva24hPico>{};
    if (chuva24hBruta is Map) {
      for (final entry in chuva24hBruta.entries) {
        chuva24hMap[entry.key as String] = Chuva24hPico.deMapa(
          Map<String, dynamic>.from(entry.value as Map),
        );
      }
    }
    final sobRadarBruto = mapa['picos_sob_radar'];
    final picosSobRadar = <String>{
      if (sobRadarBruto is List) ...sobRadarBruto.cast<String>(),
    };

    final altBruta = mapa['altimetria_por_pico'];
    final altMap = <String, CotaAltimetricaPico>{};
    if (altBruta is Map) {
      for (final entry in altBruta.entries) {
        if (entry.key is String && entry.value is Map) {
          altMap[entry.key as String] = CotaAltimetricaPico.deMapa(
            Map<String, dynamic>.from(entry.value as Map),
          );
        }
      }
    }

    final saudeBruta = mapa['saude_fontes'];
    final saudeMap = <String, EstadoSaudeFonteClima>{};
    if (saudeBruta is Map) {
      for (final entry in saudeBruta.entries) {
        if (entry.key is String && entry.value is Map) {
          saudeMap[entry.key as String] = EstadoSaudeFonteClima.deMapa(
            Map<String, dynamic>.from(entry.value as Map),
          );
        }
      }
    }

    final etagBruto = mapa['etag_indice_dinamico'];
    final etagLimpo = etagBruto is String ? etagBruto.trim() : '';

    return SnapshotClimaAltimetria(
      geradoEm: gerado.toUtc(),
      bolhasChuva: bolhas,
      bolhasIncendio: incendios,
      chuva24hPorPico: Map<String, Chuva24hPico>.unmodifiable(chuva24hMap),
      picosSobRadar: Set<String>.unmodifiable(picosSobRadar),
      altimetriaPorPico: altMap,
      saudeFontes: Map<String, EstadoSaudeFonteClima>.unmodifiable(saudeMap),
      etagIndiceDinamico: etagLimpo.isEmpty ? null : etagLimpo,
    );
  }

  Map<String, dynamic> paraMapa() => <String, dynamic>{
        'gerado_em': geradoEm.toUtc().toIso8601String(),
        'bolhas_chuva': bolhasChuva.map((b) => b.paraMapa()).toList(),
        if (bolhasIncendio.isNotEmpty)
          'bolhas_incendio': bolhasIncendio.map((f) => f.paraMapa()).toList(),
        'chuva_24h_por_pico': chuva24hPorPico.map(
          (k, v) => MapEntry(k, v.paraMapa()),
        ),
        'picos_sob_radar': picosSobRadar.toList(growable: false),
        'altimetria_por_pico': altimetriaPorPico.map(
          (k, v) => MapEntry(k, v.paraMapa()),
        ),
        if (saudeFontes.isNotEmpty)
          'saude_fontes': saudeFontes.map(
            (k, v) => MapEntry(k, v.paraMapa()),
          ),
        if (etagIndiceDinamico != null && etagIndiceDinamico!.trim().isNotEmpty)
          'etag_indice_dinamico': etagIndiceDinamico!.trim(),
      };
}

String _formatarDataIsoCurta(DateTime dt) {
  final y = dt.year.toString().padLeft(4, '0');
  final m = dt.month.toString().padLeft(2, '0');
  final d = dt.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}
