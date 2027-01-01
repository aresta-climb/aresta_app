// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:google_maps_flutter_platform_interface/google_maps_flutter_platform_interface.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/aresta_api/proto/generated/indice.pb.dart';
import 'package:frontend/pages/mapa_global.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/http/sync_isolate.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/notificacoes/gerenciador_notificacao_download.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/view/view_models/mapa_global_view_model.dart';
import 'package:frontend/widgets/card_pico.dart';
import '../fakes/app_logger_fake.dart';
import '../fakes/cliente_http_fake.dart';
import '../fakes/fabrica_servicos_reais_teste.dart';
import '../fakes/geolocator_platform_fake.dart';
import '../fakes/google_maps_platform_fake.dart';

void main() {
  late DatasetRepository repositorio;
  late SyncService servicoSync;
  late Directory dirTemp;
  late Future<void> Function() limparSync;
  late GeolocatorPlatformFake geolocatorFalso;
  late AppLoggerFake loggerFalso;
  late AppLogger loggerOriginal;
  late GoogleMapsFlutterPlatform plataformaMapaOriginal;
  late GoogleMapsPlatformFake plataformaMapaFake;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    geolocatorFalso = GeolocatorPlatformFake();
    GeolocatorPlatform.instance = geolocatorFalso;
    loggerOriginal = AppLogger.instance;
    loggerFalso = AppLoggerFake();
    AppLogger.instance = loggerFalso;
    plataformaMapaOriginal = GoogleMapsFlutterPlatform.instance;
    plataformaMapaFake = GoogleMapsPlatformFake();
    GoogleMapsFlutterPlatform.instance = plataformaMapaFake;

    criarNotificacaoDownloadRealTeste(instalarComoInstanciaGlobal: true);

    final bundle = await criarSyncEDatasetReaisTeste(
      prefixoDir: 'mapa_global_test_',
      clienteHttp: ClienteHttpFake.comRequisicao(
        (_) async => http.Response('', 304),
      ),
    );
    repositorio = bundle.datasetRepo;
    servicoSync = bundle.syncService;
    dirTemp = bundle.dirTemp;
    limparSync = bundle.limpar;
    servicoSync.executorIsolateDownload = (_, args) async {
      final resumo = ResumoCroqui.fromBuffer(args.newResumoBytes);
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
    repositorio.gerenciadorSessaoOnline.registrarCroquiOnline(
      'bau',
      Croqui(id: 'bau', picos: [Pico(nome: 'Pedra do Baú')]),
    );
    repositorio.activeDataset.value = ConjuntoDadosCroqui(
      metadadosDisponiveis: [
        ResumoCroqui(
          id: 'bau',
          nome: 'Pedra do Baú',
          localizacao: Coordenada(latitude: -226883300, longitude: -456602800),
        ),
        ResumoCroqui(
          id: 'cipo',
          nome: 'Serra do Cipó',
          localizacao: Coordenada(latitude: -193450000, longitude: -436210000),
        ),
      ],
      croquisBaixados: const [],
      picosBaixados: const [],
    );
  });

  tearDown(() async {
    await limparSync();
    GerenciadorNotificacaoDownload.instancia = null;
    GoogleMapsFlutterPlatform.instance = plataformaMapaOriginal;
    AppLogger.instance = loggerOriginal;
  });

  Widget construirApp(Widget child, {EdgeInsets viewPadding = EdgeInsets.zero}) {
    return MaterialApp(
      theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
      home: MediaQuery(
        data: MediaQueryData(padding: viewPadding),
        child: child,
      ),
    );
  }

  group('MapaGlobalPage', () {
    testWidgets('renderiza GoogleMap com marcadores filtrados, exatamente 1 botão de feedback e recuo edge-to-edge', (
      tester,
    ) async {
      final vm = MapaGlobalViewModel(
        repositorioDataset: repositorio,
        servicoSincronizacao: servicoSync,
        picoIdsIniciais: const ['cipo'],
      );
      addTearDown(vm.dispose);

      await tester.pumpWidget(
        construirApp(
          MapaGlobalPage(viewModel: vm),
          viewPadding: const EdgeInsets.only(bottom: 34),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Mapa Global'), findsOneWidget);
      expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
      expect(find.byType(GoogleMap), findsOneWidget);

      final googleMap = tester.widget<GoogleMap>(find.byType(GoogleMap));
      expect(googleMap.padding, const EdgeInsets.only(bottom: 34));
      expect(googleMap.markers.map((m) => m.markerId.value), ['cipo']);
      expect(
        googleMap.initialCameraPosition.target.latitude,
        closeTo(-19.345, 0.001),
      );
    });

    testWidgets('atualiza marcadores apenas ao cruzar faixas de zoom e exibe rótulo flutuante no zoom local', (
      tester,
    ) async {
      final vm = MapaGlobalViewModel(
        repositorioDataset: repositorio,
        servicoSincronizacao: servicoSync,
      );
      addTearDown(vm.dispose);

      await tester.pumpWidget(
        construirApp(
          MapaGlobalPage(
            viewModel: vm,
            carregadorIconePino: (_, {tamanho = 85, aoFalharAsset}) async =>
                BitmapDescriptor.defaultMarkerWithHue(
                  tamanho == 40
                      ? BitmapDescriptor.hueRed
                      : (tamanho == 65
                            ? BitmapDescriptor.hueOrange
                            : BitmapDescriptor.hueYellow),
                ),
            carregadorIconeRotulo: (_) async =>
                BitmapDescriptor.defaultMarkerWithHue(
                  BitmapDescriptor.hueAzure,
                ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      var mapa = tester.widget<GoogleMap>(find.byType(GoogleMap));
      expect(mapa.markers, hasLength(2));

      // Movimento dentro da mesma faixa (macro -> macro)
      mapa.onCameraMove?.call(
        const CameraPosition(target: LatLng(-22.0, -45.0), zoom: 5.0),
      );
      await tester.pump();
      mapa = tester.widget<GoogleMap>(find.byType(GoogleMap));
      expect(mapa.markers, hasLength(2));

      // Cruza para faixa regional (6.0..9.0)
      mapa.onCameraMove?.call(
        const CameraPosition(target: LatLng(-22.0, -45.0), zoom: 7.5),
      );
      await tester.pump();
      mapa = tester.widget<GoogleMap>(find.byType(GoogleMap));
      expect(mapa.markers, hasLength(2));

      // Cruza para faixa local (>= 9.0): adiciona rótulos flutuantes desacoplados
      mapa.onCameraMove?.call(
        const CameraPosition(target: LatLng(-22.0, -45.0), zoom: 10.5),
      );
      await tester.pump();
      mapa = tester.widget<GoogleMap>(find.byType(GoogleMap));
      expect(mapa.markers, hasLength(4));
      expect(
        mapa.markers.any((m) => m.markerId.value == 'bau_rotulo'),
        isTrue,
      );
    });

    testWidgets('toque no FAB de localização exibe SnackBar de aviso quando GPS está desligado', (
      tester,
    ) async {
      geolocatorFalso.isLocationServiceEnabledResult = false;
      final vm = MapaGlobalViewModel(
        repositorioDataset: repositorio,
        servicoSincronizacao: servicoSync,
      );
      addTearDown(vm.dispose);

      await tester.pumpWidget(
        construirApp(
          MapaGlobalPage(
            viewModel: vm,
            carregadorIconePino: (_, {tamanho = 85, aoFalharAsset}) async =>
                BitmapDescriptor.defaultMarkerWithHue(
                  tamanho == 40
                      ? BitmapDescriptor.hueRed
                      : (tamanho == 65
                            ? BitmapDescriptor.hueOrange
                            : BitmapDescriptor.hueYellow),
                ),
            carregadorIconeRotulo: (_) async =>
                BitmapDescriptor.defaultMarkerWithHue(
                  BitmapDescriptor.hueAzure,
                ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('btn_minha_localizacao_mapa_global')));
      await tester.pumpAndSettle();

      expect(find.byType(SnackBar), findsOneWidget);

      // Com GPS ativo e controlador criado, o FAB anima a câmera até a posição do usuário
      geolocatorFalso.isLocationServiceEnabledResult = true;
      geolocatorFalso.currentPositionResult = Position(
        latitude: -22.95,
        longitude: -43.15,
        timestamp: DateTime(2026),
        accuracy: 5,
        altitude: 10,
        heading: 0,
        speed: 0,
        speedAccuracy: 0,
        altitudeAccuracy: 0,
        headingAccuracy: 0,
      );
      await tester.tap(find.byKey(const Key('btn_minha_localizacao_mapa_global')));
      await tester.pumpAndSettle();

      expect(plataformaMapaFake.atualizacoesCameraAnimadas, isNotEmpty);
    });

    testWidgets('toque no marcador abre BottomSheet, baixa com sucesso/falha e aciona abertura do pico', (
      tester,
    ) async {
      repositorio.indiceData.value = Indice(
        croquis: [
          ResumoCroqui(
            id: 'bau',
            nome: 'Pedra do Baú',
            caminhoRelativo: 'picos/bau/bau.binarypb',
          ),
        ],
      );
      final vm = MapaGlobalViewModel(
        repositorioDataset: repositorio,
        servicoSincronizacao: servicoSync,
        picoIdsIniciais: const ['bau'],
      );
      addTearDown(vm.dispose);

      await tester.pumpWidget(
        construirApp(
          MapaGlobalPage(
            viewModel: vm,
            carregadorIconePino: (_, {tamanho = 85, aoFalharAsset}) async =>
                BitmapDescriptor.defaultMarker,
            carregadorIconeRotulo: (_) async => BitmapDescriptor.defaultMarker,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final mapa = tester.widget<GoogleMap>(find.byType(GoogleMap));
      mapa.markers.first.onTap?.call();
      await tester.pumpAndSettle();

      expect(find.byType(CragCard), findsOneWidget);
      final card = tester.widget<CragCard>(find.byType(CragCard));
      await tester.runAsync(() async {
        card.onDownload();
        await Future<void>.delayed(Duration.zero);
      });
      await tester.pump();
      for (
        var i = 0;
        i < 250 && find.text('Pedra do Baú baixado').evaluate().isEmpty;
        i++
      ) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }

      expect(find.text('Pedra do Baú baixado'), findsOneWidget);

      // Aciona abertura do pico a partir do BottomSheet
      mapa.markers.first.onTap?.call();
      await tester.pumpAndSettle();
      final cardAbrir = tester.widget<CragCard>(find.byType(CragCard));
      await tester.runAsync(() async {
        cardAbrir.onOpen?.call();
        final arquivoPrioridade = File('${dirTemp.path}/recent_picos.yaml');
        for (var i = 0; i < 250 && !arquivoPrioridade.existsSync(); i++) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }
      });
      await tester.pump();

      // Exercita falha de download quando índice está ausente
      repositorio.indiceData.value = null;
      mapa.markers.first.onTap?.call();
      await tester.pumpAndSettle();
      tester.widget<CragCard>(find.byType(CragCard)).onDownload();
      await tester.pumpAndSettle();
      expect(find.text('Falha ao baixar Pedra do Baú'), findsOneWidget);

      ScaffoldMessenger.of(
        tester.element(find.byType(Scaffold).first),
      ).clearSnackBars();
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('encaminha falhas inesperadas de GPS e carregamento de ícones ao AppLogger via ViewModel', (
      tester,
    ) async {
      geolocatorFalso.erroServicoLocalizacao = StateError(
        'Falha inesperada GPS no widget',
      );
      final vm = MapaGlobalViewModel(
        repositorioDataset: repositorio,
        servicoSincronizacao: servicoSync,
      );
      addTearDown(vm.dispose);

      await tester.pumpWidget(
        construirApp(
          MapaGlobalPage(
            viewModel: vm,
            carregadorIconePino: (_, {tamanho = 85, aoFalharAsset}) async {
              throw StateError('Falha ao gerar bitmap do pino');
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(loggerFalso.recordedErrors.length, greaterThanOrEqualTo(2));
    });

    testWidgets('recarrega rótulos pendentes ao trocar ViewModel ou adicionar picos e registra falha de rótulo', (
      tester,
    ) async {
      final vm1 = MapaGlobalViewModel(
        repositorioDataset: repositorio,
        servicoSincronizacao: servicoSync,
        picoIdsIniciais: const ['bau'],
      );
      final vm2 = MapaGlobalViewModel(
        repositorioDataset: repositorio,
        servicoSincronizacao: servicoSync,
      );
      addTearDown(vm1.dispose);
      addTearDown(vm2.dispose);

      await tester.pumpWidget(
        construirApp(
          MapaGlobalPage(
            viewModel: vm1,
            carregadorIconePino: (_, {tamanho = 85, aoFalharAsset}) async =>
                BitmapDescriptor.defaultMarker,
            carregadorIconeRotulo: (texto) async {
              if (texto.contains('Cipó')) {
                throw StateError('Falha ao gerar rótulo');
              }
              return BitmapDescriptor.defaultMarkerWithHue(
                BitmapDescriptor.hueAzure,
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Atualiza para vm2 (exercita didUpdateWidget e erro no carregador de rótulo)
      await tester.pumpWidget(
        construirApp(
          MapaGlobalPage(
            viewModel: vm2,
            carregadorIconePino: (_, {tamanho = 85, aoFalharAsset}) async =>
                BitmapDescriptor.defaultMarker,
            carregadorIconeRotulo: (texto) async {
              if (texto.contains('Cipó')) {
                throw StateError('Falha ao gerar rótulo');
              }
              return BitmapDescriptor.defaultMarkerWithHue(
                BitmapDescriptor.hueAzure,
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        loggerFalso.recordedErrors.any(
          (e) => (e['contextMessage'] as String).contains('rótulos'),
        ),
        isTrue,
      );
    });

    testWidgets('gerencia ciclo de vida via construtorViewModel, reage a novos picos e encaminha erro de asset', (
      tester,
    ) async {
      await tester.pumpWidget(
        construirApp(
          MapaGlobalPage(
            construtorViewModel: () => MapaGlobalViewModel(
              repositorioDataset: repositorio,
              servicoSincronizacao: servicoSync,
            ),
            carregadorIconePino: (_, {tamanho = 85, aoFalharAsset}) async {
              if (tamanho == 40) {
                aoFalharAsset?.call(
                  'Erro de asset simulado',
                  Exception('falha asset'),
                  StackTrace.current,
                );
              }
              return BitmapDescriptor.defaultMarker;
            },
            carregadorIconeRotulo: (_) async =>
                BitmapDescriptor.defaultMarkerWithHue(
                  BitmapDescriptor.hueAzure,
                ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        loggerFalso.recordedErrors.any(
          (e) => e['contextMessage'] == 'Erro de asset simulado',
        ),
        isTrue,
      );

      // Atualiza dataset ao vivo adicionando terceiro pico para acionar _aoAtualizarViewModel
      repositorio.activeDataset.value = ConjuntoDadosCroqui(
        metadadosDisponiveis: [
          ...repositorio.activeDataset.value!.metadadosDisponiveis,
          ResumoCroqui(
            id: 'igarape',
            nome: 'Pedra Grande',
            localizacao: Coordenada(latitude: -200700000, longitude: -443200000),
          ),
        ],
        croquisBaixados: const [],
        picosBaixados: const [],
      );
      await tester.pumpAndSettle();

      // Troca para um ViewModel externo descartando o anterior gerenciado internamente
      final vmExterno = MapaGlobalViewModel(
        repositorioDataset: repositorio,
        servicoSincronizacao: servicoSync,
        picoIdsIniciais: const ['igarape'],
      );
      addTearDown(vmExterno.dispose);
      await tester.pumpWidget(
        construirApp(
          MapaGlobalPage(
            viewModel: vmExterno,
            carregadorIconePino: (_, {tamanho = 85, aoFalharAsset}) async =>
                BitmapDescriptor.defaultMarker,
            carregadorIconeRotulo: (_) async => BitmapDescriptor.defaultMarker,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Monta outra instância com construtorViewModel e desmonta para exercitar dispose interno
      await tester.pumpWidget(
        construirApp(
          MapaGlobalPage(
            key: const ValueKey('mapa_ciclo_proprio'),
            construtorViewModel: () => MapaGlobalViewModel(
              repositorioDataset: repositorio,
              servicoSincronizacao: servicoSync,
            ),
            carregadorIconePino: (_, {tamanho = 85, aoFalharAsset}) async =>
                BitmapDescriptor.defaultMarker,
            carregadorIconeRotulo: (_) async => BitmapDescriptor.defaultMarker,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
      await tester.pumpAndSettle();
    });

    testWidgets(
      'captura falha assíncrona em _centralizarNoUsuario (animateCamera) sem vazar erro não tratado e registra via ViewModel',
      (tester) async {
        GoogleMapsFlutterPlatform.instance = GoogleMapsPlatformFake()
          ..erroAnimateCamera = PlatformException(
            code: 'MAP_CAMERA_ERR',
            message: 'Controlador nativo indisponível',
          );
        geolocatorFalso.isLocationServiceEnabledResult = true;
        geolocatorFalso.currentPositionResult = Position(
          latitude: -19.92,
          longitude: -43.94,
          timestamp: DateTime(2026),
          accuracy: 5,
          altitude: 850,
          heading: 0,
          speed: 0,
          speedAccuracy: 0,
          altitudeAccuracy: 0,
          headingAccuracy: 0,
        );

        final vm = MapaGlobalViewModel(
          repositorioDataset: repositorio,
          servicoSincronizacao: servicoSync,
        );
        addTearDown(vm.dispose);

        await tester.pumpWidget(
          construirApp(
            MapaGlobalPage(
              viewModel: vm,
              carregadorIconePino: (_, {tamanho = 85, aoFalharAsset}) async =>
                  BitmapDescriptor.defaultMarker,
              carregadorIconeRotulo: (_) async => BitmapDescriptor.defaultMarker,
            ),
          ),
        );
        await tester.pumpAndSettle();

        loggerFalso.recordedErrors.clear();
        await tester.tap(
          find.byKey(const Key('btn_minha_localizacao_mapa_global')),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(
          loggerFalso.recordedErrors.any(
            (e) => (e['contextMessage'] as String).contains(
              'centralizar câmera no usuário no Mapa Global',
            ),
          ),
          isTrue,
        );
      },
    );
  });
}
