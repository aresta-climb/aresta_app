// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/view/view_models/home_view_model.dart';
import 'package:frontend/widgets/app_bar_home_aresta.dart';
import 'package:frontend/widgets/micro_badge_beta.dart';
import 'package:frontend/widgets/modal_beta_aberto.dart';
import '../fakes/telemetria_service_fake.dart';

void main() {
  setUpAll(() {
    TelemetryService.instance = TelemetriaServiceFake();
  });

  Widget criarAppTeste({
    required Widget child,
    bool usarScaffoldAppBar = false,
  }) {
    return MaterialApp(
      theme: ThemeData(
        extensions: const [AppColors.dark],
      ),
      home: usarScaffoldAppBar
          ? Scaffold(appBar: child as PreferredSizeWidget)
          : Scaffold(body: SafeArea(child: child)),
    );
  }

  testWidgets(
    'ArestaHomeAppBar renderiza marca, MicroBadgeBeta e sincronização sem botão redundante de perfil',
    (tester) async {
      await tester.pumpWidget(
        criarAppTeste(
          child: const ArestaHomeAppBar(),
        ),
      );
      await tester.pump();

      expect(find.text('ARESTA CLIMB'), findsOneWidget);
      expect(find.byType(MicroBadgeBeta), findsOneWidget);
      expect(find.byIcon(Icons.sync), findsOneWidget);
      expect(find.byKey(const Key('btn_home_perfil')), findsNothing);
      expect(find.byIcon(Icons.person_outline), findsNothing);
      expect(find.byIcon(Icons.settings), findsNothing);

      const appBar = ArestaHomeAppBar();
      expect(appBar.preferredSize.height, greaterThan(0));
    },
  );

  testWidgets(
    'ArestaHomeAppBar aciona callback customizado onSync ou delega para HomeViewModel',
    (tester) async {
      var sincronizado = false;

      await tester.pumpWidget(
        criarAppTeste(
          child: ArestaHomeAppBar(
            onSync: () => sincronizado = true,
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.byIcon(Icons.sync));
      await tester.pump();
      expect(sincronizado, isTrue);

      final repo = DatasetRepository(editorDeCroqui: EditorDeCroqui());
      final sync = SyncService(datasetRepository: repo);
      final vm = HomeViewModel(datasetRepo: repo, syncService: sync);
      addTearDown(vm.dispose);

      await tester.pumpWidget(
        criarAppTeste(
          child: ArestaHomeAppBar(viewModel: vm),
        ),
      );
      await tester.pump();
      await tester.tap(find.byIcon(Icons.sync));
      await tester.pump();
    },
  );

  testWidgets(
    'ArestaHomeAppBar abre ModalBetaAberto ao tocar na marca e funciona como PreferredSizeWidget',
    (tester) async {
      await tester.pumpWidget(
        criarAppTeste(
          child: const ArestaHomeAppBar(),
          usarScaffoldAppBar: true,
        ),
      );
      await tester.pump();

      expect(find.byType(ArestaHomeAppBar), findsOneWidget);
      await tester.tap(find.text('ARESTA CLIMB'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(ModalBetaAberto), findsOneWidget);
    },
  );
}
