// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

/// Este arquivo é o Gerente/Coordenador de background (Orchestrator) de Feedback.
/// É acionado imediatamente no primeiro plano, pelo Workmanager (em segundo plano),
/// na retomada do app ou por gatilhos de conectividade para varrer a fila local de
/// feedbacks persistentes e despachá-los para o servidor seguro sem perda silenciosa.
library;

import 'dart:async';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:workmanager/workmanager.dart';

import '../../services/feedback/feedback_local_repository.dart';
import '../../services/feedback/feedback_network_service.dart';
import '../../services/feedback/feedback_queue_service.dart';
import '../../services/feedback/tarefa_feedback.dart';
import '../../services/firebase/validador_app.dart';
import '../../services/firebase/app_logger.dart';
import '../../services/firebase/remote_config.dart';
import '../../services/firebase/telemetria.dart';
import '../../services/http/cliente_http_aresta.dart';

/// Gerenciador responsável por coordenar a leitura, travamento atômico e despacho
/// das tarefas de feedback salvas no disco local do dispositivo.
class FeedbackOrchestrator {
  /// Permite forçar o estado de configuração durante testes unitários.
  static bool? debugIsConfiguredOverride;

  /// In-memory lock para evitar que múltiplos gatilhos simultâneos (ex: ConnectivityPlus)
  /// disparem processamentos concorrentes dentro da mesma isolate do Flutter.
  static bool _isProcessing = false;

  /// Solicitação pendente de re-drenagem acumulada quando um novo gatilho chega
  /// enquanto outro ciclo de processamento ainda está em andamento.
  static _PedidoProcessamentoFila? _reexecucaoPendente;

  /// Indica se um erro representa desconexão real de rede ou status HTTP transitório
  /// (`408`/`429`/`502`/`503`/`504`), excluindo [TimeoutException] para que travamentos
  /// prolongados de rede/servidor continuem visíveis no Sentry.
  static bool ehFalhaTransitoriaSemTimeout(Object erro) {
    if (erro is TimeoutException) return false;
    return AppLogger.isFalhaConexaoOuTimeout(erro);
  }

  /// Indica se o serviço de feedback está apto a operar.
  /// Com o Firebase App Check e Remote Config, o serviço é autoconfigurado por padrão.
  static bool get isConfigured {
    if (debugIsConfiguredOverride != null) return debugIsConfiguredOverride!;
    return true;
  }

  /// Dispara o processamento da fila de feedbacks capturando falhas transitórias de rede
  /// ou de gateway (`SocketException`, timeouts, HTTP `408`/`429`/`502`/`503`/`504`) como
  /// aviso estruturado (`logAviso`), evitando exceções assíncronas não tratadas no `initState`,
  /// em `resumed`, no envio imediato ou em listeners de conectividade.
  static Future<bool> processarFilaSemPropagarErro({
    ClienteHttpAresta? client,
    Future<Directory> Function()? getSupportDirectoryOverride,
    Future<Directory> Function()? getDocumentsDirectoryOverride,
    Future<Directory> Function()? getTemporaryDirectoryOverride,
    Future<ResultadoTokenAppCheck> Function([bool forcarAtualizacao])?
    obterResultadoTokenOverride,
    String dispatcher = 'app_startup',
    bool? isDebugModeOverride,
    TelemetryService? telemetryService,
    Workmanager? workmanager,
  }) async {
    try {
      return await processFeedbackQueue(
        client: client,
        getSupportDirectoryOverride: getSupportDirectoryOverride,
        getDocumentsDirectoryOverride: getDocumentsDirectoryOverride,
        getTemporaryDirectoryOverride: getTemporaryDirectoryOverride,
        obterResultadoTokenOverride: obterResultadoTokenOverride,
        dispatcher: dispatcher,
        isDebugModeOverride: isDebugModeOverride,
        telemetryService: telemetryService,
        workmanager: workmanager,
      );
    } catch (e, st) {
      if (ehFalhaTransitoriaSemTimeout(e)) {
        AppLogger.instance.logAviso(
          'Fila feedback offline ($dispatcher): $e',
          origem: 'feedback',
          acao: 'falha_transitoria_fila',
        );
      } else {
        AppLogger.instance.logError(
          '[FeedbackOrchestrator] Erro ao processar fila de feedback ($dispatcher)',
          error: e,
          stackTrace: st,
        );
      }
      return false;
    }
  }

