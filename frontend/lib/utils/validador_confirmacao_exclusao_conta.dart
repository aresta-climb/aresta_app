// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

/// Origem do texto exigido para confirmar a exclusão definitiva da conta.
enum ModoConfirmacaoExclusao {
  /// Exige a digitação do nome público definido no perfil do escalador.
  nomePublico,

  /// Exige a palavra-chave fixa localizada quando o nome público não possui texto digitável.
  palavraChaveFallback,
}

/// Representa o alvo de confirmação exibido e validado na tela de exclusão de conta.
class AlvoConfirmacaoExclusao {
  /// Modo de confirmação ativo para o perfil atual.
  final ModoConfirmacaoExclusao modo;

  /// Texto de referência exibido na interface para orientar o escalador.
  final String textoExibicao;

  /// Cria uma instância imutável de [AlvoConfirmacaoExclusao].
  const AlvoConfirmacaoExclusao({
    required this.modo,
    required this.textoExibicao,
  });

  /// Indica se a confirmação está operando com a palavra-chave de fallback.
  bool get usaPalavraChaveFallback =>
      modo == ModoConfirmacaoExclusao.palavraChaveFallback;
}

/// Tabela de normalização de caracteres latinos acentuados para base ASCII minúscula.
const Map<String, String> _mapaDiacriticos = {
  'á': 'a',
  'à': 'a',
  'â': 'a',
  'ã': 'a',
  'ä': 'a',
  'å': 'a',
  'æ': 'ae',
  'ç': 'c',
  'é': 'e',
  'è': 'e',
  'ê': 'e',
  'ë': 'e',
  'í': 'i',
  'ì': 'i',
  'î': 'i',
  'ï': 'i',
  'ñ': 'n',
  'ó': 'o',
  'ò': 'o',
  'ô': 'o',
  'õ': 'o',
  'ö': 'o',
  'ø': 'o',
  'œ': 'oe',
  'ß': 'ss',
  'ú': 'u',
  'ù': 'u',
  'û': 'u',
  'ü': 'u',
  'ý': 'y',
  'ÿ': 'y',
};

/// Resolve qual alvo de confirmação deve ser exibido e validado para o perfil atual.
///
/// Usa o [nomePublico] sempre que ele possuir ao menos um caractere textual fora de emojis;
/// caso o nome seja composto exclusivamente por emojis ou esteja vazio, utiliza a
/// [palavraChaveFallback] localizada para impedir que um campo em branco libere a exclusão.
AlvoConfirmacaoExclusao resolverAlvoConfirmacaoExclusao({
  required String nomePublico,
  required String palavraChaveFallback,
}) {
  final decomposto = _decomporTextoEEmojis(nomePublico);
  if (decomposto.textoBase.isNotEmpty) {
    return AlvoConfirmacaoExclusao(
      modo: ModoConfirmacaoExclusao.nomePublico,
      textoExibicao: nomePublico.trim(),
    );
  }
  return AlvoConfirmacaoExclusao(
    modo: ModoConfirmacaoExclusao.palavraChaveFallback,
    textoExibicao: palavraChaveFallback.trim(),
  );
}

/// Verifica se [textoDigitado] satisfaz o [alvo] de confirmação de exclusão de conta.
///
/// A comparação ignora caixa alta/baixa, espaços extras e acentos/diacríticos (tanto
/// pré-compostos quanto combinantes Unicode). Emojis presentes no alvo podem ser
/// omitidos ou repetidos na mesma ordem, mas qualquer emoji novo ou repetido além
/// do original invalida a confirmação.
bool confirmacaoExclusaoCorresponde({
  required String textoDigitado,
  required AlvoConfirmacaoExclusao alvo,
}) {
  final esperado = _decomporTextoEEmojis(alvo.textoExibicao);
  if (esperado.textoBase.isEmpty) {
    return false;
  }

  final digitado = _decomporTextoEEmojis(textoDigitado);
  if (digitado.textoBase != esperado.textoBase) {
    return false;
  }

  return _ehSubsequenciaOrdenada(digitado.emojis, esperado.emojis);
}

