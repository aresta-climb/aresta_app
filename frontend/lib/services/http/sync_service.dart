// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/firebase/performance_telemetria.dart';
import 'package:frontend/services/firebase/remote_config.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import '../../aresta_api/proto/generated/croqui.pb.dart';
import '../../aresta_api/proto/generated/indice.pb.dart';
import '../avaliacao_loja/orquestrador_avaliacao_loja.dart';
import '../repositorio_dataset.dart';
import 'armazem_artefato_sha256.dart';
import 'cliente_http_aresta.dart';
import 'executor_isolate_download_croqui.dart';
import 'reconciliador_midias_segundo_plano_sync.dart';
import 'sincronizador_catalogo_sqlite.dart';
import 'sync_armazenamento.dart';
import 'sync_dinamico_service.dart';
import 'sync_isolate.dart';
import 'sync_rede.dart';

/// Representa o estado de sincronização do aplicativo.
enum SyncStatus {
  updated,
  updating,
  outdated,
  error,
  justUpdated,
  noNewUpdates,
  offline,
}

/// Serviço responsável por sincronizar os dados locais (índice, catálogo SQLite, thumbnails e croquis) com o backend remoto.
class SyncService {
  static String? baseUrlOverride;
  static String? catalogoUrlOverride;

  static SyncService? _instance;
  static SyncService? get instance => _instance;

  final DatasetRepository datasetRepository;
  final ClienteHttpAresta clienteHttp;
  final SyncStorage _storage;
  final SyncNetwork _network;
  final ArmazemArtefatoSha256 _armazemArtefato;

  final ValueNotifier<SyncStatus> syncStatus = ValueNotifier(
    SyncStatus.updating,
  );
  final ValueNotifier<Map<String, double>> downloadingCrags =
      ValueNotifier<Map<String, double>>({});
  final ValueNotifier<String?> picoAbertoId = ValueNotifier<String?>(null);
  final ValueNotifier<String?> recargaPendentePicoId = ValueNotifier<String?>(
    null,
  );
  final ValueNotifier<bool> lastSyncWasAuto = ValueNotifier<bool>(true);
  final ValueNotifier<int> quantidadeCroquisBaixadosAtualizadosNoUltimoSync =
      ValueNotifier<int>(0);

  final RemoteConfigService? remoteConfigService;
  final SyncDinamicoService? syncDinamicoService;
  final OrquestradorAvaliacaoLoja? _orquestradorAvaliacao;

  @visibleForTesting
  Future<void> Function(
    void Function(DownloadIsolateArgs),
    DownloadIsolateArgs,
  )?
  executorIsolateDownload;

  @visibleForTesting
  void Function(DownloadIsolateArgs)? pontoEntradaDownloadIsolate;

  SyncService({
    required this.datasetRepository,
    ClienteHttpAresta? client,
    SyncStorage? storage,
    SyncNetwork? network,
    ArmazemArtefatoSha256? armazemArtefato,
    this.remoteConfigService,
    this.syncDinamicoService,
    OrquestradorAvaliacaoLoja? orquestradorAvaliacao,
    bool registrarComoInstanciaGlobal = true,
  }) : clienteHttp = client ?? ClienteHttpAresta.instancia,
       _storage = storage ?? SyncStorage(),
       _network = network ?? SyncNetwork(client ?? ClienteHttpAresta.instancia),
       _orquestradorAvaliacao = orquestradorAvaliacao,
       _armazemArtefato =
           armazemArtefato ??
           ArmazemArtefatoSha256(
             storage: storage ?? const SyncStorage(),
             network:
                 network ?? SyncNetwork(client ?? ClienteHttpAresta.instancia),
           ) {
    if (registrarComoInstanciaGlobal) {
      _instance = this;
    }
  }

  int? _cachedBuildNumber;

