// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:isolate';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/services.dart';

import '../../data/modelos/modelos_rede_viaria_aresta.dart';
import '../../utils/codificador_malha_binaria.dart';

export '../../data/modelos/modelos_rede_viaria_aresta.dart';

/// Carregador e cache em RAM da textura esférica equiretangular NASA Blue Marble (`LODs 0–1`).
abstract final class TexturaGloboNasa {
  static const String caminhoAssetPadrao =
      'assets/geometria/textura_globo_nasa.jpg';
  static ui.Image? _cacheMemoria;
  static Future<ui.Image>? _carregamentoEmVoo;

  /// Retorna a imagem já decodificada em GPU/RAM para pintura instantânea sem piscar.
  static ui.Image? get cacheMemoria => _cacheMemoria;

  /// Decodifica a textura equiretangular do pacote de assets mantendo sua resolução nativa `4096x2048` por padrão.
  static Future<ui.Image> carregarDoAssetBundle({
    AssetBundle? bundle,
    bool usarCache = true,
    int? larguraAlvo,
  }) {
    if (usarCache && _cacheMemoria != null) {
      return Future<ui.Image>.value(_cacheMemoria!);
    }
    if (usarCache && _carregamentoEmVoo != null) {
      return _carregamentoEmVoo!;
    }
    final futuro = _decodificarTextura(
      bundle: bundle,
      usarCache: usarCache,
      larguraAlvo: larguraAlvo,
    );
    if (usarCache) {
      _carregamentoEmVoo = futuro.whenComplete(() => _carregamentoEmVoo = null);
      return _carregamentoEmVoo!;
    }
    return futuro;
  }

  static Future<ui.Image> _decodificarTextura({
    AssetBundle? bundle,
    required bool usarCache,
    int? larguraAlvo,
  }) async {
    final dados = await (bundle ?? rootBundle).load(caminhoAssetPadrao);
    final codec = await ui.instantiateImageCodec(
      dados.buffer.asUint8List(dados.offsetInBytes, dados.lengthInBytes),
      targetWidth: larguraAlvo,
    );
    try {
      final quadro = await codec.getNextFrame();
      if (usarCache) {
        _cacheMemoria = quadro.image;
      }
      return quadro.image;
    } finally {
      codec.dispose();
    }
  }
}

/// Malha geográfica offline imutável dos continentes, contorno brasileiro, 27 UFs, cidades IBGE e rodovias.
class MalhaGeograficaGlobo {
  static const String caminhoAssetPadrao =
      'assets/geometria/malha_globo_brasil.bin';
  static MalhaGeograficaGlobo? _cacheMemoria;

  /// Retorna a malha geográfica já decodificada em RAM, evitando flash inicial ao reabrir a aba.
  static MalhaGeograficaGlobo? get cacheMemoria => _cacheMemoria;
  static final Expando<Uint8List> _cacheBitmaskTerra = Expando<Uint8List>(
    'BitmaskTerraOceanoMalhaGlobo',
  );
  static const int _colsBitmask = 360;
  static const int _rowsBitmask = 180;
  static const int _celulaOceanoPuro = 0;
  static const int _celulaTerraPura = 1;
  static const int _celulaMistaFronteira = 2;

  final List<PoligonoGeografico> continentes;
  final List<Offset> brasil;
  final List<PoligonoGeografico> estados;
  final List<LocalidadeRegionalMapa> localidadesProximas;
  final List<RodoviaRegionalMapa> rodoviasProximas;
  final String versaoMalhaViaria;
  final Uint8List? _bitmaskPrecomputado;

  const MalhaGeograficaGlobo({
    required this.continentes,
    required this.brasil,
    required this.estados,
    this.localidadesProximas = const [],
    this.rodoviasProximas = const [],
    this.versaoMalhaViaria = '',
    Uint8List? bitmaskPrecomputado,
  }) : _bitmaskPrecomputado = bitmaskPrecomputado;

  /// Retorna uma nova instância imutável substituindo as rodovias pela cópia offline sincronizada.
  MalhaGeograficaGlobo comRodoviasAtualizadas(
    List<RodoviaRegionalMapa> novasRodovias, {
    String? versaoMalhaViaria,
  }) =>
      MalhaGeograficaGlobo(
        continentes: continentes,
        brasil: brasil,
        estados: estados,
        localidadesProximas: localidadesProximas,
        rodoviasProximas: novasRodovias,
        versaoMalhaViaria: versaoMalhaViaria ?? this.versaoMalhaViaria,
        bitmaskPrecomputado: _bitmaskPrecomputado ?? _cacheBitmaskTerra[this],
      );

