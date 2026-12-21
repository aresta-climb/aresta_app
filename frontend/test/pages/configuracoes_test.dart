// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/pages/configuracoes.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/i18n/generated/strings.g.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/widgets/modal_beta_aberto.dart';
import 'package:frontend/view/view_models/configuracoes_view_model.dart';

class FakePathProviderPlatform extends Fake
    with MockPlatformInterfaceMixin
    implements PathProviderPlatform {
  final String tempPath;
  FakePathProviderPlatform(this.tempPath);

  @override
  Future<String?> getApplicationDocumentsPath() async {
    return tempPath;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late DatasetRepository mockRepo;
  late EditorDeCroqui mockEditor;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('settings_test_');
    SharedPreferences.setMockInitialValues({});
    PathProviderPlatform.instance = FakePathProviderPlatform(tempDir.path);

    mockEditor = EditorDeCroqui();
    mockRepo = DatasetRepository(editorDeCroqui: mockEditor);

    PackageInfo.setMockInitialValues(
      appName: 'Aresta Climb',
      packageName: 'com.aresta.app',
      version: '1.2.3',
      buildNumber: '42',
      buildSignature: 'buildSignature',
    );
  });

  tearDown(() async {
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  testWidgets('SettingsPage deve renderizar o título de configurações e alternar switch de Globo 3D e Clima Beta', (tester) async {
    final vm = SettingsViewModel(
      datasetRepo: mockRepo,
      editorDeCroqui: mockEditor,
    );
    addTearDown(vm.dispose);

    await tester.pumpWidget(MaterialApp(
      theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
      home: SettingsPage(viewModel: vm),
    ));
    expect(find.text('Configurações'), findsOneWidget);
    expect(vm.exploracaoClimaBetaAtiva, isFalse);

    final switchBeta = find.byKey(const Key('switch_exploracao_clima_beta'));
    await tester.ensureVisible(switchBeta);
    await tester.pumpAndSettle();
    await tester.tap(switchBeta);
    await tester.pumpAndSettle();
    expect(vm.exploracaoClimaBetaAtiva, isTrue);

    await tester.ensureVisible(switchBeta);
    await tester.pumpAndSettle();
    await tester.tap(switchBeta);
    await tester.pumpAndSettle();
    expect(vm.exploracaoClimaBetaAtiva, isFalse);
  });

  testWidgets('SettingsPage deve exibir a versão com (Beta Aberto) e abrir o modal ao tocar', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(
        extensions: const [AppColors.dark],
      ),
      home: SettingsPage(
        viewModel: SettingsViewModel(
          datasetRepo: mockRepo,
          editorDeCroqui: mockEditor,
        ),
      ),
    ));
    await tester.pumpAndSettle();

    final versaoFinder = find.text('Aresta Climb v1.2.3 (Beta Aberto)');
    await tester.scrollUntilVisible(versaoFinder, 150);
    await tester.pumpAndSettle();
    expect(versaoFinder, findsOneWidget);

    await tester.tap(versaoFinder);
    await tester.pumpAndSettle();

    expect(find.byType(ModalBetaAberto), findsOneWidget);
  });

  testWidgets(
    'SettingsPage inclui o recuo inferior do sistema (padding.bottom) no preenchimento inferior do ListView',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(
            extensions: const [AppColors.dark],
          ),
          builder: (context, child) {
            return MediaQuery(
              data: MediaQuery.of(context).copyWith(
                padding: const EdgeInsets.only(bottom: 48),
              ),
              child: child!,
            );
          },
          home: SettingsPage(
            viewModel: SettingsViewModel(
              datasetRepo: mockRepo,
              editorDeCroqui: mockEditor,
            ),
          ),
        ),
      );

      final listView = tester.widget<ListView>(find.byType(ListView));
      expect(
        listView.padding,
        equals(const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 64)),
      );
    },
  );

  testWidgets(
    'SettingsPage não exibe interruptor booleano manual de Perfil e Caderneta',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: const [AppColors.dark]),
          home: SettingsPage(
            viewModel: SettingsViewModel(
              datasetRepo: mockRepo,
              editorDeCroqui: mockEditor,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('PERFIL E CADERNETA'), findsNothing);
      expect(
        find.byKey(const Key('switch_interacoes_caderneta')),
        findsNothing,
      );
    },
  );

  testWidgets(
    'SettingsPage exibe CartaoPreferenciaIdioma e traduz a página inteira ao tocar nos chips de idioma',
    (tester) async {
      addTearDown(ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria);

      await tester.pumpWidget(
        TranslationProvider(
          child: MaterialApp(
            theme: ThemeData(extensions: const [AppColors.dark]),
            home: SettingsPage(
              viewModel: SettingsViewModel(
                datasetRepo: mockRepo,
                editorDeCroqui: mockEditor,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('cartao_preferencia_idioma')),
        findsOneWidget,
      );
      expect(find.text('Configurações'), findsOneWidget);

      await tester.tap(find.byKey(const Key('chip_config_idioma_es')));
      await tester.pumpAndSettle();
      expect(find.text('Ajustes'), findsOneWidget);

      await tester.tap(find.byKey(const Key('chip_config_idioma_nl')));
      await tester.pumpAndSettle();
      expect(find.text('Instellingen'), findsOneWidget);
    },
  );
}
