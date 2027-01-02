// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:feedback/feedback.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:frontend/main.dart';
import 'package:frontend/main.dart' as app_main;
import 'package:frontend/services/avaliacao_loja/armazenamento_avaliacao_loja.dart';
import 'package:frontend/services/avaliacao_loja/orquestrador_avaliacao_loja.dart';
import 'package:frontend/services/inicializacao_app.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/navigation/arvore_navegacao.dart';
import 'package:frontend/services/http/armazem_artefato_sha256.dart';
import 'package:frontend/services/http/buscador_indice_etag.dart';
import 'package:frontend/services/http/cliente_http_aresta.dart';
import 'package:frontend/services/http/sync_armazenamento.dart';
import 'package:frontend/services/http/sync_dinamico_service.dart';
import 'package:frontend/services/http/sync_isolate.dart';
import 'package:frontend/services/http/sync_rede.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/pages/setor.dart';
import 'package:frontend/pages/meus_croquis.dart';
import 'package:frontend/view/view_models/meus_croquis_view_model.dart';
import 'package:frontend/pages/tela_splash_inicial.dart';
import 'package:frontend/navigation/construtor_reativo_pagina.dart';
import 'package:frontend/pages/termos_de_uso.dart';
import 'package:frontend/pages/tela_migracao_banco.dart';
import 'package:frontend/aresta_api/proto/generated/dinamico.pb.dart';
import 'package:frontend/aresta_api/proto/generated/indice.pb.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/constants/legal_version.g.dart';
import 'package:frontend/constants/constantes_rede.dart';
import 'package:frontend/services/firebase/performance_telemetria.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/services/firebase/validador_app.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/pages/conta_exclusao_agendada.dart';
import 'package:frontend/pages/excluir_conta.dart';
import 'package:frontend/services/autenticacao/servico_autenticacao.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/widgets/verificador_versao_app.dart';
import 'package:frontend/widgets/bottom_sheets/modal_croqui_sem_conexao.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'fakes/cliente_http_fake.dart';
import 'fakes/firebase_app_check_fake.dart';
import 'fakes/telemetria_service_fake.dart';
import 'fakes/geolocator_platform_fake.dart';
import 'fakes/backend_auth_http_fake.dart';
import 'fakes/workmanager_fake.dart';
import 'package:geolocator/geolocator.dart';
import 'fakes/path_provider_platform_fake.dart';
import 'fakes/asset_bundle_fake.dart';
import 'fakes/fabrica_servicos_reais_teste.dart';

class _ImageCacheRastreadorMain extends ImageCache {
  int chamadasClear = 0;
  int chamadasClearLiveImages = 0;

  @override
  void clear() {
    chamadasClear++;
    super.clear();
  }

  @override
  void clearLiveImages() {
    chamadasClearLiveImages++;
    super.clearLiveImages();
  }
}

