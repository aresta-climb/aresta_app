// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/modelos_estatisticas_clima.dart';
import 'package:frontend/idioma/modelo_idioma_app.dart';

void main() {
  test(
    'FontesDadosClimaAresta lista as 4 fontes meteorológicas e as 3 missões NASA com resolução e descrição traduzível',
    () {
      final meteo = FontesDadosClimaAresta.fontesMeteorologicas;
      final nasa = FontesDadosClimaAresta.fontesMissoesNasa;

      expect(
        meteo.map((f) => f.id),
        ['rainviewer', 'cemaden', 'open_meteo', 'inpe_bdqueimadas'],
      );
      expect(nasa.map((f) => f.id), ['nasa_firms', 'nasa_srtm', 'nasa_blue_marble']);
      expect(
        meteo.every((f) => f.categoria == CategoriaFonteClimaMapa.meteorologiaRadar),
        isTrue,
      );
      expect(
        nasa.every((f) => f.categoria == CategoriaFonteClimaMapa.missaoPublicaNasa),
        isTrue,
      );
      expect(
        [...meteo, ...nasa].every((f) => f.resolucaoEspacial.isNotEmpty),
        isTrue,
      );
      expect(meteo[0].chaveDescricao, ChaveTexto.estatClimaFonteRainViewerDesc);
      expect(meteo[1].chaveDescricao, ChaveTexto.estatClimaFonteCemadenDesc);
    },
  );
}