  /// Carrega e decodifica o ativo binário compacto em `Isolate.run`, mantendo cache em RAM sem pausas de GC.
  static Future<MalhaGeograficaGlobo> carregarDoAssetBundle({
    AssetBundle? bundle,
    bool usarCache = true,
  }) async {
    if (usarCache && _cacheMemoria != null) {
      return _cacheMemoria!;
    }
    final bd = await (bundle ?? rootBundle).load(caminhoAssetPadrao);
    final bytes = bd.buffer.asUint8List(bd.offsetInBytes, bd.lengthInBytes);
    final decodificada = await Isolate.run(
      () => _decodificarBinarioEmIsolate(bytes),
    );
    if (usarCache) {
      _cacheMemoria = decodificada;
    }
    return decodificada;
  }

  static MalhaGeograficaGlobo _decodificarBinarioEmIsolate(Uint8List bytes) {
    final d = CodificadorMalhaBinaria.decodificarMalhaGlobo(bytes);
    final provisoria = MalhaGeograficaGlobo(
      continentes: d.continentes,
      brasil: d.brasil,
      estados: d.estados,
      localidadesProximas: d.localidades,
      rodoviasProximas: d.rodovias,
      versaoMalhaViaria: d.versaoMalhaViaria,
    );
    final bitmask = provisoria._construirBitmaskTerraOceano();
    return MalhaGeograficaGlobo(
      continentes: d.continentes,
      brasil: d.brasil,
      estados: d.estados,
      localidadesProximas: d.localidades,
      rodoviasProximas: d.rodovias,
      versaoMalhaViaria: d.versaoMalhaViaria,
      bitmaskPrecomputado: bitmask,
    );
  }

  Uint8List _obterOuConstruirBitmask() {
    final direto = _bitmaskPrecomputado;
    if (direto != null) return direto;
    final emCache = _cacheBitmaskTerra[this];
    if (emCache != null) return emCache;
    final construido = _construirBitmaskTerraOceano();
    _cacheBitmaskTerra[this] = construido;
    return construido;
  }

  Uint8List _construirBitmaskTerraOceano() {
    final grade = Uint8List(_colsBitmask * _rowsBitmask);

    void marcarArestasAnel(List<Offset> anel) {
      if (anel.length < 2) return;
      for (var i = 0, j = anel.length - 1; i < anel.length; j = i++) {
        final x0 = anel[j].dx;
        final y0 = anel[j].dy;
        final x1 = anel[i].dx;
        final y1 = anel[i].dy;
        if ((x1 - x0).abs() > 180.0) continue;
        final passos = math.max(
              (x1 - x0).abs().ceil(),
              (y1 - y0).abs().ceil(),
            ) *
            4 +
            1;
        for (var s = 0; s <= passos; s++) {
          final t = s / passos;
          final lon = x0 + (x1 - x0) * t;
          final lat = y0 + (y1 - y0) * t;
          final c = (lon + 180.0).floor().clamp(0, _colsBitmask - 1);
          final r = (lat + 90.0).floor().clamp(0, _rowsBitmask - 1);
          for (var dr = -1; dr <= 1; dr++) {
            final rr = r + dr;
            if (rr < 0 || rr >= _rowsBitmask) continue;
            for (var dc = -1; dc <= 1; dc++) {
              final cc = (c + dc) % _colsBitmask;
              grade[rr * _colsBitmask + (cc < 0 ? cc + _colsBitmask : cc)] =
                  _celulaMistaFronteira;
            }
          }
        }
      }
    }

    marcarArestasAnel(brasil);
    for (final cont in continentes) {
      marcarArestasAnel(cont.verticesLonLat);
    }

    for (var r = 0; r < _rowsBitmask; r++) {
      final latCentro = r - 89.5;
      final offsetLinha = r * _colsBitmask;
      for (var c = 0; c < _colsBitmask; c++) {
        if (grade[offsetLinha + c] == _celulaMistaFronteira) continue;
        final lonCentro = c - 179.5;
        grade[offsetLinha + c] = contemPontoTerrestrePoligonalExato(
          latitude: latCentro,
          longitude: lonCentro,
        )
            ? _celulaTerraPura
            : _celulaOceanoPuro;
      }
    }
    return grade;
  }

