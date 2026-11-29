// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';

/// Grade regular imutável de elevação regional SRTM embarcada offline (`int16` em metros),
/// cobrindo os estados de escalada sem depender de ondas procedurais sintéticas.
class GradeElevacaoRegionalOffline {
  final double latMin;
  final double lonMin;
  final double passoGraus;
  final int linhas;
  final int colunas;
  final Int16List cotasMetros;

  const GradeElevacaoRegionalOffline({
    required this.latMin,
    required this.lonMin,
    required this.passoGraus,
    required this.linhas,
    required this.colunas,
    required this.cotasMetros,
  });

  double get latMax => latMin + (linhas - 1) * passoGraus;
  double get lonMax => lonMin + (colunas - 1) * passoGraus;

  factory GradeElevacaoRegionalOffline.deMapa(Map<String, dynamic> mapa) {
    final latMin = mapa['lat_min'];
    final lonMin = mapa['lon_min'];
    final passo = mapa['passo_graus'];
    final linhas = mapa['linhas'];
    final colunas = mapa['colunas'];
    final b64 = mapa['cotas_int16_b64'];
    if (latMin is! num ||
        lonMin is! num ||
        passo is! num ||
        passo <= 0 ||
        linhas is! num ||
        colunas is! num ||
        linhas < 2 ||
        colunas < 2 ||
        b64 is! String ||
        b64.isEmpty) {
      throw const FormatException('GradeElevacaoRegionalOffline inválida.');
    }

    final nLin = linhas.round();
    final nCol = colunas.round();
    final bytes = base64Decode(b64);
    if (bytes.length != nLin * nCol * 2) {
      throw const FormatException(
        'Tamanho do buffer int16 incompatível em GradeElevacaoRegionalOffline.',
      );
    }
    final bd = ByteData.sublistView(bytes);
    final cotas = Int16List(nLin * nCol);
    for (var i = 0; i < cotas.length; i++) {
      cotas[i] = bd.getInt16(i * 2, Endian.little);
    }

    return GradeElevacaoRegionalOffline(
      latMin: latMin.toDouble(),
      lonMin: lonMin.toDouble(),
      passoGraus: passo.toDouble(),
      linhas: nLin,
      colunas: nCol,
      cotasMetros: cotas,
    );
  }

  /// Amostra com interpolação bicúbica *Catmull-Rom* (`C¹`) a altitude real em metros,
  /// eliminando quinas retangulares de grade em isolinhas e sombreamento, ou retorna `null` fora dos limites.
  double? amostrarBilinear(double latitude, double longitude) {
    final gy = (latitude - latMin) / passoGraus;
    final gx = (longitude - lonMin) / passoGraus;
    if (gy < 0.0 ||
        gy > (linhas - 1).toDouble() ||
        gx < 0.0 ||
        gx > (colunas - 1).toDouble()) {
      return null;
    }

    final j1 = gy.floor().clamp(0, linhas - 1);
    final i1 = gx.floor().clamp(0, colunas - 1);
    final ty = (gy - j1).clamp(0.0, 1.0);
    final tx = (gx - i1).clamp(0.0, 1.0);

    double cota(int r, int c) {
      final rr = r.clamp(0, linhas - 1);
      final cc = c.clamp(0, colunas - 1);
      return cotasMetros[rr * colunas + cc].toDouble();
    }

    final l0 = _catmullRom(cota(j1 - 1, i1 - 1), cota(j1 - 1, i1), cota(j1 - 1, i1 + 1), cota(j1 - 1, i1 + 2), tx);
    final l1 = _catmullRom(cota(j1, i1 - 1), cota(j1, i1), cota(j1, i1 + 1), cota(j1, i1 + 2), tx);
    final l2 = _catmullRom(cota(j1 + 1, i1 - 1), cota(j1 + 1, i1), cota(j1 + 1, i1 + 1), cota(j1 + 1, i1 + 2), tx);
    final l3 = _catmullRom(cota(j1 + 2, i1 - 1), cota(j1 + 2, i1), cota(j1 + 2, i1 + 1), cota(j1 + 2, i1 + 2), tx);
    return _catmullRom(l0, l1, l2, l3, ty);
  }

  static double _catmullRom(double p0, double p1, double p2, double p3, double t) {
    final t2 = t * t;
    final t3 = t2 * t;
    return 0.5 *
        ((2.0 * p1) +
            (-p0 + p2) * t +
            (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 +
            (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3);
  }
}

/// Curva isométrica individual ancorada em coordenadas geográficas fixas do mundo `(longitude, latitude)`.
///
/// [geracaoDetalhe] indica a hierarquia diádica aditiva (`0` = `400 m`, `1` = `200 m`, `2` = `100 m`, `3` = `50 m`),
/// permitindo que o zoom revele novas subdivisões progressivamente sem mover nem apagar as curvas já visíveis.
class CurvaNivelMundo {
  final int cotaMetros;
  final int geracaoDetalhe;
  final bool ehMestra;
  final bool ehEscarpaPico;
  final List<Offset> verticesLonLat;
  final Offset? ancoraRotuloLonLat;

  const CurvaNivelMundo({
    required this.cotaMetros,
    this.geracaoDetalhe = 0,
    required this.ehMestra,
    required this.ehEscarpaPico,
    required this.verticesLonLat,
    this.ancoraRotuloLonLat,
  });
}

/// Lote imutável e memoizável de isolinhas extraídas em coordenadas fixas do mundo para um bloco geográfico.
class ConjuntoCurvasNivelMundo {
  final int chaveBloco;
  final int nivelDetalhe;
  final int versaoDadosElevacao;
  final List<CurvaNivelMundo> curvas;

  const ConjuntoCurvasNivelMundo({
    required this.chaveBloco,
    required this.nivelDetalhe,
    required this.versaoDadosElevacao,
    required this.curvas,
  });
}
