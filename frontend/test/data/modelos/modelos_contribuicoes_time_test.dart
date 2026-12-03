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

Map<String, dynamic> _membro(
  String id,
  String nome,
  List<Map<String, dynamic>> c,
) =>
    {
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
      'ordena pessoas e créditos de croqui alfabeticamente, calcula início e fim considerando intervalos data..data_fim e ordena contribuições',
      () {
        final conjunto = ConjuntoContribuicoesTime.deMapa({
          'gerado_em': '2026-12-02T00:00:00Z',
          'membros': [
            _membro('evandro', 'Evandro', [
              {
                'fonte': 'git',
                'data': '2026-10',
                'precisao': 'mes',
                'repositorio': 'aresta_db',
                'total_commits': 4,
                'escopos': ['betim'],
              },
              {
                'fonte': 'registro_equipe',
                'data': '2026-03',
                'precisao': 'mes',
                'data_fim': '2026-11',
                'precisao_fim': 'mes_aproximado',
                'area': 'growth',
                'textos': _textos,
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
            ]),
          ],
          'creditos_croquis': [
            {
              'id': 'br_mg_sinuosa',
              'nome_croqui': 'Sinuosa',
              'mantenedores': ['Jean Carlos'],
            },
            {
              'id': 'br_mg_cipo',
              'nome_croqui': 'AESC Cipó',
              'mantenedores': ['AESC'],
            },
          ],
        });

        expect(conjunto.geradoEm, DateTime.utc(2026, 12, 2));
        expect(conjunto.membros.map((m) => m.nome), ['Evandro', 'Lorena']);
        expect(
          conjunto.creditosCroquis.map((c) => c.nomeCroqui),
          ['AESC Cipó', 'Sinuosa'],
        );

        final evandro = conjunto.membroPorId('evandro');
        expect(evandro.inicioAtividade!.data, DateTime.utc(2026, 3, 1));
        expect(evandro.inicioAtividade!.precisao, PrecisaoDataContribuicao.mes);
        expect(evandro.fimAtividade!.data, DateTime.utc(2026, 11, 1));
        expect(
          evandro.fimAtividade!.precisao,
          PrecisaoDataContribuicao.mesAproximado,
        );
        expect(evandro.areas, [AreaContribuicao.codigo, AreaContribuicao.growth]);

        final lorena = conjunto.membroPorId('lorena');
        expect(lorena.contribuicoesDatadas, hasLength(1));
        expect(lorena.contribuicoesSemData, hasLength(1));
        expect(
          (lorena.contribuicoes.first as ContribuicaoRegistroEquipe)
              .textoNoIdioma(IdiomaApp.alemao),
          'Hat die App prototypisiert.',
        );

        final semDatas = MembroContribuidor.deMapa(_membro('x', 'X', [
          {
            'fonte': 'registro_equipe',
            'data': null,
            'precisao': 'sem_data',
            'area': 'growth',
            'textos': _textos,
          },
        ]));
        expect(semDatas.inicioAtividade, isNull);
        expect(semDatas.fimAtividade, isNull);

        expect(() => conjunto.membroPorId('inexistente'), throwsStateError);
      },
    );

    test('expõe rótulos localizados das áreas de contribuição', () {
      expect(AreaContribuicao.codigo.rotulo, 'Código');
      expect(AreaContribuicao.design.rotulo, 'Design');
      expect(AreaContribuicao.marketing.rotulo, 'Marketing');
      expect(AreaContribuicao.growth.rotulo, 'Growth');
    });

    test('falha explicitamente em fontes, precisões, áreas, intervalos ou créditos inválidos', () {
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
        {'data_fim': '2026-11'},
        {'data_fim': '2026-03', 'precisao_fim': 'mes'},
      ]) {
        expect(
          () => ContribuicaoTime.deMapa(contribuicao(caso)),
          throwsFormatException,
          reason: '$caso',
        );
      }

      expect(
        () => CreditoCroqui.deMapa({
          'id': 'x',
          'nome_croqui': '',
          'mantenedores': <String>[],
        }),
        throwsFormatException,
      );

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
