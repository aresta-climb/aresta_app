// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Governança Arquitetural - Campos e Contratos Depreciados de Clima (PEA-0015 / PEA-0017 / PMA-0068)', () {
    test(
      'nenhum arquivo em lib/ fora de aresta_api/ lê contratos depreciados de clima (chuva_por_pico, EventoChuvaJson, vento legado, estado_clima_picos ou PrevisaoPicoDetalhada)',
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
            r'\b(vento_rumo_graus|ventoRumoGraus|ventoVelocidadeKmh|possuiVentoConhecido)\b',
          ),
          RegExp(
            r'\b(estado_clima_picos|rotaConsultarEstadoClimaPicos|LinhaEstadoClimaPicos|radar_rainviewer|cemaden_pluviometros)\b',
          ),
          RegExp(
            r'\b(PrevisaoPicoDetalhada|SeriePrevisaoFonte|ResumoDiaPrevisao|rotaObterPrevisaoPico|obterPrevisaoPico)\b',
          ),
        ];
        final padraoVentoLegadoForaConsenso = RegExp(r'\b(vento_kmh|ventoKmh)\b');

        final violacoes = <String>[];
        for (final arquivo in arquivosDart) {
          final caminhoNorm = arquivo.path.replaceAll('\\', '/');
          final ehDecodificadorConsenso = caminhoNorm.endsWith(
            'lib/services/clima/decodificador_consenso_climatico.dart',
          );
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
            if (!ehDecodificadorConsenso &&
                padraoVentoLegadoForaConsenso.hasMatch(linha)) {
              violacoes.add(
                '${arquivo.path}:${i + 1}: "${linha.trim()}" ($padraoVentoLegadoForaConsenso)',
              );
            }
          }
        }

        expect(
          violacoes,
          isEmpty,
          reason:
              'Campos e contratos climáticos depreciados pela PEA-0015 / PEA-0017 / PMA-0068 não podem ser lidos pelo app:\n'
              '${violacoes.join('\n')}',
        );
      },
    );
  });
}
