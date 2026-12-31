// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/widgets/configuracoes/cartao_preferencia_idioma.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
  });

  tearDown(() {
    ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
  });

  Widget montarCartao({ControladorIdiomaApp? controlador}) {
    return MaterialApp(
      theme: ThemeData(extensions: const [AppColors.dark]),
      home: Scaffold(
        body: SingleChildScrollView(
          child: CartaoPreferenciaIdioma(controlador: controlador),
        ),
      ),
    );
  }

  group('CartaoPreferenciaIdioma', () {
    testWidgets(
      'exibe seletor dropdown com o idioma ativo e lista as nove opções ao abrir sem bandeiras',
      (tester) async {
        await tester.pumpWidget(montarCartao());
        expect(
          find.byKey(const Key('cartao_preferencia_idioma')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('seletor_config_idioma')),
          findsOneWidget,
        );
        expect(find.text('IDIOMA'), findsOneWidget);
        expect(find.text(IdiomaApp.portugues.rotuloSeletor), findsOneWidget);
        // Antes de abrir o menu, os itens suspensos não ocupam a tela
        expect(find.byKey(const Key('chip_config_idioma_en')), findsNothing);

        await tester.tap(find.byKey(const Key('seletor_config_idioma')));
        await tester.pumpAndSettle();

        expect(IdiomaApp.values.length, 9);
        for (final idioma in IdiomaApp.values) {
          final item = find.byKey(Key('chip_config_idioma_${idioma.codigoIso}'));
          await tester.ensureVisible(item);
          expect(item, findsOneWidget);
          expect(
            find.byKey(Key('bandeira_chip_config_${idioma.codigoIso}')),
            findsNothing,
          );
        }
      },
    );

    testWidgets(
      'atualiza título, subtítulo e seleção ativa imediatamente ao selecionar cada idioma no dropdown',
      (tester) async {
        final ctrl = ControladorIdiomaApp.criarIsolado();
        await tester.pumpWidget(montarCartao(controlador: ctrl));

        Future<void> selecionar(IdiomaApp idioma) async {
          await tester.tap(find.byKey(const Key('seletor_config_idioma')));
          await tester.pumpAndSettle();
          final item = find.byKey(Key('chip_config_idioma_${idioma.codigoIso}'));
          await tester.ensureVisible(item);
          await tester.tap(item);
          await tester.pumpAndSettle();
        }

        await selecionar(IdiomaApp.ingles);
        expect(ctrl.idiomaAtual, IdiomaApp.ingles);
        expect(find.text('LANGUAGE'), findsOneWidget);

        await selecionar(IdiomaApp.espanhol);
        expect(ctrl.idiomaAtual, IdiomaApp.espanhol);
        expect(find.text('IDIOMA'), findsOneWidget);

        await selecionar(IdiomaApp.frances);
        expect(ctrl.idiomaAtual, IdiomaApp.frances);

        await selecionar(IdiomaApp.alemao);
        expect(ctrl.idiomaAtual, IdiomaApp.alemao);
        expect(find.text('SPRACHE'), findsOneWidget);

        await selecionar(IdiomaApp.italiano);
        expect(ctrl.idiomaAtual, IdiomaApp.italiano);

        await selecionar(IdiomaApp.holandes);
        expect(ctrl.idiomaAtual, IdiomaApp.holandes);
        expect(find.text('TAAL'), findsOneWidget);

        await selecionar(IdiomaApp.japones);
        expect(ctrl.idiomaAtual, IdiomaApp.japones);

        await selecionar(IdiomaApp.arabe);
        expect(ctrl.idiomaAtual, IdiomaApp.arabe);
      },
    );
  });
}
