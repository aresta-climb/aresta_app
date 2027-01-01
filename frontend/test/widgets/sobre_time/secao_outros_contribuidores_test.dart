// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/modelos_contribuicoes_time.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/widgets/sobre_time/secao_outros_contribuidores.dart';

MembroContribuidor _outro(
  String id,
  String nome,
  List<AreaContribuicao> areas,
) =>
    MembroContribuidor(
      id: id,
      nome: nome,
      foto: 'assets/team/$id.webp',
      linkedin: '',
      github: '',
      areas: areas,
      inicioProjeto: (
        data: DateTime.utc(2026, 3, 1),
        precisao: PrecisaoDataContribuicao.mesAproximado,
      ),
      fimProjeto: (
        data: DateTime.utc(2026, 11, 1),
        precisao: PrecisaoDataContribuicao.mesAproximado,
      ),
    );

void main() {
  testWidgets(
    'renderiza seção discreta Outros Contribuidores sem fotos no mesmo peso dos mantenedores e aciona callback ao tocar',
    (tester) async {
      final tocados = <String>[];

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: const [AppColors.dark]),
          home: Scaffold(
            body: SecaoOutrosContribuidores(
              membros: [
                _outro('evandro', 'Evandro Jaconi', const [
                  AreaContribuicao.marketing,
                  AreaContribuicao.growth,
                ]),
                _outro('lorena', 'Lorena Carla', const [
                  AreaContribuicao.design,
                ]),
              ],
              aoTocarMembro: tocados.add,
            ),
          ),
        ),
      );

      expect(find.text('OUTROS CONTRIBUIDORES'), findsOneWidget);
      expect(find.text('Evandro Jaconi'), findsOneWidget);
      expect(find.text('Marketing • Growth'), findsOneWidget);
      expect(find.text('Lorena Carla'), findsOneWidget);
      expect(find.text('Design'), findsOneWidget);
      expect(find.byType(CircleAvatar), findsNothing);

      await tester.tap(find.byKey(const Key('avatar_contribuidor_lorena')));
      await tester.pump();
      expect(tocados, ['lorena']);
    },
  );

  testWidgets('oculta seção quando não há outros contribuidores', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: const [AppColors.dark]),
        home: Scaffold(
          body: SecaoOutrosContribuidores(
            membros: const [],
            aoTocarMembro: (_) {},
          ),
        ),
      ),
    );

    expect(find.text('OUTROS CONTRIBUIDORES'), findsNothing);
  });
}