  Future<bool> isNetworkDisabled() async {
    final remoteConfig = remoteConfigService ?? RemoteConfigService.instance;
    final softMinVersion = remoteConfig.softMinVersion;
    if (softMinVersion <= 0) return false;

    if (_cachedBuildNumber == null) {
      try {
        final packageInfo = await PackageInfo.fromPlatform();
        _cachedBuildNumber = int.tryParse(packageInfo.buildNumber) ?? 0;
      } catch (_) {
        _cachedBuildNumber = 0;
      }
    }
    return _cachedBuildNumber! < softMinVersion;
  }

  Future<bool> checkNeedsMigration() =>
      SincronizadorCatalogoSqlite.verificarNecessidadeMigracao();

  Future<void> confirmMigrationComplete() =>
      SincronizadorCatalogoSqlite.confirmarMigracaoConcluida();

  Future<bool> executarMigracao({bool rebaixarCroquisSalvos = true}) =>
      SincronizadorCatalogoSqlite.executarMigracao(
        datasetRepository: datasetRepository,
        obterSyncStatus: () => syncStatus.value,
        executarSyncIndexManual: () => syncIndex(auto: false),
        obterTarefaMidiasEmSegundoPlano: () => _tarefaMidiasEmSegundoPlano,
        baixarCroqui: downloadCrag,
        rebaixarCroquisSalvos: rebaixarCroquisSalvos,
      );

  final Map<String, Future<bool>> _downloadsPorPicoAtivos = {};
  final Map<String, Future<bool>> _atualizacoesFase2PorPico = {};
  final Set<String> _picosAguardandoFase2 = <String>{};
  final Map<String, ({bool divergenciaIntegridade, bool falhaConectividade})>
  _diagnosticoDownloadManualPorPico = {};

  Future<bool> downloadCrag(
    ResumoCroqui resumo, {
    Future<void> Function()? antesDeIniciar,
  }) {
    final id = resumo.id;
    if (id.isNotEmpty) {
      final emVoo = _downloadsPorPicoAtivos[id];
      if (emVoo != null) return emVoo;
    }

    final futuro = _executarDownloadCrag(
      resumo,
      antesDeIniciar: antesDeIniciar,
    );
    if (id.isNotEmpty) {
      _downloadsPorPicoAtivos[id] = futuro;
    }
    return futuro.whenComplete(() {
      if (_downloadsPorPicoAtivos[id] == futuro) {
        _downloadsPorPicoAtivos.remove(id);
      }
    });
  }

  Future<bool> _executarDownloadCrag(
    ResumoCroqui resumo, {
    Future<void> Function()? antesDeIniciar,
  }) => ExecutorIsolateDownloadCroqui.executarDownloadManualCrag(
    resumo: resumo,
    antesDeIniciar: antesDeIniciar,
    datasetRepository: datasetRepository,
    storage: _storage,
    syncDinamicoService: syncDinamicoService,
    downloadingCrags: downloadingCrags,
    atualizacoesFase2PorPico: _atualizacoesFase2PorPico,
    picosAguardandoFase2: _picosAguardandoFase2,
    diagnosticoDownloadManualPorPico: _diagnosticoDownloadManualPorPico,
    isNetworkDisabled: isNetworkDisabled,
    sincronizarIndiceManual: ({required forceBypassCache}) =>
        syncIndex(auto: false, forceBypassCache: forceBypassCache),
    estaFase2EmAndamento: () => _fase2EmAndamento,
    atualizarIndiceBypassEmMemoria: _atualizarIndiceBypassEmMemoria,
    baixarOuAtualizarSemLimparProgresso: (alvo, dir) =>
        _downloadOrUpdatePico(alvo, dir, limparProgressoAoConcluir: false),
    atualizarMetadadosPico: _updatePicoMetadata,
    estaOffline: () => syncStatus.value == SyncStatus.offline,
    orquestradorAvaliacao: _orquestradorAvaliacao,
  );

  Future<List<String>>? _activeSyncFuture;
  Future<List<String>> _tarefaMidiasEmSegundoPlano = Future<List<String>>.value(
    const <String>[],
  );
  bool _fase2EmAndamento = false;
  Future<List<String>>? _syncBypassPendenteFuture;
  bool _bypassPendenteAuto = true;

