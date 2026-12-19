// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import '../../aresta_api/openapi/generated/dart/catalogo.dart';
import '../../aresta_api/proto/generated/indice.pb.dart';
import '../../aresta_api/proto/generated/croqui.pb.dart';
import '../../utils/validador_caminho_confinado.dart';
import '../dataset/normalizador_croqui.dart';
import '../repositorio_dataset.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/services/firebase/performance_telemetria.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/constants/constantes_rede.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:isolate';
import 'cliente_http_aresta.dart';
import 'sync_armazenamento.dart';
import 'sync_rede.dart';
import 'sync_isolate.dart';

import 'package:package_info_plus/package_info_plus.dart';
import 'package:frontend/services/firebase/remote_config.dart';

/// Classe auxiliar que agrega todas as operações de disco (.tmp -> renomeio, deleções)
/// e atualizações de estado em memória (metadados).
/// Utilizada para garantir que **nenhuma** alteração seja efetivada se houver falhas parciais.
class _SyncUpdates {
  final List<String> filesToDelete = [];
  final Map<String, String> filesToRename = {};
  final Map<String, Croqui> metadataToUpdate = {};
  final List<String> failedPicos = [];
  final List<String> picosAtualizadosComSucesso = [];
  bool hasErrors = false;
  bool teveDivergenciaIntegridade = false;
  bool teveFalhaConectividade = false;

  /// Combina as operações pendentes de outro [other] com este agregador.
  void merge(_SyncUpdates other) {
    filesToDelete.addAll(other.filesToDelete);
    filesToRename.addAll(other.filesToRename);
    metadataToUpdate.addAll(other.metadataToUpdate);
    failedPicos.addAll(other.failedPicos);
    picosAtualizadosComSucesso.addAll(other.picosAtualizadosComSucesso);
    if (other.hasErrors) hasErrors = true;
    if (other.teveDivergenciaIntegridade) teveDivergenciaIntegridade = true;
    if (other.teveFalhaConectividade) teveFalhaConectividade = true;
  }
}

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

/// Um serviço responsável por sincronizar os dados locais com o backend remoto.
///
class SyncService {
  static String? baseUrlOverride;
  static String? catalogoUrlOverride;

  static SyncService? _instance;

  /// Instância ativa de [SyncService] compartilhada na sessão para coalescência de sincronizações.
  static SyncService? get instance => _instance;

  final DatasetRepository datasetRepository;
  final ClienteHttpAresta clienteHttp;
  final SyncStorage _storage;
  final SyncNetwork _network;

  /// Notifica os ouvintes sobre o status de sincronização atual.
  final ValueNotifier<SyncStatus> syncStatus = ValueNotifier(
    SyncStatus.updating,
  );

  /// Indica se há algum download de pico em andamento e armazena os IDs dos picos que estão sendo baixados,
  /// juntamente com a porcentagem de progresso (0.0 a 1.0).
  final ValueNotifier<Map<String, double>> downloadingCrags =
      ValueNotifier<Map<String, double>>({});

  /// Controla qual croqui (Pico) está ativamente renderizado na tela (Main Thread/UI).
  ///
  /// O ciclo de vida do mapa (initState/dispose) deve definir este ID.
  /// Serve como um "lock" reativo: o [SyncService] lerá esta variável de forma
  /// síncrona na Event Loop após o término do download no Isolate. Se o ID
  /// do pico baixado for igual a este, a atualização atômica de arquivos
  /// não deve ser aplicada instantaneamente, evitando _crashs_ de leitura.
  final ValueNotifier<String?> picoAbertoId = ValueNotifier<String?>(null);

  /// Se uma atualização atômica for impedida pelo fato de o pico alvo
  /// estar aberto na tela (ver [picoAbertoId]), seu ID será injetado
  /// nesta variável. A interface de mapa a ouve e projeta um Popup
  /// de bloqueio, exigindo do usuário a recarga manual via [commitPendenciasAtomaticas].
  final ValueNotifier<String?> recargaPendentePicoId =
      ValueNotifier<String?>(null);

  /// Guarda atualizações atômicas deferidas pela UI
  final Map<String, _SyncUpdates> _pendenciasAtomicas = {};

  /// Aplica manualmente as pendências atômicas para um croqui específico.
  Future<void> commitPendenciasAtomaticas(String id) async {
    final updates = _pendenciasAtomicas.remove(id);
    if (updates != null) {
      if (updates.filesToDelete.isNotEmpty ||
          updates.filesToRename.isNotEmpty) {
        final docsDir = await getApplicationDocumentsDirectory();
        final raizDownloads = datasetRepository.editorDeCroqui.downloadsPath(
          docsDir.path,
        );
        await _storage.applyAtomicFileUpdates(
          filesToDelete: updates.filesToDelete,
          filesToRename: updates.filesToRename,
          diretorioRaizConfinado: raizDownloads,
        );
      }
      for (final entry in updates.metadataToUpdate.entries) {
        await _updatePicoMetadata(entry.key, entry.value);
      }
      await datasetRepository.updateDatasetAfterDownload(id);
    }

    if (recargaPendentePicoId.value == id) {
      recargaPendentePicoId.value = null;
    }
  }

  /// Indica se a última tentativa de sincronização foi automática (true) ou manual (false).
  final ValueNotifier<bool> lastSyncWasAuto = ValueNotifier<bool>(true);

  /// Quantidade de croquis armazenados localmente que foram atualizados com sucesso
  /// na última sincronização. Permite que a interface decida se deve notificar o usuário
  /// na abertura do app sem emitir avisos caso apenas o catálogo/índice remoto tenha mudado.
  final ValueNotifier<int> quantidadeCroquisBaixadosAtualizadosNoUltimoSync =
      ValueNotifier<int>(0);

  final RemoteConfigService? remoteConfigService;

  @visibleForTesting
  Future<void> Function(
    void Function(DownloadIsolateArgs),
    DownloadIsolateArgs,
  )?
  mockIsolateSpawn;

  @visibleForTesting
  void Function(DownloadIsolateArgs)? pontoEntradaDownloadIsolate;

  SyncService({
    required this.datasetRepository,
    ClienteHttpAresta? client,
    SyncStorage? storage,
    SyncNetwork? network,
    this.remoteConfigService,
    bool registrarComoInstanciaGlobal = true,
  }) : clienteHttp = client ?? ClienteHttpAresta.instancia,
       _storage = storage ?? SyncStorage(),
       _network = network ?? SyncNetwork(client ?? ClienteHttpAresta.instancia) {
    if (registrarComoInstanciaGlobal) {
      _instance = this;
    }
    picoAbertoId.addListener(() {
      final currentOpenId = picoAbertoId.value;
      final idsToCommit = _pendenciasAtomicas.keys
          .where((id) => id != currentOpenId)
          .toList();
      for (final id in idsToCommit) {
        commitPendenciasAtomaticas(id);
      }
    });
  }

  int? _cachedBuildNumber;

  /// Verifica se a versão atual do app está abaixo da `softMinVersion`.
  /// Quando isso acontece, as rotinas de rede do SyncService são bloqueadas.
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

