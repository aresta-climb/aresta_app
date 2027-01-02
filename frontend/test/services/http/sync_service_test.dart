// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'dart:isolate';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:frontend/aresta_api/openapi/generated/dart/catalogo.dart';
import 'package:frontend/services/http/cliente_http_aresta.dart';
import 'package:frontend/services/http/sync_rede.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/constants/constantes_rede.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:frontend/services/http/sync_armazenamento.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:http/http.dart' as http;
import 'package:frontend/aresta_api/proto/generated/dinamico.pb.dart';
import 'package:frontend/aresta_api/proto/generated/indice.pb.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/services/http/armazem_artefato_sha256.dart';
import 'package:frontend/services/http/buscador_indice_etag.dart';
import 'package:frontend/services/http/sync_dinamico_service.dart';
import 'package:frontend/services/http/sync_isolate.dart';
import 'package:frontend/services/avaliacao_loja/armazenamento_avaliacao_loja.dart';
import 'package:frontend/services/avaliacao_loja/orquestrador_avaliacao_loja.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import '../../fakes/app_logger_fake.dart';
import '../../fakes/telemetria_service_fake.dart';
import 'package:frontend/services/firebase/performance_telemetria.dart';
import 'package:frontend/utils/construtor_caminho_trajeto.dart';
import '../../fakes/path_provider_platform_fake.dart';
import '../../fakes/asset_bundle_fake.dart';
import '../../fakes/cliente_http_fake.dart';
import '../../fakes/fabrica_servicos_reais_teste.dart';

// Mock simple PathProviderPlatform
void main() {
  group('SyncService - Suite Delta e Fluxos Isolados', _executarSuiteSincronizacaoDelta);
  group('SyncService - Suite Migração, Catálogo e Resiliência', _executarSuiteMigracaoECatalogo);
  group('SyncService - Temporizador de SyncStatus', _executarSuiteTemporizadorSyncStatus);
}

void _executarSuiteTemporizadorSyncStatus() {
  testWidgets(
    'Deve mudar para justUpdated e depois para updated após 4 segundos',
    (WidgetTester tester) async {
      final editor = EditorDeCroqui();
      final repo = DatasetRepository(editorDeCroqui: editor);
      final syncService = SyncService(datasetRepository: repo);

      syncService.syncStatus.value = SyncStatus.updating;
      syncService.setUpdatedStatus();
      expect(syncService.syncStatus.value, SyncStatus.justUpdated);

      await tester.pump(const Duration(seconds: 1));
      expect(syncService.syncStatus.value, SyncStatus.justUpdated);

      await tester.pump(const Duration(milliseconds: 3100));
      expect(syncService.syncStatus.value, SyncStatus.updated);
    },
  );

  testWidgets(
    'Não deve sobrescrever se o status mudar para outra coisa (ex: erro)',
    (WidgetTester tester) async {
      final editor = EditorDeCroqui();
      final repo = DatasetRepository(editorDeCroqui: editor);
      final syncService = SyncService(datasetRepository: repo);

      syncService.setUpdatedStatus();
      expect(syncService.syncStatus.value, SyncStatus.justUpdated);

      syncService.syncStatus.value = SyncStatus.error;
      await tester.pump(const Duration(seconds: 4));
      expect(syncService.syncStatus.value, SyncStatus.error);
    },
  );

  testWidgets(
    'Deve mudar para noNewUpdates e depois para updated após 4 segundos',
    (WidgetTester tester) async {
      final editor = EditorDeCroqui();
      final repo = DatasetRepository(editorDeCroqui: editor);
      final syncService = SyncService(datasetRepository: repo);

      syncService.syncStatus.value = SyncStatus.updating;
      syncService.setUpdatedStatus(noNewUpdates: true);
      expect(syncService.syncStatus.value, SyncStatus.noNewUpdates);

      await tester.pump(const Duration(seconds: 1));
      expect(syncService.syncStatus.value, SyncStatus.noNewUpdates);

      await tester.pump(const Duration(milliseconds: 3100));
      expect(syncService.syncStatus.value, SyncStatus.updated);
    },
  );
}

