// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/modelos_clima_pico.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/services/clima/projetor_historico_chuva_pico.dart';
import 'package:frontend/view/view_models/historico_chuva_pico_view_model.dart';
import 'package:frontend/widgets/clima/grafico_historico_chuva_pico.dart';

Widget _montar(HistoricoChuvaPicoViewModel vm) {
  return MaterialApp(
    home: Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: GraficoHistoricoChuvaPico(historico: vm),
      ),
    ),
  );
}

void main() {
  setUp(() {
    ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
  });

  group('GraficoHistoricoChuvaPico (Dumb UI)', () {
    final hoje = DateTime(2026, 12, 16, 12, 0);

    testWidgets(
      'renderiza 14 barras distinguindo dias medidos e dias hachurados sem medição, com estação e totais',
      (tester) async {
        final resumo = ProjetorHistoricoChuvaPico.projetar(
          registros: [
            RegistroHistoricoChuvaPico(
              picoId: 'cipo',
              data: DateTime.utc(2026, 12, 13),
              status: StatusMedicaoChuva.medido,
              milimetros: 0.0,
              estacaoNome: 'Santana do Riacho',
              distanciaKm: 6.4,
            ),
            RegistroHistoricoChuvaPico(
              picoId: 'cipo',
              data: DateTime.utc(2026, 12, 15),
              status: StatusMedicaoChuva.medido,
              milimetros: 14.2,
              estacaoNome: 'Santana do Riacho',
              distanciaKm: 6.4,
            ),
          ],
          chuva24h: const Chuva24hPico(
            status: StatusMedicaoChuva.medido,
            milimetros: 4.0,
          ),
          hoje: hoje,
          atualizadoEm: DateTime.utc(2026, 12, 16, 8, 0),
        );

        await tester.pumpWidget(
          _montar(HistoricoChuvaPicoViewModel.deResumo(resumo)),
        );

        expect(find.text('Chuva medida nos últimos 14 dias'), findsOneWidget);
        expect(find.text('14.2 mm em 2 de 14 dias medidos'), findsOneWidget);
        expect(find.text('Maior dia: 14.2 mm (15/12)'), findsOneWidget);
        expect(find.text('Últimas 24 h: 4.0 mm'), findsOneWidget);
        expect(
          find.text('Pluviômetro CEMADEN • Santana do Riacho • 6.4 km'),
          findsOneWidget,
        );
        expect(find.text('Histórico em formação desde 13/12'), findsOneWidget);
        expect(find.text('Dias hachurados: sem medição'), findsOneWidget);
        expect(find.text('Atualizado em 16/12'), findsOneWidget);
        expect(find.text('02/12'), findsOneWidget);
        expect(find.text('15/12'), findsOneWidget);

        // 12 dias sem medição + 2 dias medidos = 14 barras identificadas
        for (var i = 0; i < 14; i++) {
          expect(find.byKey(Key('barra_chuva_dia_$i')), findsOneWidget);
        }
        expect(find.byKey(const Key('barra_hachurada_chuva_0')), findsOneWidget);
        expect(find.byKey(const Key('barra_medida_chuva_13')), findsOneWidget);
      },
    );

    testWidgets(
      'substitui as barras pelo aviso explícito quando o pico não possui pluviômetro próximo',
      (tester) async {
        final resumo = ProjetorHistoricoChuvaPico.projetar(
          registros: [
            RegistroHistoricoChuvaPico(
              picoId: 'isolado',
              data: DateTime.utc(2026, 12, 15),
              status: StatusMedicaoChuva.semPluviometro,
            ),
          ],
          hoje: hoje,
        );

        await tester.pumpWidget(
          _montar(HistoricoChuvaPicoViewModel.deResumo(resumo)),
        );

        expect(
          find.text(
            'Sem pluviômetro próximo — histórico indisponível para este pico',
          ),
          findsOneWidget,
        );
        expect(find.byKey(const Key('barra_chuva_dia_0')), findsNothing);
      },
    );

    testWidgets(
      'exibe aviso de histórico ainda indisponível quando não há registros sincronizados',
      (tester) async {
        final resumo = ProjetorHistoricoChuvaPico.projetar(
          registros: const [],
          hoje: hoje,
        );

        await tester.pumpWidget(
          _montar(HistoricoChuvaPicoViewModel.deResumo(resumo)),
        );

        expect(
          find.text(
            'O histórico de chuva medida ainda não está disponível para este pico.',
          ),
          findsOneWidget,
        );
        expect(find.byKey(const Key('barra_chuva_dia_0')), findsNothing);
      },
    );
  });
}
