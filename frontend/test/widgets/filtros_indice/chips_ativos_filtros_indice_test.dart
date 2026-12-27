// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/utils/filtro_grau_escalada.dart';
import 'package:frontend/widgets/filtros_indice/chips_ativos_filtros_indice.dart';

void main() {
  testWidgets(
    'contarFiltrosAtivosIndice e construirListaChipsFiltrosIndice contabilizam, rotulam e removem chips ativos',
    (tester) async {
      expect(
        obterRotuloChipOrdenacaoIndice(
          const EstadoFiltrosUnificado(
            tipoOrdenacao: TipoOrdenacaoExploracao.padrao,
            direcaoCrescente: false,
          ),
        ),
        contains('▼'),
      );

      var estado = const EstadoFiltrosUnificado(
        modalidadesAtivas: {'Esportiva', 'Tradicional'},
        minGrauPorModalidade: {'Via': 400, 'Boulder': 200},
        maxGrauPorModalidade: {'Via': 400, 'Boulder': 500},
        setores: {'Farofa'},
        grupos: {'Norte'},
        conquistadores: {'Ana'},
        apenasClassicas: true,
        termoBusca: 'solar',
        tipoOrdenacao: TipoOrdenacaoExploracao.alfabetico,
        direcaoCrescente: false,
      );

      expect(
        contarFiltrosAtivosIndice(
          estadoUnificado: estado,
          isModoSetores: true,
          abaEfetiva: 'Setores',
          modalidadesDisponiveis: const [
            'Esportiva',
            'Tradicional',
            'Boulder',
          ],
        ),
        equals(9),
      );
      expect(obterRotuloChipOrdenacaoIndice(estado), equals('Z-A ▼'));

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: StatefulBuilder(
            builder: (context, setState) {
              final chips = construirListaChipsFiltrosIndice(
                context: context,
                estadoUnificado: estado,
                isModoSetores: true,
                abaEfetiva: 'Setores',
                modalidadesDisponiveis: const [
                  'Esportiva',
                  'Tradicional',
                  'Boulder',
                ],
                aoRegistrarOrdenacao: (_, _) {},
                aoRegistrarTelemetria: (_, {detalhe}) {},
                aoAtualizarFiltros: ({
                  modalidadesAtivas,
                  clearModalidadesAtivas = false,
                  minGrauPorModalidade,
                  maxGrauPorModalidade,
                  setores,
                  grupos,
                  conquistadores,
                  apenasClassicas,
                  tipoOrdenacao,
                  direcaoCrescente,
                }) {
                  setState(() {
                    estado = estado.copyWith(
                      modalidadesAtivas: modalidadesAtivas,
                      clearModalidadesAtivas: clearModalidadesAtivas,
                      minGrauPorModalidade: minGrauPorModalidade,
                      maxGrauPorModalidade: maxGrauPorModalidade,
                      setores: setores,
                      grupos: grupos,
                      conquistadores: conquistadores,
                      apenasClassicas: apenasClassicas,
                      tipoOrdenacao: tipoOrdenacao,
                      direcaoCrescente: direcaoCrescente,
                    );
                  });
                },
              );
              return Scaffold(body: Wrap(children: chips));
            },
          ),
        ),
      );

      expect(find.byType(Chip), findsNWidgets(9));
      while (find.byIcon(Icons.close).evaluate().isNotEmpty) {
        await tester.tap(find.byIcon(Icons.close).first);
        await tester.pump();
      }
      expect(find.byType(Chip), findsNothing);
    },
  );
}
