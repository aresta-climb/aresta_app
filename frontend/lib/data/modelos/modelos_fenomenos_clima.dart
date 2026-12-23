// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:math' as math;
import '../../idioma/tradutor_app.dart';

/// Estado discreto e conservador de umidade superficial da rocha (janela de 4 dias
/// reiniciada a cada chuva medida próxima ao pico). `semMedicao` indica ausência de
/// qualquer observação (pluviômetro ou radar) — nunca é tratado como `seco`.
enum NivelUmidadePico {
  semMedicao(peso: -1),
  seco(peso: 0),
  possivelmenteUmido(peso: 1);

  /// Peso numérico crescente de severidade hídrica usado em comparações de dominância.
  final int peso;

  const NivelUmidadePico({required this.peso});

  /// Nome localizado apresentado nos avisos conservadores de picos com chuva próxima.
  String get rotulo => switch (this) {
        NivelUmidadePico.semMedicao => tr(ChaveTexto.climaSemMedicao),
        NivelUmidadePico.seco => tr(ChaveTexto.climaSeco),
        NivelUmidadePico.possivelmenteUmido =>
          tr(ChaveTexto.climaPossivelmenteUmido),
      };

  /// Verdadeiro quando houve chuva medida próxima dentro da janela conservadora de 4 dias.
  bool get estaUmido => this == NivelUmidadePico.possivelmenteUmido;
}

/// Quatro níveis visuais de intensidade de precipitação ao vivo no radar do globo,
/// acionados pela análise hidrometeorológica (`mm/h` e células convectivas internas).
enum NivelIntensidadeChuva {
  fraca(peso: 1),
  moderada(peso: 2),
  forte(peso: 3),
  extrema(peso: 4);

  /// Peso ordinal (`1..4`) usado para escalar contraste cromático, gotas e trovoadas.
  final int peso;

  const NivelIntensidadeChuva({required this.peso});

  /// Rótulo localizado da faixa de intensidade da precipitação ao vivo.
  String get rotulo => switch (this) {
        NivelIntensidadeChuva.fraca => tr(ChaveTexto.climaChuvaFraca),
        NivelIntensidadeChuva.moderada => tr(ChaveTexto.climaChuvaModerada),
        NivelIntensidadeChuva.forte => tr(ChaveTexto.climaChuvaForte),
        NivelIntensidadeChuva.extrema => tr(ChaveTexto.climaTempestadeSevera),
      };
}

/// Vértice geográfico `(longitude, latitude)` pertencente à isoieta real de uma tempestade ou perímetro de incêndio.
class PontoContornoGeo {
  final double longitude;
  final double latitude;

  const PontoContornoGeo({
    required this.longitude,
    required this.latitude,
  });

  factory PontoContornoGeo.deLista(List<dynamic> par) {
    if (par.length < 2 || par[0] is! num || par[1] is! num) {
      throw const FormatException('PontoContornoGeo inválido.');
    }
    final lon = (par[0] as num).toDouble();
    final lat = (par[1] as num).toDouble();
    if (!lon.isFinite ||
        !lat.isFinite ||
        lat < -90.0 ||
        lat > 90.0 ||
        lon < -180.0 ||
        lon > 180.0) {
      throw const FormatException(
        'Coordenadas fora dos limites em PontoContornoGeo.',
      );
    }
    return PontoContornoGeo(longitude: lon, latitude: lat);
  }

  List<double> paraLista() => <double>[longitude, latitude];
}

/// Pegada geográfica histórica (`horasAtras` antes do instante atual) por onde a tempestade passou.
class RastroPassadoTempestade {
  final int horasAtras;
  final List<PontoContornoGeo> contorno;

  const RastroPassadoTempestade({
    required this.horasAtras,
    required this.contorno,
  });

