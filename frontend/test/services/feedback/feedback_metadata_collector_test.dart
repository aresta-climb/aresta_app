// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/navigation/arvore_navegacao.dart';
import 'package:frontend/navigation/wrapper_navegacao_arvore.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/feedback/feedback_metadata_collector.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/aresta_api/proto/generated/indice.pb.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('FeedbackMetadataCollector', () {
    test('coleta todos os metadados com sucesso', () async {
      final dispositivoAndroid = AndroidDeviceInfo.setMockInitialValues(
        version: AndroidBuildVersion.setMockInitialValues(
          codename: 'REL',
          incremental: '1234',
          previewSdkInt: 0,
          release: '13',
          sdkInt: 33,
        ),
        board: 'exynos',
        bootloader: 'G991BXX',
        brand: 'Samsung',
        device: 'o1s',
        display: 'TP1A.220624.014',
        fingerprint: 'samsung/o1s/o1s:13',
        hardware: 'exynos2100',
        host: 'SWDD',
        id: 'TP1A.220624.014',
        manufacturer: 'Samsung',
        model: 'SM-G991B',
        product: 'o1sxeea',
        name: 'Galaxy S21',
        supported32BitAbis: const ['armeabi-v7a'],
        supported64BitAbis: const ['arm64-v8a'],
        supportedAbis: const ['arm64-v8a', 'armeabi-v7a'],
        tags: 'release-keys',
        time: 0,
        type: 'user',
        isPhysicalDevice: true,
        freeDiskSize: 1024,
        totalDiskSize: 4096,
        systemFeatures: const [],
        isLowRamDevice: false,
        physicalRamSize: 8192,
        availableRamSize: 4096,
      );

      final collector = FeedbackMetadataCollector(
        getAppInstanceIdOverride: () async => 'test_instance_id',
        getPackageInfoOverride: () async => PackageInfo(
          appName: 'Test App',
          packageName: 'com.test',
          version: '1.2.3',
          buildNumber: '10',
        ),
        getOSOverride: () => 'android',
        getNavigationTreeOverride: () => 'HomeNode -> SettingsNode',
        getDeviceInfoOverride: () async => dispositivoAndroid,
        getConnectivityOverride: () async => [ConnectivityResult.wifi],
        getTimestampOverride: () => DateTime.utc(2026, 6, 16, 12, 0, 0),
      );

      final metadata = await collector.collect();

      expect(metadata.appInstanceId, 'test_instance_id');
      expect(metadata.os, 'android');
      expect(metadata.osVersion, '13');
      expect(metadata.deviceModel, 'Samsung SM-G991B');
      expect(metadata.appVersion, '1.2.3');
      expect(metadata.navigationTree, 'HomeNode -> SettingsNode');
      expect(metadata.screenSize, 'unknown'); // O teste não passa context
      expect(
        metadata.deviceOrientation,
        'unknown',
      ); // O teste não passa context
      expect(metadata.isDarkMode, 'unknown'); // O teste não passa context
      expect(metadata.connectivity, 'wifi');
      expect(
        metadata.submittedAt,
        '16 de junho de 2026 às 09:00:00 (GMT-3)',
      );
      expect(metadata.submittedAtTimestamp, '2026-06-16T09:00:00.000-03:00');
    });

    test('usa valores padrão caso haja falha ou nulos na coleta', () async {
      final collector = FeedbackMetadataCollector(
        getAppInstanceIdOverride: () async => null,
        getPackageInfoOverride: () async => throw Exception('error'),
        getOSOverride: () => throw Exception('error'),
        getNavigationTreeOverride: () => '',
        getDeviceInfoOverride: () async => throw Exception('error'),
        getConnectivityOverride: () async => throw Exception('error'),
        getTimestampOverride: () => throw Exception('error'),
      );

      final metadata = await collector.collect();

      expect(metadata.appInstanceId, 'unknown');
      expect(metadata.os, '');
      expect(metadata.osVersion, 'unknown');
      expect(metadata.deviceModel, 'unknown');
      expect(metadata.appVersion, 'unknown');
      expect(metadata.navigationTree, 'unknown');
      expect(metadata.screenSize, 'unknown');
      expect(metadata.deviceOrientation, 'unknown');
      expect(metadata.isDarkMode, 'unknown');
      expect(metadata.connectivity, 'unknown');
      expect(metadata.submittedAt, 'unknown');
      expect(metadata.submittedAtTimestamp, 'unknown');
    });

    test('aplica globalActiveNodeOverride corretamente', () async {
      FeedbackMetadataCollector.globalActiveNodeOverride = 'NodeSubstituto';

      final collector = FeedbackMetadataCollector(
        getAppInstanceIdOverride: () async => '123',
        getNavigationTreeOverride: () => 'HomeNode -> OriginalNode',
      );

      final metadata = await collector.collect();
      expect(
        metadata.navigationTree,
        'HomeNode -> NodeSubstituto',
      ); // Como o node tree é uma string fixa, o nosso mock é simples

      FeedbackMetadataCollector.globalActiveNodeOverride = null;
    });

    test('gera caminho canônico mais curto para nós profundos de navegação', () {
      final viaNode = ViaNode(
        cragId: 'bau',
        setorNome: 'Falésia Central',
        grupoNome: 'Bloco A',
        escaladaNome: 'Via Láctea',
        parent: HomeNode(),
      );

      expect(
        viaNode.obterCaminhoCurto(),
        'Início -> Pico (bau) -> Grupo (Bloco A) -> Setor (Falésia Central) -> Via (Via Láctea)',
      );

      final setorSemGrupo = SetorNode(
        cragId: 'bau',
        setorNome: 'Falésia Sul',
        parent: HomeNode(),
      );

      expect(
        setorSemGrupo.obterCaminhoCurto(),
        'Início -> Pico (bau) -> Setor (Falésia Sul)',
      );
    });

    test('coleta modelo e versão de dispositivos iOS via override e trata plataforma padrão Android/iOS/desktop', () async {
      final dispositivoIos = IosDeviceInfo.setMockInitialValues(
        name: 'iPhone 15',
        systemName: 'iOS',
        systemVersion: '18.2',
        model: 'iPhone',
        modelName: 'iPhone 15 Pro',
        localizedModel: 'iPhone',
        freeDiskSize: 1024,
        totalDiskSize: 4096,
        isPhysicalDevice: true,
        isiOSAppOnMac: false,
        isiOSAppOnVision: false,
        physicalRamSize: 8192,
        availableRamSize: 4096,
        utsname: IosUtsname.setMockInitialValues(
          sysname: 'Darwin',
          nodename: 'iphone',
          release: '24.0.0',
          version: '24',
          machine: 'iPhone16,1',
        ),
      );

      final coletorIos = FeedbackMetadataCollector(
        getAppInstanceIdOverride: () async => 'inst_ios',
        getDeviceInfoOverride: () async => dispositivoIos,
      );
      final metaIos = await coletorIos.collect();
      expect(metaIos.deviceModel, 'iPhone16,1');
      expect(metaIos.osVersion, '18.2');

      // Exercita resolução padrão por plataforma (iOS e Linux/desktop)
      final coletorPadrao = FeedbackMetadataCollector(
        getAppInstanceIdOverride: () async => 'inst_padrao',
      );
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      try {
        final metaPadraoIos = await coletorPadrao.collect();
        expect(metaPadraoIos.deviceModel, 'unknown');
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }

      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      try {
        final metaPadraoLinux = await coletorPadrao.collect();
        expect(metaPadraoLinux.deviceModel, 'unknown');
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });
  });

  group('Auditoria Criptográfica de Hashes', () {
    late Directory tempDocsDir;
    late Directory tempCacheDir;

    setUp(() async {
      tempDocsDir = await Directory.systemTemp.createTemp('feedback_docs_');
      tempCacheDir = await Directory.systemTemp.createTemp('feedback_cache_');
    });

    tearDown(() async {
      if (await tempDocsDir.exists()) {
        await tempDocsDir.delete(recursive: true);
      }
      if (await tempCacheDir.exists()) {
        await tempCacheDir.delete(recursive: true);
      }
    });

    test('coleta hashes de auditoria com status INTEGRO quando arquivos coincidem com o índice', () async {
      final croquiBytes = [10, 20, 30, 40];
      final croquiHash = sha256.convert(croquiBytes).toString();

      final thumbBytes = [50, 60, 70];
      final thumbHash = sha256.convert(thumbBytes).toString();

      final indice = Indice(
        croquis: [
          ResumoCroqui(
            id: 'pico_integro',
            checksumSha256Croqui: croquiHash,
            checksumSha256Thumbnail: thumbHash,
          ),
        ],
      );
      final indiceBytes = indice.writeToBuffer();
      final indiceHash = sha256.convert(indiceBytes).toString();

      final indiceFile = File('${tempDocsDir.path}/indice.binarypb');
      await indiceFile.writeAsBytes(indiceBytes);

      final croquiDir = Directory('${tempDocsDir.path}/downloads/pico_integro')..createSync(recursive: true);
      await File('${croquiDir.path}/compilado.binarypb').writeAsBytes(croquiBytes);

      final thumbDir = Directory('${tempDocsDir.path}/downloads/thumbnails')..createSync(recursive: true);
      await File('${thumbDir.path}/pico_integro.webp').writeAsBytes(thumbBytes);

      final collector = FeedbackMetadataCollector(
        getAppInstanceIdOverride: () async => 'inst_1',
        getDocsPathOverride: () async => tempDocsDir.path,
        getTempCachePathOverride: () async => tempCacheDir.path,
        getCragIdOverride: () => 'pico_integro',
      );

      final metadata = await collector.collect();

      expect(metadata.indiceSha256, equals(indiceHash));
      expect(metadata.croquiId, equals('pico_integro'));
      expect(metadata.croquiSha256Esperado, equals(croquiHash));
      expect(metadata.croquiSha256Real, equals(croquiHash));
      expect(metadata.croquiStatus, equals('INTEGRO'));
      expect(metadata.thumbnailSha256Esperado, equals(thumbHash));
      expect(metadata.thumbnailSha256Real, equals(thumbHash));
      expect(metadata.thumbnailStatus, equals('INTEGRO'));
    });

    test('identifica status DIVERGENTE quando os arquivos locais divergem dos hashes do índice', () async {
      final indice = Indice(
        croquis: [
          ResumoCroqui(
            id: 'pico_divergente',
            checksumSha256Croqui: 'hash_esperado_croqui',
            checksumSha256Thumbnail: 'hash_esperado_thumb',
          ),
        ],
      );
      await File('${tempDocsDir.path}/indice.binarypb').writeAsBytes(indice.writeToBuffer());

      final croquiDir = Directory('${tempDocsDir.path}/downloads/pico_divergente')..createSync(recursive: true);
      await File('${croquiDir.path}/compilado.binarypb').writeAsBytes([9, 9, 9]);

      final thumbDir = Directory('${tempDocsDir.path}/downloads/thumbnails')..createSync(recursive: true);
      await File('${thumbDir.path}/pico_divergente.webp').writeAsBytes([8, 8, 8]);

      final collector = FeedbackMetadataCollector(
        getDocsPathOverride: () async => tempDocsDir.path,
        getTempCachePathOverride: () async => tempCacheDir.path,
        getCragIdOverride: () => 'pico_divergente',
      );

      final metadata = await collector.collect();

      expect(metadata.croquiStatus, equals('DIVERGENTE'));
      expect(metadata.croquiSha256Esperado, equals('hash_esperado_croqui'));
      expect(metadata.croquiSha256Real, equals(sha256.convert([9, 9, 9]).toString()));
      expect(metadata.thumbnailStatus, equals('DIVERGENTE'));
      expect(metadata.thumbnailSha256Esperado, equals('hash_esperado_thumb'));
      expect(metadata.thumbnailSha256Real, equals(sha256.convert([8, 8, 8]).toString()));
    });

    test('identifica status NAO_BAIXADO quando os arquivos não existem localmente (e ignora caminho legado \$docsPath/thumbnails)', () async {
      // Mesmo se existir arquivo no diretório legado $docsPath/thumbnails, não deve ser lido
      final legacyThumbDir = Directory('${tempDocsDir.path}/thumbnails')..createSync(recursive: true);
      await File('${legacyThumbDir.path}/pico_nao_baixado.webp').writeAsBytes([1, 2, 3]);
      final indice = Indice(
        croquis: [
          ResumoCroqui(
            id: 'pico_nao_baixado',
            checksumSha256Croqui: 'hash_croqui_esperado',
            checksumSha256Thumbnail: 'hash_thumb_esperado',
          ),
        ],
      );
      await File('${tempDocsDir.path}/indice.binarypb').writeAsBytes(indice.writeToBuffer());

      final collector = FeedbackMetadataCollector(
        getDocsPathOverride: () async => tempDocsDir.path,
        getTempCachePathOverride: () async => tempCacheDir.path,
        getCragIdOverride: () => 'pico_nao_baixado',
      );

      final metadata = await collector.collect();

      expect(metadata.croquiStatus, equals('NAO_BAIXADO'));
      expect(metadata.croquiSha256Real, isNull);
      expect(metadata.thumbnailStatus, equals('NAO_BAIXADO'));
      expect(metadata.thumbnailSha256Real, isNull);
    });

    test('coleta apenas indiceSha256 quando nenhum croqui ativo está em visualização', () async {
      final indiceBytes = [1, 2, 3];
      await File('${tempDocsDir.path}/indice.binarypb').writeAsBytes(indiceBytes);

      final collector = FeedbackMetadataCollector(
        getDocsPathOverride: () async => tempDocsDir.path,
        getTempCachePathOverride: () async => tempCacheDir.path,
        getCragIdOverride: () => null,
      );

      final metadata = await collector.collect();

      expect(metadata.indiceSha256, equals(sha256.convert(indiceBytes).toString()));
      expect(metadata.croquiId, isNull);
      expect(metadata.croquiStatus, isNull);
      expect(metadata.thumbnailStatus, isNull);
    });

    test('reconhece croqui ativo a partir de temp_cache indexado por hash', () async {
      final croquiBytes = [7, 7, 7];
      final croquiHash = sha256.convert(croquiBytes).toString();

      final indice = Indice(
        croquis: [
          ResumoCroqui(
            id: 'pico_cache',
            checksumSha256Croqui: croquiHash,
          ),
        ],
      );
      await File('${tempDocsDir.path}/indice.binarypb').writeAsBytes(indice.writeToBuffer());

      final cacheDir = Directory('${tempCacheDir.path}/pico_cache')..createSync(recursive: true);
      await File('${cacheDir.path}/compilado.binarypb.$croquiHash').writeAsBytes(croquiBytes);

      final collector = FeedbackMetadataCollector(
        getDocsPathOverride: () async => tempDocsDir.path,
        getTempCachePathOverride: () async => tempCacheDir.path,
        getCragIdOverride: () => 'pico_cache',
      );

      final metadata = await collector.collect();

      expect(metadata.croquiSha256Real, equals(croquiHash));
      expect(metadata.croquiStatus, equals('INTEGRO'));
    });

    test('coleta modoAcessoCroqui como offline quando o croqui está baixado', () async {
      final collector = FeedbackMetadataCollector(
        getDocsPathOverride: () async => tempDocsDir.path,
        getTempCachePathOverride: () async => tempCacheDir.path,
        getCragIdOverride: () => 'pico_offline',
        getIsPicoDownloadedOverride: (id) => id == 'pico_offline',
      );

      final metadata = await collector.collect();

      expect(metadata.croquiId, equals('pico_offline'));
      expect(metadata.modoAcessoCroqui, equals('offline'));
    });

    test('coleta modoAcessoCroqui como online quando o croqui não está baixado permanentemente', () async {
      final collector = FeedbackMetadataCollector(
        getDocsPathOverride: () async => tempDocsDir.path,
        getTempCachePathOverride: () async => tempCacheDir.path,
        getCragIdOverride: () => 'pico_streaming',
        getIsPicoDownloadedOverride: (id) => false,
      );

      final metadata = await collector.collect();

      expect(metadata.croquiId, equals('pico_streaming'));
      expect(metadata.modoAcessoCroqui, equals('online'));
    });

    test('modoAcessoCroqui permanece nulo quando nenhum croqui ativo está em visualização', () async {
      final collector = FeedbackMetadataCollector(
        getDocsPathOverride: () async => tempDocsDir.path,
        getTempCachePathOverride: () async => tempCacheDir.path,
        getCragIdOverride: () => null,
      );

      final metadata = await collector.collect();

      expect(metadata.croquiId, isNull);
      expect(metadata.modoAcessoCroqui, isNull);
    });

    test('coleta breadcrumbs via getBreadcrumbsOverride', () async {
      final collector = FeedbackMetadataCollector(
        getBreadcrumbsOverride: () => [
          {
            'timestamp': '2026-10-05T00:00:00.000-03:00',
            'evento': 'acao_croqui',
            'parametros': {'id_croqui': 'pico_override'},
          },
        ],
      );

      final metadata = await collector.collect();

      expect(metadata.breadcrumbs.length, 1);
      expect(metadata.breadcrumbs.first['evento'], 'acao_croqui');
      expect(metadata.breadcrumbs.first['parametros'], {'id_croqui': 'pico_override'});
    });

    test('audita arquivo legado <picoId>.binarypb, miniatura em temp_cache e índice sem checksum esperado em Isolate.run', () async {
      final croquiBytes = [21, 22, 23];
      final thumbBytes = [31, 32, 33];

      final indice = Indice(
        croquis: [
          ResumoCroqui(id: 'pico_legado'),
        ],
      );
      await File('${tempDocsDir.path}/indice.binarypb')
          .writeAsBytes(indice.writeToBuffer());

      final pastaLegado = Directory('${tempDocsDir.path}/downloads/pico_legado')
        ..createSync(recursive: true);
      await File('${pastaLegado.path}/pico_legado.binarypb')
          .writeAsBytes(croquiBytes);

      final pastaThumbCache = Directory('${tempCacheDir.path}/thumbnails')
        ..createSync(recursive: true);
      await File('${pastaThumbCache.path}/pico_legado.webp')
          .writeAsBytes(thumbBytes);

      final collector = FeedbackMetadataCollector(
        getDocsPathOverride: () async => tempDocsDir.path,
        getTempCachePathOverride: () async => tempCacheDir.path,
        getCragIdOverride: () => 'pico_legado',
      );

      final metadata = await collector.collect();

      expect(metadata.modoAcessoCroqui, equals('offline'));
      expect(metadata.croquiStatus, equals('INTEGRO'));
      expect(
        metadata.croquiSha256Real,
        equals(sha256.convert(croquiBytes).toString()),
      );
      expect(metadata.thumbnailStatus, equals('INTEGRO'));
      expect(
        metadata.thumbnailSha256Real,
        equals(sha256.convert(thumbBytes).toString()),
      );

      // Cobre integração direta com DatasetRepository.instance quando getIsPicoDownloadedOverride não é fornecido
      final repo = DatasetRepository(editorDeCroqui: EditorDeCroqui());
      repo.activeDataset.value = ConjuntoDadosCroqui(
        picosBaixados: const [
          ResumoPico(
            id: 'pico_legado',
            nome: 'Pico Legado',
            local: 'MG',
            isDownloaded: true,
          ),
        ],
      );
      final comRepo = await collector.collect();
      expect(comRepo.modoAcessoCroqui, equals('offline'));
      expect(comRepo.croquiStatus, equals('INTEGRO'));
    });

    testWidgets(
      'isola croquiId ao nó folha ativo sem atravessar LoginNode/PerfilNode',
      (WidgetTester tester) async {
        final repo = DatasetRepository(editorDeCroqui: EditorDeCroqui());
        final sync = SyncService(datasetRepository: repo);
        final tree = TreeNavigationController(
          estadoInicial: const ArvoreNavegacao(
            noAtual: LoginNode(
              ViaNode(
                escaladaNome: 'Via',
                cragId: 'serra_cipo',
                parent: PicoNode(cragId: 'serra_cipo', parent: HomeNode()),
              ),
            ),
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: repo,
              syncService: sync,
              treeController: tree,
              child: const SizedBox.shrink(),
            ),
          ),
        );

        final collector = FeedbackMetadataCollector(
          getDocsPathOverride: () async => tempDocsDir.path,
          getTempCachePathOverride: () async => tempCacheDir.path,
        );

        final metaLogin = await tester.runAsync(() => collector.collect());
        expect(metaLogin?.croquiId, isNull);
        expect(metaLogin?.modoAcessoCroqui, isNull);

        tree.navigateTo(
          const ViaNode(
            escaladaNome: 'Via',
            cragId: 'serra_cipo',
            parent: PicoNode(cragId: 'serra_cipo', parent: HomeNode()),
          ),
        );
        await tester.pump();
        final metaVia = await tester.runAsync(() => collector.collect());
        expect(metaVia?.croquiId, 'serra_cipo');

        final metaIgnorado = await tester.runAsync(
          () => collector.collect(ignorarContextoCroqui: true),
        );
        expect(metaIgnorado?.croquiId, isNull);

        // Cobre globalActiveNodeOverride com nó filho (parent != null) e nó raiz (parent == null)
        FeedbackMetadataCollector.globalActiveNodeOverride = 'ModalFeedback';
        addTearDown(() {
          FeedbackMetadataCollector.globalActiveNodeOverride = null;
        });
        final metaComPai = await tester.runAsync(() => collector.collect());
        expect(
          metaComPai?.navigationTree,
          equals('Início -> Pico (serra_cipo) -> ModalFeedback'),
        );

        tree.navigateTo(const HomeNode());
        await tester.pump();
        final metaRaiz = await tester.runAsync(() => collector.collect());
        expect(metaRaiz?.navigationTree, equals('ModalFeedback'));
      },
    );
  });
}