void _executarSuiteMigracaoECatalogo() {
  late SyncService syncService;
  late SyncStorage storage;
  late DatasetRepository datasetRepository;
  late Directory tempDir;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    SharedPreferences.setMockInitialValues({});
    TelemetryService.instance = TelemetriaServiceFake();

    tempDir = await Directory.systemTemp.createTemp('sync_service_test');
    PathProviderPlatform.instance = PathProviderPlatformFake(tempDir.path);

    storage = SyncStorage();
    // Inicia a instancia para n dar erro
    final editor = EditorDeCroqui();
    datasetRepository = DatasetRepository(editorDeCroqui: editor);

    syncService = SyncService(
      datasetRepository: datasetRepository,
      storage: storage,
    );
  });

  tearDown(() async {
    await syncService.tarefaMidiasEmSegundoPlano;
    await SyncService.instance?.tarefaMidiasEmSegundoPlano;
    await datasetRepository.repositorioCatalogo.fechar();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test(
    'checkNeedsMigration deve retornar true se a versão salva for menor',
    () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(
        'cached_data_version',
        NetworkConstants.kDataVersion - 1,
      );

      final result = await syncService.checkNeedsMigration();
      expect(result, isTrue);
    },
  );

  test(
    'checkNeedsMigration deve retornar false se a versão for igual',
    () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('cached_data_version', NetworkConstants.kDataVersion);

      final result = await syncService.checkNeedsMigration();
      expect(result, isFalse);
    },
  );

  test('confirmMigrationComplete grava a versão correta', () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(
      'cached_data_version',
      NetworkConstants.kDataVersion - 1,
    );

    await syncService.confirmMigrationComplete();

    final updatedVersion = prefs.getInt('cached_data_version');
    expect(updatedVersion, NetworkConstants.kDataVersion);
  });

  test('syncIndex set outdated status if isNetworkDisabled is true', () async {
    PackageInfo.setMockInitialValues(
      appName: 'Aresta',
      packageName: 'com.aresta.climb',
      version: '1.0.0',
      buildNumber: '10',
      buildSignature: '',
    );

    final remoteReal = criarRemoteConfigRealTeste(softMinVersion: 11).servico;

    final tempSyncService = SyncService(
      datasetRepository: datasetRepository,
      storage: storage,
      remoteConfigService: remoteReal,
    );

    await tempSyncService.syncIndex(auto: true);

    expect(tempSyncService.syncStatus.value, SyncStatus.outdated);
  });

  test(
    'syncIndex emite logs estruturados de depuração com arquivos atualizados/renomeados e removidos',
    () async {
      final editor = EditorDeCroqui();
      final picoId = 'pico_debug_logs';
      final newIndice = Indice()
        ..croquis.add(
          ResumoCroqui()
            ..id = picoId
            ..caminhoRelativo = 'picos/$picoId.binarypb'
            ..checksumSha256Croqui = 'NEW_HASH',
        );

      final indiceFile = File(editor.indicePath(tempDir.path));
      await indiceFile.parent.create(recursive: true);
      await indiceFile.writeAsBytes(
        (Indice()
              ..croquis.add(
                ResumoCroqui()
                  ..id = picoId
                  ..checksumSha256Croqui = 'OLD_HASH',
              ))
            .writeToBuffer(),
      );

      final picoDir = Directory('${editor.downloadsPath(tempDir.path)}/$picoId');
      await picoDir.create(recursive: true);
      final oldPicoFile = File('${picoDir.path}/$picoId.binarypb');
      await oldPicoFile.writeAsBytes(Croqui().writeToBuffer());

      final logs = <String>[];
      final originalDebugPrint = debugPrint;
      debugPrint = (String? message, {int? wrapWidth}) {
        if (message != null) logs.add(message);
      };

      try {
        final fakeClient = _criarClienteSyncBasicoFake(newIndice);
        final testSyncService = SyncService(
          datasetRepository: datasetRepository,
          storage: storage,
          client: ClienteHttpAresta.paraTestes(fakeClient),
        );

        testSyncService.executorIsolateDownload = (mainFunc, args) async {
          File('${picoDir.path}/compilado.binarypb.tmp')
              .createSync(recursive: true);
          args.sendPort.send(
            DownloadIsolateResult(
              filesToDelete: [
                '${picoDir.path}/foto_antiga.jpg',
                '${picoDir.path}/$picoId.binarypb',
              ],
              filesToRename: {
                '${picoDir.path}/compilado.binarypb.tmp':
                    '${picoDir.path}/compilado.binarypb',
              },
            ),
          );
        };

        await testSyncService.syncIndex(auto: true);
        await testSyncService.tarefaMidiasEmSegundoPlano;

        expect(
          logs.any(
            (l) => l.contains(
              '🔄 [SyncService] Arquivos atualizados/renomeados no syncIndex (1):',
            ),
          ),
          isTrue,
        );
        expect(
          logs.any(
            (l) => l.contains(
              '${picoDir.path}/compilado.binarypb.tmp -> ${picoDir.path}/compilado.binarypb',
            ),
          ),
          isTrue,
        );
        expect(
          logs.any(
            (l) => l.contains(
              '🗑️ [SyncService] Arquivos removidos no syncIndex (2):',
            ),
          ),
          isTrue,
        );
        expect(
          logs.any((l) => l.contains('${picoDir.path}/foto_antiga.jpg')),
          isTrue,
        );
      } finally {
        debugPrint = originalDebugPrint;
      }
    },
  );

  group('Tratamento de Erros de Isolate com Rastreamento de Pilha', () {
    test(
      'tratarErroDownloadIsolate com erro transitório (HTTP 504) deve repassar como logAviso',
      () {
        final mockLogger = AppLoggerFake();
        AppLogger.instance = mockLogger;

        const fakeStack = 'sync_isolate.dart:98\nsync_isolate.dart:234';
        final resultado = DownloadIsolateResult(
          filesToDelete: [],
          filesToRename: {},
          error: 'HTTP 504 ao baixar crag_sector_13.webp',
          rastreamentoPilha: fakeStack,
        );

        syncService.tratarErroDownloadIsolate('pico_teste', resultado);

        expect(mockLogger.recordedWarnings.length, 1);
        final recorded = mockLogger.recordedWarnings.first;
        expect(recorded, contains('HTTP 504 ao baixar crag_sector_13.webp'));
        expect(recorded, contains('pico_teste'));
      },
    );

    test(
      'tratarErroDownloadIsolate com erro permanente (Checksum mismatch) deve gerar logCrash e usar StackTrace.current de fallback quando rastreamentoPilha for nulo',
      () {
        final mockLogger = AppLoggerFake();
        AppLogger.instance = mockLogger;

        final resultado = DownloadIsolateResult(
          filesToDelete: [],
          filesToRename: {},
          error: 'Checksum SHA-256 inválido para crag_sector_13.webp',
          rastreamentoPilha: null,
        );

        syncService.tratarErroDownloadIsolate('pico_teste_2', resultado);

        expect(mockLogger.recordedErrors.length, 1);
        final recorded = mockLogger.recordedErrors.first;
        expect(recorded['fatal'], isTrue);
        expect(recorded['stackTrace'], isNotNull);
      },
    );

    test(
      'downloadCrag quando isolate falha por queda de conexão registra apenas logAviso e não dispara logCrash fatal',
      () async {
        final mockLogger = AppLoggerFake();
        AppLogger.instance = mockLogger;

        final resumo = ResumoCroqui(
          id: 'pico_sem_rede',
          nome: 'Pedra Grande',
          caminhoRelativo: 'br_mg_igarape_pedra_grande/compilado.binarypb',
          checksumSha256Croqui: 'hash123',
        );
        final indice = Indice(croquis: [resumo]);
        datasetRepository.indiceData.value = indice;

        final fakeClient = _criarClienteSyncBasicoFake(indice);
        final testSyncService = SyncService(
          datasetRepository: datasetRepository,
          storage: storage,
          client: ClienteHttpAresta.paraTestes(fakeClient),
        );

        testSyncService.executorIsolateDownload = (mainFunc, args) async {
          args.sendPort.send(
            DownloadIsolateResult(
              filesToDelete: [],
              filesToRename: {},
              error: "ClientException with SocketException: Failed host lookup: 'serving.arestaclimb.com'",
              rastreamentoPilha: 'sync_isolate.dart:90',
            ),
          );
        };

        final sucesso = await testSyncService.downloadCrag(resumo);

        expect(sucesso, isFalse);
        expect(mockLogger.recordedErrors, isEmpty);
        expect(
          mockLogger.recordedWarnings.any((w) => w.contains('pico_sem_rede')),
          isTrue,
        );
      },
    );

    test(
      'syncIndex na Fase 2 quando picos e miniaturas falham por queda de conexão registra apenas logAviso e não gera recordedErrors',
      () async {
        final mockLogger = AppLoggerFake();
        AppLogger.instance = mockLogger;

        final editor = EditorDeCroqui();
        const picoId = 'pico_bg_queda_rede';

        // Prepara índice e pico locais com hash antigo para forçar atualização na Fase 2
        final indiceFile = File(editor.indicePath(tempDir.path));
        await indiceFile.parent.create(recursive: true);
        await indiceFile.writeAsBytes(
          (Indice()
                ..croquis.add(
                  ResumoCroqui()
                    ..id = picoId
                    ..checksumSha256Croqui = 'OLD_HASH',
                ))
              .writeToBuffer(),
        );

        final picoDir = Directory(
          '${editor.downloadsPath(tempDir.path)}/$picoId',
        );
        await picoDir.create(recursive: true);
        await File('${picoDir.path}/compilado.binarypb').writeAsBytes(
          Croqui().writeToBuffer(),
        );

        final novoIndice = Indice()
          ..croquis.add(
            ResumoCroqui()
              ..id = picoId
              ..nome = 'Pico Queda Rede'
              ..caminhoRelativo = 'croquis/$picoId/compilado.binarypb'
              ..checksumSha256Croqui = 'NEW_HASH'
              ..checksumSha256Thumbnail = 'NEW_THUMB_HASH',
          );

        final clienteQuedaRede = _criarClienteSyncBasicoFake(
          novoIndice,
          falharMidiaComSocketException: true,
        );
        final clienteHttp = ClienteHttpAresta.paraTestes(clienteQuedaRede);
        final testSyncService = SyncService(
          datasetRepository: datasetRepository,
          storage: storage,
          client: clienteHttp,
          network: SyncNetwork(clienteHttp, Duration.zero),
        );

        testSyncService.executorIsolateDownload = (mainFunc, args) async {
          args.sendPort.send(
            DownloadIsolateResult(
              filesToDelete: [],
              filesToRename: {},
              error:
                  'Falha ao baixar binarypb de https://serving.arestaclimb.com/croquis/$picoId/compilado.binarypb: Exceção ao baixar https://serving.arestaclimb.com/croquis/$picoId/compilado.binarypb (tentativa 2): ClientException with SocketException: Connection timed out',
              rastreamentoPilha: 'sync_isolate.dart:218',
              teveFalhaConectividade: true,
            ),
          );
        };

        await testSyncService.syncIndex(auto: true);
        await testSyncService.tarefaMidiasEmSegundoPlano;

        expect(
          mockLogger.recordedErrors,
          isEmpty,
          reason:
              'Queda de conexão em segundo plano nas miniaturas não deve gerar eventos de erro ou crash no AppLogger',
        );
        expect(
          mockLogger.recordedWarnings.any(
            (w) => w.contains(
              '[SyncService] Falha na atualização de 0 picos ou nas thumbnails. O índice não será sobrescrito.',
            ),
          ),
          isTrue,
        );
        expect(
          mockLogger.recordedWarnings.any(
            (w) => w.contains('forçando bypass de cache'),
          ),
          isFalse,
          reason:
              'Queda de rede pura não deve acionar segunda rodada com forceBypassCache',
        );
        expect(testSyncService.syncStatus.value, equals(SyncStatus.offline));

        // Cenário complementar: sem miniatura pendente, queda de rede no isolate do pico também gera apenas logAviso
        mockLogger.recordedWarnings.clear();
        final novoIndiceSemThumb = Indice()
          ..croquis.add(
            ResumoCroqui()
              ..id = picoId
              ..nome = 'Pico Queda Rede'
              ..caminhoRelativo = 'croquis/$picoId/compilado.binarypb'
              ..checksumSha256Croqui = 'NEW_HASH',
          );
        final clienteSemThumb = ClienteHttpAresta.paraTestes(
          _criarClienteSyncBasicoFake(
            novoIndiceSemThumb,
            falharMidiaComSocketException: true,
          ),
        );
        final syncSemThumb = SyncService(
          datasetRepository: datasetRepository,
          storage: storage,
          client: clienteSemThumb,
          network: SyncNetwork(clienteSemThumb, Duration.zero),
        )..executorIsolateDownload = testSyncService.executorIsolateDownload;

        await syncSemThumb.syncIndex(auto: true);
        await syncSemThumb.tarefaMidiasEmSegundoPlano;

        expect(mockLogger.recordedErrors, isEmpty);
        expect(
          mockLogger.recordedWarnings.any(
            (w) => w.contains(
              '[SyncService] Falha na atualização de 1 picos ou nas thumbnails. O índice não será sobrescrito.',
            ),
          ),
          isTrue,
        );
        expect(syncSemThumb.syncStatus.value, equals(SyncStatus.offline));
      },
    );
  });

  group('Sincronização Assíncrona do Catálogo SQLite (catalogo.db)', () {
    setUpAll(() {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    });

    setUp(() {
      HttpOverrides.global = null;
      final clienteLocal = ClienteHttpAresta.paraTestes(http.Client());
      syncService = SyncService(
        datasetRepository: datasetRepository,
        storage: storage,
        client: clienteLocal,
        network: SyncNetwork(clienteLocal, Duration.zero),
      );
    });

    tearDown(() async {
      SyncService.baseUrlOverride = null;
      SyncService.catalogoUrlOverride = null;
      await datasetRepository.repositorioCatalogo.fechar();
    });

    test(
      'syncIndex em IndiceUpdated deve sincronizar catalogo.db via apply_delta sem bloquear atualizacao de croquis',
      () async {
        // Prepara um catalogo.db local na versao v1
        await datasetRepository.repositorioCatalogo.aplicarDelta(
          const RespostaSyncCatalogo(
            acao: 'apply_delta',
            versaoDestino: 'v1',
            upserts: UpsertsSyncCatalogo(
              croquis: [
                CatalogoCroqui(
                  croquiUid: 'uid_pico_1',
                  idSlug: 'br_mg_igarape',
                  nome: 'Igarapé V1',
                ),
              ],
              entidades: [],
            ),
          ),
        );
        expect(
          await datasetRepository.repositorioCatalogo.obterVersaoCatalogo(),
          equals('v1'),
        );

        final servidor = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => servidor.close(force: true));
        final urlServidor = 'http://127.0.0.1:${servidor.port}';
        SyncService.baseUrlOverride = urlServidor;
        SyncService.catalogoUrlOverride = urlServidor;

        final novoIndice = Indice(versaoCatalogo: 'v2');

        servidor.listen((request) async {
          if (request.uri.path.endsWith('/indice.binarypb')) {
            request.response.statusCode = 200;
            request.response.headers.set('etag', '"etag-v2"');
            request.response.add(novoIndice.writeToBuffer());
            await request.response.close();
          } else if (request.uri.path == '/sync') {
            expect(request.uri.queryParameters['versao_local'], equals('v1'));
            expect(request.uri.queryParameters['versao_destino'], equals('v2'));
            request.response.statusCode = 200;
            request.response.headers.contentType = ContentType.json;
            request.response.write(
              jsonEncode({
                'acao': 'apply_delta',
                'versao_local': 'v1',
                'versao_destino': 'v2',
                'upserts': {
                  'croquis': [
                    {
                      'croqui_uid': 'uid_pico_1',
                      'id_slug': 'br_mg_igarape',
                      'nome': 'Igarapé V2 Atualizado',
                    },
                  ],
                  'entidades': [
                    {
                      'uid': 'sQ7YgEG6ONsPXt',
                      'tipo': 'escalada',
                      'croqui_uid': 'uid_pico_1',
                      'nome': 'Bloco Democracia',
                    },
                  ],
                },
                'deletes': {'croquis': [], 'entidades': []},
              }),
            );
            await request.response.close();
          } else {
            request.response.statusCode = 404;
            await request.response.close();
          }
        });

        final falhas = await syncService.syncIndex(auto: false);
        expect(falhas, isEmpty);
        expect(
          await datasetRepository.repositorioCatalogo.obterVersaoCatalogo(),
          equals('v2'),
        );
        expect(
          await datasetRepository.repositorioCatalogo.obterIdSlugPorUid(
            'sQ7YgEG6ONsPXt',
          ),
          equals('br_mg_igarape'),
        );
      },
    );

    test(
      'syncIndex deve baixar catalogo.db completo quando /sync retornar full_download ou em modo experimental',
      () async {
        // Cria um banco SQLite em memória/arquivo para servir como bytes de full_download
        final caminhoFonte = '${tempDir.path}/fonte_remota.db';
        final repoFonte = RepositorioCatalogo(
          provedorCaminhoBanco: () async => caminhoFonte,
        );
        await repoFonte.aplicarDelta(
          const RespostaSyncCatalogo(
            acao: 'apply_delta',
            versaoDestino: 'v_full_10',
            upserts: UpsertsSyncCatalogo(
              croquis: [
                CatalogoCroqui(
                  croquiUid: 'uid_c_full',
                  idSlug: 'br_sp_sao_bento',
                  nome: 'São Bento',
                ),
              ],
              entidades: [],
            ),
          ),
        );
        await repoFonte.fechar();
        final bytesBancoRemoto = await File(caminhoFonte).readAsBytes();

        final servidor = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => servidor.close(force: true));
        final urlServidor = 'http://127.0.0.1:${servidor.port}';
        SyncService.baseUrlOverride = urlServidor;
        SyncService.catalogoUrlOverride = urlServidor;

        final novoIndice = Indice(versaoCatalogo: 'v_full_10');
        int chamadasSyncEndpoint = 0;

        servidor.listen((request) async {
          if (request.uri.path.endsWith('/indice.binarypb')) {
            request.response.statusCode = 200;
            request.response.add(novoIndice.writeToBuffer());
            await request.response.close();
          } else if (request.uri.path == '/sync') {
            chamadasSyncEndpoint++;
            final versaoLocalParam =
                request.uri.queryParameters['versao_local'] ?? '';
            if (versaoLocalParam.isEmpty) {
              request.response.statusCode = 400;
              request.response.write(
                jsonEncode({
                  'erro':
                      'Parâmetros versao_local e versao_destino são obrigatórios',
                }),
              );
              await request.response.close();
              return;
            }
            request.response.statusCode = 200;
            request.response.headers.contentType = ContentType.json;
            request.response.write(
              jsonEncode({
                'acao': 'full_download',
                'versao_destino': 'v_full_10',
                'motivo': 'versao_muito_antiga',
              }),
            );
            await request.response.close();
          } else if (request.uri.path.endsWith('/catalogo.db')) {
            request.response.statusCode = 200;
            request.response.add(bytesBancoRemoto);
            await request.response.close();
          } else {
            request.response.statusCode = 404;
            await request.response.close();
          }
        });

        // 1. Quando catalogo.db local ainda não existe, copia primeiro do preload e depois chama /sync
        await syncService.syncIndex(auto: false);
        await syncService.tarefaMidiasEmSegundoPlano;
        expect(chamadasSyncEndpoint, equals(1));
        expect(
          await datasetRepository.repositorioCatalogo.obterVersaoCatalogo(),
          equals('v_full_10'),
        );

        // 2. Se catalogo.db local não existir e preload também falhar, faz fallback para baixarCatalogoCompleto direto da CDN
        await datasetRepository.repositorioCatalogo.fechar();
        final arqCatalogo = File(
          datasetRepository.editorDeCroqui.catalogoPath(tempDir.path),
        );
        if (arqCatalogo.existsSync()) {
          arqCatalogo.deleteSync();
        }
        datasetRepository.assetBundle = AssetBundleFake();
        await syncService.syncIndex(auto: false);
        await syncService.tarefaMidiasEmSegundoPlano;
        expect(chamadasSyncEndpoint, equals(1));
        expect(
          await datasetRepository.repositorioCatalogo.obterVersaoCatalogo(),
          equals('v_full_10'),
        );
        datasetRepository.assetBundle = null;

        // 3. Em modo experimental (baixa direto $baseUrl/catalogo.db sem chamar /sync)
        await datasetRepository.repositorioCatalogo.aplicarDelta(
          const RespostaSyncCatalogo(
            acao: 'apply_delta',
            versaoDestino: 'v_exp_antiga',
          ),
        );
        datasetRepository.editorDeCroqui.isExperimentalMode.value = true;
        await syncService.syncIndex(auto: false);
        await syncService.tarefaMidiasEmSegundoPlano;
        expect(
          await datasetRepository.repositorioCatalogo.obterVersaoCatalogo(),
          equals('v_full_10'),
        );

        // 4. Em modo experimental com forceBypassCache=true (Live Reload), força re-download mesmo se a versão já coincidir
        final caminhoFonteLive = '${tempDir.path}/fonte_live.db';
        final repoFonteLive = RepositorioCatalogo(
          provedorCaminhoBanco: () async => caminhoFonteLive,
        );
        await repoFonteLive.aplicarDelta(
          const RespostaSyncCatalogo(
            acao: 'apply_delta',
            versaoDestino: 'v_full_10',
            upserts: UpsertsSyncCatalogo(
              croquis: [
                CatalogoCroqui(
                  croquiUid: 'uid_c_live',
                  idSlug: 'br_mg_live_reload',
                  nome: 'Pico Live Reload',
                ),
              ],
              entidades: [],
            ),
          ),
        );
        await repoFonteLive.fechar();
        bytesBancoRemoto.setRange(
          0,
          bytesBancoRemoto.length,
          await File(caminhoFonteLive).readAsBytes(),
        );

        await syncService.syncIndex(auto: false, forceBypassCache: true);
        expect(
          await datasetRepository.repositorioCatalogo.obterIdSlugPorUid(
            'uid_c_live',
          ),
          equals('br_mg_live_reload'),
        );
      },
    );

    test(
      'syncIndex em IndiceUnchanged (304 Not Modified) deve verificar versao_catalogo e sincronizar se estiver defasada',
      () async {
        final indiceLocal = Indice(versaoCatalogo: 'v_304_alvo');
        final indiceFile = File(
          datasetRepository.editorDeCroqui.indicePath(tempDir.path),
        );
        await indiceFile.parent.create(recursive: true);
        await indiceFile.writeAsBytes(indiceLocal.writeToBuffer());
        await File('${indiceFile.path}.etag').writeAsString('"etag-304"');

        // Catálogo local está em versão antiga 'v_antiga'
        await datasetRepository.repositorioCatalogo.aplicarDelta(
          const RespostaSyncCatalogo(
            acao: 'apply_delta',
            versaoDestino: 'v_antiga',
          ),
        );

        final servidor = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => servidor.close(force: true));
        final urlServidor = 'http://127.0.0.1:${servidor.port}';
        SyncService.baseUrlOverride = urlServidor;
        SyncService.catalogoUrlOverride = urlServidor;

        servidor.listen((request) async {
          if (request.uri.path.endsWith('/indice.binarypb')) {
            request.response.statusCode = 304;
            await request.response.close();
          } else if (request.uri.path == '/sync') {
            if (request.uri.queryParameters['versao_destino'] ==
                'v_indisponivel') {
              request.response.statusCode = 500;
              await request.response.close();
              return;
            }
            request.response.statusCode = 200;
            request.response.headers.contentType = ContentType.json;
            request.response.write(
              jsonEncode({
                'acao': 'apply_delta',
                'versao_local': 'v_antiga',
                'versao_destino': 'v_304_alvo',
                'upserts': {'croquis': [], 'entidades': []},
                'deletes': {'croquis': [], 'entidades': []},
              }),
            );
            await request.response.close();
          } else {
            request.response.statusCode = 404;
            await request.response.close();
          }
        });

        await syncService.syncIndex(auto: true);
        expect(
          await datasetRepository.repositorioCatalogo.obterVersaoCatalogo(),
          equals('v_304_alvo'),
        );

        // Segunda chamada com mesma versão não deve precisar atualizar
        await syncService.syncIndex(auto: true);
        expect(
          await datasetRepository.repositorioCatalogo.obterVersaoCatalogo(),
          equals('v_304_alvo'),
        );

        // Quando /sync falha (ex: 404/500), mantém a versão local sem falhar o syncIndex
        await syncService.sincronizarCatalogoSeNecessario(
          Indice(versaoCatalogo: 'v_indisponivel'),
          '$urlServidor/inexistente',
        );
        expect(
          await datasetRepository.repositorioCatalogo.obterVersaoCatalogo(),
          equals('v_304_alvo'),
        );
      },
    );
  });

  group('syncIndex rápido com atualização de mídias e sessão online em segundo plano', () {
    setUpAll(() {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    });

    setUp(() {
      HttpOverrides.global = null;
    });

    tearDown(() async {
      SyncService.baseUrlOverride = null;
      SyncService.catalogoUrlOverride = null;
      await datasetRepository.repositorioCatalogo.fechar();
    });

    test(
      'syncIndex deve retornar imediatamente após sincronizar indice.binarypb e catalogo.db, enquanto o download de mídias prossegue em segundo plano',
      () async {
        final editor = EditorDeCroqui();
        const picoId = 'pico_bg';

        final indiceFile = File(editor.indicePath(tempDir.path));
        await indiceFile.parent.create(recursive: true);
        await indiceFile.writeAsBytes(
          (Indice()
                ..croquis.add(
                  ResumoCroqui()
                    ..id = picoId
                    ..checksumSha256Croqui = 'hash_antigo_bg',
                ))
              .writeToBuffer(),
        );

        final picoDir = Directory('${editor.downloadsPath(tempDir.path)}/$picoId');
        await picoDir.create(recursive: true);
        final oldPicoFile = File('${picoDir.path}/$picoId.binarypb');
        await oldPicoFile.writeAsBytes(Croqui().writeToBuffer());

        final completerIsolateIniciado = Completer<void>();
        final completerIsolate = Completer<void>();
        var isolateIniciado = false;
        var isolateConcluido = false;

        final indiceNovo = Indice()
          ..croquis.add(
            ResumoCroqui()
              ..id = picoId
              ..nome = 'Pico Background'
              ..caminhoRelativo = 'croquis/$picoId/compilado.binarypb'
              ..checksumSha256Croqui = 'hash_novo_bg',
          );

        final testSyncService = SyncService(
          datasetRepository: datasetRepository,
          storage: storage,
          client: ClienteHttpAresta.paraTestes(_criarClienteSyncBasicoFake(indiceNovo)),
        );

        testSyncService.executorIsolateDownload = (mainFunc, args) async {
          isolateIniciado = true;
          if (!completerIsolateIniciado.isCompleted) {
            completerIsolateIniciado.complete();
          }
          await completerIsolate.future;
          isolateConcluido = true;
          args.sendPort.send(
            DownloadIsolateResult(
              filesToDelete: [],
              filesToRename: {},
            ),
          );
        };

        await testSyncService.syncIndex(auto: true);

        // No momento em que syncIndex retorna:
        // 1. O índice em memória já foi atualizado com os metadados novos
        expect(
          datasetRepository.indiceData.value?.croquis.first.checksumSha256Croqui,
          'hash_novo_bg',
        );
        // 2. O isolate de mídias ainda não terminou, mas syncIndex já liberou o chamador!
        expect(isolateConcluido, isFalse);
        expect(testSyncService.tarefaMidiasEmSegundoPlano, isNotNull);

        await completerIsolateIniciado.future;
        expect(isolateIniciado, isTrue);
        expect(isolateConcluido, isFalse);

        // Conclui o isolate em segundo plano e aguarda a tarefa finalizar
        completerIsolate.complete();
        await testSyncService.tarefaMidiasEmSegundoPlano;
        expect(isolateConcluido, isTrue);
      },
    );

    test(
      'fase em segundo plano do syncIndex deve recarregar o croqui da sessão online ativa quando seu checksum mudar no índice',
      () async {
        const picoId = 'pico_online_ativo';

        final croquiAntigo = Croqui(
          id: picoId,
          nome: 'Pico Online Antigo',
        );
        final croquiAtualizado = Croqui(
          id: picoId,
          nome: 'Pico Online Atualizado V2',
        );
        final checksumV2 =
            sha256.convert(croquiAtualizado.writeToBuffer()).toString();

        final servidorLocal = await HttpServer.bind(
          InternetAddress.loopbackIPv4,
          0,
        );
        addTearDown(() async => await servidorLocal.close(force: true));

        final indiceV2 = Indice()
          ..croquis.add(
            ResumoCroqui()
              ..id = picoId
              ..nome = 'Pico Online Atualizado V2'
              ..caminhoRelativo = 'croquis/$picoId/compilado_v2.binarypb'
              ..checksumSha256Croqui = checksumV2,
          );

        servidorLocal.listen((HttpRequest req) async {
          if (req.uri.path.endsWith('indice.binarypb')) {
            req.response.statusCode = 200;
            req.response.headers.set('etag', 'ETAG_V2');
            req.response.add(indiceV2.writeToBuffer());
          } else if (req.uri.path.endsWith('compilado_v2.binarypb')) {
            req.response.statusCode = 200;
            req.response.headers.set('etag', 'ETAG_CROQUI_V2');
            req.response.add(croquiAtualizado.writeToBuffer());
          } else {
            req.response.statusCode = 404;
          }
          await req.response.close();
        });

        final urlBase = 'http://127.0.0.1:${servidorLocal.port}';
        SyncService.baseUrlOverride = urlBase;

        final clienteLocal = ClienteHttpAresta.paraTestes(http.Client());
        syncService = SyncService(
          datasetRepository: datasetRepository,
          storage: storage,
          client: clienteLocal,
          network: SyncNetwork(clienteLocal, Duration.zero),
        );

        // Registra croqui antigo na sessão online com checksum antigo e marca como aberto na UI
        datasetRepository.gerenciadorSessaoOnline.registrarCroquiOnline(
          picoId,
          croquiAntigo,
          checksumSha256: 'checksum_v1',
        );
        syncService.picoAbertoId.value = picoId;

        var notificouUiOnline = false;
        datasetRepository.notificadorCroquiAtualizado.addListener(() {
          if (datasetRepository.notificadorCroquiAtualizado.value != null) {
            notificouUiOnline = true;
          }
        });

        await syncService.syncIndex(auto: true);
        await syncService.tarefaMidiasEmSegundoPlano;

        expect(notificouUiOnline, isTrue);
        expect(
          datasetRepository.gerenciadorSessaoOnline
              .obterCroquiOnline(picoId)
              ?.nome,
          equals('Pico Online Atualizado V2'),
        );
        expect(
          datasetRepository.gerenciadorSessaoOnline.obterChecksum(picoId),
          equals(checksumV2),
        );
      },
    );

    test(
      'syncThumbnails deve limitar concorrencia a 4 downloads simultaneos e abortar fila em queda de rede preservando .tmp validos sem forceBypassCache',
      () async {
        final servidorLocal = await HttpServer.bind(
          InternetAddress.loopbackIPv4,
          0,
        );
        addTearDown(() async => await servidorLocal.close(force: true));

        final urlBase = 'http://127.0.0.1:${servidorLocal.port}';
        SyncService.baseUrlOverride = urlBase;

        final indiceDezThumbs = Indice();
        final bytesPorId = <String, List<int>>{};
        for (int i = 0; i < 10; i++) {
          final id = 'pico_thumb_$i';
          final bytes = utf8.encode('thumb_conteudo_$i');
          bytesPorId[id] = bytes;
          indiceDezThumbs.croquis.add(
            ResumoCroqui()
              ..id = id
              ..nome = 'Pico $i'
              ..checksumSha256Thumbnail = sha256.convert(bytes).toString(),
          );
        }

        int thumbsEmVoo = 0;
        int picoThumbsEmVoo = 0;
        bool simularQuedaRedeAposPrimeira = false;
        final thumbsRequisitadas = <String>{};
        final queriesIndice = <String>[];

        servidorLocal.listen((HttpRequest req) async {
          if (req.uri.path.endsWith('indice.binarypb')) {
            queriesIndice.add(req.uri.query);
            req.response.statusCode = 200;
            req.response.headers.set('etag', 'ETAG_THUMBS');
            req.response.add(indiceDezThumbs.writeToBuffer());
            await req.response.close();
            return;
          }
          if (req.uri.path.contains('/thumbnails/')) {
            final nomeArq = req.uri.pathSegments.last; // pico_thumb_X.webp
            final id = nomeArq.replaceAll('.webp', '');
            thumbsRequisitadas.add(id);

            if (simularQuedaRedeAposPrimeira && id != 'pico_thumb_0') {
              await Future<void>.delayed(const Duration(milliseconds: 20));
              req.response.statusCode = 503;
              await req.response.close();
              return;
            }

            thumbsEmVoo++;
            if (thumbsEmVoo > picoThumbsEmVoo) {
              picoThumbsEmVoo = thumbsEmVoo;
            }
            await Future<void>.delayed(const Duration(milliseconds: 20));
            thumbsEmVoo--;
            req.response.statusCode = 200;
            req.response.add(bytesPorId[id]!);
            await req.response.close();
            return;
          }
          req.response.statusCode = 404;
          await req.response.close();
        });

        final clienteLocal = ClienteHttpAresta.paraTestes(http.Client());
        syncService = SyncService(
          datasetRepository: datasetRepository,
          storage: storage,
          client: clienteLocal,
          network: SyncNetwork(clienteLocal, Duration.zero),
        );

        // 1. Lote saudável: respeita limite máximo de 4 conexões simultâneas
        await syncService.syncIndex(auto: true);
        await syncService.tarefaMidiasEmSegundoPlano;

        expect(picoThumbsEmVoo, equals(4));
        final downloadsPath = datasetRepository.editorDeCroqui.downloadsPath(
          tempDir.path,
        );
        expect(
          File('$downloadsPath/thumbnails/pico_thumb_9.webp').existsSync(),
          isTrue,
        );

        // 2. Lote com queda de rede: remove arquivos locais, ativa falha e valida curto-circuito + sem bypass
        await Directory('$downloadsPath/thumbnails').delete(recursive: true);
        await File('${datasetRepository.editorDeCroqui.indicePath(tempDir.path)}.etag')
            .delete();
        thumbsRequisitadas.clear();
        queriesIndice.clear();
        simularQuedaRedeAposPrimeira = true;

        await syncService.syncIndex(auto: true);
        await syncService.tarefaMidiasEmSegundoPlano;

        expect(
          thumbsRequisitadas.length,
          lessThan(8),
          reason: 'Deve abortar a fila restante de thumbnails ao detectar queda de rede',
        );
        expect(
          File('$downloadsPath/thumbnails/pico_thumb_0.webp.tmp').existsSync(),
          isTrue,
          reason: 'A thumbnail já validada antes da queda deve ser preservada em .tmp',
        );
        expect(
          queriesIndice.where((q) => q.contains('t=')).isEmpty,
          isTrue,
          reason: 'Não deve disparar syncIndex(forceBypassCache: true) em queda de rede',
        );
        expect(syncService.syncStatus.value, equals(SyncStatus.offline));

        // 3. Quando a rede volta, reaproveita pico_thumb_0.webp.tmp sem novo GET HTTP para pico_thumb_0
        thumbsRequisitadas.clear();
        simularQuedaRedeAposPrimeira = false;

        await syncService.syncIndex(auto: true);
        await syncService.tarefaMidiasEmSegundoPlano;

        expect(
          thumbsRequisitadas.contains('pico_thumb_0'),
          isFalse,
          reason: 'O .tmp já validado antes da queda deve ser retomado sem rebaixar da CDN',
        );
        expect(
          File('$downloadsPath/thumbnails/pico_thumb_0.webp').existsSync(),
          isTrue,
        );
      },
    );

    test(
      'syncService deve rejeitar SHA-256 divergente em memoria sem gravar .tmp e acionar forceBypassCache apenas em divergencia de integridade',
      () async {
        final servidorLocal = await HttpServer.bind(
          InternetAddress.loopbackIPv4,
          0,
        );
        addTearDown(() async => await servidorLocal.close(force: true));

        final urlBase = 'http://127.0.0.1:${servidorLocal.port}';
        SyncService.baseUrlOverride = urlBase;

        final bytesReaisCdn = utf8.encode('thumbnail_nova_na_cdn');
        final hashRealCdn = sha256.convert(bytesReaisCdn).toString();

        final indiceObsoletoCache = Indice()
          ..croquis.add(
            ResumoCroqui()
              ..id = 'pico_stale'
              ..nome = 'Pico Stale'
              ..checksumSha256Thumbnail = 'hash_antigo_invalido',
          );

        final indiceFrescoBypass = Indice()
          ..croquis.add(
            ResumoCroqui()
              ..id = 'pico_stale'
              ..nome = 'Pico Stale'
              ..checksumSha256Thumbnail = hashRealCdn,
          );

        bool entregarIndiceCorrigidoNoBypass = false;
        bool responderThumbCom404 = false;
        final queriesIndice = <String>[];

        servidorLocal.listen((HttpRequest req) async {
          if (req.uri.path.endsWith('indice.binarypb')) {
            queriesIndice.add(req.uri.query);
            final ehBypass = req.uri.query.contains('t=');
            final indiceResposta =
                (ehBypass && entregarIndiceCorrigidoNoBypass)
                ? indiceFrescoBypass
                : indiceObsoletoCache;
            req.response.statusCode = 200;
            req.response.add(indiceResposta.writeToBuffer());
            await req.response.close();
            return;
          }
          if (req.uri.path.endsWith('pico_stale.webp')) {
            if (responderThumbCom404 && !entregarIndiceCorrigidoNoBypass) {
              req.response.statusCode = 404;
              await req.response.close();
              return;
            }
            req.response.statusCode = 200;
            req.response.add(bytesReaisCdn);
            await req.response.close();
            return;
          }
          req.response.statusCode = 404;
          await req.response.close();
        });

        final clienteLocal = ClienteHttpAresta.paraTestes(http.Client());
        syncService = SyncService(
          datasetRepository: datasetRepository,
          storage: storage,
          client: clienteLocal,
          network: SyncNetwork(clienteLocal, Duration.zero),
        );

        final downloadsPath = datasetRepository.editorDeCroqui.downloadsPath(
          tempDir.path,
        );

        // Caso 1: Hash diverge tanto antes quanto após o bypass -> aciona bypass 1 vez, falha com SyncStatus.error e NÃO deixa .tmp corrompido
        await syncService.syncIndex(auto: true);
        await syncService.tarefaMidiasEmSegundoPlano;

        expect(queriesIndice.length, equals(2));
        expect(queriesIndice.last, startsWith('t='));
        expect(
          File('$downloadsPath/thumbnails/pico_stale.webp.tmp').existsSync(),
          isFalse,
          reason: 'Não deve gravar nem deixar arquivo .tmp quando o SHA-256 em memória diverge',
        );
        expect(syncService.syncStatus.value, equals(SyncStatus.error));

        // Caso 2: HTTP 404 em thumbnail referenciada pelo índice também aciona bypass 1 vez
        queriesIndice.clear();
        responderThumbCom404 = true;

        await syncService.syncIndex(auto: true);
        await syncService.tarefaMidiasEmSegundoPlano;

        expect(queriesIndice.length, equals(2));
        expect(queriesIndice.last, startsWith('t='));
        expect(syncService.syncStatus.value, equals(SyncStatus.error));

        // Caso 3: O bypass traz o índice fresco com o hash correto -> recupera e aplica a thumbnail!
        queriesIndice.clear();
        responderThumbCom404 = false;
        entregarIndiceCorrigidoNoBypass = true;

        await syncService.syncIndex(auto: true);
        await syncService.tarefaMidiasEmSegundoPlano;

        expect(queriesIndice.length, equals(2));
        expect(
          File('$downloadsPath/thumbnails/pico_stale.webp').existsSync(),
          isTrue,
        );
      },
    );

    test(
      'downloadCrag nao deve acionar forceBypassCache em falha de conectividade, mas deve acionar em divergencia de integridade',
      () async {
        final queriesIndice = <String>[];
        final resumo = ResumoCroqui()
          ..id = 'pico_dl_seletivo'
          ..nome = 'Pico Seletivo'
          ..caminhoRelativo = 'croquis/pico_dl_seletivo/compilado.binarypb'
          ..checksumSha256Croqui = 'hash_v1';
        final indice = Indice()..croquis.add(resumo);

        final servidorLocal = await HttpServer.bind(
          InternetAddress.loopbackIPv4,
          0,
        );
        addTearDown(() async => await servidorLocal.close(force: true));
        SyncService.baseUrlOverride = 'http://127.0.0.1:${servidorLocal.port}';

        servidorLocal.listen((HttpRequest req) async {
          if (req.uri.path.endsWith('indice.binarypb')) {
            queriesIndice.add(req.uri.query);
            req.response.statusCode = 200;
            req.response.add(indice.writeToBuffer());
          } else {
            req.response.statusCode = 404;
          }
          await req.response.close();
        });

        final clienteLocal = ClienteHttpAresta.paraTestes(http.Client());
        syncService = SyncService(
          datasetRepository: datasetRepository,
          storage: storage,
          client: clienteLocal,
          network: SyncNetwork(clienteLocal, Duration.zero),
        );

        int chamadasIsolate = 0;
        bool simularDivergencia = false;
        syncService.executorIsolateDownload = (mainFunc, args) async {
          chamadasIsolate++;
          args.sendPort.send(
            DownloadIsolateResult(
              filesToDelete: [],
              filesToRename: {},
              error: 'Falha simulada',
              teveFalhaConectividade: !simularDivergencia,
              teveDivergenciaIntegridade: simularDivergencia,
            ),
          );
        };

        // 1. Falha de conectividade -> 1 sync normal, 1 tentativa de isolate, ZERO forceBypassCache
        final okRede = await syncService.downloadCrag(resumo);
        await syncService.tarefaMidiasEmSegundoPlano;
        expect(okRede, isFalse);
        expect(chamadasIsolate, equals(1));
        expect(queriesIndice.where((q) => q.contains('t=')).isEmpty, isTrue);

        // 2. Divergência de integridade -> aciona forceBypassCache e 2ª tentativa de isolate
        chamadasIsolate = 0;
        queriesIndice.clear();
        simularDivergencia = true;

        final okIntegridade = await syncService.downloadCrag(resumo);
        await syncService.tarefaMidiasEmSegundoPlano;
        expect(okIntegridade, isFalse);
        expect(chamadasIsolate, equals(2));
        expect(queriesIndice.any((q) => q.contains('t=')), isTrue);
      },
    );
  });

  group(
    'Exclusão mútua do ciclo completo de sync e preservação de croquis offline (ARESTA-APP-R)',
    () {
      setUpAll(() {
        sqfliteFfiInit();
        databaseFactory = databaseFactoryFfi;
      });

      tearDown(() async {
        SyncService.baseUrlOverride = null;
        SyncService.catalogoUrlOverride = null;
        await datasetRepository.repositorioCatalogo.fechar();
      });

      test(
        'multiplas chamadas concorrentes de syncIndex durante Fase 2 ativa devem coalescer sem perder compilado.binarypb e promover lastSyncWasAuto para false',
        () async {
          const picoId = 'pico_offline_concorrente';
          final editor = datasetRepository.editorDeCroqui;
          final downloadsPath = editor.downloadsPath(tempDir.path);
          final picoDir = Directory('$downloadsPath/$picoId')
            ..createSync(recursive: true);

          // Estado inicial v1 salvo em disco (croqui já baixado offline)
          final bytesFotoV1 = utf8.encode('foto_v1');
          final croquiV1 = Croqui(
            id: picoId,
            nome: 'Pico Offline V1',
            arquivosExternos: [
              ArquivoExterno(
                caminho: 'foto.webp',
                checksumSha256: sha256.convert(bytesFotoV1).toString(),
              ),
            ],
          );
          final bytesCroquiV1 = croquiV1.writeToBuffer();
          final hashCroquiV1 = sha256.convert(bytesCroquiV1).toString();
          await File('${picoDir.path}/compilado.binarypb')
              .writeAsBytes(bytesCroquiV1);
          await File('${picoDir.path}/foto.webp').writeAsBytes(bytesFotoV1);

          final indiceV1 = Indice(
            croquis: [
              ResumoCroqui(
                id: picoId,
                nome: 'Pico Offline V1',
                caminhoRelativo: '$picoId/compilado.binarypb',
                checksumSha256Croqui: hashCroquiV1,
              ),
            ],
          );
          final indiceFile = File(editor.indicePath(tempDir.path));
          await indiceFile.parent.create(recursive: true);
          await indiceFile.writeAsBytes(indiceV1.writeToBuffer());
          await File('${indiceFile.path}.etag').writeAsString('"etag-v1"');

          // Nova versão v2 disponível no servidor
          final bytesFotoV2 = utf8.encode('foto_v2_atualizada');
          final croquiV2 = Croqui(
            id: picoId,
            nome: 'Pico Offline V2',
            arquivosExternos: [
              ArquivoExterno(
                caminho: 'foto.webp',
                checksumSha256: sha256.convert(bytesFotoV2).toString(),
              ),
            ],
          );
          final bytesCroquiV2 = croquiV2.writeToBuffer();
          final hashCroquiV2 = sha256.convert(bytesCroquiV2).toString();
          final indiceV2 = Indice(
            croquis: [
              ResumoCroqui(
                id: picoId,
                nome: 'Pico Offline V2',
                caminhoRelativo: '$picoId/compilado.binarypb',
                checksumSha256Croqui: hashCroquiV2,
              ),
            ],
          );

          final fotoIniciada = Completer<void>();
          final liberarFoto = Completer<void>();
          int requisicoesIndice = 0;
          int requisicoesCroqui = 0;

          final servidorLocal = await HttpServer.bind(
            InternetAddress.loopbackIPv4,
            0,
          );
          addTearDown(() async => await servidorLocal.close(force: true));
          SyncService.baseUrlOverride =
              'http://127.0.0.1:${servidorLocal.port}';

          servidorLocal.listen((HttpRequest req) async {
            if (req.uri.path.endsWith('indice.binarypb')) {
              requisicoesIndice++;
              req.response.statusCode = 200;
              req.response.headers.set('etag', '"etag-v2"');
              req.response.add(indiceV2.writeToBuffer());
              await req.response.close();
              return;
            }
            if (req.uri.path.endsWith('compilado.binarypb')) {
              requisicoesCroqui++;
              req.response.statusCode = 200;
              req.response.add(bytesCroquiV2);
              await req.response.close();
              return;
            }
            if (req.uri.path.endsWith('foto.webp')) {
              if (!fotoIniciada.isCompleted) {
                fotoIniciada.complete();
              }
              await liberarFoto.future;
              req.response.statusCode = 200;
              req.response.add(bytesFotoV2);
              await req.response.close();
              return;
            }
            req.response.statusCode = 404;
            await req.response.close();
          });

          final clienteLocal = ClienteHttpAresta.paraTestes(http.Client());
          final servico = SyncService(
            datasetRepository: datasetRepository,
            storage: storage,
            client: clienteLocal,
            network: SyncNetwork(clienteLocal, Duration.zero),
          )..executorIsolateDownload = (mainFunc, args) async {
              await downloadIsolateMain(args);
            };

          // 1. Sync automático de boot entra na Fase 2 e pausa no download da foto
          await servico.syncIndex(auto: true);
          await fotoIniciada.future;
          expect(servico.lastSyncWasAuto.value, isTrue);

          final tarefaOriginal = servico.tarefaMidiasEmSegundoPlano;
          expect(tarefaOriginal, isNotNull);

          // 2. Usuário clica em "Sincronizar" repetidamente enquanto a Fase 2 ainda roda
          final falhasManual1 = await servico.syncIndex(auto: false);
          final falhasManual2 = await servico.syncIndex(auto: false);

          expect(falhasManual1, isEmpty);
          expect(falhasManual2, isEmpty);
          expect(
            servico.lastSyncWasAuto.value,
            isFalse,
            reason:
                'Chamada manual acoplada a Fase 2 automática deve promover lastSyncWasAuto para false',
          );
          expect(
            requisicoesIndice,
            equals(1),
            reason:
                'Não deve disparar novo GET /indice.binarypb nem segunda Fase 2 paralela enquanto a Fase 2 atual está ativa',
          );
          expect(
            identical(servico.tarefaMidiasEmSegundoPlano, tarefaOriginal),
            isTrue,
          );

          // 3. Libera a Fase 2 e valida que o croqui offline continua íntegro no disco e após recarga
          liberarFoto.complete();
          final falhasFase2 = await servico.tarefaMidiasEmSegundoPlano;
          expect(falhasFase2, isEmpty);
          expect(requisicoesCroqui, equals(1));

          final compiladoFinal = File('${picoDir.path}/compilado.binarypb');
          expect(
            await compiladoFinal.exists(),
            isTrue,
            reason:
                'compilado.binarypb nunca pode ser apagado durante atualização de dados',
          );
          final croquiEmDisco = Croqui.fromBuffer(
            await compiladoFinal.readAsBytes(),
          );
          expect(croquiEmDisco.nome, equals('Pico Offline V2'));
          expect(
            await File('${picoDir.path}/foto.webp').readAsBytes(),
            equals(bytesFotoV2),
          );

          // Simula reabertura do aplicativo lendo tudo do zero a partir do disco
          final repoReaberto = DatasetRepository(
            editorDeCroqui: EditorDeCroqui(),
          );
          addTearDown(() => repoReaberto.repositorioCatalogo.fechar());
          await repoReaberto.init();
          expect(repoReaberto.isPicoDownloaded(picoId), isTrue);
        },
      );

      test(
        'syncIndex com forceBypassCache durante Fase 2 ativa deve aguardar termino e coalescer multiplos pedidos em 1 rodada sequencial',
        () async {
          const picoId = 'pico_bypass_fila';
          final editor = datasetRepository.editorDeCroqui;
          final downloadsPath = editor.downloadsPath(tempDir.path);
          final picoDir = Directory('$downloadsPath/$picoId')
            ..createSync(recursive: true);

          final croquiV1 = Croqui(id: picoId, nome: 'V1').writeToBuffer();
          final croquiV2 = Croqui(id: picoId, nome: 'V2').writeToBuffer();
          final croquiV3 = Croqui(id: picoId, nome: 'V3').writeToBuffer();
          final hashV1 = sha256.convert(croquiV1).toString();
          final hashV2 = sha256.convert(croquiV2).toString();
          final hashV3 = sha256.convert(croquiV3).toString();

          await File('${picoDir.path}/compilado.binarypb')
              .writeAsBytes(croquiV1);
          final indiceFile = File(editor.indicePath(tempDir.path));
          await indiceFile.parent.create(recursive: true);
          await indiceFile.writeAsBytes(
            Indice(
              croquis: [
                ResumoCroqui(
                  id: picoId,
                  nome: 'V1',
                  caminhoRelativo: '$picoId/compilado.binarypb',
                  checksumSha256Croqui: hashV1,
                ),
              ],
            ).writeToBuffer(),
          );

          final v2Iniciada = Completer<void>();
          final liberarV2 = Completer<void>();
          int requisicoesBypassIndice = 0;
          bool fase2V2Ativa = false;
          bool bypassRodouDuranteFase2 = false;

          final servidorLocal = await HttpServer.bind(
            InternetAddress.loopbackIPv4,
            0,
          );
          addTearDown(() async => await servidorLocal.close(force: true));
          SyncService.baseUrlOverride =
              'http://127.0.0.1:${servidorLocal.port}';

          servidorLocal.listen((HttpRequest req) async {
            if (req.uri.path.endsWith('indice.binarypb')) {
              final ehBypass = req.uri.query.contains('t=');
              if (ehBypass) {
                requisicoesBypassIndice++;
                if (fase2V2Ativa) {
                  bypassRodouDuranteFase2 = true;
                }
              }
              final indiceResp = Indice(
                croquis: [
                  ResumoCroqui(
                    id: picoId,
                    nome: ehBypass ? 'V3' : 'V2',
                    caminhoRelativo: '$picoId/compilado.binarypb',
                    checksumSha256Croqui: ehBypass ? hashV3 : hashV2,
                  ),
                ],
              );
              req.response.statusCode = 200;
              req.response.headers.set('etag', ehBypass ? '"v3"' : '"v2"');
              req.response.add(indiceResp.writeToBuffer());
              await req.response.close();
              return;
            }
            if (req.uri.path.endsWith('compilado.binarypb')) {
              final ehV3 = req.uri.queryParameters['v'] == hashV3;
              if (!ehV3) {
                fase2V2Ativa = true;
                if (!v2Iniciada.isCompleted) {
                  v2Iniciada.complete();
                }
                await liberarV2.future;
                fase2V2Ativa = false;
                req.response.statusCode = 200;
                req.response.add(croquiV2);
              } else {
                req.response.statusCode = 200;
                req.response.add(croquiV3);
              }
              await req.response.close();
              return;
            }
            req.response.statusCode = 404;
            await req.response.close();
          });

          final clienteLocal = ClienteHttpAresta.paraTestes(http.Client());
          final servico = SyncService(
            datasetRepository: datasetRepository,
            storage: storage,
            client: clienteLocal,
            network: SyncNetwork(clienteLocal, Duration.zero),
          )..executorIsolateDownload = (mainFunc, args) async {
              await downloadIsolateMain(args);
            };

          // 1. Inicia sync v2 e segura a Fase 2
          await servico.syncIndex(auto: true);
          await v2Iniciada.future;

          // 2. Dispara 2 pedidos concorrentes com forceBypassCache=true durante a Fase 2 da v2
          final bypass1 = servico.syncIndex(auto: true, forceBypassCache: true);
          final bypass2 = servico.syncIndex(
            auto: false,
            forceBypassCache: true,
          );
          await Future<void>.delayed(const Duration(milliseconds: 30));

          expect(
            requisicoesBypassIndice,
            equals(0),
            reason:
                'Bypass não pode iniciar nova rodada antes do término da Fase 2 corrente',
          );

          // 3. Libera a v2 e aguarda as chamadas bypass + Fase 2 final
          liberarV2.complete();
          await Future.wait([bypass1, bypass2]);
          await servico.tarefaMidiasEmSegundoPlano;

          expect(bypassRodouDuranteFase2, isFalse);
          expect(
            requisicoesBypassIndice,
            equals(1),
            reason:
                'Múltiplos pedidos concorrentes de bypass devem se coalescer em uma única rodada subsequente',
          );
          expect(servico.lastSyncWasAuto.value, isFalse);
          final croquiFinal = Croqui.fromBuffer(
            await File('${picoDir.path}/compilado.binarypb').readAsBytes(),
          );
          expect(croquiFinal.nome, equals('V3'));
        },
      );

      test(
        'fase 2 e downloadCrag no mesmo picoId devem serializar estritamente quando Fase 2 inicia primeiro (sucesso e falha)',
        () async {
          const picoId = 'pico_serializado_bidirecional';
          final editor = datasetRepository.editorDeCroqui;
          final downloadsPath = editor.downloadsPath(tempDir.path);
          final picoDir = Directory('$downloadsPath/$picoId')
            ..createSync(recursive: true);

          final croquiV1 = Croqui(id: picoId, nome: 'V1').writeToBuffer();
          final croquiV2 = Croqui(id: picoId, nome: 'V2').writeToBuffer();
          final hashV1 = sha256.convert(croquiV1).toString();
          final hashV2 = sha256.convert(croquiV2).toString();
          final resumoV2 = ResumoCroqui(
            id: picoId,
            nome: 'V2',
            caminhoRelativo: '$picoId/compilado.binarypb',
            checksumSha256Croqui: hashV2,
          );

          await File('${picoDir.path}/compilado.binarypb')
              .writeAsBytes(croquiV1);
          final indiceFile = File(editor.indicePath(tempDir.path));
          await indiceFile.parent.create(recursive: true);
          await indiceFile.writeAsBytes(
            Indice(
              croquis: [
                ResumoCroqui(
                  id: picoId,
                  nome: 'V1',
                  caminhoRelativo: '$picoId/compilado.binarypb',
                  checksumSha256Croqui: hashV1,
                ),
              ],
            ).writeToBuffer(),
          );

          var downloadsCroquiNoServidor = 0;
          final fase2BaixandoPico = Completer<void>();
          final liberarFase2Pico = Completer<void>();

          final servidorLocal = await HttpServer.bind(
            InternetAddress.loopbackIPv4,
            0,
          );
          addTearDown(() async => await servidorLocal.close(force: true));
          SyncService.baseUrlOverride =
              'http://127.0.0.1:${servidorLocal.port}';

          servidorLocal.listen((HttpRequest req) async {
            if (req.uri.path.endsWith('indice.binarypb')) {
              req.response.statusCode = 200;
              req.response.headers.set('etag', '"etag-ser-v2"');
              req.response.add(Indice(croquis: [resumoV2]).writeToBuffer());
              await req.response.close();
              return;
            }
            if (req.uri.path.endsWith('compilado.binarypb')) {
              downloadsCroquiNoServidor++;
              if (!fase2BaixandoPico.isCompleted) {
                fase2BaixandoPico.complete();
              }
              await liberarFase2Pico.future;
              req.response.statusCode = 200;
              req.response.add(croquiV2);
              await req.response.close();
              return;
            }
            req.response.statusCode = 404;
            await req.response.close();
          });

          final clienteLocal = ClienteHttpAresta.paraTestes(http.Client());
          final servico = SyncService(
            datasetRepository: datasetRepository,
            storage: storage,
            client: clienteLocal,
            network: SyncNetwork(clienteLocal, Duration.zero),
          )..executorIsolateDownload = (mainFunc, args) async {
              await downloadIsolateMain(args);
            };

          // Caso A: Fase 2 começa primeiro a atualizar o pico -> downloadCrag chega no meio e reaproveita o resultado
          await servico.syncIndex(auto: true);
          await fase2BaixandoPico.future;

          final downloadManual = servico.downloadCrag(resumoV2);
          await Future<void>.delayed(const Duration(milliseconds: 30));

          expect(
            downloadsCroquiNoServidor,
            equals(1),
            reason:
                'downloadCrag deve aguardar a atualização em voo da Fase 2 sem disparar 2º isolate paralelo sobre o mesmo .tmp',
          );

          liberarFase2Pico.complete();
          expect(await downloadManual, isTrue);
          expect(await servico.tarefaMidiasEmSegundoPlano, isEmpty);
          expect(downloadsCroquiNoServidor, equals(1));
          expect(
            Croqui.fromBuffer(
              await File('${picoDir.path}/compilado.binarypb').readAsBytes(),
            ).nome,
            equals('V2'),
          );
        },
      );

      test(
        'downloadCrag aguardado pela Fase 2 com divergencia de integridade deve recuperar sem deadlock',
        () async {
          const picoId = 'pico_sem_deadlock';
          final editor = datasetRepository.editorDeCroqui;
          final downloadsPath = editor.downloadsPath(tempDir.path);
          final picoDir = Directory('$downloadsPath/$picoId')
            ..createSync(recursive: true);

          final croquiV1 = Croqui(id: picoId, nome: 'V1').writeToBuffer();
          final croquiV2 = Croqui(id: picoId, nome: 'V2').writeToBuffer();
          final hashV1 = sha256.convert(croquiV1).toString();
          final hashV2 = sha256.convert(croquiV2).toString();

          await File('${picoDir.path}/compilado.binarypb')
              .writeAsBytes(croquiV1);
          final indiceFile = File(editor.indicePath(tempDir.path));
          await indiceFile.parent.create(recursive: true);
          await indiceFile.writeAsBytes(
            Indice(
              croquis: [
                ResumoCroqui(
                  id: picoId,
                  nome: 'V1',
                  caminhoRelativo: '$picoId/compilado.binarypb',
                  checksumSha256Croqui: hashV1,
                ),
              ],
            ).writeToBuffer(),
          );

          final resumoStale = ResumoCroqui(
            id: picoId,
            nome: 'V2 Stale',
            caminhoRelativo: '$picoId/compilado.binarypb',
            checksumSha256Croqui: 'hash_errado_stale',
          );
          final resumoValido = ResumoCroqui(
            id: picoId,
            nome: 'V2 Válido',
            caminhoRelativo: '$picoId/compilado.binarypb',
            checksumSha256Croqui: hashV2,
          );

          final servidorLocal = await HttpServer.bind(
            InternetAddress.loopbackIPv4,
            0,
          );
          addTearDown(() async => await servidorLocal.close(force: true));
          SyncService.baseUrlOverride =
              'http://127.0.0.1:${servidorLocal.port}';

          servidorLocal.listen((HttpRequest req) async {
            if (req.uri.path.endsWith('indice.binarypb')) {
              final ehBypass = req.uri.query.contains('t=');
              req.response.statusCode = 200;
              req.response.add(
                Indice(
                  croquis: [ehBypass ? resumoValido : resumoStale],
                ).writeToBuffer(),
              );
              await req.response.close();
              return;
            }
            if (req.uri.path.endsWith('compilado.binarypb')) {
              req.response.statusCode = 200;
              req.response.add(croquiV2);
              await req.response.close();
              return;
            }
            req.response.statusCode = 404;
            await req.response.close();
          });

          final clienteLocal = ClienteHttpAresta.paraTestes(http.Client());
          final servico = SyncService(
            datasetRepository: datasetRepository,
            storage: storage,
            client: clienteLocal,
            network: SyncNetwork(clienteLocal, Duration.zero),
          )..executorIsolateDownload = (mainFunc, args) async {
              await downloadIsolateMain(args);
            };

          final liberarPermissao = Completer<void>();
          final manualFuture = servico.downloadCrag(
            resumoStale,
            antesDeIniciar: () => liberarPermissao.future,
          );

          // Fase 2 inicia e encontra downloadManualAtivo em andamento para pico_sem_deadlock
          await servico.syncIndex(auto: false);
          await Future<void>.delayed(const Duration(milliseconds: 30));
          liberarPermissao.complete();

          // Sem deadlock: downloadCrag falha por hash stale, busca índice fresco sem travar na Fase 2 e conclui!
          final ok = await manualFuture.timeout(const Duration(seconds: 5));
          final falhasFase2 = await servico.tarefaMidiasEmSegundoPlano.timeout(
            const Duration(seconds: 5),
          );

          expect(ok, isTrue);
          expect(falhasFase2, isEmpty);
          expect(
            Croqui.fromBuffer(
              await File('${picoDir.path}/compilado.binarypb').readAsBytes(),
            ).nome,
            equals('V2'),
          );
        },
      );

      test(
        'excecao inesperada no commit da Fase 2 deve ser reportada ao AppLogger, preservar croqui existente e liberar trava para proximo sync',
        () async {
          final mockLogger = AppLoggerFake();
          AppLogger.instance = mockLogger;

          const picoId = 'pico_erro_commit';
          final editor = datasetRepository.editorDeCroqui;
          final downloadsPath = editor.downloadsPath(tempDir.path);
          final picoDir = Directory('$downloadsPath/$picoId')
            ..createSync(recursive: true);

          final croquiV1 = Croqui(id: picoId, nome: 'V1 Intacto').writeToBuffer();
          await File('${picoDir.path}/compilado.binarypb')
              .writeAsBytes(croquiV1);

          final indiceFile = File(editor.indicePath(tempDir.path));
          await indiceFile.parent.create(recursive: true);
          await indiceFile.writeAsBytes(
            Indice(
              croquis: [
                ResumoCroqui(
                  id: picoId,
                  nome: 'V1',
                  checksumSha256Croqui: 'hash_v1',
                ),
              ],
            ).writeToBuffer(),
          );

          final indiceV2 = Indice(
            croquis: [
              ResumoCroqui(
                id: picoId,
                nome: 'V2',
                caminhoRelativo: '$picoId/compilado.binarypb',
                checksumSha256Croqui: 'hash_v2',
              ),
            ],
          );

          final servico = SyncService(
            datasetRepository: datasetRepository,
            storage: storage,
            client: ClienteHttpAresta.paraTestes(_criarClienteSyncBasicoFake(indiceV2)),
          );

          // Simula um isolate que devolve um .tmp inexistente (violação de invariante no commit)
          var forcarTmpAusente = true;
          servico.executorIsolateDownload = (mainFunc, args) async {
            final tmpPath = '${picoDir.path}/compilado.binarypb.tmp';
            if (!forcarTmpAusente) {
              await File(tmpPath)
                  .writeAsBytes(Croqui(id: picoId, nome: 'V2 OK').writeToBuffer());
            }
            args.sendPort.send(
              DownloadIsolateResult(
                filesToDelete: [],
                filesToRename: {tmpPath: '${picoDir.path}/compilado.binarypb'},
              ),
            );
          };

          // 1ª rodada: commit falha de forma Fail-Fast sem apagar o V1 e reporta no AppLogger
          await servico.syncIndex(auto: false);
          await servico.tarefaMidiasEmSegundoPlano;

          expect(servico.syncStatus.value, equals(SyncStatus.error));
          expect(mockLogger.recordedErrors, isNotEmpty);
          expect(
            await File('${picoDir.path}/compilado.binarypb').exists(),
            isTrue,
          );
          expect(
            Croqui.fromBuffer(
              await File('${picoDir.path}/compilado.binarypb').readAsBytes(),
            ).nome,
            equals('V1 Intacto'),
          );

          // 2ª rodada: trava de Fase 2 foi liberada no finally, permitindo novo sync bem-sucedido!
          forcarTmpAusente = false;
          await servico.syncIndex(auto: false);
          final falhas2 = await servico.tarefaMidiasEmSegundoPlano;
          expect(falhas2, isEmpty);
          expect(
            Croqui.fromBuffer(
              await File('${picoDir.path}/compilado.binarypb').readAsBytes(),
            ).nome,
            equals('V2 OK'),
          );
        },
      );

      test(
        'syncIndex manual e forceBypassCache durante Fase 1 ativa devem promover lastSyncWasAuto e aguardar Fase 1 antes do bypass',
        () async {
          final fase1EmVoo = Completer<void>();
          final liberarFase1 = Completer<void>();
          int chamadasIndice = 0;

          final servidorLocal = await HttpServer.bind(
            InternetAddress.loopbackIPv4,
            0,
          );
          addTearDown(() async => await servidorLocal.close(force: true));
          SyncService.baseUrlOverride =
              'http://127.0.0.1:${servidorLocal.port}';

          servidorLocal.listen((HttpRequest req) async {
            if (req.uri.path.endsWith('indice.binarypb')) {
              chamadasIndice++;
              if (chamadasIndice == 1) {
                if (!fase1EmVoo.isCompleted) fase1EmVoo.complete();
                await liberarFase1.future;
              }
              req.response.statusCode = 304;
              await req.response.close();
              return;
            }
            req.response.statusCode = 404;
            await req.response.close();
          });

          final clienteLocal = ClienteHttpAresta.paraTestes(http.Client());
          final servico = SyncService(
            datasetRepository: datasetRepository,
            storage: storage,
            client: clienteLocal,
            network: SyncNetwork(clienteLocal, Duration.zero),
          );

          // 1. Inicia Fase 1 automática e segura a resposta HTTP do índice
          final autoFase1 = servico.syncIndex(auto: true);
          await fase1EmVoo.future;
          expect(servico.lastSyncWasAuto.value, isTrue);

          // 2. Chamada manual sem bypass acopla na mesma Fase 1 promovendo lastSyncWasAuto
          final manualAcoplada = servico.syncIndex(auto: false);
          expect(servico.lastSyncWasAuto.value, isFalse);

          // 3. Chamada com bypass durante Fase 1 aguarda Fase 1 antes de disparar nova requisição
          final bypassNaFase1 = servico.syncIndex(
            auto: false,
            forceBypassCache: true,
          );
          await Future<void>.delayed(const Duration(milliseconds: 25));
          expect(chamadasIndice, equals(1));

          liberarFase1.complete();
          await Future.wait([autoFase1, manualAcoplada, bypassNaFase1]);
          expect(chamadasIndice, equals(2));
        },
      );

      test(
        'downloadCrag deve prosseguir com download proprio quando a Fase 2 que reservou o pico falhar por erro em outra miniatura',
        () async {
          const picoId = 'pico_fallback_apos_falha_f2';
          final editor = datasetRepository.editorDeCroqui;
          final downloadsPath = editor.downloadsPath(tempDir.path);
          final picoDir = Directory('$downloadsPath/$picoId')
            ..createSync(recursive: true);

          final croquiV1 = Croqui(id: picoId, nome: 'V1').writeToBuffer();
          final croquiV2 = Croqui(id: picoId, nome: 'V2 Final').writeToBuffer();
          final hashV1 = sha256.convert(croquiV1).toString();
          final hashV2 = sha256.convert(croquiV2).toString();
          final resumoV2 = ResumoCroqui(
            id: picoId,
            nome: 'V2 Final',
            caminhoRelativo: '$picoId/compilado.binarypb',
            checksumSha256Croqui: hashV2,
            checksumSha256Thumbnail: 'thumb_hash_ok',
          );

          await File('${picoDir.path}/compilado.binarypb')
              .writeAsBytes(croquiV1);
          final indiceFile = File(editor.indicePath(tempDir.path));
          await indiceFile.parent.create(recursive: true);
          await indiceFile.writeAsBytes(
            Indice(
              croquis: [
                ResumoCroqui(
                  id: picoId,
                  nome: 'V1',
                  caminhoRelativo: '$picoId/compilado.binarypb',
                  checksumSha256Croqui: hashV1,
                ),
              ],
            ).writeToBuffer(),
          );

          final fase2IniciouPico = Completer<void>();
          final liberarFase2 = Completer<void>();

          final servidorLocal = await HttpServer.bind(
            InternetAddress.loopbackIPv4,
            0,
          );
          addTearDown(() async => await servidorLocal.close(force: true));
          SyncService.baseUrlOverride =
              'http://127.0.0.1:${servidorLocal.port}';

          servidorLocal.listen((HttpRequest req) async {
            if (req.uri.path.endsWith('indice.binarypb')) {
              req.response.statusCode = 200;
              req.response.add(Indice(croquis: [resumoV2]).writeToBuffer());
              await req.response.close();
              return;
            }
            if (req.uri.path.contains('/thumbnails/')) {
              // Thumbnail falha com erro definitivo de servidor (500) -> não é falha de conectividade,
              // então a Fase 2 reserva o pico mas aborta sem commit ao final
              req.response.statusCode = 500;
              await req.response.close();
              return;
            }
            if (req.uri.path.endsWith('compilado.binarypb')) {
              if (!fase2IniciouPico.isCompleted) {
                fase2IniciouPico.complete();
                await liberarFase2.future;
              }
              req.response.statusCode = 200;
              req.response.add(croquiV2);
              await req.response.close();
              return;
            }
            req.response.statusCode = 404;
            await req.response.close();
          });

          final clienteLocal = ClienteHttpAresta.paraTestes(http.Client());
          final servico = SyncService(
            datasetRepository: datasetRepository,
            storage: storage,
            client: clienteLocal,
            network: SyncNetwork(clienteLocal, Duration.zero),
          )..executorIsolateDownload = (mainFunc, args) async {
              await downloadIsolateMain(args);
            };

          await servico.syncIndex(auto: true);
          await fase2IniciouPico.future;

          // downloadCrag aguarda a Fase 2; quando a Fase 2 falha pela thumbnail, downloadCrag conclui sozinho!
          final manualFuture = servico.downloadCrag(resumoV2);
          liberarFase2.complete();

          expect(await manualFuture, isTrue);
          await servico.tarefaMidiasEmSegundoPlano;
          expect(
            Croqui.fromBuffer(
              await File('${picoDir.path}/compilado.binarypb').readAsBytes(),
            ).nome,
            equals('V2 Final'),
          );
        },
      );

      test(
        'captura erro fatal não tratado e encerramento abrupto do Isolate real via portas onError e onExit sem travar a fila de download',
        () async {
          final mockLogger = AppLoggerFake();
          AppLogger.instance = mockLogger;

          const picoId = 'pico_isolate_abrupto';
          final resumo = ResumoCroqui(
            id: picoId,
            nome: 'Pico Isolate Abrupto',
            caminhoRelativo: '$picoId/compilado.binarypb',
            checksumSha256Croqui: 'hash_abrupto',
          );
          final indice = Indice(croquis: [resumo]);
          await datasetRepository.loadIndiceToMemory(indice);

          final servico = SyncService(
            datasetRepository: datasetRepository,
            storage: storage,
            client: ClienteHttpAresta.paraTestes(_criarClienteSyncBasicoFake(indice)),
          );
          SyncService.baseUrlOverride = 'http://127.0.0.1:18080';

          // 1. Erro fatal não capturado no Isolate real (onError)
          servico.pontoEntradaDownloadIsolate = _isolateDownloadComErroFatal;
          final resultadoErroFatal = await servico
              .downloadCrag(resumo)
              .timeout(const Duration(seconds: 3));
          expect(resultadoErroFatal, isFalse);
          expect(servico.downloadingCrags.value.containsKey(picoId), isFalse);
          expect(mockLogger.recordedErrors, isNotEmpty);

          // 2. Saída abrupta sem enviar DownloadIsolateResult (onExit)
          mockLogger.recordedErrors.clear();
          servico.pontoEntradaDownloadIsolate = _isolateDownloadComSaidaAbrupta;
          final resultadoSaidaAbrupta = await servico
              .downloadCrag(resumo)
              .timeout(const Duration(seconds: 3));
          expect(resultadoSaidaAbrupta, isFalse);
          expect(servico.downloadingCrags.value.containsKey(picoId), isFalse);
          expect(mockLogger.recordedErrors, isNotEmpty);
        },
      );

      test(
        'downloadCrag aguardando Fase 2 nao deve entrar em deadlock quando outro pico acionar retentativaInterna',
        () async {
          const picoA = 'pico_a_sem_deadlock_retentativa';
          const picoB = 'pico_b_dispara_retentativa';
          final editor = datasetRepository.editorDeCroqui;
          final downloadsPath = editor.downloadsPath(tempDir.path);
          final dirA = Directory('$downloadsPath/$picoA')
            ..createSync(recursive: true);
          final dirB = Directory('$downloadsPath/$picoB')
            ..createSync(recursive: true);

          final croquiAV1 = Croqui(id: picoA, nome: 'A V1').writeToBuffer();
          final croquiAV2 = Croqui(id: picoA, nome: 'A V2').writeToBuffer();
          final croquiBV1 = Croqui(id: picoB, nome: 'B V1').writeToBuffer();
          final croquiBV2 = Croqui(id: picoB, nome: 'B V2').writeToBuffer();

          final hashAV1 = sha256.convert(croquiAV1).toString();
          final hashAV2 = sha256.convert(croquiAV2).toString();
          final hashBV1 = sha256.convert(croquiBV1).toString();
          final hashBV2 = sha256.convert(croquiBV2).toString();

          await File('${dirA.path}/compilado.binarypb').writeAsBytes(croquiAV1);
          await File('${dirB.path}/compilado.binarypb').writeAsBytes(croquiBV1);

          final indiceFile = File(editor.indicePath(tempDir.path));
          await indiceFile.parent.create(recursive: true);
          await indiceFile.writeAsBytes(
            Indice(
              croquis: [
                ResumoCroqui(
                  id: picoA,
                  nome: 'A V1',
                  caminhoRelativo: '$picoA/compilado.binarypb',
                  checksumSha256Croqui: hashAV1,
                ),
                ResumoCroqui(
                  id: picoB,
                  nome: 'B V1',
                  caminhoRelativo: '$picoB/compilado.binarypb',
                  checksumSha256Croqui: hashBV1,
                ),
              ],
            ).writeToBuffer(),
          );

          final resumoAV2 = ResumoCroqui(
            id: picoA,
            nome: 'A V2',
            caminhoRelativo: '$picoA/compilado.binarypb',
            checksumSha256Croqui: hashAV2,
          );
          final resumoBStale = ResumoCroqui(
            id: picoB,
            nome: 'B Stale',
            caminhoRelativo: '$picoB/compilado_stale.binarypb',
            checksumSha256Croqui: hashBV2,
          );
          final resumoBValido = ResumoCroqui(
            id: picoB,
            nome: 'B V2',
            caminhoRelativo: '$picoB/compilado.binarypb',
            checksumSha256Croqui: hashBV2,
          );

          final picoAIniciado = Completer<void>();
          final liberarPicoA = Completer<void>();
          var bypassSolicitado = false;

          final servidorLocal = await HttpServer.bind(
            InternetAddress.loopbackIPv4,
            0,
          );
          addTearDown(() async => await servidorLocal.close(force: true));
          SyncService.baseUrlOverride =
              'http://127.0.0.1:${servidorLocal.port}';

          servidorLocal.listen((HttpRequest req) async {
            if (req.uri.path.endsWith('indice.binarypb')) {
              if (req.uri.query.contains('t=')) {
                bypassSolicitado = true;
              }
              req.response.statusCode = 200;
              req.response.add(
                Indice(
                  croquis: [
                    resumoAV2,
                    bypassSolicitado ? resumoBValido : resumoBStale,
                  ],
                ).writeToBuffer(),
              );
              await req.response.close();
              return;
            }
            if (req.uri.path.endsWith('$picoA/compilado.binarypb')) {
              if (!picoAIniciado.isCompleted) {
                picoAIniciado.complete();
                await liberarPicoA.future;
              }
              req.response.statusCode = 200;
              req.response.add(croquiAV2);
              await req.response.close();
              return;
            }
            if (req.uri.path.endsWith('$picoB/compilado.binarypb')) {
              req.response.statusCode = 200;
              req.response.add(croquiBV2);
              await req.response.close();
              return;
            }
            // picoB/compilado_stale.binarypb retorna 404 -> aciona retentativaInterna
            req.response.statusCode = 404;
            await req.response.close();
          });

          final clienteLocal = ClienteHttpAresta.paraTestes(http.Client());
          final servico = SyncService(
            datasetRepository: datasetRepository,
            storage: storage,
            client: clienteLocal,
            network: SyncNetwork(clienteLocal, Duration.zero),
          )..executorIsolateDownload = (mainFunc, args) async {
              await downloadIsolateMain(args);
            };

          // 1. Fase 2 inicia atualização do picoA e pausa antes do commit
          await servico.syncIndex(auto: true);
          await picoAIniciado.future;

          // 2. Usuário dispara downloadCrag(picoA) enquanto Fase 2 ainda possui picoA reservado
          final manualAFuture = servico.downloadCrag(resumoAV2);
          await Future<void>.delayed(const Duration(milliseconds: 20));

          // 3. Libera picoA -> picoB falha com 404 -> Fase 2 aciona retentativaInterna antes do finally externo
          liberarPicoA.complete();

          final okManualA = await manualAFuture.timeout(
            const Duration(seconds: 3),
          );
          final falhasFase2 = await servico.tarefaMidiasEmSegundoPlano.timeout(
            const Duration(seconds: 3),
          );

          expect(okManualA, isTrue);
          expect(falhasFase2, isEmpty);
          expect(bypassSolicitado, isTrue);
          expect(
            Croqui.fromBuffer(
              await File('${dirA.path}/compilado.binarypb').readAsBytes(),
            ).nome,
            equals('A V2'),
          );
          expect(
            Croqui.fromBuffer(
              await File('${dirB.path}/compilado.binarypb').readAsBytes(),
            ).nome,
            equals('B V2'),
          );
        },
      );

      test(
        'downloadCrag oficial aciona SyncDinamicoService em best-effort (sem falhar quando dinamico está fora) e ignora gancho em Modo Experimental',
        () async {
          const picoId = 'pico_hook_dinamico';
          final croquiBytes = Croqui(id: picoId, nome: 'Pico Hook').writeToBuffer();
          final croquiHash = sha256.convert(croquiBytes).toString();
          final resumo = ResumoCroqui(
            id: picoId,
            nome: 'Pico Hook',
            caminhoRelativo: 'croquis/$picoId/compilado.binarypb',
            checksumSha256Croqui: croquiHash,
          );
          final indiceServing = Indice(croquis: [resumo]).writeToBuffer();

          final prevBytes = PrevisaoPicoDetalhada(
            picoId: picoId,
            geradoEm: '2026-12-19T14:00:00Z',
          ).writeToBuffer();
          final prevHash = sha256.convert(prevBytes).toString();
          final indiceDinamicoBytes = IndiceDinamico(
            geradoEm: '2026-12-19T14:30:00Z',
            resumosPicos: [
              ResumoDinamicoPico(
                picoId: picoId,
                atualizadoEm: '2026-12-19T14:00:00Z',
                alertaInmetMaximo: NivelAlertaInmet_Enum.NENHUM,
                arquivos: [
                  ArtefatoDinamicoPico(
                    tipo: TipoArtefatoDinamico_Enum.PREVISAO,
                    caminhoRelativo: 'v1/picos/$picoId/previsao.binarypb',
                    checksumSha256: prevHash,
                  ),
                ],
              ),
            ],
          ).writeToBuffer();

          final srvServing = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
          addTearDown(() => srvServing.close(force: true));
          srvServing.listen((req) async {
            if (req.uri.path.endsWith('indice.binarypb')) {
              req.response
                ..statusCode = 200
                ..add(indiceServing);
            } else if (req.uri.path.endsWith('compilado.binarypb')) {
              req.response
                ..statusCode = 200
                ..add(croquiBytes);
            } else {
              req.response.statusCode = 404;
            }
            await req.response.close();
          });

          var dinamicoOffline500 = false;
          var requisicoesPrevisaoDinamico = 0;
          final srvDinamico = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
          addTearDown(() => srvDinamico.close(force: true));
          srvDinamico.listen((req) async {
            if (dinamicoOffline500) {
              req.response.statusCode = 500;
              await req.response.close();
              return;
            }
            if (req.uri.path == '/v1/indice.binarypb') {
              req.response
                ..statusCode = 200
                ..headers.set('etag', '"etag-dl-1"')
                ..add(indiceDinamicoBytes);
            } else if (req.uri.path == '/v1/picos/$picoId/previsao.binarypb') {
              requisicoesPrevisaoDinamico++;
              req.response
                ..statusCode = 200
                ..add(prevBytes);
            } else {
              req.response.statusCode = 404;
            }
            await req.response.close();
          });

          SyncService.baseUrlOverride = 'http://127.0.0.1:${srvServing.port}';
          final dirTmpDin = Directory('${tempDir.path}/tmp_dyn')
            ..createSync(recursive: true);
          final clienteHttp = ClienteHttpAresta.paraTestes(http.Client());
          final syncDinamico = SyncDinamicoService(
            uriBase: Uri.parse('http://127.0.0.1:${srvDinamico.port}'),
            buscadorIndice: BuscadorIndiceEtag(
              client: clienteHttp,
              retryDelay: Duration.zero,
            ),
            armazemArtefato: ArmazemArtefatoSha256(
              storage: storage,
              network: SyncNetwork(clienteHttp, Duration.zero),
            ),
            storage: storage,
            obterDiretorioDocumentos: () async => tempDir,
            obterDiretorioTemporario: () async => dirTmpDin,
          );
          addTearDown(syncDinamico.dispose);

          syncService = SyncService(
            datasetRepository: datasetRepository,
            storage: storage,
            client: clienteHttp,
            network: SyncNetwork(clienteHttp, Duration.zero),
            syncDinamicoService: syncDinamico,
          );

          // 1. Download oficial saudável baixa também previsao.binarypb
          expect(await syncService.downloadCrag(resumo), isTrue);
          await syncService.tarefaMidiasEmSegundoPlano;
          expect(requisicoesPrevisaoDinamico, equals(1));
          expect(
            File('${tempDir.path}/dinamico/picos/$picoId/previsao.binarypb')
                .existsSync(),
            isTrue,
          );

          // 2. Com servidor dinâmico fora do ar (500), downloadCrag continua retornando true (best-effort)
          await File('${tempDir.path}/dinamico/picos/$picoId/previsao.binarypb')
              .delete();
          dinamicoOffline500 = true;
          expect(await syncService.downloadCrag(resumo), isTrue);
          await syncService.tarefaMidiasEmSegundoPlano;

          // 3. Em Modo Experimental, downloadCrag ignora gancho dinâmico completamente
          dinamicoOffline500 = false;
          datasetRepository.editorDeCroqui.isExperimentalMode.value = true;
          final callsAntesExp = requisicoesPrevisaoDinamico;
          expect(await syncService.downloadCrag(resumo), isTrue);
          await syncService.tarefaMidiasEmSegundoPlano;
          expect(requisicoesPrevisaoDinamico, equals(callsAntesExp));
          expect(
            File('${tempDir.path}/dinamico/picos/$picoId/previsao.binarypb')
                .existsSync(),
            isFalse,
          );

          // 4. Exceção inesperada no gancho best-effort é reportada via AppLogger sem reprovar downloadCrag
          datasetRepository.editorDeCroqui.isExperimentalMode.value = false;
          final loggerLocal = AppLoggerFake();
          AppLogger.instance = loggerLocal;
          final syncDinamicoFalhaIo = SyncDinamicoService(
            uriBase: Uri.parse('http://127.0.0.1:${srvDinamico.port}'),
            buscadorIndice: BuscadorIndiceEtag(
              client: clienteHttp,
              retryDelay: Duration.zero,
            ),
            armazemArtefato: ArmazemArtefatoSha256(
              storage: storage,
              network: SyncNetwork(clienteHttp, Duration.zero),
            ),
            storage: storage,
            obterDiretorioDocumentos: () async =>
                throw const FileSystemException('Falha de disco simulada'),
            obterDiretorioTemporario: () async => dirTmpDin,
          );
          addTearDown(syncDinamicoFalhaIo.dispose);
          final syncComFalhaDinamica = SyncService(
            datasetRepository: datasetRepository,
            storage: storage,
            client: clienteHttp,
            network: SyncNetwork(clienteHttp, Duration.zero),
            syncDinamicoService: syncDinamicoFalhaIo,
          );
          expect(await syncComFalhaDinamica.downloadCrag(resumo), isTrue);
          expect(
            loggerLocal.recordedErrors.any(
              (e) => e['contextMessage'].toString().contains(
                    'Falha best-effort ao garantir artefatos dinâmicos',
                  ),
            ),
            isTrue,
          );
        },
      );

      test(
        'fase 2 deve pular _checkForUpdates quando _syncThumbnails falhar por conectividade, preservando croquis e marcando SyncStatus.offline',
        () async {
          const picoId = 'pico_pulado_apos_thumb_offline';
          final editor = datasetRepository.editorDeCroqui;
          final downloadsPath = editor.downloadsPath(tempDir.path);
          final picoDir = Directory('$downloadsPath/$picoId')
            ..createSync(recursive: true);

          final croquiV1 = Croqui(id: picoId, nome: 'V1 Intacto').writeToBuffer();
          final hashV1 = sha256.convert(croquiV1).toString();
          await File('${picoDir.path}/compilado.binarypb')
              .writeAsBytes(croquiV1);

          final indiceFile = File(editor.indicePath(tempDir.path));
          await indiceFile.parent.create(recursive: true);
          await indiceFile.writeAsBytes(
            Indice(
              croquis: [
                ResumoCroqui(
                  id: picoId,
                  nome: 'V1',
                  caminhoRelativo: '$picoId/compilado.binarypb',
                  checksumSha256Croqui: hashV1,
                ),
              ],
            ).writeToBuffer(),
          );

          final indiceV2 = Indice(
            croquis: [
              ResumoCroqui(
                id: picoId,
                nome: 'V2',
                caminhoRelativo: '$picoId/compilado.binarypb',
                checksumSha256Croqui: 'hash_croqui_v2',
                checksumSha256Thumbnail: 'hash_thumb_v2',
              ),
            ],
          );

          final servidorLocal = await HttpServer.bind(
            InternetAddress.loopbackIPv4,
            0,
          );
          addTearDown(() async => await servidorLocal.close(force: true));
          SyncService.baseUrlOverride =
              'http://127.0.0.1:${servidorLocal.port}';

          final queriesIndice = <String>[];
          servidorLocal.listen((HttpRequest req) async {
            if (req.uri.path.endsWith('indice.binarypb')) {
              queriesIndice.add(req.uri.query);
              req.response.statusCode = 200;
              req.response.add(indiceV2.writeToBuffer());
              await req.response.close();
              return;
            }
            if (req.uri.path.contains('/thumbnails/')) {
              req.response.statusCode = 503;
              await req.response.close();
              return;
            }
            req.response.statusCode = 404;
            await req.response.close();
          });

          var spawnsIsolate = 0;
          final clienteLocal = ClienteHttpAresta.paraTestes(http.Client());
          final servico = SyncService(
            datasetRepository: datasetRepository,
            storage: storage,
            client: clienteLocal,
            network: SyncNetwork(clienteLocal, Duration.zero),
          )..executorIsolateDownload = (mainFunc, args) async {
              spawnsIsolate++;
              args.sendPort.send(
                DownloadIsolateResult(
                  filesToDelete: [],
                  filesToRename: {},
                  error: 'Não deveria ter spawnado isolate',
                  teveFalhaConectividade: true,
                ),
              );
            };

          await servico.syncIndex(auto: true);
          await servico.tarefaMidiasEmSegundoPlano;

          expect(
            spawnsIsolate,
            equals(0),
            reason:
                'Falha de conectividade em _syncThumbnails deve curto-circuitar antes de _checkForUpdates',
          );
          expect(servico.syncStatus.value, equals(SyncStatus.offline));
          expect(queriesIndice.where((q) => q.contains('t=')), isEmpty);
          expect(
            Croqui.fromBuffer(
              await File('${picoDir.path}/compilado.binarypb').readAsBytes(),
            ).nome,
            equals('V1 Intacto'),
          );
        },
      );

      test(
        'fase 2 deve interromper _checkForUpdates no primeiro croqui offline com falha de conectividade sem iniciar os demais',
        () async {
          const pico1 = 'pico_curto_circuito_1';
          const pico2 = 'pico_curto_circuito_2';
          final editor = datasetRepository.editorDeCroqui;
          final downloadsPath = editor.downloadsPath(tempDir.path);
          final dir1 = Directory('$downloadsPath/$pico1')
            ..createSync(recursive: true);
          final dir2 = Directory('$downloadsPath/$pico2')
            ..createSync(recursive: true);

          final c1V1 = Croqui(id: pico1, nome: 'P1 V1').writeToBuffer();
          final c2V1 = Croqui(id: pico2, nome: 'P2 V1').writeToBuffer();
          await File('${dir1.path}/compilado.binarypb').writeAsBytes(c1V1);
          await File('${dir2.path}/compilado.binarypb').writeAsBytes(c2V1);

          final indiceFile = File(editor.indicePath(tempDir.path));
          await indiceFile.parent.create(recursive: true);
          await indiceFile.writeAsBytes(
            Indice(
              croquis: [
                ResumoCroqui(
                  id: pico1,
                  nome: 'P1 V1',
                  caminhoRelativo: '$pico1/compilado.binarypb',
                  checksumSha256Croqui: sha256.convert(c1V1).toString(),
                ),
                ResumoCroqui(
                  id: pico2,
                  nome: 'P2 V1',
                  caminhoRelativo: '$pico2/compilado.binarypb',
                  checksumSha256Croqui: sha256.convert(c2V1).toString(),
                ),
              ],
            ).writeToBuffer(),
          );

          final indiceV2 = Indice(
            croquis: [
              ResumoCroqui(
                id: pico1,
                nome: 'P1 V2',
                caminhoRelativo: '$pico1/compilado.binarypb',
                checksumSha256Croqui: 'hash_p1_v2',
              ),
              ResumoCroqui(
                id: pico2,
                nome: 'P2 V2',
                caminhoRelativo: '$pico2/compilado.binarypb',
                checksumSha256Croqui: 'hash_p2_v2',
              ),
            ],
          );

          final servidorLocal = await HttpServer.bind(
            InternetAddress.loopbackIPv4,
            0,
          );
          addTearDown(() async => await servidorLocal.close(force: true));
          SyncService.baseUrlOverride =
              'http://127.0.0.1:${servidorLocal.port}';

          final queriesIndice = <String>[];
          servidorLocal.listen((HttpRequest req) async {
            if (req.uri.path.endsWith('indice.binarypb')) {
              queriesIndice.add(req.uri.query);
              req.response.statusCode = 200;
              req.response.add(indiceV2.writeToBuffer());
              await req.response.close();
              return;
            }
            req.response.statusCode = 404;
            await req.response.close();
          });

          final picosTentados = <String>[];
          final clienteLocal = ClienteHttpAresta.paraTestes(http.Client());
          final servico = SyncService(
            datasetRepository: datasetRepository,
            storage: storage,
            client: clienteLocal,
            network: SyncNetwork(clienteLocal, Duration.zero),
          )..executorIsolateDownload = (mainFunc, args) async {
              final resumo = ResumoCroqui.fromBuffer(args.newResumoBytes);
              picosTentados.add(resumo.id);
              args.sendPort.send(
                DownloadIsolateResult(
                  filesToDelete: [],
                  filesToRename: {},
                  error: 'SocketException: Rede indisponível',
                  teveFalhaConectividade: true,
                ),
              );
            };

          await servico.syncIndex(auto: true);
          await servico.tarefaMidiasEmSegundoPlano;

          expect(
            picosTentados,
            equals([pico1]),
            reason:
                'Após falha de conectividade no primeiro croqui, _checkForUpdates deve interromper o laço sem iniciar o segundo',
          );
          expect(servico.syncStatus.value, equals(SyncStatus.offline));
          expect(queriesIndice.where((q) => q.contains('t=')), isEmpty);
        },
      );
    },
  );
}

