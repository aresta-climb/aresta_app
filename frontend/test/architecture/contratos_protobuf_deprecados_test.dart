// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

/// Suíte arquitetural que garante o cumprimento do Princípio VIII (corte limpo)
/// após a migração para `Croqui.paginas`: nenhum código de produção em `lib/`
/// (fora do submódulo `lib/aresta_api/`) pode referenciar os campos ou mensagens
/// Protobuf deprecados `Croqui.botoes`, `Botao` ou `DestinoBotao`.
void main() {
  Directory resolverRaizFrontend() {
    final atual = Directory.current;
    if (File('${atual.path}/pubspec.yaml').existsSync()) {
      return atual;
    }
    final sub = Directory('${atual.path}/frontend');
    if (sub.existsSync()) {
      return sub;
    }
    return atual;
  }

  bool ehLinhaDeComentario(String linha) {
    final limpa = linha.trimLeft();
    return limpa.startsWith('//') ||
        limpa.startsWith('/*') ||
        limpa.startsWith('*');
  }

  final padroesProibidos = <RegExp>[
    RegExp(r'\.botoes\b'),
    RegExp(r'\bBotao\b'),
    RegExp(r'\bDestinoBotao\b'),
    RegExp(r'\bResumoCroqui\([^)]*\b(descricao|resumo)\s*:'),
    RegExp(r'\bMetadadosIndice\([^)]*\b(descricao|resumo)\s*:'),
    RegExp(r'\b_?metadados\.(descricao|resumo)\b'),
  ];

  test(
    'Nenhum arquivo em lib/ (fora de lib/aresta_api/) deve referenciar Croqui.botoes, Botao ou DestinoBotao',
    () {
      final raizFrontend = resolverRaizFrontend();
      final pastaLib = Directory('${raizFrontend.path}/lib');
      final violacoes = <String>[];

      final arquivosDart = pastaLib
          .listSync(recursive: true, followLinks: false)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));

      for (final arquivo in arquivosDart) {
        final caminhoNormalizado = arquivo.path.replaceAll('\\', '/');
        if (caminhoNormalizado.contains('/lib/aresta_api/')) {
          continue;
        }

        final linhas = arquivo.readAsLinesSync();
        for (var i = 0; i < linhas.length; i++) {
          final linha = linhas[i];
          if (ehLinhaDeComentario(linha)) {
            continue;
          }
          for (final regex in padroesProibidos) {
            if (regex.hasMatch(linha)) {
              violacoes.add(
                '$caminhoNormalizado:${i + 1} [${regex.pattern}]: ${linha.trim()}',
              );
            }
          }
        }
      }

      expect(
        violacoes,
        isEmpty,
        reason:
            'Campos e mensagens Protobuf deprecados (Croqui.botoes, Botao, DestinoBotao) '
            'não podem ser usados em lib/; utilize Croqui.paginas (PaginasCroqui / PaginaTexto):\n'
            '${violacoes.join('\n')}',
      );
    },
  );
}
