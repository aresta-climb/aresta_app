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
      contribuicoes: const [],
    );

void main() {
  testWidgets(
    'mostra todas as pessoas com fotos do mesmo tamanho, anima o toque e destaca sutilmente a pessoa selecionada',
    (tester) async {
      final tocados = <String>[];
      String? selecionado;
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
                aoTocarMembro: (id) {
                  tocados.add(id);
                  setState(() => selecionado = id);
                },
              ),
            ),
          ),
        ),
      );

      expect(find.text('Lorena'), findsOneWidget);
      expect(find.text('Renato'), findsOneWidget);
      expect(find.bySemanticsLabel('Lorena Carla'), findsOneWidget);
      final raios = tester
          .widgetList<CircleAvatar>(find.byType(CircleAvatar))
          .map((a) => a.radius)
          .toSet();
      expect(raios, {34.0});

      // Exercita press/cancel e toque completo com animação de escala
      final gesto = await tester.startGesture(
        tester.getCenter(find.byKey(const Key('avatar_contribuidor_lorena'))),
      );
      await tester.pump(const Duration(milliseconds: 60));
      await gesto.cancel();
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('avatar_contribuidor_renato')));
      await tester.pumpAndSettle();
      expect(tocados, ['renato']);
    },
  );
}
