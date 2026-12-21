// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/modelos_contribuicoes_time.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';

const Map<String, String> _resumo = {
  'pt': 'Definiu a identidade visual e prototipou o aplicativo.',
  'en': 'Defined the visual identity and prototyped the app.',
  'es': 'Definió la identidad visual y prototipó la aplicación.',
  'de': 'Hat das visuelle Erscheinungsbild definiert und die App prototypisiert.',
  'nl': 'Bepaalde de visuele identiteit en maakte het prototype van de app.',
};

Map<String, dynamic> _membro({
  required String id,
  required String nome,
  List<String> areas = const ['design'],
  String? dataInicio = '2026-03',
  String? precisaoInicio = 'mes_aproximado',
  Object? dataFim = '2026-11',
  Object? precisaoFim = 'mes_aproximado',
  Map<String, String> resumo = _resumo,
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
      'resumo': resumo,
    };

void main() {
  group('ConjuntoContribuicoesTime', () {
    test(
      'ordena pessoas e créditos alfabeticamente e representa períodos concluídos e em atividade com resumo multilíngue',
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
          ['Evandro Jaconi', 'Renato Utsch'],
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
        expect(
          evandro.resumoNoIdioma(IdiomaApp.alemao),
          'Hat das visuelle Erscheinungsbild definiert und die App prototypisiert.',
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

    test('falha explicitamente em precisões, áreas, datas, resumos ou créditos inválidos', () {
      for (final invalido in <Map<String, dynamic>>[
        _membro(id: 'x', nome: 'X', precisaoInicio: 'semana'),
        _membro(id: 'x', nome: 'X', areas: const ['vendas']),
        _membro(id: 'x', nome: 'X', areas: const []),
        _membro(id: 'x', nome: 'X', dataInicio: 'ontem'),
        _membro(id: 'x', nome: 'X', dataInicio: null),
        _membro(id: 'x', nome: 'X', dataFim: '2026-11', precisaoFim: null),
        _membro(id: 'x', nome: 'X', dataFim: '2026-01', precisaoFim: 'mes'),
        _membro(id: 'x', nome: 'X', resumo: const {}),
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

      final semIngles = MembroContribuidor.deMapa(
        _membro(id: 'x', nome: 'X', resumo: const {'pt': 'Só português'}),
      );
      expect(() => semIngles.resumoNoIdioma(IdiomaApp.ingles), throwsStateError);
    });
  });
}
