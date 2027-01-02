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

  testWidgets(
    'contarFiltrosAtivosIndice e construirListaChipsFiltrosIndice respeitam estado vazio, filtro por categoria da aba, fallback Esportiva e fronteiras de grau',
    (tester) async {
      // 1. Estado totalmente padrão -> 0 filtros ativos tanto em setores quanto em aba específica
      const vazio = EstadoFiltrosUnificado();
      expect(
        contarFiltrosAtivosIndice(
          estadoUnificado: vazio,
          isModoSetores: true,
          abaEfetiva: 'Setores',
          modalidadesDisponiveis: const ['Esportiva', 'Boulder'],
        ),
        equals(0),
      );
      expect(
        contarFiltrosAtivosIndice(
          estadoUnificado: vazio,
          isModoSetores: false,
          abaEfetiva: 'Boulder',
          modalidadesDisponiveis: const ['Esportiva', 'Boulder'],
        ),
        equals(0),
      );

      // 2. Em aba específica (Boulder), grau de Via não conta nem renderiza chip; apenas grau de Boulder conta
      const somenteGrauVia = EstadoFiltrosUnificado(
        modalidadesAtivas: {'Esportiva'},
        minGrauPorModalidade: {'Via': 400},
      );
      expect(
        contarFiltrosAtivosIndice(
          estadoUnificado: somenteGrauVia,
          isModoSetores: false,
          abaEfetiva: 'Boulder',
          modalidadesDisponiveis: const ['Esportiva', 'Boulder'],
        ),
        equals(0),
      );

      const somenteMaxBoulder = EstadoFiltrosUnificado(
        maxGrauPorModalidade: {'Boulder': 500},
      );
      expect(
        contarFiltrosAtivosIndice(
          estadoUnificado: somenteMaxBoulder,
          isModoSetores: false,
          abaEfetiva: 'Boulder',
          modalidadesDisponiveis: const ['Esportiva', 'Boulder'],
        ),
        equals(1),
      );

      const somenteMinBoulder = EstadoFiltrosUnificado(
        minGrauPorModalidade: {'Boulder': 200},
      );
      expect(
        contarFiltrosAtivosIndice(
          estadoUnificado: somenteMinBoulder,
          isModoSetores: false,
          abaEfetiva: 'Boulder',
          modalidadesDisponiveis: const ['Esportiva', 'Boulder'],
        ),
        equals(1),
      );

      // 3. Construção de chips em modo aba Boulder filtra apenas a categoria Boulder e omite modalidades
      final opcoesBoulder = OpcoesGrau.opcoesParaModalidade('Boulder');
      final grauMinExato = opcoesBoulder[2];
      final grauMaxExato = opcoesBoulder[4];
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: Builder(
            builder: (context) {
              final chips = construirListaChipsFiltrosIndice(
                context: context,
                estadoUnificado: EstadoFiltrosUnificado(
                  modalidadesAtivas: const {'Esportiva'},
                  minGrauPorModalidade: {
                    'Via': 400,
                    'Boulder': grauMinExato.valor,
                  },
                  maxGrauPorModalidade: {
                    'Via': 700,
                    'Boulder': grauMaxExato.valor,
                  },
                ),
                isModoSetores: false,
                abaEfetiva: 'Boulder',
                modalidadesDisponiveis: const ['Esportiva', 'Boulder'],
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
                }) {},
              );
              return Scaffold(body: Wrap(children: chips));
            },
          ),
        ),
      );
      expect(find.byType(Chip), findsOneWidget);
      expect(find.textContaining(grauMinExato.rotulo), findsOneWidget);
      expect(find.textContaining(grauMaxExato.rotulo), findsOneWidget);
      expect(find.text('Esportiva'), findsNothing);

      // 4. Fallback legado 'Esportiva' para faixa de Via, modo setores sem modalidades ativas e minVal acima do topo
      final opcoesVia = OpcoesGrau.opcoesParaModalidade('Via');
      final viaMin = opcoesVia[3];
      final viaMax = opcoesVia[5];
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: Builder(
            builder: (context) {
              final chips = construirListaChipsFiltrosIndice(
                context: context,
                estadoUnificado: EstadoFiltrosUnificado(
                  minGrauPorModalidade: {
                    'Esportiva': viaMin.valor,
                    'Boulder': 999999,
                  },
                  maxGrauPorModalidade: {'Esportiva': viaMax.valor},
                ),
                isModoSetores: true,
                abaEfetiva: 'Setores',
                modalidadesDisponiveis: const ['Esportiva', 'Boulder'],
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
                }) {},
              );
              return Scaffold(body: Wrap(children: chips));
            },
          ),
        ),
      );
      expect(find.byType(Chip), findsNWidgets(2));
      expect(find.textContaining(viaMin.rotulo), findsOneWidget);
      expect(find.textContaining(viaMax.rotulo), findsOneWidget);
      expect(find.textContaining(opcoesBoulder.first.rotulo), findsOneWidget);
    },
  );
}
