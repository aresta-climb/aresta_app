// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

/// Este arquivo é o Gerente/Coordenador de background (Orchestrator) de Feedback.
/// É acionado pelo Workmanager (em segundo plano) ou por gatilhos de conectividade para varrer
/// a fila local de feedbacks persistentes e despachá-los para o servidor seguro.
library;

import 'dart:async';
import 'dart:io';
import 'package:path_provider/path_provider.dart';

import '../../services/feedback/feedback_local_repository.dart';
import '../../services/feedback/feedback_network_service.dart';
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

  /// Indica se o serviço de feedback está apto a operar.
  /// Com o Firebase App Check e Remote Config, o serviço é autoconfigurado por padrão.
  static bool get isConfigured {
    if (debugIsConfiguredOverride != null) return debugIsConfiguredOverride!;
    return true;
  }

  /// Dispara o processamento da fila de feedbacks capturando falhas transitórias de rede
  /// ou de gateway (`SocketException`, timeouts, HTTP `408`/`429`/`502`/`503`/`504`) como
  /// aviso/breadcrumb (`logAviso`), evitando exceções assíncronas não tratadas no `initState`
  /// ou em listeners de conectividade.
  static Future<bool> processarFilaSemPropagarErro({
    ClienteHttpAresta? client,
    Future<Directory> Function()? getSupportDirectoryOverride,
    Future<Directory> Function()? getDocumentsDirectoryOverride,
    Future<Directory> Function()? getTemporaryDirectoryOverride,
    Future<ResultadoTokenAppCheck> Function()? obterResultadoTokenOverride,
    String dispatcher = 'app_startup',
    bool? isDebugModeOverride,
    TelemetryService? telemetryService,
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
      );
    } catch (e, st) {
      if (AppLogger.isFalhaConexaoOuTimeout(e)) {
        AppLogger.instance.logAviso(
          '[FeedbackOrchestrator] Falha transitória de rede ao processar fila ($dispatcher): $e',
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

  /// Processa a fila de feedbacks distinguindo falhas transitórias de rejeições permanentes.
  ///
  /// 1. Remove arquivos expirados e destrava itens órfãos via [FeedbackLocalRepository].
  /// 2. Busca e trava as tarefas pendentes atomicamente no sistema de arquivos.
  /// 3. Avalia a integridade do dispositivo via [AppCheckService.obterResultadoToken]:
  ///    - Em `naoAtestado` (modo release): descarta a tarefa sem upload e sem retentativa (`bloqueado_atestacao`).
  ///    - Em `falhaRede` (modo release): destrava as tarefas e propaga falha transitória de rede.
  ///    - Em modo de desenvolvimento sem token: registra os dados localmente no console e conclui a tarefa.
  /// 4. Despacha para a Edge Function `app-feedback`, tratando `HTTP 401`/`403` e `400`/`422`
  ///    como falhas terminais (removendo da fila sem loop infinito no `Workmanager`) e preservando
  ///    a fila para retentativa apenas em indisponibilidades transitórias ou erros `5xx`.
  static Future<bool> processFeedbackQueue({
    ClienteHttpAresta? client,
    Future<Directory> Function()? getSupportDirectoryOverride,
    Future<Directory> Function()? getDocumentsDirectoryOverride,
    Future<Directory> Function()? getTemporaryDirectoryOverride,
    Future<ResultadoTokenAppCheck> Function()? obterResultadoTokenOverride,
    String dispatcher = 'unknown',
    bool? isDebugModeOverride,
    TelemetryService? telemetryService,
  }) async {
    if (_isProcessing) return true;
    _isProcessing = true;

    final httpClient = client ?? ClienteHttpAresta.instancia;
    final localRepository = FeedbackLocalRepository(
      getSupportDirectoryOverride: getSupportDirectoryOverride,
    );

    final isDebug = isDebugModeOverride ?? kModoDesenvolvimento;
    final edgeFunctionUrl =
        RemoteConfigService.instance.feedbackEdgeFunctionUrl;
    final telemetria = telemetryService ?? TelemetryService.instance;

    try {
      await localRepository.performGarbageCollection();

      final pendingTasks = await localRepository.lockAndGetPendingTasks();
      if (pendingTasks.isEmpty) return true;

      final resultadoToken = obterResultadoTokenOverride != null
          ? await obterResultadoTokenOverride()
          : await AppCheckService.instance.obterResultadoToken();

      if (!isDebug && resultadoToken.status == StatusTokenAppCheck.falhaRede) {
        for (final task in pendingTasks) {
          localRepository.unlockTask(task.processingFile);
        }
        throw const SocketException(
          'Indisponibilidade transitória de rede ao obter token do App Check',
        );
      }

      if (!isDebug &&
          resultadoToken.status == StatusTokenAppCheck.naoAtestado) {
        for (final task in pendingTasks) {
          AppLogger.instance.logAviso(
            '[FeedbackOrchestrator] Descartando feedback ${task.metadata.feedbackId} em dispositivo não atestado pelo App Check ($dispatcher).',
          );
          localRepository.completeTask(task);
          await telemetria.logAcaoFeedback(
            'despacho_feedback',
            status: 'bloqueado_atestacao',
            dispatcher: dispatcher,
            tipoFeedback: task.metadata.tipoFeedback.valor,
            idCroqui: task.metadata.croquiId,
          );
        }
        return true;
      }

      final appCheckToken = resultadoToken.token;
      final networkService = FeedbackNetworkService(
        httpClient: httpClient,
        edgeFunctionUrl: edgeFunctionUrl,
        appCheckToken: appCheckToken,
      );

      final docsDir = getDocumentsDirectoryOverride != null
          ? await getDocumentsDirectoryOverride()
          : await getApplicationDocumentsDirectory();

      for (var i = 0; i < pendingTasks.length; i++) {
        final task = pendingTasks[i];
        try {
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
                (metadataMap['croqui_id'] ?? metadataMap['croquiId'])
                    as String?;
            if (croquiId != null && croquiId.isNotEmpty) {
              croquiFile = await _resolverArquivoCroquiLocal(
                docsDir: docsDir,
                croquiId: croquiId,
                metadataMap: metadataMap,
                getTemporaryDirectoryOverride: getTemporaryDirectoryOverride,
              );
            }
          }

          if (isDebug && appCheckToken == null) {
            AppLogger.instance.logInfo(
              '📝 [DEBUG MOCK] Feedback concluído localmente (App Check não registrado em dev):\n'
              '   Descrição: ${task.description}\n'
              '   Metadados: ${task.metadata}\n'
              '   Dispatcher: $dispatcher',
            );
          } else {
            await networkService.sendFeedback(
              description: task.description,
              metadata: task.metadata,
              dispatcher: dispatcher,
              screenshotFile: task.arquivoScreenshot,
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
            AppLogger.instance.logAviso(
              '[FeedbackOrchestrator] Feedback rejeitado por atestação (${e.codigoStatusHttp}) em $dispatcher. Removendo da fila.',
            );
            localRepository.completeTask(task);
            await telemetria.logAcaoFeedback(
              'despacho_feedback',
              status: 'rejeitado_atestacao',
              dispatcher: dispatcher,
              tipoFeedback: task.metadata.tipoFeedback.valor,
              idCroqui: task.metadata.croquiId,
              erro: e.toString(),
            );
            continue;
          }

          if (e is ExcecaoHttpFeedback &&
              (e.codigoStatusHttp == 400 || e.codigoStatusHttp == 422)) {
            AppLogger.instance.logError(
              '[FeedbackOrchestrator] Quebra de contrato (${e.codigoStatusHttp}) ao enviar feedback ($dispatcher). Tarefa descartada.',
              error: e,
              stackTrace: st,
            );
            localRepository.completeTask(task);
            await telemetria.logAcaoFeedback(
              'despacho_feedback',
              status: 'falha',
              dispatcher: dispatcher,
              tipoFeedback: task.metadata.tipoFeedback.valor,
              idCroqui: task.metadata.croquiId,
              erro: e.toString(),
            );
            continue;
          }

          await telemetria.logAcaoFeedback(
            'despacho_feedback',
            status: 'falha',
            dispatcher: dispatcher,
            tipoFeedback: task.metadata.tipoFeedback.valor,
            idCroqui: task.metadata.croquiId,
            erro: e.toString(),
          );

          for (var j = i; j < pendingTasks.length; j++) {
            localRepository.unlockTask(pendingTasks[j].processingFile);
          }

          rethrow;
        }
      }

      return true;
    } finally {
      _isProcessing = false;
    }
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
