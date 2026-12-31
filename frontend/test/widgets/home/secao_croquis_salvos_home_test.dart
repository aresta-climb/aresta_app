// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/i18n/generated/strings.g.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/view/view_models/card_croqui_view_model.dart';
import 'package:frontend/view/view_models/home_view_model.dart';
import 'package:frontend/widgets/home/secao_croquis_salvos_home.dart';

void main() {
  Widget envolver(Widget filho) {
    return TranslationProvider(
      child: MaterialApp(
        theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
        home: Scaffold(body: filho),
      ),
    );
  }

  group('SecaoCroquisSalvosHome', () {
    testWidgets('omite completamente a seção quando a lista de croquis salvos está vazia', (tester) async {
      await tester.pumpWidget(
        envolver(
          SecaoCroquisSalvosHome(
            croquisSalvos: const [],
            aoAbrirCroqui: (_) {},
            aoVerTodos: () {},
          ),
        ),
      );

      expect(find.byKey(const Key('secao_croquis_salvos_home')), findsNothing);
      expect(
        find.byKey(const Key('btn_home_ver_todos_croquis_salvos')),
        findsNothing,
      );
    });

    testWidgets('renderiza cabeçalho com contagem, lista horizontal de croquis salvos e aciona callbacks', (tester) async {
      String? idAberto;
      var clicouVerTodos = false;

      const itens = [
        CardCroquiViewModel(
          id: 'serra_cipo',
          titulo: 'Serra do Cipó',
          localizacao: 'Br Mg Santana Do Riacho',
          textoEstatisticas: '8 setores • 120 escaladas',
          caminhoMiniatura: '',
          salvoOffline: true,
        ),
        CardCroquiViewModel(
          id: 'pedra_bau',
          titulo: 'Pedra do Baú',
          localizacao: 'São Bento do Sapucaí, SP',
          textoEstatisticas: '',
          caminhoMiniatura: '',
          salvoOffline: true,
        ),
      ];

      await tester.pumpWidget(
        envolver(
          SecaoCroquisSalvosHome(
            croquisSalvos: itens,
            aoAbrirCroqui: (id) => idAberto = id,
            aoVerTodos: () => clicouVerTodos = true,
          ),
        ),
      );

      expect(find.byKey(const Key('secao_croquis_salvos_home')), findsOneWidget);
      expect(find.text('SALVOS OFFLINE (2)'), findsOneWidget);
      expect(find.text('SERRA DO CIPÓ'), findsOneWidget);
      expect(find.text('8 setores • 120 escaladas'), findsOneWidget);
      expect(find.text('Br Mg Santana Do Riacho'), findsNothing);
      expect(find.text('São Bento do Sapucaí, SP'), findsOneWidget);

      await tester.tap(
        find.byKey(const Key('card_home_croqui_salvo_serra_cipo')),
      );
      await tester.pump();
      expect(idAberto, equals('serra_cipo'));

      await tester.tap(
        find.byKey(const Key('card_home_croqui_salvo_pedra_bau')),
      );
      await tester.pump();
      expect(idAberto, equals('pedra_bau'));

      await tester.tap(
        find.byKey(const Key('btn_home_ver_todos_croquis_salvos')),
      );
      await tester.pump();
      expect(clicouVerTodos, isTrue);
    });

    testWidgets(
      'virtualiza horizontalmente fixture sintética fixa de 120 croquis salvos via HomeViewModel sem instanciar cartões fora da viewport',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final datasetRepo = DatasetRepository(editorDeCroqui: EditorDeCroqui());
        final syncService = SyncService(datasetRepository: datasetRepo);
        final picosSinteticos = List<ResumoPico>.generate(120, (indice) {
          final pico = Pico()
            ..nome = 'Pico Escala $indice'
            ..cidade = 'Cidade $indice'
            ..estado = 'MG';
          final croqui = Croqui()
            ..id = 'croqui_escala_$indice'
            ..picos.add(pico);
          return ResumoPico(
            id: 'croqui_escala_$indice',
            nome: 'Pico Escala $indice',
            local: 'Cidade $indice, MG',
            isDownloaded: true,
            pico: pico,
            croqui: croqui,
          );
        });
        datasetRepo.activeDataset.value = ConjuntoDadosCroqui(
          picosDisponiveis: picosSinteticos,
          picosBaixados: picosSinteticos,
          croquisBaixados: picosSinteticos.map((r) => r.croqui!).toList(),
        );

        final homeVm = HomeViewModel(
          datasetRepo: datasetRepo,
          syncService: syncService,
        );
        addTearDown(homeVm.dispose);

        expect(homeVm.croquisSalvos.length, equals(120));
        final primeiroId = homeVm.croquisSalvos.first.id;
        final ultimoId = homeVm.croquisSalvos.last.id;

        await tester.pumpWidget(
          envolver(
            SecaoCroquisSalvosHome(
              croquisSalvos: homeVm.croquisSalvos,
              aoAbrirCroqui: (_) {},
              aoVerTodos: () {},
            ),
          ),
        );

        expect(find.text('SALVOS OFFLINE (120)'), findsOneWidget);
        expect(
          find.byKey(Key('card_home_croqui_salvo_$primeiroId')),
          findsOneWidget,
        );
        expect(
          find.byKey(Key('card_home_croqui_salvo_$ultimoId')),
          findsNothing,
        );

        // Em viewport 390px + cacheExtent padrão (250px) com cartões de 220px, apenas uma janela enxuta é construída
        final cartoesConstruidosInicialmente = tester
            .widgetList<InkWell>(
              find.descendant(
                of: find.byType(ListView),
                matching: find.byType(InkWell),
              ),
            )
            .length;
        expect(cartoesConstruidosInicialmente, lessThan(10));

        // Ao rolar até o final do carrossel, o último cartão é montado sob demanda e o primeiro é reciclado
        await tester.scrollUntilVisible(
          find.byKey(Key('card_home_croqui_salvo_$ultimoId')),
          1200,
          maxScrolls: 60,
          scrollable: find.descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          ),
        );
        await tester.pump();

        expect(
          find.byKey(Key('card_home_croqui_salvo_$ultimoId')),
          findsOneWidget,
        );
        expect(
          find.byKey(Key('card_home_croqui_salvo_$primeiroId')),
          findsNothing,
        );
      },
    );
  });
}