  /// Verifica se houve mudança na versão da base de dados.
  /// Retorna [true] se o cache local estiver numa versão antiga e o app
  /// precisar entrar no modo de Migração (baixar novo índice).
  Future<bool> checkNeedsMigration() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedVersion = prefs.getInt('cached_data_version') ?? 0;
      return NetworkConstants.kDataVersion > cachedVersion;
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        '[SyncService] Falha ao verificar versão da base de dados',
        error: e,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  /// Confirma que a migração foi bem sucedida, gravando a nova versão em cache
  /// para não bloquear o app nos próximos inícios.
  Future<void> confirmMigrationComplete() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('cached_data_version', NetworkConstants.kDataVersion);
    AppLogger.instance.logInfo(
      '[SyncService] Nova versão de dados registrada com sucesso: ${NetworkConstants.kDataVersion}',
    );
  }

  /// Executa o fluxo completo e unificado de migração da base de dados:
  /// 1. Sincroniza o novo catálogo/índice remoto (`syncIndex(auto: false)`).
  /// 2. Rebaixa silenciosamente os croquis que o usuário já havia baixado localmente.
  /// 3. Confirma a conclusão da migração gravando `cached_data_version`.
  ///
  /// Retorna [true] se a migração for concluída com sucesso, ou [false] em caso de falha de rede/erros.
  Future<bool> executarMigracao({bool rebaixarCroquisSalvos = true}) async {
    try {
      await syncIndex(auto: false);
      final falhas = await (_tarefaMidiasEmSegundoPlano ??
          Future.value(<String>[]));
      if (falhas.isNotEmpty ||
          syncStatus.value == SyncStatus.error ||
          syncStatus.value == SyncStatus.offline) {
        AppLogger.instance.logError(
          '[SyncService] Falha ao sincronizar índice durante a migração',
          stackTrace: StackTrace.current,
        );
        return false;
      }

      if (rebaixarCroquisSalvos) {
        final picosSalvos =
            datasetRepository.activeDataset.value?.downloadedPicos ?? [];
        final indice = datasetRepository.indiceData.value;

        if (indice != null && picosSalvos.isNotEmpty) {
          AppLogger.instance.logInfo(
            '[SyncService] Rebaixando ${picosSalvos.length} croquis salvos...',
          );
          for (final pico in picosSalvos) {
            final String id = pico.id;
            final resumos = indice.croquis.where((r) => r.id == id).toList();
            if (resumos.isNotEmpty) {
              await downloadCrag(resumos.first);
            }
          }
        }
      }

      await confirmMigrationComplete();
      AppLogger.instance.logInfo('[SyncService] Migração executada com sucesso.');
      return true;
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        '[SyncService] Erro inesperado ao executar migração',
        error: e,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  final Map<String, Future<bool>> _downloadsPorPicoAtivos = {};
  final Map<String, Future<bool>> _atualizacoesFase2PorPico = {};
  final Map<String, ({bool divergenciaIntegridade, bool falhaConectividade})>
      _diagnosticoDownloadManualPorPico = {};

  /// Realiza o download completo de um Crag e seus arquivos associados para o armazenamento local.
  ///
  /// Chamadas concorrentes para o mesmo `resumo.id` são coalescidas em uma única execução em voo,
  /// prevenindo escrita e `rename` concorrentes sobre arquivos `.tmp`.
  /// [antesDeIniciar] permite executar pré-etapas assíncronas (ex.: solicitação de permissão de
  /// notificações) já com o pico reservado em [downloadingCrags] e sob exclusão mútua.
  Future<bool> downloadCrag(
    ResumoCroqui resumo, {
    Future<void> Function()? antesDeIniciar,
  }) {
    final String id = resumo.id;
    if (id.isNotEmpty) {
      final emVoo = _downloadsPorPicoAtivos[id];
      if (emVoo != null) {
        return emVoo;
      }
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
  }) async {
    final String id = resumo.id;
    final String url = resumo.caminhoRelativo;

    if (url.isEmpty || id.isEmpty) {
      AppLogger.instance.logError(
        'Tentativa de download do pico falhou: ID ou URL vazios. id=$id',
        stackTrace: StackTrace.current,
      );
      return false;
    }

    downloadingCrags.value = {...downloadingCrags.value, id: 0.0};
    try {
      if (await isNetworkDisabled()) {
        AppLogger.instance.logAviso(
          'Download abortado: O aplicativo está em uma versão descontinuada.',
        );
        return false;
      }

      if (antesDeIniciar != null) {
        await antesDeIniciar();
      }

      AppLogger.instance.logInfo('Baixando pico $id de $url...');

      // Garanta que temos o indice local sincronizado com o remoto antes de
      // baixar o pico pra não ter erros de checksum após os downloads.
      await syncIndex(auto: false);

      // Se a Fase 2 do syncIndex já estiver atualizando este pico, aguarda sua conclusão
      // para evitar escrita e renomeação concorrentes sobre os mesmos arquivos .tmp.
      final atualizacaoFase2EmVoo = _atualizacoesFase2PorPico[id];
      if (atualizacaoFase2EmVoo != null) {
        final concluiuNaFase2 = await atualizacaoFase2EmVoo;
        if (concluiuNaFase2) {
          await datasetRepository.updateDatasetAfterDownload(id);
          TelemetryService.instance.logAcaoExplorar(id, 'baixar');
          _diagnosticoDownloadManualPorPico[id] = (
            divergenciaIntegridade: false,
            falhaConectividade: false,
          );
          return true;
        }
      }

      final directory = await getApplicationDocumentsDirectory();
      final downloadsDir = Directory(
        datasetRepository.editorDeCroqui.downloadsPath(directory.path),
      );

      _SyncUpdates updates = await _downloadOrUpdatePico(
        resumo,
        downloadsDir,
        limparProgressoAoConcluir: false,
      );
      bool success = !updates.hasErrors;

      if (!success && updates.teveDivergenciaIntegridade) {
        // Se falhou por divergência de integridade (SHA-256 ou HTTP 4xx), nosso índice local pode estar
        // obsoleto em relação à CDN. Forçamos uma atualização do índice ignorando cache e tentamos de novo.
        AppLogger.instance.logAviso(
          '🛑 [SyncService] Tentativa 1 de download de $id falhou. Forçando atualização do índice ignorando o cache...',
        );
        if (_fase2EmAndamento) {
          // A Fase 2 em curso pode estar aguardando este próprio downloadCrag; atualizamos apenas
          // o índice em memória sem enfileirar nova Fase 2 para evitar espera circular (deadlock).
          await _atualizarIndiceBypassEmMemoria();
        } else {
          await syncIndex(auto: false, forceBypassCache: true);
        }

        final currentIndice = datasetRepository.indiceData.value;
        if (currentIndice != null) {
          final updatedResumoList = currentIndice.croquis
              .where((c) => c.id == id)
              .toList();
          if (updatedResumoList.isNotEmpty) {
            AppLogger.instance.logInfo(
              '[SyncService] Tentando download novamente com o índice atualizado para $id...',
            );
            updates = await _downloadOrUpdatePico(
              updatedResumoList.first,
              downloadsDir,
              limparProgressoAoConcluir: false,
            );
            success = !updates.hasErrors;
          }
        }

        if (!success) {
          AppLogger.instance.logAviso(
            '[SyncService] Falha definitiva no download do croqui $id após retentativa.',
          );
        }
      } else if (!success) {
        AppLogger.instance.logAviso(
          '[SyncService] Falha no download do croqui $id por indisponibilidade de rede.',
        );
      }

      if (success) {
        if (updates.filesToDelete.isNotEmpty ||
            updates.filesToRename.isNotEmpty) {
          await _storage.applyAtomicFileUpdates(
            filesToDelete: updates.filesToDelete,
            filesToRename: updates.filesToRename,
            diretorioRaizConfinado: downloadsDir.path,
          );
        }
        for (final entry in updates.metadataToUpdate.entries) {
          await _updatePicoMetadata(entry.key, entry.value);
        }
        await datasetRepository.updateDatasetAfterDownload(id);
        TelemetryService.instance.logAcaoExplorar(id, 'baixar');
      }

      _diagnosticoDownloadManualPorPico[id] = (
        divergenciaIntegridade: updates.teveDivergenciaIntegridade,
        falhaConectividade: updates.teveFalhaConectividade,
      );
      return success;
    } catch (e, stack) {
      _diagnosticoDownloadManualPorPico[id] = (
        divergenciaIntegridade: false,
        falhaConectividade: AppLogger.isFalhaConexaoOuTimeout(e),
      );
      AppLogger.instance.logFalhaSyncOuDownload(
        'Erro ao baixar croqui $id',
        error: e,
        stackTrace: stack,
      );
    } finally {
      downloadingCrags.value = {...downloadingCrags.value}..remove(id);
    }
    return false;
  }

  Future<List<String>>? _activeSyncFuture;
  Future<List<String>>? _tarefaMidiasEmSegundoPlano;
  bool _fase2EmAndamento = false;
  Future<List<String>>? _syncBypassPendenteFuture;
  bool _bypassPendenteAuto = true;

  /// Retorna a tarefa assíncrona em segundo plano de sincronização de thumbnails,
  /// croquis baixados e sessão online iniciada pela última chamada de [syncIndex].
  Future<List<String>>? get tarefaMidiasEmSegundoPlano =>
      _tarefaMidiasEmSegundoPlano;

  /// Busca o `indice.binarypb` ignorando o cache HTTP e atualiza o índice em memória
  /// sem disparar nova Fase 2 paralela, evitando espera circular quando [downloadCrag]
  /// é aguardado por uma Fase 2 ativa.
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

  /// Sincroniza o índice mestre com o servidor remoto sob exclusão mútua de ciclo completo.
  ///
  /// Aguarda apenas a Fase 1 rápida (`indice.binarypb` via ETag + sincronização delta
  /// de `catalogo.db`) e dispara em segundo plano ([tarefaMidiasEmSegundoPlano])
  /// a Fase 2 pesada (thumbnails, croquis offline desatualizados e recarga da sessão online ativa).
  ///
  /// Garante no máximo um ciclo (`Fase 1 + Fase 2`) em execução por vez:
  /// - Chamadas sem [forceBypassCache] recebidas durante a Fase 1 compartilham a Fase 1 ativa;
  ///   recebidas durante a Fase 2 retornam imediatamente compartilhando a mesma
  ///   [tarefaMidiasEmSegundoPlano] e promovendo [lastSyncWasAuto] para `false` quando manuais.
  /// - Chamadas com [forceBypassCache] recebidas durante um ciclo ativo aguardam o término da
  ///   Fase 2 atual e se coalescem em uma única rodada subsequente.
  Future<List<String>> syncIndex({
    bool auto = true,
    bool forceBypassCache = false,
  }) {
    if (!forceBypassCache) {
      if (_activeSyncFuture != null) {
        if (!auto) {
          lastSyncWasAuto.value = false;
        }
        return _activeSyncFuture!;
      }
      if (_fase2EmAndamento) {
        if (!auto) {
          lastSyncWasAuto.value = false;
        }
        return Future<List<String>>.value(<String>[]);
      }
      return _iniciarCicloSync(auto: auto, forceBypassCache: false);
    }

    if (_activeSyncFuture != null || _fase2EmAndamento) {
      if (!auto) {
        _bypassPendenteAuto = false;
      }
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

  /// Inicia a Fase 1 de um novo ciclo de sincronização, registrando [_activeSyncFuture].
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

  /// Aguarda a conclusão do ciclo atual (`Fase 1 + Fase 2`) antes de disparar a rodada
  /// única coalescida com `forceBypassCache: true`.
  Future<List<String>> _aguardarCicloAtualEExecutarBypass({
    required VoidCallback aoLiberarFila,
  }) async {
    try {
      while (_activeSyncFuture != null || _fase2EmAndamento) {
        final fase1 = _activeSyncFuture;
        if (fase1 != null) {
          await fase1.catchError((_) => <String>[]);
        }
        final fase2 = _tarefaMidiasEmSegundoPlano;
        if (_fase2EmAndamento && fase2 != null) {
          await fase2.catchError((_) => <String>[]);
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
    final List<String> failedPicos = [];
    final cronometroFase1 = Stopwatch()..start();
    final String origemSync = auto ? 'auto' : 'manual';
    final String modoSync =
        datasetRepository.editorDeCroqui.isExperimentalMode.value
            ? 'experimental'
            : 'oficial';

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
        cronometroFase1.stop();
        await ServicoPerformance.instancia.registrarSyncIndexFase1(
          duracaoMs: cronometroFase1.elapsedMilliseconds,
          statusHttp: 'erro',
          origem: origemSync,
          modo: modoSync,
        );
        registrarFase2Vazia(failedPicos);
        return failedPicos;
      }

      AppLogger.instance.logInfo(
        'Buscando banco de dados em tempo real de $baseUrl/indice.binarypb...',
      );

      final localEtag = await _storage.readETag(localEtagPath);
      AppLogger.instance.logInfo(
        '[SyncService] 🔍 ETag Local sendo enviado na requisição: $localEtag',
      );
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
          cronometroFase1.stop();
          await ServicoPerformance.instancia.registrarSyncIndexFase1(
            duracaoMs: cronometroFase1.elapsedMilliseconds,
            statusHttp: 'offline',
            origem: origemSync,
            modo: modoSync,
          );
          registrarFase2Vazia(failedPicos);
          return failedPicos;
        case IndiceErroServidor(:final statusCode):
          if (statusCode == 404 && editorDeCroqui.isExperimentalMode.value) {
            AppLogger.instance.logAviso(
              '[SyncService] Sessão experimental expirada (HTTP 404). Encerrando modo experimental e restaurando catálogo oficial.',
            );
            await editorDeCroqui.nukeExperimentalData();
            await datasetRepository.init();
            syncStatus.value = SyncStatus.updated;
            editorDeCroqui.notificarSessaoExperimentalExpirada();
            cronometroFase1.stop();
            await ServicoPerformance.instancia.registrarSyncIndexFase1(
              duracaoMs: cronometroFase1.elapsedMilliseconds,
              statusHttp: 'erro',
              origem: origemSync,
              modo: modoSync,
            );
            registrarFase2Vazia(failedPicos);
            return failedPicos;
          }
          await _loadLocalIndiceAndNotify(localIndicePath);
          syncStatus.value = SyncStatus.error;
          TelemetryService.instance.logResultadoSincronizacao('erro');
          cronometroFase1.stop();
          await ServicoPerformance.instancia.registrarSyncIndexFase1(
            duracaoMs: cronometroFase1.elapsedMilliseconds,
            statusHttp: 'erro',
            origem: origemSync,
            modo: modoSync,
          );
          registrarFase2Vazia(failedPicos);
          return failedPicos;
        case IndiceUpdated():
          final responseBytes = result.rawBytes;
          final newIndice = result.newIndice;
          final oldIndice = await _storage.readLocalIndice(localIndicePath);

          await datasetRepository.loadIndiceToMemory(newIndice);

          await sincronizarCatalogoSeNecessario(
            newIndice,
            baseUrl,
            forcarDownloadExperimental: forceBypassCache,
          );

          cronometroFase1.stop();
          await ServicoPerformance.instancia.registrarSyncIndexFase1(
            duracaoMs: cronometroFase1.elapsedMilliseconds,
            statusHttp: '200',
            origem: origemSync,
            modo: modoSync,
          );

          if (retentativaInterna) {
            return await _executarAtualizacaoMidiasEmSegundoPlano(
              oldIndice: oldIndice,
              newIndice: newIndice,
              baseUrl: baseUrl,
              localIndicePath: localIndicePath,
              localEtagPath: localEtagPath,
              responseBytes: responseBytes,
              newEtag: result.newEtag,
              auto: auto,
              forceBypassCache: forceBypassCache,
              ehRetentativaInterna: true,
            );
          }

          _fase2EmAndamento = true;
          final tarefa = _executarAtualizacaoMidiasEmSegundoPlano(
            oldIndice: oldIndice,
            newIndice: newIndice,
            baseUrl: baseUrl,
            localIndicePath: localIndicePath,
            localEtagPath: localEtagPath,
            responseBytes: responseBytes,
            newEtag: result.newEtag,
            auto: auto,
            forceBypassCache: forceBypassCache,
          );
          _tarefaMidiasEmSegundoPlano = tarefa;
          return failedPicos;
        case IndiceUnchanged():
          AppLogger.instance.logInfo(
            '[SyncService] Índice 304 Not Modified - Nenhuma atualização necessária.',
          );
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
          cronometroFase1.stop();
          await ServicoPerformance.instancia.registrarSyncIndexFase1(
            duracaoMs: cronometroFase1.elapsedMilliseconds,
            statusHttp: '304',
            origem: origemSync,
            modo: modoSync,
          );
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
      TelemetryService.instance.logResultadoSincronizacao('erro');
      cronometroFase1.stop();
      await ServicoPerformance.instancia.registrarSyncIndexFase1(
        duracaoMs: cronometroFase1.elapsedMilliseconds,
        statusHttp: 'erro',
        origem: origemSync,
        modo: modoSync,
      );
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
    required bool auto,
    required bool forceBypassCache,
    bool ehRetentativaInterna = false,
  }) async {
    final cronometroFase2 = Stopwatch()..start();
    final List<String> failedPicos = [];
    final globalUpdates = _SyncUpdates();
    final picosReservadosNaFase2 = <String, Completer<bool>>{};
    var commitConcluidoComSucesso = false;

    try {
      final thumbUpdates = await _syncThumbnails(
        oldIndice,
        newIndice,
        baseUrl,
      );
      globalUpdates.merge(thumbUpdates);

      final croquiUpdates = await _checkForUpdates(
        oldIndice,
        newIndice,
        picosReservadosNaFase2: picosReservadosNaFase2,
      );
      globalUpdates.merge(croquiUpdates);

      if (globalUpdates.failedPicos.isNotEmpty) {
        failedPicos.addAll(globalUpdates.failedPicos);
      }

      if (failedPicos.isEmpty && !globalUpdates.hasErrors) {
        if (globalUpdates.filesToRename.isNotEmpty) {
          AppLogger.instance.logInfo(
            '🔄 [SyncService] Arquivos atualizados/renomeados no syncIndex (${globalUpdates.filesToRename.length}):',
          );
          for (final entrada in globalUpdates.filesToRename.entries) {
            AppLogger.instance.logInfo(
              '   • ${entrada.key} -> ${entrada.value}',
            );
          }
        }
        if (globalUpdates.filesToDelete.isNotEmpty) {
          AppLogger.instance.logInfo(
            '🗑️ [SyncService] Arquivos removidos no syncIndex (${globalUpdates.filesToDelete.length}):',
          );
          for (final arquivo in globalUpdates.filesToDelete) {
            AppLogger.instance.logInfo('   • $arquivo');
          }
        }

        if (globalUpdates.filesToDelete.isNotEmpty ||
            globalUpdates.filesToRename.isNotEmpty) {
          final docsDir = await getApplicationDocumentsDirectory();
          final raizDownloads = datasetRepository.editorDeCroqui.downloadsPath(
            docsDir.path,
          );
          await _storage.applyAtomicFileUpdates(
            filesToDelete: globalUpdates.filesToDelete,
            filesToRename: globalUpdates.filesToRename,
            diretorioRaizConfinado: raizDownloads,
          );
        }

        for (final entry in globalUpdates.metadataToUpdate.entries) {
          await _updatePicoMetadata(entry.key, entry.value);
        }

        await _persistNewIndice(
          localIndicePath,
          localEtagPath,
          responseBytes,
          newEtag,
        );

        commitConcluidoComSucesso = true;

        datasetRepository.invalidarCroquisObsoletos(
          oldIndice: oldIndice,
          novoIndice: newIndice,
          picosAtualizados: globalUpdates.picosAtualizadosComSucesso,
          picoAbertoId: picoAbertoId.value,
        );

        await _atualizarCroquiSessaoOnlineAtivaSeNecessario(
          newIndice: newIndice,
          baseUrl: baseUrl,
          picosOfflineAtualizados: globalUpdates.picosAtualizadosComSucesso,
        );

        quantidadeCroquisBaixadosAtualizadosNoUltimoSync.value =
            globalUpdates.picosAtualizadosComSucesso.length;
        setUpdatedStatus();

        cronometroFase2.stop();
        final int qtdThumbs = thumbUpdates.filesToRename.length;
        final int qtdPicos = globalUpdates.picosAtualizadosComSucesso.length;
        final bool teveAtualizacao = qtdThumbs > 0 ||
            qtdPicos > 0 ||
            globalUpdates.filesToDelete.isNotEmpty;
        await ServicoPerformance.instancia.registrarSyncIndexFase2(
          duracaoMs: cronometroFase2.elapsedMilliseconds,
          teveAtualizacao: teveAtualizacao,
          qtdPicosAtualizados: qtdPicos,
          qtdThumbs: qtdThumbs,
        );
      } else {
        AppLogger.instance.logAviso(
          '[SyncService] Falha na atualização de ${failedPicos.length} picos ou nas thumbnails. O índice não será sobrescrito.',
        );
        if (!forceBypassCache && globalUpdates.teveDivergenciaIntegridade) {
          AppLogger.instance.logAviso(
            '[SyncService] Falha na atualização de picos possivelmente devido a cache stale. Tentando novamente forçando bypass de cache...',
          );
          final fallbackFailedPicos = await _executarSyncIndex(
            auto: lastSyncWasAuto.value,
            forceBypassCache: true,
            retentativaInterna: true,
          );
          final retentativaOk =
              fallbackFailedPicos.isEmpty &&
              syncStatus.value != SyncStatus.offline &&
              syncStatus.value != SyncStatus.error;
          commitConcluidoComSucesso = retentativaOk;
          if (retentativaOk || fallbackFailedPicos.isNotEmpty) {
            failedPicos.clear();
            failedPicos.addAll(fallbackFailedPicos);
          }
        } else {
          if (forceBypassCache) {
            AppLogger.instance.logAviso(
              '[SyncService] Falha definitiva na sincronização após tentativa de bypass de cache.',
            );
          }
          final bool somenteFalhaConectividade =
              globalUpdates.teveFalhaConectividade &&
              !globalUpdates.teveDivergenciaIntegridade;
          syncStatus.value = somenteFalhaConectividade
              ? SyncStatus.offline
              : SyncStatus.error;
          TelemetryService.instance.logResultadoSincronizacao('erro');
          cronometroFase2.stop();
          await ServicoPerformance.instancia.registrarSyncIndexFase2(
            duracaoMs: cronometroFase2.elapsedMilliseconds,
            teveAtualizacao: false,
            qtdPicosAtualizados: 0,
            qtdThumbs: 0,
          );
        }
      }
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        '[SyncService] Erro inesperado durante a Fase 2 da sincronização',
        error: e,
        stackTrace: stackTrace,
      );
      syncStatus.value = SyncStatus.error;
      TelemetryService.instance.logResultadoSincronizacao('erro');
      cronometroFase2.stop();
      await ServicoPerformance.instancia.registrarSyncIndexFase2(
        duracaoMs: cronometroFase2.elapsedMilliseconds,
        teveAtualizacao: false,
        qtdPicosAtualizados: 0,
        qtdThumbs: 0,
      );
    } finally {
      for (final entry in picosReservadosNaFase2.entries) {
        if (identical(_atualizacoesFase2PorPico[entry.key], entry.value.future)) {
          _atualizacoesFase2PorPico.remove(entry.key);
        }
        if (!entry.value.isCompleted) {
          entry.value.complete(commitConcluidoComSucesso);
        }
      }
      if (!ehRetentativaInterna) {
        _fase2EmAndamento = false;
      }
    }
    return failedPicos;
  }

  /// Verifica se o croqui atualmente aberto em sessão online ([picoAbertoId]) sofreu
  /// alteração de checksum no [newIndice] e, caso positivo, baixa o novo `.binarypb`
  /// em segundo plano e notifica a UI para atualização reativa sem ejetar o usuário.
  Future<void> _atualizarCroquiSessaoOnlineAtivaSeNecessario({
    required Indice newIndice,
    required String baseUrl,
    required List<String> picosOfflineAtualizados,
  }) async {
    final abertoId = picoAbertoId.value;
    if (abertoId == null || abertoId.isEmpty) return;
    if (picosOfflineAtualizados.contains(abertoId) ||
        datasetRepository.isPicoDownloaded(abertoId)) {
      return;
    }

    final croquiOnlineAtual =
        datasetRepository.gerenciadorSessaoOnline.obterCroquiOnline(abertoId);
    if (croquiOnlineAtual == null) return;

    final novoResumo =
        newIndice.croquis.where((r) => r.id == abertoId).firstOrNull;
    if (novoResumo == null || novoResumo.caminhoRelativo.isEmpty) return;

    final novoChecksum = novoResumo.checksumSha256Croqui;
    final checksumMemoria =
        datasetRepository.gerenciadorSessaoOnline.obterChecksum(abertoId);
    if (checksumMemoria == null ||
        checksumMemoria.isEmpty ||
        checksumMemoria == novoChecksum) {
      return;
    }

    final queryParam = novoChecksum.isNotEmpty ? '?v=$novoChecksum' : '';
    final url = '$baseUrl/${novoResumo.caminhoRelativo}$queryParam';
    final croquiAtualizado =
        await datasetRepository.servicoCroquiOnline.carregarCroquiRemoto(
      url,
      picoId: abertoId,
      checksumSha256: novoChecksum,
    );
    if (croquiAtualizado != null) {
      datasetRepository.notificarAtualizacaoSessaoOnline(abertoId);
      datasetRepository.notificarCroquiOnlineAtualizadoNaUI(
        croquiAtualizado.nome.isNotEmpty ? croquiAtualizado.nome : abertoId,
      );
    }
  }

  /// Verifica se a versão do banco local `catalogo.db` coincide com [indiceAlvo.versaoCatalogo].
  ///
  /// Caso o `catalogo.db` ainda não exista localmente (e não esteja em modo experimental),
  /// copia primeiro o `catalogo.db` do preload e em seguida verifica se há atualização:
  /// - No modo experimental, baixa `$baseUrl/catalogo.db` diretamente do servidor de prévia.
  /// - No modo oficial, consulta o endpoint `/sync` (`catalogo.arestaclimb.com/sync`) e aplica
  ///   o delta transacional (`apply_delta`) ou substitui o arquivo completo (`full_download`).
  Future<void> sincronizarCatalogoSeNecessario(
    Indice indiceAlvo,
    String baseUrl, {
    bool forcarDownloadExperimental = false,
  }) async {
    final isExperimental =
        datasetRepository.editorDeCroqui.isExperimentalMode.value;
    final versaoDestino = indiceAlvo.versaoCatalogo;
    if (versaoDestino.isEmpty && !isExperimental) return;

    final repoCatalogo = datasetRepository.repositorioCatalogo;
    var versaoLocal = await repoCatalogo.obterVersaoCatalogo();

    if (!isExperimental && versaoLocal.isEmpty) {
      final directory = await getApplicationDocumentsDirectory();
      final localCatalogoPath = datasetRepository.editorDeCroqui.catalogoPath(
        directory.path,
      );
      await datasetRepository.extratorAssets.extrairCatalogoPreload(
        docsPath: directory.path,
        catalogoPath: localCatalogoPath,
        bundle: datasetRepository.assetBundle,
      );
      versaoLocal = await repoCatalogo.obterVersaoCatalogo();
    }

    if (versaoLocal.isNotEmpty &&
        versaoLocal == versaoDestino &&
        !(isExperimental && forcarDownloadExperimental)) {
      return;
    }

    if (isExperimental || versaoLocal.isEmpty) {
      final versaoCacheBusting = (isExperimental && forcarDownloadExperimental)
          ? '${versaoDestino}_${DateTime.now().millisecondsSinceEpoch}'
          : versaoDestino;
      final bytes = await _network.baixarCatalogoCompleto(
        baseUrl,
        versaoCatalogo: versaoCacheBusting,
      );
      if (bytes != null) {
        await repoCatalogo.substituirBancoCompleto(bytes);
      }
      return;
    }

    final urlCatalogo = catalogoUrlOverride ?? urlServidorPadraoCatalogo;
    final resposta = await _network.consultarSyncCatalogo(
      versaoLocal: versaoLocal,
      versaoDestino: versaoDestino,
      urlBaseCatalogo: urlCatalogo,
    );

    if (resposta == null) {
      AppLogger.instance.logAviso(
        '[SyncService] Não foi possível sincronizar catalogo.db (de "$versaoLocal" para "$versaoDestino"). Mantendo versão local.',
      );
      return;
    }

    if (resposta.acao == 'apply_delta') {
      await repoCatalogo.aplicarDelta(resposta);
      AppLogger.instance.logInfo(
        '[SyncService] Catálogo SQLite atualizado via delta para a versão $versaoDestino.',
      );
    } else if (resposta.acao == 'full_download') {
      final bytes = await _network.baixarCatalogoCompleto(
        baseUrl,
        versaoCatalogo: versaoDestino,
      );
      if (bytes != null) {
        await repoCatalogo.substituirBancoCompleto(bytes);
        AppLogger.instance.logInfo(
          '[SyncService] Catálogo SQLite atualizado via full_download para a versão $versaoDestino.',
        );
      }
    }
  }

  /// Grava o novo índice baixado em disco, garantindo que o arquivo `.etag`
  /// seja mantido atualizado para habilitar cache HTTP (304 Not Modified).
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

  /// Carrega o arquivo `indice.binarypb` salvo localmente na memória,
  /// inicializando a visualização de mapas. Se falhar, limpa o repositório.
  Future<void> _loadLocalIndiceAndNotify(String localIndicePath) async {
    final localIndice = await _storage.readLocalIndice(localIndicePath);
    if (localIndice != null) {
      await datasetRepository.loadIndiceToMemory(localIndice);
    } else {
      datasetRepository.loadEmpty();
    }
  }

  /// Troca o status da sincronização para recém-atualizado e agenda a transição
  /// automática para "concluído/atualizado" após alguns segundos.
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

  /// Compara o índice baixado (`newIndice`) com o antigo (`oldIndice`) para identificar
  /// quais Croquis já armazenados localmente sofreram alterações (baseado no sha256).
  /// Caso alterações sejam detectadas, os baixa novamente de forma transparente,
  /// registrando cada pico reservado em [picosReservadosNaFase2] para coordenação com [downloadCrag].
  Future<_SyncUpdates> _checkForUpdates(
    Indice? oldIndice,
    Indice newIndice, {
    Map<String, Completer<bool>>? picosReservadosNaFase2,
  }) async {
    final updates = _SyncUpdates();
    AppLogger.instance.logInfo('Checking for outdated picos...');
    syncStatus.value = SyncStatus.updating;
    final directory = await getApplicationDocumentsDirectory();
    final downloadsDir = Directory(
      datasetRepository.editorDeCroqui.downloadsPath(directory.path),
    );

    if (!await downloadsDir.exists()) {
      setUpdatedStatus();
      return updates;
    }

    try {
      for (var newResumo in newIndice.croquis) {
        final slugId = ValidadorCaminhoConfinado.validarSlugPico(newResumo.id);
        final pastaPico = ValidadorCaminhoConfinado.resolverCaminhoConfinado(
          downloadsDir.path,
          slugId,
        );
        final picoFilePath = '$pastaPico/compilado.binarypb';
        final legacyPicoFilePath = '$pastaPico/$slugId.binarypb';
        if (await File(picoFilePath).exists() ||
            await File(legacyPicoFilePath).exists()) {
          bool needsUpdate = false;

          if (oldIndice == null) {
            // Fallback de Breaking Change: o indice local antigo estava corrompido ou era ilegível.
            // Para garantir que o usuário não fique com picos velhos "presos" sem o novo formato,
            // forçamos o update de todos os picos que estiverem presentes no armazenamento local.
            needsUpdate = true;
          } else {
            final oldResumoList = oldIndice.croquis
                .where((c) => c.id == newResumo.id)
                .toList();

            if (oldResumoList.isNotEmpty) {
              final oldResumo = oldResumoList.first;
              needsUpdate =
                  oldResumo.checksumSha256Croqui !=
                  newResumo.checksumSha256Croqui;
            } else {
              // Pico existe no disco mas não estava no índice antigo. Pode ter sido um download incompleto.
              needsUpdate = true;
            }
          }

          if (needsUpdate) {
            final downloadManualAtivo = _downloadsPorPicoAtivos[newResumo.id];
            if (downloadManualAtivo != null) {
              final concluiuManual = await downloadManualAtivo;
              if (concluiuManual) {
                updates.picosAtualizadosComSucesso.add(newResumo.id);
              } else {
                updates.failedPicos.add(newResumo.nome);
                updates.hasErrors = true;
                final diag = _diagnosticoDownloadManualPorPico[newResumo.id];
                if (diag != null) {
                  updates.teveDivergenciaIntegridade =
                      updates.teveDivergenciaIntegridade ||
                      diag.divergenciaIntegridade;
                  updates.teveFalhaConectividade =
                      updates.teveFalhaConectividade || diag.falhaConectividade;
                }
              }
              continue;
            }
            if (picosReservadosNaFase2 != null) {
              final completerPico = Completer<bool>();
              picosReservadosNaFase2[newResumo.id] = completerPico;
              _atualizacoesFase2PorPico[newResumo.id] = completerPico.future;
            }
            AppLogger.instance.logInfo(
              'Pico ${newResumo.id} requires update (outdated or fallback). Updating...',
            );
            final picoUpdates = await _downloadOrUpdatePico(
              newResumo,
              downloadsDir,
            );
            if (picoUpdates.hasErrors) {
              updates.failedPicos.add(newResumo.nome);
              updates.hasErrors = true;
              if (picoUpdates.teveDivergenciaIntegridade) {
                updates.teveDivergenciaIntegridade = true;
              }
              if (picoUpdates.teveFalhaConectividade) {
                updates.teveFalhaConectividade = true;
              }
            } else {
              updates.picosAtualizadosComSucesso.add(newResumo.id);
              updates.merge(picoUpdates);
            }
          }
        }
      }
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        'Erro crítico durante atualização de picos',
        error: e,
        stackTrace: stackTrace,
      );
      updates.hasErrors = true;
    }

    AppLogger.instance.logInfo('Background update check complete.');
    return updates;
  }

  /// Sincroniza as thumbnails globais para a tela "Explorar" em `$downloadsRoot/thumbnails/`.
  /// Baixa as thumbnails de todos os picos do índice caso elas sejam novas ou tenham mudado,
  /// respeitando o isolamento entre o modo oficial e o modo experimental, e remove o
  /// diretório legado `$docsDir/thumbnails/` caso ainda exista.
  Future<_SyncUpdates> _syncThumbnails(
    Indice? oldIndice,
    Indice newIndice,
    String baseUrl,
  ) async {
    final updates = _SyncUpdates();
    try {
      final directory = await getApplicationDocumentsDirectory();
      final legacyThumbnailsDir = Directory('${directory.path}/thumbnails');
      if (await legacyThumbnailsDir.exists()) {
        try {
          await legacyThumbnailsDir.delete(recursive: true);
        } catch (_) {}
      }

      final downloadsPath =
          datasetRepository.editorDeCroqui.downloadsPath(directory.path);
      final thumbnailsDir = Directory('$downloadsPath/thumbnails');
      if (!await thumbnailsDir.exists()) {
        await thumbnailsDir.create(recursive: true);
      }

      final Map<String, String> oldHashes = {};
      final Set<String> oldIds = {};
      if (oldIndice != null) {
        for (var c in oldIndice.croquis) {
          oldIds.add(c.id);
          if (c.checksumSha256Thumbnail.isNotEmpty) {
            oldHashes[c.id] = c.checksumSha256Thumbnail;
          }
        }
      }

      final Set<String> newIdsWithThumbs = newIndice.croquis
          .where((c) => c.checksumSha256Thumbnail.isNotEmpty)
          .map((c) => c.id)
          .toSet();

      for (var oldId in oldIds) {
        if (!newIdsWithThumbs.contains(oldId) &&
            ValidadorCaminhoConfinado.ehSlugPicoValido(oldId)) {
          final thumbPath = ValidadorCaminhoConfinado.resolverCaminhoConfinado(
            thumbnailsDir.path,
            '$oldId.webp',
          );
          if (await File(thumbPath).exists()) {
            updates.filesToDelete.add(thumbPath);
          }
        }
      }

      final List<({String url, String thumbPath, String tmpPath, String newHash})>
          thumbnailsPendentes = [];

      for (var newResumo in newIndice.croquis) {
        if (newResumo.checksumSha256Thumbnail.isEmpty) continue;

        final id = ValidadorCaminhoConfinado.validarSlugPico(newResumo.id);
        final newHash = newResumo.checksumSha256Thumbnail;
        final oldHash = oldHashes[id];

        final thumbPath = ValidadorCaminhoConfinado.resolverCaminhoConfinado(
          thumbnailsDir.path,
          '$id.webp',
        );
        final thumbFile = File(thumbPath);

        bool needsDownload = false;

        if (oldHash != newHash) {
          needsDownload = true;
        } else if (!await thumbFile.exists()) {
          // Se o hash é o mesmo, mas o arquivo não está no disco, baixe novamente.
          needsDownload = true;
        }

        if (needsDownload) {
          thumbnailsPendentes.add((
            url: '$baseUrl/thumbnails/$id.webp',
            thumbPath: thumbPath,
            tmpPath: '$thumbPath.tmp',
            newHash: newHash,
          ));
        }
      }

      // Executa os downloads de thumbnails com concorrência limitada e curto-circuito em queda de rede
      if (thumbnailsPendentes.isNotEmpty) {
        AppLogger.instance.logInfo(
          'Baixando ${thumbnailsPendentes.length} thumbnails...',
        );
        final results = await executarLoteComConcorrenciaLimitada(
          itens: thumbnailsPendentes,
          limiteConcorrencia: kLimiteConcorrenciaDownloads,
          deveAbortarFila: () => updates.teveFalhaConectividade,
          executarItem: (item) async {
            final res = await _downloadFileAtomic(
              item.url,
              item.tmpPath,
              item.newHash,
            );
            if (res.sucesso) {
              updates.filesToRename[item.tmpPath] = item.thumbPath;
            }
            if (res.divergenciaIntegridade) {
              updates.teveDivergenciaIntegridade = true;
            }
            if (res.falhaConectividade) {
              updates.teveFalhaConectividade = true;
            }
            return res.sucesso;
          },
        );
        if (results.length < thumbnailsPendentes.length ||
            results.any((success) => !success)) {
          updates.hasErrors = true;
        }
      }
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        'Erro ao sincronizar thumbnails globais',
        error: e,
        stackTrace: stackTrace,
      );
      updates.hasErrors = true;
    }
    return updates;
  }

  /// Atualiza ou baixa um pico e sincroniza suas imagens de forma atômica.
  /// Retorna _SyncUpdates com as alterações pendentes. Se houver erro, retorna _SyncUpdates com hasErrors=true.
  /// NOTA: Essa função deve ser chamada após garantir que o índice já está atualizado.
  Future<_SyncUpdates> _downloadOrUpdatePico(
    ResumoCroqui newResumo,
    Directory downloadsDir, {
    bool limparProgressoAoConcluir = true,
  }) async {
    final updates = _SyncUpdates();
    final currentIndice = datasetRepository.indiceData.value;
    if (currentIndice == null) {
      updates.hasErrors = true;
      return updates;
    }

    final latestResumoList = currentIndice.croquis
        .where((c) => c.id == newResumo.id)
        .toList();
    if (latestResumoList.isEmpty) {
      AppLogger.instance.logError(
        'Croqui ${newResumo.id} não foi encontrado no índice atualizado.',
        stackTrace: StackTrace.current,
      );
      updates.hasErrors = true;
      return updates;
    }

    final latestResumo = latestResumoList.first;

    final baseUrl =
        baseUrlOverride ?? datasetRepository.editorDeCroqui.activeBaseUrl;
    final id = ValidadorCaminhoConfinado.validarSlugPico(latestResumo.id);

    if (baseUrl.isEmpty) {
      AppLogger.instance.logError(
        'Base URL vazia ao tentar baixar croqui $id.',
        stackTrace: StackTrace.current,
      );
      updates.hasErrors = true;
      return updates;
    }
    final receivePort = ReceivePort();
    final errorPort = ReceivePort();
    final exitPort = ReceivePort();
    var concluiuFluxoIsolate = false;
    try {
      String? tempCacheDirPath;
      try {
        final tempDir = await getTemporaryDirectory();
        tempCacheDirPath = '${tempDir.path}/temp_cache';
      } catch (_) {}

      final args = DownloadIsolateArgs(
        newResumoBytes: latestResumo.writeToBuffer(),
        downloadsDirPath: downloadsDir.path,
        baseUrl: baseUrl,
        sendPort: receivePort.sendPort,
        tempCacheDirPath: tempCacheDirPath,
      );

      errorPort.listen((dynamic erroBruto) {
        if (concluiuFluxoIsolate) return;
        concluiuFluxoIsolate = true;
        updates.hasErrors = true;
        final parErro = erroBruto as List<dynamic>;
        final Object erroIsolate = parErro[0] as Object;
        final trilhaIsolate = StackTrace.fromString(parErro[1].toString());
        AppLogger.instance.logError(
          'Erro fatal não tratado no Isolate de download do croqui $id',
          error: erroIsolate,
          stackTrace: trilhaIsolate,
        );
        receivePort.close();
      });

      exitPort.listen((_) async {
        await Future<void>.delayed(Duration.zero);
        if (concluiuFluxoIsolate) return;
        concluiuFluxoIsolate = true;
        updates.hasErrors = true;
        AppLogger.instance.logError(
          'Isolate de download do croqui $id encerrou abruptamente sem enviar resultado.',
          stackTrace: StackTrace.current,
        );
        receivePort.close();
      });

      AppLogger.instance.logInfo('[SyncService] Iniciando download do croqui $id a partir de: $baseUrl');
      if (mockIsolateSpawn != null) {
        await mockIsolateSpawn!(downloadIsolateMain, args);
      } else {
        await Isolate.spawn(
          pontoEntradaDownloadIsolate ?? downloadIsolateMain,
          args,
          errorsAreFatal: true,
          onError: errorPort.sendPort,
          onExit: exitPort.sendPort,
        );
      }

      await for (final message in receivePort) {
        if (message is double) {
          downloadingCrags.value = {...downloadingCrags.value, id: message};
        } else if (message is DownloadIsolateResult) {
          concluiuFluxoIsolate = true;
          receivePort.close();

          if (message.error != null) {
            tratarErroDownloadIsolate(id, message);
            updates.hasErrors = true;
            if (message.teveDivergenciaIntegridade) {
              updates.teveDivergenciaIntegridade = true;
            }
            if (message.teveFalhaConectividade) {
              updates.teveFalhaConectividade = true;
            }
            return updates;
          }

          updates.filesToDelete.addAll(message.filesToDelete);
          updates.filesToRename.addAll(message.filesToRename);

          if (message.newPicoDataBytes != null) {
            final newPicoData = NormalizadorCroqui.deBuffer(message.newPicoDataBytes!);
            updates.metadataToUpdate[id] = newPicoData;
          }

          TelemetryService.instance.logAtualizarCroqui(
            id,
            latestResumo.checksumSha256Croqui,
            latestResumo.timestampUpdate.toDateTime().toIso8601String(),
          );
          AppLogger.instance.logInfo('Updated pico $id successfully (pending atomic apply).');
          return updates;
        }
      }
      return updates;
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        'Erro crítico durante o download do pico $id',
        error: e,
        stackTrace: stackTrace,
      );
      updates.hasErrors = true;
      return updates;
    } finally {
      concluiuFluxoIsolate = true;
      receivePort.close();
      errorPort.close();
      exitPort.close();
      if (limparProgressoAoConcluir) {
        downloadingCrags.value = {...downloadingCrags.value}..remove(id);
      }
    }
  }

  /// Trata o erro emitido pelo isolate de download em background, repassando ao [AppLogger].
  ///
  /// Reconstitui fielmente o [StackTrace] a partir de [DownloadIsolateResult.rastreamentoPilha]
  /// utilizando [StackTrace.fromString], garantindo que relatórios do Firebase Crashlytics
  /// apontem com precisão para as linhas do [sync_isolate.dart] onde ocorreu a falha,
  /// em vez de herdar acidentalmente a pilha de execução da thread da UI (Main Isolate).
  @visibleForTesting
  void tratarErroDownloadIsolate(String id, DownloadIsolateResult message) {
    final StackTrace stackTrace = message.rastreamentoPilha != null
        ? StackTrace.fromString(message.rastreamentoPilha!)
        : StackTrace.current;
    AppLogger.instance.logFalhaSyncOuDownload(
      'Erro no isolate de download do pico $id: ${message.error}',
      error: message.error,
      stackTrace: stackTrace,
    );
  }

  /// Atualiza os campos de metadados de informações resumidas do Pico
  /// (como bounding boxes ou pin maps) disponíveis diretamente na listagem do dataset.
  Future<void> _updatePicoMetadata(String id, Croqui newPicoData) async {
    final directory = await getApplicationDocumentsDirectory();
    final picos = datasetRepository.activeDataset.value?.availablePicos;
    if (picos == null) return;

    for (var p in picos) {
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

  /// Realiza o download atômico de um arquivo, validando seu hash SHA-256 em memória
  /// antes de gravar no disco em formato `.tmp` e classificando a causa em caso de falha.
  Future<({bool sucesso, bool divergenciaIntegridade, bool falhaConectividade})>
      _downloadFileAtomic(
    String fileUrl,
    String tmpFilePath,
    String expectedHash,
  ) async {
    try {
      final isTmpValid = await _storage.validateExistingTmpFile(
        tmpFilePath,
        expectedHash,
      );

      if (isTmpValid) {
        AppLogger.instance.logInfo(
          'Resumed existing .tmp file for $fileUrl (hash matches).',
        );
        return (
          sucesso: true,
          divergenciaIntegridade: false,
          falhaConectividade: false,
        );
      }

      // Furador de cache (Cache-Busting) para CDNs (Cloudflare/GitHub Pages)
      // Como os arquivos mantêm o mesmo nome ao serem atualizados, a CDN pode servir cache velho.
      // Adicionando `?v=hash`, forçamos a CDN a buscar a versão mais recente.
      final cacheBustingUrl = fileUrl.contains('?')
          ? '$fileUrl&v=$expectedHash'
          : '$fileUrl?v=$expectedHash';

      AppLogger.instance.logInfo('Downloading file: $cacheBustingUrl to .tmp');
      final resultado = await _network.baixarArquivoComDiagnostico(
        cacheBustingUrl,
      );

      switch (resultado) {
        case DownloadArquivoFalhaConectividade():
          AppLogger.instance.logAviso(
            'Failed to download $fileUrl (null returned)',
          );
          return (
            sucesso: false,
            divergenciaIntegridade: false,
            falhaConectividade: true,
          );
        case DownloadArquivoFalhaServidor(:final statusCode):
          AppLogger.instance.logAviso(
            'Failed to download $fileUrl (null returned)',
          );
          return (
            sucesso: false,
            divergenciaIntegridade: statusCode >= 400 && statusCode < 500,
            falhaConectividade: false,
          );
        case DownloadArquivoSucesso(:final bytes):
          final hashCalculado = sha256.convert(bytes).toString();
          if (expectedHash.isEmpty || hashCalculado != expectedHash) {
            AppLogger.instance.logError(
              'Hash mismatch for $fileUrl.',
              stackTrace: StackTrace.current,
            );
            return (
              sucesso: false,
              divergenciaIntegridade: true,
              falhaConectividade: false,
            );
          }

          await _storage.saveTmpFile(tmpFilePath, bytes);
          return (
            sucesso: true,
            divergenciaIntegridade: false,
            falhaConectividade: false,
          );
      }
    } catch (e, stackTrace) {
      AppLogger.instance.logFalhaSyncOuDownload(
        'Exception downloading file $fileUrl',
        error: e,
        stackTrace: stackTrace,
      );
      return (
        sucesso: false,
        divergenciaIntegridade: false,
        falhaConectividade: AppLogger.isFalhaConexaoOuTimeout(e),
      );
    }
  }

  /// Libera recursos locais do serviço sem fechar o cliente HTTP compartilhado.
  void dispose() {}
}
