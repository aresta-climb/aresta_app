// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/modelos_contribuicoes_time.dart';
import 'package:frontend/idioma/tradutor_app.dart';
import 'package:frontend/utils/formatador_data_contribuicao.dart';

ContribuicaoRegistroEquipe _registro(
  DateTime? data,
  PrecisaoDataContribuicao p, {
  DateTime? dataFim,
  PrecisaoDataContribuicao? precisaoFim,
}) =>
    ContribuicaoRegistroEquipe(
      data: data,
      precisao: p,
      dataFim: dataFim,
      precisaoFim: precisaoFim,
      area: AreaContribuicao.design,
      textos: const {},
    );

void main() {
  test(
    'formata dia, mês, mês aproximado e intervalo início–fim em cada idioma sem aparentar mais precisão que a fonte',
    () {
      final dia = _registro(DateTime.utc(2026, 6, 22), PrecisaoDataContribuicao.dia);
      final mes = ContribuicaoGit(
        data: DateTime.utc(2026, 9, 1),
        repositorio: 'aresta_app',
        totalCommits: 3,
        escopos: const [],
      );
      final aproximado = _registro(
        DateTime.utc(2026, 11, 1),
        PrecisaoDataContribuicao.mesAproximado,
      );
      final intervalo = _registro(
        DateTime.utc(2026, 3, 1),
        PrecisaoDataContribuicao.mes,
        dataFim: DateTime.utc(2026, 11, 1),
        precisaoFim: PrecisaoDataContribuicao.mesAproximado,
      );

      expect(formatarDataContribuicao(dia, IdiomaApp.portugues), '22 jun 2026');
      expect(formatarDataContribuicao(dia, IdiomaApp.ingles), 'Jun 22, 2026');
      expect(formatarDataContribuicao(mes, IdiomaApp.espanhol), 'sep 2026');
      expect(formatarDataContribuicao(mes, IdiomaApp.alemao), 'Sep 2026');
      expect(formatarDataContribuicao(aproximado, IdiomaApp.holandes), '≈ nov 2026');
      expect(
        formatarDataContribuicao(intervalo, IdiomaApp.portugues),
        'mar 2026 – ≈ nov 2026',
      );
      expect(
        () => formatarDataContribuicao(
          _registro(null, PrecisaoDataContribuicao.semData),
          IdiomaApp.portugues,
        ),
        throwsStateError,
      );
    },
  );
}
