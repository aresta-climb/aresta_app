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
import '../../services/firebase/app_logger.dart';
import '../../services/firebase/inicializar_firebase.dart';
import '../../services/inicializacao_app.dart';

/// Função de callback exigida pelo Workmanager como ponto de entrada em segundo plano.
///
/// Inicializa o Sentry puro de Dart no isolate em segundo plano antes do Firebase e da tarefa
/// (sem tocar no ciclo de vida do SDK nativo compartilhado com o processo principal de UI),
/// aguarda envios pendentes e encerra/faz flush do Sentry no bloco `finally`.
@pragma('vm:entry-point')
void callbackDispatcher({
  Workmanager? workmanager,
  String dsnSentry = kSentryDsn,
  Future<void> Function()? initSentryOverride,
  Future<void> Function()? closeSentryOverride,
  Future<void> Function()? initFirebaseOverride,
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
        );
      }
    }

    try {
      try {
        if (initFirebaseOverride != null) {
          await initFirebaseOverride();
        } else {
          await initFirebase();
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
  /// Retorna [true] em caso de sucesso para que o WorkManager finalize a execução,
  /// ou propaga uma exceção para acionar a política de Backoff/Retentativa do sistema.
  static Future<bool> executarTarefa(
    String task, {
    Map<String, dynamic>? inputData,
    FeedbackOrchestratorRunner? feedbackRunner,
    MigracaoBackgroundRunner? migracaoRunner,
  }) async {
    try {
      AppLogger.instance.logInfo('[BackgroundDispatcher] Executando tarefa em segundo plano: $task');

      switch (task) {
        case 'send_feedback_task':
          if (feedbackRunner != null) {
            await feedbackRunner();
          } else {
            await FeedbackOrchestrator.processFeedbackQueue(
              dispatcher: 'work_manager',
            );
          }
          break;

        case MigracaoBackgroundOrchestrator.kNomeTarefaMigracao:
          if (migracaoRunner != null) {
            final sucesso = await migracaoRunner();
            if (!sucesso) {
              throw Exception('Migração em segundo plano retornou falha.');
            }
          } else {
            final sucesso =
                await MigracaoBackgroundOrchestrator.executarMigracaoPosAtualizacao();
            if (!sucesso) {
              throw Exception('Migração em segundo plano retornou falha.');
            }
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
      if (AppLogger.isFalhaConexaoOuTimeout(e)) {
        AppLogger.instance.logAviso(
          '[BackgroundDispatcher] Falha transitória de rede ao executar tarefa ($task): $e',
        );
      } else {
        AppLogger.instance.logError(
          '[BackgroundDispatcher] Falha ao executar tarefa ($task)',
          error: e,
          stackTrace: stackTrace,
        );
      }
      // Lançar exceção faz o WorkManager acionar a política de Backoff / reagendamento
      throw Exception('Falha ao executar tarefa de background ($task): $e');
    }
  }
}

/// Assinatura de função para execução do FeedbackOrchestrator em testes.
typedef FeedbackOrchestratorRunner = Future<void> Function();

/// Assinatura de função para execução do MigracaoBackgroundOrchestrator em testes.
typedef MigracaoBackgroundRunner = Future<bool> Function();
