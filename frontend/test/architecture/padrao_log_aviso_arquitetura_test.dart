// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

/// Extrai a substring completa dos argumentos de uma invocação iniciada no índice
/// do parêntese de abertura `(` respeitando strings simples/duplas e aninhamento.
String? _extrairArgumentosChamada(String conteudo, int indiceAbreParentese) {
  var profundidade = 0;
  String? aspaAberta;
  var escapado = false;

  for (var i = indiceAbreParentese; i < conteudo.length; i++) {
    final c = conteudo[i];
    if (aspaAberta != null) {
      if (escapado) {
        escapado = false;
      } else if (c == '\\') {
        escapado = true;
      } else if (c == aspaAberta) {
        aspaAberta = null;
      }
      continue;
    }

    if (c == "'" || c == '"') {
      aspaAberta = c;
      continue;
    }
    if (c == '(') {
      profundidade++;
    } else if (c == ')') {
      profundidade--;
      if (profundidade == 0) {
        return conteudo.substring(indiceAbreParentese + 1, i);
      }
    }
  }
  return null;
}

int _numeroLinha(String conteudo, int offset) =>
    '\n'.allMatches(conteudo.substring(0, offset)).length + 1;

void main() {
  test(
    'Toda chamada a logAviso em lib/ deve informar origem e acao literais em snake_case (baixa cardinalidade para GA4) e não interpolar stackTrace',
    () {
      final libDirectory = Directory('lib');
      final dartFiles = libDirectory
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart'))
          .toList();

      final violacoes = <String>[];
      final regexChamada = RegExp(r'\.logAviso\s*\(');
      final regexOrigemLiteral = RegExp(
        r'''\borigem\s*:\s*['"]([a-z][a-z0-9_]{1,39})['"]''',
      );
      final regexAcaoLiteral = RegExp(
        r'''\bacao\s*:\s*['"]([a-z][a-z0-9_]{1,39})['"]''',
      );
      final regexStackTraceInterpolado = RegExp(
        r'\$\{?\s*stackTrace\b|\$\{?\s*st\b',
      );

      for (final file in dartFiles) {
        final normalizedPath = file.path.replaceAll('\\', '/');
        final conteudo = file.readAsStringSync();

        for (final match in regexChamada.allMatches(conteudo)) {
          final indiceAbre = conteudo.indexOf('(', match.start);
          final linha = _numeroLinha(conteudo, match.start);
          final argumentos = _extrairArgumentosChamada(conteudo, indiceAbre);
          if (argumentos == null) {
            violacoes.add(
              '$normalizedPath:$linha: Chamada logAviso malformada (parênteses não fechados).',
            );
            continue;
          }

          final matchOrigem = regexOrigemLiteral.firstMatch(argumentos);
          if (matchOrigem == null) {
            violacoes.add(
              '$normalizedPath:$linha: origem deve ser string literal em snake_case (2..40 chars, sem interpolação \$).',
            );
          }

          final matchAcao = regexAcaoLiteral.firstMatch(argumentos);
          if (matchAcao == null) {
            violacoes.add(
              '$normalizedPath:$linha: acao deve ser string literal em snake_case (2..40 chars, sem interpolação \$).',
            );
          }

          if (regexStackTraceInterpolado.hasMatch(argumentos)) {
            violacoes.add(
              '$normalizedPath:$linha: logAviso não pode interpolar stackTrace na mensagem; use logError com stackTrace obrigatório ou remova a pilha.',
            );
          }
        }
      }

      expect(
        violacoes,
        isEmpty,
        reason:
            'Foram encontradas chamadas a logAviso fora do padrão estruturado para GA4:\n'
            '${violacoes.join('\n')}\n\n'
            'Solução: Informe origem e acao como literais constantes em snake_case '
            '(2 a 40 caracteres, sem \$) e não interpole stackTrace em logAviso.',
      );
    },
  );
}
