// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

/// Despachante global e centralizado de tarefas em segundo plano (WorkManager).
///
/// Este arquivo atua como o Ponto de Entrada (Entry Point) único para todas as
/// rotinas assíncronas em background disparadas pelo sistema operacional Android
/// ou agendadas via WorkManager.
library;

import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:workmanager/workmanager.dart';

import '../feedback/orquestrador_feedback.dart';
import '../migracao/migracao_background_orchestrator.dart';
import '../../services/feedback/feedback_network_service.dart';
import '../../services/feedback/feedback_queue_service.dart';
import '../../services/firebase/app_logger.dart';
import '../../services/firebase/inicializar_firebase.dart';
import '../../services/inicializacao_app.dart';

/// Função de callback exigida pelo Workmanager como ponto de entrada em segundo plano.
///
/// Inicializa o Sentry puro de Dart no isolate em segundo plano e o mínimo necessário
/// do Firebase ([initFirebaseSegundoPlano], ativando App Check apenas para envio de
/// feedback), aguarda envios pendentes e encerra/faz flush do Sentry no bloco `finally`.
@pragma('vm:entry-point')
void callbackDispatcher({
  Workmanager? workmanager,
  String dsnSentry = kSentryDsn,
  Future<void> Function()? initSentryOverride,
  Future<void> Function()? closeSentryOverride,
  Future<void> Function({required bool ativarAppCheck})? initFirebaseOverride,
}) {
  WidgetsFlutterBinding.ensureInitialized();
  final wm = workmanager ?? Workmanager();
  wm.executeTask((task, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();
    bool sentryInicializado = false;
    if (dsnSentry.isNotEmpty) {
      try {
        if (initSentryOverride != null) {
          await initSentryOverride();
        } else {
          await Sentry.init(
            (options) => configurarOpcoesSentrySegundoPlano(
              options,
              dsn: dsnSentry,
            ),
          );
        }
        sentryInicializado = true;
      } catch (e) {
        AppLogger.instance.logAviso(
          '[BackgroundDispatcher] Falha ao inicializar Sentry no background: $e',
          origem: 'work_manager',
          acao: 'falha_inicializar_sentry',
        );
      }
    }

    try {
      try {
        final precisaAppCheck = task == FeedbackQueueService.sendTaskName;
        if (initFirebaseOverride != null) {
          await initFirebaseOverride(ativarAppCheck: precisaAppCheck);
        } else {
          await initFirebaseSegundoPlano(ativarAppCheck: precisaAppCheck);
        }
      } catch (e, stackTrace) {
        AppLogger.instance.logError(
          '[BackgroundDispatcher] Falha ao inicializar Firebase no background',
          error: e,
          stackTrace: stackTrace,
        );
      }
      return await BackgroundDispatcher.executarTarefa(
        task,
        inputData: inputData,
      );
    } finally {
      await AppLogger.instance.aguardarEnviosSentryPendentes();
      if (sentryInicializado) {
        if (closeSentryOverride != null) {
          await closeSentryOverride();
        } else {
          await Sentry.close();
        }
      }
    }
  });
}

/// Gerenciador estático para execução e roteamento de tarefas em segundo plano.
abstract class BackgroundDispatcher {
  /// Executa a rotina de negócio correspondente à [task] solicitada.
  ///
  /// Retorna [true] quando a execução deve ser encerrada sem nova tentativa imediata
  /// (`Result.success()` no WorkManager) e retorna [false] para falhas transitórias
  /// que devem acionar `Result.retry()` nativo com backoff exponencial (no
  /// `workmanager_android 0.10.x`, lançar exceção encerra permanentemente com `Result.failure()`).
  static Future<bool> executarTarefa(
    String task, {
    Map<String, dynamic>? inputData,
    FeedbackOrchestratorRunner? feedbackRunner,
    MigracaoBackgroundRunner? migracaoRunner,
  }) async {
    try {
      AppLogger.instance.logInfo('[BackgroundDispatcher] Executando tarefa em segundo plano: $task');

      switch (task) {
        case FeedbackQueueService.sendTaskName:
          if (feedbackRunner != null) {
            await feedbackRunner();
          } else {
            await FeedbackOrchestrator.processFeedbackQueue(
              dispatcher: 'work_manager',
            );
          }
          break;

        case MigracaoBackgroundOrchestrator.kNomeTarefaMigracao:
          final sucesso = migracaoRunner != null
              ? await migracaoRunner()
              : await MigracaoBackgroundOrchestrator.executarMigracaoPosAtualizacao();
          if (!sucesso) {
            AppLogger.instance.logAviso(
              '[BackgroundDispatcher] Migração em segundo plano retornou falha; reagendando retry.',
              origem: 'work_manager',
              acao: 'migracao_reagendada',
            );
            return false;
          }
          break;

        default:
          AppLogger.instance.logError(
            '[BackgroundDispatcher] Tarefa desconhecida recebida: $task',
            stackTrace: StackTrace.current,
          );
          break;
      }

      return true;
    } catch (e, stackTrace) {
      final ehTimeout = e is TimeoutException;
      final ehTransitorioRede = !ehTimeout && AppLogger.isFalhaConexaoOuTimeout(e);
      final ehErroServidor5xx =
          e is ExcecaoHttpFeedback && e.codigoStatusHttp >= 500;
      if (ehTransitorioRede) {
        AppLogger.instance.logAviso(
          'WorkManager offline ($task): $e',
          origem: 'work_manager',
          acao: 'falha_transitoria_rede',
        );
        return false;
      }
      AppLogger.instance.logError(
        '[BackgroundDispatcher] Falha ao executar tarefa ($task)',
        error: e,
        stackTrace: stackTrace,
      );
      // Erros 5xx de servidor e timeouts reportam no Sentry mas são retentáveis com backoff (Result.retry);
      // demais erros definitivos encerram o job sem loop frenético, preservando os arquivos no disco.
      return !(ehErroServidor5xx || ehTimeout);
    }
  }
}

/// Assinatura de função para execução do FeedbackOrchestrator em testes.
typedef FeedbackOrchestratorRunner = Future<void> Function();

/// Assinatura de função para execução do MigracaoBackgroundOrchestrator em testes.
typedef MigracaoBackgroundRunner = Future<bool> Function();