  /// Avalia por raycasting poligonal exato se `(longitude, latitude)` pertence à terra firme.
  bool contemPontoTerrestrePoligonalExato({
    required double latitude,
    required double longitude,
  }) {
    if (_pontoEmAnelLonLat(longitude, latitude, brasil)) return true;
    for (final cont in continentes) {
      if (_pontoEmAnelLonLat(longitude, latitude, cont.verticesLonLat)) {
        return true;
      }
    }
    return false;
  }

  /// Determina em `O(1)` nas células interiores (via bitmask pré-computado) e com precisão exata
  /// nas células costeiras se `(longitude, latitude)` pertence à terra firme.
  bool contemPontoTerrestre({
    required double latitude,
    required double longitude,
  }) {
    final grade = _obterOuConstruirBitmask();
    final c = (longitude + 180.0).floor().clamp(0, _colsBitmask - 1);
    final r = (latitude + 90.0).floor().clamp(0, _rowsBitmask - 1);
    final celula = grade[r * _colsBitmask + c];
    if (celula == _celulaOceanoPuro) return false;
    if (celula == _celulaTerraPura) return true;
    return contemPontoTerrestrePoligonalExato(
      latitude: latitude,
      longitude: longitude,
    );
  }

  static bool _pontoEmAnelLonLat(
    double lon,
    double lat,
    List<Offset> anel,
  ) {
    var dentro = false;
    for (var i = 0, j = anel.length - 1; i < anel.length; j = i++) {
      final xi = anel[i].dx;
      final yi = anel[i].dy;
      final xj = anel[j].dx;
      final yj = anel[j].dy;
      final cruza = ((yi > lat) != (yj > lat)) &&
          (lon < (xj - xi) * (lat - yi) / (yj - yi) + xi);
      if (cruza) dentro = !dentro;
    }
    return dentro;
  }
}

/// Gerador determinístico de elevação local por objeto (`LOD 2` e `LOD 3`) interpolando grades DEM reais
/// (`NASA SRTM 30m`) estritamente na vizinhança de cada pico catalogado.
abstract final class GeradorRelevoLod {
  static const double _grausParaRad = math.pi / 180.0;

  /// Calcula a elevação em metros de `(latitude, longitude)` apenas dentro do raio dos [picosReferencia],
  /// retornando `0.0` em oceanos ou regiões distantes sem picos catalogados.
  static double amostrarElevacaoMetros({
    required double latitude,
    required double longitude,
    required List<PicoRelevoReferencia> picosReferencia,
  }) {
    var somaCota = 0.0;
    var somaPeso = 0.0;

    for (final p in picosReferencia) {
      final amostra = amostrarElevacaoObjetoComPeso(
        latitude: latitude,
        longitude: longitude,
        pico: p,
      );
      if (amostra.peso <= 0.0) continue;
      somaCota += amostra.elevacaoMetros * amostra.peso;
      somaPeso += amostra.peso;
    }

    if (somaPeso <= 0.0) return 0.0;
    return somaCota / somaPeso;
  }

  /// Amostra o campo topográfico real contínuo em `(latitude, longitude)` exclusivamente a partir
  /// das malhas locais `NASA SRTM 30m` ([PicoRelevoReferencia.temGradeDemReal]) e da grade regional SRTM
  /// provida por [amostradorElevacaoReal], retornando `0.0` (superfície plana) onde não houver medição real.
  static double amostrarTerrenoRegionalContinuo({
    required double latitude,
    required double longitude,
    required List<PicoRelevoReferencia> picosReferencia,
    bool? ehTerraConfirmada,
    double? Function(double latitude, double longitude)? amostradorElevacaoReal,
  }) {
    if (ehTerraConfirmada == false) return 0.0;

    var somaDemReal = 0.0;
    var pesoDemReal = 0.0;

    final cosLat = math.max(0.35, math.cos(latitude * _grausParaRad));
    for (final p in picosReferencia) {
      if (!p.temGradeDemReal) continue;
      final dx = (longitude - p.longitude) * cosLat;
      final dy = latitude - p.latitude;
      final d2 = dx * dx + dy * dy;
      if (d2 < 0.045) {
        final am = amostrarElevacaoObjetoComPeso(
          latitude: latitude,
          longitude: longitude,
          pico: p,
        );
        if (am.peso > 0.0) {
          somaDemReal += am.elevacaoMetros * am.peso;
          pesoDemReal += am.peso;
        }
      }
    }

    final cotaRealExterna = amostradorElevacaoReal?.call(latitude, longitude);
    if (cotaRealExterna != null) {
      final baseReal = ehTerraConfirmada == true
          ? math.max(2.0, cotaRealExterna)
          : cotaRealExterna;
      if (pesoDemReal > 0.0) {
        final cotaLocalReal = somaDemReal / pesoDemReal;
        final mistura = pesoDemReal.clamp(0.0, 1.0);
        return baseReal * (1.0 - mistura) + cotaLocalReal * mistura;
      }
      return baseReal;
    }

    if (pesoDemReal <= 0.0) return 0.0;
    return somaDemReal / pesoDemReal;
  }

