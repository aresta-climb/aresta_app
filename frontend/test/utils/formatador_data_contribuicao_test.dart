// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/modelos_contribuicoes_time.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/utils/formatador_data_contribuicao.dart';

void main() {
  test(
    'formata marcos exatos e aproximados e descreve períodos ativos e encerrados nos idiomas suportados',
    () {
      expect(
        formatarMarcoTemporalContribuicao(
          DateTime.utc(2026, 1, 1),
          PrecisaoDataContribuicao.mes,
          IdiomaApp.portugues,
        ),
        'jan 2026',
      );
      expect(
        formatarMarcoTemporalContribuicao(
          DateTime.utc(2026, 3, 1),
          PrecisaoDataContribuicao.mesAproximado,
          IdiomaApp.ingles,
        ),
        '≈ Mar 2026',
      );
      expect(
        formatarMarcoTemporalContribuicao(
          DateTime.utc(2026, 9, 1),
          PrecisaoDataContribuicao.mes,
          IdiomaApp.espanhol,
        ),
        'sep 2026',
      );
      expect(
        formatarMarcoTemporalContribuicao(
          DateTime.utc(2026, 3, 1),
          PrecisaoDataContribuicao.mes,
          IdiomaApp.alemao,
        ),
        'Mär 2026',
      );
      expect(
        formatarMarcoTemporalContribuicao(
          DateTime.utc(2026, 11, 1),
          PrecisaoDataContribuicao.mesAproximado,
          IdiomaApp.holandes,
        ),
        '≈ nov 2026',
      );

      final ativo = MembroContribuidor(
        id: 'eduardo',
        nome: 'Eduardo Utsch',
        foto: 'assets/team/eduardo.webp',
        linkedin: '',
        github: '',
        areas: const [AreaContribuicao.codigo],
        inicioProjeto: (
          data: DateTime.utc(2026, 1, 1),
          precisao: PrecisaoDataContribuicao.mes,
        ),
        resumo: const {'pt': 'App'},
      );
      final encerrado = MembroContribuidor(
        id: 'lorena',
        nome: 'Lorena Carla',
        foto: 'assets/team/lorena.webp',
        linkedin: '',
        github: '',
        areas: const [AreaContribuicao.design],
        inicioProjeto: (
          data: DateTime.utc(2026, 3, 1),
          precisao: PrecisaoDataContribuicao.mesAproximado,
        ),
        fimProjeto: (
          data: DateTime.utc(2026, 11, 1),
          precisao: PrecisaoDataContribuicao.mesAproximado,
        ),
        resumo: const {'pt': 'Design'},
      );

      expect(
        formatarPeriodoNoProjeto(ativo, IdiomaApp.portugues),
        'No projeto desde jan 2026 até o presente',
      );
      expect(
        formatarPeriodoNoProjeto(encerrado, IdiomaApp.portugues),
        'No projeto de ≈ mar 2026 a ≈ nov 2026',
      );
    },
  );
}
