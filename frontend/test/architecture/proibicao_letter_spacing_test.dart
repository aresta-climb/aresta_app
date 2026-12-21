// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'Proibe uso de letterSpacing em lib/ para preservar ligaduras cursivas do árabe (PEA-0023)',
    () {
      final raiz = Directory('lib');
      final regex = RegExp(r'\bletterSpacing\s*:');
      final violacoes = <String>[];

      for (final entidade in raiz.listSync(recursive: true)) {
        if (entidade is! File || !entidade.path.endsWith('.dart')) continue;
        final caminho = entidade.path.replaceAll('\\', '/');
        if (caminho.contains('lib/aresta_api/') ||
            caminho.contains('lib/i18n/generated/')) {
          continue;
        }
        final linhas = entidade.readAsLinesSync();
        for (var i = 0; i < linhas.length; i++) {
          final linha = linhas[i].trimLeft();
          if (linha.startsWith('//')) continue;
          if (regex.hasMatch(linha)) {
            violacoes.add('$caminho:${i + 1}: ${linha.trim()}');
          }
        }
      }

      expect(
        violacoes,
        isEmpty,
        reason:
            'Propriedade letterSpacing quebra ligaduras cursivas em árabe (PEA-0023 §3.3):\n'
            '${violacoes.join('\n')}',
      );
    },
  );
}