  factory RastroPassadoTempestade.deMapa(Map<String, dynamic> mapa) {
    final horas = mapa['horas_atras'];
    final contornoBruto = mapa['contorno'];
    if (horas is! num ||
        !horas.toDouble().isFinite ||
        horas <= 0 ||
        contornoBruto is! List ||
        contornoBruto.length < 3) {
      throw const FormatException('RastroPassadoTempestade inválido.');
    }
    return RastroPassadoTempestade(
      horasAtras: horas.round(),
      contorno: List<PontoContornoGeo>.unmodifiable(
        contornoBruto.map((p) => PontoContornoGeo.deLista(p as List<dynamic>)),
      ),
    );
  }

  Map<String, dynamic> paraMapa() => <String, dynamic>{
        'horas_atras': horasAtras,
        'contorno': contorno.map((p) => p.paraLista()).toList(growable: false),
      };
}

/// Sistema de chuva ao vivo delimitado por contornos observados (radar/pluviômetros) e deslocamento
/// medido entre quadros do radar (PEA-0015).
class BolhaChuvaRegional {
  final String id;
  final double latitude;
  final double longitude;
  final double intensidadeMmHora;

  /// Rumo (graus a partir do norte) para onde a célula se move, medido pelo radar.
  final double deslocamentoRumoGraus;

  /// Velocidade do deslocamento medido pelo radar (`0` quando indisponível).
  final double deslocamentoKmh;

  /// Verdadeiro quando o deslocamento foi medido pelo radar; falso quando indisponível.
  final bool deslocamentoMedido;
  final List<PontoContornoGeo> contornoExterno;
  final List<List<PontoContornoGeo>> nucleosIntensos;
  final List<RastroPassadoTempestade> rastrosPassados;

  const BolhaChuvaRegional({
    required this.id,
    required this.latitude,
    required this.longitude,
    required this.intensidadeMmHora,
    this.deslocamentoRumoGraus = 0,
    this.deslocamentoKmh = 0,
    this.deslocamentoMedido = false,
    required this.contornoExterno,
    this.nucleosIntensos = const [],
    this.rastrosPassados = const [],
  });

  /// Classifica o sistema em 4 níveis visuais combinando taxa de precipitação (`mm/h`)
  /// e multiplicidade de núcleos convectivos internos extraídos do radar/modelo.
  NivelIntensidadeChuva get nivelIntensidade {
    if (intensidadeMmHora >= 5.8 ||
        (intensidadeMmHora >= 4.0 && nucleosIntensos.length >= 2)) {
      return NivelIntensidadeChuva.extrema;
    }
    if (intensidadeMmHora >= 2.8 ||
        (intensidadeMmHora >= 2.2 && nucleosIntensos.isNotEmpty)) {
      return NivelIntensidadeChuva.forte;
    }
    if (intensidadeMmHora >= 0.9) {
      return NivelIntensidadeChuva.moderada;
    }
    return NivelIntensidadeChuva.fraca;
  }

  /// Retorna as pegadas passadas da tempestade (ordenadas da mais antiga para a mais recente):
  /// os rastros publicados quando presentes ou a retroprojeção pelo deslocamento **medido** pelo
  /// radar. Sem deslocamento medido, nenhuma trilha é inventada.
  List<RastroPassadoTempestade> obterPegadasTrajetoria() {
    if (rastrosPassados.isNotEmpty) {
      return rastrosPassados;
    }
    if (!deslocamentoMedido || deslocamentoKmh <= 0) {
      return const [];
    }
    final velEfetivaKmh = deslocamentoKmh;
    final rumoRad = deslocamentoRumoGraus * (math.pi / 180.0);
    final uLon = math.sin(rumoRad);
    final uLat = math.cos(rumoRad);
    final cosLat = math.max(0.28, math.cos(latitude * (math.pi / 180.0)));

    RastroPassadoTempestade projetarHorasAtras(int horas, double escalaForma) {
      final distKm = velEfetivaKmh * horas;
      final dLat = -(uLat * distKm) / 111.32;
      final dLon = -(uLon * distKm) / (111.32 * cosLat);
      final cLat = (latitude + dLat).clamp(-89.0, 89.0);
      final cLon = longitude + dLon;
      final vertices = contornoExterno.map((p) {
        final relLon = (p.longitude - longitude) * escalaForma;
        final relLat = (p.latitude - latitude) * escalaForma;
        var lon = cLon + relLon;
        if (lon > 180.0) lon -= 360.0;
        if (lon < -180.0) lon += 360.0;
        return PontoContornoGeo(
          longitude: lon,
          latitude: (cLat + relLat).clamp(-89.5, 89.5),
        );
      }).toList(growable: false);
      return RastroPassadoTempestade(horasAtras: horas, contorno: vertices);
    }

    return <RastroPassadoTempestade>[
      projetarHorasAtras(6, 0.84),
      projetarHorasAtras(3, 0.92),
    ];
  }

