// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/modelos_contribuicoes_time.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/widgets/sobre_time/painel_linha_tempo_contribuidor.dart';

const Map<String, String> _resumoEvandro = {
  'pt': 'Conduziu o marketing, o growth e a divulgação do Aresta.',
  'en': 'Led marketing, growth, and publicity for Aresta.',
  'es': 'Lideró el marketing, el growth y la difusión de Aresta.',
  'de': 'Leitete Marketing, Growth und Öffentlichkeitsarbeit für Aresta.',
  'nl': 'Leidde marketing, growth en publiciteit voor Aresta.',
};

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
    'mostra a linha de tempo no projeto, o parágrafo geral sem contagem de commits e os botões de LinkedIn e GitHub',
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
          areas: const [
            AreaContribuicao.codigo,
            AreaContribuicao.design,
            AreaContribuicao.marketing,
            AreaContribuicao.growth,
          ],
          inicioProjeto: (
            data: DateTime.utc(2026, 3, 1),
            precisao: PrecisaoDataContribuicao.mesAproximado,
          ),
          fimProjeto: (
            data: DateTime.utc(2026, 11, 1),
            precisao: PrecisaoDataContribuicao.mesAproximado,
          ),
          resumo: _resumoEvandro,
        ),
        animacaoEntrada: controlador,
        aoFechar: () => fechou = true,
        aoAbrirLink: (url, _) => links.add(url),
      );
      await tester.pumpAndSettle();

      expect(find.text('Evandro Jaconi'), findsOneWidget);
      expect(
        find.text('No projeto de ≈ mar 2026 a ≈ nov 2026'),
        findsOneWidget,
      );
      expect(
        find.text('Conduziu o marketing, o growth e a divulgação do Aresta.'),
        findsOneWidget,
      );
      expect(find.textContaining('commits'), findsNothing);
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
    'mostra período até o presente quando em atividade e omite botões sociais vazios',
    (tester) async {
      await _montar(
        tester,
        MembroContribuidor(
          id: 'eduardo',
          nome: 'Eduardo Utsch',
          foto: 'assets/team/eduardo.webp',
          linkedin: '',
          github: '',
          areas: const [AreaContribuicao.codigo],
          inicioProjeto: (
            data: DateTime.utc(2026, 1, 1),
            precisao: PrecisaoDataContribuicao.mes,
          ),
          resumo: _resumoEvandro,
        ),
      );

      expect(
        find.text('No projeto desde jan 2026 até o presente'),
        findsOneWidget,
      );
      expect(find.text('presente'), findsOneWidget);
      expect(find.byKey(const Key('botao_perfil_linkedin')), findsNothing);
      expect(find.byKey(const Key('botao_perfil_github')), findsNothing);
    },
  );
}