({String textoBase, List<String> emojis}) _decomporTextoEEmojis(
  String entrada,
) {
  final runes = entrada.runes.toList(growable: false);
  final textoBuffer = StringBuffer();
  final emojis = <String>[];

  var i = 0;
  while (i < runes.length) {
    final atual = runes[i];

    // Sequência de tecla emoji (ex.: 1️⃣, #️⃣, *️⃣)
    if (_ehBaseKeycap(atual)) {
      if (i + 1 < runes.length && runes[i + 1] == 0x20E3) {
        emojis.add(String.fromCharCodes([atual, 0x20E3]));
        i += 2;
        continue;
      }
      if (i + 2 < runes.length &&
          runes[i + 1] == 0xFE0F &&
          runes[i + 2] == 0x20E3) {
        emojis.add(String.fromCharCodes([atual, 0x20E3]));
        i += 3;
        continue;
      }
    }

    // Bandeiras formadas por par de indicadores regionais (ex.: 🇧🇷)
    if (_ehIndicadorRegional(atual) &&
        i + 1 < runes.length &&
        _ehIndicadorRegional(runes[i + 1])) {
      emojis.add(String.fromCharCodes([atual, runes[i + 1]]));
      i += 2;
      continue;
    }

    // Emojis padrão, modificadores de pele, tags e sequências ZWJ (ex.: 🧗🏽‍♀️, ⛰️)
    if (_ehBaseEmoji(atual)) {
      final cluster = <int>[atual];
      i++;
      while (i < runes.length) {
        final proximo = runes[i];
        if (proximo == 0xFE0F || proximo == 0xFE0E) {
          i++;
        } else if (_ehModificadorPele(proximo) || _ehTagBandeira(proximo)) {
          cluster.add(proximo);
          i++;
        } else if (proximo == 0x200D && i + 1 < runes.length) {
          cluster.add(0x200D);
          i++;
          cluster.add(runes[i]);
          i++;
        } else {
          break;
        }
      }
      emojis.add(String.fromCharCodes(cluster));
      continue;
    }

    // Remove marcas diacríticas combinantes (Unicode NFD) e mantém o restante do texto
    if (!_ehMarcaCombinanteDiacritico(atual)) {
      textoBuffer.writeCharCode(atual);
    }
    i++;
  }

  return (
    textoBase: _normalizarTextoBase(textoBuffer.toString()),
    emojis: emojis,
  );
}

String _normalizarTextoBase(String bruto) {
  final minusculo = bruto.toLowerCase();
  final semAcentos = StringBuffer();
  for (var i = 0; i < minusculo.length; i++) {
    final caractere = minusculo[i];
    semAcentos.write(_mapaDiacriticos[caractere] ?? caractere);
  }
  return semAcentos.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
}

bool _ehSubsequenciaOrdenada(List<String> candidato, List<String> referencia) {
  var indiceRef = 0;
  for (final item in candidato) {
    while (indiceRef < referencia.length && referencia[indiceRef] != item) {
      indiceRef++;
    }
    if (indiceRef == referencia.length) {
      return false;
    }
    indiceRef++;
  }
  return true;
}

bool _ehBaseKeycap(int rune) =>
    (rune >= 0x30 && rune <= 0x39) || rune == 0x23 || rune == 0x2A;

bool _ehIndicadorRegional(int rune) => rune >= 0x1F1E6 && rune <= 0x1F1FF;

bool _ehModificadorPele(int rune) => rune >= 0x1F3FB && rune <= 0x1F3FF;

bool _ehTagBandeira(int rune) => rune >= 0xE0020 && rune <= 0xE007F;

bool _ehMarcaCombinanteDiacritico(int rune) => rune >= 0x0300 && rune <= 0x036F;

bool _ehBaseEmoji(int rune) =>
    (rune >= 0x1F300 && rune <= 0x1FAFF) ||
    (rune >= 0x2600 && rune <= 0x27BF) ||
    (rune >= 0x2300 && rune <= 0x23FF) ||
    (rune >= 0x2B00 && rune <= 0x2BFF) ||
    (rune >= 0x1F000 && rune <= 0x1F0FF);