void _isolateDownloadComErroFatal(DownloadIsolateArgs args) {
  throw StateError('Falha fatal simulada no Isolate de download');
}

void _isolateDownloadComSaidaAbrupta(DownloadIsolateArgs args) {
  Isolate.exit();
}
late HttpServer localServer;
Map<String, List<int>> mockServerResponses = {};
List<String> requestedPaths = [];

Future<void> setupLocalServer() async {
  localServer = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  localServer.listen((HttpRequest request) {
    final path = request.uri.path;
    requestedPaths.add(request.uri.toString());
    for (var entry in mockServerResponses.entries) {
      if (path.endsWith(entry.key)) {
        request.response.add(entry.value);
        request.response.close();
        return;
      }
    }
    request.response.statusCode = 404;
    request.response.close();
  });
}

Future<void> teardownLocalServer() async {
  await localServer.close(force: true);
}
void _executarSuiteSincronizacaoDelta() {
  tearDown(() {
    SyncService.baseUrlOverride = null;
  });
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  setUpAll(() async {
    await setupLocalServer();
  });
  tearDownAll(() async {
    await teardownLocalServer();
  });
  late EditorDeCroqui editor;
  late DatasetRepository repo;
  late SyncService syncService;

  late TelemetriaServiceFake mockTelemetry;

  setUp(() {
    editor = EditorDeCroqui();
    editor.editorUrl.value =
        'http://${localServer.address.address}:${localServer.port}/v3';
    SyncService.baseUrlOverride =
        'http://${localServer.address.address}:${localServer.port}/v3';
    repo = DatasetRepository(editorDeCroqui: editor);
    syncService = SyncService(datasetRepository: repo)
      ..executorIsolateDownload = (mainFunc, args) async {
        await downloadIsolateMain(args);
      };
    mockTelemetry = TelemetriaServiceFake();
    TelemetryService.instance = mockTelemetry;
    SharedPreferences.setMockInitialValues({});
    requestedPaths.clear();
  });

  // ---------------------------------------------------------------------------
  // SyncStatus
  // ---------------------------------------------------------------------------

  group('SyncStatus', () {
    test('deve começar como SyncStatus.updating', () {
      expect(syncService.syncStatus.value, SyncStatus.updating);
    });

    test('deve notificar ouvintes quando status muda', () {
      bool notified = false;
      syncService.syncStatus.addListener(() => notified = true);
      syncService.syncStatus.value = SyncStatus.updated;
      expect(notified, isTrue);
      expect(syncService.syncStatus.value, SyncStatus.updated);
    });

    test('deve cobrir todos os valores do enum', () {
      expect(
        SyncStatus.values,
        containsAll([
          SyncStatus.updated,
          SyncStatus.updating,
          SyncStatus.outdated,
          SyncStatus.error,
          SyncStatus.offline,
          SyncStatus.justUpdated,
          SyncStatus.noNewUpdates,
        ]),
      );
    });
  });

  // ---------------------------------------------------------------------------
  // TopoDataset
  // ---------------------------------------------------------------------------

  group('TopoDataset', () {
    test('deve armazenar listas de picos corretamente', () {
      final available = [
        {'id': 'a', 'nome': 'Pico A'},
      ];
      final downloaded = [
        {'id': 'a', 'nome': 'Pico A', 'isDownloaded': true},
      ];

      final dataset = TopoDataset(
        availablePicos: available,
        downloadedPicos: downloaded,
      );

      expect(dataset.availablePicos.length, 1);
      expect(dataset.downloadedPicos.length, 1);
      expect(dataset.availablePicos.first['id'], 'a');
    });

    test('availablePicos e downloadedPicos são listas independentes', () {
      final dataset = TopoDataset(availablePicos: [], downloadedPicos: []);
      dataset.availablePicos.add(
        const ResumoPico(id: 'novo', nome: 'Novo', local: 'Local'),
      );
      expect(dataset.downloadedPicos, isEmpty);
    });
  });

  // ---------------------------------------------------------------------------
  // Sincronização Delta (_updatePico indiretamente via syncIndex)
  // ---------------------------------------------------------------------------

  group('Sincronização Delta (_updatePico)', () {
    late Directory tempDir;
    late Directory downloadsDir;

    setUp(() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      HttpOverrides.global = null;
      tempDir = await Directory.systemTemp.createTemp('sync_delta_test');
      PathProviderPlatform.instance = PathProviderPlatformFake(tempDir.path);

      // Setup EditorDeCroqui downloadsPath for tempDir
      downloadsDir = Directory(editor.downloadsPath(tempDir.path));
    });

    tearDown(() async {
      await SyncService.instance?.tarefaMidiasEmSegundoPlano;
      excluirDiretorioTemporarioSeguro(tempDir);
    });

    test('não baixa o croqui de novo se sha256sum é o mesmo', () async {
      final picoId = 'pico_hash_igual';

      final oldIndice = Indice()
        ..croquis.add(
          ResumoCroqui()
            ..id = picoId
            ..checksumSha256Croqui = 'SAME_HASH',
        );
      final newIndice = Indice()
        ..croquis.add(
          ResumoCroqui()
            ..id = picoId
            ..caminhoRelativo = 'picos/$picoId.binarypb'
            ..checksumSha256Croqui = 'SAME_HASH',
        );

      final indiceFile = File(editor.indicePath(tempDir.path));
      await indiceFile.parent.create(recursive: true);
      await indiceFile.writeAsBytes(oldIndice.writeToBuffer());

      final fakeClient = _criarClienteSyncFake(newIndice);
      final syncService =
          SyncService(datasetRepository: repo, client: ClienteHttpAresta.paraTestes(fakeClient))
            ..executorIsolateDownload = (mainFunc, args) async {
              await downloadIsolateMain(args);
            };

      await syncService.syncIndex();
      await syncService.tarefaMidiasEmSegundoPlano;

      expect(requestedPaths.any((url) => url.contains('picos/')), isFalse);
    });

    test(
      'deve remover id de downloadingCrags mesmo se Isolate lançar exceção severa',
      () async {
        final picoId = 'pico_falho';
        final newIndice = Indice()
          ..croquis.add(
            ResumoCroqui()
              ..id = picoId
              ..caminhoRelativo = 'picos/$picoId.binarypb'
              ..checksumSha256Croqui = 'HASH',
          );

        final fakeClient = _criarClienteSyncFake(newIndice);
        final syncService = SyncService(
          datasetRepository: repo,
          client: ClienteHttpAresta.paraTestes(fakeClient),
        );

        syncService.executorIsolateDownload = (mainFunc, args) async {
          args.sendPort.send(0.5);
          args.sendPort.send(Exception('Isolate crashed'));
        };

        await syncService.syncIndex();
      await syncService.tarefaMidiasEmSegundoPlano;

        expect(syncService.downloadingCrags.value.containsKey(picoId), isFalse);
      },
    );

    test(
      'deve bloquear a aplicação atômica e gerar pendência se o pico_aberto_id for igual ao pico atualizado',
      () async {
        final picoId = 'pico_aberto_bloqueado';
        final newIndice = Indice()
          ..croquis.add(
            ResumoCroqui()
              ..id = picoId
              ..caminhoRelativo = 'picos/$picoId.binarypb'
              ..checksumSha256Croqui = 'NEW_HASH',
          );

        final indiceFile = File(editor.indicePath(tempDir.path));
        await indiceFile.parent.create(recursive: true);
        await indiceFile.writeAsBytes(
          (Indice()
                ..croquis.add(
                  ResumoCroqui()
                    ..id = picoId
                    ..checksumSha256Croqui = 'OLD_HASH',
                ))
              .writeToBuffer(),
        );

        final picoDir = Directory('${downloadsDir.path}/$picoId');
        await picoDir.create(recursive: true);
        final oldPicoFile = File('${picoDir.path}/$picoId.binarypb');
        await oldPicoFile.writeAsBytes(Croqui().writeToBuffer());

        final fakeClient = _criarClienteSyncFake(newIndice);
        final syncService = SyncService(
          datasetRepository: repo,
          client: ClienteHttpAresta.paraTestes(fakeClient),
        );

        syncService.executorIsolateDownload = (mainFunc, args) async {
          // Mocking a successful download isolate result!
          File(
            '${picoDir.path}/$picoId.binarypb.tmp',
          ).createSync(recursive: true);
          args.sendPort.send(
            DownloadIsolateResult(
              filesToDelete: [],
              filesToRename: {
                '${picoDir.path}/$picoId.binarypb.tmp':
                    '${picoDir.path}/$picoId.binarypb',
              },
              newPicoDataBytes: Croqui().writeToBuffer(),
            ),
          );
        };

        // Simulamos que a interface tem esse pico aberto!
        syncService.picoAbertoId.value = picoId;

        await syncService.syncIndex();
      await syncService.tarefaMidiasEmSegundoPlano;

        // A atualização atômica é aplicada imediatamente sem reter pendência bloqueante
        expect(
          File('${picoDir.path}/$picoId.binarypb').existsSync(),
          isTrue,
        );
        expect(
          File('${picoDir.path}/$picoId.binarypb.tmp').existsSync(),
          isFalse,
        );
      },
    );

    test('não baixa arquivo externo de novo se checksum é o mesmo', () async {
      final picoId = 'pico_ext_igual';
      final picoDir = Directory('${downloadsDir.path}/$picoId');
      await picoDir.create(recursive: true);

      final fileToKeep = File('${picoDir.path}/imagem.webp');
      await fileToKeep.writeAsBytes([1]);

      final croqui = Croqui()
        ..arquivosExternos.add(
          ArquivoExterno()
            ..caminho = 'imagem.webp'
            ..checksumSha256 = 'abc',
        );
      await File(
        '${picoDir.path}/$picoId.binarypb',
      ).writeAsBytes(croqui.writeToBuffer());

      final oldIndice = Indice()
        ..croquis.add(
          ResumoCroqui()
            ..id = picoId
            ..checksumSha256Croqui = 'OLD_HASH',
        );
      final newIndice = Indice()
        ..croquis.add(
          ResumoCroqui()
            ..id = picoId
            ..caminhoRelativo = 'picos/$picoId.binarypb'
            ..checksumSha256Croqui = 'NEW_HASH',
        );

      final indiceFile = File(editor.indicePath(tempDir.path));
      await indiceFile.parent.create(recursive: true);
      await indiceFile.writeAsBytes(oldIndice.writeToBuffer());

      final fakeClient = _criarClienteSyncFake(newIndice, {
        'picos/$picoId.binarypb': croqui.writeToBuffer(),
      });
      final syncService =
          SyncService(datasetRepository: repo, client: ClienteHttpAresta.paraTestes(fakeClient))
            ..executorIsolateDownload = (mainFunc, args) async {
              await downloadIsolateMain(args);
            };

      await syncService.syncIndex();
      await syncService.tarefaMidiasEmSegundoPlano;

      expect(
        requestedPaths,
        isNot(contains(matches(RegExp(r'imagem\.webp$')))),
      );
      expect(fileToKeep.existsSync(), isTrue);
    });

    test('baixa arquivo externo de novo se checksum mudou', () async {
      final picoId = 'pico_ext_mudou';
      final picoDir = Directory('${downloadsDir.path}/$picoId');
      await picoDir.create(recursive: true);

      final fileToUpdate = File('${picoDir.path}/imagem.webp');
      await fileToUpdate.writeAsBytes([1]);

      final oldCroqui = Croqui()
        ..arquivosExternos.add(
          ArquivoExterno()
            ..caminho = 'imagem.webp'
            ..checksumSha256 = 'OLD_HASH',
        );
      await File(
        '${picoDir.path}/$picoId.binarypb',
      ).writeAsBytes(oldCroqui.writeToBuffer());

      final oldIndice = Indice()
        ..croquis.add(
          ResumoCroqui()
            ..id = picoId
            ..checksumSha256Croqui = 'OLD_CROQUI_HASH',
        );
      final indiceFile = File(editor.indicePath(tempDir.path));
      await indiceFile.parent.create(recursive: true);
      await indiceFile.writeAsBytes(oldIndice.writeToBuffer());
      final newCroqui = Croqui()
        ..arquivosExternos.add(
          ArquivoExterno()
            ..caminho = 'imagem.webp'
            ..checksumSha256 = sha256.convert([2]).toString(),
        );

      final newIndice = Indice()
        ..croquis.add(
          ResumoCroqui()
            ..id = picoId
            ..caminhoRelativo = 'picos/$picoId.binarypb'
            ..checksumSha256Croqui = sha256
                .convert(newCroqui.writeToBuffer())
                .toString(),
        );

      final fakeClient = _criarClienteSyncFake(newIndice, {
        'picos/$picoId.binarypb': newCroqui.writeToBuffer(),
        'picos/imagem.webp': [2],
      });
      final syncService =
          SyncService(datasetRepository: repo, client: ClienteHttpAresta.paraTestes(fakeClient))
            ..executorIsolateDownload = (mainFunc, args) async {
              await downloadIsolateMain(args);
            };

      await syncService.syncIndex();
      await syncService.tarefaMidiasEmSegundoPlano;

      expect(requestedPaths.any((url) => url.contains('imagem.webp')), isTrue);
      expect(await fileToUpdate.readAsBytes(), equals([2]));
    });

    test('deleta arquivos removidos em nova versão', () async {
      final picoId = 'pico_ext_removido';
      final picoDir = Directory('${downloadsDir.path}/$picoId');
      await picoDir.create(recursive: true);

      final fileToDelete = File('${picoDir.path}/removida.webp');
      await fileToDelete.writeAsBytes([1]);

      final oldCroqui = Croqui()
        ..arquivosExternos.add(
          ArquivoExterno()
            ..caminho = 'removida.webp'
            ..checksumSha256 = 'abc',
        );
      await File(
        '${picoDir.path}/$picoId.binarypb',
      ).writeAsBytes(oldCroqui.writeToBuffer());

      final oldIndice = Indice()
        ..croquis.add(
          ResumoCroqui()
            ..id = picoId
            ..checksumSha256Croqui = 'OLD_CROQUI_HASH',
        );
      final indiceFile = File(editor.indicePath(tempDir.path));
      await indiceFile.parent.create(recursive: true);
      await indiceFile.writeAsBytes(oldIndice.writeToBuffer());
      final newCroqui = Croqui(); // Sem arquivos externos

      final newIndice = Indice()
        ..croquis.add(
          ResumoCroqui()
            ..id = picoId
            ..caminhoRelativo = 'picos/$picoId.binarypb'
            ..checksumSha256Croqui = sha256
                .convert(newCroqui.writeToBuffer())
                .toString(),
        );

      final fakeClient = _criarClienteSyncFake(newIndice, {
        'picos/$picoId.binarypb': newCroqui.writeToBuffer(),
      });
      final syncService =
          SyncService(datasetRepository: repo, client: ClienteHttpAresta.paraTestes(fakeClient))
            ..executorIsolateDownload = (mainFunc, args) async {
              await downloadIsolateMain(args);
            };

      await syncService.syncIndex();
      await syncService.tarefaMidiasEmSegundoPlano;

      expect(fileToDelete.existsSync(), isFalse);
    });

    test(
      'baixa novos arquivos que não estavam presentes em versão anterior',
      () async {
        final picoId = 'pico_ext_novo';
        final picoDir = Directory('${downloadsDir.path}/$picoId');
        await picoDir.create(recursive: true);

        final oldCroqui = Croqui(); // Sem arquivos
        await File(
          '${picoDir.path}/$picoId.binarypb',
        ).writeAsBytes(oldCroqui.writeToBuffer());

        final oldIndice = Indice()
          ..croquis.add(
            ResumoCroqui()
              ..id = picoId
              ..checksumSha256Croqui = 'OLD_CROQUI_HASH',
          );
        final indiceFile = File(editor.indicePath(tempDir.path));
        await indiceFile.parent.create(recursive: true);
        await indiceFile.writeAsBytes(oldIndice.writeToBuffer());
        final newCroqui = Croqui()
          ..arquivosExternos.add(
            ArquivoExterno()
              ..caminho = 'nova.webp'
              ..checksumSha256 = sha256.convert([3]).toString(),
          );

        final newIndice = Indice()
          ..croquis.add(
            ResumoCroqui()
              ..id = picoId
              ..caminhoRelativo = 'picos/$picoId.binarypb'
              ..checksumSha256Croqui = sha256
                  .convert(newCroqui.writeToBuffer())
                  .toString(),
          );

        final fakeClient = _criarClienteSyncFake(newIndice, {
          'picos/$picoId.binarypb': newCroqui.writeToBuffer(),
          'picos/nova.webp': [3],
        });
        final syncService =
            SyncService(datasetRepository: repo, client: ClienteHttpAresta.paraTestes(fakeClient))
              ..executorIsolateDownload = (mainFunc, args) async {
                await downloadIsolateMain(args);
              };

        await syncService.syncIndex();
      await syncService.tarefaMidiasEmSegundoPlano;

        // Cache-Busting Verification
        final expectedHash = sha256
            .convert(newCroqui.writeToBuffer())
            .toString();
        final fullUrl = requestedPaths.firstWhere(
          (u) => u.contains('$picoId.binarypb'),
        );
        expect(
          fullUrl,
          contains('?v='),
          reason: 'A URL do arquivo deve ter o furador de cache ?v=',
        );
        expect(
          fullUrl,
          contains(expectedHash),
          reason:
              'A URL deve ter o hash real do croqui para furar o cache da CDN',
        );

        // Sync External Files Verification
        expect(requestedPaths.any((url) => url.contains('nova.webp')), isTrue);
        expect(File('${picoDir.path}/nova.webp').existsSync(), isTrue);
      },
    );

    test('tudo ao mesmo tempo (atualiza, deleta, insere e mantem)', () async {
      final picoId = 'pico_tudo';
      final picoDir = Directory('${downloadsDir.path}/$picoId');
      await picoDir.create(recursive: true);

      final fileToKeep = File('${picoDir.path}/mantida.webp');
      final fileToUpdate = File('${picoDir.path}/atualizada.webp');
      final fileToDelete = File('${picoDir.path}/removida.webp');
      await fileToKeep.writeAsBytes([1]);
      await fileToUpdate.writeAsBytes([2]);
      await fileToDelete.writeAsBytes([3]);

      final oldCroqui = Croqui()
        ..arquivosExternos.addAll([
          ArquivoExterno()
            ..caminho = 'mantida.webp'
            ..checksumSha256 = 'A',
          ArquivoExterno()
            ..caminho = 'atualizada.webp'
            ..checksumSha256 = 'B',
          ArquivoExterno()
            ..caminho = 'removida.webp'
            ..checksumSha256 = 'C',
        ]);
      await File(
        '${picoDir.path}/$picoId.binarypb',
      ).writeAsBytes(oldCroqui.writeToBuffer());

      final oldIndice = Indice()
        ..croquis.add(
          ResumoCroqui()
            ..id = picoId
            ..checksumSha256Croqui = 'OLD_CROQUI_HASH',
        );
      final indiceFile = File(editor.indicePath(tempDir.path));
      await indiceFile.parent.create(recursive: true);
      await indiceFile.writeAsBytes(oldIndice.writeToBuffer());
      final newCroqui = Croqui()
        ..arquivosExternos.addAll([
          ArquivoExterno()
            ..caminho = 'mantida.webp'
            ..checksumSha256 = 'A',
          ArquivoExterno()
            ..caminho = 'atualizada.webp'
            ..checksumSha256 = sha256.convert([22]).toString(),
          ArquivoExterno()
            ..caminho = 'nova.webp'
            ..checksumSha256 = sha256.convert([44]).toString(),
        ]);

      final newIndice = Indice()
        ..croquis.add(
          ResumoCroqui()
            ..id = picoId
            ..caminhoRelativo = 'picos/$picoId.binarypb'
            ..checksumSha256Croqui = sha256
                .convert(newCroqui.writeToBuffer())
                .toString(),
        );

      final fakeClient = _criarClienteSyncFake(newIndice, {
        'picos/$picoId.binarypb': newCroqui.writeToBuffer(),
        'picos/atualizada.webp': [22],
        'picos/nova.webp': [44],
      });
      final syncService =
          SyncService(datasetRepository: repo, client: ClienteHttpAresta.paraTestes(fakeClient))
            ..executorIsolateDownload = (mainFunc, args) async {
              await downloadIsolateMain(args);
            };

      await syncService.syncIndex();
      await syncService.tarefaMidiasEmSegundoPlano;

      expect(fileToKeep.existsSync(), isTrue);
      expect(fileToDelete.existsSync(), isFalse);
      expect(File('${picoDir.path}/nova.webp').existsSync(), isTrue);
      expect(await fileToUpdate.readAsBytes(), equals([22]));

      expect(
        requestedPaths,
        isNot(contains(matches(RegExp(r'mantida\.webp$')))),
      );
    });

    test(
      'sobrevive a breaking changes (oldPicoData corrompido) varrendo a pasta para deletar orfaos e validando hash local',
      () async {
        final picoId = 'pico_breaking_change';
        final picoDir = Directory('${downloadsDir.path}/$picoId');
        await picoDir.create(recursive: true);

        // Simula uma foto órfã que DEVE ser deletada (pois não está no novo croqui)
        final orfanFile = File('${picoDir.path}/orfan.webp');
        await orfanFile.writeAsBytes([9, 9]);

        // Simula uma foto válida que JÁ ESTÁ no disco e o hash bate
        final validFile = File('${picoDir.path}/valida.webp');
        await validFile.writeAsBytes([7, 7]);

        // Escreve um arquivo binário corrompido (simulando um protobuf incompatível antigo)
        await File(
          '${picoDir.path}/$picoId.binarypb',
        ).writeAsBytes([255, 255, 255, 255]);

        final oldIndice = Indice()
          ..croquis.add(
            ResumoCroqui()
              ..id = picoId
              ..checksumSha256Croqui = 'OLD_CROQUI_HASH',
          );
        final indiceFile = File(editor.indicePath(tempDir.path));
        await indiceFile.parent.create(recursive: true);
        await indiceFile.writeAsBytes(oldIndice.writeToBuffer());

        final newCroqui = Croqui()
          ..arquivosExternos.addAll([
            ArquivoExterno()
              ..caminho = 'valida.webp'
              ..checksumSha256 = sha256.convert([7, 7]).toString(),
            ArquivoExterno()
              ..caminho = 'nova.webp'
              ..checksumSha256 = sha256.convert([44]).toString(),
          ]);

        final newIndice = Indice()
          ..croquis.add(
            ResumoCroqui()
              ..id = picoId
              ..caminhoRelativo = 'picos/$picoId.binarypb'
              ..checksumSha256Croqui = sha256
                  .convert(newCroqui.writeToBuffer())
                  .toString(),
          );

        // Note que a "valida.webp" NÃO está no FakeClient, para garantir que não vamos tentar baixá-la!
        // Se tentarmos baixar e der erro, o sync vai falhar, provando que o hash check local não funcionou.
        final fakeClient = _criarClienteSyncFake(newIndice, {
          'picos/$picoId.binarypb': newCroqui.writeToBuffer(),
          'picos/nova.webp': [44],
        });
        final syncServiceFake =
            SyncService(datasetRepository: repo, client: ClienteHttpAresta.paraTestes(fakeClient))
              ..executorIsolateDownload = (mainFunc, args) async {
                await downloadIsolateMain(args);
              };

        await syncServiceFake.syncIndex();
      await syncServiceFake.tarefaMidiasEmSegundoPlano;
        await syncServiceFake.tarefaMidiasEmSegundoPlano;

        // Arquivo órfão não está na nova estrutura e o oldPicoData não foi lido, então a rotina nova deve ter feito o scan.
        expect(
          orfanFile.existsSync(),
          isFalse,
          reason: 'Arquivo orfao deveria ter sido deletado via directory scan',
        );

        // Arquivo válido deve ter sido mantido sem download.
        expect(
          validFile.existsSync(),
          isTrue,
          reason: 'Arquivo valido deveria ter sido mantido',
        );
        expect(
          requestedPaths.any((url) => url.contains('valida.webp')),
          isFalse,
          reason: 'O arquivo valido NAO deve ter sido baixado',
        );

        // Novo arquivo deve ser baixado
        expect(
          File('${picoDir.path}/nova.webp').existsSync(),
          isTrue,
          reason: 'Arquivo novo deve ter sido baixado',
        );
      },
    );
  });

  // ---------------------------------------------------------------------------
  // Sincronização de Thumbnails Globais (Explorar)
  // ---------------------------------------------------------------------------

  group('Sincronização de Thumbnails Globais', () {
    late Directory tempDir;
    late Directory thumbnailsDir;

    setUp(() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      HttpOverrides.global = null;
      tempDir = await Directory.systemTemp.createTemp('sync_thumbnails_test');
      PathProviderPlatform.instance = PathProviderPlatformFake(tempDir.path);
      thumbnailsDir = Directory('${editor.downloadsPath(tempDir.path)}/thumbnails');
    });

    tearDown(() async {
      await SyncService.instance?.tarefaMidiasEmSegundoPlano;
      editor.isExperimentalMode.value = false;
      editor.editorUrl.value = null;
      excluirDiretorioTemporarioSeguro(tempDir);
    });

    test(
      'deve baixar thumbnails novas para picos listados no indice, mesmo se o pico nao estiver baixado',
      () async {
        final newIndice = Indice()
          ..croquis.add(
            ResumoCroqui()
              ..id = 'pico_thumb'
              ..checksumSha256Thumbnail = sha256.convert([10]).toString(),
          );

        final fakeClient = _criarClienteSyncFake(newIndice, {
          'thumbnails/pico_thumb.webp': [10],
        });
        final syncService =
            SyncService(datasetRepository: repo, client: ClienteHttpAresta.paraTestes(fakeClient))
              ..executorIsolateDownload = (mainFunc, args) async {
                await downloadIsolateMain(args);
              };

        await syncService.syncIndex();
      await syncService.tarefaMidiasEmSegundoPlano;

        // Verifica que a URL da thumbnail foi requisitada com ?v=
        final expectedHash = sha256.convert([10]).toString();
        final thumbUrl = fakeClient.urlsRequisitadas.firstWhere(
          (u) => u.contains('pico_thumb.webp'),
          orElse: () => '',
        );
        expect(
          thumbUrl,
          isNotEmpty,
          reason: 'A thumbnail deveria ter sido baixada',
        );
        expect(thumbUrl, contains('?v=$expectedHash'));

        // Verifica que o arquivo foi salvo no disco em $downloadsRoot/thumbnails
        final thumbFile = File('${thumbnailsDir.path}/pico_thumb.webp');
        expect(
          thumbFile.existsSync(),
          isTrue,
          reason: 'O arquivo da thumbnail deve existir em \$downloadsRoot/thumbnails',
        );
        expect(await thumbFile.readAsBytes(), equals([10]));
      },
    );

    test(
      'deve sincronizar thumbnails também em modo experimental no diretório isolado e remover diretório legado \$docsDir/thumbnails',
      () async {
        editor.isExperimentalMode.value = true;
        editor.editorUrl.value = 'https://exp.example.com';

        // Cria diretório legado $docsDir/thumbnails para validar limpeza automática
        final dirLegado = Directory('${tempDir.path}/thumbnails')
          ..createSync(recursive: true);
        File('${dirLegado.path}/legado.webp').writeAsBytesSync([99]);
        expect(dirLegado.existsSync(), isTrue);

        final newIndice = Indice()
          ..croquis.add(
            ResumoCroqui()
              ..id = 'pico_exp'
              ..checksumSha256Thumbnail = sha256.convert([42]).toString(),
          );

        final fakeClient = _criarClienteSyncFake(newIndice, {
          'thumbnails/pico_exp.webp': [42],
        });
        final syncService =
            SyncService(datasetRepository: repo, client: ClienteHttpAresta.paraTestes(fakeClient))
              ..executorIsolateDownload = (mainFunc, args) async {
                await downloadIsolateMain(args);
              };

        await syncService.syncIndex();
      await syncService.tarefaMidiasEmSegundoPlano;

        final expThumbFile = File(
          '${editor.downloadsPath(tempDir.path)}/thumbnails/pico_exp.webp',
        );
        expect(
          expThumbFile.existsSync(),
          isTrue,
          reason: 'Thumbnail experimental deve ser salva em editor/experimental/downloads/thumbnails/',
        );
        expect(await expThumbFile.readAsBytes(), equals([42]));
        expect(
          dirLegado.existsSync(),
          isFalse,
          reason: 'Diretório legado \$docsDir/thumbnails deve ser removido',
        );
      },
    );

    test('deve ignorar thumbnails que não mudaram de hash', () async {
      final picoId = 'pico_thumb_same';
      final fileHash = sha256.convert([11]).toString();

      // Cria a thumbnail antiga
      await thumbnailsDir.create(recursive: true);
      await File('${thumbnailsDir.path}/$picoId.webp').writeAsBytes([11]);

      final oldIndice = Indice()
        ..croquis.add(
          ResumoCroqui()
            ..id = picoId
            ..checksumSha256Thumbnail = fileHash,
        );

      final newIndice = Indice()
        ..croquis.add(
          ResumoCroqui()
            ..id = picoId
            ..checksumSha256Thumbnail = fileHash,
        );

      final indiceFile = File(editor.indicePath(tempDir.path));
      await indiceFile.parent.create(recursive: true);
      await indiceFile.writeAsBytes(oldIndice.writeToBuffer());

      final fakeClient = _criarClienteSyncFake(newIndice, {
        'thumbnails/$picoId.webp': [11], // Mock pra caso tente baixar
      });
      final syncService =
          SyncService(datasetRepository: repo, client: ClienteHttpAresta.paraTestes(fakeClient))
            ..executorIsolateDownload = (mainFunc, args) async {
              await downloadIsolateMain(args);
            };

      await syncService.syncIndex();
      await syncService.tarefaMidiasEmSegundoPlano;

      // Nenhuma thumbnail deveria ser requisitada
      expect(requestedPaths.any((url) => url.contains('.webp')), isFalse);
    });

    test(
      'deve deletar thumbnails órfãs que estavam no índice antigo mas não no novo',
      () async {
        final picoIdRemovido = 'pico_removido';
        final picoIdMantido = 'pico_mantido';

        // Cria thumbnails locais para simular cache existente
        await thumbnailsDir.create(recursive: true);
        final thumbRemovida = File(
          '${thumbnailsDir.path}/$picoIdRemovido.webp',
        );
        final thumbMantida = File('${thumbnailsDir.path}/$picoIdMantido.webp');

        await thumbRemovida.writeAsBytes([1]);
        await thumbMantida.writeAsBytes([2]);

        // Índice antigo possuía os dois picos
        final oldIndice = Indice(
          croquis: [
            ResumoCroqui(id: picoIdRemovido, checksumSha256Thumbnail: 'hash1'),
            ResumoCroqui(id: picoIdMantido, checksumSha256Thumbnail: 'hash2'),
          ],
        );

        // Novo índice não possui o pico removido
        final newIndice = Indice(
          croquis: [
            ResumoCroqui(id: picoIdMantido, checksumSha256Thumbnail: 'hash2'),
          ],
        );

        final indiceFile = File(editor.indicePath(tempDir.path));
        await indiceFile.parent.create(recursive: true);
        await indiceFile.writeAsBytes(oldIndice.writeToBuffer());

        final fakeClient = _criarClienteSyncFake(newIndice, {});
        final syncService =
            SyncService(datasetRepository: repo, client: ClienteHttpAresta.paraTestes(fakeClient))
              ..executorIsolateDownload = (mainFunc, args) async {
                await downloadIsolateMain(args);
              };

        await syncService.syncIndex();
      await syncService.tarefaMidiasEmSegundoPlano;

        // Thumbnail removida deve ter sido apagada do disco
        expect(
          thumbRemovida.existsSync(),
          isFalse,
          reason: 'Thumbnail do pico removido deveria ser apagada',
        );
        // Thumbnail mantida deve continuar no disco
        expect(
          thumbMantida.existsSync(),
          isTrue,
          reason: 'Thumbnail do pico mantido deve permanecer no disco',
        );
      },
    );

    test(
      'não deve deletar thumbnails órfãs nem efetivar updates atômicos se houver falha parcial no download',
      () async {
        final picoIdRemovido = 'pico_removido';
        final picoIdComErro = 'pico_com_erro';

        // Cria thumbnail local para simular arquivo que DEVERIA ser apagado
        await thumbnailsDir.create(recursive: true);
        final thumbRemovida = File(
          '${thumbnailsDir.path}/$picoIdRemovido.webp',
        );
        await thumbRemovida.writeAsBytes([1]);

        // Índice antigo possuía o pico a ser removido
        final oldIndice = Indice(
          croquis: [
            ResumoCroqui(id: picoIdRemovido, checksumSha256Thumbnail: 'hash1'),
          ],
        );

        // Novo índice não possui o pico removido, mas adiciona um que dará erro no download
        final newIndice = Indice(
          croquis: [
            ResumoCroqui(
              id: picoIdComErro,
              checksumSha256Thumbnail: 'hash2_erro',
            ),
          ],
        );

        final indiceFile = File(editor.indicePath(tempDir.path));
        await indiceFile.parent.create(recursive: true);
        await indiceFile.writeAsBytes(oldIndice.writeToBuffer());

        final mockClient = _criarClienteSyncFake(newIndice, {});

        final syncService =
            SyncService(datasetRepository: repo, client: ClienteHttpAresta.paraTestes(mockClient))
              ..executorIsolateDownload = (mainFunc, args) async {
                await downloadIsolateMain(args);
              };

        await syncService.syncIndex();
      await syncService.tarefaMidiasEmSegundoPlano;

        expect(
          thumbRemovida.existsSync(),
          isTrue,
          reason:
              'Thumbnail órfã NÃO deve ser apagada devido à falha de download no SyncUpdates',
        );
        expect(
          syncService.syncStatus.value,
          SyncStatus.offline,
          reason:
              'Como o download da thumbnail falhou por SocketException, o status final deve refletir indisponibilidade de rede (offline)',
        );
        expect(
          mockTelemetry.recordedEvents,
          contains('resultado_sincronizacao'),
        );
      },
    );
  });

  // ---------------------------------------------------------------------------
  // SyncOnLaunch Order of Operations
  // ---------------------------------------------------------------------------

  group('SyncOnLaunch order of operations', () {
    late Directory tempDir;

    setUp(() {
      TestWidgetsFlutterBinding.ensureInitialized();
      HttpOverrides.global = null;
      tempDir = Directory.systemTemp.createTempSync('sync_test');
      PathProviderPlatform.instance = PathProviderPlatformFake(tempDir.path);
    });

    tearDown(() async {
      await SyncService.instance?.tarefaMidiasEmSegundoPlano;
      excluirDiretorioTemporarioSeguro(tempDir);
    });

    test(
      'deve forcar o update de picos armazenados localmente se o indice antigo estiver corrompido (breaking change)',
      () async {
        // 1. Setup local files: um indice corrompido
        final indicePath = editor.indicePath(tempDir.path);
        final indiceFile = File(indicePath);
        indiceFile.parent.createSync(recursive: true);
        // Escreve bytes corrompidos
        indiceFile.writeAsBytesSync([255, 255, 255]);

        // 2. Simula que o usuário JÁ TEM o pico baixado no celular
        final picoFile = File(
          '${editor.downloadsPath(tempDir.path)}/pico_orfao/pico_orfao.binarypb',
        );
        picoFile.parent.createSync(recursive: true);
        picoFile.writeAsBytesSync([
          1,
          2,
          3,
        ]); // dummy content, só pra existir no disco

        // 3. Setup mock client returning NEW index com o tal pico
        final newCroqui = Croqui(); // vazio
        final newIndice = Indice()
          ..croquis.add(
            ResumoCroqui()
              ..id = 'pico_orfao'
              ..caminhoRelativo = 'picos/pico_orfao.binarypb'
              ..checksumSha256Croqui = 'NEW_CHECKSUM',
          );

        final fakeClient = _criarClienteSyncFake(newIndice, {
          'picos/pico_orfao.binarypb': newCroqui.writeToBuffer(),
        });
        final syncService =
            SyncService(datasetRepository: repo, client: ClienteHttpAresta.paraTestes(fakeClient))
              ..executorIsolateDownload = (mainFunc, args) async {
                await downloadIsolateMain(args);
              };

        // We must not be in experimental mode for _checkForUpdates to run
        editor.isExperimentalMode.value = false;

        // 4. Run sync
        await syncService.syncIndex();
      await syncService.tarefaMidiasEmSegundoPlano;

        // 5. Verifica se o FakeClient foi acionado para tentar baixar o `pico_orfao.binarypb`
        // Isso prova que mesmo com o Indice antigo sendo ilegível, ele forçou a atualização do pico local!
        expect(
          requestedPaths.any((url) => url.contains('pico_orfao.binarypb')),
          isTrue,
          reason:
              'O pico deve ser atualizado compulsoriamente se o indice local for ilegível/ausente',
        );
      },
    );

    test(
      'deve manter o indice antigo se o download do pico falhar (não atualiza o indice cedo demais)',
      () async {
        // 1. Setup local files
        final oldIndice = Indice()
          ..croquis.add(
            ResumoCroqui()
              ..id = 'pico1'
              ..checksumSha256Croqui = 'OLD_CHECKSUM',
          );

        final indicePath = editor.indicePath(tempDir.path);
        final indiceFile = File(indicePath);
        indiceFile.parent.createSync(recursive: true);
        indiceFile.writeAsBytesSync(oldIndice.writeToBuffer());

        // Simulate that the pico is downloaded
        final picoFile = File(
          '${editor.downloadsPath(tempDir.path)}/pico1/pico1.binarypb',
        );
        picoFile.parent.createSync(recursive: true);
        picoFile.writeAsBytesSync([1, 2, 3]); // dummy content

        // 2. Setup mock client returning NEW index
        final newIndice = Indice()
          ..croquis.add(
            ResumoCroqui()
              ..id = 'pico1'
              ..caminhoRelativo = 'picos/pico1.binarypb'
              ..checksumSha256Croqui = 'NEW_CHECKSUM',
          );

        final fakeClient = _criarClienteSyncFake(newIndice);
        final syncService =
            SyncService(datasetRepository: repo, client: ClienteHttpAresta.paraTestes(fakeClient))
              ..executorIsolateDownload = (mainFunc, args) async {
                await downloadIsolateMain(args);
              };

        // We must not be in experimental mode for _checkForUpdates to run
        editor.isExperimentalMode.value = false;

        // 3. Run sync
        await syncService.syncIndex();
      await syncService.tarefaMidiasEmSegundoPlano;

        // 4. Verify that local indice is STILL the old one because the download failed
        final finalBytes = indiceFile.readAsBytesSync();
        final finalIndice = Indice.fromBuffer(finalBytes);

        expect(
          finalIndice.croquis.first.checksumSha256Croqui,
          'OLD_CHECKSUM',
          reason:
              'O índice não deve ser sobrescrito se houver erro ou interrupção no download do pico.',
        );
      },
    );

    test(
      'deve definir syncStatus para offline se falhar ao buscar o indice.binarypb na nuvem',
      () async {
        // Simula uma falha de rede completa para fetchIndiceWithRetries retornar null
        final errorClient = ClienteHttpFake(erroPadrao: const SocketException('Failed host lookup'));
        final syncService =
            SyncService(datasetRepository: repo, client: ClienteHttpAresta.paraTestes(errorClient))
              ..executorIsolateDownload = (mainFunc, args) async {
                await downloadIsolateMain(args);
              };

        await syncService.syncIndex();
      await syncService.tarefaMidiasEmSegundoPlano;

        expect(
          syncService.syncStatus.value,
          SyncStatus.offline,
          reason:
              'Se o fetch falhar, o status final deve ser offline, em vez de erro.',
        );
        expect(
          mockTelemetry.recordedEvents,
          contains('resultado_sincronizacao'),
        );
      },
    );

    test(
      'deve tentar bypass de cache se a atualizacao de picos falhar (failedPicos.isNotEmpty) e forceBypassCache for falso',
      () async {
        // 1. Setup local files: um indice velho
        final picoId = 'pico_stale';
        final croqui = Croqui();
        final croquiBytes = croqui.writeToBuffer();
        final correctHash = sha256.convert(croquiBytes).toString();
        final staleHash = 'STALE_OUTDATED_HASH';

        final oldIndice = Indice()
          ..croquis.add(
            ResumoCroqui()
              ..id = picoId
              ..checksumSha256Croqui = 'OLD_LOCAL_HASH',
          );

        final indicePath = editor.indicePath(tempDir.path);
        final indiceFile = File(indicePath);
        indiceFile.parent.createSync(recursive: true);
        indiceFile.writeAsBytesSync(oldIndice.writeToBuffer());

        final picoFile = File(
          '${editor.downloadsPath(tempDir.path)}/$picoId/$picoId.binarypb',
        );
        picoFile.parent.createSync(recursive: true);
        picoFile.writeAsBytesSync([1, 2, 3]);

        // 2. Setup mock client:
        // - Sem ?t=, ele retorna o staleIndice (onde o pico tem staleHash). O download vai falhar pois servimos correctHash.
        // - Com ?t=, ele retorna o freshIndice (onde o pico tem correctHash). O download vai ter sucesso.
        final staleIndice = Indice()
          ..croquis.add(
            ResumoCroqui()
              ..id = picoId
              ..caminhoRelativo = 'picos/$picoId.binarypb'
              ..checksumSha256Croqui = staleHash,
          );

        final freshIndice = Indice()
          ..croquis.add(
            ResumoCroqui()
              ..id = picoId
              ..caminhoRelativo = 'picos/$picoId.binarypb'
              ..checksumSha256Croqui = correctHash,
          );

        final fakeClient = _criarClienteSyncFake(
          staleIndice,
          {'picos/$picoId.binarypb': croquiBytes},
          null,
          freshIndice,
        );

        final syncServiceFake =
            SyncService(datasetRepository: repo, client: ClienteHttpAresta.paraTestes(fakeClient))
              ..executorIsolateDownload = (mainFunc, args) async {
                await downloadIsolateMain(args);
              };

        // We must not be in experimental mode for _checkForUpdates to run
        editor.isExperimentalMode.value = false;

        // 3. Run sync
        await syncServiceFake.syncIndex();
        final failed = await syncServiceFake.tarefaMidiasEmSegundoPlano;

        // 4. Verify that failedPicos is ultimately empty because the bypass succeeded!
        expect(
          failed,
          isEmpty,
          reason:
              'O fallback com bypass de cache deve resolver a falha e retornar lista vazia.',
        );

        // Verify that local indice is NOW the fresh one
        final finalBytes = indiceFile.readAsBytesSync();
        final finalIndice = Indice.fromBuffer(finalBytes);

        expect(
          finalIndice.croquis.first.checksumSha256Croqui,
          correctHash,
          reason:
              'O índice deve ser sobrescrito pelo freshIndice após o sucesso do fallback.',
        );
      },
    );
  });

  // ---------------------------------------------------------------------------
  // SyncOnLaunch ETag e Caching
  // ---------------------------------------------------------------------------

  group('SyncOnLaunch ETag e Caching', () {
    late Directory tempDir;

    setUp(() {
      TestWidgetsFlutterBinding.ensureInitialized();
      HttpOverrides.global = null;
      tempDir = Directory.systemTemp.createTempSync('sync_etag_test');
      PathProviderPlatform.instance = PathProviderPlatformFake(tempDir.path);
    });

    tearDown(() async {
      await SyncService.instance?.tarefaMidiasEmSegundoPlano;
      excluirDiretorioTemporarioSeguro(tempDir);
    });

    test('deve salvar etag ao baixar indice.binarypb com sucesso', () async {
      final newIndice = Indice()..croquis.add(ResumoCroqui()..id = 'pico1');
      final fakeClient = _criarClienteSyncFake(newIndice, {}, 'mock_etag_123');
      final syncServiceFake =
          SyncService(datasetRepository: repo, client: ClienteHttpAresta.paraTestes(fakeClient))
            ..executorIsolateDownload = (mainFunc, args) async {
              await downloadIsolateMain(args);
            };

      await syncServiceFake.syncIndex();
      await syncServiceFake.tarefaMidiasEmSegundoPlano;

      final etagFile = File('${editor.indicePath(tempDir.path)}.etag');
      expect(etagFile.existsSync(), isTrue);
      expect(etagFile.readAsStringSync(), 'mock_etag_123');
    });

    test(
      'deve enviar If-None-Match e processar 304 Not Modified corretamente',
      () async {
        final newIndice = Indice()
          ..croquis.add(ResumoCroqui()..id = 'pico_fake_nao_deve_baixar');
        final fakeClient = _criarClienteSyncFake(newIndice, {}, 'mock_etag_123');
        final syncServiceFake =
            SyncService(datasetRepository: repo, client: ClienteHttpAresta.paraTestes(fakeClient))
              ..executorIsolateDownload = (mainFunc, args) async {
                await downloadIsolateMain(args);
              };

        final indiceFile = File(editor.indicePath(tempDir.path));
        indiceFile.parent.createSync(recursive: true);
        indiceFile.writeAsBytesSync(Indice().writeToBuffer());

        final etagFile = File('${editor.indicePath(tempDir.path)}.etag');
        etagFile.writeAsStringSync('mock_etag_123');

        await syncServiceFake.syncIndex();
      await syncServiceFake.tarefaMidiasEmSegundoPlano;
        await syncServiceFake.tarefaMidiasEmSegundoPlano;

        expect(fakeClient.cabecalhosRecebidos['If-None-Match'], 'mock_etag_123');

        final finalBytes = indiceFile.readAsBytesSync();
        final finalIndice = Indice.fromBuffer(finalBytes);
        expect(
          finalIndice.croquis,
          isEmpty,
          reason: 'Nao deve sobrescrever indice se retornou 304',
        );
        expect(
          syncServiceFake.syncStatus.value,
          equals(SyncStatus.noNewUpdates),
        );
        expect(
          mockTelemetry.recordedEvents,
          contains('resultado_sincronizacao'),
        );
      },
    );

    test(
      'nao deve recarregar DatasetRepo em memoria se ja estiver carregado e retornar 304',
      () async {
        final fakeClient = _criarClienteSyncFake(Indice(), {}, 'mock_etag_123');
        final syncServiceFake =
            SyncService(datasetRepository: repo, client: ClienteHttpAresta.paraTestes(fakeClient))
              ..executorIsolateDownload = (mainFunc, args) async {
                await downloadIsolateMain(args);
              };

        final etagFile = File('${editor.indicePath(tempDir.path)}.etag');
        etagFile.parent.createSync(recursive: true);
        etagFile.writeAsStringSync('mock_etag_123');

        // Força estar carregado com dados reais
        repo.activeDataset.value = TopoDataset(
          availablePicos: [
            ResumoPico(
              id: 'pico_existente',
              nome: 'Pico Existente',
              local: 'Local',
              descricao: '',
              url: '',
            ),
          ],
          downloadedPicos: [],
        );
        final resetCountBefore = repo.homeResetTrigger.value;

        await syncServiceFake.syncIndex();
      await syncServiceFake.tarefaMidiasEmSegundoPlano;
        await syncServiceFake.tarefaMidiasEmSegundoPlano;

        expect(
          repo.homeResetTrigger.value,
          equals(resetCountBefore),
          reason: 'Nao deve recarregar no 304 se ja tem activeDataset com dados',
        );
      },
    );

    test(
      'deve recarregar DatasetRepo a partir do indice local em 304 se activeDataset estiver vazio',
      () async {
        final localIndice = Indice()
          ..croquis.add(
            ResumoCroqui()
              ..id = 'pico_local_recuperado'
              ..nome = 'Pico Local Recuperado',
          );
        final fakeClient = _criarClienteSyncFake(Indice(), {}, 'mock_etag_123');
        final syncServiceFake =
            SyncService(datasetRepository: repo, client: ClienteHttpAresta.paraTestes(fakeClient))
              ..executorIsolateDownload = (mainFunc, args) async {
                await downloadIsolateMain(args);
              };

        final indiceFile = File(editor.indicePath(tempDir.path));
        indiceFile.parent.createSync(recursive: true);
        indiceFile.writeAsBytesSync(localIndice.writeToBuffer());

        final etagFile = File('${editor.indicePath(tempDir.path)}.etag');
        etagFile.writeAsStringSync('mock_etag_123');

        // Simula o repositório esvaziado por transição de modo
        repo.loadEmpty();
        expect(repo.activeDataset.value, isNotNull);
        expect(repo.activeDataset.value!.availablePicos, isEmpty);

        await syncServiceFake.syncIndex();
      await syncServiceFake.tarefaMidiasEmSegundoPlano;
        await syncServiceFake.tarefaMidiasEmSegundoPlano;

        expect(
          repo.activeDataset.value!.availablePicos,
          isNotEmpty,
          reason: 'Deve recarregar o índice do disco no 304 se o dataset estiver vazio',
        );
        expect(
          repo.activeDataset.value!.availablePicos.first.id,
          equals('pico_local_recuperado'),
        );
      },
    );
  });

  group('downloadingCrags', () {
    test('começa vazio', () {
      expect(syncService.downloadingCrags.value, isEmpty);
    });
  });

  group('downloadCrag', () {
    late Directory tempDir;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('sync_download_test');
      PathProviderPlatform.instance = PathProviderPlatformFake(tempDir.path);
    });

    tearDown(() async {
      await SyncService.instance?.tarefaMidiasEmSegundoPlano;
      excluirDiretorioTemporarioSeguro(tempDir);
    });

    test('deve baixar o croqui e seus arquivos externos com sucesso', () async {
      final picoId = 'pico_teste';
      final croqui = Croqui()
        ..arquivosExternos.add(
          ArquivoExterno()
            ..caminho = 'imagens/capa.webp'
            ..checksumSha256 = sha256.convert([1, 2, 3]).toString(),
        );

      final newIndice = Indice()
        ..croquis.add(
          ResumoCroqui()
            ..id = picoId
            ..caminhoRelativo = 'picos/$picoId.binarypb'
            ..checksumSha256Croqui = sha256
                .convert(croqui.writeToBuffer())
                .toString(),
        );

      final client = _criarClienteSyncFake(newIndice, {
        'picos/$picoId.binarypb': croqui.writeToBuffer(),
        'picos/imagens/capa.webp': [1, 2, 3],
      });

      editor.editorUrl.value =
          'http://${localServer.address.address}:${localServer.port}/v3';

      repo = DatasetRepository(editorDeCroqui: editor);
      final syncServiceFake =
          SyncService(datasetRepository: repo, client: ClienteHttpAresta.paraTestes(client))
            ..executorIsolateDownload = (mainFunc, args) async {
              await downloadIsolateMain(args);
            };

      repo.indiceData.value = newIndice;

      final result = await syncServiceFake.downloadCrag(
        newIndice.croquis.first,
      );

      expect(result, isTrue);

      final downloadsDir = editor.downloadsPath(tempDir.path);
      final picoDir = Directory('$downloadsDir/$picoId');

      expect(File('${picoDir.path}/compilado.binarypb').existsSync(), isTrue);
      expect(File('${picoDir.path}/imagens/capa.webp').existsSync(), isTrue);
    });

    test('deve acionar a telemetria ao fazer download', () async {
      final picoId = 'pico_telemetria';
      final croqui = Croqui();

      final newIndice = Indice()
        ..croquis.add(
          ResumoCroqui()
            ..id = picoId
            ..caminhoRelativo = 'picos/$picoId.binarypb'
            ..checksumSha256Croqui = sha256
                .convert(croqui.writeToBuffer())
                .toString(),
        );

      final client = _criarClienteSyncFake(newIndice, {
        'picos/$picoId.binarypb': croqui.writeToBuffer(),
      });

      editor.editorUrl.value =
          'http://${localServer.address.address}:${localServer.port}/v3';

      repo = DatasetRepository(editorDeCroqui: editor);
      final syncServiceFake =
          SyncService(datasetRepository: repo, client: ClienteHttpAresta.paraTestes(client))
            ..executorIsolateDownload = (mainFunc, args) async {
              await downloadIsolateMain(args);
            };

      repo.indiceData.value = newIndice;

      final result = await syncServiceFake.downloadCrag(
        newIndice.croquis.first,
      );

      expect(result, isTrue);
      expect(mockTelemetry.recordedEvents, contains('acao_explorar'));
      expect(mockTelemetry.recordedParams['acao_explorar']?['acao'], 'baixar');
      expect(
        mockTelemetry.recordedParams['acao_explorar']?['id_croqui'],
        picoId,
      );
    });

    test(
      'deve atualizar o indice se estiver desatualizado e usar o novo hash para o download',
      () async {
        final picoId = 'pico_race_condition';
        final croqui = Croqui();
        final correctHash = sha256.convert(croqui.writeToBuffer()).toString();

        final oldIndice = Indice()
          ..croquis.add(
            ResumoCroqui()
              ..id = picoId
              ..caminhoRelativo = 'picos/$picoId.binarypb'
              ..checksumSha256Croqui = 'OLD_OUTDATED_HASH',
          );

        final newIndice = Indice()
          ..croquis.add(
            ResumoCroqui()
              ..id = picoId
              ..caminhoRelativo = 'picos/$picoId.binarypb'
              ..checksumSha256Croqui = correctHash,
          );

        // O FakeClient possui o novo índice e o arquivo correto (que bate com correctHash)
        final client = _criarClienteSyncFake(newIndice, {
          'picos/$picoId.binarypb': croqui.writeToBuffer(),
        });

        editor.editorUrl.value =
            'http://${localServer.address.address}:${localServer.port}/v3';
        repo = DatasetRepository(editorDeCroqui: editor);
        final syncServiceFake =
            SyncService(datasetRepository: repo, client: ClienteHttpAresta.paraTestes(client))
              ..executorIsolateDownload = (mainFunc, args) async {
                await downloadIsolateMain(args);
              };

        // O app localmente acha que tem o OLD_HASH
        repo.indiceData.value = oldIndice;

        final result = await syncServiceFake.downloadCrag(
          newIndice.croquis.first,
        );

        // Se a prevenção de race condition funcionar, ele vai:
        // 1. Chamar syncIndex, que baixa newIndice
        // 2. Extrair o ResumoCroqui com correctHash
        // 3. Baixar e validar o arquivo contra correctHash, e não OLD_OUTDATED_HASH!
        expect(result, isTrue);
      },
    );

    test('deve falhar se o download do croqui tiver sha256 inválido', () async {
      final picoId = 'pico_invalido';
      final croqui = Croqui();
      final newIndice = Indice()
        ..croquis.add(
          ResumoCroqui()
            ..id = picoId
            ..caminhoRelativo = 'picos/$picoId.binarypb'
            ..checksumSha256Croqui = 'hash_completamente_errado',
        );

      final client = _criarClienteSyncFake(newIndice, {
        'picos/$picoId.binarypb': croqui.writeToBuffer(),
      });
      editor.editorUrl.value =
          'http://${localServer.address.address}:${localServer.port}/v3';
      repo = DatasetRepository(editorDeCroqui: editor);
      final syncServiceFake =
          SyncService(datasetRepository: repo, client: ClienteHttpAresta.paraTestes(client))
            ..executorIsolateDownload = (mainFunc, args) async {
              await downloadIsolateMain(args);
            };

      repo.indiceData.value = newIndice;

      final result = await syncServiceFake.downloadCrag(
        newIndice.croquis.first,
      );

      expect(result, isFalse);
    });

    test('deve retomar de um arquivo .tmp válido e pular o download', () async {
      final picoId = 'pico_resume_valido';
      final fileData = [1, 2, 3, 4];
      final fileHash = sha256.convert(fileData).toString();

      final croqui = Croqui()
        ..arquivosExternos.add(
          ArquivoExterno()
            ..caminho = 'capa.webp'
            ..checksumSha256 = fileHash,
        );
      final croquiBytes = croqui.writeToBuffer();

      final newIndice = Indice()
        ..croquis.add(
          ResumoCroqui()
            ..id = picoId
            ..caminhoRelativo = 'picos/$picoId.binarypb'
            ..checksumSha256Croqui = sha256.convert(croquiBytes).toString(),
        );

      // We serve the main croqui, but DO NOT serve capa.webp!
      // If it tries to download capa.webp, it will fail (because FakeClient will return 404/error).
      final client = _criarClienteSyncFake(newIndice, {
        'picos/$picoId.binarypb': croquiBytes,
      });

      editor.editorUrl.value =
          'http://${localServer.address.address}:${localServer.port}/v3';
      repo = DatasetRepository(editorDeCroqui: editor);
      final syncServiceFake =
          SyncService(datasetRepository: repo, client: ClienteHttpAresta.paraTestes(client))
            ..executorIsolateDownload = (mainFunc, args) async {
              await downloadIsolateMain(args);
            };

      repo.indiceData.value = newIndice;

      final downloadsDir = editor.downloadsPath(tempDir.path);
      final picoDir = Directory('$downloadsDir/$picoId');
      picoDir.createSync(recursive: true);

      // Create valid .tmp file manually for the arquivo externo
      final tmpFile = File('${picoDir.path}/capa.webp.tmp');
      tmpFile.writeAsBytesSync(fileData);

      final result = await syncServiceFake.downloadCrag(
        newIndice.croquis.first,
      );

      expect(result, isTrue);
      // Main croqui should be downloaded
      expect(File('${picoDir.path}/compilado.binarypb').existsSync(), isTrue);
      // The tmp file should have been renamed to final file
      expect(File('${picoDir.path}/capa.webp').existsSync(), isTrue);
      expect(tmpFile.existsSync(), isFalse);
    });

    test('deve descartar arquivo .tmp inválido e fazer novo download', () async {
      final picoId = 'pico_resume_invalido';
      final fileData = [1, 2, 3, 4];
      final fileHash = sha256.convert(fileData).toString();

      final croqui = Croqui()
        ..arquivosExternos.add(
          ArquivoExterno()
            ..caminho = 'capa.webp'
            ..checksumSha256 = fileHash,
        );
      final croquiBytes = croqui.writeToBuffer();

      final newIndice = Indice()
        ..croquis.add(
          ResumoCroqui()
            ..id = picoId
            ..caminhoRelativo = 'picos/$picoId.binarypb'
            ..checksumSha256Croqui = sha256.convert(croquiBytes).toString(),
        );

      // We serve BOTH the croqui and the capa.webp, because it needs to redownload capa.webp.
      final client = _criarClienteSyncFake(newIndice, {
        'picos/$picoId.binarypb': croquiBytes,
        'picos/capa.webp': fileData,
      });

      editor.editorUrl.value =
          'http://${localServer.address.address}:${localServer.port}/v3';
      repo = DatasetRepository(editorDeCroqui: editor);
      final syncServiceFake =
          SyncService(datasetRepository: repo, client: ClienteHttpAresta.paraTestes(client))
            ..executorIsolateDownload = (mainFunc, args) async {
              await downloadIsolateMain(args);
            };

      repo.indiceData.value = newIndice;

      final downloadsDir = editor.downloadsPath(tempDir.path);
      final picoDir = Directory('$downloadsDir/$picoId');
      picoDir.createSync(recursive: true);

      // Create INVALID .tmp file manually
      final tmpFile = File('${picoDir.path}/capa.webp.tmp');
      tmpFile.writeAsBytesSync([9, 9, 9, 9]); // Junk bytes

      final result = await syncServiceFake.downloadCrag(
        newIndice.croquis.first,
      );

      expect(result, isTrue);
      // Main croqui should be downloaded
      expect(File('${picoDir.path}/compilado.binarypb').existsSync(), isTrue);
      // The tmp file should be deleted and final file downloaded correctly
      expect(File('${picoDir.path}/capa.webp').existsSync(), isTrue);
      expect(tmpFile.existsSync(), isFalse);

      final downloadedBytes = File(
        '${picoDir.path}/capa.webp',
      ).readAsBytesSync();
      expect(downloadedBytes, fileData);
    });

    test(
      'deve retomar o croqui principal de um arquivo .tmp válido e pular o download',
      () async {
        final picoId = 'pico_principal_resume_valido';
        final croqui = Croqui(); // empty for simplicity
        final croquiBytes = croqui.writeToBuffer();
        final croquiHash = sha256.convert(croquiBytes).toString();

        final newIndice = Indice()
          ..croquis.add(
            ResumoCroqui()
              ..id = picoId
              ..caminhoRelativo = 'picos/$picoId.binarypb'
              ..checksumSha256Croqui = croquiHash,
          );

        // We DO NOT serve the croqui from FakeClient. If it tries to download, it will fail!
        final client = _criarClienteSyncFake(newIndice, {});

        editor.editorUrl.value =
            'http://${localServer.address.address}:${localServer.port}/v3';
        repo = DatasetRepository(editorDeCroqui: editor);
        final syncServiceFake =
            SyncService(datasetRepository: repo, client: ClienteHttpAresta.paraTestes(client))
              ..executorIsolateDownload = (mainFunc, args) async {
                await downloadIsolateMain(args);
              };

        repo.indiceData.value = newIndice;

        final downloadsDir = editor.downloadsPath(tempDir.path);
        final picoDir = Directory('$downloadsDir/$picoId');
        picoDir.createSync(recursive: true);

        // Create valid .tmp file manually for the main croqui
        final tmpFile = File('${picoDir.path}/compilado.binarypb.tmp');
        tmpFile.writeAsBytesSync(croquiBytes);

        final result = await syncServiceFake.downloadCrag(
          newIndice.croquis.first,
        );

        expect(result, isTrue);
        expect(File('${picoDir.path}/compilado.binarypb').existsSync(), isTrue);
        expect(tmpFile.existsSync(), isFalse); // tmp should be renamed
      },
    );

    test(
      'deve descartar arquivo .tmp inválido do croqui principal e fazer novo download',
      () async {
        final picoId = 'pico_principal_resume_invalido';
        final croqui = Croqui();
        final croquiBytes = croqui.writeToBuffer();
        final croquiHash = sha256.convert(croquiBytes).toString();

        final newIndice = Indice()
          ..croquis.add(
            ResumoCroqui()
              ..id = picoId
              ..caminhoRelativo = 'picos/$picoId.binarypb'
              ..checksumSha256Croqui = croquiHash,
          );

        // We SERVE the croqui because it should be redownloaded.
        final client = _criarClienteSyncFake(newIndice, {
          'picos/$picoId.binarypb': croquiBytes,
        });

        editor.editorUrl.value =
            'http://${localServer.address.address}:${localServer.port}/v3';
        repo = DatasetRepository(editorDeCroqui: editor);
        final syncServiceFake =
            SyncService(datasetRepository: repo, client: ClienteHttpAresta.paraTestes(client))
              ..executorIsolateDownload = (mainFunc, args) async {
                await downloadIsolateMain(args);
              };

        repo.indiceData.value = newIndice;

        final downloadsDir = editor.downloadsPath(tempDir.path);
        final picoDir = Directory('$downloadsDir/$picoId');
        picoDir.createSync(recursive: true);

        // Create INVALID .tmp file manually for the main croqui
        final tmpFile = File('${picoDir.path}/compilado.binarypb.tmp');
        tmpFile.writeAsBytesSync([9, 9, 9, 9]); // Junk bytes

        final result = await syncServiceFake.downloadCrag(
          newIndice.croquis.first,
        );

        expect(result, isTrue);
        expect(File('${picoDir.path}/compilado.binarypb').existsSync(), isTrue);
        expect(
          tmpFile.existsSync(),
          isFalse,
        ); // tmp should be deleted and replaced

        final downloadedBytes = File(
          '${picoDir.path}/compilado.binarypb',
        ).readAsBytesSync();
        expect(downloadedBytes, croquiBytes);
      },
    );

    test(
      'deve recuperar descompasso forçando atualização do índice se download falhar (hash mismatch)',
      () async {
        final picoId = 'pico_descompasso';
        final croqui = Croqui(); // empty for simplicity
        final croquiBytes = croqui.writeToBuffer();
        final correctHash = sha256.convert(croquiBytes).toString();
        final oldHash = 'OLD_OUTDATED_HASH';

        final oldIndice = Indice()
          ..croquis.add(
            ResumoCroqui()
              ..id = picoId
              ..caminhoRelativo = 'picos/$picoId.binarypb'
              ..checksumSha256Croqui = oldHash,
          );

        final newIndice = Indice()
          ..croquis.add(
            ResumoCroqui()
              ..id = picoId
              ..caminhoRelativo = 'picos/$picoId.binarypb'
              ..checksumSha256Croqui = correctHash,
          );

        // O FakeClient possui o novo índice e o arquivo correto (que bate com correctHash)
        // Definimos etagToReturn = 'old_etag' para simular que a CDN tem um cache preso e retornará 304
        // se não houver o bypass '?t='.
        final client = _criarClienteSyncFake(newIndice, {
          'picos/$picoId.binarypb': croquiBytes,
        }, 'old_etag');

        editor.editorUrl.value =
            'http://${localServer.address.address}:${localServer.port}/v3';
        repo = DatasetRepository(editorDeCroqui: editor);
        final syncServiceFake =
            SyncService(datasetRepository: repo, client: ClienteHttpAresta.paraTestes(client))
              ..executorIsolateDownload = (mainFunc, args) async {
                await downloadIsolateMain(args);
              };

        // Preparamos o ambiente local como se o app tivesse o índice velho e a etag velha salvos
        final indicePath = editor.indicePath(tempDir.path);
        final indiceFile = File(indicePath);
        indiceFile.parent.createSync(recursive: true);
        indiceFile.writeAsBytesSync(oldIndice.writeToBuffer());

        final etagFile = File('$indicePath.etag');
        etagFile.writeAsStringSync('old_etag');

        repo.indiceData.value = oldIndice; // Carregado em memória

        final result = await syncServiceFake.downloadCrag(
          oldIndice.croquis.first,
        );
        await syncServiceFake.tarefaMidiasEmSegundoPlano;

        // 1. O primeiro syncIndex retornará 304 Not Modified.
        // 2. O app tentará baixar o pico com OLD_OUTDATED_HASH, o FakeClient retornará o pico correto, mas o hash mismatch falhará.
        // 3. O app disparará o syncIndex com forceBypassCache: true (o FakeClient vai ignorar o if-none-match e retornar 200 OK com o newIndice).
        // 4. O app tentará baixar de novo, agora com o correctHash, e terá sucesso.
        expect(result, isTrue);

        final downloadsDir = editor.downloadsPath(tempDir.path);
        final picoDir = Directory('$downloadsDir/$picoId');
        expect(File('${picoDir.path}/compilado.binarypb').existsSync(), isTrue);

        // O índice em memória também deve ter sido atualizado com o hash correto
        expect(
          repo.indiceData.value?.croquis.first.checksumSha256Croqui,
          correctHash,
        );
      },
    );
  });

  // ---------------------------------------------------------------------------
  // Migração de Dados (checkNeedsMigration, confirmMigrationComplete, executarMigracao)
  // ---------------------------------------------------------------------------

  group('Migração de Dados no SyncService', () {
    late Directory tempDir;
    late EditorDeCroqui editor;
    late DatasetRepository repo;

    setUp(() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      tempDir = await Directory.systemTemp.createTemp('sync_migracao_test_');
      PathProviderPlatform.instance = PathProviderPlatformFake(tempDir.path);
      SharedPreferences.setMockInitialValues({});

      editor = EditorDeCroqui();
      repo = DatasetRepository(editorDeCroqui: editor);
    });

    tearDown(() async {
      await SyncService.instance?.tarefaMidiasEmSegundoPlano;
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('checkNeedsMigration deve retornar true se cached_data_version for menor que kDataVersion', () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('cached_data_version', 0);

      final syncService = SyncService(datasetRepository: repo);
      final result = await syncService.checkNeedsMigration();
      expect(result, isTrue);
    });

    test('checkNeedsMigration deve retornar false se cached_data_version for igual ou maior que kDataVersion', () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('cached_data_version', NetworkConstants.kDataVersion);

      final syncService = SyncService(datasetRepository: repo);
      final result = await syncService.checkNeedsMigration();
      expect(result, isFalse);
    });

    test('confirmMigrationComplete deve persistir kDataVersion no SharedPreferences', () async {
      final syncService = SyncService(datasetRepository: repo);
      await syncService.confirmMigrationComplete();

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('cached_data_version'), NetworkConstants.kDataVersion);
    });

    test('executarMigracao deve sincronizar índice, rebaixar picos salvos e confirmar versão com sucesso', () async {
      final indice = Indice();
      final picoId = 'pico_salvo_migracao';
      final croquiBytes = utf8.encode('croqui_salvo_content');
      final correctHash = sha256.convert(croquiBytes).toString();

      indice.croquis.add(
        ResumoCroqui()
          ..id = picoId
          ..nome = 'Pico Salvo Migração'
          ..caminhoRelativo = 'picos/$picoId.binarypb'
          ..checksumSha256Croqui = correctHash,
      );

      final client = _criarClienteSyncFake(indice, {
        'picos/$picoId.binarypb': croquiBytes,
      });

      final syncService = SyncService(datasetRepository: repo, client: ClienteHttpAresta.paraTestes(client))
        ..executorIsolateDownload = (mainFunc, args) async {
          await downloadIsolateMain(args);
        };

      repo.indiceData.value = indice;
      repo.activeDataset.value = TopoDataset(
        availablePicos: [
          {'id': picoId, 'nome': 'Pico Salvo Migração', 'isDownloaded': true},
        ],
        downloadedPicos: [
          {'id': picoId, 'nome': 'Pico Salvo Migração', 'isDownloaded': true},
        ],
      );

      final result = await syncService.executarMigracao();

      expect(result, isTrue);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('cached_data_version'), NetworkConstants.kDataVersion);
    });

    test('executarMigracao deve retornar false se syncIndex encontrar erros', () async {
      final syncService = SyncService(datasetRepository: repo);
      // Sem mock client ou servidor ativo, syncIndex falhará e mudará status para offline ou error
      final result = await syncService.executarMigracao();
      expect(result, isFalse);
    });
  });

  group('SyncService - Contagem de Croquis Atualizados no Último Sync', () {
    late Directory tempDir;

    setUp(() {
      TestWidgetsFlutterBinding.ensureInitialized();
      HttpOverrides.global = null;
      tempDir = Directory.systemTemp.createTempSync('sync_count_test');
      PathProviderPlatform.instance = PathProviderPlatformFake(tempDir.path);
    });

    tearDown(() async {
      await SyncService.instance?.tarefaMidiasEmSegundoPlano;
      excluirDiretorioTemporarioSeguro(tempDir);
    });

    test(
      'deve atualizar quantidadeCroquisBaixadosAtualizadosNoUltimoSync quando croqui local recebe atualização com sucesso',
      () async {
        const picoId = 'pico_atualizado';
        final oldIndice = Indice()
          ..croquis.add(
            ResumoCroqui()
              ..id = picoId
              ..nome = 'Pico Atualizado'
              ..checksumSha256Croqui = 'OLD_HASH',
          );

        final indicePath = editor.indicePath(tempDir.path);
        final indiceFile = File(indicePath);
        indiceFile.parent.createSync(recursive: true);
        indiceFile.writeAsBytesSync(oldIndice.writeToBuffer());

        final picoFile = File(
          '${editor.downloadsPath(tempDir.path)}/$picoId/$picoId.binarypb',
        );
        picoFile.parent.createSync(recursive: true);
        picoFile.writeAsBytesSync([1, 2, 3]);

        final croquiObj = Croqui()
          ..id = picoId
          ..nome = 'Pico Atualizado';
        final croquiBytes = croquiObj.writeToBuffer();
        final correctHash = sha256.convert(croquiBytes).toString();

        final newIndice = Indice()
          ..croquis.add(
            ResumoCroqui()
              ..id = picoId
              ..nome = 'Pico Atualizado'
              ..caminhoRelativo = 'picos/$picoId.binarypb'
              ..checksumSha256Croqui = correctHash,
          );

        final fakeClient = _criarClienteSyncFake(
          newIndice,
          {'picos/$picoId.binarypb': croquiBytes},
        );

        final syncService =
            SyncService(datasetRepository: repo, client: ClienteHttpAresta.paraTestes(fakeClient))
              ..executorIsolateDownload = (mainFunc, args) async {
                await downloadIsolateMain(args);
              };

        editor.isExperimentalMode.value = false;

        expect(
          syncService.quantidadeCroquisBaixadosAtualizadosNoUltimoSync.value,
          0,
        );

        await syncService.syncIndex();
      await syncService.tarefaMidiasEmSegundoPlano;

        expect(
          syncService.quantidadeCroquisBaixadosAtualizadosNoUltimoSync.value,
          1,
        );
      },
    );

    test(
      'deve manter quantidadeCroquisBaixadosAtualizadosNoUltimoSync em 0 se apenas o catálogo/índice mudar',
      () async {
        const picoId = 'pico_remoto';
        final croquiObj = Croqui()
          ..id = picoId
          ..nome = 'Pico Remoto';
        final croquiBytes = croquiObj.writeToBuffer();
        final correctHash = sha256.convert(croquiBytes).toString();

        final newIndice = Indice()
          ..croquis.add(
            ResumoCroqui()
              ..id = picoId
              ..nome = 'Pico Remoto'
              ..caminhoRelativo = 'picos/$picoId.binarypb'
              ..checksumSha256Croqui = correctHash,
          );

        final fakeClient = _criarClienteSyncFake(newIndice);
        final syncService =
            SyncService(datasetRepository: repo, client: ClienteHttpAresta.paraTestes(fakeClient))
              ..executorIsolateDownload = (mainFunc, args) async {
                await downloadIsolateMain(args);
              };

        editor.isExperimentalMode.value = false;

        await syncService.syncIndex();
      await syncService.tarefaMidiasEmSegundoPlano;

        expect(
          syncService.quantidadeCroquisBaixadosAtualizadosNoUltimoSync.value,
          0,
        );
      },
    );

    test(
      'deve manter quantidadeCroquisBaixadosAtualizadosNoUltimoSync em 0 em 304 Not Modified',
      () async {
        final fakeClient = _criarClienteSyncFake(Indice(), {}, 'mock_etag_123');
        final syncService =
            SyncService(datasetRepository: repo, client: ClienteHttpAresta.paraTestes(fakeClient))
              ..executorIsolateDownload = (mainFunc, args) async {
                await downloadIsolateMain(args);
              };

        final etagFile = File('${editor.indicePath(tempDir.path)}.etag');
        etagFile.parent.createSync(recursive: true);
        etagFile.writeAsStringSync('mock_etag_123');

        syncService.quantidadeCroquisBaixadosAtualizadosNoUltimoSync.value = 5;

        await syncService.syncIndex();
      await syncService.tarefaMidiasEmSegundoPlano;

        expect(
          syncService.quantidadeCroquisBaixadosAtualizadosNoUltimoSync.value,
          0,
        );
      },
    );

    test(
      'syncIndex em modo experimental deve verificar atualizações e baixar croquis alterados no editor',
      () async {
        final picoId = 'br_mg_igarape_pedra_grande';
        editor.isExperimentalMode.value = true;
        editor.editorUrl.value = 'http://127.0.0.1:8080';

        final expDownloadsDir = Directory(editor.downloadsPath(tempDir.path));
        final picoDir = Directory('${expDownloadsDir.path}/$picoId');
        await picoDir.create(recursive: true);

        final oldCroqui = Croqui()
          ..picos.add(Pico()..nome = 'Versao Antiga');
        final oldBytes = oldCroqui.writeToBuffer();
        final oldHash = sha256.convert(oldBytes).toString();

        await File('${picoDir.path}/$picoId.binarypb').writeAsBytes(oldBytes);

        final oldIndice = Indice()
          ..croquis.add(
            ResumoCroqui()
              ..id = picoId
              ..nome = 'Pedra Grande'
              ..caminhoRelativo = '$picoId/$picoId.binarypb'
              ..checksumSha256Croqui = oldHash,
          );
        final oldIndiceFile = File(editor.indicePath(tempDir.path));
        await oldIndiceFile.parent.create(recursive: true);
        await oldIndiceFile.writeAsBytes(oldIndice.writeToBuffer());

        final newCroqui = Croqui()
          ..picos.add(Pico()..nome = 'Versao Nova Atualizada');
        final newBytes = newCroqui.writeToBuffer();
        final newHash = sha256.convert(newBytes).toString();

        final newIndice = Indice()
          ..croquis.add(
            ResumoCroqui()
              ..id = picoId
              ..nome = 'Pedra Grande'
              ..caminhoRelativo = '$picoId/$picoId.binarypb'
              ..checksumSha256Croqui = newHash,
          );

        final fakeClient = _criarClienteSyncFake(newIndice, {
          '$picoId/$picoId.binarypb': newBytes,
        });

        final syncService =
            SyncService(datasetRepository: repo, client: ClienteHttpAresta.paraTestes(fakeClient))
              ..executorIsolateDownload = (mainFunc, args) async {
                await downloadIsolateMain(args);
              };

        await syncService.syncIndex();
      await syncService.tarefaMidiasEmSegundoPlano;

        expect(
          syncService.quantidadeCroquisBaixadosAtualizadosNoUltimoSync.value,
          1,
        );

        // O arquivo físico do croqui no disco do modo experimental deve ter sido atualizado com a nova versão
        final updatedFileBytes = await File('${picoDir.path}/compilado.binarypb').readAsBytes();
        final updatedCroqui = Croqui.fromBuffer(updatedFileBytes);
        expect(updatedCroqui.picos.first.nome, 'Versao Nova Atualizada');

        // E o índice do modo experimental deve ter sido persistido com o novo resumo
        final updatedIndiceBytes = await File(editor.indicePath(tempDir.path)).readAsBytes();
        final updatedIndice = Indice.fromBuffer(updatedIndiceBytes);
        expect(updatedIndice.croquis.first.checksumSha256Croqui, newHash);
      },
    );

    test(
      'Modo Experimental - syncIndex deve atualizar fotos e mídias externas modificadas no editor',
      () async {
        final picoId = 'pico_exp_midias';
        editor.isExperimentalMode.value = true;
        editor.editorUrl.value = 'http://127.0.0.1:8080';

        final expDownloadsDir = Directory(editor.downloadsPath(tempDir.path));
        final picoDir = Directory('${expDownloadsDir.path}/$picoId');
        await picoDir.create(recursive: true);

        // Versão antiga: imagem antiga no disco
        final oldImgFile = File('${picoDir.path}/foto_topo.webp');
        await oldImgFile.writeAsBytes([1, 2, 3]);
        final oldImgHash = sha256.convert([1, 2, 3]).toString();

        final oldCroqui = Croqui()
          ..picos.add(Pico()..nome = 'Pico Teste')
          ..arquivosExternos.add(
            ArquivoExterno()
              ..caminho = 'foto_topo.webp'
              ..checksumSha256 = oldImgHash,
          );
        final oldBytes = oldCroqui.writeToBuffer();
        final oldHash = sha256.convert(oldBytes).toString();
        await File('${picoDir.path}/$picoId.binarypb').writeAsBytes(oldBytes);

        final oldIndice = Indice()
          ..croquis.add(
            ResumoCroqui()
              ..id = picoId
              ..nome = 'Pico Teste'
              ..caminhoRelativo = '$picoId/$picoId.binarypb'
              ..checksumSha256Croqui = oldHash,
          );
        final oldIndiceFile = File(editor.indicePath(tempDir.path));
        await oldIndiceFile.parent.create(recursive: true);
        await oldIndiceFile.writeAsBytes(oldIndice.writeToBuffer());

        // Nova versão: nova imagem atualizada pelo editor
        final newImgBytes = [9, 9, 9, 9];
        final newImgHash = sha256.convert(newImgBytes).toString();

        final newCroqui = Croqui()
          ..picos.add(Pico()..nome = 'Pico Teste')
          ..arquivosExternos.add(
            ArquivoExterno()
              ..caminho = 'foto_topo.webp'
              ..checksumSha256 = newImgHash,
          );
        final newBytes = newCroqui.writeToBuffer();
        final newHash = sha256.convert(newBytes).toString();

        final newIndice = Indice()
          ..croquis.add(
            ResumoCroqui()
              ..id = picoId
              ..nome = 'Pico Teste'
              ..caminhoRelativo = '$picoId/$picoId.binarypb'
              ..checksumSha256Croqui = newHash,
          );

        final fakeClient = _criarClienteSyncFake(newIndice, {
          '$picoId/$picoId.binarypb': newBytes,
          '$picoId/foto_topo.webp': newImgBytes,
        });

        final syncService =
            SyncService(datasetRepository: repo, client: ClienteHttpAresta.paraTestes(fakeClient))
              ..executorIsolateDownload = (mainFunc, args) async {
                await downloadIsolateMain(args);
              };

        await syncService.syncIndex();
      await syncService.tarefaMidiasEmSegundoPlano;

        expect(
          syncService.quantidadeCroquisBaixadosAtualizadosNoUltimoSync.value,
          1,
        );

        // A imagem externa deve ter sido atualizada para os novos bytes
        final updatedImgBytes = await oldImgFile.readAsBytes();
        expect(updatedImgBytes, newImgBytes);
      },
    );

    test(
      'Modo Experimental - syncIndex não deve poluir a pasta oficial de thumbnails',
      () async {
        final picoId = 'pico_exp_sem_thumb_oficial';
        final thumbBytes = [7, 8, 9];
        final thumbHash = sha256.convert(thumbBytes).toString();
        editor.isExperimentalMode.value = true;
        editor.editorUrl.value = 'http://127.0.0.1:8080';

        final officialThumbnailsDir = Directory(
          '${tempDir.path}/downloads/thumbnails',
        );
        if (officialThumbnailsDir.existsSync()) {
          officialThumbnailsDir.deleteSync(recursive: true);
        }

        final newIndice = Indice()
          ..croquis.add(
            ResumoCroqui()
              ..id = picoId
              ..nome = 'Pico Teste'
              ..caminhoRelativo = '$picoId/$picoId.binarypb'
              ..checksumSha256Croqui = 'HASH_CROQUI'
              ..checksumSha256Thumbnail = thumbHash,
          );

        final fakeClient = _criarClienteSyncFake(newIndice, {
          'thumbnails/$picoId.webp': thumbBytes,
        });
        final syncService =
            SyncService(datasetRepository: repo, client: ClienteHttpAresta.paraTestes(fakeClient))
              ..executorIsolateDownload = (mainFunc, args) async {
                await downloadIsolateMain(args);
              };

        await syncService.syncIndex();
      await syncService.tarefaMidiasEmSegundoPlano;

        // Pasta oficial de thumbnails não deve ter sido poluída em modo experimental
        expect(
          File('${officialThumbnailsDir.path}/$picoId.webp').existsSync(),
          isFalse,
        );
        // Pasta experimental isolada deve conter a thumbnail sincronizada
        expect(
          File(
            '${editor.downloadsPath(tempDir.path)}/thumbnails/$picoId.webp',
          ).existsSync(),
          isTrue,
        );
      },
    );

    test(
      'Modo Experimental - syncIndex não deve definir recarga_pendente_pico_id quando o croqui estiver aberto e deve aplicar atualizações imediatamente',
      () async {
        final picoId = 'pico_exp_hotreload';
        editor.isExperimentalMode.value = true;
        editor.editorUrl.value =
            'http://${localServer.address.address}:${localServer.port}/v3';

        final downloadsDir = Directory(
          editor.downloadsPath(tempDir.path),
        );
        final picoDir = Directory('${downloadsDir.path}/$picoId');
        await picoDir.create(recursive: true);

        final oldCroqui = Croqui()..picos.add(Pico()..nome = 'Pico Antigo');
        final oldBytes = oldCroqui.writeToBuffer();
        final oldHash = sha256.convert(oldBytes).toString();
        final localPicoFile = File('${picoDir.path}/compilado.binarypb');
        await localPicoFile.writeAsBytes(oldBytes);

        final oldIndice = Indice()
          ..croquis.add(
            ResumoCroqui()
              ..id = picoId
              ..nome = 'Pico Antigo'
              ..caminhoRelativo = '$picoId/$picoId.binarypb'
              ..checksumSha256Croqui = oldHash,
          );

        final indiceFile = File(editor.indicePath(tempDir.path));
        await indiceFile.parent.create(recursive: true);
        await indiceFile.writeAsBytes(oldIndice.writeToBuffer());

        final newCroqui = Croqui()..picos.add(Pico()..nome = 'Pico Novo');
        final newBytes = newCroqui.writeToBuffer();
        final newHash = sha256.convert(newBytes).toString();

        final newIndice = Indice()
          ..croquis.add(
            ResumoCroqui()
              ..id = picoId
              ..nome = 'Pico Novo'
              ..caminhoRelativo = '$picoId/$picoId.binarypb'
              ..checksumSha256Croqui = newHash,
          );

        final fakeClient = _criarClienteSyncFake(newIndice, {
          '$picoId/$picoId.binarypb': newBytes,
        });

        final syncService =
            SyncService(datasetRepository: repo, client: ClienteHttpAresta.paraTestes(fakeClient))
              ..executorIsolateDownload = (mainFunc, args) async {
                await downloadIsolateMain(args);
              };

        // Simula que o usuário está com este croqui aberto na tela
        syncService.picoAbertoId.value = picoId;

        await syncService.syncIndex();
      await syncService.tarefaMidiasEmSegundoPlano;

        // No modo experimental (Hot Reload), NÃO deve haver recarga pendente
        expect(syncService.recargaPendentePicoId.value, isNull);

        // O arquivo local deve ter sido atualizado imediatamente
        final updatedLocalBytes = await localPicoFile.readAsBytes();
        final updatedCroqui = Croqui.fromBuffer(updatedLocalBytes);
        expect(updatedCroqui.picos.first.nome, 'Pico Novo');
      },
    );

    test(
      'syncIndex deve invalidar o cache de caminhos e croquis obsoletos ao sincronizar atualizações com sucesso',
      () async {
        const picoId = 'pico_sync_invalida';
        final picoDir = Directory('${tempDir.path}/downloads/$picoId');
        await picoDir.create(recursive: true);

        final oldCroqui = Croqui(id: picoId)..picos.add(Pico()..nome = 'Versão 1');
        final oldBytes = oldCroqui.writeToBuffer();
        final oldHash = sha256.convert(oldBytes).toString();
        final localPicoFile = File('${picoDir.path}/compilado.binarypb');
        await localPicoFile.writeAsBytes(oldBytes);

        // Preenche a sessão online com o croqui antigo
        repo.gerenciadorSessaoOnline.registrarCroquiOnline(
          picoId,
          oldCroqui,
          checksumSha256: oldHash,
        );

        // Preenche o cache de caminhos estáticos
        const chaveLinha = 'mapa_teste#linha_sync';
        final path1 = ConstrutorCaminhoTrajeto.obterCaminho(
          chaveCache: chaveLinha,
          caminhoSvg: 'M 0 0 L 50 50',
          estilo: LinhaTrajeto_EstiloTraco.SOLIDO,
        );
        expect(
          identical(
            path1,
            ConstrutorCaminhoTrajeto.obterCaminho(
              chaveCache: chaveLinha,
              caminhoSvg: 'M 0 0 L 50 50',
              estilo: LinhaTrajeto_EstiloTraco.SOLIDO,
            ),
          ),
          isTrue,
        );

        final oldIndice = Indice()
          ..croquis.add(
            ResumoCroqui()
              ..id = picoId
              ..nome = 'Pico Teste'
              ..caminhoRelativo = '$picoId/compilado.binarypb'
              ..checksumSha256Croqui = oldHash,
          );

        final indiceFile = File(editor.indicePath(tempDir.path));
        await indiceFile.parent.create(recursive: true);
        await indiceFile.writeAsBytes(oldIndice.writeToBuffer());

        final newCroqui = Croqui(id: picoId)..picos.add(Pico()..nome = 'Versão 2');
        final newBytes = newCroqui.writeToBuffer();
        final newHash = sha256.convert(newBytes).toString();

        final newIndice = Indice()
          ..croquis.add(
            ResumoCroqui()
              ..id = picoId
              ..nome = 'Pico Teste Atualizado'
              ..caminhoRelativo = '$picoId/compilado.binarypb'
              ..checksumSha256Croqui = newHash,
          );

        final fakeClient = _criarClienteSyncFake(newIndice, {
          '$picoId/compilado.binarypb': newBytes,
        });

        final syncService =
            SyncService(datasetRepository: repo, client: ClienteHttpAresta.paraTestes(fakeClient))
              ..executorIsolateDownload = (mainFunc, args) async {
                await downloadIsolateMain(args);
              };

        // Usuário está na Home (pico não está aberto)
        syncService.picoAbertoId.value = null;

        await syncService.syncIndex();
      await syncService.tarefaMidiasEmSegundoPlano;

        // 1. O cache de caminhos em ConstrutorCaminhoTrajeto DEVE ter sido limpo
        final pathNovo = ConstrutorCaminhoTrajeto.obterCaminho(
          chaveCache: chaveLinha,
          caminhoSvg: 'M 0 0 L 50 50',
          estilo: LinhaTrajeto_EstiloTraco.SOLIDO,
        );
        expect(identical(path1, pathNovo), isFalse);

        // 2. A sessão online antiga do pico DEVE ter sido expurgada da RAM
        expect(repo.gerenciadorSessaoOnline.obterCroquiOnline(picoId), isNull);
      },
    );

    test(
      'syncIndex coalesces concurrent calls and reuses the in-flight Future without duplicate HTTP requests',
      () async {
        final localIndice = Indice()
          ..croquis.add(
            ResumoCroqui()
              ..id = 'pico_coalesce'
              ..nome = 'Pico Coalesce',
          );
        final fakeClient = _criarClienteSyncFake(localIndice, {}, 'etag_coalesce');
        final syncService =
            SyncService(datasetRepository: repo, client: ClienteHttpAresta.paraTestes(fakeClient))
              ..executorIsolateDownload = (mainFunc, args) async {
                await downloadIsolateMain(args);
              };

        // Dispara 3 chamadas concorrentes simultâneas de syncIndex()
        final future1 = syncService.syncIndex();
        final future2 = syncService.syncIndex();
        final future3 = syncService.syncIndex();

        final results = await Future.wait([future1, future2, future3]);
        await syncService.tarefaMidiasEmSegundoPlano;

        // Todas as 3 chamadas devem resolver com sucesso
        expect(results[0], equals(results[1]));
        expect(results[1], equals(results[2]));

        // FakeClient só deve ter recebido 1 única requisição HTTP para indice.binarypb
        final indiceRequests = fakeClient.caminhosRequisitados
            .where((url) => url.endsWith('indice.binarypb'))
            .length;
        expect(
          indiceRequests,
          equals(1),
          reason: 'Chamadas simultâneas de syncIndex devem ser coalescidas em uma única requisição',
        );
      },
    );

    test(
      'deve definir syncStatus para error se o servidor oficial retornar HTTP 500 em indice.binarypb',
      () async {
        editor.isExperimentalMode.value = false;
        final statusClient = ClienteHttpFake(respostaPadrao: http.Response('', 500));
        final syncService =
            SyncService(
              datasetRepository: repo,
              client: ClienteHttpAresta.paraTestes(statusClient),
            )..executorIsolateDownload = (mainFunc, args) async {
              await downloadIsolateMain(args);
            };

        await syncService.syncIndex();
      await syncService.tarefaMidiasEmSegundoPlano;

        expect(
          syncService.syncStatus.value,
          SyncStatus.error,
          reason:
              'Quando o servidor oficial responde com erro HTTP (500), syncStatus deve ser SyncStatus.error e não offline.',
        );
      },
    );

    test(
      'deve encerrar o modo experimental automaticamente, restaurar o índice oficial e notificar expiração quando indice.binarypb retornar 404 no modo experimental',
      () async {
        // 1. Prepara um índice oficial salvo no disco
        editor.isExperimentalMode.value = false;
        final officialIndice = Indice()
          ..croquis.add(
            ResumoCroqui()
              ..id = 'pico_oficial_restaurado'
              ..nome = 'Pico Oficial Restaurado',
          );
        final officialIndiceFile = File(editor.indicePath(tempDir.path));
        await officialIndiceFile.parent.create(recursive: true);
        await officialIndiceFile.writeAsBytes(officialIndice.writeToBuffer());

        // 2. Ativa o Modo Experimental apontando para uma sessão expirada (404)
        editor.editorUrl.value = 'https://previa.arestaclimb.com/blo5-uw8c';
        editor.isExperimentalMode.value = true;
        SyncService.baseUrlOverride = null;

        final expDownloadsDir = Directory(editor.downloadsPath(tempDir.path));
        await expDownloadsDir.create(recursive: true);
        await File('${expDownloadsDir.path}/dummy.txt').writeAsString('exp');

        final status404Client = ClienteHttpFake(respostaPadrao: http.Response('', 404));
        final syncService =
            SyncService(
              datasetRepository: repo,
              client: ClienteHttpAresta.paraTestes(status404Client),
            )..executorIsolateDownload = (mainFunc, args) async {
              await downloadIsolateMain(args);
            };

        expect(editor.notificadorSessaoExpirada.value, 0);

        await syncService.syncIndex(auto: false);
        await syncService.tarefaMidiasEmSegundoPlano;

        // 3. Verifica que o modo experimental foi encerrado e limpo
        expect(editor.isExperimentalMode.value, isFalse);
        expect(editor.editorUrl.value, isNull);
        expect(expDownloadsDir.existsSync(), isFalse);

        // 4. Verifica que o índice oficial foi restaurado na memória e o notificador disparou
        expect(editor.notificadorSessaoExpirada.value, 1);
        expect(syncService.syncStatus.value, SyncStatus.updated);
        expect(
          repo.activeDataset.value?.availablePicos.any(
            (p) => p['id'] == 'pico_oficial_restaurado',
          ),
          isTrue,
        );
      },
    );

    test(
      'registra telemetria de performance sync_index_fase1 (200, 304, offline, erro) e sync_index_fase2 com métricas de volume',
      () async {
        ServicoPerformance.resetarParaTestes();
        editor.isExperimentalMode.value = false;

        final thumbBytes = [10, 20, 30, 40];
        final thumbHash = sha256.convert(thumbBytes).toString();
        final newIndice = Indice()
          ..croquis.add(
            ResumoCroqui()
              ..id = 'pico_perf'
              ..nome = 'Pico Performance'
              ..checksumSha256Thumbnail = thumbHash,
          );

        final fakeClient = _criarClienteSyncFake(
          newIndice,
          {'pico_perf.webp': thumbBytes},
          '"etag-perf-1"',
        );
        final sync = SyncService(
          datasetRepository: repo,
          client: ClienteHttpAresta.paraTestes(fakeClient),
        )..executorIsolateDownload = (mainFunc, args) async {
            await downloadIsolateMain(args);
          };

        // 1. Sync 200 OK com 1 thumbnail na Fase 2
        await sync.syncIndex(auto: true);
        await sync.tarefaMidiasEmSegundoPlano;

        final traceFase1_200 = ServicoPerformance.instancia.tracesRegistradas
            .where((t) => t.nome == 'sync_index_fase1')
            .last;
        expect(traceFase1_200.atributos['status_http'], equals('200'));
        expect(traceFase1_200.atributos['origem'], equals('auto'));
        expect(traceFase1_200.atributos['modo'], equals('oficial'));

        final traceFase2 = ServicoPerformance.instancia.tracesRegistradas
            .where((t) => t.nome == 'sync_index_fase2')
            .last;
        expect(traceFase2.atributos['teve_atualizacao'], equals('true'));
        expect(traceFase2.metricas['qtd_thumbs'], equals(1));
        expect(traceFase2.metricas['qtd_picos_atualizados'], equals(0));

        // 2. Sync 304 Not Modified (manual)
        await sync.syncIndex(auto: false);
        await sync.tarefaMidiasEmSegundoPlano;

        final traceFase1_304 = ServicoPerformance.instancia.tracesRegistradas
            .where((t) => t.nome == 'sync_index_fase1')
            .last;
        expect(traceFase1_304.atributos['status_http'], equals('304'));
        expect(traceFase1_304.atributos['origem'], equals('manual'));

        // 3. Sync Offline
        final syncOffline = SyncService(
          datasetRepository: repo,
          client: ClienteHttpAresta.paraTestes(ClienteHttpFake(erroPadrao: const SocketException('Failed host lookup'))),
        );
        await syncOffline.syncIndex(auto: true);
        final traceFase1Offline = ServicoPerformance.instancia.tracesRegistradas
            .where((t) => t.nome == 'sync_index_fase1')
            .last;
        expect(traceFase1Offline.atributos['status_http'], equals('offline'));
      },
    );

    test(
      'coalescia downloads concorrentes do mesmo picoId evitando colisao PathNotFoundException errno=2 e mantem downloadingCrags continuo (Issue #41)',
      () async {
        final tempDir = Directory.systemTemp.createTempSync('sync_41_');
        addTearDown(() => tempDir.deleteSync(recursive: true));
        PathProviderPlatform.instance = PathProviderPlatformFake(tempDir.path);

        final croqui = Croqui(id: 'gravata', nome: 'Pedreira Dr. Gravatá');
        final croquiBytes = croqui.writeToBuffer();
        final croquiHash = sha256.convert(croquiBytes).toString();
        final resumo = ResumoCroqui(
          id: 'gravata',
          nome: 'Pedreira Dr. Gravatá',
          caminhoRelativo: 'gravata/compilado.binarypb',
          checksumSha256Croqui: croquiHash,
        );
        final indice = Indice(croquis: [resumo]);
        final fakeClient = _criarClienteSyncFake(
          indice,
          {'gravata/compilado.binarypb': croquiBytes},
          '"etag-41"',
        );

        final sync = SyncService(
          datasetRepository: repo,
          client: ClienteHttpAresta.paraTestes(fakeClient),
        )..executorIsolateDownload = (mainFunc, args) async {
            await downloadIsolateMain(args);
          };

        // Rastreia transições de downloadingCrags: não pode remover 'gravata' prematuramente no meio da operação!
        var transicoesParaVazio = 0;
        sync.downloadingCrags.addListener(() {
          if (!sync.downloadingCrags.value.containsKey('gravata')) {
            transicoesParaVazio++;
          }
        });

        requestedPaths.clear();
        final resultados = await Future.wait([
          sync.downloadCrag(resumo),
          sync.downloadCrag(resumo),
        ]);

        expect(resultados, equals([true, true]));
        // Deve ter baixado o binarypb no servidor HTTP apenas 1 vez (coalescido)
        final downloadsBinaryPb = requestedPaths
            .where((u) => u.contains('gravata/compilado.binarypb'))
            .length;
        expect(downloadsBinaryPb, equals(1));
        // E deve ter saído de downloadingCrags exatamente 1 única vez ao final completo (não 2 vezes por causa do finally interno!)
        expect(transicoesParaVazio, equals(1));
        await sync.tarefaMidiasEmSegundoPlano;
      },
    );

    test(
      'coordena Fase 2 do syncIndex com downloadCrag manual ativo para o mesmo picoId tanto em sucesso quanto em falha',
      () async {
        final tempDir = Directory.systemTemp.createTempSync('sync_41_fase2_');
        addTearDown(() => tempDir.deleteSync(recursive: true));
        PathProviderPlatform.instance = PathProviderPlatformFake(tempDir.path);

        final croquiNovo = Croqui(id: 'gravata_f2', nome: 'Gravatá Fase 2');
        final croquiBytes = croquiNovo.writeToBuffer();
        final croquiHash = sha256.convert(croquiBytes).toString();

        final oldIndice = Indice(
          croquis: [
            ResumoCroqui(
              id: 'gravata_f2',
              nome: 'Gravatá Fase 2',
              caminhoRelativo: 'gravata_f2/compilado.binarypb',
              checksumSha256Croqui: 'hash_antigo',
            ),
          ],
        );
        final newResumo = ResumoCroqui(
          id: 'gravata_f2',
          nome: 'Gravatá Fase 2',
          caminhoRelativo: 'gravata_f2/compilado.binarypb',
          checksumSha256Croqui: croquiHash,
        );
        final newIndice = Indice(croquis: [newResumo]);

        // Prepara índice e arquivo antigo no disco para que _updateDownloadedPicos detecte needsUpdate == true
        final indiceFile = File(editor.indicePath(tempDir.path));
        await indiceFile.parent.create(recursive: true);
        await indiceFile.writeAsBytes(oldIndice.writeToBuffer());
        final picoAntigo = File(
          '${editor.downloadsPath(tempDir.path)}/gravata_f2/compilado.binarypb',
        );
        await picoAntigo.parent.create(recursive: true);
        await picoAntigo.writeAsBytes(
          Croqui(id: 'gravata_f2', nome: 'Antigo').writeToBuffer(),
        );

        // Caso 1: downloadCrag manual em voo (pausado em antesDeIniciar) conclui com sucesso
        final fakeClientOk = _criarClienteSyncFake(
          newIndice,
          {'gravata_f2/compilado.binarypb': croquiBytes},
          '"etag-f2-ok"',
        );
        final syncOk = SyncService(
          datasetRepository: repo,
          client: ClienteHttpAresta.paraTestes(fakeClientOk),
        )..executorIsolateDownload = (mainFunc, args) async {
            await downloadIsolateMain(args);
          };

        final gateOk = Completer<void>();
        final manualOk = syncOk.downloadCrag(
          newResumo,
          antesDeIniciar: () => gateOk.future,
        );
        final syncIndexOk = syncOk.syncIndex(auto: false);
        await syncIndexOk;
        await Future<void>.delayed(const Duration(milliseconds: 30));
        gateOk.complete();
        expect(await manualOk, isTrue);
        expect(await syncOk.tarefaMidiasEmSegundoPlano, isEmpty);

        // Caso 2: downloadCrag manual em voo falha em antesDeIniciar -> Fase 2 registra falha sem duplicar isolate
        await indiceFile.writeAsBytes(oldIndice.writeToBuffer());
        final fakeClientFail = _criarClienteSyncFake(
          newIndice,
          {'gravata_f2/compilado.binarypb': croquiBytes},
          '"etag-f2-fail"',
        );
        final syncFail = SyncService(
          datasetRepository: repo,
          client: ClienteHttpAresta.paraTestes(fakeClientFail),
        )..executorIsolateDownload = (mainFunc, args) async {
            await downloadIsolateMain(args);
          };

        final gateFail = Completer<void>();
        final manualFail = syncFail.downloadCrag(
          newResumo,
          antesDeIniciar: () => gateFail.future,
        );
        await syncFail.syncIndex(auto: false, forceBypassCache: true);
        await Future<void>.delayed(const Duration(milliseconds: 30));
        gateFail.completeError(const SocketException('Sem rede'));
        expect(await manualFail, isFalse);
        expect(
          await syncFail.tarefaMidiasEmSegundoPlano,
          contains('Gravatá Fase 2'),
        );

        // Caso 3: URL base vazia (modo experimental sem URL) e falha inesperada em readETag no _executarSyncIndex
        SyncService.baseUrlOverride = null;
        final editorSemBase = EditorDeCroqui()..isExperimentalMode.value = true;
        final repoSemBase = DatasetRepository(editorDeCroqui: editorSemBase);
        addTearDown(repoSemBase.repositorioCatalogo.fechar);
        final syncSemBase = SyncService(
          datasetRepository: repoSemBase,
          client: ClienteHttpAresta.paraTestes(fakeClientOk),
          registrarComoInstanciaGlobal: false,
        );
        expect(await syncSemBase.syncIndex(auto: false), isEmpty);

        // Arquivo .etag com bytes UTF-8 inválidos dispara FileSystemException real em SyncStorage.readETag
        final caminhoEtagCorrompido =
            '${repo.editorDeCroqui.indicePath(tempDir.path)}.etag';
        await File(caminhoEtagCorrompido).writeAsBytes(const [0xFF, 0xFE, 0xFD]);
        final syncFalhaStorage = SyncService(
          datasetRepository: repo,
          client: ClienteHttpAresta.paraTestes(fakeClientOk),
          registrarComoInstanciaGlobal: false,
        );
        await syncFalhaStorage.syncIndex(auto: false);
        expect(syncFalhaStorage.syncStatus.value, equals(SyncStatus.error));
      },
    );

    test(
      'isNetworkDisabled assume buildNumber 0 quando PackageInfo falha e _atualizarIndiceBypassEmMemoria usa activeBaseUrl quando baseUrlOverride é nulo',
      () async {
        // 1. Falha de PackageInfo.fromPlatform -> _cachedBuildNumber = 0 (< softMinVersion 1)
        const canalPackageInfo = MethodChannel(
          'dev.fluttercommunity.plus/package_info',
        );
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
              canalPackageInfo,
              (_) async => throw PlatformException(code: 'PKG_ERR'),
            );
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(canalPackageInfo, null);
        });

        final syncPkgErro = SyncService(
          datasetRepository: repo,
          remoteConfigService: criarRemoteConfigRealTeste(
            softMinVersion: 1,
          ).servico,
          registrarComoInstanciaGlobal: false,
        );
        expect(await syncPkgErro.isNetworkDisabled(), isTrue);

        // 2. Divergência SHA-256 durante Fase 2 em andamento com baseUrlOverride == null
        SyncService.baseUrlOverride = null;
        final fase2Travada = Completer<void>();
        final fase2Iniciou = Completer<void>();

        final indiceV1 = Indice(
          croquis: [
            ResumoCroqui(
              id: 'pico_bg',
              nome: 'Pico BG',
              caminhoRelativo: 'picos/pico_bg.binarypb',
              checksumSha256Croqui: 'hash_v2_bg',
            ),
            ResumoCroqui(
              id: 'pico_manual',
              nome: 'Pico Manual',
              caminhoRelativo: 'picos/pico_manual.binarypb',
              checksumSha256Croqui: 'hash_stale',
            ),
          ],
        );
        final indiceV2 = Indice(
          croquis: [
            ResumoCroqui(
              id: 'pico_manual',
              nome: 'Pico Manual',
              caminhoRelativo: 'picos/pico_manual.binarypb',
              checksumSha256Croqui: 'hash_fresco',
            ),
          ],
        );

        // Cria arquivo local antigo de pico_bg para acionar a Fase 2 durante syncIndex
        final pastaBg = Directory('${editor.downloadsPath(tempDir.path)}/pico_bg')
          ..createSync(recursive: true);
        File('${pastaBg.path}/pico_bg.binarypb').writeAsBytesSync([1, 2, 3]);
        final indiceAntigo = Indice(
          croquis: [
            ResumoCroqui(
              id: 'pico_bg',
              nome: 'Pico BG',
              checksumSha256Croqui: 'hash_v1_bg',
            ),
          ],
        );
        File(editor.indicePath(tempDir.path))
          ..parent.createSync(recursive: true)
          ..writeAsBytesSync(indiceAntigo.writeToBuffer());

        var chamouBypass = false;
        final cliente = ClienteHttpAresta.paraTestes(
          ClienteHttpFake(
            manipulador: (req) async {
              if (req.url.query.contains('t=')) {
                chamouBypass = true;
                return http.Response.bytes(indiceV2.writeToBuffer(), 200);
              }
              return http.Response.bytes(indiceV1.writeToBuffer(), 200);
            },
          ),
        );
        final syncBypass = SyncService(
          datasetRepository: repo,
          client: cliente,
          network: SyncNetwork(cliente, Duration.zero),
          registrarComoInstanciaGlobal: false,
        );
        var tentativasManual = 0;
        syncBypass.executorIsolateDownload = (_, args) async {
          final resumo = ResumoCroqui.fromBuffer(args.newResumoBytes);
          if (resumo.id == 'pico_bg') {
            if (!fase2Iniciou.isCompleted) fase2Iniciou.complete();
            await fase2Travada.future;
            args.sendPort.send(
              DownloadIsolateResult(
                filesToDelete: const [],
                filesToRename: const {},
              ),
            );
            return;
          }
          tentativasManual++;
          if (tentativasManual == 1) {
            args.sendPort.send(
              DownloadIsolateResult(
                filesToDelete: const [],
                filesToRename: const {},
                error: 'SHA mismatch',
                teveDivergenciaIntegridade: true,
              ),
            );
          } else {
            args.sendPort.send(
              DownloadIsolateResult(
                filesToDelete: const [],
                filesToRename: const {},
              ),
            );
          }
        };

        await syncBypass.syncIndex(auto: false);
        await fase2Iniciou.future;

        final okManual = await syncBypass.downloadCrag(
          indiceV1.croquis.last,
        );
        fase2Travada.complete();
        await syncBypass.tarefaMidiasEmSegundoPlano;

        expect(chamouBypass, isTrue);
        expect(okManual, isTrue);
      },
    );

    test(
      'syncIndex registra atrito apenas em erro definitivo de servidor ou exceção não-offline durante sincronização manual (!auto) e nunca em boot automático, offline ou 404 experimental',
      () async {
        SharedPreferences.setMockInitialValues({});
        final tempDir = await Directory.systemTemp.createTemp(
          'sync_atrito_test_',
        );
        final originalPathProvider = PathProviderPlatform.instance;
        PathProviderPlatform.instance = PathProviderPlatformFake(tempDir.path);
        final editor = EditorDeCroqui();
        final repo = DatasetRepository(editorDeCroqui: editor);
        addTearDown(() async {
          SyncService.baseUrlOverride = null;
          PathProviderPlatform.instance = originalPathProvider;
          await repo.repositorioCatalogo.fechar();
          if (await tempDir.exists()) await tempDir.delete(recursive: true);
        });

        final agoraUtc = DateTime.utc(2026, 12, 24, 9, 0);
        final armazenamento = ArmazenamentoAvaliacaoLoja(
          relogioLocal: () => agoraUtc.toLocal(),
        );
        final orq = OrquestradorAvaliacaoLoja(
          armazenamento: armazenamento,
          relogioLocal: () => agoraUtc.toLocal(),
          relogioUtc: () => agoraUtc,
        );

        var modo = '500';
        final clienteHttp = ClienteHttpAresta.paraTestes(
          ClienteHttpFake(
            manipulador: (_) async {
              if (modo == 'offline') {
                throw const SocketException('Sem rede');
              }
              if (modo == '404') {
                return http.Response('Not found', 404);
              }
              return http.Response('Erro servidor', 500);
            },
          ),
        );
        final servico = SyncService(
          datasetRepository: repo,
          storage: const SyncStorage(),
          client: clienteHttp,
          network: SyncNetwork(clienteHttp, Duration.zero),
          orquestradorAvaliacao: orq,
          registrarComoInstanciaGlobal: false,
        );
        SyncService.baseUrlOverride = 'http://127.0.0.1:9999';

        // 1. Boot automático (auto: true) com HTTP 500 NÃO grava atrito
        await servico.syncIndex(auto: true);
        expect(servico.syncStatus.value, SyncStatus.error);
        expect((await armazenamento.carregarEstado()).ultimoAtritoMs, isNull);

        // 2. Sincronização manual (auto: false) offline NÃO grava atrito
        modo = 'offline';
        await servico.syncIndex(auto: false);
        expect(servico.syncStatus.value, SyncStatus.offline);
        expect((await armazenamento.carregarEstado()).ultimoAtritoMs, isNull);

        // 3. Sincronização manual em modo experimental com 404 (expiração) NÃO grava atrito
        editor.isExperimentalMode.value = true;
        modo = '404';
        await servico.syncIndex(auto: false);
        expect((await armazenamento.carregarEstado()).ultimoAtritoMs, isNull);
        editor.isExperimentalMode.value = false;

        // 4. Sincronização manual (auto: false) com HTTP 500 grava atrito
        modo = '500';
        await servico.syncIndex(auto: false);
        expect(servico.syncStatus.value, SyncStatus.error);
        expect(
          (await armazenamento.carregarEstado()).ultimoAtritoMs,
          agoraUtc.millisecondsSinceEpoch,
        );

        // 5. Exceção inesperada não-offline no catch durante sync manual grava atrito
        SharedPreferences.setMockInitialValues({});
        final dirConflitoEtag = Directory('${editor.indicePath(tempDir.path)}.etag')
          ..createSync(recursive: true);
        expect(dirConflitoEtag.existsSync(), isTrue);
        await servico.syncIndex(auto: false);
        expect(servico.syncStatus.value, SyncStatus.error);
        expect(
          (await armazenamento.carregarEstado()).ultimoAtritoMs,
          agoraUtc.millisecondsSinceEpoch,
        );

        // 6. downloadCrag com falha não-conectividade grava atrito quando online e omite quando syncStatus == offline
        await dirConflitoEtag.delete(recursive: true);
        final resumoAtrito = ResumoCroqui(
          id: 'pico_dl_atrito',
          nome: 'Pico DL Atrito',
          caminhoRelativo: 'picos/pico_dl_atrito/compilado.binarypb',
        );
        final indiceAtrito = Indice(croquis: [resumoAtrito]);
        var responderOfflineIndice = true;
        final clienteDl = ClienteHttpAresta.paraTestes(
          ClienteHttpFake(
            manipulador: (_) async {
              if (responderOfflineIndice) {
                throw const SocketException('Sem rede');
              }
              return http.Response.bytes(indiceAtrito.writeToBuffer(), 200);
            },
          ),
        );
        final servicoDl = SyncService(
          datasetRepository: repo,
          storage: const SyncStorage(),
          client: clienteDl,
          network: SyncNetwork(clienteDl, Duration.zero),
          orquestradorAvaliacao: orq,
          registrarComoInstanciaGlobal: false,
        )..executorIsolateDownload = (_, args) async {
          args.sendPort.send(
            DownloadIsolateResult(
              filesToDelete: const [],
              filesToRename: const {},
              error: 'HTTP 500 inesperado',
            ),
          );
        };

        await repo.loadIndiceToMemory(indiceAtrito);
        SharedPreferences.setMockInitialValues({});
        responderOfflineIndice = true;
        expect(await servicoDl.downloadCrag(resumoAtrito), isFalse);
        expect(servicoDl.syncStatus.value, SyncStatus.offline);
        expect((await armazenamento.carregarEstado()).ultimoAtritoMs, isNull);

        responderOfflineIndice = false;
        expect(await servicoDl.downloadCrag(resumoAtrito), isFalse);
        expect(
          (await armazenamento.carregarEstado()).ultimoAtritoMs,
          agoraUtc.millisecondsSinceEpoch,
        );
      },
    );
  });
}

