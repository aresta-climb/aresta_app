// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/utils/filtro_grau_escalada.dart';
import 'package:frontend/widgets/filtros_indice/regua_grau_filtros_indice.dart';

void main() {
  testWidgets(
    'ReguaGrauFiltrosIndice cobre limites fora da régua, grau único, restauração total e paridade de modalidades',
    (tester) async {
      expect(
        obterCategoriasParaSlidersIndice(const ['Esportiva', 'Boulder']),
        equals(['Via', 'Boulder']),
      );

      var estado = const EstadoFiltrosUnificado(
        modalidadesAtivas: {'Boulder'},
        minGrauPorModalidade: {'Via': 99999},
        maxGrauPorModalidade: {'Via': 1},
      );
      final eventos = <String>[];

      late StateSetter atualizarTela;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: StatefulBuilder(
            builder: (context, setState) {
              atualizarTela = setState;
              return Scaffold(
                body: ReguaGrauFiltrosIndice(
                  categoria: 'Via',
                  isModoSetores: true,
                  temAmbasCategorias: true,
                  estadoUnificado: estado,
                  modalidadesDisponiveis: const ['Esportiva', 'Boulder'],
                  faixaDisponivel: const FaixaGrauDisponivel(
                    minValor: 400,
                    maxValor: 820,
                  ),
                  aoRegistrarTelemetria: (acao, {detalhe}) =>
                      eventos.add('$acao:$detalhe'),
                  aoAtualizarGrau: ({
                    modalidadesAtivas,
                    clearModalidadesAtivas = false,
                    minGrauPorModalidade,
                    maxGrauPorModalidade,
                  }) {
                    setState(() {
                      estado = estado.copyWith(
                        modalidadesAtivas: clearModalidadesAtivas
                            ? const {}
                            : modalidadesAtivas,
                        clearModalidadesAtivas: clearModalidadesAtivas,
                        minGrauPorModalidade: minGrauPorModalidade,
                        maxGrauPorModalidade: maxGrauPorModalidade,
                      );
                    });
                  },
                ),
              );
            },
          ),
        ),
      );

      // Grau único (startIdx == endIdx)
      RangeSlider slider() =>
          tester.widget<RangeSlider>(find.byType(RangeSlider));
      final maxDiv = slider().divisions!.toDouble();
      slider().onChanged!(const RangeValues(2, 2));
      slider().onChangeEnd!(const RangeValues(2, 2));
      await tester.pump();
      expect(estado.minGrauPorModalidade['Via'], isNotNull);

      // Apenas limite mínimo (s > 0, e == maxIndex) e reativação que coincide com o padrão derivado
      atualizarTela(() {
        estado = const EstadoFiltrosUnificado(
          modalidadesAtivas: {'Boulder'},
          minGrauPorModalidade: {'Boulder': 200},
        );
      });
      await tester.pump();
      slider().onChanged!(RangeValues(1, maxDiv));
      slider().onChangeEnd!(RangeValues(1, maxDiv));
      await tester.pump();
      expect(estado.modalidadesAtivas, isEmpty);

      // Apenas limite máximo (s == 0, e < maxIndex)
      slider().onChanged!(RangeValues(0, maxDiv - 1));
      slider().onChangeEnd!(RangeValues(0, maxDiv - 1));
      await tester.pump();
      expect(estado.minGrauPorModalidade.containsKey('Via'), isFalse);
      expect(estado.maxGrauPorModalidade.containsKey('Via'), isTrue);

      // Retorno ao intervalo completo (s == 0, e == maxIndex)
      slider().onChanged!(RangeValues(0, maxDiv));
      slider().onChangeEnd!(RangeValues(0, maxDiv));
      await tester.pump();
      expect(estado.maxGrauPorModalidade.containsKey('Via'), isFalse);
      expect(eventos, isNotEmpty);
    },
  );
}
