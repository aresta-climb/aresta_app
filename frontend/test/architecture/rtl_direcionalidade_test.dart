// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'Proibe APIs físicas (fromLTRB, EdgeInsets.only left/right, Alignment Left/Right, TextAlign left/right) em lib/ (PEA-0023)',
    () {
      final raiz = Directory('lib');
      final regexFromLtrb = RegExp(r'\bEdgeInsets\.fromLTRB\s*\(');
      final regexEdgeInsetsOnly = RegExp(r'\bEdgeInsets\.only\s*\(');
      final regexAlignment = RegExp(
        r'\bAlignment\.(top|center|bottom)(Left|Right)\b',
      );
      final regexTextAlign = RegExp(r'\bTextAlign\.(left|right)\b');

      // Exceção estritamente documentada: CompositedTransformFollower exige Alignment físico
      // (não aceita AlignmentGeometry), resolvido dinamicamente via Directionality.of(context).
      const arquivosAllowlistAlignment = <String>{
        'lib/widgets/navegacao/botao_voltar_com_retorno_inicio.dart',
      };

      final violacoes = <String>[];

      for (final entidade in raiz.listSync(recursive: true)) {
        if (entidade is! File || !entidade.path.endsWith('.dart')) continue;
        final caminho = entidade.path.replaceAll('\\', '/');
        if (caminho.contains('lib/aresta_api/') ||
            caminho.contains('lib/i18n/generated/')) {
          continue;
        }
        final conteudo = entidade.readAsStringSync();
        final linhas = conteudo.split('\n');

        for (var i = 0; i < linhas.length; i++) {
          final linha = linhas[i].trimLeft();
          if (linha.startsWith('//')) continue;
          if (regexFromLtrb.hasMatch(linha)) {
            violacoes.add('$caminho:${i + 1}: use EdgeInsetsDirectional.fromSTEB');
          }
          if (regexTextAlign.hasMatch(linha)) {
            violacoes.add('$caminho:${i + 1}: use TextAlign.start/end');
          }
          if (!arquivosAllowlistAlignment.contains(caminho) &&
              regexAlignment.hasMatch(linha)) {
            violacoes.add(
              '$caminho:${i + 1}: use AlignmentDirectional.*Start/End',
            );
          }
        }

        // Verifica chamadas multilinha de EdgeInsets.only(...) contendo left: ou right:
        for (final match in regexEdgeInsetsOnly.allMatches(conteudo)) {
          var depth = 1;
          var pos = match.end;
          while (pos < conteudo.length && depth > 0) {
            final ch = conteudo[pos];
            if (ch == '(') {
              depth++;
            } else if (ch == ')') {
              depth--;
            }
            pos++;
          }
          final args = conteudo.substring(match.end, pos - 1);
          if (RegExp(r'\b(left|right)\s*:').hasMatch(args)) {
            final numLinha =
                conteudo.substring(0, match.start).split('\n').length;
            violacoes.add(
              '$caminho:$numLinha: EdgeInsets.only com left/right (use EdgeInsetsDirectional.only com start/end)',
            );
          }
        }
      }

      expect(
        violacoes,
        isEmpty,
        reason:
            'Direcionalidade RTL violada — substitua propriedades físicas por variantes direcionais (PEA-0023 §3.3):\n'
            '${violacoes.join('\n')}',
      );
    },
  );
}
