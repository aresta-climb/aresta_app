// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/modelos_contribuicoes_time.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';

Map<String, dynamic> _membro({
  required String id,
  required String nome,
  List<String> areas = const ['design'],
  String? dataInicio = '2026-03',
  String? precisaoInicio = 'mes_aproximado',
  Object? dataFim = '2026-11',
  Object? precisaoFim = 'mes_aproximado',
}) =>
    {
      'id': id,
      'nome': nome,
      'foto': 'assets/team/$id.webp',
      'linkedin': '',
      'github': '',
      'areas': areas,
      'data_inicio': dataInicio,
      'precisao_inicio': precisaoInicio,
      'data_fim': dataFim,
      'precisao_fim': precisaoFim,
    };

void main() {
  group('ConjuntoContribuicoesTime', () {
    test(
      'ordena pessoas e créditos alfabeticamente e representa períodos concluídos e em atividade com resumo via slang',
      () {
        final conjunto = ConjuntoContribuicoesTime.deMapa({
          'gerado_em': '2026-12-03T00:00:00Z',
          'membros': [
            _membro(
              id: 'renato',
              nome: 'Renato Utsch',
              areas: const ['codigo'],
              dataInicio: '2026-01',
              precisaoInicio: 'mes',
              dataFim: null,
              precisaoFim: null,
            ),
            _membro(
              id: 'evandro',
              nome: 'Evandro Jaconi',
              areas: const ['growth', 'marketing'],
            ),
            _membro(
              id: 'eduardo',
              nome: 'Eduardo Utsch',
              areas: const ['codigo'],
              dataInicio: '2026-01',
              precisaoInicio: 'mes',
              dataFim: null,
              precisaoFim: null,
            ),
            _membro(
              id: 'lorena',
              nome: 'Lorena Carla',
              areas: const ['design'],
            ),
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

        expect(conjunto.geradoEm, DateTime.utc(2026, 12, 3));
        expect(
          conjunto.membros.map((m) => m.nome),
          ['Eduardo Utsch', 'Evandro Jaconi', 'Lorena Carla', 'Renato Utsch'],
        );
        expect(
          conjunto.creditosCroquis.map((c) => c.nomeCroqui),
          ['AESC Cipó', 'Sinuosa'],
        );

        final evandro = conjunto.membroPorId('evandro');
        expect(evandro.emAtividade, isFalse);
        expect(evandro.inicioProjeto.data, DateTime.utc(2026, 3, 1));
        expect(
          evandro.inicioProjeto.precisao,
          PrecisaoDataContribuicao.mesAproximado,
        );
        expect(evandro.fimProjeto!.data, DateTime.utc(2026, 11, 1));
        expect(
          evandro.fimProjeto!.precisao,
          PrecisaoDataContribuicao.mesAproximado,
        );
        expect(
          evandro.areas,
          [AreaContribuicao.marketing, AreaContribuicao.growth],
        );
        for (final membro in conjunto.membros) {
          for (final idioma in IdiomaApp.values) {
            expect(membro.resumoNoIdioma(idioma), isNotEmpty);
          }
        }
        expect(
          evandro.resumoNoIdioma(IdiomaApp.alemao),
          contains('Marketing'),
        );

        final renato = conjunto.membroPorId('renato');
        expect(renato.emAtividade, isTrue);
        expect(renato.inicioProjeto.data, DateTime.utc(2026, 1, 1));
        expect(renato.fimProjeto, isNull);

        expect(() => conjunto.membroPorId('inexistente'), throwsStateError);
      },
    );

    test('expõe rótulos localizados das áreas de contribuição', () {
      expect(AreaContribuicao.codigo.rotulo, 'Código');
      expect(AreaContribuicao.design.rotulo, 'Design');
      expect(AreaContribuicao.marketing.rotulo, 'Marketing');
      expect(AreaContribuicao.growth.rotulo, 'Growth');
    });

    test('falha explicitamente em precisões, áreas, datas, membros sem resumo no slang ou créditos inválidos', () {
      for (final invalido in <Map<String, dynamic>>[
        _membro(id: 'x', nome: 'X', precisaoInicio: 'semana'),
        _membro(id: 'x', nome: 'X', areas: const ['vendas']),
        _membro(id: 'x', nome: 'X', areas: const []),
        _membro(id: 'x', nome: 'X', dataInicio: 'ontem'),
        _membro(id: 'x', nome: 'X', dataInicio: null),
        _membro(id: 'x', nome: 'X', dataFim: '2026-11', precisaoFim: null),
        _membro(id: 'x', nome: 'X', dataFim: '2026-01', precisaoFim: 'mes'),
      ]) {
        expect(
          () => MembroContribuidor.deMapa(invalido),
          throwsFormatException,
          reason: '$invalido',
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

      final desconhecido = MembroContribuidor.deMapa(_membro(id: 'x', nome: 'X'));
      expect(() => desconhecido.resumoNoIdioma(IdiomaApp.ingles), throwsStateError);
    });
  });
}
