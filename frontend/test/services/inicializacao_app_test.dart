// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:app_links/app_links.dart';
import 'package:app_links_platform_interface/app_links_platform_interface.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:frontend/aresta_api/openapi/generated/dart/catalogo.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/aresta_api/proto/generated/dinamico.pb.dart';
import 'package:frontend/aresta_api/proto/generated/indice.pb.dart';
import 'package:frontend/constants/constantes_rede.dart';
import 'package:frontend/data/modelos/cadena.dart';
import 'package:frontend/data/modelos/tipo_ascensao.dart';
import 'package:frontend/data/modelos/tipo_escalada.dart';
import 'package:frontend/navigation/arvore_navegacao.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';
import 'package:frontend/services/comunidade/repositorio_interacoes_via.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/services/http/armazem_artefato_sha256.dart';
import 'package:frontend/services/http/buscador_indice_etag.dart';
import 'package:frontend/services/http/cliente_http_aresta.dart';
import 'package:frontend/services/http/sync_armazenamento.dart';
import 'package:frontend/services/http/sync_dinamico_service.dart';
import 'package:frontend/services/http/sync_rede.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/preferencias/controlador_exploracao_clima_beta.dart';
import 'package:frontend/services/inicializacao_app.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import '../fakes/app_links_platform_fake.dart';
import '../fakes/app_logger_fake.dart';
import '../fakes/telemetria_service_fake.dart';
import '../fakes/workmanager_fake.dart';
import '../fakes/path_provider_platform_fake.dart';
class _ImageCacheRastreador extends ImageCache {
  int limpezas = 0;
  final Completer<void> primeiraLimpeza = Completer<void>();