  double get minLon {
    var m = contornoExterno.first.longitude;
    for (final p in contornoExterno) {
      if (p.longitude < m) m = p.longitude;
    }
    return m;
  }

  double get maxLon {
    var m = contornoExterno.first.longitude;
    for (final p in contornoExterno) {
      if (p.longitude > m) m = p.longitude;
    }
    return m;
  }

  double get minLat {
    var m = contornoExterno.first.latitude;
    for (final p in contornoExterno) {
      if (p.latitude < m) m = p.latitude;
    }
    return m;
  }

  double get maxLat {
    var m = contornoExterno.first.latitude;
    for (final p in contornoExterno) {
      if (p.latitude > m) m = p.latitude;
    }
    return m;
  }

  factory BolhaChuvaRegional.deMapa(Map<String, dynamic> mapa) {
    final id = mapa['id'];
    final lat = mapa['lat'];
    final lon = mapa['lon'];
    final mmHora = mapa['intensidade_mm_h'];
    final rumo = mapa['deslocamento_rumo_graus'];
    final velKmh = mapa['deslocamento_kmh'];
    final fonteDeslocamento = mapa['fonte_deslocamento'];
    final contornoBruto = mapa['contorno_externo'];
    final nucleosBrutos = mapa['nucleos_intensos'];
    final rastrosBrutos = mapa['rastros_passados'];

    if (id is! String ||
        id.isEmpty ||
        lat is! num ||
        lon is! num ||
        !lat.toDouble().isFinite ||
        !lon.toDouble().isFinite ||
        lat < -90.0 ||
        lat > 90.0 ||
        lon < -180.0 ||
        lon > 180.0 ||
        mmHora is! num ||
        !mmHora.toDouble().isFinite ||
        mmHora < 0 ||
        rumo is! num ||
        !rumo.toDouble().isFinite ||
        velKmh is! num ||
        !velKmh.toDouble().isFinite ||
        velKmh < 0 ||
        (fonteDeslocamento != 'radar' && fonteDeslocamento != 'indisponivel') ||
        contornoBruto is! List ||
        contornoBruto.length < 3) {
      throw const FormatException('BolhaChuvaRegional inválida.');
    }

    final contorno = contornoBruto
        .map((p) => PontoContornoGeo.deLista(p as List<dynamic>))
        .toList(growable: false);

    final nucleos = <List<PontoContornoGeo>>[];
    if (nucleosBrutos != null) {
      if (nucleosBrutos is! List) {
        throw const FormatException('nucleos_intensos inválido.');
      }
      for (final anelBruto in nucleosBrutos) {
        if (anelBruto is! List || anelBruto.length < 3) {
          throw const FormatException(
            'Anel interno em nucleos_intensos com menos de 3 vértices.',
          );
        }
        nucleos.add(
          anelBruto
              .map((p) => PontoContornoGeo.deLista(p as List<dynamic>))
              .toList(growable: false),
        );
      }
    }

    final rastros = <RastroPassadoTempestade>[];
    if (rastrosBrutos != null) {
      if (rastrosBrutos is! List) {
        throw const FormatException('rastros_passados inválido.');
      }
      for (final item in rastrosBrutos) {
        if (item is! Map) {
          throw const FormatException('Elemento inválido em rastros_passados.');
        }
        rastros.add(
          RastroPassadoTempestade.deMapa(Map<String, dynamic>.from(item)),
        );
      }
      rastros.sort((a, b) => b.horasAtras.compareTo(a.horasAtras));
    }

    return BolhaChuvaRegional(
      id: id,
      latitude: lat.toDouble(),
      longitude: lon.toDouble(),
      intensidadeMmHora: mmHora.toDouble(),
      deslocamentoRumoGraus: (rumo.toDouble() % 360.0 + 360.0) % 360.0,
      deslocamentoKmh: velKmh.toDouble(),
      deslocamentoMedido: fonteDeslocamento == 'radar',
      contornoExterno: contorno,
      nucleosIntensos: List<List<PontoContornoGeo>>.unmodifiable(nucleos),
      rastrosPassados: List<RastroPassadoTempestade>.unmodifiable(rastros),
    );
  }