  /// Processa a fila de feedbacks garantindo política de zero perda silenciosa:
  ///
  /// 1. Executa Garbage Collection (90 dias) e destrava arquivos órfãos (> 15 min).
  /// 2. Busca e trava atomicamente as tarefas pendentes no disco.
  /// 3. Avalia a integridade via [AppCheckService.obterResultadoToken]:
  ///    - `falhaRede` (release): destrava as tarefas, registra métrica de retenção e propaga
  ///      [SocketException] para acionar backoff.
  ///    - `naoAtestado` ou `erroInesperado` (release): destrava e **preserva** os arquivos em
  ///      disco (sem descarte silencioso), registra telemetria de retenção e encerra sem loop frenético.
  ///    - Em modo de desenvolvimento sem token: registra localmente no console e conclui a tarefa.
  /// 4. Despacha para `app-feedback`:
  ///    - `HTTP 2xx`: única condição de conclusão com remoção dos arquivos da fila (`completeTask`).
  ///    - `HTTP 401`/`403`: tenta 1 renovação forçada do token (`forcarAtualizacao: true`); persistindo
  ///      falha, destrava e preserva o arquivo na fila reportando `logError` no Sentry.
  ///    - `HTTP 400`/`422`: destrava e preserva o arquivo na fila reportando `logError` no Sentry.
  ///    - Falhas transitórias ou `5xx`: destrava os itens restantes, registra retenção e relança.
  /// 5. Quando a fila esvazia fora do `work_manager`, cancela a tarefa redundante no `WorkManager`.
  ///    Quando restam 1 ou mais pendências, emite `acao_feedback` (`acao: 'fila_pendente_retida'`).
  static Future<bool> processFeedbackQueue({
    ClienteHttpAresta? client,
    Future<Directory> Function()? getSupportDirectoryOverride,
    Future<Directory> Function()? getDocumentsDirectoryOverride,
    Future<Directory> Function()? getTemporaryDirectoryOverride,
    Future<ResultadoTokenAppCheck> Function([bool forcarAtualizacao])?
    obterResultadoTokenOverride,
    String dispatcher = 'unknown',
    bool? isDebugModeOverride,
    TelemetryService? telemetryService,
    Workmanager? workmanager,
  }) async {
    final pedidoAtual = _PedidoProcessamentoFila(
      client: client,
      getSupportDirectoryOverride: getSupportDirectoryOverride,
      getDocumentsDirectoryOverride: getDocumentsDirectoryOverride,
      getTemporaryDirectoryOverride: getTemporaryDirectoryOverride,
      obterResultadoTokenOverride: obterResultadoTokenOverride,
      dispatcher: dispatcher,
      isDebugModeOverride: isDebugModeOverride,
      telemetryService: telemetryService,
      workmanager: workmanager,
    );

    if (_isProcessing) {
      _reexecucaoPendente = pedidoAtual;
      return true;
    }
    _isProcessing = true;

    try {
      var pedido = pedidoAtual;
      while (true) {
        await _executarCicloProcessamento(pedido);
        final proximo = _reexecucaoPendente;
        if (proximo == null) {
          return true;
        }
        _reexecucaoPendente = null;
        pedido = proximo;
      }
    } finally {
      _reexecucaoPendente = null;
      _isProcessing = false;
    }
  }

