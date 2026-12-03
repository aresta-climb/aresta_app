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

/// Formata um marco temporal `(data, precisao)` preservando o grau real de certeza (`≈`).
String formatarMarcoTemporalContribuicao(
  DateTime data,
  PrecisaoDataContribuicao precisao,
  IdiomaApp idioma,
) {
  final mes = _mesesAbreviados[idioma]![data.month - 1];
  if (precisao == PrecisaoDataContribuicao.dia) {
    return idioma == IdiomaApp.ingles
        ? '$mes ${data.day}, ${data.year}'
        : '${data.day} $mes ${data.year}';
  }
  final prefixo =
      precisao == PrecisaoDataContribuicao.mesAproximado ? '≈ ' : '';
  return '$prefixo$mes ${data.year}';
}

/// Formata a data (ou intervalo `início – fim`) de uma contribuição respeitando a precisão registrada.
String formatarDataContribuicao(
  ContribuicaoTime contribuicao,
  IdiomaApp idioma,
) {
  final data = contribuicao.data;
  if (data == null) {
    throw StateError('Contribuição sem data não possui rótulo de data.');
  }
  final inicio = formatarMarcoTemporalContribuicao(
    data,
    contribuicao.precisao,
    idioma,
  );
  final fim = contribuicao.dataFim;
  if (fim == null) return inicio;
  final rotuloFim = formatarMarcoTemporalContribuicao(
    fim,
    contribuicao.precisaoFim!,
    idioma,
  );
  return '$inicio – $rotuloFim';
}
