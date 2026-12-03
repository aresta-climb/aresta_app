// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

import '../../tool/gerar_contribuicoes_time.dart';

Map<String, dynamic> _curadoMinimo({
  List<Map<String, dynamic>> contribuicoesLorena = const [],
}) =>
    <String, dynamic>{
      'membros': [
        {
          'id': 'renato',
          'nome': 'Renato',
          'foto': 'assets/team/renato.webp',
          'linkedin': '',
          'github': 'https://github.com/renatoutsch',
          'emails_git': ['renato@exemplo.com'],
          'contribuicoes': <Map<String, dynamic>>[],
        },
        {
          'id': 'lorena',
          'nome': 'Lorena',
          'foto': 'assets/team/lorena.webp',
          'linkedin': '',
          'github': '',
          'emails_git': <String>[],
          'contribuicoes': contribuicoesLorena,
        },
      ],
    };

Map<String, String> get _textosCompletos => const {
      'pt': 'Prototipou o app.',
      'en': 'Prototyped the app.',
      'es': 'Prototipó la app.',
      'de': 'Hat die App prototypisiert.',
      'nl': 'Maakte een prototype van de app.',
    };

void main() {
  group('gerar_contribuicoes_time', () {
    test(
      'agrupa commits reais por pessoa, mês e repositório com os escopos mais frequentes e ignora autores fora do time (bots)',
      () {
        final commits = [
          ...analisarLogGit(
            [
              'renato@exemplo.com|2026-06-03|feat(sync): primeira versão',
              'renato@exemplo.com|2026-06-10|fix(sync): corrige delta',
              'renato@exemplo.com|2026-06-11|feat(clima)!: radar',
              'renato@exemplo.com|2026-06-12|chore: limpeza sem escopo',
              'bot@actions.github.com|2026-06-12|chore(release): v1',
              '',
            ].join('\n'),
            'aresta_app',
          ),
          ...analisarLogGit(
            'renato@exemplo.com|2026-07-01|edicao(br_mg_cipo): croqui',
            'aresta_db',
          ),
        ];

        final saida = gerarContribuicoesTime(
          curado: _curadoMinimo(),
          commits: commits,
          geradoEm: DateTime.utc(2026, 12, 2),
        );

        expect(saida['gerado_em'], '2026-12-02T00:00:00.000Z');
        final renato = (saida['membros'] as List).first as Map<String, dynamic>;
        expect(renato.containsKey('emails_git'), isFalse);
        final contribs = renato['contribuicoes'] as List;
        expect(contribs, hasLength(2));
        expect(contribs[0], {
          'fonte': 'git',
          'data': '2026-06',
          'precisao': 'mes',
          'repositorio': 'aresta_app',
          'total_commits': 4,
          'escopos': ['sync', 'clima'],
        });
        expect((contribs[1] as Map)['repositorio'], 'aresta_db');
        expect((contribs[1] as Map)['escopos'], ['br_mg_cipo']);
      },
    );

    test(
      'mescla contribuições registradas pela equipe e falha explicitamente em datas, precisões ou traduções inválidas',
      () {
        final valida = gerarContribuicoesTime(
          curado: _curadoMinimo(
            contribuicoesLorena: [
              {
                'fonte': 'registro_equipe',
                'data': '2026-06-22',
                'precisao': 'dia',
                'area': 'design',
                'textos': _textosCompletos,
              },
              {
                'fonte': 'registro_equipe',
                'data': null,
                'precisao': 'sem_data',
                'area': 'design',
                'textos': _textosCompletos,
              },
            ],
          ),
          commits: const [],
          geradoEm: DateTime.utc(2026, 12, 2),
        );
        final lorena = (valida['membros'] as List)[1] as Map<String, dynamic>;
        expect(lorena['contribuicoes'], hasLength(2));

        Map<String, dynamic> invalida(Map<String, dynamic> c) => _curadoMinimo(
              contribuicoesLorena: [
                {
                  'fonte': 'registro_equipe',
                  'area': 'design',
                  'textos': _textosCompletos,
                  ...c,
                },
              ],
            );

        for (final caso in <Map<String, dynamic>>[
          {'data': '2026-6-22', 'precisao': 'dia'},
          {'data': '2026-06-22', 'precisao': 'mes'},
          {'data': '2026-06', 'precisao': 'sem_data'},
          {'data': null, 'precisao': 'dia'},
          {'data': '2026-06', 'precisao': 'semana'},
          {'data': '2026-06', 'precisao': 'mes', 'area': 'vendas'},
          {
            'data': '2026-06',
            'precisao': 'mes',
            'textos': {'pt': 'só português'},
          },
        ]) {
          expect(
            () => gerarContribuicoesTime(
              curado: invalida(caso),
              commits: const [],
              geradoEm: DateTime.utc(2026, 12, 2),
            ),
            throwsFormatException,
            reason: 'caso inválido: $caso',
          );
        }
      },
    );

    test(
      'lê o histórico de repositórios git reais e grava o asset JSON, falhando quando um repositório não existe',
      () async {
        final tempDir =
            await Directory.systemTemp.createTemp('contribuicoes_time_test_');
        addTearDown(() => tempDir.deleteSync(recursive: true));

        final repo = Directory('${tempDir.path}/aresta_teste')..createSync();
        Future<void> git(List<String> args) async {
          final r = await Process.run('git', args, workingDirectory: repo.path);
          expect(r.exitCode, 0, reason: '${r.stderr}');
        }

        await git(['init', '-q']);
        await git(['config', 'user.email', 'renato@exemplo.com']);
        await git(['config', 'user.name', 'Renato']);
        await git(['config', 'commit.gpgsign', 'false']);
        File('${repo.path}/a.txt').writeAsStringSync('a');
        await git(['add', '.']);
        await git([
          'commit',
          '-q',
          '-m',
          'feat(globo): estrelas',
          '--date=2026-08-15T12:00:00',
        ]);

        final curado = File('${tempDir.path}/curado.json')
          ..writeAsStringSync(jsonEncode(_curadoMinimo()));
        final saida = File('${tempDir.path}/saida/contribuicoes_time.json');

        await executarGeracaoContribuicoesTime(
          caminhosRepositorios: [repo.path],
          arquivoCurado: curado,
          arquivoSaida: saida,
          geradoEm: DateTime.utc(2026, 12, 2),
        );

        final json = jsonDecode(saida.readAsStringSync()) as Map;
        final renato = (json['membros'] as List).first as Map;
        final contrib = (renato['contribuicoes'] as List).single as Map;
        expect(contrib['repositorio'], 'aresta_teste');
        expect(contrib['data'], '2026-08');
        expect(contrib['escopos'], ['globo']);

        await expectLater(
          executarGeracaoContribuicoesTime(
            caminhosRepositorios: ['${tempDir.path}/inexistente'],
            arquivoCurado: curado,
            arquivoSaida: saida,
            geradoEm: DateTime.utc(2026, 12, 2),
          ),
          throwsA(isA<FileSystemException>()),
        );
      },
    );
  });
}
