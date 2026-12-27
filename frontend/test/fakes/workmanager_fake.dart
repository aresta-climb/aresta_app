// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:workmanager/workmanager.dart';

/// Registro imutável de um agendamento `registerOneOffTask` capturado por [WorkmanagerFake].
class RegistroTarefaUnicaWorkmanagerFake {
  /// Nome único atribuído à tarefa para deduplicação ou substituição.
  final String nomeUnico;

  /// Identificador lógico da tarefa despachada ao callback nativo.
  final String nomeTarefa;

  /// Restrições de execução configuradas (como conectividade de rede).
  final Constraints? restricoes;

  /// Política de conflito quando já existe tarefa agendada sob [nomeUnico].
  final ExistingWorkPolicy? politicaExistente;

  /// Cria um registro determinístico de agendamento único do WorkManager.
  const RegistroTarefaUnicaWorkmanagerFake({
    required this.nomeUnico,
    required this.nomeTarefa,
    this.restricoes,
    this.politicaExistente,
  });
}

/// Biblioteca `test-only` de Fake determinístico em memória para a fronteira nativa [Workmanager].
///
/// Registra inicializações, handlers de `executeTask`, agendamentos únicos e
/// cancelamentos por nome sem depender de canais nativos Android/iOS,
/// permitindo também simular falhas determinísticas do plugin.
class WorkmanagerFake extends Fake implements Workmanager {
  /// Histórico ordenado de tarefas únicas agendadas via [registerOneOffTask].
  final List<RegistroTarefaUnicaWorkmanagerFake> tarefasUnicasRegistradas = [];

  /// Histórico ordenado de nomes únicos cancelados via [cancelByUniqueName].
  final List<String> nomesUnicosCancelados = [];

  /// Último manipulador registrado via [executeTask].
  BackgroundTaskHandler? ultimoHandlerRegistrado;

  /// Quantidade de invocações a [executeTask].
  int chamadasExecuteTask = 0;

  /// Quantidade de invocações a [initialize].
  int chamadasInitialize = 0;

  /// Último `callbackDispatcher` entregue a [initialize].
  Function? ultimoDispatcherInicializado;

  /// Exceção opcional lançada ao invocar [registerOneOffTask].
  Object? erroAoRegistrar;

  /// Exceção opcional lançada ao invocar [cancelByUniqueName].
  Object? erroAoCancelar;

  @override
  Future<void> initialize(
    Function callbackDispatcher, {
    @Deprecated('Use debug mode configuration instead') bool isInDebugMode = false,
  }) async {
    chamadasInitialize++;
    ultimoDispatcherInicializado = callbackDispatcher;
  }

  @override
  void executeTask(
    BackgroundTaskHandler backgroundTask, {
    BackgroundTaskStoppedHandler? onTaskStopped,
  }) {
    chamadasExecuteTask++;
    ultimoHandlerRegistrado = backgroundTask;
  }

  @override
  Future<void> registerOneOffTask(
    String uniqueName,
    String taskName, {
    Map<String, dynamic>? inputData,
    Duration? initialDelay,
    Constraints? constraints,
    ExistingWorkPolicy? existingWorkPolicy,
    BackoffPolicy? backoffPolicy,
    Duration? backoffPolicyDelay,
    String? tag,
    OutOfQuotaPolicy? outOfQuotaPolicy,
    ForegroundServiceConfig? foregroundServiceConfig,
    bool expedited = false,
  }) async {
    final erro = erroAoRegistrar;
    if (erro != null) {
      throw erro;
    }
    tarefasUnicasRegistradas.add(
      RegistroTarefaUnicaWorkmanagerFake(
        nomeUnico: uniqueName,
        nomeTarefa: taskName,
        restricoes: constraints,
        politicaExistente: existingWorkPolicy,
      ),
    );
  }

  @override
  Future<void> cancelByUniqueName(String uniqueName) async {
    final erro = erroAoCancelar;
    if (erro != null) {
      throw erro;
    }
    nomesUnicosCancelados.add(uniqueName);
  }
}