  Future<List<String>> get tarefaMidiasEmSegundoPlano =>
      _tarefaMidiasEmSegundoPlano;

  Future<void> _atualizarIndiceBypassEmMemoria() async {
    final baseUrl =
        baseUrlOverride ?? datasetRepository.editorDeCroqui.activeBaseUrl;
    if (baseUrl.isEmpty) return;
    final resultado = await _network.fetchIndiceWithRetries(
      baseUrl,
      null,
      forceBypassCache: true,
    );
    if (resultado is IndiceUpdated) {
      await datasetRepository.loadIndiceToMemory(resultado.newIndice);
    }
  }

  Future<List<String>> syncIndex({
    bool auto = true,
    bool forceBypassCache = false,
  }) {
    if (!forceBypassCache) {
      if (_activeSyncFuture != null) {
        if (!auto) lastSyncWasAuto.value = false;
        return _activeSyncFuture!;
      }
      if (_fase2EmAndamento) {
        if (!auto) lastSyncWasAuto.value = false;
        return Future<List<String>>.value(<String>[]);
      }
      return _iniciarCicloSync(auto: auto, forceBypassCache: false);
    }

    if (_activeSyncFuture != null || _fase2EmAndamento) {
      if (!auto) _bypassPendenteAuto = false;
      if (_syncBypassPendenteFuture != null) {
        return _syncBypassPendenteFuture!;
      }
      _bypassPendenteAuto = auto;
      late final Future<List<String>> futuroEnfileirado;
      futuroEnfileirado = _aguardarCicloAtualEExecutarBypass(
        aoLiberarFila: () {
          if (identical(_syncBypassPendenteFuture, futuroEnfileirado)) {
            _syncBypassPendenteFuture = null;
          }
        },
      );
      _syncBypassPendenteFuture = futuroEnfileirado;
      return futuroEnfileirado;
    }

    return _iniciarCicloSync(auto: auto, forceBypassCache: true);
  }

  Future<List<String>> _iniciarCicloSync({
    required bool auto,
    required bool forceBypassCache,
  }) {
    final future = _executarSyncIndex(
      auto: auto,
      forceBypassCache: forceBypassCache,
    );
    _activeSyncFuture = future;
    return future.whenComplete(() {
      if (identical(_activeSyncFuture, future)) {
        _activeSyncFuture = null;
      }
    });
  }

  Future<List<String>> _aguardarCicloAtualEExecutarBypass({
    required VoidCallback aoLiberarFila,
  }) async {
    try {
      while (_activeSyncFuture != null || _fase2EmAndamento) {
        final fase1 = _activeSyncFuture;
        if (fase1 != null) {
          await fase1.catchError((_) => <String>[]);
        }
        if (_fase2EmAndamento) {
          await _tarefaMidiasEmSegundoPlano.catchError((_) => <String>[]);
        }
      }
      final autoEfetivo = _bypassPendenteAuto;
      _bypassPendenteAuto = true;
      aoLiberarFila();
      return await _iniciarCicloSync(
        auto: autoEfetivo,
        forceBypassCache: true,
      );
    } finally {
      aoLiberarFila();
    }
  }