  @override
  void clear() {
    limpezas++;
    super.clear();
    if (!primeiraLimpeza.isCompleted) {
      primeiraLimpeza.complete();
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late Directory dirTemp;

  setUp(() async {
    HttpOverrides.global = null;
    dirTemp = await Directory.systemTemp.createTemp('inicializacao_app_test_');
    PathProviderPlatform.instance = PathProviderPlatformFake(
      dirTemp.path,
      caminhoTemporario: '${dirTemp.path}/temp',
    );
    TelemetryService.instance = TelemetriaServiceFake();
  });

  tearDown(() async {
    SyncService.baseUrlOverride = null;
    excluirDiretorioTemporarioSeguro(dirTemp);
  });

  group('Gestão de Memória e Vitals (configurarGestaoMemoria)', () {
    test(
      'define teto LRU do imageCache para 100 MB por padrão ou em tier medio',
      () {
        configurarGestaoMemoria(ramTotalMb: 4096);
        expect(
          PaintingBinding.instance.imageCache.maximumSizeBytes,
          equals(100 * 1024 * 1024),
        );
      },
    );

    test(
      'ajusta teto LRU do imageCache para 50 MB em dispositivos de baixa memória (<= 3 GB RAM)',
      () {
        configurarGestaoMemoria(ramTotalMb: 3072);
        expect(
          PaintingBinding.instance.imageCache.maximumSizeBytes,
          equals(50 * 1024 * 1024),
        );
      },
    );

    test(
      'ajusta teto LRU do imageCache para 150 MB em dispositivos de alta memória (>= 8 GB RAM)',
      () {
        configurarGestaoMemoria(ramTotalMb: 8192);
        expect(
          PaintingBinding.instance.imageCache.maximumSizeBytes,
          equals(150 * 1024 * 1024),
        );
        configurarGestaoMemoria();
      },
    );

    test('permite tamanho customizado explícito', () {
      configurarGestaoMemoria(tamanhoMaximoBytes: 50 * 1024 * 1024);
      expect(
        PaintingBinding.instance.imageCache.maximumSizeBytes,
        equals(50 * 1024 * 1024),
      );
      configurarGestaoMemoria();
    });
  });

  group('Exibição de Ponta a Ponta (configurarExibicaoPontaAPonta)', () {
    test(
      'habilita SystemUiMode.edgeToEdge e define barras de status e navegação transparentes sem contraste forçado',
      () async {
        final chamadasPlataforma = <MethodCall>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, (call) async {
              chamadasPlataforma.add(call);
              return null;
            });
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(SystemChannels.platform, null);
        });

        await configurarExibicaoPontaAPonta();

        final chamadaModo = chamadasPlataforma.firstWhere(
          (c) => c.method == 'SystemChrome.setEnabledSystemUIMode',
        );
        expect(chamadaModo.arguments, equals('SystemUiMode.edgeToEdge'));

        final chamadaEstilo = chamadasPlataforma.firstWhere(
          (c) => c.method == 'SystemChrome.setSystemUIOverlayStyle',
        );
        final argsEstilo = chamadaEstilo.arguments as Map<dynamic, dynamic>;
        expect(argsEstilo['statusBarColor'], equals(0x00000000));
        expect(argsEstilo['systemNavigationBarColor'], equals(0x00000000));
        expect(
          argsEstilo['systemNavigationBarDividerColor'],
          equals(0x00000000),
        );
        expect(argsEstilo['systemStatusBarContrastEnforced'], isFalse);
        expect(argsEstilo['systemNavigationBarContrastEnforced'], isFalse);
      },
    );
  });

  group('Migração Silenciosa de Termos Legais (migrarTermosLegais)', () {
    test(
      'migra de chave legada accepted_terms para accepted_legal_version = 1',
      () async {
        SharedPreferences.setMockInitialValues({'accepted_terms': true});
        final prefs = await SharedPreferences.getInstance();

        final versao = await migrarTermosLegais(prefs);

        expect(versao, 1);
        expect(prefs.getInt('accepted_legal_version'), 1);
        expect(prefs.containsKey('accepted_terms'), isFalse);
      },
    );

    test(
      'remove accepted_terms residual se accepted_legal_version já existir',
      () async {
        SharedPreferences.setMockInitialValues({
          'accepted_legal_version': 2,
          'accepted_terms': true,
        });
        final prefs = await SharedPreferences.getInstance();

        final versao = await migrarTermosLegais(prefs);

        expect(versao, 2);
        expect(prefs.getInt('accepted_legal_version'), 2);
        expect(prefs.containsKey('accepted_terms'), isFalse);
      },
    );

    test('retorna nulo se o usuário for novo e nunca aceitou nada', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final versao = await migrarTermosLegais(prefs);

      expect(versao, isNull);
    });
  });

  group('Serviços e Foreground Takeover (setupAppServices)', () {
    late WorkmanagerFake workmanagerFake;
    late EditorDeCroqui editor;
    late DatasetRepository datasetRepo;
    late SyncService syncService;
    late HttpServer servidor;
    int chamadasIndice = 0;

    setUp(() async {
      workmanagerFake = WorkmanagerFake();

      chamadasIndice = 0;
      servidor = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      servidor.listen((req) async {
        if (req.uri.path.endsWith('/indice.binarypb')) {
          chamadasIndice++;
          req.response.statusCode = 200;
          req.response.add(Indice().writeToBuffer());
          await req.response.close();
        } else {
          req.response.statusCode = 404;
          await req.response.close();
        }
      });

      SyncService.baseUrlOverride = 'http://127.0.0.1:${servidor.port}';
      editor = EditorDeCroqui();
      File(editor.indicePath(dirTemp.path))
        ..parent.createSync(recursive: true)
        ..writeAsBytesSync(Indice().writeToBuffer());
      File(editor.catalogoPath(dirTemp.path)).writeAsBytesSync([1, 2, 3, 4]);
      datasetRepo = DatasetRepository(editorDeCroqui: editor);
      final cliente = ClienteHttpAresta.paraTestes(http.Client());
      syncService = SyncService(
        datasetRepository: datasetRepo,
        client: cliente,
        network: SyncNetwork(cliente, Duration.zero),
      );
    });

    tearDown(() async {
      RepositorioCadernetaLocal.instancia = null;
      await datasetRepo.repositorioCatalogo.fechar();
      await servidor.close(force: true);
    });

    test(
      'cancela tarefa de segundo plano e sincroniza se não precisa de migração',
      () async {
        RepositorioCadernetaLocal.instancia = null;
        SharedPreferences.setMockInitialValues({
          'cached_data_version': NetworkConstants.kDataVersion,
        });

        final result = await setupAppServices(
          datasetRepo,
          syncService,
          workmanager: workmanagerFake,
        );
        await Future<void>.delayed(const Duration(milliseconds: 50));

        expect(workmanagerFake.nomesUnicosCancelados, ['migracao_pos_update']);
        expect(result, isFalse);
        expect(chamadasIndice, equals(1));
      },
    );

    test(
      'cancela tarefa de segundo plano e não sincroniza se precisa de migração',
      () async {
        RepositorioCadernetaLocal.instancia = null;
        SharedPreferences.setMockInitialValues({
          'cached_data_version': NetworkConstants.kDataVersion - 1,
        });

        final result = await setupAppServices(
          datasetRepo,
          syncService,
          workmanager: workmanagerFake,
        );
        await Future<void>.delayed(const Duration(milliseconds: 50));

        expect(workmanagerFake.nomesUnicosCancelados, ['migracao_pos_update']);
        expect(result, isTrue);
        expect(chamadasIndice, equals(0));
      },
    );

    test(
      'inicializa RepositorioCadernetaLocal carregando cadenas persistidas no arranque',
      () async {
        RepositorioCadernetaLocal.instancia = null;

        final cadenaPersistida = Cadena.criar(
          escaladaUid: 'viaPersistida1',
          dataAscensao: DateTime(2026, 10, 12),
          tipoAscensao: TipoAscensao.aVista,
          tipoEscalada: TipoEscalada.guiado,
        );
        SharedPreferences.setMockInitialValues({
          'cached_data_version': NetworkConstants.kDataVersion,
          'aresta_cadenas_v1': jsonEncode([cadenaPersistida.toMap()]),
        });

        await setupAppServices(
          datasetRepo,
          syncService,
          workmanager: workmanagerFake,
        );

        expect(
          RepositorioCadernetaLocal.instancia.cadenasNotifier.value,
          hasLength(1),
        );
        expect(
          RepositorioCadernetaLocal
              .instancia
              .cadenasNotifier
              .value
              .first
              .escaladaUid,
          equals('viaPersistida1'),
        );
      },
    );
  });

  group('Ouvintes LiveReload (registrarOuvintesLiveReload)', () {
    test(
      'sincroniza índice, atualiza catalogo.db experimental com forceBypassCache, recarrega croquis online e purga cache inativo ao receber evento',
      () async {
        final servidor = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => servidor.close(force: true));
        final urlServidor = 'http://127.0.0.1:${servidor.port}';

        // Cria um banco catalogo.db atualizado no servidor
        final caminhoFonte = '${dirTemp.path}/catalogo_servidor_live.db';
        final repoFonte = RepositorioCatalogo(
          provedorCaminhoBanco: () async => caminhoFonte,
          fabricaBanco: databaseFactoryFfi,
        );
        await repoFonte.aplicarDelta(
          const RespostaSyncCatalogo(
            acao: 'apply_delta',
            versaoDestino: 'v_live_1',
            upserts: UpsertsSyncCatalogo(
              croquis: [
                CatalogoCroqui(
                  croquiUid: 'uid_croqui_live',
                  idSlug: 'br_mg_ouro_preto',
                  nome: 'Ouro Preto Experimental',
                ),
              ],
              entidades: [
                CatalogoEntidade(
                  uid: 'uid_via_live',
                  tipo: 'escalada',
                  croquiUid: 'uid_croqui_live',
                  nome: 'Via Nova do Live Reload',
                ),
              ],
            ),
          ),
        );
        await repoFonte.fechar();
        final bytesCatalogoNovo = await File(caminhoFonte).readAsBytes();

        final croquiAtualizado = Croqui(
          id: 'br_mg_ouro_preto',
          nome: 'Ouro Preto Atualizado via Live Reload',
        );
        final indiceLive = Indice(
          versaoCatalogo: 'v_live_1',
          croquis: [
            ResumoCroqui(
              id: 'br_mg_ouro_preto',
              nome: 'Ouro Preto Experimental',
              caminhoRelativo: 'br_mg_ouro_preto/compilado.binarypb',
              checksumSha256Croqui: 'hash_live_1',
            ),
          ],
        );

        bool recebeuBypassCacheNoIndice = false;
        servidor.listen((req) async {
          if (req.uri.path.endsWith('/indice.binarypb')) {
            if (req.uri.queryParameters.containsKey('t')) {
              recebeuBypassCacheNoIndice = true;
            }
            req.response.statusCode = 200;
            req.response.add(indiceLive.writeToBuffer());
            await req.response.close();
          } else if (req.uri.path.endsWith('/catalogo.db')) {
            req.response.statusCode = 200;
            req.response.add(bytesCatalogoNovo);
            await req.response.close();
          } else if (req.uri.path.endsWith('/compilado.binarypb')) {
            req.response.statusCode = 200;
            req.response.add(croquiAtualizado.writeToBuffer());
            await req.response.close();
          } else {
            req.response.statusCode = 404;
            await req.response.close();
          }
        });

        final editorLocal = EditorDeCroqui();
        editorLocal.isExperimentalMode.value = true;
        editorLocal.editorUrl.value = urlServidor;

        final datasetRepo = DatasetRepository(editorDeCroqui: editorLocal);
        addTearDown(() => datasetRepo.repositorioCatalogo.fechar());

        // Registra um croqui aberto na sessão online para validar que o Live Reload o recarrega
        datasetRepo.gerenciadorSessaoOnline.registrarCroquiOnline(
          'br_mg_ouro_preto',
          Croqui(id: 'br_mg_ouro_preto', nome: 'Ouro Preto Antigo'),
        );

        final cliente = ClienteHttpAresta.paraTestes(http.Client());
        final syncSvc = SyncService(
          datasetRepository: datasetRepo,
          client: cliente,
          network: SyncNetwork(cliente, Duration.zero),
        );
        final servicoOnline = ServicoCroquiOnline(
          client: cliente,
          sessaoOnline: datasetRepo.gerenciadorSessaoOnline,
        );
        final imageCacheRastreador = _ImageCacheRastreador();

        registrarOuvintesLiveReload(
          editorLocal,
          datasetRepo,
          syncSvc,
          servicoCroquiOnline: servicoOnline,
          imageCache: imageCacheRastreador,
          debounceDuration: const Duration(milliseconds: 20),
        );

        editorLocal.eventoLiveReload.value = LiveReloadEvent(
          setorId: 'setor_1',
          timestamp: DateTime.now(),
        );

        await imageCacheRastreador.primeiraLimpeza.future.timeout(
          const Duration(seconds: 5),
        );

        expect(recebeuBypassCacheNoIndice, isTrue);
        expect(imageCacheRastreador.limpezas, equals(1));
        expect(
          await datasetRepo.repositorioCatalogo.obterIdSlugPorUid(
            'uid_via_live',
          ),
          equals('br_mg_ouro_preto'),
        );
        expect(
          datasetRepo.gerenciadorSessaoOnline
              .obterCroquiOnline('br_mg_ouro_preto')
              ?.nome,
          equals('Ouro Preto Atualizado via Live Reload'),
        );
      },
    );

    test(
      'coalesce múltiplos eventos push de LiveReload em rápida sucessão',
      () async {
        final servidor = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => servidor.close(force: true));
        int chamadasIndice = 0;
        final primeiraRequisicaoIndice = Completer<void>();
        servidor.listen((req) async {
          if (req.uri.path.endsWith('/indice.binarypb')) {
            chamadasIndice++;
            if (!primeiraRequisicaoIndice.isCompleted) {
              primeiraRequisicaoIndice.complete();
            }
            req.response.statusCode = 200;
            req.response.add(Indice().writeToBuffer());
            await req.response.close();
          } else {
            req.response.statusCode = 404;
            await req.response.close();
          }
        });

        final editorLocal = EditorDeCroqui();
        editorLocal.isExperimentalMode.value = true;
        editorLocal.editorUrl.value = 'http://127.0.0.1:${servidor.port}';
        final datasetRepo = DatasetRepository(editorDeCroqui: editorLocal);
        addTearDown(() => datasetRepo.repositorioCatalogo.fechar());
        datasetRepo.gerenciadorSessaoOnline.registrarCroquiOnline(
          'pico_ausente_no_indice',
          Croqui(id: 'pico_ausente_no_indice', nome: 'Ausente'),
        );

        final cliente = ClienteHttpAresta.paraTestes(http.Client());
        final syncSvc = SyncService(
          datasetRepository: datasetRepo,
          client: cliente,
          network: SyncNetwork(cliente, Duration.zero),
        );

        registrarOuvintesLiveReload(
          editorLocal,
          datasetRepo,
          syncSvc,
          debounceDuration: const Duration(milliseconds: 40),
        );

        // Emite 3 eventos seguidos quase instantâneos
        editorLocal.eventoLiveReload.value = LiveReloadEvent(
          setorId: 'setor_1',
          timestamp: DateTime.now(),
        );
        editorLocal.eventoLiveReload.value = LiveReloadEvent(
          setorId: 'setor_2',
          timestamp: DateTime.now(),
        );
        editorLocal.eventoLiveReload.value = LiveReloadEvent(
          setorId: 'setor_3',
          timestamp: DateTime.now(),
        );

        await primeiraRequisicaoIndice.future.timeout(
          const Duration(seconds: 5),
        );
        await Future<void>.delayed(const Duration(milliseconds: 200));

        // Deve ter chamado syncIndex apenas 1 vez para o lote
        expect(chamadasIndice, equals(1));
      },
    );
  });

  group(
    'Resolução de Destino Inicial no Cold Start (resolverDestinoInicialColdStart)',
    () {
      late AppLinksPlatformFake appLinksPlatformFake;

      setUp(() {
        appLinksPlatformFake = AppLinksPlatformFake();
        AppLinksPlatform.instance = appLinksPlatformFake;
      });

      tearDown(() {
        appLinksPlatformFake.dispose();
      });

      test('retorna HomeNode quando getInitialLink retorna null', () async {
        appLinksPlatformFake.initialLink = null;

        final editor = EditorDeCroqui();
        final repo = DatasetRepository(editorDeCroqui: editor);
        addTearDown(() => repo.repositorioCatalogo.fechar());

        final resultado = await resolverDestinoInicialColdStart(
          repo,
          appLinks: AppLinks(),
        );

        expect(resultado.treeController.currentNode, isA<HomeNode>());
        expect(resultado.linkInicialProcessado, isNull);
        expect(resultado.mensagemAvisoInicial, isNull);
      });

      test(
        'resolve link inicial de Cold Start posicionando o controlador diretamente no nó alvo',
        () async {
          final uri = Uri.parse('https://aresta.cc/pQ9mRt2Kx1Vw8L');
          appLinksPlatformFake.initialLink = uri;

          final editor = EditorDeCroqui();
          final repo = DatasetRepository(editorDeCroqui: editor);
          addTearDown(() => repo.repositorioCatalogo.fechar());

          final pico = Pico()..nome = 'Pedra Grande';
          final croqui = Croqui()
            ..id = 'br_mg_igarape_pedra_grande'
            ..uid = 'pQ9mRt2Kx1Vw8L'
            ..picos.add(pico);
          repo.activeDataset.value = TopoDataset(
            picosBaixados: [
              {
                'id': 'br_mg_igarape_pedra_grande',
                'data': {'pico': pico, 'croqui': croqui},
              },
            ],
            picosDisponiveis: [],
          );

          final resultado = await resolverDestinoInicialColdStart(
            repo,
            appLinks: AppLinks(),
          );

          expect(resultado.treeController.currentNode, isA<PicoNode>());
          expect(
            (resultado.treeController.currentNode as PicoNode).cragId,
            equals('br_mg_igarape_pedra_grande'),
          );
          expect(resultado.linkInicialProcessado, equals(uri));
          expect(resultado.mensagemAvisoInicial, isNull);
        },
      );

      test(
        'captura mensagemAvisoInicial quando o UID do link inicial não for encontrado e trata exceção de getInitialLink graciosamente',
        () async {
          final uri = Uri.parse('https://aresta.cc/z9zzZzZzZzZzZz');
          appLinksPlatformFake.initialLink = uri;

          final editor = EditorDeCroqui();
          final repo = DatasetRepository(editorDeCroqui: editor);
          addTearDown(() => repo.repositorioCatalogo.fechar());
          repo.activeDataset.value = TopoDataset(
            picosBaixados: [],
            picosDisponiveis: [],
          );

          final resultado = await resolverDestinoInicialColdStart(
            repo,
            appLinks: AppLinks(),
          );

          expect(resultado.treeController.currentNode, isA<HomeNode>());
          expect(resultado.linkInicialProcessado, equals(uri));
          expect(resultado.mensagemAvisoInicial, contains('z9zzZzZzZzZzZz'));

          // Também trata exceção de getInitialLink retornando HomeNode sem falhar
          appLinksPlatformFake.erroLinkInicial = Exception('Falha canal nativo');
          final resultadoErro = await resolverDestinoInicialColdStart(
            repo,
            appLinks: AppLinks(),
          );
          expect(resultadoErro.treeController.currentNode, isA<HomeNode>());
          expect(resultadoErro.linkInicialProcessado, isNull);
        },
      );

      test(
        'captura itemSemConexaoInicial quando o croqui do link inicial não está baixado e o dispositivo está sem conexão',
        () async {
          final uri = Uri.parse('https://aresta.cc/uidViaColdOff1');
          appLinksPlatformFake.initialLink = uri;

          final editor = EditorDeCroqui();
          final catalogo = RepositorioCatalogo(
            provedorCaminhoBanco: () async =>
                '${dirTemp.path}/catalogo_cold_offline.db',
            fabricaBanco: databaseFactoryFfi,
          );
          addTearDown(catalogo.fechar);
          await catalogo.aplicarDelta(
            const RespostaSyncCatalogo(
              acao: 'apply_delta',
              versaoDestino: 'v_cold_offline',
              upserts: UpsertsSyncCatalogo(
                croquis: [
                  CatalogoCroqui(
                    croquiUid: 'uidCroquiCold1',
                    idSlug: 'br_mg_serra_cipo',
                    nome: 'Serra do Cipó',
                    cidade: 'Santana do Riacho',
                    estado: 'MG',
                  ),
                ],
                entidades: [
                  CatalogoEntidade(
                    uid: 'uidViaColdOff1',
                    tipo: 'escalada',
                    croquiUid: 'uidCroquiCold1',
                    nome: 'Via do Sol',
                    escaladaGrau: '6º',
                  ),
                ],
              ),
            ),
          );

          final repo = DatasetRepository(
            editorDeCroqui: editor,
            repositorioCatalogo: catalogo,
          );
          repo.activeDataset.value = TopoDataset(
            picosBaixados: [],
            picosDisponiveis: [],
          );

          final resultado = await resolverDestinoInicialColdStart(
            repo,
            appLinks: AppLinks(),
          );

          expect(resultado.treeController.currentNode, isA<HomeNode>());
          expect(resultado.linkInicialProcessado, equals(uri));
          expect(resultado.mensagemAvisoInicial, isNull);
          expect(resultado.itemSemConexaoInicial, isNotNull);
          expect(resultado.itemSemConexaoInicial!.nome, equals('Via do Sol'));
          expect(
            resultado.itemSemConexaoInicial!.picoNome,
            equals('Serra do Cipó'),
          );
        },
      );

      test(
        'resolverDestinoInicialColdStart encerra graciosamente mesmo sob erro de getInitialLink',
        () async {
          final mockLogger = AppLoggerFake();
          AppLogger.instance = mockLogger;
          addTearDown(AppLogger.resetForTesting);

          appLinksPlatformFake.erroLinkInicial = Exception('Falha de canal');

          final editor = EditorDeCroqui();
          final repo = DatasetRepository(editorDeCroqui: editor);
          addTearDown(() => repo.repositorioCatalogo.fechar());

          final resultado = await resolverDestinoInicialColdStart(
            repo,
            appLinks: AppLinks(),
          );

          expect(resultado.treeController.currentNode, isA<HomeNode>());
          expect(resultado.linkInicialProcessado, isNull);
          expect(
            mockLogger.recordedErrors.any(
              (e) => e['contextMessage'].toString().contains(
                'Falha ao consultar getInitialLink no Cold Start',
              ),
            ),
            isTrue,
          );
        },
      );
    },
  );

  group('Detecção Firebase Test Lab e Configuração de Ambiente Sentry', () {
    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(kCanalCicloVidaNativo, null);
    });

    test(
      'detectarExecucaoFirebaseTestLab retorna false sem handler, sob PlatformException ou resposta falsa e true quando ativo',
      () async {
        // 1. Sem handler nativo registrado (MissingPluginException)
        expect(await detectarExecucaoFirebaseTestLab(), isFalse);

        // 2. Handler retornando false
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(kCanalCicloVidaNativo, (call) async {
          if (call.method == 'estaEmFirebaseTestLab') return false;
          return null;
        });
        expect(await detectarExecucaoFirebaseTestLab(), isFalse);

        // 3. Handler lançando PlatformException
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(kCanalCicloVidaNativo, (call) async {
          throw PlatformException(code: 'ERRO_SETTINGS');
        });
        expect(await detectarExecucaoFirebaseTestLab(), isFalse);

        // 4. Handler retornando true (dispositivo físico no Firebase Test Lab)
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(kCanalCicloVidaNativo, (call) async {
          if (call.method == 'estaEmFirebaseTestLab') return true;
          return null;
        });
        expect(await detectarExecucaoFirebaseTestLab(), isTrue);
      },
    );

    test(
      'configurarOpcoesInicializacaoSentry desativa PII e hierarquia de views, aplica redator em todos os ambientes e injeta tag robo_loja no Test Lab',
      () async {
        // 1. Modo desenvolvimento / RELEASE_LOCAL
        final opcoesDev = SentryFlutterOptions();
        configurarOpcoesInicializacaoSentry(
          opcoesDev,
          dsn: 'https://pub@o1.ingest.sentry.io/1',
          emRoboLoja: false,
          emModoDesenvolvimento: true,
        );
        expect(opcoesDev.dsn, equals('https://pub@o1.ingest.sentry.io/1'));
        expect(opcoesDev.environment, equals('development'));
        expect(opcoesDev.sendDefaultPii, isFalse);
        expect(opcoesDev.attachViewHierarchy, isFalse);
        expect(opcoesDev.reportViewHierarchyIdentifiers, isFalse);
        expect(opcoesDev.maxBreadcrumbs, equals(100));
        expect(opcoesDev.enableTombstone, isTrue);
        expect(opcoesDev.beforeSend, isNotNull);
        expect(opcoesDev.beforeBreadcrumb, isNotNull);

        // 2. Modo release oficial em aparelho real de usuário final
        final opcoesProd = SentryFlutterOptions();
        configurarOpcoesInicializacaoSentry(
          opcoesProd,
          dsn: 'https://pub@o1.ingest.sentry.io/1',
          emRoboLoja: false,
          emModoDesenvolvimento: false,
        );
        expect(opcoesProd.environment, equals('production'));
        expect(opcoesProd.attachViewHierarchy, isFalse);
        expect(opcoesProd.enableTombstone, isTrue);
        expect(opcoesProd.beforeSend, isNotNull);

        final eventoComSegredo = SentryEvent(
          message: SentryMessage(
            'Erro Bearer tok_secreto para user@aresta.cc em https://previa.arestaclimb.com/K9X2-P83A/meta',
          ),
          tags: const {'existente': 'ok'},
        );
        final eventoProd = await opcoesProd.beforeSend!(
          eventoComSegredo,
          Hint(),
        );
        expect(eventoProd?.message?.formatted, isNot(contains('tok_secreto')));
        expect(eventoProd?.message?.formatted, isNot(contains('user@aresta.cc')));
        expect(eventoProd?.message?.formatted, isNot(contains('K9X2-P83A')));
        expect(eventoProd?.tags?['existente'], equals('ok'));
        expect(eventoProd?.tags?.containsKey('robo_loja'), isFalse);

        final crumbProcessado = opcoesProd.beforeBreadcrumb!(
          Breadcrumb(message: 'Login de user@aresta.cc com refresh_token=abc'),
          Hint(),
        );
        expect(crumbProcessado?.message, isNot(contains('user@aresta.cc')));
        expect(crumbProcessado?.message, isNot(contains('abc')));

        // 3. Modo release oficial em aparelho físico do Firebase Test Lab
        final opcoesRobo = SentryFlutterOptions();
        configurarOpcoesInicializacaoSentry(
          opcoesRobo,
          dsn: 'https://pub@o1.ingest.sentry.io/1',
          emRoboLoja: true,
          emModoDesenvolvimento: false,
        );
        expect(opcoesRobo.environment, equals('pre_launch_report'));
        expect(opcoesRobo.beforeSend, isNotNull);

        final eventoOriginal = SentryEvent(tags: const {'existente': 'ok'});
        final eventoProcessado = await opcoesRobo.beforeSend!(
          eventoOriginal,
          Hint(),
        );
        expect(eventoProcessado?.tags?['existente'], equals('ok'));
        expect(eventoProcessado?.tags?['robo_loja'], equals('true'));
      },
    );

    test(
      'configurarOpcoesSentrySegundoPlano configura opções puras de Dart com redação e tags para isolate do WorkManager',
      () async {
        final opcoesDev = SentryOptions();
        configurarOpcoesSentrySegundoPlano(
          opcoesDev,
          dsn: 'https://pub@o1.ingest.sentry.io/1',
          emModoDesenvolvimento: true,
        );
        expect(opcoesDev.dsn, equals('https://pub@o1.ingest.sentry.io/1'));
        expect(opcoesDev.environment, equals('development'));
        expect(opcoesDev.sendDefaultPii, isFalse);
        expect(opcoesDev.maxBreadcrumbs, equals(100));
        expect(opcoesDev.attachStacktrace, isTrue);
        expect(opcoesDev.beforeSend, isNotNull);
        expect(opcoesDev.beforeBreadcrumb, isNotNull);

        final opcoesProd = SentryOptions();
        configurarOpcoesSentrySegundoPlano(
          opcoesProd,
          dsn: 'https://pub@o1.ingest.sentry.io/1',
          emModoDesenvolvimento: false,
          gitSha: 'abc12345',
          gitCommitData: '2026-12-25',
        );
        expect(opcoesProd.environment, equals('production'));

        final eventoRedigido = await opcoesProd.beforeSend!(
          SentryEvent(
            message: SentryMessage(
              'Falha sync para ana@aresta.cc com Bearer segredo_bg em https://previa.arestaclimb.com/abcd-efgh',
            ),
          ),
          Hint(),
        );
        expect(eventoRedigido?.message?.formatted, contains('[EMAIL_REDACTED]'));
        expect(
          eventoRedigido?.message?.formatted,
          isNot(contains('segredo_bg')),
        );
        expect(
          eventoRedigido?.message?.formatted,
          isNot(contains('abcd-efgh')),
        );
        expect(eventoRedigido?.tags?['git_sha'], equals('abc12345'));
        expect(eventoRedigido?.tags?['git_commit_data'], equals('2026-12-25'));

        final crumbRedigido = opcoesProd.beforeBreadcrumb!(
          Breadcrumb(
            message: 'Sync com Bearer token_bg_1 para bob@aresta.cc',
          ),
          Hint(),
        );
        expect(crumbRedigido?.message, contains('[EMAIL_REDACTED]'));
        expect(crumbRedigido?.message, isNot(contains('token_bg_1')));
        expect(opcoesProd.beforeBreadcrumb!(null, Hint()), isNull);
      },
    );

    test(
      'executarComSentryInicializado envolve o bootstrap desde o início capturando falhas precoces com redação e suporta DSN vazio',
      () async {
        final eventosEnviados = <SentryEvent>[];

        await executarComSentryInicializado(
          dsn: 'https://examplePublicKey@o0.ingest.sentry.io/0',
          emRoboLoja: false,
          aoConfigurarOpcoes: (options) {
            options.autoInitializeNativeSdk = false;
            options.enableTimeToFullDisplayTracing = false;
            options.enableFramesTracking = false;
            final beforeSendPadrao = options.beforeSend!;
            options.beforeSend = (evento, hint) async {
              final redigido = await beforeSendPadrao(evento, hint);
              if (redigido != null) {
                eventosEnviados.add(redigido);
              }
              return null;
            };
          },
          appRunner: () async {
            expect(Sentry.isEnabled, isTrue);
            await Sentry.captureException(
              StateError('Falha precoce para ana@aresta.cc com Bearer segredo_1'),
              stackTrace: StackTrace.current,
            );
          },
        );
        await Sentry.close();

        expect(eventosEnviados, hasLength(1));
        expect(
          eventosEnviados.single.exceptions?.single.value,
          contains('[EMAIL_REDACTED]'),
        );
        expect(
          eventosEnviados.single.exceptions?.single.value,
          isNot(contains('segredo_1')),
        );

        final ordem = <String>[];
        SentryFlutterOptions? opcoesCapturadas;

        await executarComSentryInicializado(
          dsn: 'https://pub@o1.ingest.sentry.io/1',
          emRoboLoja: true,
          emModoDesenvolvimento: false,
          appRunner: () async {
            ordem.add('appRunner');
          },
          inicializadorSentry: (optionsConfig, {appRunner}) async {
            ordem.add('sentryInit');
            final opcoes = SentryFlutterOptions();
            await optionsConfig(opcoes);
            opcoesCapturadas = opcoes;
            await appRunner?.call();
          },
        );

        expect(ordem, equals(['sentryInit', 'appRunner']));
        expect(opcoesCapturadas?.dsn, equals('https://pub@o1.ingest.sentry.io/1'));
        expect(opcoesCapturadas?.environment, equals('pre_launch_report'));
        expect(opcoesCapturadas?.enableTombstone, isTrue);

        // Quando DSN é vazio, executa appRunner diretamente sem chamar inicializadorSentry
        bool chamouSentryComDsnVazio = false;
        bool executouAppComDsnVazio = false;
        await executarComSentryInicializado(
          dsn: '',
          emRoboLoja: false,
          appRunner: () async {
            executouAppComDsnVazio = true;
          },
          inicializadorSentry: (optionsConfig, {appRunner}) async {
            chamouSentryComDsnVazio = true;
          },
        );

        expect(chamouSentryComDsnVazio, isFalse);
        expect(executouAppComDsnVazio, isTrue);
      },
    );

    test(
      'setupAppServices inicializa e dispara SyncDinamicoService no boot independente da flag beta quando não há migração, e omite quando há migração',
      () async {
        SharedPreferences.setMockInitialValues({
          'cached_data_version': NetworkConstants.kDataVersion,
        });
        await ControladorExploracaoClimaBeta.instancia.carregarDoDisco();
        expect(ControladorExploracaoClimaBeta.instancia.ativo, isFalse);

        var chamadasIndiceDinamico = 0;
        final servidorDinamico =
            await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => servidorDinamico.close(force: true));
        servidorDinamico.listen((req) async {
          if (req.uri.path == '/v1/indice.binarypb') {
            chamadasIndiceDinamico++;
            req.response
              ..statusCode = HttpStatus.ok
              ..headers.set('etag', '"etag-boot-hook"')
              ..add(
                IndiceDinamico(geradoEm: '2026-12-19T14:30:00Z').writeToBuffer(),
              );
            await req.response.close();
            return;
          }
          req.response.statusCode = HttpStatus.notFound;
          await req.response.close();
        });

        final servidorServing =
            await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => servidorServing.close(force: true));
        servidorServing.listen((req) async {
          req.response.statusCode = HttpStatus.notModified;
          await req.response.close();
        });
        SyncService.baseUrlOverride = 'http://127.0.0.1:${servidorServing.port}';

        const storage = SyncStorage();
        final syncDinamico = SyncDinamicoService(
          uriBase: Uri.parse('http://127.0.0.1:${servidorDinamico.port}'),
          buscadorIndice: BuscadorIndiceEtag(
            client: ClienteHttpAresta.instancia,
            retryDelay: Duration.zero,
          ),
          armazemArtefato: ArmazemArtefatoSha256(
            storage: storage,
            network: SyncNetwork(ClienteHttpAresta.instancia, Duration.zero),
          ),
          storage: storage,
          obterDiretorioDocumentos: () async => dirTemp,
          obterDiretorioTemporario: () async =>
              Directory('${dirTemp.path}/temp')..createSync(recursive: true),
        );
        addTearDown(() {
          syncDinamico.dispose();
          RepositorioInteracoesViaMemoria.redefinirParaTestes();
        });

        final wm = WorkmanagerFake();
        final editor = EditorDeCroqui();
        final repo = DatasetRepository(editorDeCroqui: editor);
        final sync = SyncService(
          datasetRepository: repo,
          syncDinamicoService: syncDinamico,
        );

        final needsMigration = await setupAppServices(
          repo,
          sync,
          workmanager: wm,
          syncDinamicoService: syncDinamico,
        );
        expect(needsMigration, isFalse);
        for (var i = 0; i < 40 && syncDinamico.indiceAtual == null; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
        }
        expect(chamadasIndiceDinamico, equals(1));
        expect(syncDinamico.indiceAtual, isNotNull);

        // Quando há migração pendente, setupAppServices NÃO dispara sincronizar() no boot
        SharedPreferences.setMockInitialValues({'cached_data_version': 0});
        final callsAntes = chamadasIndiceDinamico;
        final needsMig2 = await setupAppServices(
          repo,
          sync,
          workmanager: wm,
          syncDinamicoService: syncDinamico,
        );
        expect(needsMig2, isTrue);
        await Future<void>.delayed(const Duration(milliseconds: 80));
        expect(chamadasIndiceDinamico, equals(callsAntes));

        // Quando permitirRedeRemota == false (Termos de Uso pendentes), setupAppServices também NÃO dispara syncIndex nem sincronizar()
        SharedPreferences.setMockInitialValues({
          'cached_data_version': NetworkConstants.kDataVersion,
        });
        final needsMigSemTermos = await setupAppServices(
          repo,
          sync,
          workmanager: wm,
          syncDinamicoService: syncDinamico,
          acceptedLegalVersion: 0,
          versaoLegalExigida: 2,
        );
        expect(needsMigSemTermos, isFalse);
        await Future<void>.delayed(const Duration(milliseconds: 80));
        expect(chamadasIndiceDinamico, equals(callsAntes));
      },
    );

    test(
      'resolverDestinoInicialColdStart ignora deep links antes do aceite vigente dos Termos e retém prévia experimental após aceite',
      () async {
        final uriPrevia = Uri.parse('https://previa.arestaclimb.com/k9x2-p83a');
        final appLinksFake = AppLinksPlatformFake()..initialLink = uriPrevia;
        AppLinksPlatform.instance = appLinksFake;
        addTearDown(appLinksFake.dispose);

        final editor = EditorDeCroqui();
        final repo = DatasetRepository(editorDeCroqui: editor);
        addTearDown(() => repo.repositorioCatalogo.fechar());

        // Termos pendentes: não consome nem processa link inicial
        final resultadoSemTermos = await resolverDestinoInicialColdStart(
          repo,
          appLinks: AppLinks(),
          acceptedLegalVersion: 0,
          versaoLegalExigida: 2,
        );
        expect(resultadoSemTermos.linkInicialProcessado, isNull);
        expect(resultadoSemTermos.linkPreviaPendenteConfirmacao, isNull);

        // Termos aceitos: retém prévia experimental para confirmação pós-frame
        final resultado = await resolverDestinoInicialColdStart(
          repo,
          appLinks: AppLinks(),
          acceptedLegalVersion: 2,
          versaoLegalExigida: 2,
        );

        expect(editor.isExperimentalMode.value, isFalse);
        expect(resultado.treeController.currentNode, isA<HomeNode>());
        expect(resultado.linkInicialProcessado, equals(uriPrevia));
        expect(resultado.linkPreviaPendenteConfirmacao, equals(uriPrevia));
      },
    );

    test(
      'resolverMetadadosCommitBuild prioriza --dart-define, consulta canal nativo obterMetadadosBuild como fallback e injeta tags git_sha/git_commit_data no Sentry sem alterar release',
      () async {
        // 1. --dart-define preenchido prevalece sem acionar o canal nativo
        var chamouCanalNativo = false;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(kCanalCicloVidaNativo, (call) async {
          chamouCanalNativo = true;
          if (call.method == 'obterMetadadosBuild') {
            return <String, String>{
              'gitSha': '99999999-dirty',
              'gitCommitData': '2026-12-01',
            };
          }
          return null;
        });
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(kCanalCicloVidaNativo, null);
        });

        final deDefine = await resolverMetadadosCommitBuild(
          shaDefinido: '636793c9',
          dataDefinida: '2026-12-24',
        );
        expect(chamouCanalNativo, isFalse);
        expect(deDefine.gitSha, equals('636793c9'));
        expect(deDefine.gitCommitData, equals('2026-12-24'));

        // 2. Sem --dart-define, consulta obterMetadadosBuild no canal nativo
        final deNativo = await resolverMetadadosCommitBuild(
          shaDefinido: '',
          dataDefinida: '',
        );
        expect(chamouCanalNativo, isTrue);
        expect(deNativo.gitSha, equals('99999999-dirty'));
        expect(deNativo.gitCommitData, equals('2026-12-01'));

        // 3. Sem handler nativo (ex.: iOS/desktop) ou sob PlatformException, retorna vazio com segurança
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(kCanalCicloVidaNativo, null);
        final semHandler = await resolverMetadadosCommitBuild(
          shaDefinido: '',
          dataDefinida: '',
        );
        expect(semHandler.gitSha, isEmpty);
        expect(semHandler.gitCommitData, isEmpty);

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(kCanalCicloVidaNativo, (call) async {
          throw PlatformException(code: 'ERRO_BUILD_META');
        });
        final erroPlataforma = await resolverMetadadosCommitBuild(
          shaDefinido: '',
          dataDefinida: '',
        );
        expect(erroPlataforma.gitSha, isEmpty);
        expect(erroPlataforma.gitCommitData, isEmpty);

        // 4. configurarOpcoesInicializacaoSentry injeta git_sha e git_commit_data em beforeSend sem alterar release
        final opcoes = SentryFlutterOptions();
        opcoes.release = 'app.escalada.croquis@0.7.4-dev+115';
        configurarOpcoesInicializacaoSentry(
          opcoes,
          dsn: 'https://pub@o1.ingest.sentry.io/1',
          emRoboLoja: true,
          emModoDesenvolvimento: true,
          gitSha: '636793c9-dirty',
          gitCommitData: '2026-12-25',
        );
        expect(opcoes.release, equals('app.escalada.croquis@0.7.4-dev+115'));
        final evento = SentryEvent();
        final processado = await opcoes.beforeSend?.call(evento, Hint());
        expect(processado?.tags?['robo_loja'], equals('true'));
        expect(processado?.tags?['git_sha'], equals('636793c9-dirty'));
        expect(processado?.tags?['git_commit_data'], equals('2026-12-25'));

        // 5. configurarOpcoesSentrySegundoPlano também injeta git_sha / git_commit_data
        final opcoesBg = SentryOptions();
        configurarOpcoesSentrySegundoPlano(
          opcoesBg,
          dsn: 'https://pub@o1.ingest.sentry.io/1',
          gitSha: '636793c9',
          gitCommitData: '2026-12-24',
        );
        final eventoBg = await opcoesBg.beforeSend?.call(SentryEvent(), Hint());
        expect(eventoBg?.tags?['git_sha'], equals('636793c9'));
        expect(eventoBg?.tags?['git_commit_data'], equals('2026-12-24'));
      },
    );

    test(
      'executarBootstrapAplicativo propaga emRoboLoja no ContextoBootstrapApp conforme canal nativo firebase.test.lab',
      () async {
        SharedPreferences.setMockInitialValues({
          'accepted_legal_version': 0,
          'cached_data_version': NetworkConstants.kDataVersion,
        });
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(kCanalCicloVidaNativo, (call) async {
          if (call.method == 'estaEmFirebaseTestLab') return true;
          return null;
        });

        bool? emRoboLojaRecebido;
        ContextoBootstrapApp? contextoCapturado;
        await executarBootstrapAplicativo(
          configuracao: ConfiguracaoBootstrapApp(
            workmanager: WorkmanagerFake(),
            inicializarFirebase: () async {},
            executarApp: (_) {},
            dsnSentry: '',
          ),
          construirApp: (ctx) {
            emRoboLojaRecebido = ctx.emRoboLoja;
            contextoCapturado = ctx;
            ctx.syncDinamicoService.pararAgendamentoPeriodico();
            return const SizedBox.shrink();
          },
        );

        expect(emRoboLojaRecebido, isTrue);
        // Garante que o callback resolverCroquiUidPorPicoId conectado no bootstrap delega a datasetRepo
        final dirDinBoot = Directory('${dirTemp.path}/dinamico')
          ..createSync(recursive: true);
        await File('${dirDinBoot.path}/indice.binarypb').writeAsBytes(
          IndiceDinamico(geradoEm: '2026-12-19T14:00:00Z').writeToBuffer(),
        );
        expect(
          await contextoCapturado!.syncDinamicoService
              .garantirArtefatosOfflinePico('pico_boot_uid'),
          isTrue,
        );
        contextoCapturado!.syncDinamicoService.dispose();
        await contextoCapturado!.datasetRepo.repositorioCatalogo.fechar();
      },
    );
  });
}
