// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

/// Comprimento máximo padrão imposto pelo Google Analytics 4 para valores de parâmetro.
const int kLimiteCaracteresTrilhaBreadcrumbs = 100;

/// Comprimento máximo de `parametros['acao']` para ser anexado no formato `evento:acao`.
const int kLimiteCaracteresAcaoCurtaBreadcrumb = 32;

/// Rótulo determinístico retornado quando não há breadcrumbs úteis anteriores ao disparo.
const String kTrilhaBreadcrumbsVazia = 'nenhuma';

const String _eventoAvaliacaoLojaExcluido = 'acao_avaliacao_loja';

final RegExp _padraoEspacos = RegExp(r'\s+');

String _sanitizarSegmento(String texto) =>
    texto.trim().replaceAll(_padraoEspacos, '_');

/// Formata de forma determinística a trilha compacta das últimas ações do usuário
/// a partir das entradas do `GravadorBreadcrumbs`, respeitando [limiteCaracteres].
///
/// Exclui eventos `acao_avaliacao_loja` para evitar autorreferência, gera tokens
/// curtos (`evento` ou `evento:acao` quando `acao` tiver até 32 caracteres) sem
/// espaços e concatena dos eventos mais recentes para trás separados por `>`,
/// mantendo a ordem cronológica final sem truncar tokens antigos no meio.
String formatarTrilhaBreadcrumbs(
  List<Map<String, dynamic>> breadcrumbs, {
  int limiteCaracteres = kLimiteCaracteresTrilhaBreadcrumbs,
}) {
  final tokens = <String>[];
  for (final entrada in breadcrumbs) {
    final eventoBruto = entrada['evento'];
    if (eventoBruto is! String) continue;
    final evento = _sanitizarSegmento(eventoBruto);
    if (evento.isEmpty || evento == _eventoAvaliacaoLojaExcluido) {
      continue;
    }

    final parametros = entrada['parametros'];
    String? acaoCurta;
    if (parametros is Map) {
      final acaoBruta = parametros['acao'];
      if (acaoBruta is String) {
        final acaoLimpa = _sanitizarSegmento(acaoBruta);
        if (acaoLimpa.isNotEmpty &&
            acaoLimpa.length <= kLimiteCaracteresAcaoCurtaBreadcrumb) {
          acaoCurta = acaoLimpa;
        }
      }
    }

    tokens.add(acaoCurta != null ? '$evento:$acaoCurta' : evento);
  }

  if (tokens.isEmpty) {
    return kTrilhaBreadcrumbsVazia;
  }

  final selecionadosReverso = <String>[];
  var tamanhoAtual = 0;

  for (var i = tokens.length - 1; i >= 0; i--) {
    final token = tokens[i];
    if (selecionadosReverso.isEmpty) {
      if (token.length > limiteCaracteres) {
        return token.substring(0, limiteCaracteres);
      }
      selecionadosReverso.add(token);
      tamanhoAtual = token.length;
      continue;
    }

    final custoComSeparador = token.length + 1;
    if (tamanhoAtual + custoComSeparador > limiteCaracteres) {
      break;
    }
    selecionadosReverso.add(token);
    tamanhoAtual += custoComSeparador;
  }

  return selecionadosReverso.reversed.join('>');
}
