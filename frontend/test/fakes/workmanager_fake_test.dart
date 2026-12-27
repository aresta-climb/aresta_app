// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:workmanager/workmanager.dart';
import 'workmanager_fake.dart';

void _dispatcherDummy() {}

void main() {
  group('WorkmanagerFake', () {
    test('registra initialize, executeTask, tarefas únicas e cancelamentos por nome', () async {
      final fake = WorkmanagerFake();

      await fake.initialize(_dispatcherDummy);
      expect(fake.chamadasInitialize, 1);
      expect(fake.ultimoDispatcherInicializado, same(_dispatcherDummy));

      fake.executeTask((task, inputData) async => true);
      expect(fake.chamadasExecuteTask, 1);
      expect(await fake.ultimoHandlerRegistrado!('t1', null), isTrue);

      await fake.registerOneOffTask(
        'unico_1',
        'tarefa_sync',
        initialDelay: const Duration(seconds: 10),
        constraints: Constraints(networkType: NetworkType.connected),
        existingWorkPolicy: ExistingWorkPolicy.replace,
        backoffPolicy: BackoffPolicy.exponential,
        backoffPolicyDelay: const Duration(minutes: 1),
      );
      await fake.cancelByUniqueName('unico_1');

      expect(fake.tarefasUnicasRegistradas, hasLength(1));
      expect(fake.tarefasUnicasRegistradas.first.nomeUnico, 'unico_1');
      expect(fake.tarefasUnicasRegistradas.first.nomeTarefa, 'tarefa_sync');
      expect(
        fake.tarefasUnicasRegistradas.first.atrasoInicial,
        const Duration(seconds: 10),
      );
      expect(
        fake.tarefasUnicasRegistradas.first.restricoes?.networkType,
        NetworkType.connected,
      );
      expect(
        fake.tarefasUnicasRegistradas.first.politicaExistente,
        ExistingWorkPolicy.replace,
      );
      expect(
        fake.tarefasUnicasRegistradas.first.politicaBackoff,
        BackoffPolicy.exponential,
      );
      expect(
        fake.tarefasUnicasRegistradas.first.atrasoBackoff,
        const Duration(minutes: 1),
      );
      expect(fake.nomesUnicosCancelados, ['unico_1']);
    });

    test('propaga erros determinísticos configurados para agendamento e cancelamento', () async {
      final fake = WorkmanagerFake()
        ..erroAoRegistrar = StateError('falha_registro')
        ..erroAoCancelar = StateError('falha_cancelamento');

      await expectLater(
        fake.registerOneOffTask('u', 't'),
        throwsA(isA<StateError>()),
      );
      await expectLater(
        fake.cancelByUniqueName('u'),
        throwsA(isA<StateError>()),
      );
    });
  });
}