  /// Avalia em `O(1)` a cota altimétrica medida e o peso espacial (`0.0 .. 1.0`) de [pico] em `(latitude, longitude)`,
  /// retornando superfície plana `(0.0, 0.0)` quando o pico ainda não possuir grade DEM real.
  static ({double elevacaoMetros, double peso}) amostrarElevacaoObjetoComPeso({
    required double latitude,
    required double longitude,
    required PicoRelevoReferencia pico,
  }) {
    if (!pico.temGradeDemReal) {
      return (elevacaoMetros: 0.0, peso: 0.0);
    }
    final cosLat = math.max(0.35, math.cos(pico.latitude * _grausParaRad));
    final uNorm = (longitude - pico.longitude) * cosLat / pico.raioGradeDemGraus;
    final vNorm = (latitude - pico.latitude) / pico.raioGradeDemGraus;
    final distRadial = math.sqrt(uNorm * uNorm + vNorm * vNorm);
    if (distRadial >= 1.38) {
      return (elevacaoMetros: 0.0, peso: 0.0);
    }
    final uDem = (longitude - pico.longitude) / pico.raioGradeDemGraus;
    final cotaDem = _interpolarBilinearDem(pico, uDem, vNorm);
    final tBorda = ((distRadial - 0.72) / (1.38 - 0.72)).clamp(0.0, 1.0);
    final peso = 1.0 - tBorda * tBorda * (3.0 - 2.0 * tBorda);
    return (elevacaoMetros: cotaDem, peso: peso);
  }

  static double _interpolarBilinearDem(
    PicoRelevoReferencia p,
    double uNorm,
    double vNorm,
  ) {
    final n = p.dimensaoGradeDem;
    final gx = (((uNorm.clamp(-1.0, 1.0) + 1.0) * 0.5) * (n - 1))
        .clamp(0.0, (n - 1).toDouble());
    final gy = (((vNorm.clamp(-1.0, 1.0) + 1.0) * 0.5) * (n - 1))
        .clamp(0.0, (n - 1).toDouble());

    final i0 = gx.floor().clamp(0, n - 1);
    final j0 = gy.floor().clamp(0, n - 1);
    final i1 = math.min(n - 1, i0 + 1);
    final j1 = math.min(n - 1, j0 + 1);
    final fx = gx - i0;
    final fy = gy - j0;

    final g = p.gradeDemMetros;
    final z00 = g[j0 * n + i0].toDouble();
    final z10 = g[j0 * n + i1].toDouble();
    final z01 = g[j1 * n + i0].toDouble();
    final z11 = g[j1 * n + i1].toDouble();

    final sul = z00 + (z10 - z00) * fx;
    final norte = z01 + (z11 - z01) * fx;
    final baseBilinear = sul + (norte - sul) * fy;

    // Preserva agulhas/paredões sub-grade medidos em 30m no centro do setor
    final centroIdx = (n ~/ 2) * n + (n ~/ 2);
    final zCentroGrade = g[centroIdx].toDouble();
    final ganhoAgulha = (p.altitudePicoMetros - zCentroGrade).clamp(0.0, 180.0);
    final r2 = uNorm * uNorm + vNorm * vNorm;
    return baseBilinear + ganhoAgulha * math.exp(-r2 / 0.055);
  }
}
