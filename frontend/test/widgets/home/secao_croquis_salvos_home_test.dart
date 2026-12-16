// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/idioma/tradutor_app.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/view/view_models/card_croqui_view_model.dart';
import 'package:frontend/widgets/home/secao_croquis_salvos_home.dart';

void main() {
  Widget envolver(Widget filho) {
    return EscopoIdiomaApp(
      notificador: ControladorIdiomaApp.instancia.notificadorIdioma,
      child: MaterialApp(
        theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
        home: Scaffold(body: filho),
      ),
    );
  }

  group('SecaoCroquisSalvosHome', () {
    testWidgets('omite completamente a seção quando a lista de croquis salvos está vazia', (tester) async {
      await tester.pumpWidget(
        envolver(
          SecaoCroquisSalvosHome(
            croquisSalvos: const [],
            aoAbrirCroqui: (_) {},
            aoVerTodos: () {},
          ),
        ),
      );

      expect(find.byKey(const Key('secao_croquis_salvos_home')), findsNothing);
      expect(
        find.byKey(const Key('btn_home_ver_todos_croquis_salvos')),
        findsNothing,
      );
    });

    testWidgets('renderiza cabeçalho com contagem, lista horizontal de croquis salvos e aciona callbacks', (tester) async {
      String? idAberto;
      var clicouVerTodos = false;

      const itens = [
        CardCroquiViewModel(
          id: 'serra_cipo',
          titulo: 'Serra do Cipó',
          localizacao: 'Santana do Riacho, MG',
          textoEstatisticas: '8 setores • 120 escaladas',
          caminhoMiniatura: '',
          salvoOffline: true,
        ),
        CardCroquiViewModel(
          id: 'pedra_bau',
          titulo: 'Pedra do Baú',
          localizacao: '',
          textoEstatisticas: '4 setores • 45 escaladas',
          caminhoMiniatura: '',
          salvoOffline: true,
        ),
      ];

      await tester.pumpWidget(
        envolver(
          SecaoCroquisSalvosHome(
            croquisSalvos: itens,
            aoAbrirCroqui: (id) => idAberto = id,
            aoVerTodos: () => clicouVerTodos = true,
          ),
        ),
      );

      expect(find.byKey(const Key('secao_croquis_salvos_home')), findsOneWidget);
      expect(find.text('SALVOS OFFLINE (2)'), findsOneWidget);
      expect(find.text('SERRA DO CIPÓ'), findsOneWidget);
      expect(find.text('Santana do Riacho, MG'), findsOneWidget);

      await tester.tap(
        find.byKey(const Key('card_home_croqui_salvo_serra_cipo')),
      );
      await tester.pump();
      expect(idAberto, equals('serra_cipo'));

      await tester.tap(
        find.byKey(const Key('card_home_croqui_salvo_pedra_bau')),
      );
      await tester.pump();
      expect(idAberto, equals('pedra_bau'));

      await tester.tap(
        find.byKey(const Key('btn_home_ver_todos_croquis_salvos')),
      );
      await tester.pump();
      expect(clicouVerTodos, isTrue);
    });
  });
}