  Map<String, dynamic> paraMapa() => <String, dynamic>{
        'id': id,
        'lat': latitude,
        'lon': longitude,
        'intensidade_mm_h': intensidadeMmHora,
        'deslocamento_rumo_graus': deslocamentoRumoGraus,
        'deslocamento_kmh': deslocamentoKmh,
        'fonte_deslocamento': deslocamentoMedido ? 'radar' : 'indisponivel',
        'contorno_externo':
            contornoExterno.map((p) => p.paraLista()).toList(growable: false),
        if (nucleosIntensos.isNotEmpty)
          'nucleos_intensos': nucleosIntensos
              .map(
                (anel) => anel.map((p) => p.paraLista()).toList(growable: false),
              )
              .toList(growable: false),
        if (rastrosPassados.isNotEmpty)
          'rastros_passados':
              rastrosPassados.map((r) => r.paraMapa()).toList(growable: false),
      };
}

/// Tempestade ao vivo validada para pintura animada de isoietas e deslocamento sobre o globo/relevo.
class BolhaAtivaRenderizavel {
  final BolhaChuvaRegional bolha;
  final NivelIntensidadeChuva nivelIntensidade;

  const BolhaAtivaRenderizavel({
    required this.bolha,
    required this.nivelIntensidade,
  });
}

/// Quatro níveis visuais de severidade termal de incêndio florestal derivados da análise
/// orbital (`FRP` em megawatts, densidade de focos de calor e núcleos em brasa).
enum NivelSeveridadeIncendio {
  baixo(peso: 1),
  moderado(peso: 2),
  alto(peso: 3),
  extremo(peso: 4);

  /// Peso ordinal (`1..4`) para escalar coluna de fumaça, ondas de calor, fagulhas e emblema.
  final int peso;

  const NivelSeveridadeIncendio({required this.peso});

  /// Rótulo localizado da severidade do incêndio florestal.
  String get rotulo => switch (this) {
        NivelSeveridadeIncendio.baixo => tr(ChaveTexto.climaFocoIsolado),
        NivelSeveridadeIncendio.moderado => tr(ChaveTexto.climaFocoQueimada),
        NivelSeveridadeIncendio.alto => tr(ChaveTexto.climaIncendioAtivo),
        NivelSeveridadeIncendio.extremo => tr(ChaveTexto.climaIncendioSevero),
      };
}

/// Zona regional de incêndio florestal ativo delimitada por contornos reais (NASA FIRMS / INPE VIIRS-MODIS).
/// Sem fonte observada de vento (PEA-0015), a direção da fumaça não é conhecida.
class BolhaIncendioRegional {
  final String id;
  final double latitude;
  final double longitude;
  final double potenciaFrpMw;
  final int totalFocos;
  final String fonteSatelite;
  final List<PontoContornoGeo> contornoExterno;
  final List<List<PontoContornoGeo>> nucleosIntensos;

  const BolhaIncendioRegional({
    required this.id,
    required this.latitude,
    required this.longitude,
    required this.potenciaFrpMw,
    required this.totalFocos,
    this.fonteSatelite = 'INPE_BDQUEIMADAS_NASA_VIIRS_MODIS',
    required this.contornoExterno,
    this.nucleosIntensos = const [],
  });

