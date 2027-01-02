// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:frontend/aresta_api/proto/generated/indice.pb.dart';
import 'package:frontend/pages/home.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import '../fakes/cliente_http_fake.dart';
import '../fakes/fabrica_servicos_reais_teste.dart';
import '../fakes/telemetria_service_fake.dart';
import '../fakes/geolocator_platform_fake.dart';
import 'package:frontend/widgets/micro_badge_beta.dart';
import 'package:frontend/widgets/modal_beta_aberto.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/i18n/generated/strings.g.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/view/view_models/home_view_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DatasetRepository repo;
  late SyncService syncService;
  late Future<void> Function() limparSync;
  late GeolocatorPlatformFake mockGeolocator;
  late int chamadasIndice;
  late bool retornarAtualizacao;

  setUp(() async {
    TelemetryService.instance = TelemetriaServiceFake();
    SharedPreferences.setMockInitialValues({});
    mockGeolocator = GeolocatorPlatformFake();
    GeolocatorPlatform.instance = mockGeolocator;
    chamadasIndice = 0;
    retornarAtualizacao = false;

    final bundle = await criarSyncEDatasetReaisTeste(
      prefixoDir: 'home_page_test_',
      clienteHttp: ClienteHttpFake.comRequisicao((req) async {
        if (req.url.path.endsWith('indice.binarypb')) {
          chamadasIndice++;
          if (retornarAtualizacao) {
            return http.Response.bytes(
              Indice(croquis: const []).writeToBuffer(),
              200,
            );
          }
          return http.Response('', 304);
        }
        return http.Response('Não encontrado', 404);
      }),
    );
    repo = bundle.datasetRepo;
    syncService = bundle.syncService;
    limparSync = bundle.limpar;
  });

  tearDown(() async {
    await limparSync();
  });

  Widget createTestWidget({Function(int)? onSwitchTab}) {
    return MaterialApp(
      theme: ThemeData(
        extensions: const [AppColors.dark],
      ),
      home: HomePage(
        viewModel: HomeViewModel(
          datasetRepo: repo,
          syncService: syncService,
        ),
        onSwitchTab: onSwitchTab ?? (_) {},
      ),
    );
  }

  /// Executa pull-to-refresh e aguarda de forma determinística a conclusão real
  /// das Fases 1 e 2 do [SyncService] e a exibição do [SnackBar] esperado na árvore.
  Future<void> executarPullToRefreshEAguardarSnackBar(
    WidgetTester tester,
    String textoEsperado,
  ) async {
    final chamadasAntes = chamadasIndice;
    await tester.runAsync(() async {
      final statusConcluido = Completer<void>();

      void aoMudarStatus() {
        if (chamadasIndice > chamadasAntes &&
            syncService.syncStatus.value != SyncStatus.updating &&
            !statusConcluido.isCompleted) {
          statusConcluido.complete();
        }
      }

      syncService.syncStatus.addListener(aoMudarStatus);
      try {
        await tester.drag(
          find.byType(SingleChildScrollView),
          const Offset(0, 300),
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        aoMudarStatus();
        await statusConcluido.future.timeout(const Duration(seconds: 10));
        await syncService.tarefaMidiasEmSegundoPlano;
        for (var i = 0; i < 500; i++) {
          await tester.pump();
          if (find.text(textoEsperado).evaluate().isNotEmpty) {
            break;
          }
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      } finally {
        syncService.syncStatus.removeListener(aoMudarStatus);
      }
    });
    await tester.pump();
  }

  testWidgets(
    'HomePage pull-to-refresh quando não há croquis baixados sincroniza o catálogo',
    (tester) async {
      repo.activeDataset.value = TopoDataset(
        availablePicos: [],
        downloadedPicos: [],
      );
      retornarAtualizacao = false;

      await tester.pumpWidget(createTestWidget());
      await tester.pump();

      await executarPullToRefreshEAguardarSnackBar(
        tester,
        'Catálogo já está atualizado.',
      );

      expect(
        find.text('Catálogo já está atualizado.'),
        findsOneWidget,
      );
      expect(chamadasIndice, equals(1));
      await tester.pump(const Duration(seconds: 5));
    },
  );

  testWidgets(
    'HomePage pull-to-refresh aciona sincronização se houver croquis baixados',
    (tester) async {
      repo.activeDataset.value = TopoDataset(
        availablePicos: [],
        downloadedPicos: [
          {'id': '1', 'nome': 'Pico 1'},
        ],
      );
      retornarAtualizacao = true;

      await tester.pumpWidget(createTestWidget());
      await tester.pump();

      await executarPullToRefreshEAguardarSnackBar(
        tester,
        'Croquis foram atualizados!',
      );

      expect(find.text('Croquis foram atualizados!'), findsOneWidget);
      expect(chamadasIndice, equals(1));
      await tester.pump(const Duration(seconds: 5));
    },
  );

  testWidgets('HomePage exibe MicroBadgeBeta no cabeçalho e abre o modal ao tocar', (tester) async {
    repo.activeDataset.value = TopoDataset(availablePicos: [], downloadedPicos: []);

    await tester.pumpWidget(createTestWidget());
    await tester.pump();

    final badgeFinder = find.byType(MicroBadgeBeta);
    expect(badgeFinder, findsOneWidget);

    await tester.tap(badgeFinder);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(ModalBetaAberto), findsOneWidget);
  });

  testWidgets('HomePage exibe ARESTA CLIMB no cabeçalho e abre o modal ao tocar no texto da marca', (tester) async {
    repo.activeDataset.value = TopoDataset(availablePicos: [], downloadedPicos: []);

    await tester.pumpWidget(createTestWidget());
    await tester.pump();

    final brandFinder = find.text('ARESTA CLIMB');
    expect(brandFinder, findsOneWidget);

    final mockTelemetry = TelemetriaServiceFake();
    TelemetryService.instance = mockTelemetry;

    await tester.tap(brandFinder);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(ModalBetaAberto), findsOneWidget);
    expect(mockTelemetry.recordedEvents, contains('acao_beta_aberto'));
    final params = mockTelemetry.recordedParams['acao_beta_aberto']!;
    expect(params['acao'], 'abrir_modal_beta');
    expect(params['origem'], 'home_header');
  });

  testWidgets('HomePage mantém appbar visível após rolagem exibindo botão de perfil e sincronização', (tester) async {
    repo.activeDataset.value = TopoDataset(availablePicos: [], downloadedPicos: []);

    await tester.pumpWidget(createTestWidget());
    await tester.pump();

    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -600));
    await tester.pump();

    expect(find.text('ARESTA CLIMB'), findsOneWidget);
    expect(find.byKey(const Key('btn_home_perfil')), findsNothing);
    expect(find.byIcon(Icons.settings), findsNothing);
    expect(find.byIcon(Icons.sync), findsOneWidget);
  });

  testWidgets('HomePage aciona onSwitchTab(1) ao tocar no card VER MAIS -> do carrossel', (tester) async {
    final picos = List.generate(8, (i) {
      return <String, dynamic>{
        'id': 'pico_$i',
        'nome': 'Pico $i',
        'caminhoRelativo': 'picos/pico_$i/pico_$i.binarypb',
        'latitude': -20.0 + (i * 0.05),
        'longitude': -44.0 + (i * 0.05),
        'isDownloaded': false,
        'thumbnailUrl': '',
      };
    });

    repo.activeDataset.value = TopoDataset(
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

    int? abaSelecionada;
    await tester.pumpWidget(
      createTestWidget(
        onSwitchTab: (index) {
          abaSelecionada = index;
        },
      ),
    );
    await tester.pumpAndSettle();

    final listViewFinder = find.byType(ListView);
    await tester.drag(listViewFinder, const Offset(-2500, 0));
    await tester.pumpAndSettle();

    expect(find.text('VER MAIS'), findsOneWidget);
    await tester.tap(find.text('VER MAIS'));
    await tester.pumpAndSettle();

    expect(abaSelecionada, equals(1));
  });

  testWidgets(
    'HomePage não exibe bolha de idioma e atualiza textos reativamente ao alterar idioma pelo controlador',
    (tester) async {
      addTearDown(ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria);
      repo.activeDataset.value = TopoDataset(
        availablePicos: [],
        downloadedPicos: [],
      );

      await tester.pumpWidget(
        TranslationProvider(child: createTestWidget()),
      );
      await tester.pump();

      expect(find.byKey(const Key('bolha_idioma_home')), findsNothing);
      expect(find.text('BEM VINDO!'), findsOneWidget);

      await ControladorIdiomaApp.instancia.definirIdioma(IdiomaApp.holandes);
      await tester.pumpAndSettle();

      expect(find.text('WELKOM!'), findsOneWidget);

      await ControladorIdiomaApp.instancia.definirIdioma(IdiomaApp.ingles);
      await tester.pumpAndSettle();

      expect(find.text('WELCOME!'), findsOneWidget);
    },
  );
}