  static Future<void> _executarCicloProcessamento(
    _PedidoProcessamentoFila pedido,
  ) async {
    final client = pedido.client;
    final getSupportDirectoryOverride = pedido.getSupportDirectoryOverride;
    final getDocumentsDirectoryOverride = pedido.getDocumentsDirectoryOverride;
    final getTemporaryDirectoryOverride = pedido.getTemporaryDirectoryOverride;
    final obterResultadoTokenOverride = pedido.obterResultadoTokenOverride;
    final dispatcher = pedido.dispatcher;
    final isDebugModeOverride = pedido.isDebugModeOverride;
    final telemetryService = pedido.telemetryService;
    final workmanager = pedido.workmanager;

    final httpClient = client ?? ClienteHttpAresta.instancia;
    final localRepository = FeedbackLocalRepository(
      getSupportDirectoryOverride: getSupportDirectoryOverride,
    );

    final isDebug = isDebugModeOverride ?? kModoDesenvolvimento;
    final edgeFunctionUrl =
        RemoteConfigService.instance.feedbackEdgeFunctionUrl;
    final telemetria = telemetryService ?? TelemetryService.instance;

    Future<ResultadoTokenAppCheck> obterToken(bool forcarAtualizacao) {
      if (obterResultadoTokenOverride != null) {
        return obterResultadoTokenOverride(forcarAtualizacao);
      }
      return AppCheckService.instance.obterResultadoToken(forcarAtualizacao);
    }

    await localRepository.performGarbageCollection();

    final pendingTasks = await localRepository.lockAndGetPendingTasks();
    if (pendingTasks.isEmpty) return;

    final resultadoToken = await obterToken(false);

    if (!isDebug && resultadoToken.status == StatusTokenAppCheck.falhaRede) {
      for (final task in pendingTasks) {
        localRepository.unlockTask(task.processingFile);
      }
      await _registrarFilaRetidaSeHouverPendentes(
        localRepository: localRepository,
        telemetria: telemetria,
        dispatcher: dispatcher,
        status: 'falha_rede',
        motivoErro: resultadoToken.motivo,
      );
      throw const SocketException(
        'Indisponibilidade transitória de rede ao obter token do App Check',
      );
    }

    if (!isDebug &&
        (resultadoToken.status == StatusTokenAppCheck.naoAtestado ||
            resultadoToken.status == StatusTokenAppCheck.erroInesperado)) {
      final ehNaoAtestado =
          resultadoToken.status == StatusTokenAppCheck.naoAtestado;
      final statusDespacho =
          ehNaoAtestado ? 'bloqueado_atestacao' : 'erro_atestacao';
      if (ehNaoAtestado) {
        AppLogger.instance.logAviso(
          'Feedback retido (${pendingTasks.length}): dispositivo sem suporte ($dispatcher)',
          origem: 'feedback',
          acao: 'despacho_retido_sem_atestacao',
        );
      }
      for (final task in pendingTasks) {
        localRepository.unlockTask(task.processingFile);
        await telemetria.logAcaoFeedback(
          'despacho_feedback',
          status: statusDespacho,
          dispatcher: dispatcher,
          tipoFeedback: task.metadata.tipoFeedback.valor,
          idCroqui: task.metadata.croquiId,
          motivoErro: resultadoToken.motivo,
        );
      }
      await _registrarFilaRetidaSeHouverPendentes(
        localRepository: localRepository,
        telemetria: telemetria,
        dispatcher: dispatcher,
        status: statusDespacho,
        motivoErro: resultadoToken.motivo,
      );
      return;
    }

    var appCheckTokenAtual = resultadoToken.token;
    String? statusRetencaoNaoTransitoria;
    String? motivoRetencaoNaoTransitoria;

    final docsDir = getDocumentsDirectoryOverride != null
        ? await getDocumentsDirectoryOverride()
        : await getApplicationDocumentsDirectory();

    for (var i = 0; i < pendingTasks.length; i++) {
      final task = pendingTasks[i];
      File? indiceFile;
      File? croquiFile;

      if (docsDir.existsSync()) {
        final fileIndice = File('${docsDir.path}/indice.binarypb');
        if (fileIndice.existsSync()) {
          indiceFile = fileIndice;
        }

        final metadataMap =
            task.jsonContent['metadata'] as Map<String, dynamic>? ?? {};
        final croquiId =
            (metadataMap['croqui_id'] ?? metadataMap['croquiId']) as String?;
        if (croquiId != null && croquiId.isNotEmpty) {
          croquiFile = await _resolverArquivoCroquiLocal(
            docsDir: docsDir,
            croquiId: croquiId,
            metadataMap: metadataMap,
            getTemporaryDirectoryOverride: getTemporaryDirectoryOverride,
          );
        }
      }

      try {
        if (isDebug && appCheckTokenAtual == null) {
          AppLogger.instance.logInfo(
            '📝 [DEBUG MOCK] Feedback concluído localmente (App Check não registrado em dev):\n'
            '   Descrição: ${task.description}\n'
            '   Metadados: ${task.metadata}\n'
            '   Dispatcher: $dispatcher',
          );
        } else {
          await _enviarTarefaComRede(
            httpClient: httpClient,
            edgeFunctionUrl: edgeFunctionUrl,
            appCheckToken: appCheckTokenAtual,
            task: task,
            dispatcher: dispatcher,
            indiceFile: indiceFile,
            croquiFile: croquiFile,
          );
        }

        localRepository.completeTask(task);

        await telemetria.logAcaoFeedback(
          'despacho_feedback',
          status: 'sucesso',
          dispatcher: dispatcher,
          tipoFeedback: task.metadata.tipoFeedback.valor,
          idCroqui: task.metadata.croquiId,
        );
      } catch (e, st) {
        if (e is ExcecaoHttpFeedback &&
            (e.codigoStatusHttp == 401 || e.codigoStatusHttp == 403)) {
          final resultadoRenovacao = await obterToken(true);
          if (resultadoRenovacao.status == StatusTokenAppCheck.falhaRede) {
            await _registrarFalhaEDestravarRestantes(
              localRepository: localRepository,
              telemetria: telemetria,
              pendingTasks: pendingTasks,
              indiceInicial: i,
              dispatcher: dispatcher,
              erro: e,
              statusRetencao: 'falha_rede',
            );
            throw const SocketException(
              'Indisponibilidade transitória de rede ao renovar token do App Check',
            );
          }

          if (resultadoRenovacao.status == StatusTokenAppCheck.obtido) {
            appCheckTokenAtual = resultadoRenovacao.token;
            try {
              await _enviarTarefaComRede(
                httpClient: httpClient,
                edgeFunctionUrl: edgeFunctionUrl,
                appCheckToken: appCheckTokenAtual,
                task: task,
                dispatcher: dispatcher,
                indiceFile: indiceFile,
                croquiFile: croquiFile,
              );
              localRepository.completeTask(task);
              await telemetria.logAcaoFeedback(
                'despacho_feedback',
                status: 'sucesso',
                dispatcher: dispatcher,
                tipoFeedback: task.metadata.tipoFeedback.valor,
                idCroqui: task.metadata.croquiId,
              );
              continue;
            } catch (erroRetry, stRetry) {
              if (erroRetry is! ExcecaoHttpFeedback ||
                  (erroRetry.codigoStatusHttp != 401 &&
                      erroRetry.codigoStatusHttp != 403)) {
                await _registrarFalhaEDestravarRestantes(
                  localRepository: localRepository,
                  telemetria: telemetria,
                  pendingTasks: pendingTasks,
                  indiceInicial: i,
                  dispatcher: dispatcher,
                  erro: erroRetry,
                );
                rethrow;
              }
              localRepository.unlockTask(task.processingFile);
              AppLogger.instance.logError(
                '[FeedbackOrchestrator] Feedback rejeitado por atestação (${erroRetry.codigoStatusHttp}) em $dispatcher após renovação forçada. Preservando na fila.',
                error: erroRetry,
                stackTrace: stRetry,
              );
              await telemetria.logAcaoFeedback(
                'despacho_feedback',
                status: 'rejeitado_atestacao',
                dispatcher: dispatcher,
                tipoFeedback: task.metadata.tipoFeedback.valor,
                idCroqui: task.metadata.croquiId,
                motivoErro: erroRetry.toString(),
              );
              statusRetencaoNaoTransitoria = 'rejeitado_atestacao';
              motivoRetencaoNaoTransitoria = erroRetry.toString();
              continue;
            }
          }

          localRepository.unlockTask(task.processingFile);
          AppLogger.instance.logError(
            '[FeedbackOrchestrator] Feedback rejeitado por atestação (${e.codigoStatusHttp}) em $dispatcher e renovação não gerou token válido (${resultadoRenovacao.status.name}). Preservando na fila.',
            error: e,
            stackTrace: st,
          );
          final motivoFinal = resultadoRenovacao.motivo ?? e.toString();
          await telemetria.logAcaoFeedback(
            'despacho_feedback',
            status: 'rejeitado_atestacao',
            dispatcher: dispatcher,
            tipoFeedback: task.metadata.tipoFeedback.valor,
            idCroqui: task.metadata.croquiId,
            motivoErro: motivoFinal,
          );
          statusRetencaoNaoTransitoria = 'rejeitado_atestacao';
          motivoRetencaoNaoTransitoria = motivoFinal;
          continue;
        }

        if (e is ExcecaoHttpFeedback &&
            (e.codigoStatusHttp == 400 || e.codigoStatusHttp == 422)) {
          localRepository.unlockTask(task.processingFile);
          AppLogger.instance.logError(
            '[FeedbackOrchestrator] Quebra de contrato (${e.codigoStatusHttp}) ao enviar feedback ($dispatcher). Preservando tarefa na fila.',
            error: e,
            stackTrace: st,
          );
          await telemetria.logAcaoFeedback(
            'despacho_feedback',
            status: 'erro_contrato',
            dispatcher: dispatcher,
            tipoFeedback: task.metadata.tipoFeedback.valor,
            idCroqui: task.metadata.croquiId,
            motivoErro: e.toString(),
          );
          statusRetencaoNaoTransitoria = 'erro_contrato';
          motivoRetencaoNaoTransitoria = e.toString();
          continue;
        }

        await _registrarFalhaEDestravarRestantes(
          localRepository: localRepository,
          telemetria: telemetria,
          pendingTasks: pendingTasks,
          indiceInicial: i,
          dispatcher: dispatcher,
          erro: e,
        );
        rethrow;
      }
    }

    final pendentesRestantes = await localRepository.contarPendentes();
    if (pendentesRestantes == 0) {
      if (dispatcher != 'work_manager') {
        await FeedbackQueueService(
          workmanager: workmanager,
        ).cancelarAgendamento();
      }
    } else {
      await telemetria.logAcaoFeedback(
        'fila_pendente_retida',
        dispatcher: dispatcher,
        status: statusRetencaoNaoTransitoria ?? 'pendente_retentativa',
        motivoErro: motivoRetencaoNaoTransitoria,
        detalhe: '$pendentesRestantes',
        qtdPendentes: pendentesRestantes,
      );
    }
  }

