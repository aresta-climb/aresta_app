// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:isolate';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../widgets/explorar/malha_relevo_lod.dart';

/// Serviço centralizado de carregamento e cache em memória dos ativos geográficos do Globo 3D
/// (`malha_globo_brasil.bin` e `textura_globo_nasa.jpg`).
///
/// Mantém o estado mutável de cache e deduplicação de decodificações em voo na camada `services/clima/`,
/// permitindo que os modelos geométricos e pintores em `widgets/explorar/` permaneçam puros e sem
/// campos `static` mutáveis.
abstract final class CarregadorAtivosGlobo {
  /// Caminho padrão do asset binário da malha geográfica continental, brasileira e viária.
  static const String caminhoAssetMalhaPadrao =
      'assets/geometria/malha_globo_brasil.bin';

  /// Caminho padrão do asset de textura equiretangular NASA Blue Marble (`LODs 0–1`).
  static const String caminhoAssetTexturaPadrao =
      'assets/geometria/textura_globo_nasa.jpg';

  static MalhaGeograficaGlobo? _cacheMalhaMemoria;
  static ui.Image? _cacheTexturaMemoria;
  static Future<ui.Image>? _carregamentoTexturaEmVoo;

  /// Retorna a malha geográfica já decodificada em RAM, evitando flash inicial ao reabrir a aba.
  static MalhaGeograficaGlobo? get cacheMalhaMemoria => _cacheMalhaMemoria;

  /// Retorna a textura esférica já decodificada em GPU/RAM para pintura instantânea sem piscar.
  static ui.Image? get cacheTexturaMemoria => _cacheTexturaMemoria;

  /// Limpa os caches estáticos em memória entre testes isolados.
  @visibleForTesting
  static void limparCachesParaTestes() {
    _cacheMalhaMemoria = null;
    _cacheTexturaMemoria = null;
    _carregamentoTexturaEmVoo = null;
  }

  /// Carrega e decodifica a malha geográfica binária em `Isolate.run`, reutilizando o cache em RAM.
  static Future<MalhaGeograficaGlobo> carregarMalha({
    AssetBundle? bundle,
    bool usarCache = true,
  }) async {
    if (usarCache && _cacheMalhaMemoria != null) {
      return _cacheMalhaMemoria!;
    }
    final bd = await (bundle ?? rootBundle).load(caminhoAssetMalhaPadrao);
    final bytes = bd.buffer.asUint8List(bd.offsetInBytes, bd.lengthInBytes);
    final decodificada = await Isolate.run(
      () => MalhaGeograficaGlobo.decodificarBinario(bytes),
    );
    if (usarCache) {
      _cacheMalhaMemoria = decodificada;
    }
    return decodificada;
  }

  /// Decodifica a textura equiretangular NASA Blue Marble deduplicando chamadas concorrentes.
  static Future<ui.Image> carregarTexturaNasa({
    AssetBundle? bundle,
    bool usarCache = true,
    int? larguraAlvo,
  }) {
    if (usarCache && _cacheTexturaMemoria != null) {
      return Future<ui.Image>.value(_cacheTexturaMemoria!);
    }
    if (usarCache && _carregamentoTexturaEmVoo != null) {
      return _carregamentoTexturaEmVoo!;
    }
    final futuro = _decodificarTextura(
      bundle: bundle,
      usarCache: usarCache,
      larguraAlvo: larguraAlvo,
    );
    if (usarCache) {
      _carregamentoTexturaEmVoo =
          futuro.whenComplete(() => _carregamentoTexturaEmVoo = null);
      return _carregamentoTexturaEmVoo!;
    }
    return futuro;
  }

  static Future<ui.Image> _decodificarTextura({
    AssetBundle? bundle,
    required bool usarCache,
    int? larguraAlvo,
  }) async {
    final dados = await (bundle ?? rootBundle).load(caminhoAssetTexturaPadrao);
    final codec = await ui.instantiateImageCodec(
      dados.buffer.asUint8List(dados.offsetInBytes, dados.lengthInBytes),
      targetWidth: larguraAlvo,
    );
    try {
      final quadro = await codec.getNextFrame();
      if (usarCache) {
        _cacheTexturaMemoria = quadro.image;
      }
      return quadro.image;
    } finally {
      codec.dispose();
    }
  }
}
