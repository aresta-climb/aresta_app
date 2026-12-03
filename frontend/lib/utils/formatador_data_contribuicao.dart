// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import '../data/modelos/modelos_contribuicoes_time.dart';
import '../idioma/tradutor_app.dart';

const Map<IdiomaApp, List<String>> _mesesAbreviados = {
  IdiomaApp.portugues: [
    'jan', 'fev', 'mar', 'abr', 'mai', 'jun', //
    'jul', 'ago', 'set', 'out', 'nov', 'dez',
  ],
  IdiomaApp.ingles: [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ],
  IdiomaApp.espanhol: [
    'ene', 'feb', 'mar', 'abr', 'may', 'jun', //
    'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
  ],
  IdiomaApp.alemao: [
    'Jan', 'Feb', 'Mär', 'Apr', 'Mai', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Okt', 'Nov', 'Dez',
  ],
  IdiomaApp.holandes: [
    'jan', 'feb', 'mrt', 'apr', 'mei', 'jun', //
    'jul', 'aug', 'sep', 'okt', 'nov', 'dec',
  ],
};

/// Formata a data de uma contribuição respeitando a precisão registrada.
///
/// Uma data aproximada recebe o prefixo `≈` para nunca aparentar mais certeza do que
/// a fonte tem (Princípio XI do `AGENTS.md`). Contribuições sem data não são formatadas.
String formatarDataContribuicao(ContribuicaoTime contribuicao, IdiomaApp idioma) {
  final data = contribuicao.data;
  if (data == null) {
    throw StateError('Contribuição sem data não possui rótulo de data.');
  }
  final mes = _mesesAbreviados[idioma]![data.month - 1];
  if (contribuicao.precisao == PrecisaoDataContribuicao.dia) {
    return idioma == IdiomaApp.ingles
        ? '$mes ${data.day}, ${data.year}'
        : '${data.day} $mes ${data.year}';
  }
  final prefixo =
      contribuicao.precisao == PrecisaoDataContribuicao.mesAproximado ? '≈ ' : '';
  return '$prefixo$mes ${data.year}';
}
