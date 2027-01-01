// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/theme/temas.dart';
import 'package:frontend/widgets/croqui/componentes_hub_pico.dart';
import 'package:frontend/widgets/pico_menu_card.dart';

Future<void> _carregarFonteMontserrat() async {
  final loader = FontLoader('Montserrat');
  for (final arquivo in [
    'fonts/Montserrat-Regular.ttf',
    'fonts/Montserrat-Medium.ttf',
    'fonts/Montserrat-SemiBold.ttf',
    'fonts/Montserrat-Bold.ttf',
  ]) {
    final bytes = File(arquivo).readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

void main() {
  setUpAll(_carregarFonteMontserrat);

  testWidgets(
    'CabecalhoSliverHubPico e ListaCartoesSecoesHubPico renderizam cabeçalho do pico e acionam as 4 seções',
    (tester) async {
      EditorDeCroqui();
      final clicados = <String>[];

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: Scaffold(
            body: CustomScrollView(
              slivers: [
                CabecalhoSliverHubPico(
                  alturaExpandida: 260,
                  topPadding: 0,
                  nomePico: 'Serra do Cipó',
                  caminhoThumbnail: '',
                  cragId: 'cipo',
                  checksumSha256: null,
                  aoResolverProporcao: (_) {},
                ),
                SliverToBoxAdapter(
                  child: ListaCartoesSecoesHubPico(
                    temRegras: true,
                    temExplorarLocal: true,
                    temComunidade: true,
                    textoUltimaAtualizacao: 'Atualizado hoje',
                    aoAbrirRegras: () => clicados.add('regras'),
                    aoAbrirSetores: () => clicados.add('setores'),
                    aoAbrirExplorarLocal: () => clicados.add('explorar'),
                    aoAbrirComunidade: () => clicados.add('comunidade'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('SERRA DO CIPÓ'), findsOneWidget);
      expect(find.byType(PicoMenuCard), findsNWidgets(4));
      expect(find.text('Atualizado hoje'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.warning_amber_rounded));
      await tester.tap(find.byIcon(Icons.landscape));
      await tester.tap(find.byIcon(Icons.explore));
      await tester.ensureVisible(find.byIcon(Icons.people_outline));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.people_outline));
      expect(
        clicados,
        equals(['regras', 'setores', 'explorar', 'comunidade']),
      );
    },
  );

  testWidgets(
    'ListaCartoesSecoesHubPico mantém ordem canônica e exibe Setores & Escaladas maior que Regras e demais seções em 411x891',
    (tester) async {
      tester.view.physicalSize = const Size(411, 891);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: construirTemaEscuro(),
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ListaCartoesSecoesHubPico(
                temRegras: true,
                temExplorarLocal: true,
                temComunidade: true,
                textoUltimaAtualizacao: 'Atualizado hoje',
                aoAbrirRegras: () {},
                aoAbrirSetores: () {},
                aoAbrirExplorarLocal: () {},
                aoAbrirComunidade: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final cards = find.byType(PicoMenuCard);
      expect(cards, findsNWidgets(4));

      final rectRegras = tester.getRect(cards.at(0));
      final rectSetores = tester.getRect(cards.at(1));
      final rectExplorar = tester.getRect(cards.at(2));
      final rectComunidade = tester.getRect(cards.at(3));

      // Ordem canônica definida em openspec/specs/subpaginas-hub-pico/spec.md
      expect(rectRegras.top, lessThan(rectSetores.top));
      expect(rectSetores.top, lessThan(rectExplorar.top));
      expect(rectExplorar.top, lessThan(rectComunidade.top));

      // Hierarquia visual (#174): Regras tem o mesmo tamanho de Explorar e Comunidade,
      // enquanto Setores & Escaladas ganha mais evidência como ação principal
      expect(
        rectRegras.height,
        equals(rectExplorar.height),
        reason:
            'Regras=${rectRegras.height} deve igualar Explorar=${rectExplorar.height}',
      );
      expect(
        rectRegras.height,
        equals(rectComunidade.height),
        reason:
            'Regras=${rectRegras.height} deve igualar Comunidade=${rectComunidade.height}',
      );
      expect(
        rectSetores.height,
        greaterThan(rectRegras.height),
        reason:
            'Regras=${rectRegras.height}, Setores=${rectSetores.height}, '
            'Explorar=${rectExplorar.height}, Comunidade=${rectComunidade.height}',
      );
      expect(rectSetores.height, greaterThan(rectExplorar.height));
      expect(rectSetores.height, greaterThan(rectComunidade.height));
    },
  );

  testWidgets(
    'ListaCartoesSecoesHubPico renderiza sem overflow em tela estreita de 320px',
    (tester) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: construirTemaEscuro(),
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ListaCartoesSecoesHubPico(
                temRegras: true,
                temExplorarLocal: true,
                temComunidade: true,
                textoUltimaAtualizacao: 'Atualizado hoje',
                aoAbrirRegras: () {},
                aoAbrirSetores: () {},
                aoAbrirExplorarLocal: () {},
                aoAbrirComunidade: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    },
  );
}