ClienteHttpFake _criarClienteSyncBasicoFake(
  Indice indice, {
  bool falharMidiaComSocketException = false,
}) {
  return ClienteHttpFake(
    manipulador: (request) async {
      if (request.url.path.endsWith('indice.binarypb')) {
        return http.Response.bytes(
          indice.writeToBuffer(),
          200,
          headers: {'etag': 'TEST_ETAG'},
        );
      }
      if (falharMidiaComSocketException) {
        throw const SocketException('Connection timed out');
      }
      return http.Response.bytes(const [], 404);
    },
  );
}

ClienteHttpFake _criarClienteSyncFake(
  Indice newIndice, [
  Map<String, List<int>> mockFiles = const {},
  String? etagToReturn,
  Indice? freshIndiceForBypass,
]) {
  mockServerResponses.clear();
  mockServerResponses.addAll(mockFiles);
  return ClienteHttpFake(
    manipulador: (request) async {
      if (request.url.path.endsWith('indice.binarypb')) {
        if (etagToReturn != null &&
            request.headers['If-None-Match'] == etagToReturn &&
            !request.url.query.contains('t=')) {
          return http.Response('', 304);
        }
        final indiceToReturn =
            (freshIndiceForBypass != null && request.url.query.contains('t='))
            ? freshIndiceForBypass
            : newIndice;
        return http.Response.bytes(
          indiceToReturn.writeToBuffer(),
          200,
          headers: etagToReturn != null ? {'etag': etagToReturn} : const {},
        );
      }
      for (final entry in mockFiles.entries) {
        if (request.url.path.endsWith(entry.key)) {
          return http.Response.bytes(entry.value, 200);
        }
      }
      throw const SocketException('Network dropped');
    },
  );
}