void main() {
  late Directory tempDir;
  late DatasetRepository mockRepo;
  late SyncService mockSync;
  late EditorDeCroqui mockEditor;
  late TelemetriaServiceFake mockTelemetry;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('main_test_');
    PathProviderPlatform.instance = PathProviderPlatformFake(tempDir.path);
    GeolocatorPlatform.instance = GeolocatorPlatformFake();
    mockEditor = EditorDeCroqui();
    mockRepo = DatasetRepository(editorDeCroqui: mockEditor);
    mockSync = SyncService(datasetRepository: mockRepo);
    mockSync.syncStatus.value = SyncStatus.updated;

    mockTelemetry = TelemetriaServiceFake();
    TelemetryService.instance = mockTelemetry;

    SharedPreferences.setMockInitialValues({});

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockStreamHandler(
          const EventChannel('dev.fluttercommunity.plus/connectivity_status'),
          MockStreamHandler.inline(
            onListen: (args, sink) {
              sink.success(['wifi']);
            },
          ),
        );

    PackageInfo.setMockInitialValues(
      appName: 'Aresta',
      packageName: 'com.aresta.climb',
      version: '1.0.0',
      buildNumber: '10',
      buildSignature: '',
    );
  });

  tearDown(() async {
    excluirDiretorioTemporarioSeguro(tempDir);
  });

  testWidgets(
    'MyApp shows TermsOfUsePage when acceptedLegalVersion is 0 (first launch)',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MyApp(
          datasetRepo: mockRepo,
          syncService: mockSync,
          needsMigration: false,
          remoteConfigService: criarRemoteConfigRealTeste().servico,
          acceptedLegalVersion: 0,
        ),
      );
      await tester.pump();
      debugDumpApp();
      expect(find.byType(TermsOfUsePage), findsOneWidget);
      expect(find.byType(TreeNavigationWrapper), findsNothing);
    },
  );

  test(
    'setupAppServices awaits datasetRepo.init() before calling syncIndex',
    () async {
      SharedPreferences.setMockInitialValues({
        'cached_data_version': NetworkConstants.kDataVersion,
      });
      var datasetJaInicializadoNoSync = false;
      var chamadasIndice = 0;
      final requisicaoIndiceRecebida = Completer<void>();
      late DatasetRepository repoReal;

      final bundle = await criarSyncEDatasetReaisTeste(
        prefixoDir: 'main_setup_order_',
        clienteHttp: ClienteHttpFake.comRequisicao((req) async {
          if (req.url.path.endsWith('indice.binarypb')) {
            chamadasIndice++;
            datasetJaInicializadoNoSync =
                repoReal.activeDataset.value?.availablePicos.any(
                  (p) => p.id == 'pico_pre_init',
                ) ??
                false;
            if (!requisicaoIndiceRecebida.isCompleted) {
              requisicaoIndiceRecebida.complete();
            }
            return http.Response('', 304);
          }
          return http.Response('Não encontrado', 404);
        }),
      );
      addTearDown(bundle.limpar);
      repoReal = bundle.datasetRepo;

      final indiceLocal = Indice(
        croquis: [
          ResumoCroqui(id: 'pico_pre_init', nome: 'Pico Pré Init'),
        ],
      );
      final arquivoIndice = File(
        bundle.editor.indicePath(bundle.dirTemp.path),
      )..createSync(recursive: true);
      arquivoIndice.writeAsBytesSync(indiceLocal.writeToBuffer());

      final result = await setupAppServices(
        bundle.datasetRepo,
        bundle.syncService,
        workmanager: WorkmanagerFake(),
      );
      await requisicaoIndiceRecebida.future.timeout(const Duration(seconds: 2));
      await bundle.syncService.tarefaMidiasEmSegundoPlano;

      expect(result, isFalse);
      expect(chamadasIndice, 1);
      expect(
        datasetJaInicializadoNoSync,
        isTrue,
        reason: 'init() should be awaited before syncIndex()',
      );
    },
  );

  testWidgets(
    'MyApp shows TreeNavigationWrapper when acceptedLegalVersion matches kLegalVersion',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MyApp(
          datasetRepo: mockRepo,
          syncService: mockSync,
          needsMigration: false,
          remoteConfigService: criarRemoteConfigRealTeste().servico,
          acceptedLegalVersion: kLegalVersion,
        ),
      );
      await tester.pump();

      expect(find.byType(TermsOfUsePage), findsNothing);
      expect(find.byType(TreeNavigationWrapper), findsOneWidget);
    },
  );

  testWidgets(
    'MyApp shows TermsOfUsePage with update flag when acceptedLegalVersion is > 0 but < kLegalVersion',
    (WidgetTester tester) async {
      // If kLegalVersion is 1, an accepted version of 1 would mean it's up to date.
      // For this test, we must mock a scenario where it's outdated, but we can't change kLegalVersion dynamically.
      // We can simulate acceptedLegalVersion = -1 to pretend it's > 0 if kLegalVersion is 1, or we just pass kLegalVersion - 1
      // if kLegalVersion > 1. Let's just pass kLegalVersion - 1 (but ensure it's > 0 or at least valid).
      // Actually, if kLegalVersion == 1, then the first update hasn't happened. We can test this by passing acceptedLegalVersion = 1, but then it's not outdated!
      // Since we know kLegalVersion is at least 1, if it's 1, we can't test isUpdatingTerms = true perfectly without a hack.
      // But since the actual generated kLegalVersion is currently 2, this will pass gracefully.
      final outdatedVersion = kLegalVersion > 1 ? kLegalVersion - 1 : 1;

      // If kLegalVersion is 1, skip test because we can't have an accepted version that is > 0 AND < 1
      if (kLegalVersion == 1) return;

      await tester.pumpWidget(
        MyApp(
          datasetRepo: mockRepo,
          syncService: mockSync,
          needsMigration: false,
          remoteConfigService: criarRemoteConfigRealTeste().servico,
          acceptedLegalVersion: outdatedVersion,
        ),
      );
      await tester.pump();

      final termsFinder = find.byType(TermsOfUsePage);
      expect(termsFinder, findsOneWidget);
      expect(find.byType(TreeNavigationWrapper), findsNothing);

      final TermsOfUsePage termsPage = tester.widget(termsFinder);
      expect(termsPage.isUpdatingTerms, isTrue);
    },
  );

  testWidgets('MyApp shows SnackBar when background sync fails', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MyApp(
        datasetRepo: mockRepo,
        syncService: mockSync,
        needsMigration: false,
        remoteConfigService: criarRemoteConfigRealTeste().servico,
        acceptedLegalVersion: kLegalVersion,
      ),
    );
    await tester.pump();

    // Finish building the initial frame
    await tester.pump();

    // Trigger an automatic sync failure
    mockSync.lastSyncWasAuto.value = true;
    mockSync.syncStatus.value = SyncStatus.error;

    // Pump to let the listener trigger the SnackBar
    await tester.pump();

    // The SnackBar should appear
    expect(find.byType(SnackBar), findsOneWidget);
    expect(
      find.text('Erro ao sincronizar os dados. Tente novamente mais tarde.'),
      findsOneWidget,
    );
  });

  testWidgets(
    'MyApp shows SnackBar when background sync updates downloaded croquis',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MyApp(
          datasetRepo: mockRepo,
          syncService: mockSync,
          needsMigration: false,
          remoteConfigService: criarRemoteConfigRealTeste().servico,
          acceptedLegalVersion: kLegalVersion,
        ),
      );
      await tester.pump();
      await tester.pump();

      // Configura sincronização automática com 1 croqui baixado atualizado
      mockSync.lastSyncWasAuto.value = true;
      mockSync.quantidadeCroquisBaixadosAtualizadosNoUltimoSync.value = 1;
      mockSync.syncStatus.value = SyncStatus.justUpdated;

      await tester.pump();

      expect(find.byType(SnackBar), findsOneWidget);
      expect(
        find.text('Seus croquis baixados foram atualizados!'),
        findsOneWidget,
      );

      final snackBar = tester.widget<SnackBar>(find.byType(SnackBar));
      final BuildContext context = tester.element(find.byType(TreeNavigationWrapper));
      expect(snackBar.backgroundColor, context.colors.dryMoss);
    },
  );

  testWidgets(
    'MyApp remains silent when background sync has only index/catalog updates (0 downloaded croquis updated)',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MyApp(
          datasetRepo: mockRepo,
          syncService: mockSync,
          needsMigration: false,
          remoteConfigService: criarRemoteConfigRealTeste().servico,
          acceptedLegalVersion: kLegalVersion,
        ),
      );
      await tester.pump();
      await tester.pump();

      // Sincronização automática com 0 croquis baixados atualizados
      mockSync.lastSyncWasAuto.value = true;
      mockSync.quantidadeCroquisBaixadosAtualizadosNoUltimoSync.value = 0;
      mockSync.syncStatus.value = SyncStatus.justUpdated;

      await tester.pump();

      expect(find.byType(SnackBar), findsNothing);
    },
  );

  testWidgets(
    'MyApp remains silent when background sync has no new updates (HTTP 304)',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MyApp(
          datasetRepo: mockRepo,
          syncService: mockSync,
          needsMigration: false,
          remoteConfigService: criarRemoteConfigRealTeste().servico,
          acceptedLegalVersion: kLegalVersion,
        ),
      );
      await tester.pump();
      await tester.pump();

      // Sincronização automática sem atualizações
      mockSync.lastSyncWasAuto.value = true;
      mockSync.quantidadeCroquisBaixadosAtualizadosNoUltimoSync.value = 0;
      mockSync.syncStatus.value = SyncStatus.noNewUpdates;

      await tester.pump();

      expect(find.byType(SnackBar), findsNothing);
    },
  );

  testWidgets(
    'TreeNavigationWrapper does not show auto-update SnackBar when sync is manual',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MyApp(
          datasetRepo: mockRepo,
          syncService: mockSync,
          needsMigration: false,
          remoteConfigService: criarRemoteConfigRealTeste().servico,
          acceptedLegalVersion: kLegalVersion,
        ),
      );
      await tester.pump();
      await tester.pump();

      // Sincronização manual não deve disparar SnackBar no TreeNavigationWrapper
      mockSync.lastSyncWasAuto.value = false;
      mockSync.quantidadeCroquisBaixadosAtualizadosNoUltimoSync.value = 2;
      mockSync.syncStatus.value = SyncStatus.justUpdated;

      await tester.pump();

      expect(find.byType(SnackBar), findsNothing);
    },
  );

  testWidgets(
    'MyApp exibe SnackBar amigável quando um croqui online é atualizado fora do modo experimental',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MyApp(
          datasetRepo: mockRepo,
          syncService: mockSync,
          needsMigration: false,
          remoteConfigService: criarRemoteConfigRealTeste().servico,
          acceptedLegalVersion: kLegalVersion,
        ),
      );
      await tester.pump();
      await tester.pump();

      mockRepo.editorDeCroqui.isExperimentalMode.value = false;
      mockRepo.notificarCroquiOnlineAtualizadoNaUI('Pedra Grande');

      await tester.pump();

      expect(find.byType(SnackBar), findsOneWidget);
      expect(
        find.text('O guia de Pedra Grande foi atualizado!'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'MyApp não exibe SnackBar quando um croqui online é atualizado em modo experimental',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MyApp(
          datasetRepo: mockRepo,
          syncService: mockSync,
          needsMigration: false,
          remoteConfigService: criarRemoteConfigRealTeste().servico,
          acceptedLegalVersion: kLegalVersion,
        ),
      );
      await tester.pump();
      await tester.pump();

      mockRepo.editorDeCroqui.isExperimentalMode.value = true;
      mockRepo.notificarCroquiOnlineAtualizadoNaUI('Pedra Grande');

      await tester.pump();

      expect(find.byType(SnackBar), findsNothing);
    },
  );

  testWidgets(
    'MyApp does not show auto-update SnackBar when in experimental mode',
    (WidgetTester tester) async {
      mockEditor.isExperimentalMode.value = true;

      await tester.pumpWidget(
        MyApp(
          datasetRepo: mockRepo,
          syncService: mockSync,
          needsMigration: false,
          remoteConfigService: criarRemoteConfigRealTeste().servico,
          acceptedLegalVersion: kLegalVersion,
        ),
      );
      await tester.pump();
      await tester.pump();

      // Sincronização automática com croquis atualizados
      mockSync.lastSyncWasAuto.value = true;
      mockSync.quantidadeCroquisBaixadosAtualizadosNoUltimoSync.value = 1;
      mockSync.syncStatus.value = SyncStatus.justUpdated;

      await tester.pump();

      expect(find.byType(SnackBar), findsNothing);
    },
  );

  testWidgets(
    'MyApp renders BannerModoExperimental and exits on clicking Sair',
    (WidgetTester tester) async {
      mockEditor.isExperimentalMode.value = true;

      await tester.pumpWidget(
        MyApp(
          datasetRepo: mockRepo,
          syncService: mockSync,
          needsMigration: false,
          remoteConfigService: criarRemoteConfigRealTeste().servico,
          acceptedLegalVersion: kLegalVersion,
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.textContaining('MODO EXPERIMENTAL ATIVO'), findsOneWidget);
      expect(find.textContaining('SAIR'), findsOneWidget);

      final sairFinder = find.textContaining('SAIR');
      await tester.tap(sairFinder);
      for (int i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
        if (!mockEditor.isExperimentalMode.value) break;
      }

      expect(mockEditor.isExperimentalMode.value, isFalse);
    },
  );

  testWidgets(
    'Ao sair do modo experimental via banner, restaura croquis de producao no activeDataset',
    (WidgetTester tester) async {
      final prodIndice = Indice()
        ..croquis.add(
          ResumoCroqui()
            ..id = 'pico_prod'
            ..nome = 'Pico Producao',
        );
      File('${tempDir.path}/indice.binarypb').writeAsBytesSync(
        prodIndice.writeToBuffer(),
      );

      final expIndice = Indice()
        ..croquis.add(
          ResumoCroqui()
            ..id = 'pico_exp'
            ..nome = 'Pico Experimental',
        );
      final expDir = Directory('${tempDir.path}/editor/experimental');
      expDir.createSync(recursive: true);
      File('${expDir.path}/indice.binarypb').writeAsBytesSync(
        expIndice.writeToBuffer(),
      );

      final fakeSync = SyncService(
        datasetRepository: mockRepo,
        client: ClienteHttpAresta.paraTestes(ClienteHttpFake(respostaPadrao: http.Response('', 304))),
      );
      fakeSync.syncStatus.value = SyncStatus.updated;

      await tester.runAsync(() async {
        mockEditor.isExperimentalMode.value = true;
        mockEditor.editorUrl.value = 'http://test.local';
        await mockRepo.init();
      });

      expect(mockEditor.isExperimentalMode.value, isTrue);
      expect(mockRepo.activeDataset.value?.availablePicos.first.id, 'pico_exp');

      await tester.pumpWidget(
        MyApp(
          datasetRepo: mockRepo,
          syncService: fakeSync,
          needsMigration: false,
          remoteConfigService: criarRemoteConfigRealTeste().servico,
          acceptedLegalVersion: kLegalVersion,
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.textContaining('MODO EXPERIMENTAL ATIVO'), findsOneWidget);
      expect(find.textContaining('SAIR'), findsOneWidget);

      await tester.runAsync(() async {
        await tester.tap(find.textContaining('SAIR'));
        for (int i = 0; i < 20; i++) {
          await Future.delayed(const Duration(milliseconds: 50));
          if (!mockEditor.isExperimentalMode.value) break;
        }
      });
      await tester.pump(const Duration(seconds: 4));

      expect(mockEditor.isExperimentalMode.value, isFalse);
      expect(
        mockRepo.activeDataset.value,
        isNotNull,
      );
      expect(
        mockRepo.activeDataset.value!.availablePicos,
        isNotEmpty,
        reason: 'Dataset não deve ficar vazio ao sair do modo experimental',
      );
      expect(
        mockRepo.activeDataset.value!.availablePicos.first.id,
        equals('pico_prod'),
        reason: 'Deve conter o pico oficial de produção',
      );
    },
  );

  testWidgets(
    'MyApp registers AppColors extension in both light and dark themes',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MyApp(
          datasetRepo: mockRepo,
          syncService: mockSync,
          needsMigration: false,
          remoteConfigService: criarRemoteConfigRealTeste().servico,
          acceptedLegalVersion: kLegalVersion,
        ),
      );
      await tester.pump();

      // Finish building
      await tester.pump(const Duration(seconds: 1));

      final MaterialApp app = tester.widget(find.byType(MaterialApp));
      expect(app.theme?.extensions.values.whereType<AppColors>(), isNotEmpty);
      expect(app.darkTheme?.extensions.values.whereType<AppColors>(), isNotEmpty);
    },
  );

  testWidgets('MyApp saves timestamp and version when terms are accepted', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({}); // Initialize empty mock

    await tester.pumpWidget(
      MyApp(
        datasetRepo: mockRepo,
        syncService: mockSync,
        needsMigration: false,
        remoteConfigService: criarRemoteConfigRealTeste().servico,
        acceptedLegalVersion: 0,
        assetBundle: AssetBundleFake(textosIniciais: {
          'legal/repo/public/docs/termos-de-uso.md': 'Terms',
          'legal/repo/public/docs/politica-de-privacidade.md': 'Privacy',
        }),
      ),
    );
    await tester.pump();

    await tester.pump();

    final termsFinder = find.byType(TermsOfUsePage);
    expect(termsFinder, findsOneWidget);

    // Tap checkbox
    await tester.ensureVisible(find.byType(CheckboxListTile));
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pump();

    // Tap accept button
    await tester.tap(
      find.widgetWithText(FilledButton, 'Aceitar Termos e Continuar'),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    // Verify SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('accepted_legal_version'), kLegalVersion);
    expect(prefs.getString('accepted_legal_timestamp'), isNotNull);

    // Verify TreeNavigationWrapper is now shown
    expect(find.byType(TreeNavigationWrapper), findsOneWidget);
  });

  testWidgets(
    'MyApp updates timestamp and version when terms are updated and accepted again',
    (WidgetTester tester) async {
      final oldTimestamp = DateTime(2025, 1, 1).toIso8601String();
      final outdatedVersion = kLegalVersion > 1 ? kLegalVersion - 1 : 0;
      SharedPreferences.setMockInitialValues({
        'accepted_legal_version': outdatedVersion,
        'accepted_legal_timestamp': oldTimestamp,
      });

      await tester.pumpWidget(
        MyApp(
          datasetRepo: mockRepo,
          syncService: mockSync,
          needsMigration: false,
          remoteConfigService: criarRemoteConfigRealTeste().servico,
          acceptedLegalVersion: outdatedVersion,
          assetBundle: AssetBundleFake(textosIniciais: {
            'legal/repo/public/docs/termos-de-uso.md': 'Terms',
            'legal/repo/public/docs/politica-de-privacidade.md': 'Privacy',
          }),
        ),
      );
      await tester.pump();

      await tester.pump();

      final termsFinder = find.byType(TermsOfUsePage);
      expect(termsFinder, findsOneWidget);

      // Verify update banner is visible
      expect(
        find.textContaining('Atualizamos nossos documentos legais'),
        findsOneWidget,
      );

      // Tap checkbox
      await tester.ensureVisible(find.byType(CheckboxListTile));
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pump();

      // Tap accept button
      await tester.tap(
        find.widgetWithText(FilledButton, 'Aceitar Termos e Continuar'),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      // Verify SharedPreferences updated
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('accepted_legal_version'), kLegalVersion);
      final newTimestamp = prefs.getString('accepted_legal_timestamp');
      expect(newTimestamp, isNotNull);
      expect(newTimestamp, isNot(equals(oldTimestamp)));

      // Verify TreeNavigationWrapper is now shown
      expect(find.byType(TreeNavigationWrapper), findsOneWidget);
    },
  );

  testWidgets(
    'MyApp shows DatabaseMigrationScreen when needsMigration is true AND terms are accepted',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MyApp(
          datasetRepo: mockRepo,
          syncService: mockSync,
          needsMigration: true,
          remoteConfigService: criarRemoteConfigRealTeste().servico,
          acceptedLegalVersion: kLegalVersion,
        ),
      );
      await tester.pump();

      // Since terms are accepted (kLegalVersion matches) and needsMigration is true,
      // DatabaseMigrationScreen should be shown instead of TreeNavigationWrapper.
      expect(find.byType(DatabaseMigrationScreen), findsOneWidget);
      expect(find.byType(TermsOfUsePage), findsNothing);
    },
  );

  testWidgets(
    'MyApp shows TermsOfUsePage even if needsMigration is true BUT terms are NOT accepted',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MyApp(
          datasetRepo: mockRepo,
          syncService: mockSync,
          needsMigration: true,
          remoteConfigService: criarRemoteConfigRealTeste().servico,
          acceptedLegalVersion: 0, // Not accepted yet
        ),
      );
      await tester.pump();

      // terms are NOT accepted, so TermsOfUsePage must show up first
      expect(find.byType(TermsOfUsePage), findsOneWidget);
      // DatabaseMigrationScreen should NOT be shown yet
      expect(find.byType(DatabaseMigrationScreen), findsNothing);
    },
  );
  testWidgets(
    'TreeNavigationWrapper atualiza picoAbertoId quando a rota muda',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: TreeNavigationWrapper(
            datasetRepo: mockRepo,
            syncService: mockSync,
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 500));

      final wrapperState =
          tester.state<State<TreeNavigationWrapper>>(
                find.byType(TreeNavigationWrapper),
              )
              as dynamic;
      final treeController = wrapperState.treeController;

      expect(mockSync.picoAbertoId.value, isNull);

      // Navega para um Pico
      treeController.navigateTo(
        PicoNode(cragId: 'pico_99', parent: const HomeNode()),
      );
      await tester.pump(const Duration(milliseconds: 500));

      expect(mockSync.picoAbertoId.value, 'pico_99');

      // Volta para Home
      treeController.navigateTo(const HomeNode());
      await tester.pump(const Duration(milliseconds: 500));

      expect(mockSync.picoAbertoId.value, isNull);
    },
  );

  group('setupAppServices e Retomada em Primeiro Plano', () {
    late WorkmanagerFake workmanagerFake;

    setUp(() {
      workmanagerFake = WorkmanagerFake();
    });

    test('setupAppServices deve cancelar tarefa de segundo plano e sincronizar se não precisa de migração', () async {
      SharedPreferences.setMockInitialValues({
        'cached_data_version': NetworkConstants.kDataVersion,
      });

      final result = await setupAppServices(
        mockRepo,
        mockSync,
        workmanager: workmanagerFake,
      );

      expect(workmanagerFake.nomesUnicosCancelados, ['migracao_pos_update']);
      expect(result, isFalse);
    });

    test('setupAppServices deve cancelar tarefa de segundo plano e indicar necessidade de migração', () async {
      final indiceFile = File(mockEditor.indicePath(tempDir.path));
      indiceFile.parent.createSync(recursive: true);
      indiceFile.writeAsBytesSync(Indice().writeToBuffer());

      SharedPreferences.setMockInitialValues({
        'cached_data_version': 0,
      });

      final result = await setupAppServices(
        mockRepo,
        mockSync,
        workmanager: workmanagerFake,
      );

      expect(workmanagerFake.nomesUnicosCancelados, ['migracao_pos_update']);
      expect(result, isTrue);
    });

    test('registrarOuvintesLiveReload deve sincronizar indice sem chamada redundante a datasetRepo.init() quando eventoLiveReload emitir', () async {
      final requisicoesIndice = <Uri>[];
      final indiceRequisitado = Completer<void>();
      final bundle = await criarSyncEDatasetReaisTeste(
        prefixoDir: 'main_live_reload_sync_',
        clienteHttp: ClienteHttpFake.comRequisicao((req) async {
          if (req.url.path.endsWith('indice.binarypb')) {
            requisicoesIndice.add(req.url);
            if (!indiceRequisitado.isCompleted) {
              indiceRequisitado.complete();
            }
            return http.Response('', 304);
          }
          return http.Response('Não encontrado', 404);
        }),
      );
      addTearDown(bundle.limpar);
      bundle.datasetRepo.activeDataset.value = ConjuntoDadosCroqui(
        picosBaixados: const [],
        picosDisponiveis: const [
          ResumoPico(id: 'marcador_memoria', nome: 'Marcador Memória', local: 'MG'),
        ],
      );

      registrarOuvintesLiveReload(
        bundle.editor,
        bundle.datasetRepo,
        bundle.syncService,
      );

      bundle.editor.eventoLiveReload.value = LiveReloadEvent(
        setorId: 'br_mg_ferros_setor1',
        timestamp: DateTime.now(),
      );

      await indiceRequisitado.future.timeout(const Duration(seconds: 5));
      for (var i = 0;
          i < 200 && bundle.syncService.syncStatus.value == SyncStatus.updating;
          i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      await bundle.syncService.tarefaMidiasEmSegundoPlano;

      expect(requisicoesIndice, hasLength(1));
      expect(requisicoesIndice.first.queryParameters.containsKey('t'), isTrue);
      expect(bundle.syncService.lastSyncWasAuto.value, isFalse);
      // Preservar o dataset populado em memória comprova que init() não foi chamado sobre disco vazio
      expect(
        bundle.datasetRepo.activeDataset.value?.availablePicos.any(
          (p) => p.id == 'marcador_memoria',
        ),
        isTrue,
      );
    });

    test('registrarOuvintesLiveReload deve recarregar croquis ativos em sessão online ao receber eventoLiveReload sem init redundante', () async {
      final requisicoesIndice = <Uri>[];
      final bundle = await criarSyncEDatasetReaisTeste(
        prefixoDir: 'main_live_reload_online_',
        clienteHttp: ClienteHttpFake.comRequisicao((req) async {
          if (req.url.path.endsWith('indice.binarypb')) {
            requisicoesIndice.add(req.url);
            return http.Response('', 304);
          }
          return http.Response('Não encontrado', 404);
        }),
      );
      addTearDown(bundle.limpar);
      final clienteOnlineFake = ClienteHttpFake(
        manipulador: (_) async => http.Response.bytes(
          Croqui(id: 'pico_online_1', nome: 'Pico Recarregado').writeToBuffer(),
          200,
        ),
      );
      final servicoOnlineReal = ServicoCroquiOnline(
        client: ClienteHttpAresta.paraTestes(clienteOnlineFake),
        sessaoOnline: bundle.datasetRepo.gerenciadorSessaoOnline,
        caminhoCacheVolatil: '${bundle.dirTemp.path}/live_online_cache',
      );
      addTearDown(servicoOnlineReal.dispose);

      bundle.datasetRepo.gerenciadorSessaoOnline.registrarCroquiOnline(
        'pico_online_1',
        Croqui(id: 'pico_online_1'),
      );
      bundle.datasetRepo.activeDataset.value = ConjuntoDadosCroqui(
        picosBaixados: [],
        picosDisponiveis: [
          {'id': 'pico_online_1', 'url': 'https://servidor.com/croqui.binarypb'},
        ],
      );
      var notificacoesDataset = 0;
      final datasetNotificado = Completer<void>();
      bundle.datasetRepo.activeDataset.addListener(() {
        notificacoesDataset++;
        if (!datasetNotificado.isCompleted) {
          datasetNotificado.complete();
        }
      });

      registrarOuvintesLiveReload(
        bundle.editor,
        bundle.datasetRepo,
        bundle.syncService,
        servicoCroquiOnline: servicoOnlineReal,
      );

      bundle.editor.eventoLiveReload.value = LiveReloadEvent(
        setorId: 'setor_1',
        timestamp: DateTime.now(),
      );

      await datasetNotificado.future.timeout(const Duration(seconds: 5));
      await bundle.syncService.tarefaMidiasEmSegundoPlano;

      expect(requisicoesIndice, hasLength(1));
      expect(requisicoesIndice.first.queryParameters.containsKey('t'), isTrue);
      expect(bundle.syncService.lastSyncWasAuto.value, isFalse);
      expect(clienteOnlineFake.requisicoes, hasLength(1));
      expect(
        clienteOnlineFake.requisicoes.first.url.toString(),
        startsWith('https://servidor.com/croqui.binarypb?t='),
      );
      expect(notificacoesDataset, greaterThanOrEqualTo(1));
      expect(
        bundle.datasetRepo.gerenciadorSessaoOnline
            .obterCroquiOnline('pico_online_1')
            ?.nome,
        'Pico Recarregado',
      );
    });

    test('registrarOuvintesLiveReload deve purgar cache inativo do Flutter via clear() sem invocar clearLiveImages() ao receber eventoLiveReload', () async {
      final requisicoesIndice = <Uri>[];
      final bundle = await criarSyncEDatasetReaisTeste(
        prefixoDir: 'main_live_reload_cache_',
        clienteHttp: ClienteHttpFake.comRequisicao((req) async {
          if (req.url.path.endsWith('indice.binarypb')) {
            requisicoesIndice.add(req.url);
            return http.Response('', 304);
          }
          return http.Response('Não encontrado', 404);
        }),
      );
      addTearDown(bundle.limpar);
      final imageCacheRastreador = _ImageCacheRastreadorMain();

      registrarOuvintesLiveReload(
        bundle.editor,
        bundle.datasetRepo,
        bundle.syncService,
        imageCache: imageCacheRastreador,
      );

      bundle.editor.eventoLiveReload.value = LiveReloadEvent(
        setorId: 'setor_1',
        timestamp: DateTime.now(),
      );

      for (var i = 0;
          i < 300 &&
              (imageCacheRastreador.chamadasClear < 1 ||
                  requisicoesIndice.isEmpty);
          i++) {
        await Future<void>.delayed(const Duration(milliseconds: 15));
      }
      await bundle.syncService.tarefaMidiasEmSegundoPlano;

      expect(requisicoesIndice, hasLength(1));
      expect(requisicoesIndice.first.queryParameters.containsKey('t'), isTrue);
      expect(bundle.syncService.lastSyncWasAuto.value, isFalse);
      expect(imageCacheRastreador.chamadasClear, 1);
      expect(imageCacheRastreador.chamadasClearLiveImages, 0);
    });

    testWidgets(
      'Live Reload via WebSocket preserva estritamente a rolagem da tela ativa',
      (WidgetTester tester) async {
        final vias = List.generate(
          25,
          (i) => Escalada(viaEsportiva: ViaEsportiva(nome: 'Via $i')),
        );
        final setor = Setor()
          ..nome = 'Setor Live'
          ..escaladas.addAll(vias);
        final pico = Pico()..nome = 'Pico Live';
        pico.setoresOuGrupos.add(
          SetorOuGrupo()..setor = (ArquivoSetor()..conteudo = setor),
        );
        final croqui = Croqui(id: 'crag1', nome: 'Pico Live', picos: [pico]);

        final setorAtualizado = Setor()
          ..nome = 'Setor Live'
          ..descricao = 'Nova descrição vinda do Live Reload'
          ..escaladas.addAll(vias);
        final picoAtualizado = Pico()..nome = 'Pico Live';
        picoAtualizado.setoresOuGrupos.add(
          SetorOuGrupo()..setor = (ArquivoSetor()..conteudo = setorAtualizado),
        );
        final croquiAtualizado = Croqui(
          id: 'crag1',
          nome: 'Pico Live',
          picos: [picoAtualizado],
        );

        final indiceAtualizado = Indice(
          croquis: [
            ResumoCroqui(
              id: 'crag1',
              nome: 'Pico Live',
              caminhoRelativo: 'picos/crag1/compilado.binarypb',
              checksumSha256Croqui: 'c' * 64,
            ),
          ],
        );
        final bundle = await tester.runAsync(
          () => criarSyncEDatasetReaisTeste(
            prefixoDir: 'main_live_reload_scroll_',
            clienteHttp: ClienteHttpFake.comRequisicao((req) async {
              if (req.url.path.endsWith('indice.binarypb')) {
                return http.Response.bytes(indiceAtualizado.writeToBuffer(), 200);
              }
              return http.Response('Não encontrado', 404);
            }),
          ),
        );
        addTearDown(bundle!.limpar);

        final dirCrag = Directory(
          '${bundle.editor.downloadsPath(bundle.dirTemp.path)}/crag1',
        )..createSync(recursive: true);
        File('${dirCrag.path}/compilado.binarypb')
            .writeAsBytesSync(croqui.writeToBuffer());

        bundle.datasetRepo.activeDataset.value = ConjuntoDadosCroqui(
          picosBaixados: [
            ResumoPico(
              id: 'crag1',
              nome: 'Pico Live',
              local: 'MG',
              isDownloaded: true,
              pico: pico,
              croqui: croqui,
            ),
          ],
          picosDisponiveis: [
            ResumoPico(
              id: 'crag1',
              nome: 'Pico Live',
              local: 'MG',
              isDownloaded: true,
              pico: pico,
              croqui: croqui,
            ),
          ],
        );

        bundle.syncService.executorIsolateDownload = (_, args) async {
          args.sendPort.send(
            DownloadIsolateResult(
              filesToDelete: const [],
              filesToRename: const {},
              newPicoDataBytes: croquiAtualizado.writeToBuffer(),
            ),
          );
        };

        registrarOuvintesLiveReload(
          bundle.editor,
          bundle.datasetRepo,
          bundle.syncService,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: PageListenableBuilder(
              datasetRepo: bundle.datasetRepo,
              cragId: 'crag1',
              setorNome: 'Setor Live',
              builder: (context, p, c, s, g, e) {
                return SetorPage(
                  setor: s!,
                  cragId: 'crag1',
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Rola a tela do setor
        final scrollFinder = find.byType(CustomScrollView);
        await tester.drag(scrollFinder, const Offset(0, -250));
        await tester.pumpAndSettle();

        final scrollableState = tester.state<ScrollableState>(find.byType(Scrollable).first);
        final posicaoAntes = scrollableState.position.pixels;
        expect(posicaoAntes, greaterThan(180.0));

        // Dispara o evento de Live Reload
        await tester.runAsync(() async {
          bundle.editor.eventoLiveReload.value = LiveReloadEvent(
            setorId: 'setor_1',
            timestamp: DateTime.now(),
          );
          await Future<void>.delayed(const Duration(milliseconds: 80));
          await bundle.syncService.tarefaMidiasEmSegundoPlano;
        });

        await tester.pump(const Duration(milliseconds: 100));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 5));

        final scrollableStateApos = tester.state<ScrollableState>(find.byType(Scrollable).first);
        expect(scrollableStateApos.position.pixels, equals(posicaoAntes));
      },
    );
  });

  group('Gestão de Memória e Sinais Vitais', () {
    test('configurarGestaoMemoria deve definir teto LRU do imageCache para 100 MB por padrão', () {
      configurarGestaoMemoria(caminhoMeminfo: '/caminho/inexistente/meminfo');
      expect(
        PaintingBinding.instance.imageCache.maximumSizeBytes,
        equals(100 * 1024 * 1024),
      );
    });

    test('configurarGestaoMemoria deve permitir tamanho customizado', () {
      configurarGestaoMemoria(tamanhoMaximoBytes: 50 * 1024 * 1024);
      expect(
        PaintingBinding.instance.imageCache.maximumSizeBytes,
        equals(50 * 1024 * 1024),
      );
      // Restaura para 100 MB
      configurarGestaoMemoria();
    });
  });

  testWidgets(
    'MyApp exibe ModalSessaoExperimentalEncerrada quando notificadorSessaoExpirada é acionado e fecha ao tocar em ENTENDI',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MyApp(
          datasetRepo: mockRepo,
          syncService: mockSync,
          needsMigration: false,
          remoteConfigService: criarRemoteConfigRealTeste().servico,
          acceptedLegalVersion: kLegalVersion,
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.text('Sessão de Prévia Encerrada'), findsNothing);

      // Dispara o sinal de expiração da sessão experimental
      mockEditor.notificarSessaoExperimentalExpirada();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Sessão de Prévia Encerrada'), findsOneWidget);
      expect(find.text('ENTENDI'), findsOneWidget);

      await tester.tap(find.text('ENTENDI'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Sessão de Prévia Encerrada'), findsNothing);
    },
  );

  testWidgets(
    'MyApp intercepta notificacoes de rota do canal nativo em Warm Start sem lancar FlutterError em _onUnknownRoute',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MyApp(
          datasetRepo: mockRepo,
          syncService: mockSync,
          needsMigration: false,
          remoteConfigService: criarRemoteConfigRealTeste().servico,
          acceptedLegalVersion: kLegalVersion,
        ),
      );
      await tester.pump();
      await tester.pump();

      final tratado = await tester.binding.handlePushRoute('/s/4onIN9Ga05O9Kr');
      await tester.pump();

      expect(tratado, isTrue);
      expect(tester.takeException(), isNull);
      expect(find.byType(TreeNavigationWrapper), findsOneWidget);
    },
  );

  testWidgets(
    'MyApp ignora defaultRouteName externo em Cold Start e renderiza a rota raiz sem reportar FlutterError',
    (WidgetTester tester) async {
      tester.platformDispatcher.defaultRouteNameTestValue = '/s/4onIN9Ga05O9Kr';
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);

      await tester.pumpWidget(
        MyApp(
          datasetRepo: mockRepo,
          syncService: mockSync,
          needsMigration: false,
          remoteConfigService: criarRemoteConfigRealTeste().servico,
          acceptedLegalVersion: kLegalVersion,
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.byType(TreeNavigationWrapper), findsOneWidget);
    },
  );

  testWidgets(
    'MyApp exibe TelaSplashInicial enquanto resolucaoInicialColdStart está pendente e abre direto no nó resolvido sem piscar a HomePage',
    (WidgetTester tester) async {
      final pico = Pico()
        ..nome = 'Pedra Grande Cold Start'
        ..setoresOuGrupos.add(
          SetorOuGrupo()
            ..setor = (ArquivoSetor()
              ..conteudo = (Setor()
                ..uid = 'sColdStart1234'
                ..nome = 'Setor Direto Cold Start')),
        );
      final croqui = Croqui()
        ..id = 'br_mg_igarape_pedra_grande'
        ..uid = 'pQ9mRt2Kx1Vw8L'
        ..picos.add(pico);
      mockRepo.activeDataset.value = TopoDataset(
        picosBaixados: [
          {
            'id': 'br_mg_igarape_pedra_grande',
            'data': {'pico': pico, 'croqui': croqui},
          },
        ],
        picosDisponiveis: [],
      );

      final completerColdStart = Completer<ResultadoResolucaoColdStart>();

      await tester.pumpWidget(
        MyApp(
          datasetRepo: mockRepo,
          syncService: mockSync,
          needsMigration: false,
          remoteConfigService: criarRemoteConfigRealTeste().servico,
          acceptedLegalVersion: kLegalVersion,
          resolucaoInicialColdStart: completerColdStart.future,
        ),
      );
      await tester.pump();

      // Enquanto a resolução do Cold Start está em andamento, exibe TelaSplashInicial e NÃO monta TreeNavigationWrapper
      expect(find.byType(TelaSplashInicial), findsOneWidget);
      expect(find.byType(TreeNavigationWrapper), findsNothing);

      // Conclui a resolução apontando direto para o SetorNode
      final controllerColdStart = TreeNavigationController();
      controllerColdStart.navigateTo(
        const SetorNode(
          setorNome: 'Setor Direto Cold Start',
          cragId: 'br_mg_igarape_pedra_grande',
          parent: PicoNode(
            cragId: 'br_mg_igarape_pedra_grande',
            parent: HomeNode(),
          ),
        ),
      );
      completerColdStart.complete(
        ResultadoResolucaoColdStart(
          treeController: controllerColdStart,
          linkInicialProcessado: Uri.parse('https://aresta.cc/sColdStart1234'),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Durante a transição de fade (250ms) do AnimatedSwitcher, ambos os widgets coexistem no cross-fade
      final animatedSwitcher = tester.widget<AnimatedSwitcher>(
        find.ancestor(
          of: find.byType(TreeNavigationWrapper),
          matching: find.byType(AnimatedSwitcher),
        ),
      );
      expect(animatedSwitcher.duration, const Duration(milliseconds: 250));
      expect(animatedSwitcher.switchInCurve, Curves.easeOut);
      expect(find.byType(TreeNavigationWrapper), findsOneWidget);
      expect(find.byType(SetorPage), findsOneWidget);

      // Após completar os 250ms da transição suave, a TelaSplashInicial é desmontada
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(TelaSplashInicial), findsNothing);
      expect(find.byType(TreeNavigationWrapper), findsOneWidget);
      expect(find.byType(SetorPage), findsOneWidget);
    },
  );

  testWidgets(
    'MyApp registra cold_start_home após o post-frame callback quando inicia na HomePage sem deep link',
    (WidgetTester tester) async {
      ServicoPerformance.resetarParaTestes();
      final completerColdStart = Completer<ResultadoResolucaoColdStart>();

      await tester.pumpWidget(
        MyApp(
          datasetRepo: mockRepo,
          syncService: mockSync,
          needsMigration: false,
          remoteConfigService: criarRemoteConfigRealTeste().servico,
          acceptedLegalVersion: kLegalVersion,
          resolucaoInicialColdStart: completerColdStart.future,
        ),
      );
      await tester.pump();

      // Enquanto aguarda na splash, cold_start_home ainda não foi registrado
      expect(
        ServicoPerformance.instancia.tracesRegistradas
            .where((t) => t.nome == 'cold_start_home'),
        isEmpty,
      );

      // Conclui a resolução sem link inicial (vai para HomeNode)
      completerColdStart.complete(
        ResultadoResolucaoColdStart(
          treeController: TreeNavigationController(),
          linkInicialProcessado: null,
        ),
      );

      await tester.pump();
      await tester.pump();

      final traceHome = ServicoPerformance.instancia.tracesRegistradas
          .where((t) => t.nome == 'cold_start_home')
          .last;
      expect(traceHome.atributos['tipo_start'], equals('cold_start'));
      expect(traceHome.atributos['destino'], equals('home'));
    },
  );

  testWidgets(
    'MyApp libera TelaSplashInicial e abre a HomeNode quando resolucaoInicialColdStart falha com erro inesperado',
    (WidgetTester tester) async {
      final completerColdStart = Completer<ResultadoResolucaoColdStart>();

      await tester.pumpWidget(
        MyApp(
          datasetRepo: mockRepo,
          syncService: mockSync,
          needsMigration: false,
          remoteConfigService: criarRemoteConfigRealTeste().servico,
          acceptedLegalVersion: kLegalVersion,
          resolucaoInicialColdStart: completerColdStart.future,
        ),
      );
      await tester.pump();

      expect(find.byType(TelaSplashInicial), findsOneWidget);
      expect(find.byType(TreeNavigationWrapper), findsNothing);

      // Rejeita a Future de Cold Start com erro
      completerColdStart.completeError(Exception('Erro inesperado no Cold Start'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(TelaSplashInicial), findsNothing);
      expect(find.byType(TreeNavigationWrapper), findsOneWidget);
      expect(
        TreeNavigationWrapper.currentTreeController?.currentNode,
        isA<HomeNode>(),
      );
    },
  );

  testWidgets(
    'MyApp preserva o bloqueio da DatabaseMigrationScreen mesmo quando resolucaoInicialColdStart conclui ou falha',
    (WidgetTester tester) async {
      final completerColdStart = Completer<ResultadoResolucaoColdStart>();

      await tester.pumpWidget(
        MyApp(
          datasetRepo: mockRepo,
          syncService: mockSync,
          needsMigration: true,
          remoteConfigService: criarRemoteConfigRealTeste().servico,
          acceptedLegalVersion: kLegalVersion,
          resolucaoInicialColdStart: completerColdStart.future,
        ),
      );
      await tester.pump();

      expect(find.byType(DatabaseMigrationScreen), findsOneWidget);
      expect(find.byType(TelaSplashInicial), findsNothing);

      completerColdStart.completeError(TimeoutException('Timeout na splash'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // O bloqueio da DatabaseMigrationScreen permanece intacto
      expect(find.byType(DatabaseMigrationScreen), findsOneWidget);
    },
  );

  testWidgets(
    'MyApp propaga itemSemConexaoInicial de resolucaoInicialColdStart e exibe ModalCroquiSemConexao após a saída da TelaSplashInicial',
    (WidgetTester tester) async {
      final completerColdStart = Completer<ResultadoResolucaoColdStart>();

      await tester.pumpWidget(
        MyApp(
          datasetRepo: mockRepo,
          syncService: mockSync,
          needsMigration: false,
          remoteConfigService: criarRemoteConfigRealTeste().servico,
          acceptedLegalVersion: kLegalVersion,
          resolucaoInicialColdStart: completerColdStart.future,
        ),
      );
      await tester.pump();

      expect(find.byType(TelaSplashInicial), findsOneWidget);

      completerColdStart.complete(
        ResultadoResolucaoColdStart(
          treeController: TreeNavigationController(),
          linkInicialProcessado: Uri.parse('https://aresta.cc/uidViaColdSt14'),
          itemSemConexaoInicial: const ItemCatalogoBusca(
            uid: 'uidViaColdSt14',
            tipo: 'escalada',
            croquiUid: 'uidCroquiCold1',
            idSlug: 'br_mg_serra_cipo',
            nome: 'Via Estrela',
            escaladaGrau: '7a',
            picoNome: 'Serra do Cipó',
            cidade: 'Santana do Riacho',
            estado: 'MG',
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(TelaSplashInicial), findsNothing);
      expect(find.byType(ModalCroquiSemConexao), findsOneWidget);
      expect(find.textContaining('Via Estrela'), findsOneWidget);
    },
  );

  testWidgets(
    'MyApp coordena SyncDinamicoService em resumed (com guarda isNetworkDisabled/!needsMigration e TTL) e cancela timer em paused/inactive/hidden/detached',
    (WidgetTester tester) async {
      var chamadasDinamico = 0;
      var redeDesabilitada = false;
      var relogio = DateTime.utc(2026, 12, 19, 15, 0);

      final indiceBytes =
          IndiceDinamico(geradoEm: '2026-12-19T15:00:00Z').writeToBuffer();
      final clienteFake = ClienteHttpAresta.paraTestes(
        ClienteHttpFake.comRequisicao((req) async {
          chamadasDinamico++;
          return http.Response.bytes(
            indiceBytes,
            200,
            headers: {'etag': '"etag-life-$chamadasDinamico"'},
          );
        }),
      );
      const storage = SyncStorage();
      final dirDocs = Directory('${tempDir.path}/dyn_docs')
        ..createSync(recursive: true);
      final dirTmp = Directory('${tempDir.path}/dyn_tmp')
        ..createSync(recursive: true);

      final syncDinamico = SyncDinamicoService(
        uriBase: Uri.parse('http://127.0.0.1:9999'),
        buscadorIndice: BuscadorIndiceEtag(
          client: clienteFake,
          retryDelay: Duration.zero,
        ),
        armazemArtefato: ArmazemArtefatoSha256(
          storage: storage,
          network: SyncNetwork(clienteFake, Duration.zero),
        ),
        storage: storage,
        obterDiretorioDocumentos: () async => dirDocs,
        obterDiretorioTemporario: () async => dirTmp,
        relogio: () => relogio,
        intervaloSincronizacao: const Duration(minutes: 10),
        redeDesabilitada: () async => redeDesabilitada,
      );
      addTearDown(syncDinamico.dispose);

      await tester.pumpWidget(
        MyApp(
          datasetRepo: mockRepo,
          syncService: mockSync,
          syncDinamicoService: syncDinamico,
          needsMigration: false,
          remoteConfigService: criarRemoteConfigRealTeste().servico,
          acceptedLegalVersion: kLegalVersion,
        ),
      );
      await tester.pump();

      Future<void> aguardarSyncEstabilizar() async {
        for (var i = 0; i < 40; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await tester.pump();
          if (!syncDinamico.sincronizando) break;
        }
      }

      // Retorno ao primeiro plano dispara sync dinâmico
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await aguardarSyncEstabilizar();
      expect(chamadasDinamico, equals(1));
      expect(syncDinamico.ultimaSincronizacaoEm, equals(relogio));

      // Transições curtas (< 10 min) respeitam TTL cooldown sem bater na rede novamente
      relogio = relogio.add(const Duration(minutes: 3));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await aguardarSyncEstabilizar();
      expect(chamadasDinamico, equals(1));

      // Pausa/ocultação/encerramento cancelam timer periódico (avançar 15 min não dispara!)
      for (final estadoPausa in const [
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.detached,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(estadoPausa);
        relogio = relogio.add(const Duration(minutes: 15));
        await tester.pump(const Duration(minutes: 15));
        expect(chamadasDinamico, equals(1));
      }

      // Com rede desabilitada (versão obsoleta), resumed não dispara sync
      redeDesabilitada = true;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await aguardarSyncEstabilizar();
      expect(chamadasDinamico, equals(1));

      // Rede liberada e TTL vencido -> transição paused -> resumed dispara nova rodada
      redeDesabilitada = false;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await aguardarSyncEstabilizar();
      expect(chamadasDinamico, equals(2));

      // Troca da instância de syncDinamicoService em didUpdateWidget cancela o antigo e agenda o novo
      var chamadasDinamico2 = 0;
      final clienteFake2 = ClienteHttpAresta.paraTestes(
        ClienteHttpFake.comRequisicao((req) async {
          chamadasDinamico2++;
          return http.Response.bytes(
            indiceBytes,
            200,
            headers: {'etag': '"etag-life2-$chamadasDinamico2"'},
          );
        }),
      );
      final syncDinamico2 = SyncDinamicoService(
        uriBase: Uri.parse('http://127.0.0.1:9999'),
        buscadorIndice: BuscadorIndiceEtag(
          client: clienteFake2,
          retryDelay: Duration.zero,
        ),
        armazemArtefato: ArmazemArtefatoSha256(
          storage: storage,
          network: SyncNetwork(clienteFake2, Duration.zero),
        ),
        storage: storage,
        obterDiretorioDocumentos: () async => dirDocs,
        obterDiretorioTemporario: () async => dirTmp,
        relogio: () => relogio,
        intervaloSincronizacao: const Duration(minutes: 10),
        redeDesabilitada: () async => false,
      );
      addTearDown(syncDinamico2.dispose);
      await tester.pumpWidget(
        MyApp(
          datasetRepo: mockRepo,
          syncService: mockSync,
          syncDinamicoService: syncDinamico2,
          needsMigration: false,
          remoteConfigService: criarRemoteConfigRealTeste().servico,
          acceptedLegalVersion: kLegalVersion,
        ),
      );
      await tester.pump();

      // Conclusão da migração retoma automaticamente o sync dinâmico em primeiro plano
      await tester.pumpWidget(
        MyApp(
          key: const ValueKey('app_migracao_dinamico'),
          datasetRepo: mockRepo,
          syncService: mockSync,
          syncDinamicoService: syncDinamico2,
          needsMigration: true,
          remoteConfigService: criarRemoteConfigRealTeste().servico,
          acceptedLegalVersion: kLegalVersion,
        ),
      );
      await tester.pump();
      expect(find.byType(DatabaseMigrationScreen), findsOneWidget);
      final telaMigracao = tester.widget<DatabaseMigrationScreen>(
        find.byType(DatabaseMigrationScreen),
      );
      telaMigracao.onMigrationComplete();
      await tester.pump();
      for (var i = 0; i < 40; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
        if (chamadasDinamico2 > 0 && !syncDinamico2.sincronizando) break;
      }
      expect(chamadasDinamico2, greaterThanOrEqualTo(1));

      // Corrida resumed -> paused enquanto isNetworkDisabled() aguarda NÃO reativa timer em background!
      var chamadasCorrida = 0;
      final clienteCorrida = ClienteHttpAresta.paraTestes(
        ClienteHttpFake.comRequisicao((req) async {
          chamadasCorrida++;
          return http.Response.bytes(
            indiceBytes,
            200,
            headers: {'etag': '"etag-corrida-$chamadasCorrida"'},
          );
        }),
      );
      final syncDinamicoCorrida = SyncDinamicoService(
        uriBase: Uri.parse('http://127.0.0.1:9999'),
        buscadorIndice: BuscadorIndiceEtag(
          client: clienteCorrida,
          retryDelay: Duration.zero,
        ),
        armazemArtefato: ArmazemArtefatoSha256(
          storage: storage,
          network: SyncNetwork(clienteCorrida, Duration.zero),
        ),
        storage: storage,
        obterDiretorioDocumentos: () async => dirDocs,
        obterDiretorioTemporario: () async => dirTmp,
        relogio: () => relogio,
        intervaloSincronizacao: const Duration(minutes: 10),
      );
      addTearDown(syncDinamicoCorrida.dispose);
      final completerRede = Completer<void>();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('dev.fluttercommunity.plus/package_info'),
            (call) async {
              await completerRede.future;
              return <String, dynamic>{
                'appName': 'Aresta',
                'packageName': 'com.aresta.climb',
                'version': '1.0.0',
                'buildNumber': '10',
                'buildSignature': '',
              };
            },
          );
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
              const MethodChannel('dev.fluttercommunity.plus/package_info'),
              null,
            ),
      );
      final rcRedeAtrasada = criarRemoteConfigRealTeste(softMinVersion: 1);
      final syncRedeAtrasada = SyncService(
        datasetRepository: mockRepo,
        remoteConfigService: rcRedeAtrasada.servico,
        registrarComoInstanciaGlobal: false,
      );

      await tester.pumpWidget(
        MyApp(
          key: const ValueKey('app_corrida_lifecycle'),
          datasetRepo: mockRepo,
          syncService: syncRedeAtrasada,
          syncDinamicoService: syncDinamicoCorrida,
          needsMigration: false,
          remoteConfigService: criarRemoteConfigRealTeste().servico,
          acceptedLegalVersion: kLegalVersion,
        ),
      );
      await tester.pump();
      // Inicia em paused -> dispara resumed (fica suspenso no await PackageInfo dentro de isNetworkDisabled) -> imediatamente vai para paused!
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      completerRede.complete();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(minutes: 15));
      expect(chamadasCorrida, equals(0));

      // Desmontar cancela timer sem vazar
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'MyApp não inicia agendamento periódico do SyncDinamicoService antes do aceite dos Termos e exibe confirmação de prévia retida no Cold Start',
    (WidgetTester tester) async {
      var chamadasDinamico = 0;
      const storage = SyncStorage();
      final dirDocs = Directory('${tempDir.path}/docs_termos')
        ..createSync(recursive: true);
      final dirTmp = Directory('${tempDir.path}/tmp_termos')
        ..createSync(recursive: true);
      final clienteDinamico = ClienteHttpAresta.paraTestes(
        ClienteHttpFake.comRequisicao((req) async {
          chamadasDinamico++;
          return http.Response.bytes(
            IndiceDinamico(geradoEm: '2026-12-22T10:00:00Z').writeToBuffer(),
            200,
            headers: {'etag': '"e1"'},
          );
        }),
      );
      final syncDinamico = SyncDinamicoService(
        uriBase: Uri.parse('http://127.0.0.1:9999'),
        buscadorIndice: BuscadorIndiceEtag(
          client: clienteDinamico,
          retryDelay: Duration.zero,
        ),
        armazemArtefato: ArmazemArtefatoSha256(
          storage: storage,
          network: SyncNetwork(clienteDinamico, Duration.zero),
        ),
        storage: storage,
        obterDiretorioDocumentos: () async => dirDocs,
        obterDiretorioTemporario: () async => dirTmp,
        intervaloSincronizacao: const Duration(seconds: 30),
      );
      addTearDown(syncDinamico.dispose);

      // Antes de aceitar os termos, agendamento periódico fica inativo mesmo após 45 segundos
      await tester.pumpWidget(
        MyApp(
          datasetRepo: mockRepo,
          syncService: mockSync,
          syncDinamicoService: syncDinamico,
          needsMigration: false,
          remoteConfigService: criarRemoteConfigRealTeste().servico,
          acceptedLegalVersion: 0,
          assetBundle: AssetBundleFake(textosIniciais: {
            'legal/repo/public/docs/termos-de-uso.md': '# Termos',
            'legal/repo/public/docs/politica-de-privacidade.md': '# Política',
          }),
        ),
      );
      await tester.pump(const Duration(seconds: 45));
      expect(find.byType(TermsOfUsePage), findsOneWidget);
      expect(chamadasDinamico, equals(0));

      // Ao aceitar os Termos, inicia imediatamente o SyncDinamicoService e seu agendamento periódico
      await tester.ensureVisible(find.byType(CheckboxListTile));
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pump();
      await tester.ensureVisible(find.byType(FilledButton));
      await tester.tap(find.byType(FilledButton));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 60)),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(chamadasDinamico, greaterThanOrEqualTo(1));
      // Drena o timer de 3s do NetworkFeedbackTrigger disparado pelo syncIndex inicial
      await tester.pump(const Duration(seconds: 4));
    },
  );

  testWidgets(
    'MyApp exibe ModalConfirmacaoPreviaExperimental pós-frame quando linkPreviaPendenteConfirmacao vem retido do Cold Start',
    (WidgetTester tester) async {
      final uriPrevia = Uri.parse('https://previa.arestaclimb.com/k9x2-p83a');
      await tester.pumpWidget(
        MyApp(
          datasetRepo: mockRepo,
          syncService: mockSync,
          needsMigration: false,
          remoteConfigService: criarRemoteConfigRealTeste().servico,
          acceptedLegalVersion: kLegalVersion,
          resolucaoInicialColdStart: Future.value(
            ResultadoResolucaoColdStart(
              treeController: TreeNavigationController(),
              linkInicialProcessado: uriPrevia,
              linkPreviaPendenteConfirmacao: uriPrevia,
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump();

      expect(
        find.byKey(const Key('btn_cancelar_previa_experimental')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const Key('btn_cancelar_previa_experimental')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(mockEditor.isExperimentalMode.value, isFalse);
    },
  );

  testWidgets(
    'MyApp fecha primeiramente o BetterFeedback ao acionar Voltar sem desempilhar DialogRoute subjacente no appNavigatorKey',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MyApp(
          datasetRepo: mockRepo,
          syncService: mockSync,
          needsMigration: false,
          remoteConfigService: criarRemoteConfigRealTeste().servico,
          acceptedLegalVersion: kLegalVersion,
        ),
      );
      await tester.pump();
      await tester.pump();

      final ctxRaiz = appNavigatorKey.currentContext!;
      late BuildContext ctxDialogo;
      unawaited(
        showDialog<void>(
          context: ctxRaiz,
          builder: (dCtx) {
            ctxDialogo = dCtx;
            return const AlertDialog(title: Text('Dialogo Sob Feedback'));
          },
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Dialogo Sob Feedback'), findsOneWidget);

      BetterFeedback.of(ctxDialogo).show((_) {});
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(BetterFeedback.of(ctxDialogo).isVisible, isTrue);

      // 1º Voltar: fecha apenas o BetterFeedback, preservando o DialogRoute aberto!
      final tratouFeedback = await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(tratouFeedback, isTrue);
      expect(BetterFeedback.of(ctxDialogo).isVisible, isFalse);
      expect(find.text('Dialogo Sob Feedback'), findsOneWidget);

      // 2º Voltar: agora sim fecha o DialogRoute subjacente
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Dialogo Sob Feedback'), findsNothing);
    },
  );

  testWidgets(
    'MyApp fecha BetterFeedback antes de PaginaExcluirConta (rootNavigator) e preserva o nó da árvore ao fechar PaginaExcluirConta',
    (WidgetTester tester) async {
      final controller = TreeNavigationController();
      controller.navigateTo(const PerfilNode(HomeNode()));

      await tester.pumpWidget(
        MyApp(
          datasetRepo: mockRepo,
          syncService: mockSync,
          needsMigration: false,
          remoteConfigService: criarRemoteConfigRealTeste().servico,
          acceptedLegalVersion: kLegalVersion,
          resolucaoInicialColdStart: Future.value(
            ResultadoResolucaoColdStart(treeController: controller),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final ctxRaiz = appNavigatorKey.currentContext!;
      unawaited(
        abrirPaginaExcluirConta(
          ctxRaiz,
          nomePublico: 'Mariana',
          aoExecutarExclusao: () async => null,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(PaginaExcluirConta), findsOneWidget);

      final ctxExcluir = tester.element(find.byType(PaginaExcluirConta));
      BetterFeedback.of(ctxExcluir).show((_) {});
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(BetterFeedback.of(ctxExcluir).isVisible, isTrue);

      // 1º Voltar fecha apenas o BetterFeedback sem fechar PaginaExcluirConta
      expect(await tester.binding.handlePopRoute(), isTrue);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(BetterFeedback.of(ctxExcluir).isVisible, isFalse);
      expect(find.byType(PaginaExcluirConta), findsOneWidget);
      expect(controller.currentNode, isA<PerfilNode>());

      // 2º Voltar fecha apenas PaginaExcluirConta preservando PerfilNode na árvore
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(PaginaExcluirConta), findsNothing);
      expect(controller.currentNode, isA<PerfilNode>());
    },
  );

  testWidgets(
    'MyApp fecha modal raiz e bloqueia handlePopRoute ao entrar em carência mantendo TreeNavigationController vivo até o cancelamento',
    (WidgetTester tester) async {
      await ControladorIdiomaApp.garantirFormatacaoDatasInicializada();
      final prefs = await SharedPreferences.getInstance();
      final repoCaderneta = RepositorioCadernetaLocal(preferencias: prefs);
      await repoCaderneta.inicializar();
      final auth = await criarAutenticacaoRealTeste(
        repositorio: repoCaderneta,
        instalarComoInstanciaGlobal: true,
      );
      addTearDown(() {
        ServicoAutenticacaoLocal.redefinirParaTestes();
        RepositorioCadernetaLocal.instancia = null;
        ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
      });

      await auth.servico.entrarComGoogle();

      final controllerColdStart = TreeNavigationController();
      final pico = Pico()
        ..nome = 'Pico Carência'
        ..setoresOuGrupos.add(
          SetorOuGrupo()
            ..setor = (ArquivoSetor()
              ..conteudo = (Setor()
                ..uid = 'sCarencia12345'
                ..nome = 'Setor Carência')),
        );
      final croqui = Croqui()
        ..id = 'br_mg_pico_carencia'
        ..uid = 'pCarencia12345'
        ..picos.add(pico);
      mockRepo.activeDataset.value = TopoDataset(
        picosBaixados: [
          {
            'id': 'br_mg_pico_carencia',
            'data': {'pico': pico, 'croqui': croqui},
          },
        ],
        picosDisponiveis: [],
      );
      const setorNode = SetorNode(
        setorNome: 'Setor Carência',
        cragId: 'br_mg_pico_carencia',
        parent: PicoNode(
          cragId: 'br_mg_pico_carencia',
          parent: HomeNode(),
        ),
      );
      controllerColdStart.navigateTo(setorNode);

      final completerColdStart = Completer<ResultadoResolucaoColdStart>();
      await tester.pumpWidget(
        MyApp(
          datasetRepo: mockRepo,
          syncService: mockSync,
          needsMigration: false,
          remoteConfigService: criarRemoteConfigRealTeste().servico,
          acceptedLegalVersion: kLegalVersion,
          resolucaoInicialColdStart: completerColdStart.future,
        ),
      );
      await tester.pump();
      completerColdStart.complete(
        ResultadoResolucaoColdStart(treeController: controllerColdStart),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(SetorPage), findsOneWidget);

      // Abre um diálogo raiz sobre o Navigator principal antes de entrar em carência
      unawaited(
        showDialog<void>(
          context: appNavigatorKey.currentContext!,
          builder: (_) => const AlertDialog(title: Text('Modal Raiz Aberto')),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Modal Raiz Aberto'), findsOneWidget);

      // Conta entra em carência remotamente
      final dataCarencia = DateTime.utc(2026, 12, 31, 4, 0);
      await repoCaderneta.salvarPerfil(
        repoCaderneta.obterPerfil().copyWith(exclusaoAgendadaEm: dataCarencia),
      );
      await tester.pumpAndSettle();

      // Modal raiz foi fechado (popUntil(isFirst)) e portão bloqueante está ativo
      expect(find.text('Modal Raiz Aberto'), findsNothing);
      expect(find.byType(PaginaContaExclusaoAgendada), findsOneWidget);

      // Botão voltar do SO não fecha o portão nem altera o nó oculto da árvore
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(PaginaContaExclusaoAgendada), findsOneWidget);
      expect(controllerColdStart.currentNode, equals(setorNode));

      // Cancelar exclusão restaura a navegação preservando o TreeNavigationController sem crash
      await tester.drag(
        find.descendant(
          of: find.byType(PaginaContaExclusaoAgendada),
          matching: find.byType(SingleChildScrollView),
        ),
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('btn_cancelar_exclusao_agendada')));
      await tester.pumpAndSettle();

      expect(find.byType(PaginaContaExclusaoAgendada), findsNothing);
      expect(find.byType(SetorPage), findsOneWidget);
      expect(controllerColdStart.currentNode, equals(setorNode));
    },
  );

  testWidgets(
    'MyApp exibe AppVersionHardBlockScreen acima do portão bloqueante de carência e sincroniza idioma quando fora da carência',
    (WidgetTester tester) async {
      await ControladorIdiomaApp.garantirFormatacaoDatasInicializada();
      final prefs = await SharedPreferences.getInstance();
      final repoCaderneta = RepositorioCadernetaLocal(preferencias: prefs);
      await repoCaderneta.inicializar();
      final auth = await criarAutenticacaoRealTeste(
        repositorio: repoCaderneta,
        backend: BackendAuthHttpFake(
          exclusaoAgendadaEm: DateTime.utc(2026, 12, 31, 4, 0),
        ),
        instalarComoInstanciaGlobal: true,
      );
      addTearDown(() {
        ServicoAutenticacaoLocal.redefinirParaTestes();
        RepositorioCadernetaLocal.instancia = null;
        ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
      });

      await auth.servico.entrarComGoogle();

      // 1. Hard Block (hardMinVersion = 999 > buildNumber 10) tem precedência sobre carência
      await tester.pumpWidget(
        MyApp(
          datasetRepo: mockRepo,
          syncService: mockSync,
          needsMigration: false,
          remoteConfigService: criarRemoteConfigRealTeste(hardMinVersion: 999).servico,
          acceptedLegalVersion: kLegalVersion,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AppVersionHardBlockScreen), findsOneWidget);
      expect(find.byType(PaginaContaExclusaoAgendada), findsNothing);

      // 2. Sem Hard Block e após cancelar carência, alteração de idioma sincroniza idioma_preferido
      await auth.servico.cancelarExclusaoConta();
      await tester.pumpWidget(
        MyApp(
          key: const ValueKey('app_sync_idioma'),
          datasetRepo: mockRepo,
          syncService: mockSync,
          needsMigration: false,
          remoteConfigService: criarRemoteConfigRealTeste().servico,
          acceptedLegalVersion: kLegalVersion,
        ),
      );
      await tester.pump();

      ControladorIdiomaApp.instancia.definirIdiomaEmMemoria(IdiomaApp.ingles);
      await tester.pump(const Duration(milliseconds: 350));
      expect(auth.backend.idiomasSincronizados, equals(<String>['en']));

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'main() executa bootstrap completo (Workmanager, Firebase, debounce de modo, Cold Start e runApp) nos fluxos normal e de migração',
    (WidgetTester tester) async {
      final workmanagerFake = WorkmanagerFake();
      var firebaseInicializado = 0;
      Widget? widgetExecutado;
      final clienteHttp = ClienteHttpAresta.paraTestes(
        ClienteHttpFake.comRequisicao((_) async => http.Response('', 304)),
      );

      SharedPreferences.setMockInitialValues({
        'accepted_legal_version': kLegalVersion,
        'cached_data_version': NetworkConstants.kDataVersion,
      });

      app_main.configuracaoBootstrapParaTestes = ConfiguracaoBootstrapApp(
        workmanager: workmanagerFake,
        executarApp: (w) => widgetExecutado = w,
        inicializarFirebase: () async => firebaseInicializado++,
        clienteHttp: clienteHttp,
        assetBundle: AssetBundleFake(),
        duracaoDebounceModo: Duration.zero,
        dsnSentry: '',
      );
      addTearDown(() {
        app_main.configuracaoBootstrapParaTestes = null;
      });

      await tester.runAsync(() async {
        await app_main.main();
        final app = widgetExecutado! as MyApp;
        // Exercita o ouvinte onModeChange com debounce determinístico (disparo duplo cobre cancel())
        app.datasetRepo.editorDeCroqui.editorUrl.value = 'http://192.168.1.8:8080';
        app.datasetRepo.editorDeCroqui.editorUrl.value = 'http://192.168.1.9:8080';
        await Future<void>.delayed(const Duration(milliseconds: 20));
        await app.resolucaoInicialColdStart;
        await app.syncService.tarefaMidiasEmSegundoPlano;
        app.syncDinamicoService?.pararAgendamentoPeriodico();
      });

      expect(workmanagerFake.chamadasInitialize, equals(1));
      expect(firebaseInicializado, equals(1));
      expect(widgetExecutado, isA<MyApp>());
      final appNormal = widgetExecutado! as MyApp;
      expect(appNormal.needsMigration, isFalse);
      expect(appNormal.acceptedLegalVersion, equals(kLegalVersion));
      expect(appNormal.resolucaoInicialColdStart, isNotNull);
      expect(appNormal.emRoboLoja, isFalse);

      // Fluxo em Firebase Test Lab / Smoke CI: propaga emRoboLoja == true para MyApp
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(kCanalCicloVidaNativo, (call) async {
        if (call.method == 'estaEmFirebaseTestLab') return true;
        return null;
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(kCanalCicloVidaNativo, null);
      });
      widgetExecutado = null;
      await tester.runAsync(() async {
        await app_main.main();
        final appRobo = widgetExecutado! as MyApp;
        await appRobo.resolucaoInicialColdStart;
        await appRobo.syncService.tarefaMidiasEmSegundoPlano;
        appRobo.syncDinamicoService?.pararAgendamentoPeriodico();
      });
      final appRobo = widgetExecutado! as MyApp;
      expect(appRobo.emRoboLoja, isTrue);

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(kCanalCicloVidaNativo, null);

      // Fluxo com migração pendente: resolucaoInicialColdStart permanece nulo
      SharedPreferences.setMockInitialValues({
        'accepted_legal_version': kLegalVersion,
        'cached_data_version': 0,
      });
      widgetExecutado = null;
      await tester.runAsync(() async {
        await app_main.main();
        final appMigracao = widgetExecutado! as MyApp;
        await appMigracao.syncService.tarefaMidiasEmSegundoPlano;
        appMigracao.syncDinamicoService?.pararAgendamentoPeriodico();
      });
      final appMigracao = widgetExecutado! as MyApp;
      expect(appMigracao.needsMigration, isTrue);
      expect(appMigracao.resolucaoInicialColdStart, isNull);
    },
  );

  testWidgets(
    'MyApp.didUpdateWidget substitui agendamento periódico, transfere listener do editor e respeita termos/migração/lifecycle',
    (WidgetTester tester) async {
      var ticksA = 0;
      var ticksB = 0;
      final dinamicoA = SyncDinamicoService(
        intervaloSincronizacao: const Duration(milliseconds: 50),
        redeDesabilitada: () async {
          ticksA++;
          return true;
        },
      );
      final dinamicoB = SyncDinamicoService(
        intervaloSincronizacao: const Duration(milliseconds: 50),
        redeDesabilitada: () async {
          ticksB++;
          return true;
        },
      );
      addTearDown(() {
        dinamicoA.pararAgendamentoPeriodico();
        dinamicoB.pararAgendamentoPeriodico();
      });

      // 1. Com termos aceitos e sem migração -> agendamento periódico de dinamicoA dispara normalmente
      await tester.pumpWidget(
        MyApp(
          datasetRepo: mockRepo,
          syncService: mockSync,
          syncDinamicoService: dinamicoA,
          needsMigration: false,
          remoteConfigService: criarRemoteConfigRealTeste().servico,
          acceptedLegalVersion: kLegalVersion,
        ),
      );
      await tester.pump(const Duration(milliseconds: 60));
      expect(ticksA, greaterThanOrEqualTo(1));
      expect(ticksB, equals(0));

      // Reconstruir com o MESMO dinamicoA e MESMO editorDeCroqui mantém agendamento e listener intactos
      final ticksAAntesRebuildMesmo = ticksA;
      await tester.pumpWidget(
        MyApp(
          datasetRepo: mockRepo,
          syncService: mockSync,
          syncDinamicoService: dinamicoA,
          needsMigration: false,
          remoteConfigService: criarRemoteConfigRealTeste().servico,
          acceptedLegalVersion: kLegalVersion,
        ),
      );
      await tester.pump(const Duration(milliseconds: 60));
      expect(ticksA, greaterThan(ticksAAntesRebuildMesmo));

      // 2. Trocar para outroRepo + dinamicoB para dinamicoA e inicia dinamicoB
      final outroEditor = EditorDeCroqui();
      final outroRepo = DatasetRepository(editorDeCroqui: outroEditor);
      await tester.pumpWidget(
        MyApp(
          datasetRepo: outroRepo,
          syncService: mockSync,
          syncDinamicoService: dinamicoB,
          needsMigration: false,
          remoteConfigService: criarRemoteConfigRealTeste().servico,
          acceptedLegalVersion: kLegalVersion,
        ),
      );
      final ticksAAposTroca = ticksA;
      await tester.pump(const Duration(milliseconds: 60));
      expect(ticksA, equals(ticksAAposTroca));
      expect(ticksB, greaterThanOrEqualTo(1));

      // Sessão expirada no editor antigo não abre diálogo; no novo editor abre
      mockRepo.editorDeCroqui.notificadorSessaoExpirada.value++;
      await tester.pump();
      expect(find.byType(AlertDialog), findsNothing);
      outroEditor.notificadorSessaoExpirada.value++;
      await tester.pump();
      expect(find.byType(AlertDialog), findsOneWidget);

      // 3. Em paused, não dispara agendamento e ao trocar serviço em background não reativa timer
      final ticksBAntesPausa = ticksB;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump(const Duration(milliseconds: 60));
      expect(ticksB, equals(ticksBAntesPausa));

      var ticksC = 0;
      final dinamicoC = SyncDinamicoService(
        intervaloSincronizacao: const Duration(milliseconds: 50),
        redeDesabilitada: () async {
          ticksC++;
          return true;
        },
      );
      addTearDown(dinamicoC.pararAgendamentoPeriodico);
      await tester.pumpWidget(
        MyApp(
          datasetRepo: outroRepo,
          syncService: mockSync,
          syncDinamicoService: dinamicoC,
          needsMigration: false,
          remoteConfigService: criarRemoteConfigRealTeste().servico,
          acceptedLegalVersion: kLegalVersion,
        ),
      );
      await tester.pump(const Duration(milliseconds: 60));
      expect(ticksC, equals(0));

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'MyApp não registra Cold Start Home nem inicia sync dinâmico quando há migração pendente, termos não aceitos ou deep link inicial',
    (WidgetTester tester) async {
      final telemetriaFake = TelemetriaServiceFake();
      TelemetryService.instance = telemetriaFake;
      ServicoPerformance.resetarParaTestes();
      addTearDown(() {
        ServicoPerformance.resetarParaTestes();
        TelemetryService.resetForTesting();
      });

      // 1. Migração pendente com termos aceitos -> não agenda sync dinâmico nem marca Cold Start Home
      var ticksMigracao = 0;
      final dinMigracao = SyncDinamicoService(
        intervaloSincronizacao: const Duration(milliseconds: 50),
        redeDesabilitada: () async {
          ticksMigracao++;
          return true;
        },
      );
      addTearDown(dinMigracao.pararAgendamentoPeriodico);

      await tester.pumpWidget(
        MyApp(
          key: const ValueKey('app_migracao_pendente'),
          datasetRepo: mockRepo,
          syncService: mockSync,
          syncDinamicoService: dinMigracao,
          needsMigration: true,
          remoteConfigService: criarRemoteConfigRealTeste().servico,
          acceptedLegalVersion: kLegalVersion,
        ),
      );
      await tester.pump(const Duration(milliseconds: 70));
      expect(ticksMigracao, equals(0));
      // Mesmo após pausar/retomar ou trocar o syncDinamicoService durante migração pendente, não inicia agendamento
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump(const Duration(milliseconds: 70));
      expect(ticksMigracao, equals(0));

      var ticksMigracaoTroca = 0;
      final dinMigracaoTroca = SyncDinamicoService(
        intervaloSincronizacao: const Duration(milliseconds: 50),
        redeDesabilitada: () async {
          ticksMigracaoTroca++;
          return true;
        },
      );
      addTearDown(dinMigracaoTroca.pararAgendamentoPeriodico);
      await tester.pumpWidget(
        MyApp(
          key: const ValueKey('app_migracao_pendente'),
          datasetRepo: mockRepo,
          syncService: mockSync,
          syncDinamicoService: dinMigracaoTroca,
          needsMigration: true,
          remoteConfigService: criarRemoteConfigRealTeste().servico,
          acceptedLegalVersion: kLegalVersion,
        ),
      );
      await tester.pump(const Duration(milliseconds: 70));
      expect(ticksMigracaoTroca, equals(0));
      expect(
        ServicoPerformance.instancia.tracesRegistradas.where(
          (trace) => trace.nome == 'cold_start_home',
        ),
        isEmpty,
      );

      // 2. Termos não aceitos sem migração -> não agenda sync dinâmico nem marca Cold Start Home
      var ticksSemTermos = 0;
      final dinSemTermos = SyncDinamicoService(
        intervaloSincronizacao: const Duration(milliseconds: 50),
        redeDesabilitada: () async {
          ticksSemTermos++;
          return true;
        },
      );
      addTearDown(dinSemTermos.pararAgendamentoPeriodico);

      await tester.pumpWidget(
        MyApp(
          key: const ValueKey('app_sem_termos'),
          datasetRepo: mockRepo,
          syncService: mockSync,
          syncDinamicoService: dinSemTermos,
          needsMigration: false,
          remoteConfigService: criarRemoteConfigRealTeste().servico,
          acceptedLegalVersion: 0,
        ),
      );
      await tester.pump(const Duration(milliseconds: 70));
      expect(ticksSemTermos, equals(0));
      expect(
        ServicoPerformance.instancia.tracesRegistradas.where(
          (trace) => trace.nome == 'cold_start_home',
        ),
        isEmpty,
      );

      // 3. Cold Start resolvido com deep link inicial -> não registra Cold Start Home
      ServicoPerformance.resetarParaTestes();
      telemetriaFake.clear();
      await tester.pumpWidget(
        MyApp(
          key: const ValueKey('app_cold_start_deeplink'),
          datasetRepo: mockRepo,
          syncService: mockSync,
          needsMigration: false,
          remoteConfigService: criarRemoteConfigRealTeste().servico,
          acceptedLegalVersion: kLegalVersion,
          resolucaoInicialColdStart: Future.value(
            ResultadoResolucaoColdStart(
              treeController: TreeNavigationController(),
              linkInicialProcessado: Uri.parse('https://arestaclimb.com/croquis/pico_1'),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(
        ServicoPerformance.instancia.tracesRegistradas.where(
          (trace) => trace.nome == 'cold_start_home',
        ),
        isEmpty,
      );

      // 4. Cold Start resolvido sem deep link e com termos aceitos -> registra Cold Start Home
      ServicoPerformance.resetarParaTestes();
      telemetriaFake.clear();
      await tester.pumpWidget(
        MyApp(
          key: const ValueKey('app_cold_start_home_ok'),
          datasetRepo: mockRepo,
          syncService: mockSync,
          needsMigration: false,
          remoteConfigService: criarRemoteConfigRealTeste().servico,
          acceptedLegalVersion: kLegalVersion,
          resolucaoInicialColdStart: Future.value(
            ResultadoResolucaoColdStart(
              treeController: TreeNavigationController(),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(
        ServicoPerformance.instancia.tracesRegistradas.where(
          (trace) => trace.nome == 'cold_start_home',
        ),
        hasLength(1),
      );

      // 5. Sem resolucaoInicialColdStart (null), mas com termos aceitos e sem migração -> registra Cold Start Home
      ServicoPerformance.resetarParaTestes();
      await tester.pumpWidget(
        MyApp(
          key: const ValueKey('app_cold_start_direto_ok'),
          datasetRepo: mockRepo,
          syncService: mockSync,
          needsMigration: false,
          remoteConfigService: criarRemoteConfigRealTeste().servico,
          acceptedLegalVersion: kLegalVersion,
        ),
      );
      await tester.pump();
      expect(
        ServicoPerformance.instancia.tracesRegistradas.where(
          (trace) => trace.nome == 'cold_start_home',
        ),
        hasLength(1),
      );

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  group('Carregamento inicial da Home e bloqueio suave de versão', () {
    testWidgets('Teste de carregamento da Home page', (
      WidgetTester tester,
    ) async {
      final editorDeCroqui = EditorDeCroqui();
      final testRepo = DatasetRepository(editorDeCroqui: editorDeCroqui);
      final testSync = SyncService(datasetRepository: testRepo);

      testRepo.activeDataset.value = ConjuntoDadosCroqui(
        picosDisponiveis: [],
        picosBaixados: [],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: testRepo,
              syncService: testSync,
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byKey(const Key('btn_home_perfil')), findsNothing);
      expect(find.byKey(const Key('btn_nav_perfil')), findsOneWidget);
    });

    testWidgets(
      'MyApp reage a didChangeLocales do Android 13+ em runtime sem sobrescrever preferência explícita salva',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});
        ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
        addTearDown(() {
          tester.binding.platformDispatcher.clearLocalesTestValue();
          ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
        });

        await tester.pumpWidget(
          MyApp(
            datasetRepo: mockRepo,
            syncService: mockSync,
            needsMigration: false,
            remoteConfigService: criarRemoteConfigRealTeste().servico,
            acceptedLegalVersion: kLegalVersion,
          ),
        );
        await tester.pump();

        // Sem preferência manual: troca de locale no SO atualiza idioma em runtime (ex.: Italiano -> Árabe)
        tester.binding.platformDispatcher.localesTestValue = const [
          Locale('it', 'IT'),
        ];
        await tester.pump();
        expect(ControladorIdiomaApp.instancia.idiomaAtual, IdiomaApp.italiano);
        expect(
          tester.widget<MaterialApp>(find.byType(MaterialApp)).locale,
          IdiomaApp.italiano.locale,
        );

        // Após preferência manual explícita no app: mudanças do SO não sobrescrevem o idioma escolhido
        await ControladorIdiomaApp.instancia.definirIdioma(IdiomaApp.japones);
        await tester.pump();
        tester.binding.platformDispatcher.localesTestValue = const [
          Locale('es', 'ES'),
        ];
        await tester.pump();
        expect(ControladorIdiomaApp.instancia.idiomaAtual, IdiomaApp.japones);
      },
    );

    testWidgets(
      'Botão de sync mostra aviso quando aplicativo está obsoleto (soft block)',
      (WidgetTester tester) async {
        PackageInfo.setMockInitialValues(
          appName: 'Aresta',
          packageName: 'com.aresta.climb',
          version: '1.0.0',
          buildNumber: '10',
          buildSignature: '',
        );

        final remoteReal =
            criarRemoteConfigRealTeste(softMinVersion: 11).servico;

        final editorDeCroqui = EditorDeCroqui();
        final testRepo = DatasetRepository(editorDeCroqui: editorDeCroqui);
        final testSync = SyncService(
          datasetRepository: testRepo,
          remoteConfigService: remoteReal,
        );
        testSync.syncStatus.value = SyncStatus.updated;

        testRepo.activeDataset.value = ConjuntoDadosCroqui(
          picosDisponiveis: [],
          picosBaixados: [
            {
              'id': 'pico_teste',
              'nome': 'Pico Teste',
              'local': 'Local Teste',
              'imagem_capa': '',
            },
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            home: MeusCroquisPage(
              viewModel: MeusCroquisViewModel(
                datasetRepo: testRepo,
                syncService: testSync,
              ),
            ),
          ),
        );
        await tester.pump();

        final syncButton = find.byIcon(Icons.sync);
        expect(syncButton, findsOneWidget);

        await tester.tap(syncButton);
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        expect(
          find.text(
            'Sua versão do Aresta está desatualizada. Atualize para continuar baixando croquis.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'MyApp drena a fila de feedbacks ao retornar ao primeiro plano (AppLifecycleState.resumed) mesmo sem SyncDinamicoService',
      (WidgetTester tester) async {
        AppCheckService.instance.debugAppCheck = FirebaseAppCheckFake(
          tokenParaRetornar: null,
        );
        addTearDown(() => AppCheckService.instance.debugAppCheck = null);

        await tester.pumpWidget(
          MyApp(
            datasetRepo: mockRepo,
            syncService: mockSync,
            syncDinamicoService: null,
            needsMigration: false,
            remoteConfigService: criarRemoteConfigRealTeste().servico,
            acceptedLegalVersion: kLegalVersion,
          ),
        );
        await tester.pump();

        // Cria feedback pendente após a abertura inicial (app_startup)
        final filaDir = Directory('${tempDir.path}/feedback_queue')
          ..createSync(recursive: true);
        final arquivoFeedback = File('${filaDir.path}/resumed-uuid.json')
          ..writeAsStringSync(
            jsonEncode({
              'description': 'Feedback retido para resumed',
              'metadata': {
                'os': 'android',
                'feedbackId': 'resumed-uuid',
              },
              'timestamp': DateTime.now().toIso8601String(),
            }),
          );

        mockTelemetry.clear();
        await tester.runAsync(() async {
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.paused,
          );
          await Future<void>.delayed(const Duration(milliseconds: 30));
          expect(
            arquivoFeedback.existsSync(),
            isTrue,
            reason: 'AppLifecycleState.paused não deve drenar a fila de feedbacks',
          );
          expect(
            mockTelemetry.recordedEventEntries.any(
              (e) =>
                  e['evento'] == 'acao_feedback' &&
                  (e['parametros'] as Map<String, dynamic>)['dispatcher'] ==
                      'app_resumed',
            ),
            isFalse,
          );

          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.resumed,
          );

          final prazo = DateTime.now().add(const Duration(seconds: 3));
          while (arquivoFeedback.existsSync() && DateTime.now().isBefore(prazo)) {
            await Future<void>.delayed(const Duration(milliseconds: 10));
          }
        });

        expect(arquivoFeedback.existsSync(), isFalse);
        expect(
          mockTelemetry.recordedEventEntries.any(
            (e) =>
                e['evento'] == 'acao_feedback' &&
                (e['parametros'] as Map<String, dynamic>)['dispatcher'] ==
                    'app_resumed',
          ),
          isTrue,
        );

        // Desmonta o widget raiz para cancelar timers de debounce de conectividade
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 4));
      },
    );

    testWidgets(
      'registra dia de uso do app na inicialização e em AppLifecycleState.resumed (mesmo sem syncDinamicoService) e aguarda aceite de Termos',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        var diaAtual = DateTime(2026, 12, 10, 9, 0);
        final armazenamento = ArmazenamentoAvaliacaoLoja(
          relogioLocal: () => diaAtual,
        );
        OrquestradorAvaliacaoLoja.instancia = OrquestradorAvaliacaoLoja(
          armazenamento: armazenamento,
          relogioLocal: () => diaAtual,
          relogioUtc: () => diaAtual.toUtc(),
          emAmbienteTesteOverride: true,
        );

        final rc = criarRemoteConfigRealTeste().servico;

        // 1. Sem aceite dos Termos, nem initState nem resumed devem registrar dia de uso
        await tester.pumpWidget(
          MyApp(
            datasetRepo: mockRepo,
            syncService: mockSync,
            syncDinamicoService: null,
            needsMigration: false,
            remoteConfigService: rc,
            acceptedLegalVersion: 0,
          ),
        );
        await tester.pump();
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.runAsync(() async {
          await pumpEventQueue();
        });
        var estado = await tester.runAsync(() => armazenamento.carregarEstado());
        expect(estado!.diasUsoApp, isEmpty);

        // Desmonta antes de montar instância com Termos aceitos
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 4));

        // 2. Com Termos aceitos e sem migração pendente, initState registra Dia 1 e resumed registra Dia 2
        await tester.pumpWidget(
          MyApp(
            datasetRepo: mockRepo,
            syncService: mockSync,
            syncDinamicoService: null,
            needsMigration: false,
            remoteConfigService: rc,
            acceptedLegalVersion: kLegalVersion,
          ),
        );
        await tester.pump();
        await tester.runAsync(() async {
          await pumpEventQueue();
        });

        estado = await tester.runAsync(() => armazenamento.carregarEstado());
        expect(estado!.diasUsoApp, ['2026-12-10']);

        diaAtual = DateTime(2026, 12, 11, 14, 0);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.runAsync(() async {
          await pumpEventQueue();
        });

        estado = await tester.runAsync(() => armazenamento.carregarEstado());
        expect(estado!.diasUsoApp, ['2026-12-10', '2026-12-11']);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 4));
      },
    );
  });
}


