// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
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
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:http/http.dart' as http;
import 'package:frontend/aresta_api/proto/generated/dinamico.pb.dart';
import 'package:frontend/aresta_api/proto/generated/indice.pb.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/services/http/armazem_artefato_sha256.dart';
import 'package:frontend/services/http/buscador_indice_etag.dart';
import 'package:frontend/services/http/sync_dinamico_service.dart';
import 'package:frontend/services/http/sync_isolate.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import '../../mocks/mock_app_logger.dart';
import '../../mocks/mock_telemetria.dart';
import 'package:frontend/services/firebase/remote_config.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';

class FakeRemoteConfigService extends ChangeNotifier implements RemoteConfigService {
  final int _hard = 0;
  int _soft = 0;
  final int _rec = 0;

  @override
  int get hardMinVersion => _hard;
  @override
  int get softMinVersion => _soft;
  @override
  int get recommendedVersion => _rec;
  @override
  int getInt(String key) => 0;
  @override
  bool getBool(String key) => false;
  @override
  String getString(String key) => "";

  final String _iosUrl = "";
  @override
  String get storeUrlIos => _iosUrl;
  @override
  String get feedbackEdgeFunctionUrl => "";
  @override
  String get whatsappCommunityUrl => "";
  @override
  String get discordCommunityUrl => "";
  @override
  String get servingBaseUrl => "";
  @override
  String get officialServerUrl => "";
  @override
  String get supabaseUrl => "";
  @override
  String get supabaseAnonKey => "";
  @override
  Future<void> initialize() async {}
  @override
  FirebaseRemoteConfig? debugRemoteConfig;
  @override
  void clearInitFuture() {}
}

// Mock simple PathProviderPlatform
class MockPathProviderPlatform extends Fake
    with MockPlatformInterfaceMixin
    implements PathProviderPlatform {
  final String path;
  MockPathProviderPlatform(this.path);

  @override
  Future<String?> getApplicationDocumentsPath() async {
    return path;
  }

  @override
  Future<String?> getTemporaryPath() async {
    return path;
  }
}

void main() {
  late SyncService syncService;
  late SyncStorage storage;
  late DatasetRepository datasetRepository;
  late Directory tempDir;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    SharedPreferences.setMockInitialValues({});
    TelemetryService.instance = MockTelemetryService();

    tempDir = await Directory.systemTemp.createTemp('sync_service_test');
    PathProviderPlatform.instance = MockPathProviderPlatform(tempDir.path);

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

    final fakeRemote = FakeRemoteConfigService();
    fakeRemote._soft = 11;

    final tempSyncService = SyncService(
      datasetRepository: datasetRepository,
      storage: storage,
      remoteConfigService: fakeRemote,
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
        final fakeClient = _SyncTestFakeClient(newIndice);
        final testSyncService = SyncService(
          datasetRepository: datasetRepository,
          storage: storage,
          client: ClienteHttpAresta.paraTestes(fakeClient),
        );

        testSyncService.mockIsolateSpawn = (mainFunc, args) async {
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
        final mockLogger = MockAppLogger();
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
        final mockLogger = MockAppLogger();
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
        final mockLogger = MockAppLogger();
        AppLogger.instance = mockLogger;

        final resumo = ResumoCroqui(
          id: 'pico_sem_rede',
          nome: 'Pedra Grande',
          caminhoRelativo: 'br_mg_igarape_pedra_grande/compilado.binarypb',
          checksumSha256Croqui: 'hash123',
        );
        final indice = Indice(croquis: [resumo]);
        datasetRepository.indiceData.value = indice;

        final fakeClient = _SyncTestFakeClient(indice);
        final testSyncService = SyncService(
          datasetRepository: datasetRepository,
          storage: storage,
          client: ClienteHttpAresta.paraTestes(fakeClient),
        );

        testSyncService.mockIsolateSpawn = (mainFunc, args) async {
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
        final mockLogger = MockAppLogger();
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

        final clienteQuedaRede = _SyncTestFakeClient(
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

        testSyncService.mockIsolateSpawn = (mainFunc, args) async {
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
          _SyncTestFakeClient(
            novoIndiceSemThumb,
            falharMidiaComSocketException: true,
          ),
        );
        final syncSemThumb = SyncService(
          datasetRepository: datasetRepository,
          storage: storage,
          client: clienteSemThumb,
          network: SyncNetwork(clienteSemThumb, Duration.zero),
        )..mockIsolateSpawn = testSyncService.mockIsolateSpawn;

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
        datasetRepository.assetBundle = _EmptyAssetBundle();
        await syncService.syncIndex(auto: false);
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
          client: ClienteHttpAresta.paraTestes(_SyncTestFakeClient(indiceNovo)),
        );

        testSyncService.mockIsolateSpawn = (mainFunc, args) async {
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
        syncService.mockIsolateSpawn = (mainFunc, args) async {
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
          )..mockIsolateSpawn = (mainFunc, args) async {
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
          )..mockIsolateSpawn = (mainFunc, args) async {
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
          )..mockIsolateSpawn = (mainFunc, args) async {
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
          )..mockIsolateSpawn = (mainFunc, args) async {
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
          final falhasFase2 = await servico.tarefaMidiasEmSegundoPlano!.timeout(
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
          final mockLogger = MockAppLogger();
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
            client: ClienteHttpAresta.paraTestes(_SyncTestFakeClient(indiceV2)),
          );

          // Simula um isolate que devolve um .tmp inexistente (violação de invariante no commit)
          var forcarTmpAusente = true;
          servico.mockIsolateSpawn = (mainFunc, args) async {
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
          )..mockIsolateSpawn = (mainFunc, args) async {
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
          final mockLogger = MockAppLogger();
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
            client: ClienteHttpAresta.paraTestes(_SyncTestFakeClient(indice)),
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
          )..mockIsolateSpawn = (mainFunc, args) async {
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
          final falhasFase2 = await servico.tarefaMidiasEmSegundoPlano!.timeout(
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
          final loggerLocal = MockAppLogger();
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
          )..mockIsolateSpawn = (mainFunc, args) async {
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
          )..mockIsolateSpawn = (mainFunc, args) async {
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

class _SyncTestFakeClient extends http.BaseClient {
  final Indice indice;
  final bool falharMidiaComSocketException;
  _SyncTestFakeClient(
    this.indice, {
    this.falharMidiaComSocketException = false,
  });

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (request.url.path.endsWith('indice.binarypb')) {
      final bytes = indice.writeToBuffer();
      return http.StreamedResponse(
        Stream.value(bytes),
        200,
        headers: {'etag': 'TEST_ETAG'},
      );
    }
    if (falharMidiaComSocketException) {
      throw const SocketException('Connection timed out');
    }
    return http.StreamedResponse(Stream.value([]), 404);
  }
}

class _EmptyAssetBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    throw FlutterError('Asset ausente: $key');
  }
}


