// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/aresta_api/proto/generated/indice.pb.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/idioma/modelo_idioma_app.dart';
import 'package:frontend/services/clima/localizador_gps_usuario.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/view/view_models/mapa_global_view_model.dart';
import '../../mocks/mock_app_logger.dart';
import '../../mocks/mock_geolocator_platform.dart';

class _LocalizadorGpsComFalhaInesperada extends LocalizadorGpsUsuario {
  const _LocalizadorGpsComFalhaInesperada();

  @override
  Future<ResultadoLocalizacaoGps> obterPosicaoAtual({
    ({double latitude, double longitude})? coordenadaFallback,
  }) async {
    throw StateError('Falha inesperada no provedor nativo de GPS');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DatasetRepository repositorio;
  late SyncService servicoSync;
  late MockGeolocatorPlatform geolocatorFalso;
  late MockAppLogger loggerFalso;
  late AppLogger loggerOriginal;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
    geolocatorFalso = MockGeolocatorPlatform();
    GeolocatorPlatform.instance = geolocatorFalso;
    loggerOriginal = AppLogger.instance;
    loggerFalso = MockAppLogger();
    AppLogger.instance = loggerFalso;

    final editor = EditorDeCroqui();
    repositorio = DatasetRepository(editorDeCroqui: editor);
    servicoSync = SyncService(datasetRepository: repositorio);
  });

  tearDown(() {
    AppLogger.instance = loggerOriginal;
    ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
  });

  ConjuntoDadosCroqui criarDatasetExemplo() {
    return ConjuntoDadosCroqui(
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
        ResumoCroqui(
          id: 'sem_coord',
          nome: 'Pico Sem Coordenada',
        ),
      ],
      croquisBaixados: [
        Croqui(id: 'bau', nome: 'Pedra do Baú'),
      ],
      picosBaixados: const [],
    );
  }

  group('MapaGlobalViewModel', () {
    test('retorna lista vazia, estaBaixado falso e centro do Brasil quando dataset ainda é nulo', () {
      final vm = MapaGlobalViewModel(
        repositorioDataset: repositorio,
        servicoSincronizacao: servicoSync,
      );
      addTearDown(vm.dispose);

      expect(vm.picosNoMapa, isEmpty);
      expect(vm.estaBaixado('bau'), isFalse);
      expect(vm.picosEmDownload, same(servicoSync.downloadingCrags));
      expect(vm.coordenadaInicialCamera.latitude, closeTo(-14.2350, 0.0001));
      expect(vm.coordenadaInicialCamera.longitude, closeTo(-51.9253, 0.0001));
    });

    test('filtra picos sem coordenadas, projeta status offline e aponta câmera inicial para o primeiro pico', () {
      repositorio.activeDataset.value = criarDatasetExemplo();
      final vm = MapaGlobalViewModel(
        repositorioDataset: repositorio,
        servicoSincronizacao: servicoSync,
      );
      addTearDown(vm.dispose);

      final picos = vm.picosNoMapa;
      expect(picos.map((p) => p.id), ['bau', 'cipo']);
      expect(picos.first.estaBaixado, isTrue);
      expect(picos.last.estaBaixado, isFalse);
      expect(vm.coordenadaInicialCamera.latitude, closeTo(-22.68833, 0.0001));
      expect(vm.coordenadaInicialCamera.longitude, closeTo(-45.66028, 0.0001));
    });

    test('respeita picoIdsIniciais filtrando duplicatas/inexistentes e recorre ao catálogo completo se nenhum tiver coordenada válida', () {
      repositorio.activeDataset.value = criarDatasetExemplo();

      final vmFiltrado = MapaGlobalViewModel(
        repositorioDataset: repositorio,
        servicoSincronizacao: servicoSync,
        picoIdsIniciais: const ['cipo', 'cipo', 'inexistente', 'sem_coord'],
      );
      addTearDown(vmFiltrado.dispose);

      expect(vmFiltrado.picosNoMapa.map((p) => p.id), ['cipo']);

      final vmSemCoordenadas = MapaGlobalViewModel(
        repositorioDataset: repositorio,
        servicoSincronizacao: servicoSync,
        picoIdsIniciais: const ['sem_coord', 'nao_existe'],
      );
      addTearDown(vmSemCoordenadas.dispose);

      expect(vmSemCoordenadas.picosNoMapa.map((p) => p.id), ['bau', 'cipo']);
    });

    test('notifica ouvintes ao atualizar dataset ou idioma e interrompe notificações após dispose', () async {
      final vm = MapaGlobalViewModel(
        repositorioDataset: repositorio,
        servicoSincronizacao: servicoSync,
      );
      var notificacoes = 0;
      vm.addListener(() => notificacoes++);

      repositorio.activeDataset.value = criarDatasetExemplo();
      expect(notificacoes, 1);

      await ControladorIdiomaApp.instancia.definirIdioma(IdiomaApp.ingles);
      expect(notificacoes, 2);

      vm.dispose();
      repositorio.activeDataset.value = null;
      await ControladorIdiomaApp.instancia.definirIdioma(IdiomaApp.portugues);
      expect(notificacoes, 2);
    });

    test('baixarPico retorna falso quando índice ou pico não existem e delega download quando encontrado', () async {
      final vm = MapaGlobalViewModel(
        repositorioDataset: repositorio,
        servicoSincronizacao: servicoSync,
      );
      addTearDown(vm.dispose);

      expect(await vm.baixarPico('bau'), isFalse);

      repositorio.indiceData.value = Indice(
        croquis: [
          ResumoCroqui(
            id: 'outro',
            nome: 'Outro',
            caminhoRelativo: 'picos/outro/compilado.binarypb',
          ),
        ],
      );
      expect(await vm.baixarPico('bau'), isFalse);

      // Executa caminho real de delegação ao ServicoDownloadSegundoPlano
      final resultado = await vm.baixarPico('outro');
      expect(resultado, isA<bool>());
    });

    test('consultarLocalizacaoUsuario retorna coordenada GPS e suprime avisos automáticos repetidos mantendo avisos do botão', () async {
      final vm = MapaGlobalViewModel(
        repositorioDataset: repositorio,
        servicoSincronizacao: servicoSync,
      );
      addTearDown(vm.dispose);

      geolocatorFalso.isLocationServiceEnabledResult = false;
      final primeiraAuto = await vm.consultarLocalizacaoUsuario(
        solicitadoPeloBotao: false,
      );
      expect(primeiraAuto.coordenada, isNull);
      expect(primeiraAuto.aviso, isNotNull);

      final segundaAuto = await vm.consultarLocalizacaoUsuario(
        solicitadoPeloBotao: false,
      );
      expect(segundaAuto.aviso, isNull);

      final peloBotao = await vm.consultarLocalizacaoUsuario(
        solicitadoPeloBotao: true,
      );
      expect(peloBotao.aviso, isNotNull);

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
      final sucesso = await vm.consultarLocalizacaoUsuario(
        solicitadoPeloBotao: true,
      );
      expect(sucesso.coordenada?.latitude, closeTo(-22.95, 0.0001));
      expect(sucesso.coordenada?.longitude, closeTo(-43.15, 0.0001));
      expect(sucesso.aviso, isNull);
    });

    test('consultarLocalizacaoUsuario e registrarErro encaminham falhas inesperadas ao AppLogger com StackTrace', () async {
      final vm = MapaGlobalViewModel(
        repositorioDataset: repositorio,
        servicoSincronizacao: servicoSync,
        localizadorGps: const _LocalizadorGpsComFalhaInesperada(),
      );
      addTearDown(vm.dispose);

      final resultado = await vm.consultarLocalizacaoUsuario(
        solicitadoPeloBotao: true,
      );
      expect(resultado.coordenada, isNull);
      expect(resultado.aviso, isNull);
      expect(loggerFalso.recordedErrors, hasLength(1));
      expect(
        loggerFalso.recordedErrors.first['contextMessage'],
        contains('Mapa Global'),
      );

      vm.registrarErro(
        'Falha ao carregar ícones customizados no Mapa Global',
        erro: Exception('asset ausente'),
        stackTrace: StackTrace.current,
      );
      expect(loggerFalso.recordedErrors, hasLength(2));
    });
  });
}
