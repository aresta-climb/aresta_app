// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:convert';
import 'dart:io';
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
import 'package:frontend/aresta_api/proto/generated/indice.pb.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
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
              'Queda de conexão em segundo plano na Fase 2 não deve gerar eventos de erro ou crash no AppLogger',
        );
        expect(
          mockLogger.recordedWarnings.any(
            (w) => w.contains(
              '[SyncService] Falha na atualização de 1 picos ou nas thumbnails. O índice não será sobrescrito.',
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


