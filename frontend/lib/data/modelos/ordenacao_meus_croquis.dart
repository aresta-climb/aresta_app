// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

/// Modos de ordenação em memória da tela *Meus Croquis* (PMA-0063).
enum OrdenacaoMeusCroquis {
  /// Ordem de consulta recente (`recent_picos.yaml`) com desempate alfabético para nunca abertos.
  recentes,

  /// Ordem decrescente por bytes ocupados (tamanhos desconhecidos ao final com desempate alfabético).
  maiorTamanho,

  /// Ordem alfabética crescente normalizada sem diacríticos.
  alfabetica,
}

const Map<int, String> _mapaDiacriticosOrdenacao = <int, String>{
  0x00E0: 'a',
  0x00E1: 'a',
  0x00E2: 'a',
  0x00E3: 'a',
  0x00E4: 'a',
  0x00E5: 'a',
  0x00E7: 'c',
  0x00E8: 'e',
  0x00E9: 'e',
  0x00EA: 'e',
  0x00EB: 'e',
  0x00EC: 'i',
  0x00ED: 'i',
  0x00EE: 'i',
  0x00EF: 'i',
  0x00F1: 'n',
  0x00F2: 'o',
  0x00F3: 'o',
  0x00F4: 'o',
  0x00F5: 'o',
  0x00F6: 'o',
  0x00F9: 'u',
  0x00FA: 'u',
  0x00FB: 'u',
  0x00FC: 'u',
  0x00FD: 'y',
  0x00FF: 'y',
};

/// Normaliza [texto] para chave de ordenação alfabética sem diacríticos (NFC e NFD),
/// em caixa baixa e com espaços múltiplos colapsados.
String normalizarChaveOrdenacaoTexto(String texto) {
  final limpo = texto.trim().toLowerCase();
  if (limpo.isEmpty) return '';

  final buffer = StringBuffer();
  var ultimoFoiEspaco = false;
  for (final runa in limpo.runes) {
    // Ignora marcas diacríticas combinantes Unicode (NFD U+0300..U+036F).
    if (runa >= 0x0300 && runa <= 0x036F) {
      continue;
    }
    if (runa == 0x20 || runa == 0x09 || runa == 0x0A || runa == 0x0D) {
      if (!ultimoFoiEspaco) {
        buffer.write(' ');
        ultimoFoiEspaco = true;
      }
      continue;
    }
    ultimoFoiEspaco = false;
    final substituto = _mapaDiacriticosOrdenacao[runa];
    if (substituto != null) {
      buffer.write(substituto);
    } else {
      buffer.writeCharCode(runa);
    }
  }
  return buffer.toString();
}

/// Ordena [itens] em memória conforme [ordenacao] sem mutar a coleção original.
List<T> ordenarItensMeusCroquis<T>({
  required List<T> itens,
  required OrdenacaoMeusCroquis ordenacao,
  required String Function(T item) obterId,
  required String Function(T item) obterTitulo,
  required int? Function(T item) obterTamanhoBytes,
}) {
  if (ordenacao == OrdenacaoMeusCroquis.recentes || itens.length <= 1) {
    return List<T>.unmodifiable(itens);
  }

  final chavesTitulo = <T, String>{
    for (final item in itens)
      item: normalizarChaveOrdenacaoTexto(obterTitulo(item)),
  };

  int compararAlfabeticoEstavel(T a, T b) {
    final cmpTitulo = chavesTitulo[a]!.compareTo(chavesTitulo[b]!);
    if (cmpTitulo != 0) return cmpTitulo;
    return obterId(a).compareTo(obterId(b));
  }

  final copia = List<T>.of(itens);
  switch (ordenacao) {
    case OrdenacaoMeusCroquis.recentes:
      break;
    case OrdenacaoMeusCroquis.alfabetica:
      copia.sort(compararAlfabeticoEstavel);
    case OrdenacaoMeusCroquis.maiorTamanho:
      copia.sort((a, b) {
        final bytesA = obterTamanhoBytes(a);
        final bytesB = obterTamanhoBytes(b);
        final normA = (bytesA != null && bytesA > 0) ? bytesA : -1;
        final normB = (bytesB != null && bytesB > 0) ? bytesB : -1;
        final cmpBytes = normB.compareTo(normA);
        if (cmpBytes != 0) return cmpBytes;
        return compararAlfabeticoEstavel(a, b);
      });
  }
  return List<T>.unmodifiable(copia);
}
