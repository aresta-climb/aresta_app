// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

import '../../tool/gerar_contribuicoes_time.dart';

Map<String, String> get _resumoCompleto => const {
      'pt': 'Contribuiu no desenvolvimento e design do projeto.',
      'en': 'Contributed to the development and design of the project.',
      'es': 'Contribuyó al desarrollo y diseño del proyecto.',
      'fr': 'A contribué au développement et au design du projet.',
      'de': 'Hat zur Entwicklung und Gestaltung des Projekts beigetragen.',
      'it': 'Ha contribuito allo sviluppo e al design del progetto.',
      'nl': 'Droeg bij aan de ontwikkeling en het ontwerp van het project.',
      'ja': 'プロジェクトの開発とデザインに貢献しました。',
      'ar': 'ساهم في تطوير المشروع وتصميمه.',
    };

Map<String, dynamic> _curadoValido({
  Map<String, dynamic>? sobrescreverLorena,
}) =>
    <String, dynamic>{
      'membros': [
        {
          'id': 'renato',
          'nome': 'Renato Utsch',
          'foto': 'assets/team/renato.webp',
          'linkedin': '',
          'github': 'https://github.com/renatoutsch',
          'areas': ['codigo'],
          'data_inicio': '2026-01',
          'precisao_inicio': 'mes',
          'data_fim': null,
          'precisao_fim': null,
          'resumo': _resumoCompleto,
        },
        {
          'id': 'lorena',
          'nome': 'Lorena Carla',
          'foto': 'assets/team/lorena.webp',
          'linkedin': 'https://www.linkedin.com/in/lorenamelor/',
          'github': '',
          'areas': ['design'],
          'data_inicio': '2026-03',
          'precisao_inicio': 'mes_aproximado',
          'data_fim': '2026-11',
          'precisao_fim': 'mes_aproximado',
          'resumo': _resumoCompleto,
          ...?sobrescreverLorena,
        },
      ],
    };

void main() {
  group('gerar_contribuicoes_time', () {
    test(
      'valida resumos gerais e períodos (ativos e encerrados) sem expor contagem de commits e rejeita formatos inválidos',
      () {
        final saida = gerarContribuicoesTime(
          curado: _curadoValido(),
          geradoEm: DateTime.utc(2026, 12, 3),
        );

        expect(saida['gerado_em'], '2026-12-03T00:00:00.000Z');
        expect(saida['creditos_croquis'], isEmpty);

        final membros = saida['membros'] as List;
        final renato = membros[0] as Map<String, dynamic>;
        expect(renato['data_inicio'], '2026-01');
        expect(renato['data_fim'], isNull);
        expect(renato.containsKey('contribuicoes'), isFalse);

        final lorena = membros[1] as Map<String, dynamic>;
        expect(lorena['data_inicio'], '2026-03');
        expect(lorena['precisao_inicio'], 'mes_aproximado');
        expect(lorena['data_fim'], '2026-11');
        expect(lorena['precisao_fim'], 'mes_aproximado');

        for (final invalido in <Map<String, dynamic>>[
          {'areas': <String>[]},
          {'areas': ['vendas']},
          {'data_inicio': '2026-03-01'},
          {'precisao_inicio': 'dia'},
          {'data_fim': '2026-11', 'precisao_fim': null},
          {'data_fim': '2026-01', 'precisao_fim': 'mes'},
          {'resumo': {'pt': 'só português'}},
        ]) {
          expect(
            () => gerarContribuicoesTime(
              curado: _curadoValido(sobrescreverLorena: invalido),
              geradoEm: DateTime.utc(2026, 12, 3),
            ),
            throwsFormatException,
            reason: 'caso inválido: $invalido',
          );
        }
      },
    );

    test(
      'extrai mantenedores de croqui.yaml do aresta_db descartando placeholders genéricos e falha se diretório não existir',
      () async {
        final tempDir =
            await Directory.systemTemp.createTemp('contribuicoes_time_test_');
        addTearDown(() => tempDir.deleteSync(recursive: true));

        final dirDb = Directory('${tempDir.path}/aresta_db/database/br_mg_cipo')
          ..createSync(recursive: true);
        File('${dirDb.path}/croqui.yaml').writeAsStringSync(
          'nome: Serra do Cipó\n'
          'creditos:\n'
          '  - Associação de Escaladores da Serra do Cipó (AESC)\n'
          '  - Autores do Croqui Original\n',
        );
        final dirSemCredito =
            Directory('${tempDir.path}/aresta_db/database/br_mg_vazio')
              ..createSync(recursive: true);
        File('${dirSemCredito.path}/croqui.yaml')
            .writeAsStringSync('nome: Pico Sem Crédito\n');

        final curado = File('${tempDir.path}/curado.json')
          ..writeAsStringSync(jsonEncode(_curadoValido()));
        final saida = File('${tempDir.path}/saida/contribuicoes_time.json');

        await executarGeracaoContribuicoesTime(
          diretorioArestaDb: Directory('${tempDir.path}/aresta_db'),
          arquivoCurado: curado,
          arquivoSaida: saida,
          geradoEm: DateTime.utc(2026, 12, 3),
        );

        final json = jsonDecode(saida.readAsStringSync()) as Map;
        expect(json['creditos_croquis'], [
          {
            'id': 'br_mg_cipo',
            'nome_croqui': 'Serra do Cipó',
            'mantenedores': [
              'Associação de Escaladores da Serra do Cipó (AESC)',
            ],
          },
        ]);

        await expectLater(
          executarGeracaoContribuicoesTime(
            diretorioArestaDb: Directory('${tempDir.path}/inexistente'),
            arquivoCurado: curado,
            arquivoSaida: saida,
            geradoEm: DateTime.utc(2026, 12, 3),
          ),
          throwsA(isA<FileSystemException>()),
        );
      },
    );
  });
}
