// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Governança Arquitetural - Campos Depreciados de Clima (PEA-0015)', () {
    test(
      'nenhum arquivo em lib/ fora de aresta_api/ lê chuva_por_pico, EventoChuvaJson ou vento_*',
      () {
        final libDir = Directory('lib');
        expect(libDir.existsSync(), isTrue);

        final arquivosDart = libDir
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.dart'))
            .where((f) => !f.path.replaceAll('\\', '/').contains('lib/aresta_api/'))
            .toList();

        final padroesProibidos = <RegExp>[
          RegExp(r'\b(chuva_por_pico|chuvaPorPico|pChuvaPorPico)\b'),
          RegExp(r'\b(EventoChuvaJson|EventoChuvaPico)\b'),
          RegExp(
            r'\b(vento_rumo_graus|vento_kmh|ventoRumoGraus|ventoKmh|ventoVelocidadeKmh|possuiVentoConhecido)\b',
          ),
        ];

        final violacoes = <String>[];
        for (final arquivo in arquivosDart) {
          final linhas = arquivo.readAsLinesSync();
          for (var i = 0; i < linhas.length; i++) {
            final linha = linhas[i];
            if (linha.trimLeft().startsWith('//')) continue;
            for (final padrao in padroesProibidos) {
              if (padrao.hasMatch(linha)) {
                violacoes.add(
                  '${arquivo.path}:${i + 1}: "${linha.trim()}" ($padrao)',
                );
              }
            }
          }
        }

        expect(
          violacoes,
          isEmpty,
          reason:
              'Campos depreciados pela PEA-0015 não podem ser lidos pelo app:\n'
              '${violacoes.join('\n')}',
        );
      },
    );
  });
}