  static Future<void> _enviarTarefaComRede({
    required ClienteHttpAresta httpClient,
    required String edgeFunctionUrl,
    required String? appCheckToken,
    required FeedbackTask task,
    required String dispatcher,
    required File? indiceFile,
    required File? croquiFile,
  }) {
    final networkService = FeedbackNetworkService(
      httpClient: httpClient,
      edgeFunctionUrl: edgeFunctionUrl,
      appCheckToken: appCheckToken,
    );
    return networkService.sendFeedback(
      description: task.description,
      metadata: task.metadata,
      dispatcher: dispatcher,
      screenshotFile: task.arquivoScreenshot,
      indiceFile: indiceFile,
      croquiFile: croquiFile,
    );
  }

  static Future<void> _registrarFalhaEDestravarRestantes({
    required FeedbackLocalRepository localRepository,
    required TelemetryService telemetria,
    required List<FeedbackTask> pendingTasks,
    required int indiceInicial,
    required String dispatcher,
    required Object erro,
    String? statusRetencao,
  }) async {
    final task = pendingTasks[indiceInicial];
    await telemetria.logAcaoFeedback(
      'despacho_feedback',
      status: 'falha',
      dispatcher: dispatcher,
      tipoFeedback: task.metadata.tipoFeedback.valor,
      idCroqui: task.metadata.croquiId,
      motivoErro: erro.toString(),
    );

    for (var j = indiceInicial; j < pendingTasks.length; j++) {
      localRepository.unlockTask(pendingTasks[j].processingFile);
    }

    final statusFinal =
        statusRetencao ??
        (AppLogger.isFalhaConexaoOuTimeout(erro)
            ? 'falha_rede'
            : 'falha_envio');
    await _registrarFilaRetidaSeHouverPendentes(
      localRepository: localRepository,
      telemetria: telemetria,
      dispatcher: dispatcher,
      status: statusFinal,
      motivoErro: erro.toString(),
    );
  }

