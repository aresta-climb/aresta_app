// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/modelos_contribuicoes_time.dart';
import 'package:frontend/idioma/tradutor_app.dart';

const Map<String, String> _textos = {
  'pt': 'Prototipou o app.',
  'en': 'Prototyped the app.',
  'es': 'Prototipó la app.',
  'de': 'Hat die App prototypisiert.',
  'nl': 'Maakte een prototype van de app.',
};

Map<String, dynamic> _membro(String id, String nome, List<Map<String, dynamic>> c) => {
      'id': id,
      'nome': nome,
      'foto': 'assets/team/$id.webp',
      'linkedin': '',
      'github': '',
      'contribuicoes': c,
    };

void main() {
  group('ConjuntoContribuicoesTime', () {
    test(
      'ordena pessoas alfabeticamente e contribuições da mais recente para a mais antiga, com as sem data por último',
      () {
        final conjunto = ConjuntoContribuicoesTime.deMapa({
          'gerado_em': '2026-12-02T00:00:00Z',
          'membros': [
            _membro('renato', 'Renato', [
              {
                'fonte': 'git',
                'data': '2026-06',
                'precisao': 'mes',
                'repositorio': 'aresta_db',
                'total_commits': 56,
                'escopos': ['editor'],
              },
            ]),
            _membro('lorena', 'Lorena', [
              {
                'fonte': 'registro_equipe',
                'data': null,
                'precisao': 'sem_data',
                'area': 'design',
                'textos': _textos,
              },
              {
                'fonte': 'registro_equipe',
                'data': '2026-06-22',
                'precisao': 'dia',
                'area': 'design',
                'textos': _textos,
              },
              {
                'fonte': 'registro_equipe',
                'data': '2026-11',
                'precisao': 'mes_aproximado',
                'area': 'design',
                'textos': _textos,
              },
            ]),
          ],
        });

        expect(conjunto.geradoEm, DateTime.utc(2026, 12, 2));
        expect(conjunto.membros.map((m) => m.nome), ['Lorena', 'Renato']);

        final lorena = conjunto.membroPorId('lorena');
        expect(
          lorena.contribuicoes.map((c) => c.precisao),
          [
            PrecisaoDataContribuicao.mesAproximado,
            PrecisaoDataContribuicao.dia,
            PrecisaoDataContribuicao.semData,
          ],
        );
        expect(lorena.contribuicoesDatadas, hasLength(2));
        expect(lorena.contribuicoesSemData, hasLength(1));
        expect(lorena.primeiraContribuicaoDatada!.data, DateTime.utc(2026, 6, 22));
        expect(lorena.ultimaContribuicaoDatada!.data, DateTime.utc(2026, 11, 1));
        expect(lorena.areas, [AreaContribuicao.design]);
        expect(
          (lorena.contribuicoes.first as ContribuicaoRegistroEquipe)
              .textoNoIdioma(IdiomaApp.alemao),
          'Hat die App prototypisiert.',
        );

        final renato = conjunto.membroPorId('renato');
        final git = renato.contribuicoes.single as ContribuicaoGit;
        expect(git.repositorio, 'aresta_db');
        expect(git.totalCommits, 56);
        expect(git.escopos, ['editor']);
        expect(git.area, AreaContribuicao.codigo);
        expect(renato.areas, [AreaContribuicao.codigo]);

        final semDatas = MembroContribuidor.deMapa(_membro('x', 'X', [
          {
            'fonte': 'registro_equipe',
            'data': null,
            'precisao': 'sem_data',
            'area': 'growth',
            'textos': _textos,
          },
        ]));
        expect(semDatas.primeiraContribuicaoDatada, isNull);
        expect(semDatas.ultimaContribuicaoDatada, isNull);

        expect(() => conjunto.membroPorId('inexistente'), throwsStateError);
      },
    );

    test('expõe rótulos localizados das áreas de contribuição', () {
      expect(AreaContribuicao.codigo.rotulo, 'Código');
      expect(AreaContribuicao.design.rotulo, 'Design');
      expect(AreaContribuicao.marketing.rotulo, 'Marketing');
      expect(AreaContribuicao.growth.rotulo, 'Growth');
    });

    test('falha explicitamente em fontes, precisões, áreas, datas ou traduções inválidas', () {
      Map<String, dynamic> contribuicao(Map<String, dynamic> extra) => {
            'fonte': 'registro_equipe',
            'data': '2026-06',
            'precisao': 'mes',
            'area': 'design',
            'textos': _textos,
            ...extra,
          };

      for (final caso in <Map<String, dynamic>>[
        {'fonte': 'whatsapp'},
        {'precisao': 'semana'},
        {'area': 'vendas'},
        {'data': 'ontem'},
        {'data': '2026-06', 'precisao': 'sem_data'},
      ]) {
        expect(
          () => ContribuicaoTime.deMapa(contribuicao(caso)),
          throwsFormatException,
          reason: '$caso',
        );
      }

      expect(
        () => ConjuntoContribuicoesTime.deMapa({'gerado_em': 'x', 'membros': []}),
        throwsFormatException,
      );

      final semIngles = ContribuicaoTime.deMapa(
        contribuicao({'textos': {'pt': 'Só português'}}),
      ) as ContribuicaoRegistroEquipe;
      expect(() => semIngles.textoNoIdioma(IdiomaApp.ingles), throwsStateError);
    });
  });
}