  /// Determina o nível visual (`1..4`) combinando potência radiativa (`FRP`), contagem de focos e núcleos internos.
  NivelSeveridadeIncendio get nivelSeveridade {
    if (potenciaFrpMw >= 75.0 ||
        totalFocos >= 14 ||
        (potenciaFrpMw >= 55.0 && nucleosIntensos.isNotEmpty)) {
      return NivelSeveridadeIncendio.extremo;
    }
    if (potenciaFrpMw >= 35.0 || totalFocos >= 8) {
      return NivelSeveridadeIncendio.alto;
    }
    if (potenciaFrpMw >= 15.0 || totalFocos >= 4) {
      return NivelSeveridadeIncendio.moderado;
    }
    return NivelSeveridadeIncendio.baixo;
  }

  double get minLon => contornoExterno.map((p) => p.longitude).reduce(math.min);
  double get maxLon => contornoExterno.map((p) => p.longitude).reduce(math.max);
  double get minLat => contornoExterno.map((p) => p.latitude).reduce(math.min);
  double get maxLat => contornoExterno.map((p) => p.latitude).reduce(math.max);

  factory BolhaIncendioRegional.deMapa(Map<String, dynamic> mapa) {
    final id = mapa['id'];
    final lat = mapa['lat'];
    final lon = mapa['lon'];
    final frp = mapa['potencia_frp_mw'];
    final focos = mapa['total_focos'];
    final fonte = mapa['fonte_satelite'];
    final contornoBruto = mapa['contorno_externo'];
    final nucleosBrutos = mapa['nucleos_intensos'];

    if (id is! String ||
        id.isEmpty ||
        lat is! num ||
        lon is! num ||
        !lat.toDouble().isFinite ||
        !lon.toDouble().isFinite ||
        lat < -90.0 ||
        lat > 90.0 ||
        lon < -180.0 ||
        lon > 180.0 ||
        frp is! num ||
        !frp.toDouble().isFinite ||
        frp <= 0 ||
        focos is! num ||
        !focos.toDouble().isFinite ||
        focos < 1 ||
        contornoBruto is! List ||
        contornoBruto.length < 3) {
      throw const FormatException('BolhaIncendioRegional inválida.');
    }

    final nucleos = <List<PontoContornoGeo>>[];
    if (nucleosBrutos is List) {
      for (final anelBruto in nucleosBrutos) {
        if (anelBruto is List && anelBruto.length >= 3) {
          nucleos.add(
            anelBruto
                .map((p) => PontoContornoGeo.deLista(p as List<dynamic>))
                .toList(growable: false),
          );
        }
      }
    }

    return BolhaIncendioRegional(
      id: id,
      latitude: lat.toDouble(),
      longitude: lon.toDouble(),
      potenciaFrpMw: frp.toDouble(),
      totalFocos: focos.round(),
      fonteSatelite: fonte is String && fonte.isNotEmpty
          ? fonte
          : 'INPE_BDQUEIMADAS_NASA_VIIRS_MODIS',
      contornoExterno: contornoBruto
          .map((p) => PontoContornoGeo.deLista(p as List<dynamic>))
          .toList(growable: false),
      nucleosIntensos: List<List<PontoContornoGeo>>.unmodifiable(nucleos),
    );
  }

  Map<String, dynamic> paraMapa() => <String, dynamic>{
        'id': id,
        'lat': latitude,
        'lon': longitude,
        'potencia_frp_mw': potenciaFrpMw,
        'total_focos': totalFocos,
        'fonte_satelite': fonteSatelite,
        'contorno_externo':
            contornoExterno.map((p) => p.paraLista()).toList(growable: false),
        if (nucleosIntensos.isNotEmpty)
          'nucleos_intensos': nucleosIntensos
              .map(
                (anel) => anel.map((p) => p.paraLista()).toList(growable: false),
              )
              .toList(growable: false),
      };
}

/// Incêndio florestal ativo validado para pintura termal e pluma de fumaça sobre o geoide/mapa.
class BolhaIncendioAtivaRenderizavel {
  final BolhaIncendioRegional incendio;

  const BolhaIncendioAtivaRenderizavel({required this.incendio});
}
