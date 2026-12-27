// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/view/function_library/funcoes_configuracoes.dart';
import 'package:frontend/main.dart';
import 'package:frontend/navigation/arvore_navegacao.dart';
import 'package:frontend/aresta_api/openapi/generated/dart/catalogo.dart';
import 'package:frontend/aresta_api/proto/generated/indice.pb.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/services/http/cliente_http_aresta.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/http/sync_isolate.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:frontend/i18n/generated/strings.g.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/services/notificacoes/gerenciador_notificacao_download.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/theme/gerenciador_tema.dart';
import 'package:frontend/widgets/verificador_versao_app.dart';
import 'package:geolocator/geolocator.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../../fakes/fabrica_servicos_reais_teste.dart';
import '../../fakes/geolocator_platform_fake.dart';
import '../../fakes/telemetria_service_fake.dart';
import '../../fakes/plataforma_lancador_url_fake.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';
import '../../fakes/path_provider_platform_fake.dart';
import '../../fakes/cliente_http_fake.dart';
void main() {
  setUpAll(() {
    SharedPreferences.setMockInitialValues({});
    TelemetryService.instance = TelemetriaServiceFake();
  });

  group('normalizeEditorUrl', () {
    test('deve manter a url vazia', () {
      expect(normalizeEditorUrl(''), '');
      expect(normalizeEditorUrl('   '), '');
    });

    test('deve adicionar https se não tiver scheme', () {
      expect(normalizeEditorUrl('example.com'), 'https://example.com');
      expect(
        normalizeEditorUrl('aresta-climb.github.io/aresta_serving'),
        'https://aresta-climb.github.io/aresta_serving',
      );

      // Deve adicionar http:// se for IP ou localhost
      expect(normalizeEditorUrl('10.0.2.2:8156'), 'http://10.0.2.2:8156');
      expect(normalizeEditorUrl('192.168.1.100'), 'http://192.168.1.100');
      expect(normalizeEditorUrl('localhost:8080'), 'http://localhost:8080');
      expect(normalizeEditorUrl('127.0.0.1'), 'http://127.0.0.1');
    });

    test(
      'não deve duplicar prefixo mesmo se o scheme estiver em MAIÚSCULO (QR Code bug)',
      () {
        expect(
          normalizeEditorUrl('HTTPS://example.com'),
          'HTTPS://example.com',
        );
        expect(
          normalizeEditorUrl('HTTP://192.168.0.1:8000'),
          'HTTP://192.168.0.1:8000',
        );
      },
    );

    test('deve remover a barra final', () {
      expect(normalizeEditorUrl('https://example.com/'), 'https://example.com');
      expect(normalizeEditorUrl('example.com/'), 'https://example.com');
    });
  });

  group('conectarEditor', () {
    late DatasetRepository datasetRepo;
    late EditorDeCroqui configService;

    setUp(() async {
      configService = EditorDeCroqui();
      datasetRepo = DatasetRepository(editorDeCroqui: configService);
    });

    testWidgets('deve rejeitar URLs vazias', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) {
                return Container();
              },
            ),
          ),
        ),
      );
      final context = tester.element(find.byType(Container));

      final result = await conectarEditor(
        context,
        datasetRepo,
        configService,
        '',
      );
      expect(result, isFalse);
    });

    testWidgets('deve adicionar https se faltar e remover a barra final', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) {
                return Container();
              },
            ),
          ),
        ),
      );
      final context = tester.element(find.byType(Container));

      final result = await conectarEditor(
        context,
        datasetRepo,
        configService,
        'invalid-url',
      );
      // Should fail connection
      expect(result, isFalse);
    });

    testWidgets(
      'deve falhar graciosamente quando URL for inválida ou inacessível',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  return Container();
                },
              ),
            ),
          ),
        );
        final context = tester.element(find.byType(Container));

        final result = await conectarEditor(
          context,
          datasetRepo,
          configService,
          'http://127.0.0.1:9999/inexistente',
        );
        expect(result, isFalse);
      },
    );

    testWidgets(
      'deve reutilizar SyncService.instance e baixar catalogo.db experimental na conexao inicial',
      (WidgetTester tester) async {
        final dirTemp = await tester.runAsync(() async {
          sqfliteFfiInit();
          final dir = await Directory.systemTemp.createTemp(
            'conectar_editor_cat_',
          );
          final caminhoOrigem = '${dir.path}/origem_catalogo_exp.db';
          final repoOrigem = RepositorioCatalogo(
            provedorCaminhoBanco: () async => caminhoOrigem,
            fabricaBanco: databaseFactoryFfi,
          );
          await repoOrigem.aplicarDelta(
            const RespostaSyncCatalogo(
              acao: 'apply_delta',
              versaoAtual: 'v_exp_01',
              upserts: UpsertsSyncCatalogo(croquis: [], entidades: []),
              deletes: DeletesSyncCatalogo(croquis: [], entidades: []),
            ),
          );
          await repoOrigem.fechar();
          return dir;
        });
        final plataformaAnterior = PathProviderPlatform.instance;
        PathProviderPlatform.instance = PathProviderPlatformFake(dirTemp!.path);

        final indiceExp = Indice(
          versaoCatalogo: 'v_exp_01',
          croquis: [
            ResumoCroqui(id: 'pico_a', nome: 'Pico A'),
            ResumoCroqui(id: 'pico_b', nome: 'Pico B'),
          ],
        );
        final bytesCatalogoFake = File(
          '${dirTemp.path}/origem_catalogo_exp.db',
        ).readAsBytesSync();
        var requisicoesCatalogo = 0;

        final mockHttpClient = ClienteHttpFake.comRequisicao((request) async {
          if (request.url.path.endsWith('/indice.binarypb')) {
            return http.Response.bytes(indiceExp.writeToBuffer(), 200);
          } else if (request.url.path.endsWith('/catalogo.db')) {
            requisicoesCatalogo++;
            return http.Response.bytes(bytesCatalogoFake, 200);
          }
          return http.Response('Not Found', 404);
        });
        final clienteHttp = ClienteHttpAresta.paraTestes(mockHttpClient);

        final repoBancoMemoria = RepositorioCatalogo(
          provedorCaminhoBanco: () async =>
              configService.catalogoPath(dirTemp.path),
          fabricaBanco: databaseFactoryFfi,
        );
        var substituicoesBanco = 0;
        repoBancoMemoria.versaoNotificador.addListener(() {
          substituicoesBanco++;
        });
        datasetRepo = DatasetRepository(
          editorDeCroqui: configService,
          repositorioCatalogo: repoBancoMemoria,
        );

        final syncSingleton = SyncService(
          datasetRepository: datasetRepo,
          client: clienteHttp,
        );
        expect(SyncService.instance, same(syncSingleton));

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(builder: (context) => Container()),
            ),
          ),
        );
        final context = tester.element(find.byType(Container));

        late bool sucesso;
        late bool arquivoCatalogoExiste;
        late bool arquivoIndiceExiste;
        late List<int> bytesGravados;
        await tester.runAsync(() async {
          sucesso = await conectarEditor(
            context,
            datasetRepo,
            configService,
            'http://editor.local:8000',
            client: clienteHttp,
          );
          final arquivoCatalogoExp = File(
            '${dirTemp.path}/editor/experimental/catalogo.db',
          );
          final arquivoIndiceExp = File(
            '${dirTemp.path}/editor/experimental/indice.binarypb',
          );
          arquivoCatalogoExiste = arquivoCatalogoExp.existsSync();
          arquivoIndiceExiste = arquivoIndiceExp.existsSync();
          bytesGravados = arquivoCatalogoExiste
              ? arquivoCatalogoExp.readAsBytesSync()
              : <int>[];
          await repoBancoMemoria.fechar();
          PathProviderPlatform.instance = plataformaAnterior;
          await configService.nukeExperimentalData();
          for (var tentativa = 0; tentativa < 10; tentativa++) {
            if (!await dirTemp.exists()) break;
            try {
              await dirTemp.delete(recursive: true);
              break;
            } on FileSystemException {
              await repoBancoMemoria.fechar();
              await Future<void>.delayed(const Duration(milliseconds: 50));
            }
          }
        });
        await tester.pump(const Duration(seconds: 5));

        expect(sucesso, isTrue);
        expect(arquivoIndiceExiste, isTrue);
        expect(SyncService.instance, same(syncSingleton));
        expect(requisicoesCatalogo, greaterThanOrEqualTo(1));
        expect(substituicoesBanco, greaterThanOrEqualTo(1));
        expect(arquivoCatalogoExiste, isTrue);
        expect(bytesGravados, equals(bytesCatalogoFake));
      },
    );
  });

  group('buildEditorCard experimental mode tests', () {
    late EditorDeCroqui configService;
    late DatasetRepository datasetRepo;

    setUp(() {
      configService = EditorDeCroqui();
      datasetRepo = DatasetRepository(editorDeCroqui: configService);
      // Set to experimental mode
      configService.isExperimentalMode.value = true;
    });

    testWidgets(
      'Deve renderizar e acionar os botões de teste do AppVersionChecker',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  return buildEditorCard(
                    context: context,
                    datasetRepo: datasetRepo,
                    clickCount: 10,
                    onSetClickCount: (val) {},
                  );
                },
              ),
            ),
          ),
        );

        // As we are in experimental mode, the buttons should be present.
        expect(find.text('TESTAR ALERTA DE OBSOLESCÊNCIA'), findsOneWidget);
        expect(find.text('TESTAR TELA DE BLOQUEIO'), findsOneWidget);

        // Testar Snackbar
        await tester.tap(find.text('TESTAR ALERTA DE OBSOLESCÊNCIA'));
        await tester.pump(); // flush microtask
        await tester.pump(const Duration(milliseconds: 100)); // for animation
        expect(find.byType(SnackBar), findsOneWidget);
        expect(find.textContaining('desatualizada'), findsOneWidget);

        // Limpar snackbar pra nao atrapalhar o proximo test
        ScaffoldMessenger.of(
          tester.element(find.byType(Scaffold)),
        ).clearSnackBars();
        await tester.pumpAndSettle();

        // Testar push da tela vermelha
        await tester.tap(find.text('TESTAR TELA DE BLOQUEIO'));
        await tester.pumpAndSettle();

        expect(find.text('ATUALIZAÇÃO\nNECESSÁRIA'), findsOneWidget);
      },
    );
  });

  group('navegarAposConexaoExperimental', () {
    late EditorDeCroqui configService;
    late DatasetRepository datasetRepo;

    setUp(() {
      configService = EditorDeCroqui();
      datasetRepo = DatasetRepository(editorDeCroqui: configService);
    });

    testWidgets(
      'deve navegar para PicoNode quando o índice contiver exatamente 1 croqui',
      (WidgetTester tester) async {
        final indice = Indice();
        indice.croquis.add(
          ResumoCroqui(
            id: 'br_mg_igarape_pedra_grande',
            nome: 'Pedra Grande',
          ),
        );
        datasetRepo.indiceData.value = indice;

        await tester.pumpWidget(
          MaterialApp(
            home: TreeNavigationWrapper(
              datasetRepo: datasetRepo,
              syncService: SyncService(datasetRepository: datasetRepo),
            ),
          ),
        );
        await tester.pump();

        final context = tester.element(find.byType(Scaffold).first);
        final controller = TreeNavigationWrapper.of(context).treeController;
        navegarAposConexaoExperimental(context, datasetRepo);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(controller.currentNode, isA<PicoNode>());
        expect(
          (controller.currentNode as PicoNode).cragId,
          'br_mg_igarape_pedra_grande',
        );
      },
    );

    testWidgets(
      'deve navegar para BrowseNode quando o índice contiver mais de 1 croqui',
      (WidgetTester tester) async {
        final indice = Indice();
        indice.croquis.addAll([
          ResumoCroqui(id: 'croqui_1', nome: 'Croqui 1'),
          ResumoCroqui(id: 'croqui_2', nome: 'Croqui 2'),
        ]);
        datasetRepo.indiceData.value = indice;

        await tester.pumpWidget(
          MaterialApp(
            home: TreeNavigationWrapper(
              datasetRepo: datasetRepo,
              syncService: SyncService(datasetRepository: datasetRepo),
            ),
          ),
        );
        await tester.pump();

        final context = tester.element(find.byType(Scaffold).first);
        final controller = TreeNavigationWrapper.of(context).treeController;
        navegarAposConexaoExperimental(context, datasetRepo);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(controller.currentNode, isA<BrowseNode>());
      },
    );

    testWidgets(
      'deve navegar para PicoNode mesmo quando chamado a partir de um contexto de diálogo ou fora da árvore direta',
      (WidgetTester tester) async {
        final indice = Indice();
        indice.croquis.add(
          ResumoCroqui(
            id: 'br_mg_igarape_pedra_grande',
            nome: 'Pedra Grande',
          ),
        );
        datasetRepo.indiceData.value = indice;

        await tester.pumpWidget(
          MaterialApp(
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: datasetRepo,
              syncService: SyncService(datasetRepository: datasetRepo),
            ),
          ),
        );
        await tester.pump();

        final pageContext = tester.element(find.byType(Scaffold).first);

        // Abre um diálogo padrão (cujo context fica no Overlay e não é filho de TreeNavigationWrapper)
        late BuildContext dialogContext;
        showDialog(
          context: pageContext,
          builder: (ctx) {
            dialogContext = ctx;
            return const AlertDialog(title: Text('Diálogo Teste'));
          },
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('Diálogo Teste'), findsOneWidget);

        // Fecha o diálogo e chama a navegação com o context do diálogo
        Navigator.of(dialogContext).pop();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        navegarAposConexaoExperimental(dialogContext, datasetRepo);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        final controller = TreeNavigationWrapper.currentTreeController;
        expect(controller?.currentNode, isA<PicoNode>());
        expect(
          (controller?.currentNode as PicoNode).cragId,
          'br_mg_igarape_pedra_grande',
        );
      },
    );
  });

  group('mostrarDialogConexao', () {
    late DatasetRepository datasetRepo;
    late EditorDeCroqui configService;
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('settings_dialog_test_');
      PathProviderPlatform.instance = PathProviderPlatformFake(tempDir.path);
      criarNotificacaoDownloadRealTeste(instalarComoInstanciaGlobal: true);
      GeolocatorPlatform.instance = GeolocatorPlatformFake();

      configService = EditorDeCroqui();
      datasetRepo = DatasetRepository(editorDeCroqui: configService);
    });

    tearDown(() async {
      await configService.nukeExperimentalData();
      GerenciadorNotificacaoDownload.instancia = null;
      excluirDiretorioTemporarioSeguro(tempDir);
    });

    testWidgets(
      'ao conectar com sucesso com exatamente 1 croqui, deve fechar diálogo e navegar para PicoNode automaticamente',
      (WidgetTester tester) async {
        final croqui = Croqui(id: 'pico_unico', nome: 'Pedra Única');
        croqui.picos.add(Pico(nome: 'Pedra Única'));

        final indice = Indice();
        indice.croquis.add(
          ResumoCroqui(
            id: 'pico_unico',
            nome: 'Pedra Única',
            caminhoRelativo: 'pico_unico.binarypb',
          ),
        );

        final mockHttpClient = ClienteHttpFake.comRequisicao((request) async {
          if (request.url.path.endsWith('indice.binarypb')) {
            return http.Response.bytes(indice.writeToBuffer(), 200);
          } else if (request.url.path.endsWith('pico_unico.binarypb')) {
            return http.Response.bytes(croqui.writeToBuffer(), 200);
          }
          return http.Response('Not Found', 404);
        });

        final testSyncService = SyncService(
          datasetRepository: datasetRepo,
          client: ClienteHttpAresta.paraTestes(mockHttpClient),
        );
        testSyncService.executorIsolateDownload = (entryPoint, args) async {
          args.sendPort.send(DownloadIsolateResult(
            filesToDelete: [],
            filesToRename: {},
            newPicoDataBytes: croqui.writeToBuffer(),
          ));
        };

        await tester.pumpWidget(
          MaterialApp(
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: datasetRepo,
              syncService: testSyncService,
            ),
          ),
        );
        await tester.pump();

        final pageContext = tester.element(find.byType(Scaffold).first);

        // Abre o diálogo de conexão passando o mock client e syncService
        mostrarDialogConexao(
          pageContext,
          datasetRepo,
          client: ClienteHttpAresta.paraTestes(mockHttpClient),
          syncService: testSyncService,
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.text('CONECTAR'), findsOneWidget);

        // Digita a URL do servidor
        await tester.enterText(find.byType(TextField), 'http://editor.local:8000');
        await tester.pump();

        // Clica em CONECTAR
        await tester.tap(find.text('CONECTAR'));
        await tester.pump();

        for (int i = 0; i < 100; i++) {
          await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
          await tester.pump(const Duration(milliseconds: 100));
          if (find.text('Conectar Editor').evaluate().isEmpty) {
            break;
          }
        }

        // O diálogo deve ter sido fechado
        expect(find.text('Conectar Editor'), findsNothing);

        // O controlador de navegação deve ter aberto o PicoNode automaticamente
        final controller = TreeNavigationWrapper.currentTreeController;
        expect(controller?.currentNode, isA<PicoNode>());
        expect((controller?.currentNode as PicoNode).cragId, equals('pico_unico'));

        // Desativa modo experimental para cancelar timers periódicos de contagem regressiva e de reconexão
        await configService.nukeExperimentalData();
        await tester.pump(const Duration(seconds: 5));
      },
    );

    testWidgets(
      'ao conectar com sucesso com múltiplos croquis, deve fechar diálogo e navegar para BrowseNode automaticamente',
      (WidgetTester tester) async {
        final indice = Indice();
        indice.croquis.add(
          ResumoCroqui(
            id: 'pico_1',
            nome: 'Pedra 1',
            caminhoRelativo: 'pico_1.binarypb',
          ),
        );
        indice.croquis.add(
          ResumoCroqui(
            id: 'pico_2',
            nome: 'Pedra 2',
            caminhoRelativo: 'pico_2.binarypb',
          ),
        );

        final mockHttpClient = ClienteHttpFake.comRequisicao((request) async {
          if (request.url.path.endsWith('indice.binarypb')) {
            return http.Response.bytes(indice.writeToBuffer(), 200);
          }
          return http.Response('Not Found', 404);
        });

        final testSyncService = SyncService(
          datasetRepository: datasetRepo,
          client: ClienteHttpAresta.paraTestes(mockHttpClient),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: datasetRepo,
              syncService: testSyncService,
            ),
          ),
        );
        await tester.pump();

        final pageContext = tester.element(find.byType(Scaffold).first);

        mostrarDialogConexao(
          pageContext,
          datasetRepo,
          client: ClienteHttpAresta.paraTestes(mockHttpClient),
          syncService: testSyncService,
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        await tester.enterText(find.byType(TextField), 'http://editor.local:8000');
        await tester.pump();

        await tester.tap(find.text('CONECTAR'));
        await tester.pump();

        for (int i = 0; i < 100; i++) {
          await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
          await tester.pump(const Duration(milliseconds: 100));
          if (find.text('Conectar Editor').evaluate().isEmpty) {
            break;
          }
        }

        expect(find.text('Conectar Editor'), findsNothing);

        final controller = TreeNavigationWrapper.currentTreeController;
        expect(controller?.currentNode, isA<BrowseNode>());

        await configService.nukeExperimentalData();
        await tester.pump(const Duration(seconds: 5));
      },
    );

    testWidgets(
      'ao clicar em CANCELAR, deve fechar diálogo sem navegar nem conectar',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: datasetRepo,
              syncService: SyncService(datasetRepository: datasetRepo),
            ),
          ),
        );
        await tester.pump();

        final pageContext = tester.element(find.byType(Scaffold).first);

        mostrarDialogConexao(pageContext, datasetRepo);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.text('Conectar Editor'), findsOneWidget);

        await tester.tap(find.text('CANCELAR'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('Conectar Editor'), findsNothing);
        expect(configService.isExperimentalMode.value, isFalse);
      },
    );

    testWidgets(
      'ao clicar em ESCANEAR QR CODE, tela do scanner deve abrir no Root Navigator cobrindo o diálogo',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: datasetRepo,
              syncService: SyncService(datasetRepository: datasetRepo),
            ),
          ),
        );
        await tester.pump();

        final pageContext = tester.element(find.byType(Scaffold).first);

        mostrarDialogConexao(
          pageContext,
          datasetRepo,
          construtorScannerQr: (context) => const Scaffold(
            body: Center(child: Text('TELA SCANNER SIMULADA')),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.text('Conectar Editor'), findsOneWidget);

        await tester.tap(find.text('ESCANEAR QR CODE'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('TELA SCANNER SIMULADA'), findsOneWidget);

        // A rota do diálogo deve ter sido sobreposta (isCurrent == false) e estar no mesmo Navigator raiz
        final elementoDialogo = tester.element(find.text('Conectar Editor'));
        final rotaDialogo = ModalRoute.of(elementoDialogo);
        expect(rotaDialogo?.isCurrent, isFalse);

        final elementoScanner = tester.element(find.text('TELA SCANNER SIMULADA'));
        final rotaScanner = ModalRoute.of(elementoScanner);
        expect(rotaScanner?.isCurrent, isTrue);
        expect(rotaScanner?.navigator, equals(rotaDialogo?.navigator));
      },
    );

    testWidgets(
      'ao cancelar o scanner sem ler QR Code, deve retornar ao diálogo mantendo texto prévio inalterado',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: datasetRepo,
              syncService: SyncService(datasetRepository: datasetRepo),
            ),
          ),
        );
        await tester.pump();

        final pageContext = tester.element(find.byType(Scaffold).first);

        mostrarDialogConexao(
          pageContext,
          datasetRepo,
          construtorScannerQr: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(null),
                child: const Text('CANCELAR SCANNER'),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        await tester.enterText(find.byType(TextField), 'http://url-digitada-previamente.local');
        await tester.pump();

        await tester.tap(find.text('ESCANEAR QR CODE'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('CANCELAR SCANNER'), findsOneWidget);

        await tester.tap(find.text('CANCELAR SCANNER'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('Conectar Editor'), findsOneWidget);
        expect(
          find.widgetWithText(TextField, 'http://url-digitada-previamente.local'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'ao escanear QR Code com sucesso, deve auto-conectar e navegar automaticamente para o croqui',
      (WidgetTester tester) async {
        final indice = Indice();
        indice.croquis.add(
          ResumoCroqui(
            id: 'pico_qr_sucesso',
            nome: 'Pedra do QR',
            caminhoRelativo: 'pico_qr_sucesso.binarypb',
          ),
        );

        final croqui = Croqui(id: 'pico_qr_sucesso', nome: 'Pedra do QR');
        croqui.picos.add(Pico(nome: 'Pedra do QR'));

        final mockHttpClient = ClienteHttpFake.comRequisicao((request) async {
          if (request.url.path.endsWith('indice.binarypb')) {
            return http.Response.bytes(indice.writeToBuffer(), 200);
          } else if (request.url.path.endsWith('pico_qr_sucesso.binarypb')) {
            return http.Response.bytes(croqui.writeToBuffer(), 200);
          }
          return http.Response('Not Found', 404);
        });

        final testSyncService = SyncService(
          datasetRepository: datasetRepo,
          client: ClienteHttpAresta.paraTestes(mockHttpClient),
        );
        testSyncService.executorIsolateDownload = (entryPoint, args) async {
          args.sendPort.send(DownloadIsolateResult(
            filesToDelete: [],
            filesToRename: {},
            newPicoDataBytes: croqui.writeToBuffer(),
          ));
        };

        await tester.pumpWidget(
          MaterialApp(
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: datasetRepo,
              syncService: testSyncService,
            ),
          ),
        );
        await tester.pump();

        final pageContext = tester.element(find.byType(Scaffold).first);

        mostrarDialogConexao(
          pageContext,
          datasetRepo,
          client: ClienteHttpAresta.paraTestes(mockHttpClient),
          syncService: testSyncService,
          construtorScannerQr: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).pop('http://editor.local:8000'),
                child: const Text('SIMULAR LEITURA QR'),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        await tester.tap(find.text('ESCANEAR QR CODE'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('SIMULAR LEITURA QR'), findsOneWidget);

        // Dispara a leitura do QR Code -> deve exibir confirmação explícita antes de conectar
        await tester.tap(find.text('SIMULAR LEITURA QR'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump();

        expect(
          find.byKey(const Key('btn_confirmar_previa_experimental')),
          findsOneWidget,
        );
        await tester.tap(
          find.byKey(const Key('btn_confirmar_previa_experimental')),
        );
        await tester.pump();

        for (int i = 0; i < 100; i++) {
          await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
          await tester.pump(const Duration(milliseconds: 100));
          if (find.text('Conectar Editor').evaluate().isEmpty) {
            break;
          }
        }

        // Diálogo deve ter sido fechado automaticamente pela auto-conexão
        expect(find.text('Conectar Editor'), findsNothing);

        final controller = TreeNavigationWrapper.currentTreeController;
        expect(controller?.currentNode, isA<PicoNode>());
        expect((controller?.currentNode as PicoNode).cragId, equals('pico_qr_sucesso'));

        await configService.nukeExperimentalData();
        await tester.pump(const Duration(seconds: 5));
      },
    );

    testWidgets(
      'ao escanear QR Code quando servidor falha, deve tentar auto-conectar e manter diálogo aberto com a URL no campo',
      (WidgetTester tester) async {
        final mockHttpClient = ClienteHttpFake.comRequisicao((request) async {
          return http.Response('Server Error', 500);
        });

        final testSyncService = SyncService(
          datasetRepository: datasetRepo,
          client: ClienteHttpAresta.paraTestes(mockHttpClient),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: datasetRepo,
              syncService: testSyncService,
            ),
          ),
        );
        await tester.pump();

        final pageContext = tester.element(find.byType(Scaffold).first);

        mostrarDialogConexao(
          pageContext,
          datasetRepo,
          client: ClienteHttpAresta.paraTestes(mockHttpClient),
          syncService: testSyncService,
          construtorScannerQr: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).pop('http://editor.falha.local:8000'),
                child: const Text('SIMULAR QR FALHA'),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        await tester.tap(find.text('ESCANEAR QR CODE'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        await tester.tap(find.text('SIMULAR QR FALHA'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump();
        await tester.tap(
          find.byKey(const Key('btn_confirmar_previa_experimental')),
        );
        await tester.pump();

        for (int i = 0; i < 20; i++) {
          await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
          await tester.pump(const Duration(milliseconds: 50));
        }

        // Diálogo deve permanecer aberto e a URL escaneada deve estar no campo
        expect(find.text('Conectar Editor'), findsOneWidget);
        expect(
          find.widgetWithText(TextField, 'http://editor.falha.local:8000'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'buildEditorCard renderiza nos 5 idiomas sem overflow em telas estreitas (320px e 412px) nos modos oficial e experimental',
      (WidgetTester tester) async {
        addTearDown(() {
          ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        for (final larguraLogica in const <double>[320, 412]) {
          tester.view.devicePixelRatio = 1.0;
          tester.view.physicalSize = Size(larguraLogica, 915);

          await tester.pumpWidget(
            TranslationProvider(
              child: MaterialApp(
                theme: ThemeData.dark().copyWith(
                  extensions: const [AppColors.dark],
                ),
                home: Scaffold(
                  body: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Builder(
                        builder: (ctx) => buildEditorCard(
                          context: ctx,
                          datasetRepo: datasetRepo,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );

          for (final modoExperimental in const <bool>[false, true]) {
            configService.isExperimentalMode.value = modoExperimental;
            for (final idioma in IdiomaApp.values) {
              await ControladorIdiomaApp.instancia.definirIdioma(idioma);
              await tester.pumpAndSettle();
              expect(
                tester.takeException(),
                isNull,
                reason:
                    'Overflow em largura=${larguraLogica}px, experimental=$modoExperimental, idioma=${idioma.codigoIso}',
              );
            }
          }
        }
      },
    );

    testWidgets(
      'prévia de bloqueio duro abre AppVersionHardBlockScreen no Root Navigator e botão Voltar fecha a prévia mantendo SettingsNode',
      (WidgetTester tester) async {
        datasetRepo.activeDataset.value = TopoDataset(
          availablePicos: [],
          downloadedPicos: [],
        );
        configService.isExperimentalMode.value = true;
        final tree = TreeNavigationController()
          ..navigateTo(const SettingsNode(HomeNode()));

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: datasetRepo,
              syncService: SyncService(datasetRepository: datasetRepo),
              treeController: tree,
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        final botaoPrevia = find.byIcon(Icons.system_update_rounded);
        await tester.scrollUntilVisible(botaoPrevia, 200);
        await tester.pump(const Duration(milliseconds: 300));

        await tester.tap(botaoPrevia);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(AppVersionHardBlockScreen), findsOneWidget);
        expect(tree.currentNode, isA<SettingsNode>());

        // 1. Botão Voltar do sistema fecha apenas a prévia no Root Navigator
        await tester.binding.handlePopRoute();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump();
        expect(find.byType(AppVersionHardBlockScreen), findsNothing);
        expect(tree.currentNode, isA<SettingsNode>());

        // 2. Reabre e fecha pelo botão de ação da tela de bloqueio
        await tester.tap(botaoPrevia);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump();
        expect(find.byType(AppVersionHardBlockScreen), findsOneWidget);

        await tester.tap(find.byType(FilledButton));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump();
        expect(find.byType(AppVersionHardBlockScreen), findsNothing);
        expect(tree.currentNode, isA<SettingsNode>());
      },
    );

    testWidgets(
      'QRScannerPage nas Configurações roteia links oficiais aresta.cc direto para DeepLinkNavigatorService e cancela prévia quando confirmação é recusada',
      (WidgetTester tester) async {
        final picoOficial = Pico()..nome = 'Pedra Oficial QR';
        final croquiOficial = Croqui()
          ..id = 'br_mg_igarape_pedra_grande'
          ..uid = 'pQ9mRt2Kx1Vw8L'
          ..picos.add(picoOficial);
        datasetRepo.activeDataset.value = TopoDataset(
          picosBaixados: [
            {
              'id': 'br_mg_igarape_pedra_grande',
              'data': {'pico': picoOficial, 'croqui': croquiOficial},
            },
          ],
          picosDisponiveis: [],
        );

        final testSyncService = SyncService(datasetRepository: datasetRepo);
        var urlRetornadaScanner = 'http://192.168.1.50:8156';

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: datasetRepo,
              syncService: testSyncService,
            ),
          ),
        );
        await tester.pump();

        final pageContext = tester.element(find.byType(Scaffold).first);

        mostrarDialogConexao(
          pageContext,
          datasetRepo,
          syncService: testSyncService,
          construtorScannerQr: (ctx) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.of(ctx).pop(urlRetornadaScanner),
                child: const Text('LER QR'),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        // 1. Escaneia servidor experimental mas RECUSA a confirmação -> mantém modo oficial e URL preenchida
        await tester.tap(find.text('ESCANEAR QR CODE'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(find.text('LER QR'));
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

        expect(configService.isExperimentalMode.value, isFalse);
        expect(find.text('Conectar Editor'), findsOneWidget);
        expect(
          find.widgetWithText(TextField, 'http://192.168.1.50:8156'),
          findsOneWidget,
        );

        // 2. Escaneia QR Code oficial aresta.cc -> fecha diálogo sem pedir confirmação experimental e abre PicoNode oficial
        urlRetornadaScanner = 'https://aresta.cc/q/pQ9mRt2Kx1Vw8L';
        await tester.tap(find.text('ESCANEAR QR CODE'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(find.text('LER QR'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(milliseconds: 300));

        expect(configService.isExperimentalMode.value, isFalse);
        expect(find.text('Conectar Editor'), findsNothing);
        expect(
          find.byKey(const Key('btn_confirmar_previa_experimental')),
          findsNothing,
        );
        expect(
          TreeNavigationWrapper.currentTreeController?.currentNode,
          isA<PicoNode>(),
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'QRScannerPage sem TreeNavigationWrapper montado constrói DeepLinkNavigatorService autônomo e buildEditorCard reativa dados experimentais em disco',
      (WidgetTester tester) async {
        final picoOficial = Pico()..nome = 'Pedra QR Isolada';
        final croquiOficial = Croqui()
          ..id = 'br_mg_igarape_pedra_isolada'
          ..uid = 'zK8mRt2Kx1Vw9Q'
          ..picos.add(picoOficial);
        datasetRepo.activeDataset.value = TopoDataset(
          picosBaixados: [
            {
              'id': 'br_mg_igarape_pedra_isolada',
              'data': {'pico': picoOficial, 'croqui': croquiOficial},
            },
          ],
          picosDisponiveis: [],
        );

        // Prepara índice experimental persistido em disco (síncrono no FakeAsync)
        final arquivoIndiceExp = File(
          '${tempDir.path}/editor/experimental/indice.binarypb',
        );
        arquivoIndiceExp.parent.createSync(recursive: true);
        final indiceExp = Indice()
          ..croquis.add(
            ResumoCroqui(
              id: 'br_mg_igarape_pedra_isolada',
              nome: 'Pedra QR Isolada',
              caminhoRelativo: 'br_mg_igarape_pedra_isolada.binarypb',
            ),
          );
        arquivoIndiceExp.writeAsBytesSync(indiceExp.writeToBuffer());

        var repoAtivo = datasetRepo;
        late StateSetter atualizarEstadoPai;

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: StatefulBuilder(
              builder: (ctx, setStatePai) {
                atualizarEstadoPai = setStatePai;
                return Scaffold(
                  body: SingleChildScrollView(
                    child: buildEditorCard(
                      context: ctx,
                      datasetRepo: repoAtivo,
                    ),
                  ),
                );
              },
            ),
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(find.text('REATIVAR MODO EXPERIMENTAL'), findsOneWidget);

        // Troca a instância de EditorDeCroqui/DatasetRepository para exercitar didUpdateWidget
        final novoConfig = EditorDeCroqui();
        final novoRepo = DatasetRepository(editorDeCroqui: novoConfig);
        novoRepo.activeDataset.value = datasetRepo.activeDataset.value;
        atualizarEstadoPai(() {
          repoAtivo = novoRepo;
        });
        await tester.pump();
        await tester.pump();
        expect(find.text('REATIVAR MODO EXPERIMENTAL'), findsOneWidget);

        // Escaneia QR Code oficial aresta.cc fora do TreeNavigationWrapper (fallback de DeepLinkNavigatorService)
        final lancadorUrlFake = PlataformaLancadorUrlFake();
        UrlLauncherPlatform.instance = lancadorUrlFake;
        final ctxIsolado = tester.element(find.byType(Scaffold).first);
        final testSyncService = SyncService(datasetRepository: novoRepo);
        mostrarDialogConexao(
          ctxIsolado,
          novoRepo,
          syncService: testSyncService,
          construtorScannerQr: (ctx) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () =>
                    Navigator.of(ctx).pop('https://aresta.cc/q/zK8mRt2Kx1Vw9Q'),
                child: const Text('LER QR ISOLADO'),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        // Toca no link de ajuda "Como funciona o Editor Desktop? Saiba mais" dentro do diálogo de conexão
        await tester.tap(
          find.text('Como funciona o Editor Desktop? Saiba mais'),
        );
        await tester.pump();
        expect(
          lancadorUrlFake.urlsAbertas,
          contains('https://arestaclimb.com/editor'),
        );

        await tester.tap(find.text('ESCANEAR QR CODE'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(find.text('LER QR ISOLADO'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump();
        expect(find.text('Conectar Editor'), findsNothing);

        // Toca em REATIVAR MODO EXPERIMENTAL e aguarda conclusão de datasetRepo.init() + SnackBar
        await tester.tap(find.text('REATIVAR MODO EXPERIMENTAL'));
        for (var i = 0;
            i < 40 &&
                find
                    .text('Reativando dados experimentais locais...')
                    .evaluate()
                    .isEmpty;
            i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)),
          );
          await tester.pump(const Duration(milliseconds: 50));
        }
        expect(novoConfig.isExperimentalMode.value, isTrue);
        expect(
          find.text('Reativando dados experimentais locais...'),
          findsOneWidget,
        );

        await tester.runAsync(() => novoConfig.nukeExperimentalData());
        await tester.pump(const Duration(seconds: 5));

        // Exercita seleção explícita da opção Tema Escuro, Tema Claro e alternância do Switch manual/automático
        ThemeController().setThemeMode(ThemeMode.system);
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: Scaffold(
              body: Builder(builder: (ctx) => buildThemeSelectionCard(ctx)),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Alterna Switch de automático -> manual (dark), exibe estado não selecionado (light) e volta para automático
        await tester.tap(find.byType(Switch));
        await tester.pumpAndSettle();
        expect(ThemeController().themeMode.value, equals(ThemeMode.dark));

        ThemeController().setThemeMode(ThemeMode.light);
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Icons.dark_mode));
        await tester.pumpAndSettle();
        expect(ThemeController().themeMode.value, equals(ThemeMode.dark));

        await tester.tap(find.byType(Switch));
        await tester.pumpAndSettle();
        expect(ThemeController().themeMode.value, equals(ThemeMode.system));
      },
    );
  });
}

