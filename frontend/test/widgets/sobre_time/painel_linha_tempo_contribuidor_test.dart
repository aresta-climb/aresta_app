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
  Animation<double> animacaoEntrada = kAlwaysCompleteAnimation,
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
          animacaoEntrada: animacaoEntrada,
          aoFechar: aoFechar ?? () {},
          aoAbrirLink: aoAbrirLink ?? (_, _) {},
        ),
      ),
    ),
  );
}

void main() {
  testWidgets(
    'mostra período real (incluindo intervalos mar..≈ nov), botões destacados de LinkedIn/GitHub e agrupa nós de mesma data',
    (tester) async {
      final links = <String>[];
      var fechou = false;
      final controlador = AnimationController(
        vsync: tester,
        duration: const Duration(milliseconds: 300),
      )..forward();
      addTearDown(controlador.dispose);

      await _montar(
        tester,
        MembroContribuidor(
          id: 'evandro',
          nome: 'Evandro Jaconi',
          foto: 'assets/team/evandro.webp',
          linkedin: 'https://www.linkedin.com/in/evandrojaconi/',
          github: 'https://github.com/evandro',
          contribuicoes: [
            ContribuicaoRegistroEquipe(
              data: DateTime.utc(2026, 3, 1),
              precisao: PrecisaoDataContribuicao.mes,
              dataFim: DateTime.utc(2026, 11, 1),
              precisaoFim: PrecisaoDataContribuicao.mesAproximado,
              area: AreaContribuicao.growth,
              textos: _textos,
            ),
            ContribuicaoRegistroEquipe(
              data: DateTime.utc(2026, 3, 1),
              precisao: PrecisaoDataContribuicao.mes,
              dataFim: DateTime.utc(2026, 11, 1),
              precisaoFim: PrecisaoDataContribuicao.mesAproximado,
              area: AreaContribuicao.marketing,
              textos: _textos,
            ),
            _git(9, 'aresta_db', 104),
            _git(9, 'aresta_api', 1),
            const ContribuicaoRegistroEquipe(
              data: null,
              precisao: PrecisaoDataContribuicao.semData,
              area: AreaContribuicao.design,
              textos: _textos,
            ),
          ],
        ),
        animacaoEntrada: controlador,
        aoFechar: () => fechou = true,
        aoAbrirLink: (url, _) => links.add(url),
      );
      await tester.pumpAndSettle();

      expect(find.text('Evandro Jaconi'), findsOneWidget);
      expect(
        find.text('Contribuições de mar 2026 a ≈ nov 2026'),
        findsOneWidget,
      );
      expect(find.text('mar 2026 – ≈ nov 2026'), findsOneWidget);
      expect(find.text('set 2026'), findsOneWidget);
      expect(find.text('104 contribuições em aresta_db'), findsOneWidget);
      expect(find.text('1 contribuição em aresta_api'), findsOneWidget);
      expect(find.text('Ao longo do projeto'), findsOneWidget);

      // Botões de perfil LinkedIn e GitHub destacados com chaves dedicadas e ícone de link externo
      expect(find.byKey(const Key('botao_perfil_linkedin')), findsOneWidget);
      expect(find.byKey(const Key('botao_perfil_github')), findsOneWidget);
      expect(find.byIcon(Icons.open_in_new_rounded), findsNWidgets(2));

      await tester.tap(find.byKey(const Key('botao_perfil_linkedin')));
      await tester.tap(find.byKey(const Key('botao_perfil_github')));
      expect(links, [
        'https://www.linkedin.com/in/evandrojaconi/',
        'https://github.com/evandro',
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
      expect(find.byKey(const Key('botao_perfil_linkedin')), findsNothing);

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
