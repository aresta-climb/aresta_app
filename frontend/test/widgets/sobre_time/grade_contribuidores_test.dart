// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/modelos_contribuicoes_time.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/widgets/sobre_time/grade_contribuidores.dart';

MembroContribuidor _membro(String id, String nome) => MembroContribuidor(
      id: id,
      nome: nome,
      foto: 'assets/team/$id.webp',
      linkedin: '',
      github: '',
      areas: const [AreaContribuicao.codigo],
      inicioProjeto: (
        data: DateTime.utc(2026, 1, 1),
        precisao: PrecisaoDataContribuicao.mes,
      ),
      resumo: const {'pt': 'Resumo'},
    );

void main() {
  testWidgets(
    'anima entrada escalonada, flutuação sutil em fase alternada e onda de pulso ao tocar na foto',
    (tester) async {
      final tocados = <String>[];
      String? selecionado;
      final entrada = AnimationController(
        vsync: tester,
        duration: const Duration(milliseconds: 500),
      );
      final faseFlutuacao = ValueNotifier<double>(0.0);
      addTearDown(entrada.dispose);
      addTearDown(faseFlutuacao.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: const [AppColors.dark]),
          home: StatefulBuilder(
            builder: (context, setState) => Scaffold(
              body: GradeContribuidores(
                membros: [
                  _membro('lorena', 'Lorena Carla'),
                  _membro('renato', 'Renato Utsch'),
                ],
                membroSelecionadoId: selecionado,
                animacaoEntrada: entrada,
                faseFlutuacao: faseFlutuacao,
                aoTocarMembro: (id) {
                  tocados.add(id);
                  setState(() => selecionado = id);
                },
              ),
            ),
          ),
        ),
      );

      // No início da entrada escalonada (t = 0), avatares partem recolhidos e se revelam progressivamente
      entrada.forward();
      await tester.pump(const Duration(milliseconds: 180));
      await tester.pumpAndSettle();

      expect(find.text('Lorena'), findsOneWidget);
      expect(find.text('Renato'), findsOneWidget);
      expect(find.bySemanticsLabel('Lorena Carla'), findsOneWidget);
      final raios = tester
          .widgetList<CircleAvatar>(find.byType(CircleAvatar))
          .map((a) => a.radius)
          .toSet();
      expect(raios, {34.0});

      // Avança a fase de flutuação sutil sem reconstruir a árvore inteira
      final yAntes = tester
          .getCenter(find.byKey(const Key('avatar_contribuidor_lorena')))
          .dy;
      faseFlutuacao.value = 1.6;
      await tester.pump();
      final yDepois = tester
          .getCenter(find.byKey(const Key('avatar_contribuidor_lorena')))
          .dy;
      expect(yDepois, isNot(equals(yAntes)));

      // Exercita press/cancel e toque completo com onda expansiva (sonar)
      final gesto = await tester.startGesture(
        tester.getCenter(find.byKey(const Key('avatar_contribuidor_lorena'))),
      );
      await tester.pump(const Duration(milliseconds: 60));
      await gesto.cancel();
      await tester.pump(const Duration(milliseconds: 250));

      await tester.tap(find.byKey(const Key('avatar_contribuidor_renato')));
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pumpAndSettle();
      expect(tocados, ['renato']);
    },
  );
}
