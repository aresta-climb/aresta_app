// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/widgets/configuracoes/dialogo_conexao_editor.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../fakes/telemetria_service_fake.dart';
import '../../fakes/path_provider_platform_fake.dart';
void main() {
  late Directory dirTemp;
  late DatasetRepository repo;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    TelemetryService.instance = TelemetriaServiceFake();
    dirTemp = await Directory.systemTemp.createTemp('dialogo_editor_test_');
    PathProviderPlatform.instance = PathProviderPlatformFake(dirTemp.path);
    repo = DatasetRepository(editorDeCroqui: EditorDeCroqui());
  });

  tearDown(() async {
    await repo.repositorioCatalogo.fechar();
    TelemetryService.resetForTesting();
    if (await dirTemp.exists()) {
      await dirTemp.delete(recursive: true);
    }
  });

  testWidgets(
    'mostrarDialogConexao normaliza URLs, exibe DialogoConexaoEditor, permite cancelar e aciona scanner QR injetado',
    (tester) async {
      expect(normalizeEditorUrl('192.168.0.5:8156'), 'http://192.168.0.5:8156');
      expect(normalizeEditorUrl('previa.arestaclimb.com/abc'), 'https://previa.arestaclimb.com/abc');

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => mostrarDialogConexao(
                  context,
                  repo,
                  titulo: 'Conectar Teste',
                  construtorScannerQr: (ctx) => Scaffold(
                    body: ElevatedButton(
                      onPressed: () => Navigator.of(ctx).pop(''),
                      child: const Text('Fechar QR'),
                    ),
                  ),
                ),
                child: const Text('Abrir Diálogo'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir Diálogo'));
      await tester.pumpAndSettle();

      expect(find.text('Conectar Teste'), findsOneWidget);

      // Digita URL, valida foco e toca no cabeçalho para desfocar via onTapOutside sem perder o texto
      await tester.enterText(
        find.byType(TextField),
        'https://previa.arestaclimb.com/sessao',
      );
      await tester.pump();
      final editable = tester.widget<EditableText>(find.byType(EditableText));
      expect(editable.focusNode.hasFocus, isTrue);
      await tester.tap(find.text('Conectar Teste'));
      await tester.pump();
      expect(editable.focusNode.hasFocus, isFalse);
      expect(
        editable.controller.text,
        'https://previa.arestaclimb.com/sessao',
      );

      await tester.tap(find.byIcon(Icons.qr_code_scanner));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Fechar QR'));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(TextButton));
      await tester.pumpAndSettle();
      expect(find.text('Conectar Teste'), findsNothing);
    },
  );

  testWidgets(
    'renderiza link de ajuda sem overflow horizontal em tela estreita (384x832)',
    (tester) async {
      tester.view.physicalSize = const Size(384, 832);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => mostrarDialogConexao(context, repo),
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      final dialogoRect = tester.getRect(find.byType(AlertDialog));
      final textoAjudaRect = tester.getRect(
        find.textContaining('Editor Desktop'),
      );
      expect(textoAjudaRect.right, lessThanOrEqualTo(dialogoRect.right));
      expect(textoAjudaRect.left, greaterThanOrEqualTo(dialogoRect.left));
    },
  );
}