  static Future<void> _registrarFilaRetidaSeHouverPendentes({
    required FeedbackLocalRepository localRepository,
    required TelemetryService telemetria,
    required String dispatcher,
    required String status,
    String? motivoErro,
  }) async {
    final qtdPendentes = await localRepository.contarPendentes();
    if (qtdPendentes <= 0) return;
    await telemetria.logAcaoFeedback(
      'fila_pendente_retida',
      dispatcher: dispatcher,
      status: status,
      motivoErro: motivoErro,
      detalhe: '$qtdPendentes',
      qtdPendentes: qtdPendentes,
    );
  }

  static Future<File?> _resolverArquivoCroquiLocal({
    required Directory docsDir,
    required String croquiId,
    required Map<String, dynamic> metadataMap,
    Future<Directory> Function()? getTemporaryDirectoryOverride,
  }) async {
    final caminhoPermanente = File(
      '${docsDir.path}/downloads/$croquiId/compilado.binarypb',
    );
    if (caminhoPermanente.existsSync()) {
      return caminhoPermanente;
    }

    final caminhoLegado = File(
      '${docsDir.path}/downloads/$croquiId/$croquiId.binarypb',
    );
    if (caminhoLegado.existsSync()) {
      return caminhoLegado;
    }

    final tempDir = getTemporaryDirectoryOverride != null
        ? await getTemporaryDirectoryOverride()
        : await getTemporaryDirectory();
    final hashEsperado =
        (metadataMap['croqui_sha256_esperado'] ??
                metadataMap['croquiSha256Esperado'])
            as String?;
    if (hashEsperado != null) {
      final cacheHash = File(
        '${tempDir.path}/temp_cache/$croquiId/compilado.binarypb.$hashEsperado',
      );
      if (cacheHash.existsSync()) {
        return cacheHash;
      }
    }

    final cacheSemHash = File(
      '${tempDir.path}/temp_cache/$croquiId/compilado.binarypb',
    );
    if (cacheSemHash.existsSync()) {
      return cacheSemHash;
    }

    return null;
  }
}

class _PedidoProcessamentoFila {
  final ClienteHttpAresta? client;
  final Future<Directory> Function()? getSupportDirectoryOverride;
  final Future<Directory> Function()? getDocumentsDirectoryOverride;
  final Future<Directory> Function()? getTemporaryDirectoryOverride;
  final Future<ResultadoTokenAppCheck> Function([bool forcarAtualizacao])?
  obterResultadoTokenOverride;
  final String dispatcher;
  final bool? isDebugModeOverride;
  final TelemetryService? telemetryService;
  final Workmanager? workmanager;

  const _PedidoProcessamentoFila({
    this.client,
    this.getSupportDirectoryOverride,
    this.getDocumentsDirectoryOverride,
    this.getTemporaryDirectoryOverride,
    this.obterResultadoTokenOverride,
    required this.dispatcher,
    this.isDebugModeOverride,
    this.telemetryService,
    this.workmanager,
  });
}
