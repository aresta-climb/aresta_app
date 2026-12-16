// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/modelos_clima_pico.dart';
import 'package:frontend/services/clima/projetor_historico_chuva_pico.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/view/view_models/historico_chuva_pico_view_model.dart';
import 'package:frontend/widgets/clima/selo_umidade_pico.dart';

void main() {
  Widget envolver(Widget filho) {
    return MaterialApp(
      theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
      home: Scaffold(body: Center(child: filho)),
    );
  }

  test(
    'PaletaUmidadePico define cores e ícones distintos para os estados conservadores (Possivelmente úmido e Seco)',
    () {
      final coresDestaque = {
        for (final nivel in NivelUmidadePico.values)
          PaletaUmidadePico.corDestaque(nivel),
      };
      final coresFundo = {
        for (final nivel in NivelUmidadePico.values)
          PaletaUmidadePico.corFundo(nivel),
      };
      final coresBorda = {
        for (final nivel in NivelUmidadePico.values)
          PaletaUmidadePico.corBorda(nivel),
      };
      final coresTexto = {
        for (final nivel in NivelUmidadePico.values)
          PaletaUmidadePico.corTexto(nivel),
      };
      final icones = {
        for (final nivel in NivelUmidadePico.values)
          PaletaUmidadePico.icone(nivel),
      };

      expect(coresDestaque, hasLength(3));
      expect(coresFundo, hasLength(3));
      expect(coresBorda, hasLength(3));
      expect(coresTexto, hasLength(3));
      expect(icones, hasLength(3));
      expect(PaletaUmidadePico.corPontoArestaPadrao, const Color(0xFFE27D60));
    },
  );

  testWidgets(
    'TarjaUmidadePico e CartaoCondicaoHidricaPico formatam janela conservadora de 4 dias (hoje, 1 dia, N dias e sem data) e estado seco',
    (tester) async {
      await tester.pumpWidget(
        envolver(
          const TarjaUmidadePico(
            umidade: EstadoUmidadePico.seco(),
            exibirQuandoSeco: false,
          ),
        ),
      );
      expect(find.textContaining('Provavelmente seco'), findsNothing);

      await tester.pumpWidget(
        envolver(
          const TarjaUmidadePico(
            umidade: EstadoUmidadePico.seco(),
            exibirQuandoSeco: true,
          ),
        ),
      );
      expect(
        find.text('Provavelmente seco · Sem chuva próxima (4 dias)'),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.wb_sunny_rounded), findsOneWidget);

      await tester.pumpWidget(
        envolver(
          TarjaUmidadePico(
            umidade: EstadoUmidadePico(
              nivel: NivelUmidadePico.possivelmenteUmido,
              diasParaSecar: 4,
              diasDesdeChuva: 0,
              dataUltimaChuva: DateTime.utc(2026, 11, 25),
              milimetrosEvento: 6.0,
            ),
          ),
        ),
      );
      expect(
        find.text('Possivelmente úmido (4 dias) - chuva próxima hoje (25/11)'),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.water_drop_rounded), findsOneWidget);

      await tester.pumpWidget(
        envolver(
          TarjaUmidadePico(
            umidade: EstadoUmidadePico(
              nivel: NivelUmidadePico.possivelmenteUmido,
              diasParaSecar: 3,
              diasDesdeChuva: 1,
              dataUltimaChuva: DateTime.utc(2026, 11, 24),
              milimetrosEvento: 4.0,
            ),
          ),
        ),
      );
      expect(
        find.text(
          'Possivelmente úmido (3 dias) - chuva próxima há 1 dia (24/11)',
        ),
        findsOneWidget,
      );

      await tester.pumpWidget(
        envolver(
          CartaoCondicaoHidricaPico(
            umidade: EstadoUmidadePico(
              nivel: NivelUmidadePico.possivelmenteUmido,
              diasParaSecar: 1,
              diasDesdeChuva: 3,
              dataUltimaChuva: DateTime.utc(2026, 11, 22),
              milimetrosEvento: 2.0,
            ),
          ),
        ),
      );
      expect(
        find.text(
          'Possivelmente úmido (1 dia) - chuva próxima há 3 dias (22/11)',
        ),
        findsOneWidget,
      );
      expect(find.text('1d / 4d'), findsOneWidget);
      expect(
        find.byKey(const Key('barra_janela_secagem_pico')),
        findsOneWidget,
      );
      expect(find.textContaining('Janela conservadora de 4 dias'), findsOneWidget);

      await tester.pumpWidget(
        envolver(
          const CartaoCondicaoHidricaPico(
            umidade: EstadoUmidadePico.seco(),
          ),
        ),
      );
      expect(
        find.text('Provavelmente seco · Sem chuva próxima (4 dias)'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('barra_janela_secagem_pico')), findsNothing);
      expect(
        find.textContaining('Baseado em pluviômetro e radar'),
        findsOneWidget,
      );

      // Estado Sem medição na TarjaUmidadePico (oculto por padrão e visível com exibirQuandoSeco) e no CartaoCondicaoHidricaPico com gráfico integrado
      await tester.pumpWidget(
        envolver(
          const TarjaUmidadePico(
            umidade: EstadoUmidadePico.semMedicao(),
            exibirQuandoSeco: false,
          ),
        ),
      );
      expect(find.text('Sem medição'), findsNothing);

      await tester.pumpWidget(
        envolver(
          const TarjaUmidadePico(
            umidade: EstadoUmidadePico.semMedicao(),
            exibirQuandoSeco: true,
          ),
        ),
      );
      expect(find.text('Sem medição'), findsOneWidget);
      expect(find.byIcon(Icons.help_outline_rounded), findsOneWidget);

      final historicoVm = HistoricoChuvaPicoViewModel.deResumo(
        ProjetorHistoricoChuvaPico.projetar(
          registros: [
            RegistroHistoricoChuvaPico(
              picoId: 'cipo',
              data: DateTime.utc(2026, 12, 15),
              status: StatusMedicaoChuva.medido,
              milimetros: 8.5,
              estacaoNome: 'Santana',
              distanciaKm: 6.0,
            ),
          ],
          hoje: DateTime(2026, 12, 16, 10),
        ),
      );
      await tester.pumpWidget(
        envolver(
          CartaoCondicaoHidricaPico(
            umidade: const EstadoUmidadePico.semMedicao(),
            historicoChuva: historicoVm,
          ),
        ),
      );
      expect(find.text('Sem medição'), findsOneWidget);
      expect(
        find.textContaining('Nenhum pluviômetro ou radar mediu chuva'),
        findsOneWidget,
      );
      expect(
        find.text('Chuva medida nos últimos 14 dias'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('barra_chuva_dia_13')), findsOneWidget);

      await tester.pumpWidget(
        envolver(
          const TarjaUmidadePico(
            umidade: EstadoUmidadePico(
              nivel: NivelUmidadePico.possivelmenteUmido,
              diasParaSecar: 2,
            ),
          ),
        ),
      );
      expect(find.text('Possivelmente úmido (2 dias)'), findsOneWidget);
    },
  );
}
