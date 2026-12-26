// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/i18n/generated/strings.g.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/widgets/configuracoes/cartao_modo_editor_configuracoes.dart';
import 'package:frontend/widgets/verificador_versao_app.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';
import '../../fakes/telemetria_service_fake.dart';

class _PathProviderTemp extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  final String path;
  _PathProviderTemp(this.path);

  @override
  Future<String?> getApplicationDocumentsPath() async => path;
  @override
  Future<String?> getApplicationSupportPath() async => path;
  @override
  Future<String?> getTemporaryPath() async => path;
}

class _UrlLauncherCartaoFake extends Fake
    with MockPlatformInterfaceMixin
    implements UrlLauncherPlatform {
  final List<String> abertas = [];
  @override
  Future<bool> canLaunch(String url) async => true;
  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    abertas.add(url);
    return true;
  }
}

void main() {
  late Directory dirTemp;
  late EditorDeCroqui editor;
  late DatasetRepository repo;
  late _UrlLauncherCartaoFake launcher;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    TelemetryService.instance = TelemetriaServiceFake();
    launcher = _UrlLauncherCartaoFake();
    UrlLauncherPlatform.instance = launcher;
    dirTemp = await Directory.systemTemp.createTemp('cartao_editor_test_');
    PathProviderPlatform.instance = _PathProviderTemp(dirTemp.path);
    editor = EditorDeCroqui();
    repo = DatasetRepository(editorDeCroqui: editor);
  });

  tearDown(() async {
    await repo.repositorioCatalogo.fechar();
    TelemetryService.resetForTesting();
    if (await dirTemp.exists()) {
      try {
        await dirTemp.delete(recursive: true);
      } catch (_) {}
    }
  });

  testWidgets(
    'buildEditorCard abre link de ajuda, diálogo de conexão, desconexão e limpeza confirmada de dados experimentais',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: Scaffold(
            body: SingleChildScrollView(
              child: Builder(
                builder: (context) =>
                    buildEditorCard(context: context, datasetRepo: repo),
              ),
            ),
          ),
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();

      expect(find.byIcon(Icons.verified), findsOneWidget);

      // 1. Link "Como fazer? Saiba mais"
      await tester.tap(find.byIcon(Icons.help_outline_rounded));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump();
      expect(launcher.abertas, contains('https://arestaclimb.com/editor'));

      // 2. Modo oficial: abre diálogo de conexão e cancela
      await tester.tap(find.text(t.configuracoes.conectarEditorPreviaBtn));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.byType(AlertDialog), findsOneWidget);
      Navigator.of(tester.element(find.byType(AlertDialog))).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      // 3. Modo experimental: tela de bloqueio e desconexão com SnackBar
      editor.editorUrl.value = 'http://127.0.0.1:9';
      editor.isExperimentalMode.value = true;
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 60)),
      );
      await tester.pump();

      await tester.ensureVisible(find.byIcon(Icons.system_update_rounded));
      await tester.tap(find.byIcon(Icons.system_update_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(AppVersionHardBlockScreen), findsOneWidget);
      Navigator.of(
        tester.element(find.byType(AppVersionHardBlockScreen)),
      ).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      await tester.ensureVisible(
        find.text(t.configuracoes.voltarModoOficialBtn),
      );
      await tester.tap(find.text(t.configuracoes.voltarModoOficialBtn));
      for (var i = 0;
          i < 30 &&
              find
                  .text(t.configuracoes.voltandoOficialToast)
                  .evaluate()
                  .isEmpty;
          i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)),
        );
        await tester.pump();
      }
      expect(editor.isExperimentalMode.value, isFalse);
      expect(find.text(t.configuracoes.voltandoOficialToast), findsOneWidget);
      ScaffoldMessenger.of(
        tester.element(find.byType(Scaffold)),
      ).clearSnackBars();
      await tester.pump();

      // 4. Em modo experimental, confirma limpeza definitiva dos dados experimentais locais
      await tester.runAsync(() async {
        await Directory('${dirTemp.path}/editor/experimental').create(
          recursive: true,
        );
        await File(
          '${dirTemp.path}/editor/experimental/indice.binarypb',
        ).writeAsBytes(const [1, 2]);
      });
      editor.isExperimentalMode.value = true;
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 60)),
      );
      await tester.pump();

      await tester.ensureVisible(find.byIcon(Icons.delete_forever));
      await tester.tap(find.byIcon(Icons.delete_forever));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(find.byType(TextButton).first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      await tester.tap(find.byIcon(Icons.delete_forever));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      await tester.tap(find.byType(TextButton).last);
      for (var i = 0;
          i < 30 &&
              find
                  .text(t.configuracoes.ambienteExpLimpoToast)
                  .evaluate()
                  .isEmpty;
          i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)),
        );
        await tester.pump();
      }
      expect(find.text(t.configuracoes.ambienteExpLimpoToast), findsOneWidget);

      await tester.runAsync(() => editor.nukeExperimentalData());
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 5));
    },
  );
}
