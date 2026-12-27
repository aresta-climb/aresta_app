// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:frontend/widgets/carrossel_picos_proximos.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/http/sync_isolate.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/aresta_api/proto/generated/indice.pb.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/services/dataset/modelos/metadados_indice.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/view/function_library/funcoes_home.dart';
import 'package:frontend/view/view_models/home_view_model.dart';
import 'package:http/http.dart' as http;
import '../fakes/cliente_http_fake.dart';
import '../fakes/fabrica_servicos_reais_teste.dart';
import '../fakes/geolocator_platform_fake.dart';
import '../fakes/telemetria_service_fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('CarrosselPicosProximos - Carrossel de Picos Próximos', () {
    late GeolocatorPlatformFake mockGeolocator;
    late SyncService syncService;
    late Future<void> Function() limparSync;
    late Directory tempDir;
    late Map<String, dynamic> picoA;
    late Map<String, dynamic> picoB;
    late DatasetRepository datasetRepo;
    late HomeViewModel viewModel;
    String? ultimoIdBaixado;

    setUp(() async {
      TelemetryService.instance = TelemetriaServiceFake();
      SharedPreferences.setMockInitialValues({});
      mockGeolocator = GeolocatorPlatformFake();
      GeolocatorPlatform.instance = mockGeolocator;
      ultimoIdBaixado = null;

      final bundle = await criarSyncEDatasetReaisTeste(
        prefixoDir: 'nearby_test_',
        clienteHttp: ClienteHttpFake.comRequisicao((req) async {
          return http.Response('', 304);
        }),
      );
      tempDir = bundle.dirTemp;
      datasetRepo = bundle.datasetRepo;
      syncService = bundle.syncService;
      limparSync = bundle.limpar;
      syncService.executorIsolateDownload = (_, args) async {
        final resumo = ResumoCroqui.fromBuffer(args.newResumoBytes);
        ultimoIdBaixado = resumo.id;
        args.sendPort.send(
          DownloadIsolateResult(
            filesToDelete: const [],
            filesToRename: const {},
            newPicoDataBytes: Croqui(
              id: resumo.id,
              nome: resumo.nome,
              picos: [Pico(nome: resumo.nome)],
            ).writeToBuffer(),
          ),
        );
      };
      
      picoA = <String, dynamic>{
        'id': 'pico_a',
        'nome': 'Pico A',
        'caminhoRelativo': 'picos/pico_a/pico_a.binarypb',
        'latitude': -20.01,
        'longitude': -44.01,
        'isDownloaded': false,
        'thumbnailUrl': '',
      };
      picoB = <String, dynamic>{
        'id': 'pico_b',
        'nome': 'Pico B',
        'caminhoRelativo': 'picos/pico_b/pico_b.binarypb',
        'latitude': -22.0,
        'longitude': -45.0,
        'isDownloaded': true,
        'thumbnailUrl': '',
      };

      datasetRepo.activeDataset.value = TopoDataset(
        availablePicos: [picoA, picoB],
        downloadedPicos: [picoB],
      );

      final indice = Indice();
      indice.croquis.add(
        ResumoCroqui()
          ..id = 'pico_a'
          ..nome = 'Pico A'
          ..caminhoRelativo = 'picos/pico_a/pico_a.binarypb',
      );
      indice.croquis.add(
        ResumoCroqui()
          ..id = 'pico_b'
          ..nome = 'Pico B'
          ..caminhoRelativo = 'picos/pico_b/pico_b.binarypb',
      );
      datasetRepo.indiceData.value = indice;

      viewModel = HomeViewModel(
        datasetRepo: datasetRepo,
        syncService: syncService,
      );
    });

    tearDown(() async {
      await limparSync();
    });

    testWidgets(
      'Deve obter localização do GPS, salvar no SharedPreferences e exibir picos ordenados',
      (WidgetTester tester) async {
        mockGeolocator.currentPositionResult = Position(
          latitude: -20.0,
          longitude: -44.0,
          timestamp: DateTime.now(),
          accuracy: 5.0,
          altitude: 1000.0,
          heading: 0.0,
          speed: 0.0,
          speedAccuracy: 0.0,
          altitudeAccuracy: 0.0,
          headingAccuracy: 0.0,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: NearbyCragsCarousel(viewModel: viewModel),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('MAIS PRÓXIMOS DE VOCÊ'), findsOneWidget);
        expect(find.text('PICO A'), findsWidgets);

        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getDouble('last_known_latitude'), -20.0);
        expect(prefs.getDouble('last_known_longitude'), -44.0);
      },
    );

    testWidgets(
      'Quando GPS falhar, deve utilizar coordenadas salvas no SharedPreferences como fallback',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({
          'last_known_latitude': -20.0,
          'last_known_longitude': -44.0,
        });

        mockGeolocator.currentPositionException = Exception('GPS Timeout');
        mockGeolocator.lastKnownPositionResult = null;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: NearbyCragsCarousel(viewModel: viewModel),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('PICO A'), findsWidgets);
        expect(find.byIcon(Icons.location_on), findsOneWidget);
      },
    );

    testWidgets(
      'Quando GPS estiver desligado e não houver cache no SharedPreferences, deve finalizar sem travar',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});
        mockGeolocator.isLocationServiceEnabledResult = false;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: NearbyCragsCarousel(viewModel: viewModel),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.byType(CircularProgressIndicator), findsNothing);
      },
    );

    testWidgets(
      'Quando permissão for deniedForever no init, deve tentar fallback de cache',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({
          'last_known_latitude': -20.0,
          'last_known_longitude': -44.0,
        });
        mockGeolocator.checkPermissionResult = LocationPermission.deniedForever;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: NearbyCragsCarousel(viewModel: viewModel),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('PICO A'), findsWidgets);
      },
    );

    testWidgets(
      'Quando permissão for negada, deve exibir botão e permitir tentar autorização',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});
        mockGeolocator.checkPermissionResult = LocationPermission.denied;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: NearbyCragsCarousel(viewModel: viewModel),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('Permitir Localização'), findsOneWidget);

        // Se ao clicar no botão for deniedForever, tenta fallback
        mockGeolocator.requestPermissionResult = LocationPermission.deniedForever;
        await tester.tap(find.text('Permitir Localização'));
        await tester.pumpAndSettle();

        // Se ao clicar conceder, obtém coordenadas
        mockGeolocator.requestPermissionResult = LocationPermission.always;
        mockGeolocator.currentPositionResult = Position(
          latitude: -20.0,
          longitude: -44.0,
          timestamp: DateTime.now(),
          accuracy: 5.0,
          altitude: 1000.0,
          heading: 0.0,
          speed: 0.0,
          speedAccuracy: 0.0,
          altitudeAccuracy: 0.0,
          headingAccuracy: 0.0,
        );

        await tester.tap(find.text('Permitir Localização'));
        await tester.pumpAndSettle();

        expect(find.text('PICO A'), findsWidgets);
      },
    );

    testWidgets(
      'Quando permissão for concedida mas GPS retornar null e cache vazio, não deve manter card de permissão',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});
        mockGeolocator.checkPermissionResult = LocationPermission.denied;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: NearbyCragsCarousel(viewModel: viewModel),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Permitir Localização'), findsOneWidget);

        // Usuário concede permissão, mas GPS dá erro/timeout e lastKnown é nulo
        mockGeolocator.requestPermissionResult = LocationPermission.whileInUse;
        mockGeolocator.currentPositionException = Exception('No GPS fix');
        mockGeolocator.lastKnownPositionResult = null;

        await tester.tap(find.text('Permitir Localização'));
        await tester.pumpAndSettle();

        // Não deve mais mostrar o botão nem o card de permissão negada
        expect(find.text('Permitir Localização'), findsNothing);
        expect(
          find.text(
            'Permita o acesso à localização para ver os picos mais próximos de você.',
          ),
          findsNothing,
        );
        expect(
          find.text('Aguardando sinal de GPS...'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Quando activeDataset for populado após a resolução do GPS, deve recalcular distâncias e exibir picos automaticamente',
      (WidgetTester tester) async {
        final datasetRepo = DatasetRepository.instance!;
        // Simula startup: GPS já tem fix, mas o repositório ainda está carregando do disco
        datasetRepo.activeDataset.value = null;

        mockGeolocator.currentPositionResult = Position(
          latitude: -20.0,
          longitude: -44.0,
          timestamp: DateTime.now(),
          accuracy: 5.0,
          altitude: 1000.0,
          heading: 0.0,
          speed: 0.0,
          speedAccuracy: 0.0,
          altitudeAccuracy: 0.0,
          headingAccuracy: 0.0,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: NearbyCragsCarousel(viewModel: viewModel),
            ),
          ),
        );

        // Primeiro pump: activeDataset é null -> spinner de loading
        await tester.pump();
        expect(find.byType(CircularProgressIndicator), findsOneWidget);

        // Repositório conclui a leitura em disco e notifica activeDataset
        datasetRepo.activeDataset.value = TopoDataset(
          availablePicos: [
            <String, dynamic>{
              'id': 'pico_a',
              'nome': 'Pico A',
              'caminhoRelativo': 'picos/pico_a/pico_a.binarypb',
              'latitude': -20.01,
              'longitude': -44.01,
              'isDownloaded': false,
              'thumbnailUrl': '',
            },
          ],
          downloadedPicos: [],
        );

        await tester.pumpAndSettle();

        // Deve ter recalculado as distâncias e exibido o Pico A!
        expect(find.text('PICO A'), findsWidgets);
      },
    );

    testWidgets(
      'Deve obter localização instantaneamente a partir de getLastKnownPosition do SO sem travar',
      (WidgetTester tester) async {
        mockGeolocator.lastKnownPositionResult = Position(
          latitude: -20.0,
          longitude: -44.0,
          timestamp: DateTime.now(),
          accuracy: 5.0,
          altitude: 1000.0,
          heading: 0.0,
          speed: 0.0,
          speedAccuracy: 0.0,
          altitudeAccuracy: 0.0,
          headingAccuracy: 0.0,
        );
        mockGeolocator.currentPositionException = Exception('Slow active GPS');

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: NearbyCragsCarousel(viewModel: viewModel),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('PICO A'), findsWidgets);
      },
    );

    testWidgets(
      'Deve escutar getPositionStream e atualizar os picos em tempo real quando o emulador/GPS emitir uma nova posição',
      (WidgetTester tester) async {
        mockGeolocator.lastKnownPositionResult = null;
        mockGeolocator.currentPositionException = Exception('No fix initially');

        final streamController = StreamController<Position>.broadcast();
        mockGeolocator.positionStreamOverride = streamController.stream;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: NearbyCragsCarousel(viewModel: viewModel),
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(find.text('Aguardando sinal de GPS...'), findsOneWidget);

        // Emulador emite nova posição via stream
        streamController.add(
          Position(
            latitude: -20.0,
            longitude: -44.0,
            timestamp: DateTime.now(),
            accuracy: 5.0,
            altitude: 1000.0,
            heading: 0.0,
            speed: 0.0,
            speedAccuracy: 0.0,
            altitudeAccuracy: 0.0,
            headingAccuracy: 0.0,
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('PICO A'), findsWidgets);
        expect(mockGeolocator.lastStreamSettings?.accuracy, equals(LocationAccuracy.high));
        await streamController.close();
      },
    );

    testWidgets(
      'getCurrentPosition deve ser chamado com LocationAccuracy.high para suportar emulador e satélites',
      (WidgetTester tester) async {
        mockGeolocator.lastKnownPositionResult = null;
        mockGeolocator.currentPositionResult = Position(
          latitude: -20.0,
          longitude: -44.0,
          timestamp: DateTime.now(),
          accuracy: 5.0,
          altitude: 1000.0,
          heading: 0.0,
          speed: 0.0,
          speedAccuracy: 0.0,
          altitudeAccuracy: 0.0,
          headingAccuracy: 0.0,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: NearbyCragsCarousel(viewModel: viewModel),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(mockGeolocator.lastCurrentPositionSettings?.accuracy, equals(LocationAccuracy.high));
        expect(find.text('PICO A'), findsWidgets);
      },
    );

    testWidgets(
      'Quando permissão for deniedForever ao clicar no botão, deve chamar openAppSettings',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});
        mockGeolocator.checkPermissionResult = LocationPermission.denied;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: NearbyCragsCarousel(viewModel: viewModel),
            ),
          ),
        );
        await tester.pumpAndSettle();

        mockGeolocator.requestPermissionResult = LocationPermission.deniedForever;
        await tester.tap(find.text('Permitir Localização'));
        await tester.pumpAndSettle();

        expect(mockGeolocator.openAppSettingsCalled, isTrue);
      },
    );

    testWidgets(
      'Deve disparar download do pico através do HomeViewModel.baixarPico',
      (WidgetTester tester) async {
        final sucesso = await tester.runAsync(
          () => viewModel.baixarPico('pico_a'),
        );
        expect(sucesso, isTrue);
        expect(ultimoIdBaixado, 'pico_a');
      },
    );

    testWidgets(
      'Deve abrir pico baixado diretamente ao tocar no card salvo',
      (WidgetTester tester) async {
        mockGeolocator.currentPositionResult = Position(
          latitude: -22.0,
          longitude: -45.0,
          timestamp: DateTime.now(),
          accuracy: 5.0,
          altitude: 1000.0,
          heading: 0.0,
          speed: 0.0,
          speedAccuracy: 0.0,
          altitudeAccuracy: 0.0,
          headingAccuracy: 0.0,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: NearbyCragsCarousel(viewModel: viewModel),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Toca no Pico B (que está marcado como isDownloaded)
        expect(find.text('PICO B'), findsWidgets);
        await tester.tap(find.text('PICO B').first);
        await tester.pump();
      },
    );

    testWidgets(
      'Deve limitar a exibição a no máximo 6 picos mais próximos quando houver mais de 6 disponíveis',
      (WidgetTester tester) async {
        final datasetRepo = DatasetRepository.instance!;
        // Cria 8 picos com distâncias progressivas a partir de (-20.0, -44.0)
        final picosVariados = List.generate(8, (i) {
          return <String, dynamic>{
            'id': 'pico_$i',
            'nome': 'Pico $i',
            'caminhoRelativo': 'picos/pico_$i/pico_$i.binarypb',
            'latitude': -20.0 + (i * 0.1),
            'longitude': -44.0 + (i * 0.1),
            'isDownloaded': false,
            'thumbnailUrl': '',
          };
        });

        datasetRepo.activeDataset.value = TopoDataset(
          availablePicos: picosVariados,
          downloadedPicos: [],
        );

        mockGeolocator.currentPositionResult = Position(
          latitude: -20.0,
          longitude: -44.0,
          timestamp: DateTime.now(),
          accuracy: 5.0,
          altitude: 1000.0,
          heading: 0.0,
          speed: 0.0,
          speedAccuracy: 0.0,
          altitudeAccuracy: 0.0,
          headingAccuracy: 0.0,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: NearbyCragsCarousel(viewModel: viewModel),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Deve conter os 6 primeiros picos mais próximos (Pico 0 a 5)
        // e NÃO deve conter o 7º e 8º (Pico 6 e 7)
        final picosExibidos = viewModel.picosProximos;
        expect(picosExibidos.length, equals(6));
        expect(picosExibidos.map((p) => p.id).toList(), equals([
          'pico_0',
          'pico_1',
          'pico_2',
          'pico_3',
          'pico_4',
          'pico_5',
        ]));
      },
    );

    testWidgets(
      'Não deve repetir picos nem exibir card VER MAIS -> quando houver até 6 picos disponíveis',
      (WidgetTester tester) async {
        final datasetRepo = DatasetRepository.instance!;
        final picos = List.generate(6, (i) {
          return <String, dynamic>{
            'id': 'pico_finito_$i',
            'nome': 'Pico Finito $i',
            'caminhoRelativo': 'picos/pico_finito_$i/pico_finito_$i.binarypb',
            'latitude': -20.0 + (i * 0.05),
            'longitude': -44.0 + (i * 0.05),
            'isDownloaded': false,
            'thumbnailUrl': '',
          };
        });

        datasetRepo.activeDataset.value = TopoDataset(
          availablePicos: picos,
          downloadedPicos: [],
        );

        mockGeolocator.currentPositionResult = Position(
          latitude: -20.0,
          longitude: -44.0,
          timestamp: DateTime.now(),
          accuracy: 5.0,
          altitude: 1000.0,
          heading: 0.0,
          speed: 0.0,
          speedAccuracy: 0.0,
          altitudeAccuracy: 0.0,
          headingAccuracy: 0.0,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: NearbyCragsCarousel(viewModel: viewModel),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('PICO FINITO 0'), findsOneWidget);

        final listViewFinder = find.byType(ListView);
        final listView = tester.widget<ListView>(listViewFinder);
        expect(listView.childrenDelegate.estimatedChildCount, equals(6));

        await tester.drag(listViewFinder, const Offset(-2500, 0));
        await tester.pumpAndSettle();

        expect(find.text('PICO FINITO 5'), findsOneWidget);
        expect(find.text('PICO FINITO 0'), findsNothing);
        expect(find.text('VER MAIS'), findsNothing);
      },
    );

    testWidgets(
      'Deve exibir os top 6 picos sem repetição seguidos pelo card VER MAIS -> na 7ª posição e acionar onVerMais ao tocar',
      (WidgetTester tester) async {
        final datasetRepo = DatasetRepository.instance!;
        final picos = List.generate(8, (i) {
          return <String, dynamic>{
            'id': 'pico_mais_$i',
            'nome': 'Pico Mais $i',
            'caminhoRelativo': 'picos/pico_mais_$i/pico_mais_$i.binarypb',
            'latitude': -20.0 + (i * 0.05),
            'longitude': -44.0 + (i * 0.05),
            'isDownloaded': false,
            'thumbnailUrl': '',
          };
        });

        datasetRepo.activeDataset.value = TopoDataset(
          availablePicos: picos,
          downloadedPicos: [],
        );

        mockGeolocator.currentPositionResult = Position(
          latitude: -20.0,
          longitude: -44.0,
          timestamp: DateTime.now(),
          accuracy: 5.0,
          altitude: 1000.0,
          heading: 0.0,
          speed: 0.0,
          speedAccuracy: 0.0,
          altitudeAccuracy: 0.0,
          headingAccuracy: 0.0,
        );

        bool verMaisAcionado = false;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: NearbyCragsCarousel(
                viewModel: viewModel,
                onVerMais: () {
                  verMaisAcionado = true;
                },
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        final listViewFinder = find.byType(ListView);
        final listView = tester.widget<ListView>(listViewFinder);
        expect(listView.childrenDelegate.estimatedChildCount, equals(7));

        await tester.drag(listViewFinder, const Offset(-2500, 0));
        await tester.pumpAndSettle();

        expect(find.text('VER MAIS'), findsOneWidget);
        expect(find.text('PICO MAIS 0'), findsNothing);

        await tester.tap(find.text('VER MAIS'));
        await tester.pumpAndSettle();

        expect(verMaisAcionado, isTrue);
      },
    );

    testWidgets(
      'didUpdateWidget transfere ouvinte e propaga última localização conhecida ao trocar HomeViewModel',
      (WidgetTester tester) async {
        mockGeolocator.currentPositionResult = Position(
          latitude: -20.0,
          longitude: -44.0,
          timestamp: DateTime.now(),
          accuracy: 5.0,
          altitude: 1000.0,
          heading: 0.0,
          speed: 0.0,
          speedAccuracy: 0.0,
          altitudeAccuracy: 0.0,
          headingAccuracy: 0.0,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: NearbyCragsCarousel(
                key: const ValueKey('carrossel_swap'),
                viewModel: viewModel,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('PICO A'), findsWidgets);

        final outroRepo = DatasetRepository(editorDeCroqui: EditorDeCroqui());
        outroRepo.activeDataset.value = TopoDataset(
          availablePicos: [
            <String, dynamic>{
              'id': 'pico_novo_vm',
              'nome': 'Pico Novo VM',
              'caminhoRelativo': 'picos/pico_novo_vm/compilado.binarypb',
              'latitude': -20.02,
              'longitude': -44.02,
              'isDownloaded': false,
              'thumbnailUrl': '',
            },
          ],
          downloadedPicos: const [],
        );
        final novoViewModel = HomeViewModel(
          datasetRepo: outroRepo,
          syncService: syncService,
        );
        addTearDown(novoViewModel.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: NearbyCragsCarousel(
                key: const ValueKey('carrossel_swap'),
                viewModel: novoViewModel,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('PICO NOVO VM'), findsWidgets);
      },
    );

    testWidgets(
      'Ao tocar em um card do carrossel de picos próximos, registra telemetria com origem home_picos_proximos e detalhe offline',
      (WidgetTester tester) async {
        final mockTelemetry = TelemetriaServiceFake();
        TelemetryService.instance = mockTelemetry;

        final croquiB = Croqui(
          id: 'pico_b',
          nome: 'Pico B',
          picos: [Pico(nome: 'Pico B')],
        );
        final dirB = Directory('${tempDir.path}/downloads/pico_b')
          ..createSync(recursive: true);
        File('${dirB.path}/compilado.binarypb')
            .writeAsBytesSync(croquiB.writeToBuffer());

        mockGeolocator.currentPositionResult = Position(
          latitude: -22.0,
          longitude: -45.0,
          timestamp: DateTime.now(),
          accuracy: 5.0,
          altitude: 1000.0,
          heading: 0.0,
          speed: 0.0,
          speedAccuracy: 0.0,
          altitudeAccuracy: 0.0,
          headingAccuracy: 0.0,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: NearbyCragsCarousel(viewModel: viewModel),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.runAsync(() async {
          await tester.tap(find.text('PICO B').first);
          await Future<void>.delayed(const Duration(milliseconds: 50));
        });
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(
          mockTelemetry.recordedParams['acao_croqui']?['origem'],
          equals('home_picos_proximos'),
        );
        expect(
          mockTelemetry.recordedParams['acao_croqui']?['detalhe'],
          equals('offline'),
        );
      },
    );
  });

  group('NearbyCragsCarousel e funcoes_home - Testes Unitários de Funções Puras', () {
    test('formatarDistanciaKm deve formatar distâncias menores que 1 km em metros inteiros', () {
      expect(formatarDistanciaKm(0), equals('0 m'));
      expect(formatarDistanciaKm(0.3504), equals('350 m'));
      expect(formatarDistanciaKm(0.9994), equals('999 m'));
    });

    test('formatarDistanciaKm deve formatar distâncias iguais ou maiores que 1 km com 1 casa decimal', () {
      expect(formatarDistanciaKm(1.0), equals('1.0 km'));
      expect(formatarDistanciaKm(2.45), equals('2.5 km'));
      expect(formatarDistanciaKm(15.432), equals('15.4 km'));
    });

    test('calcularPicosMaisProximos deve filtrar picos sem coordenadas', () {
      const picos = [
        ResumoPico(id: '1', nome: 'Sem Lat', local: '', longitude: -44.0),
        ResumoPico(id: '2', nome: 'Sem Long', local: '', latitude: -20.0),
        ResumoPico(id: '3', nome: 'Sem Ambas', local: ''),
        ResumoPico(id: '4', nome: 'Com Ambas', local: '', latitude: -20.0, longitude: -44.0),
      ];

      final resultado = calcularPicosMaisProximos(
        userLat: -20.0,
        userLon: -44.0,
        picosDisponiveis: picos,
      );

      expect(resultado.length, equals(1));
      expect(resultado.first.id, equals('4'));
    });

    test('calcularPicosMaisProximos deve ordenar por distância crescente e limitar a 6 itens por padrão', () {
      final picos = List.generate(10, (i) {
        return ResumoPico(
          id: 'pico_$i',
          nome: 'Pico $i',
          local: 'Local $i',
          latitude: -20.0 + (i * 0.1),
          longitude: -44.0 + (i * 0.1),
        );
      });

      final resultado = calcularPicosMaisProximos(
        userLat: -20.0,
        userLon: -44.0,
        picosDisponiveis: picos,
      );

      expect(resultado.length, equals(6));
      expect(resultado.map((p) => p.id).toList(), equals([
        'pico_0',
        'pico_1',
        'pico_2',
        'pico_3',
        'pico_4',
        'pico_5',
      ]));

      // Valida que as distâncias calculadas estão em ordem estritamente crescente
      for (int i = 0; i < resultado.length - 1; i++) {
        expect(resultado[i].distanciaKm, lessThanOrEqualTo(resultado[i + 1].distanciaKm));
      }
    });

    test('calcularPicosMaisProximos com limite customizado deve respeitar o limite passado', () {
      final picos = List.generate(5, (i) {
        return ResumoPico(
          id: 'pico_$i',
          nome: 'Pico $i',
          local: 'Local $i',
          latitude: -20.0 + (i * 0.1),
          longitude: -44.0 + (i * 0.1),
        );
      });

      final resultado = calcularPicosMaisProximos(
        userLat: -20.0,
        userLon: -44.0,
        picosDisponiveis: picos,
        limite: 3,
      );

      expect(resultado.length, equals(3));
    });

    test('calcularPicosMaisProximos com lista vazia deve retornar lista vazia', () {
      final resultado = calcularPicosMaisProximos(
        userLat: -20.0,
        userLon: -44.0,
        picosDisponiveis: const [],
      );

      expect(resultado, isEmpty);
    });

    test('calcularPicosMaisProximos aceita List<MetadadosIndice> diretamente', () {
      final picos = [
        MetadadosIndice(
          id: 'pico_perto',
          nome: 'Pico Perto',
          caminhoRelativo: 'sp_perto/compilado.binarypb',
          localizacao: Coordenada(latitude: -200100000, longitude: -440100000),
        ),
        MetadadosIndice(
          id: 'pico_longe',
          nome: 'Pico Longe',
          caminhoRelativo: 'sp_longe/compilado.binarypb',
          localizacao: Coordenada(latitude: -210000000, longitude: -450000000),
        ),
        MetadadosIndice(
          id: 'pico_sem_loc',
          nome: 'Pico Sem Loc',
          caminhoRelativo: 'sp_sem/compilado.binarypb',
        ),
      ];

      final resultado = calcularPicosMaisProximos(
        userLat: -20.0,
        userLon: -44.0,
        picosDisponiveis: picos,
      );

      expect(resultado.length, equals(2));
      expect(resultado.first.id, equals('pico_perto'));
      expect(resultado.last.id, equals('pico_longe'));
      expect(resultado.first.distanciaKm, lessThan(resultado.last.distanciaKm));
    });

    test('PicoProximo expõe latitude, longitude (Map, objeto e fallback) e copyWith', () {
      const deMapa = PicoProximo(
        pico: {'id': 'p1', 'nome': 'Pico Mapa', 'latitude': -20.5, 'longitude': -44.2},
        distanciaKm: 12.0,
        duracaoMinutos: 25,
      );
      expect(deMapa.latitude, -20.5);
      expect(deMapa.longitude, -44.2);

      final deResumo = PicoProximo(
        pico: const ResumoPico(
          id: 'p2',
          nome: 'Pico Resumo',
          local: 'MG',
          latitude: -19.1,
          longitude: -43.9,
        ),
        distanciaKm: 5.0,
      );
      expect(deResumo.latitude, -19.1);
      expect(deResumo.longitude, -43.9);

      const semCoords = PicoProximo(pico: 'invalido', distanciaKm: 1.0);
      expect(semCoords.latitude, isNull);
      expect(semCoords.longitude, isNull);

      final copiado = deMapa.copyWith(distanciaKm: 3.5, duracaoMinutos: 10);
      expect(copiado.id, 'p1');
      expect(copiado.distanciaKm, 3.5);
      expect(copiado.duracaoMinutos, 10);
      final copiadoPadrao = deMapa.copyWith();
      expect(copiadoPadrao.distanciaKm, 12.0);
      expect(copiadoPadrao.duracaoMinutos, 25);
    });
  });

  testWidgets(
    'NearbyCragsCarousel abre configurações do SO e recorre ao cache quando requestPermission retorna deniedForever',
    (tester) async {
      final mockGeolocator = GeolocatorPlatformFake()
        ..isLocationServiceEnabledResult = true
        ..checkPermissionResult = LocationPermission.denied
        ..requestPermissionResult = LocationPermission.denied;
      GeolocatorPlatform.instance = mockGeolocator;
      SharedPreferences.setMockInitialValues({});

      final bundle = (await tester.runAsync(
        () => criarSyncEDatasetReaisTeste(
          prefixoDir: 'carrossel_denied_forever_',
        ),
      ))!;
      addTearDown(() => bundle.limpar());
      bundle.datasetRepo.loadEmpty();
      final vm = HomeViewModel(
        datasetRepo: bundle.datasetRepo,
        syncService: bundle.syncService,
      );
      addTearDown(vm.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: NearbyCragsCarousel(viewModel: vm)),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Primeira tentativa: usuário nega temporariamente (denied)
      await tester.tap(find.text('Permitir Localização'));
      await tester.pumpAndSettle();
      expect(mockGeolocator.openAppSettingsCalled, isFalse);
      expect(find.text('Permitir Localização'), findsOneWidget);

      // 2. Segunda tentativa: usuário nega permanentemente (deniedForever) -> abre configurações do SO
      mockGeolocator.requestPermissionResult = LocationPermission.deniedForever;
      await tester.tap(find.text('Permitir Localização'));
      await tester.pumpAndSettle();

      expect(mockGeolocator.openAppSettingsCalled, isTrue);
      expect(find.text('Permitir Localização'), findsOneWidget);
    },
  );
}

