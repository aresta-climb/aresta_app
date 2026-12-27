// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/utils/filtro_grau_escalada.dart';
import 'package:frontend/widgets/filtros_indice/seletores_modal_filtros_indice.dart';

void main() {
  testWidgets(
    'SeletorModalidadesAtivasIndice, SeletorLocalizacaoIndice e SeletorConquistadoresIndice adicionam e removem filtros',
    (tester) async {
      var estado = const EstadoFiltrosUnificado();

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: StatefulBuilder(
            builder: (context, setState) {
              return Scaffold(
                body: SingleChildScrollView(
                  child: Column(
                    children: [
                      SeletorModalidadesAtivasIndice(
                        estadoUnificado: estado,
                        modalidadesDisponiveis: const ['Esportiva', 'Boulder'],
                        aoRegistrarTelemetria: (_, {detalhe}) {},
                        aoAtualizarModalidades: ({
                          modalidadesAtivas,
                          clearModalidadesAtivas = false,
                          minGrauPorModalidade,
                          maxGrauPorModalidade,
                        }) {
                          setState(() {
                            estado = estado.copyWith(
                              modalidadesAtivas: modalidadesAtivas,
                              clearModalidadesAtivas: clearModalidadesAtivas,
                              minGrauPorModalidade: minGrauPorModalidade,
                              maxGrauPorModalidade: maxGrauPorModalidade,
                            );
                          });
                        },
                      ),
                      SeletorLocalizacaoIndice(
                        estadoUnificado: estado,
                        setoresDisponiveis: const ['Farofa'],
                        gruposDisponiveis: const ['Norte'],
                        aoRegistrarTelemetria: (_, {detalhe}) {},
                        aoAtualizarLocalizacao: ({setores, grupos}) {
                          setState(() {
                            estado = estado.copyWith(
                              setores: setores,
                              grupos: grupos,
                            );
                          });
                        },
                      ),
                      SeletorConquistadoresIndice(
                        estadoUnificado: estado,
                        conquistadoresDisponiveis: const ['Ana'],
                        aoRegistrarTelemetria: (_, {detalhe}) {},
                        aoAtualizarConquistadores: (novos) {
                          setState(() {
                            estado = estado.copyWith(conquistadores: novos);
                          });
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      );

      await tester.tap(find.byType(FilterChip).first);
      await tester.pump();
      expect(estado.modalidadesAtivas, equals({'Boulder'}));

      final dropdowns = find.byType(DropdownButton<String>);
      await tester.tap(dropdowns.first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Farofa').last);
      await tester.pumpAndSettle();
      expect(estado.setores, contains('Farofa'));

      // Seleciona também o grupo 'Norte' (atingindo o estado "todos adicionados") e remove o chip de grupo
      await tester.tap(dropdowns.first);
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Norte').last);
      await tester.pumpAndSettle();
      expect(estado.grupos, contains('Norte'));

      await tester.tap(find.byIcon(Icons.close).first);
      await tester.pumpAndSettle();
      expect(estado.grupos, isEmpty);

      await tester.tap(dropdowns.last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ana').last);
      await tester.pumpAndSettle();
      expect(estado.conquistadores, contains('Ana'));

      // Estado vazio sem grupos nem setores disponíveis (com gruposDisponiveis não vazio mas já filtrados/ausentes)
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: Scaffold(
            body: SeletorLocalizacaoIndice(
              estadoUnificado: const EstadoFiltrosUnificado(),
              setoresDisponiveis: const [],
              gruposDisponiveis: const [],
              aoRegistrarTelemetria: (_, {detalhe}) {},
              aoAtualizarLocalizacao: ({setores, grupos}) {},
            ),
          ),
        ),
      );
      await tester.pump();
    },
  );
}