  Future<List<String>> _executarSyncIndex({
    bool auto = true,
    bool forceBypassCache = false,
    bool retentativaInterna = false,
  }) async {
    void registrarFase2Vazia(List<String> falhas) {
      if (!retentativaInterna) {
        _tarefaMidiasEmSegundoPlano = Future.value(falhas);
      }
    }

    if (await isNetworkDisabled()) {
      AppLogger.instance.logAviso(
        '[SyncService] Sincronização em background abortada: App descontinuado.',
        origem: 'sync',
        acao: 'sync_abortada_versao_descontinuada',
      );
      await _loadLocalIndiceAndNotify(
        datasetRepository.editorDeCroqui.indicePath(
          (await getApplicationDocumentsDirectory()).path,
        ),
      );
      syncStatus.value = SyncStatus.outdated;
      registrarFase2Vazia(<String>[]);
      return [];
    }

    lastSyncWasAuto.value = auto;
    quantidadeCroquisBaixadosAtualizadosNoUltimoSync.value = 0;
    TelemetryService.instance.logSincronizarApp(
      acao: auto ? 'automatica' : 'manual',
    );
    syncStatus.value = SyncStatus.updating;
    final failedPicos = <String>[];
    final cronometroFase1 = Stopwatch()..start();
    final origemSync = auto ? 'auto' : 'manual';
    final modoSync =
        datasetRepository.editorDeCroqui.isExperimentalMode.value
        ? 'experimental'
        : 'oficial';

    Future<void> registrarFimFase1(String statusHttp) async {
      cronometroFase1.stop();
      await ServicoPerformance.instancia.registrarSyncIndexFase1(
        duracaoMs: cronometroFase1.elapsedMilliseconds,
        statusHttp: statusHttp,
        origem: origemSync,
        modo: modoSync,
      );
    }

    try {
      final directory = await getApplicationDocumentsDirectory();
      final editorDeCroqui = datasetRepository.editorDeCroqui;
      final localIndicePath = editorDeCroqui.indicePath(directory.path);
      final localEtagPath = '$localIndicePath.etag';
      final baseUrl = baseUrlOverride ?? editorDeCroqui.activeBaseUrl;

      if (baseUrl.isEmpty) {
        AppLogger.instance.logError(
          '[SyncService] URL base vazia. Sincronização cancelada.',
          stackTrace: StackTrace.current,
        );
        await _loadLocalIndiceAndNotify(localIndicePath);
        setUpdatedStatus();
        await registrarFimFase1('erro');
        registrarFase2Vazia(failedPicos);
        return failedPicos;
      }

      final localEtag = await _storage.readETag(localEtagPath);
      final result = await _network.fetchIndiceWithRetries(
        baseUrl,
        localEtag,
        forceBypassCache: forceBypassCache,
      );

      switch (result) {
        case IndiceOffline():
          await _loadLocalIndiceAndNotify(localIndicePath);
          syncStatus.value = SyncStatus.offline;
          TelemetryService.instance.logResultadoSincronizacao('erro');
          await registrarFimFase1('offline');
          registrarFase2Vazia(failedPicos);
          return failedPicos;
        case IndiceErroServidor(:final statusCode):
          if (statusCode == 404 && editorDeCroqui.isExperimentalMode.value) {
            AppLogger.instance.logAviso(
              '[SyncService] Sessão experimental expirada (HTTP 404). Encerrando modo experimental e restaurando catálogo oficial.',
              origem: 'sync',
              acao: 'sessao_experimental_expirada',
            );
            await editorDeCroqui.nukeExperimentalData();
            await datasetRepository.init();
            syncStatus.value = SyncStatus.updated;
            editorDeCroqui.notificarSessaoExperimentalExpirada();
            await registrarFimFase1('erro');
            registrarFase2Vazia(failedPicos);
            return failedPicos;
          }
          await _loadLocalIndiceAndNotify(localIndicePath);
          syncStatus.value = SyncStatus.error;
          if (!auto) {
            await (_orquestradorAvaliacao ??
                    OrquestradorAvaliacaoLoja.instancia)
                .registrarAtrito();
          }
          TelemetryService.instance.logResultadoSincronizacao('erro');
          await registrarFimFase1('erro');
          registrarFase2Vazia(failedPicos);
          return failedPicos;
        case IndiceUpdated():
          final oldIndice = await _storage.readLocalIndice(localIndicePath);
          await datasetRepository.loadIndiceToMemory(result.newIndice);
          await sincronizarCatalogoSeNecessario(
            result.newIndice,
            baseUrl,
            forcarDownloadExperimental: forceBypassCache,
          );
          await registrarFimFase1('200');

          if (retentativaInterna) {
            return await _executarAtualizacaoMidiasEmSegundoPlano(
              oldIndice: oldIndice,
              newIndice: result.newIndice,
              baseUrl: baseUrl,
              localIndicePath: localIndicePath,
              localEtagPath: localEtagPath,
              responseBytes: result.rawBytes,
              newEtag: result.newEtag,
              forceBypassCache: forceBypassCache,
              ehRetentativaInterna: true,
            );
          }

          _fase2EmAndamento = true;
          _tarefaMidiasEmSegundoPlano =
              _executarAtualizacaoMidiasEmSegundoPlano(
                oldIndice: oldIndice,
                newIndice: result.newIndice,
                baseUrl: baseUrl,
                localIndicePath: localIndicePath,
                localEtagPath: localEtagPath,
                responseBytes: result.rawBytes,
                newEtag: result.newEtag,
                forceBypassCache: forceBypassCache,
              );
          return failedPicos;
        case IndiceUnchanged():
          if (datasetRepository.activeDataset.value == null ||
              datasetRepository.activeDataset.value!.isEmpty) {
            await _loadLocalIndiceAndNotify(localIndicePath);
          }
          final indiceAtual =
              datasetRepository.indiceData.value ??
              await _storage.readLocalIndice(localIndicePath);
          if (indiceAtual != null) {
            await sincronizarCatalogoSeNecessario(
              indiceAtual,
              baseUrl,
              forcarDownloadExperimental: forceBypassCache,
            );
          }
          quantidadeCroquisBaixadosAtualizadosNoUltimoSync.value = 0;
          setUpdatedStatus(noNewUpdates: true);
          await registrarFimFase1('304');
          registrarFase2Vazia(failedPicos);
      }
    } catch (e, stack) {
      AppLogger.instance.logFalhaSyncOuDownload(
        'Falha ao sincronizar o índice com o servidor',
        error: e,
        stackTrace: stack,
      );
      final directory = await getApplicationDocumentsDirectory();
      await _loadLocalIndiceAndNotify(
        datasetRepository.editorDeCroqui.indicePath(directory.path),
      );
      syncStatus.value = SyncStatus.error;
      if (!auto && !AppLogger.isFalhaConexaoOuTimeout(e)) {
        await (_orquestradorAvaliacao ?? OrquestradorAvaliacaoLoja.instancia)
            .registrarAtrito();
      }
      TelemetryService.instance.logResultadoSincronizacao('erro');
      await registrarFimFase1('erro');
      registrarFase2Vazia(failedPicos);
    }
    return failedPicos;
  }

