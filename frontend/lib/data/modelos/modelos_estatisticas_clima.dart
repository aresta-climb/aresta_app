// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import '../../i18n/generated/strings.g.dart';

/// Identificador tipado da descrição localizada de cada fonte climática ou orbital.
enum ChaveDescricaoFonteClima {
  rainViewer,
  cemaden,
  inpe,
  firms,
  srtm,
  blueMarble;

  /// Resolve a descrição localizada desta fonte a partir de [textos] do `slang`.
  String resolver(Translations textos) => switch (this) {
    ChaveDescricaoFonteClima.rainViewer =>
      textos.caderneta.estatClimaFonteRainViewerDesc,
    ChaveDescricaoFonteClima.cemaden =>
      textos.caderneta.estatClimaFonteCemadenDesc,
    ChaveDescricaoFonteClima.inpe => textos.caderneta.estatClimaFonteInpeDesc,
    ChaveDescricaoFonteClima.firms =>
      textos.caderneta.estatClimaFonteFirmsDesc,
    ChaveDescricaoFonteClima.srtm => textos.caderneta.estatClimaFonteSrtmDesc,
    ChaveDescricaoFonteClima.blueMarble =>
      textos.caderneta.estatClimaFonteBlueMarbleDesc,
  };
}

/// Classificação das fontes de dados utilizadas pelo radar climático e topográfico do Aresta.
enum CategoriaFonteClimaMapa {
  meteorologiaRadar,
  missaoPublicaNasa,
}

/// Metadados imutáveis de uma fonte específica utilizada na camada de clima, fogo e relevo.
class FonteDadosClimaMapa {
  final String id;
  final String nome;
  final String resolucaoEspacial;
  final CategoriaFonteClimaMapa categoria;
  final ChaveDescricaoFonteClima chaveDescricao;

  const FonteDadosClimaMapa({
    required this.id,
    required this.nome,
    required this.resolucaoEspacial,
    required this.categoria,
    required this.chaveDescricao,
  });

  /// Obtém a descrição localizada desta fonte usando [textos].
  String obterDescricao(Translations textos) => chaveDescricao.resolver(textos);
}

/// Catálogo das fontes externas que alimentam a camada de clima e fogo.
///
/// Não contém índice de precisão: conforme `docs/guia_mudanca_poligonos_clima_fogo_fonte_verdade.md`,
/// um percentual só pode ser exibido quando gerado por um pipeline de validação reprodutível
/// contra verdade terrestre independente (INMET / CEMADEN / IMERG).
abstract final class FontesDadosClimaAresta {
  /// As 3 fontes observadas (radar, pluviômetros e focos de calor) utilizadas pelo Aresta, sem modelos de previsão.
  static const List<FonteDadosClimaMapa> fontesMeteorologicas = [
    FonteDadosClimaMapa(
      id: 'rainviewer',
      nome: 'RainViewer',
      resolucaoEspacial: '~1,1 km / 10min',
      categoria: CategoriaFonteClimaMapa.meteorologiaRadar,
      chaveDescricao: ChaveDescricaoFonteClima.rainViewer,
    ),
    FonteDadosClimaMapa(
      id: 'cemaden',
      nome: 'CEMADEN',
      resolucaoEspacial: 'PCDs solo / 10min',
      categoria: CategoriaFonteClimaMapa.meteorologiaRadar,
      chaveDescricao: ChaveDescricaoFonteClima.cemaden,
    ),
    FonteDadosClimaMapa(
      id: 'inpe_bdqueimadas',
      nome: 'INPE BDQueimadas',
      resolucaoEspacial: '375m–1km / diário',
      categoria: CategoriaFonteClimaMapa.meteorologiaRadar,
      chaveDescricao: ChaveDescricaoFonteClima.inpe,
    ),
  ];

  /// Os 3 recursos públicos de missões orbitais da NASA integrados ao globo e radar.
  static const List<FonteDadosClimaMapa> fontesMissoesNasa = [
    FonteDadosClimaMapa(
      id: 'nasa_firms',
      nome: 'NASA FIRMS (VIIRS 375m / MODIS)',
      resolucaoEspacial: '375 m / ~12h',
      categoria: CategoriaFonteClimaMapa.missaoPublicaNasa,
      chaveDescricao: ChaveDescricaoFonteClima.firms,
    ),
    FonteDadosClimaMapa(
      id: 'nasa_srtm',
      nome: 'NASA SRTM (30m)',
      resolucaoEspacial: '30 m (DEM)',
      categoria: CategoriaFonteClimaMapa.missaoPublicaNasa,
      chaveDescricao: ChaveDescricaoFonteClima.srtm,
    ),
    FonteDadosClimaMapa(
      id: 'nasa_blue_marble',
      nome: 'NASA Blue Marble',
      resolucaoEspacial: '500 m (Global)',
      categoria: CategoriaFonteClimaMapa.missaoPublicaNasa,
      chaveDescricao: ChaveDescricaoFonteClima.blueMarble,
    ),
  ];
}
