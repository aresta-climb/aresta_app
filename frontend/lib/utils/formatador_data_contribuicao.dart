// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import '../data/modelos/modelos_contribuicoes_time.dart';
import '../i18n/generated/strings.g.dart';
import '../idioma/controlador_idioma_app.dart';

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

/// Formata um marco mensal `(data, precisao)` preservando o grau real de certeza (`≈`).
String formatarMarcoTemporalContribuicao(
  DateTime data,
  PrecisaoDataContribuicao precisao,
  IdiomaApp idioma,
) {
  final mes = _mesesAbreviados[idioma]![data.month - 1];
  final prefixo =
      precisao == PrecisaoDataContribuicao.mesAproximado ? '≈ ' : '';
  return '$prefixo$mes ${data.year}';
}

/// Formata a frase localizada de quanto tempo a pessoa esteve ou está no projeto.
String formatarPeriodoNoProjeto(MembroContribuidor membro, IdiomaApp idioma) {
  final inicio = formatarMarcoTemporalContribuicao(
    membro.inicioProjeto.data,
    membro.inicioProjeto.precisao,
    idioma,
  );
  final fim = membro.fimProjeto;
  if (fim == null) {
    return t.comunidade.timePeriodoAtePresente(inicio: inicio);
  }
  final rotuloFim = formatarMarcoTemporalContribuicao(
    fim.data,
    fim.precisao,
    idioma,
  );
  return t.comunidade.timePeriodoAtividade(inicio: inicio, fim: rotuloFim);
}