  Future<List<String>> _executarAtualizacaoMidiasEmSegundoPlano({
    required Indice? oldIndice,
    required Indice newIndice,
    required String baseUrl,
    required String localIndicePath,
    required String localEtagPath,
    required Uint8List responseBytes,
    required String? newEtag,
    required bool forceBypassCache,
    bool ehRetentativaInterna = false,
  }) => ReconciliadorMidiasSegundoPlanoSync.executarFase2EmSegundoPlano(
    oldIndice: oldIndice,
    newIndice: newIndice,
    baseUrl: baseUrl,
    localIndicePath: localIndicePath,
    localEtagPath: localEtagPath,
    responseBytes: responseBytes,
    newEtag: newEtag,
    forceBypassCache: forceBypassCache,
    ehRetentativaInterna: ehRetentativaInterna,
    datasetRepository: datasetRepository,
    armazemArtefato: _armazemArtefato,
    storage: _storage,
    syncStatus: syncStatus,
    quantidadeCroquisBaixadosAtualizadosNoUltimoSync:
        quantidadeCroquisBaixadosAtualizadosNoUltimoSync,
    picoAbertoId: picoAbertoId,
    lastSyncWasAuto: lastSyncWasAuto,
    picosAguardandoFase2: _picosAguardandoFase2,
    downloadsPorPicoAtivos: _downloadsPorPicoAtivos,
    diagnosticoDownloadManualPorPico: _diagnosticoDownloadManualPorPico,
    atualizacoesFase2PorPico: _atualizacoesFase2PorPico,
    setUpdatedStatus: setUpdatedStatus,
    baixarOuAtualizarPico: _downloadOrUpdatePico,
    atualizarMetadadosPico: _updatePicoMetadata,
    persistirNovoIndice: _persistNewIndice,
    executarRetentativaBypassInterna: () => _executarSyncIndex(
      auto: lastSyncWasAuto.value,
      forceBypassCache: true,
      retentativaInterna: true,
    ),
    aoConcluirFase2Principal: () {
      _fase2EmAndamento = false;
    },
  );

