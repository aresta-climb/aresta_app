// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/aresta_api/proto/generated/indice.pb.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/firebase/performance_telemetria.dart';
import 'package:frontend/services/firebase/registro_primeira_visita.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/view/view_models/card_croqui_view_model.dart';
import 'package:frontend/view/view_models/orquestrador_sincronizacao_abertura_view_model.dart';
import 'package:frontend/view/view_models/pico_proximo_view_model.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../fakes/app_logger_fake.dart';
import '../../fakes/telemetria_service_fake.dart';
import '../../fakes/path_provider_platform_fake.dart';
class _SyncControlado extends SyncService {
  bool redeDesabilitada = false;
  List<String> falhasSimuladas = const [];
  SyncStatus statusAposSync = SyncStatus.updated;
  void Function()? aoSincronizar;

  _SyncControlado(DatasetRepository repo) : super(datasetRepository: repo);

  @override
  Future<bool> isNetworkDisabled() async => redeDesabilitada;

  @override
  Future<List<String>> syncIndex({
    bool auto = true,
    bool forceBypassCache = false,
  }) async {
    aoSincronizar?.call();
    syncStatus.value = statusAposSync;
    return falhasSimuladas;
  }

  @override
  Future<List<String>>? get tarefaMidiasEmSegundoPlano =>
      Future.value(falhasSimuladas);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory dirTemp;
  late DatasetRepository repo;
  late _SyncControlado sync;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    RegistroPrimeiraVisita.resetForTesting();
    ServicoPerformance.resetarParaTestes();
    TelemetryService.instance = TelemetriaServiceFake();
    AppLogger.instance = AppLoggerFake();
    dirTemp = Directory.systemTemp.createTempSync('orq_sync_abertura_');
    PathProviderPlatform.instance = PathProviderPlatformFake(dirTemp.path, caminhoTemporario: '${dirTemp.path}/temp');
    repo = DatasetRepository(editorDeCroqui: EditorDeCroqui());
    sync = _SyncControlado(repo);
  });

  tearDown(() async {
    await repo.repositorioCatalogo.fechar();
    AppLogger.resetForTesting();
    TelemetryService.resetForTesting();
    if (dirTemp.existsSync()) {
      try {
        await dirTemp.delete(recursive: true);
      } catch (_) {}
    }
  });

  group('executarSincronizacaoManualDominio', () {
    test('classifica todos os desfechos de sincronização manual e expõe mensagens e flags', () async {
      sync.redeDesabilitada = true;
      final rDesatualizada = await executarSincronizacaoManualDominio(repo, sync);
      expect(rDesatualizada.ehVersaoDesatualizada, isTrue);
      expect(rDesatualizada.mensagem, isNotEmpty);

      sync.redeDesabilitada = false;
      var iniciou = false;
      sync.statusAposSync = SyncStatus.offline;
      final rOffline = await executarSincronizacaoManualDominio(
        repo,
        sync,
        aoIniciarVerificacao: () => iniciou = true,
      );
      expect(iniciou, isTrue);
      expect(rOffline.ehErro, isTrue);
      expect(rOffline.mensagem, isNotEmpty);

      sync.statusAposSync = SyncStatus.error;
      final rErro = await executarSincronizacaoManualDominio(repo, sync);
      expect(rErro.ehErro, isTrue);
      expect(rErro.mensagem, isNotEmpty);

      sync.statusAposSync = SyncStatus.updated;
      sync.falhasSimuladas = ['Pico X'];
      final rFalhas = await executarSincronizacaoManualDominio(repo, sync);
      expect(rFalhas.ehErro, isTrue);
      expect(rFalhas.mensagem, contains('Pico X'));
      sync.falhasSimuladas = const [];

      repo.activeDataset.value = TopoDataset(availablePicos: [], downloadedPicos: []);
      sync.statusAposSync = SyncStatus.justUpdated;
      final rCatAtualizado = await executarSincronizacaoManualDominio(repo, sync);
      expect(rCatAtualizado.ehErro, isFalse);
      expect(rCatAtualizado.ehNeutro, isFalse);
      expect(rCatAtualizado.mensagem, isNotEmpty);

      sync.statusAposSync = SyncStatus.noNewUpdates;
      final rCatJaAtualizado = await executarSincronizacaoManualDominio(repo, sync);
      expect(rCatJaAtualizado.ehNeutro, isTrue);
      expect(rCatJaAtualizado.mensagem, isNotEmpty);

      repo.activeDataset.value = TopoDataset(
        availablePicos: [],
        downloadedPicos: [const ResumoPico(id: 'p1', nome: 'P1', local: 'MG')],
      );
      sync.statusAposSync = SyncStatus.noNewUpdates;
      final rNenhum = await executarSincronizacaoManualDominio(repo, sync);
      expect(rNenhum.ehNeutro, isTrue);
      expect(rNenhum.mensagem, isNotEmpty);

      sync.statusAposSync = SyncStatus.justUpdated;
      final rCroquis = await executarSincronizacaoManualDominio(repo, sync);
      expect(rCroquis.tipo, TipoResultadoSincronizacaoManual.croquisAtualizados);
      expect(rCroquis.mensagem, isNotEmpty);

      repo.editorDeCroqui.isExperimentalMode.value = true;
      sync.aoSincronizar = () {
        repo.editorDeCroqui.isExperimentalMode.value = false;
      };
      final rEncerrada = await executarSincronizacaoManualDominio(repo, sync);
      expect(rEncerrada.silenciosoPosEncerramento, isTrue);
      expect(rEncerrada.mensagem, isEmpty);
    });
  });

  group('resolverAberturaCroquiDominio e extrairIdentificadorAlvoCroqui', () {
    test('extrai identificador de todos os tipos suportados e resolve sucesso, erro offline e indisponibilidade online', () async {
      expect(
        extrairIdentificadorAlvoCroqui(
          const CardCroquiViewModel.deValores(
            id: 'c1',
            titulo: 'C1',
            textoEstatisticas: '',
            caminhoMiniatura: '',
            salvoOffline: false,
          ),
        ),
        'c1',
      );
      expect(
        extrairIdentificadorAlvoCroqui(
          PicoProximoViewModel.deMetadados(
            metadados: ResumoCroqui(id: 'p2', nome: 'P2'),
            distanciaKm: 10,
            estaBaixado: false,
          ),
        ),
        'p2',
      );
      expect(extrairIdentificadorAlvoCroqui(ResumoCroqui(id: 'm3')), 'm3');
      expect(
        extrairIdentificadorAlvoCroqui(
          const ResumoPico(id: 'r4', nome: 'R4', local: 'MG'),
        ),
        'r4',
      );
      expect(extrairIdentificadorAlvoCroqui({'id': 'map5'}), 'map5');
      expect(extrairIdentificadorAlvoCroqui('str6'), 'str6');
      expect(extrairIdentificadorAlvoCroqui(42), isEmpty);

      final rVazio = await resolverAberturaCroquiDominio(
        repo,
        '',
        origem: 'home',
      );
      expect(rVazio.status, StatusAberturaCroqui.entradaVazia);
      expect(rVazio.sucesso, isFalse);

      final rOnlineAusente = await resolverAberturaCroquiDominio(
        repo,
        'inexistente_online',
        origem: 'home',
      );
      expect(rOnlineAusente.status, StatusAberturaCroqui.indisponivelOnline);

      repo.activeDataset.value = TopoDataset(
        availablePicos: [],
        downloadedPicos: [
          const ResumoPico(
            id: 'corrompido_local',
            nome: 'Corrompido',
            local: 'MG',
            isDownloaded: true,
          ),
        ],
      );
      final rOfflineFalho = await resolverAberturaCroquiDominio(
        repo,
        'corrompido_local',
        origem: 'home',
      );
      expect(rOfflineFalho.status, StatusAberturaCroqui.erroIntegridadeOffline);

      final loggerFake = AppLogger.instance as AppLoggerFake;
      loggerFake.recordedErrors.clear();
      final rForcadoOfflineSemPicos = await resolverAberturaCroquiDominio(
        repo,
        'pico_sem_picos',
        origem: 'perfil_meus_croquis',
        croquiPrecarregado: Croqui(id: 'pico_sem_picos'),
        detalheModoAcessoForcado: 'offline',
      );
      expect(
        rForcadoOfflineSemPicos.status,
        StatusAberturaCroqui.erroIntegridadeOffline,
      );
      expect(loggerFake.recordedErrors, hasLength(1));
      expect(loggerFake.recordedErrors.single['stackTrace'], isNotNull);

      // Marcação prévia de falha local é limpa quando uma resolução bem-sucedida ocorre,
      // não suprimindo erro futuro de integridade para o mesmo id
      final pastaCorrompida = Directory('${dirTemp.path}/downloads/pico_ok')
        ..createSync(recursive: true);
      File('${pastaCorrompida.path}/compilado.binarypb')
          .writeAsBytesSync(<int>[0xFF, 0x00]);
      await repo.getCroqui('pico_ok');
      loggerFake.recordedErrors.clear();

      final croquiValido = Croqui(
        id: 'pico_ok',
        nome: 'Pico OK',
        picos: [Pico(nome: 'Pico OK')],
      );
      final rSucesso = await resolverAberturaCroquiDominio(
        repo,
        'pico_ok',
        origem: 'meus_croquis',
        croquiPrecarregado: croquiValido,
        detalheModoAcessoForcado: 'offline',
      );
      expect(rSucesso.sucesso, isTrue);
      expect(rSucesso.pico?.nome, 'Pico OK');
      await rSucesso.concluirTelemetriaPosNavegacao?.call();

      final rFalhaPosterior = await resolverAberturaCroquiDominio(
        repo,
        'pico_ok',
        origem: 'perfil_meus_croquis',
        croquiPrecarregado: Croqui(id: 'pico_ok'),
        detalheModoAcessoForcado: 'offline',
      );
      expect(
        rFalhaPosterior.status,
        StatusAberturaCroqui.erroIntegridadeOffline,
      );
      expect(loggerFake.recordedErrors, hasLength(1));

      final rPorFonte = await resolverAberturaCroquiPorFonte(
        repo,
        'inexistente_online',
        origem: 'explorar',
      );
      expect(rPorFonte.status, StatusAberturaCroqui.indisponivelOnline);
    });

    test('executarSincronizacaoServingDominio e adaptadores PorFonte cobrem todos os desfechos do serving', () async {
      sync.redeDesabilitada = true;
      expect(
        (await executarSincronizacaoServingPorFonte(repo, sync)).ehVersaoDesatualizada,
        isTrue,
      );

      sync.redeDesabilitada = false;
      repo.editorDeCroqui.isExperimentalMode.value = true;
      sync.aoSincronizar = () {
        repo.editorDeCroqui.isExperimentalMode.value = false;
      };
      expect(
        (await executarSincronizacaoServingDominio(repo, sync)).silenciosoPosEncerramento,
        isTrue,
      );

      sync.aoSincronizar = null;
      sync.statusAposSync = SyncStatus.offline;
      final rOffline = await executarSincronizacaoServingDominio(repo, sync);
      expect(rOffline.ehErro, isTrue);
      expect(rOffline.mensagem, isNotEmpty);

      sync.statusAposSync = SyncStatus.error;
      final rErro = await executarSincronizacaoServingDominio(repo, sync);
      expect(rErro.ehErro, isTrue);
      expect(rErro.mensagem, isNotEmpty);

      sync.statusAposSync = SyncStatus.updated;
      sync.falhasSimuladas = ['Pico X'];
      final rFalha = await executarSincronizacaoServingDominio(repo, sync);
      expect(rFalha.ehErro, isTrue);
      expect(rFalha.mensagem, contains('Pico X'));

      sync.falhasSimuladas = const [];
      sync.statusAposSync = SyncStatus.justUpdated;
      final rAtualizado = await executarSincronizacaoServingDominio(repo, sync);
      expect(rAtualizado.ehErro, isFalse);
      expect(rAtualizado.ehNeutro, isFalse);
      expect(rAtualizado.mensagem, isNotEmpty);

      sync.statusAposSync = SyncStatus.noNewUpdates;
      final rRecente = await executarSincronizacaoServingPorFonte(repo, sync);
      expect(rRecente.ehNeutro, isTrue);
      expect(rRecente.mensagem, isNotEmpty);

      expect(
        (await executarSincronizacaoManualPorFonte(repo, sync)).ehNeutro,
        isTrue,
      );
    });
  });
}
