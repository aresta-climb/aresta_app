// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/modelos_contribuicoes_time.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/widgets/sobre_time/painel_linha_tempo_contribuidor.dart';

const Map<String, String> _textos = {
  'pt': 'Definiu a paleta de cores.',
  'en': 'Defined the color palette.',
  'es': 'Definió la paleta de colores.',
  'de': 'Hat die Farbpalette festgelegt.',
  'nl': 'Bepaalde het kleurenpalet.',
};

ContribuicaoGit _git(int mes, String repo, int total) => ContribuicaoGit(
      data: DateTime.utc(2026, mes),
      repositorio: repo,
      totalCommits: total,
      escopos: const ['sync'],
    );

Future<void> _montar(
  WidgetTester tester,
  MembroContribuidor membro, {
  VoidCallback? aoFechar,
  void Function(String, String)? aoAbrirLink,
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(extensions: const [AppColors.dark]),
      home: Scaffold(
        body: PainelLinhaTempoContribuidor(
          membro: membro,
          aoFechar: aoFechar ?? () {},
          aoAbrirLink: aoAbrirLink ?? (_, _) {},
        ),
      ),
    ),
  );
}

void main() {
  testWidgets(
    'mostra o período real de atividade, agrupa repositórios do mesmo mês e separa registros sem data',
    (tester) async {
      final links = <String>[];
      var fechou = false;
      await _montar(
        tester,
        MembroContribuidor(
          id: 'renato',
          nome: 'Renato Utsch',
          foto: 'assets/team/renato.webp',
          linkedin: 'https://www.linkedin.com/in/renato',
          github: 'https://github.com/renatoutsch',
          contribuicoes: [
            _git(9, 'aresta_db', 104),
            _git(9, 'aresta_api', 1),
            ContribuicaoRegistroEquipe(
              data: DateTime.utc(2026, 6, 22),
              precisao: PrecisaoDataContribuicao.dia,
              area: AreaContribuicao.design,
              textos: _textos,
            ),
            const ContribuicaoRegistroEquipe(
              data: null,
              precisao: PrecisaoDataContribuicao.semData,
              area: AreaContribuicao.design,
              textos: _textos,
            ),
          ],
        ),
        aoFechar: () => fechou = true,
        aoAbrirLink: (url, _) => links.add(url),
      );

      expect(find.text('Renato Utsch'), findsOneWidget);
      expect(find.text('Contribuições de 22 jun 2026 a set 2026'), findsOneWidget);
      expect(find.text('Código'), findsOneWidget);
      expect(find.text('set 2026'), findsOneWidget);
      expect(find.text('104 contribuições em aresta_db'), findsOneWidget);
      expect(find.text('1 contribuição em aresta_api'), findsOneWidget);
      expect(find.text('Histórico do git'), findsNWidgets(2));
      expect(find.text('22 jun 2026'), findsOneWidget);
      expect(find.text('Ao longo do projeto'), findsOneWidget);
      expect(find.text('Definiu a paleta de cores.'), findsNWidgets(2));
      expect(find.text('Registro da equipe'), findsNWidgets(2));

      await tester.tap(find.text('LinkedIn'));
      await tester.tap(find.text('GitHub'));
      expect(links, [
        'https://www.linkedin.com/in/renato',
        'https://github.com/renatoutsch',
      ]);

      await tester.tap(find.byKey(const Key('botao_fechar_linha_tempo')));
      expect(fechou, isTrue);
    },
  );

  testWidgets(
    'mostra período único quando há só um mês datado e omite período quando nada tem data',
    (tester) async {
      await _montar(
        tester,
        MembroContribuidor(
          id: 'evandro',
          nome: 'Evandro Jaconi',
          foto: 'assets/team/evandro.webp',
          linkedin: '',
          github: '',
          contribuicoes: [_git(10, 'aresta_db', 4)],
        ),
      );
      expect(find.text('Contribuições em out 2026'), findsOneWidget);
      expect(find.text('LinkedIn'), findsNothing);

      await _montar(
        tester,
        const MembroContribuidor(
          id: 'lorena',
          nome: 'Lorena Carla',
          foto: 'assets/team/lorena.webp',
          linkedin: '',
          github: '',
          contribuicoes: [
            ContribuicaoRegistroEquipe(
              data: null,
              precisao: PrecisaoDataContribuicao.semData,
              area: AreaContribuicao.design,
              textos: _textos,
            ),
          ],
        ),
      );
      expect(find.textContaining('Contribuições'), findsNothing);
      expect(find.text('Ao longo do projeto'), findsOneWidget);
    },
  );
}