  Future<void> sincronizarCatalogoSeNecessario(
    Indice indiceAlvo,
    String baseUrl, {
    bool forcarDownloadExperimental = false,
  }) => SincronizadorCatalogoSqlite.sincronizarCatalogoSeNecessario(
    datasetRepository: datasetRepository,
    network: _network,
    indiceAlvo: indiceAlvo,
    baseUrl: baseUrl,
    catalogoUrlOverride: catalogoUrlOverride,
    forcarDownloadExperimental: forcarDownloadExperimental,
  );

  Future<void> _persistNewIndice(
    String localIndicePath,
    String localEtagPath,
    Uint8List responseBytes,
    String? newEtag,
  ) async {
    await _storage.writeLocalIndice(localIndicePath, responseBytes);
    if (newEtag != null) {
      await _storage.writeETag(localEtagPath, newEtag);
    } else {
      await _storage.deleteETag(localEtagPath);
    }
  }

  Future<void> _loadLocalIndiceAndNotify(String localIndicePath) async {
    final localIndice = await _storage.readLocalIndice(localIndicePath);
    if (localIndice != null) {
      await datasetRepository.loadIndiceToMemory(localIndice);
    } else {
      datasetRepository.loadEmpty();
    }
  }

  void setUpdatedStatus({bool noNewUpdates = false}) {
    syncStatus.value = noNewUpdates
        ? SyncStatus.noNewUpdates
        : SyncStatus.justUpdated;
    TelemetryService.instance.logResultadoSincronizacao(
      noNewUpdates ? 'sem_atualizacoes' : 'sucesso',
    );
    Future.delayed(const Duration(seconds: 4), () {
      if (syncStatus.value == SyncStatus.justUpdated ||
          syncStatus.value == SyncStatus.noNewUpdates) {
        syncStatus.value = SyncStatus.updated;
      }
    });
  }

  Future<AgregadorAtualizacoesSync> _downloadOrUpdatePico(
    ResumoCroqui newResumo,
    Directory downloadsDir, {
    bool limparProgressoAoConcluir = true,
  }) => ExecutorIsolateDownloadCroqui.baixarOuAtualizarPico(
    newResumo: newResumo,
    downloadsDir: downloadsDir,
    datasetRepository: datasetRepository,
    baseUrlOverride: baseUrlOverride,
    downloadingCrags: downloadingCrags,
    executorIsolateDownload: executorIsolateDownload,
    pontoEntradaDownloadIsolate: pontoEntradaDownloadIsolate,
    limparProgressoAoConcluir: limparProgressoAoConcluir,
  );

  @visibleForTesting
  void tratarErroDownloadIsolate(String id, DownloadIsolateResult message) =>
      ExecutorIsolateDownloadCroqui.tratarErroDownloadIsolate(id, message);

  Future<void> _updatePicoMetadata(String id, Croqui newPicoData) async {
    final directory = await getApplicationDocumentsDirectory();
    final picos = datasetRepository.activeDataset.value?.availablePicos;
    if (picos == null) return;
    for (final p in picos) {
      if (p.id == id) {
        await datasetRepository.updatePicoMetadata(
          id,
          p,
          directory.path,
          parsedPico: newPicoData,
        );
        break;
      }
    }
  }
}
