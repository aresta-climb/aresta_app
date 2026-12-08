// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import '../../idioma/modelo_idioma_app.dart';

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
  final ChaveTexto chaveDescricao;

  const FonteDadosClimaMapa({
    required this.id,
    required this.nome,
    required this.resolucaoEspacial,
    required this.categoria,
    required this.chaveDescricao,
  });
}

/// Catálogo das fontes externas que alimentam a camada de clima e fogo.
///
/// Não contém índice de precisão: conforme `docs/guia_mudanca_poligonos_clima_fogo_fonte_verdade.md`,
/// um percentual só pode ser exibido quando gerado por um pipeline de validação reprodutível
/// contra verdade terrestre independente (INMET / CEMADEN / IMERG).
abstract final class FontesDadosClimaAresta {
  /// As 4 fontes meteorológicas, pluviométricas, de radar e monitoramento ambiental utilizadas pelo Aresta.
  static const List<FonteDadosClimaMapa> fontesMeteorologicas = [
    FonteDadosClimaMapa(
      id: 'rainviewer',
      nome: 'RainViewer',
      resolucaoEspacial: '~1,1 km / 10min',
      categoria: CategoriaFonteClimaMapa.meteorologiaRadar,
      chaveDescricao: ChaveTexto.estatClimaFonteRainViewerDesc,
    ),
    FonteDadosClimaMapa(
      id: 'cemaden',
      nome: 'CEMADEN',
      resolucaoEspacial: 'PCDs solo / 10min',
      categoria: CategoriaFonteClimaMapa.meteorologiaRadar,
      chaveDescricao: ChaveTexto.estatClimaFonteCemadenDesc,
    ),
    FonteDadosClimaMapa(
      id: 'open_meteo',
      nome: 'Open-Meteo',
      resolucaoEspacial: '9–25 km / 1h',
      categoria: CategoriaFonteClimaMapa.meteorologiaRadar,
      chaveDescricao: ChaveTexto.estatClimaFonteOpenMeteoDesc,
    ),
    FonteDadosClimaMapa(
      id: 'inpe_bdqueimadas',
      nome: 'INPE BDQueimadas',
      resolucaoEspacial: '375m–1km / diário',
      categoria: CategoriaFonteClimaMapa.meteorologiaRadar,
      chaveDescricao: ChaveTexto.estatClimaFonteInpeDesc,
    ),
  ];

  /// Os 3 recursos públicos de missões orbitais da NASA integrados ao globo e radar.
  static const List<FonteDadosClimaMapa> fontesMissoesNasa = [
    FonteDadosClimaMapa(
      id: 'nasa_firms',
      nome: 'NASA FIRMS (VIIRS 375m / MODIS)',
      resolucaoEspacial: '375 m / ~12h',
      categoria: CategoriaFonteClimaMapa.missaoPublicaNasa,
      chaveDescricao: ChaveTexto.estatClimaFonteFirmsDesc,
    ),
    FonteDadosClimaMapa(
      id: 'nasa_srtm',
      nome: 'NASA SRTM (30m)',
      resolucaoEspacial: '30 m (DEM)',
      categoria: CategoriaFonteClimaMapa.missaoPublicaNasa,
      chaveDescricao: ChaveTexto.estatClimaFonteSrtmDesc,
    ),
    FonteDadosClimaMapa(
      id: 'nasa_blue_marble',
      nome: 'NASA Blue Marble',
      resolucaoEspacial: '500 m (Global)',
      categoria: CategoriaFonteClimaMapa.missaoPublicaNasa,
      chaveDescricao: ChaveTexto.estatClimaFonteBlueMarbleDesc,
    ),
  ];
}
