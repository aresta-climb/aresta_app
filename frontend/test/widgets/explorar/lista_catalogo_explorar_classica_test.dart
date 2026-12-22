// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/indice.pb.dart';
import 'package:frontend/services/dataset/modelos/metadados_indice.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/view/view_models/card_croqui_view_model.dart';
import 'package:frontend/view/view_models/explorar_view_model.dart';
import 'package:frontend/widgets/card_pico.dart';
import 'package:frontend/widgets/explorar/lista_catalogo_explorar_classica.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Directory dirTemp;
  late RepositorioCatalogo catalogo;
  late DatasetRepository repo;
  late SyncService sync;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    dirTemp = await Directory.systemTemp.createTemp('lista_classica_exp_test_');
    catalogo = RepositorioCatalogo(
      provedorCaminhoBanco: () async => '${dirTemp.path}/catalogo.db',
      fabricaBanco: databaseFactoryFfi,
    );
    repo = DatasetRepository(
      editorDeCroqui: EditorDeCroqui(),
      repositorioCatalogo: catalogo,
    );
    sync = SyncService(datasetRepository: repo);
    repo.activeDataset.value = ConjuntoDadosCroqui(
      metadadosDisponiveis: List<MetadadosIndice>.generate(
        8,
        (i) => MetadadosIndice(
          id: 'pico_$i',
          nome: 'Pico Classico $i',
          precomputados: i.isEven
              ? PrecomputadosResumoCroqui(totalEscaladas: 3, totalBoulders: 3)
              : PrecomputadosResumoCroqui(totalEscaladas: 3, totalEsportivas: 3),
        ),
      ),
      croquisBaixados: const [],
    );
  });

  tearDown(() async {
    await catalogo.fechar();
    if (dirTemp.existsSync()) {
      try {
        dirTemp.deleteSync(recursive: true);
      } catch (_) {}
    }
  });

  testWidgets(
    'ListaCatalogoExplorarClassica renderiza CragCards sem globo/umidade, filtra por modalidade/busca, dispara callbacks e rola ate o 7o pico',
    (tester) async {
      CardCroquiViewModel? aberto;
      CardCroquiViewModel? baixado;
      var abriuMapaGlobal = false;
      late ExplorarViewModel viewModel;
      late ExplorarViewModel vm2;

      await tester.runAsync(() async {
        viewModel = ExplorarViewModel(
          repositorioDataset: repo,
          servicoSincronizacao: sync,
        );
        await Future<void>.delayed(const Duration(milliseconds: 25));
      });
      addTearDown(viewModel.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: Scaffold(
            body: ListaCatalogoExplorarClassica(
              viewModel: viewModel,
              aoAbrirPico: (c) => aberto = c,
              aoBaixarPico: (c) => baixado = c,
              aoSincronizar: () {},
              aoAbrirMapaGlobal: () => abriuMapaGlobal = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('lista_catalogo_explorar_classica')),
        findsOneWidget,
      );
      expect(find.byType(CragCard), findsWidgets);
      expect(find.text('8 PICOS'), findsOneWidget);
      expect(
        find.byKey(const Key('botao_ver_no_mapa_classico')),
        findsOneWidget,
      );
      expect(find.text('VER NO MAPA'), findsOneWidget);

      await tester.tap(find.byKey(const Key('botao_ver_no_mapa_classico')));
      await tester.pumpAndSettle();
      expect(abriuMapaGlobal, isTrue);

      final gestoCancelado = await tester.startGesture(
        tester.getCenter(find.byKey(const Key('botao_ver_no_mapa_classico'))),
      );
      await tester.pump();
      await gestoCancelado.cancel();
      await tester.pumpAndSettle();

      // Rola automaticamente ate o 7o pico quando solicitado pela Home ("VER MAIS ->")
      viewModel.focarSetimoPicoProximo();
      await tester.pumpAndSettle();
      expect(find.text('PICO CLASSICO 6'), findsOneWidget);

      // Aciona download e abertura em um CragCard
      final primeiroCard = tester.widget<CragCard>(find.byType(CragCard).first);
      primeiroCard.onDownload();
      primeiroCard.onOpen?.call();
      expect(baixado, isNotNull);
      expect(aberto, isNotNull);

      // Filtra por pilula de modalidade rapida (Boulder -> apenas pares)
      final pilulaBoulder = find.byKey(
        const Key('pilula_classica_modalidade_boulder'),
      );
      await tester.ensureVisible(pilulaBoulder);
      await tester.pumpAndSettle();
      await tester.tap(pilulaBoulder);
      await tester.pumpAndSettle();
      expect(viewModel.picosCards.length, equals(4));

      // Estado vazio quando a busca nao encontra picos
      viewModel.alterarTermoBusca('inexistente_xyz');
      await tester.pumpAndSettle();
      expect(find.byType(CragCard), findsNothing);

      // didUpdateWidget ao trocar instancia de ExplorarViewModel + modal completo de filtros/ordenacao
      var trocouServing = false;
      await tester.runAsync(() async {
        vm2 = ExplorarViewModel(
          repositorioDataset: repo,
          servicoSincronizacao: sync,
        );
        await Future<void>.delayed(const Duration(milliseconds: 25));
      });
      addTearDown(vm2.dispose);
      vm2.focarSetimoPicoProximo();
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: Scaffold(
            body: ListaCatalogoExplorarClassica(
              viewModel: vm2,
              aoAbrirPico: (_) {},
              aoBaixarPico: (_) {},
              aoTrocarServing: () => trocouServing = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(CragCard), findsWidgets);

      await tester.tap(find.byTooltip('Trocar serving'));
      await tester.pumpAndSettle();
      expect(trocouServing, isTrue);

      // Abre modal unificado de Filtros e Ordenação na lista clássica, ativa Salvos Offline e remove chip ativo
      await tester.tap(find.byKey(const Key('botao_abrir_filtros_explorar')));
      await tester.pumpAndSettle();
      final chipOfflineModal = find.byKey(const Key('filtro_salvos_offline'));
      await tester.ensureVisible(chipOfflineModal);
      await tester.pumpAndSettle();
      await tester.tap(chipOfflineModal);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('botao_aplicar_filtros_explorar')));
      await tester.pumpAndSettle();
      expect(vm2.apenasSalvosOffline, isTrue);
      expect(find.byType(CragCard), findsNothing);

      await tester.tap(find.byKey(const Key('chip_ativo_offline')));
      await tester.pumpAndSettle();
      expect(vm2.apenasSalvosOffline, isFalse);
      expect(find.byType(CragCard), findsWidgets);
    },
  );

  testWidgets(
    'rolar a lista classica des-seleciona a caixa de busca mantendo o termo digitado',
    (tester) async {
      late ExplorarViewModel viewModel;
      await tester.runAsync(() async {
        viewModel = ExplorarViewModel(
          repositorioDataset: repo,
          servicoSincronizacao: sync,
        );
        await Future<void>.delayed(const Duration(milliseconds: 25));
      });
      addTearDown(viewModel.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: Scaffold(
            body: ListaCatalogoExplorarClassica(
              viewModel: viewModel,
              aoAbrirPico: (_) {},
              aoBaixarPico: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final campo = find.byType(TextField);
      await tester.tap(campo);
      await tester.pump();
      await tester.enterText(campo, 'Pico');
      await tester.pump();

      EditableText textoEditavel() =>
          tester.widget<EditableText>(find.byType(EditableText));
      expect(textoEditavel().focusNode.hasFocus, isTrue);

      final gesto = await tester.startGesture(
        tester.getCenter(
          find.byKey(const Key('scroll_vertical_lista_classica_explorar')),
        ),
      );
      await gesto.moveBy(const Offset(0, -40));
      await tester.pump();
      await gesto.moveBy(const Offset(0, -80));
      await tester.pump();

      // Mesmo antes de soltar o dedo, iniciar a rolagem ja deve desfocar a busca
      expect(textoEditavel().focusNode.hasFocus, isFalse);
      expect(viewModel.termoBusca, equals('Pico'));

      await gesto.up();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
    },
  );
}
