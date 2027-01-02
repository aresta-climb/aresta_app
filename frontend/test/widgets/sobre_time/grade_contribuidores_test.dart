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
    );

void main() {
  testWidgets(
    'renderiza lista sóbria dos contribuidores ativos com foto compacta, nome completo e áreas, acionando callback ao tocar',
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
                  _membro('eduardo', 'Eduardo Utsch'),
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

      expect(find.text('Eduardo Utsch'), findsOneWidget);
      expect(find.text('Renato Utsch'), findsOneWidget);
      expect(find.bySemanticsLabel('Eduardo Utsch'), findsOneWidget);
      final raios = tester
          .widgetList<CircleAvatar>(find.byType(CircleAvatar))
          .map((a) => a.radius)
          .toSet();
      expect(raios, {22.0});

      await tester.tap(find.byKey(const Key('avatar_contribuidor_renato')));
      await tester.pumpAndSettle();
      expect(tocados, ['renato']);

      final textoRenato = tester.widget<Text>(find.text('Renato Utsch'));
      final textoEduardo = tester.widget<Text>(find.text('Eduardo Utsch'));
      expect(textoRenato.style?.color, AppColors.dark.dryMoss);
      expect(textoEduardo.style?.color, AppColors.dark.chalkWhite);
    },
  );

  testWidgets('não renderiza conteúdo quando lista de membros está vazia', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: const [AppColors.dark]),
        home: Scaffold(
          body: GradeContribuidores(
            membros: const [],
            aoTocarMembro: (_) {},
          ),
        ),
      ),
    );

    expect(find.byType(CircleAvatar), findsNothing);
  });
}
