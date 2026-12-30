// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

import 'package:frontend/application_managers/segundo_plano/despachante_segundo_plano.dart';
import 'package:frontend/application_managers/migracao/migracao_background_orchestrator.dart';
import 'package:frontend/services/feedback/feedback_network_service.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import '../../fakes/telemetria_service_fake.dart';
import '../../fakes/app_logger_fake.dart';
import '../../fakes/path_provider_platform_fake.dart';
import '../../fakes/workmanager_fake.dart';
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('BackgroundDispatcher', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('bg_dispatcher_test_');
      PathProviderPlatform.instance = PathProviderPlatformFake(tempDir.path);
      SharedPreferences.setMockInitialValues({});
      TelemetryService.instance = TelemetriaServiceFake();
    });

    tearDown(() async {
      TelemetryService.resetForTesting();
      AppLogger.resetForTesting();
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    });

    test(
      'callbackDispatcher inicializa Sentry antes do Firebase leve em segundo plano, ativa AppCheck apenas para send_feedback_task e encerra Sentry ao concluir',
      () async {
        final fakeWm = WorkmanagerFake();
        final ordem = <String>[];
        final flagsAppCheck = <bool>[];

        callbackDispatcher(
          workmanager: fakeWm,
          dsnSentry: 'https://pub@o1.ingest.sentry.io/1',
          initSentryOverride: () async {
            ordem.add('initSentry');
          },
          closeSentryOverride: () async {
            ordem.add('closeSentry');
          },
          initFirebaseOverride: ({required bool ativarAppCheck}) async {
            ordem.add('initFirebase');
            flagsAppCheck.add(ativarAppCheck);
          },
        );

        expect(fakeWm.chamadasExecuteTask, 1);
        expect(fakeWm.ultimoHandlerRegistrado, isNotNull);
        await fakeWm.ultimoHandlerRegistrado!('send_feedback_task', null);
        expect(ordem, equals(['initSentry', 'initFirebase', 'closeSentry']));
        expect(flagsAppCheck, equals([true]));
      },
    );

    test(
      'callbackDispatcher não ativa AppCheck para tarefa de migração e faz flush do Sentry no finally mesmo retornando false',
      () async {
        final fakeWm = WorkmanagerFake();
        bool sentryFechado = false;
        bool? ativouAppCheckMigracao;
        SharedPreferences.setMockInitialValues({'cached_data_version': 0});

        callbackDispatcher(
          workmanager: fakeWm,
          dsnSentry: 'https://pub@o1.ingest.sentry.io/1',
          initSentryOverride: () async {},
          closeSentryOverride: () async {
            sentryFechado = true;
          },
          initFirebaseOverride: ({required bool ativarAppCheck}) async {
            ativouAppCheckMigracao = ativarAppCheck;
          },
        );

        final resultado = await fakeWm.ultimoHandlerRegistrado!(
          MigracaoBackgroundOrchestrator.kNomeTarefaMigracao,
          null,
        );
        expect(resultado, isFalse);
        expect(sentryFechado, isTrue);
        expect(ativouAppCheckMigracao, isFalse);
      },
    );

    test(
      'callbackDispatcher ignora inicialização do Sentry quando DSN é vazio e absorve falha na inicialização do Sentry',
      () async {
        final fakeWm = WorkmanagerFake();
        bool initChamado = false;
        bool closeChamado = false;

        callbackDispatcher(
          workmanager: fakeWm,
          dsnSentry: '',
          initSentryOverride: () async {
            initChamado = true;
          },
          closeSentryOverride: () async {
            closeChamado = true;
          },
          initFirebaseOverride: ({required bool ativarAppCheck}) async {},
        );

        await fakeWm.ultimoHandlerRegistrado!('send_feedback_task', null);
        expect(initChamado, isFalse);
        expect(closeChamado, isFalse);

        // Falha ao inicializar Sentry não impede execução da tarefa nem fecha Sentry não inicializado
        final fakeWmErro = WorkmanagerFake();
        bool firebaseExecutado = false;
        bool closeAposErro = false;

        callbackDispatcher(
          workmanager: fakeWmErro,
          dsnSentry: 'https://pub@o1.ingest.sentry.io/1',
          initSentryOverride: () async {
            throw Exception('Falha simulada ao iniciar Sentry');
          },
          closeSentryOverride: () async {
            closeAposErro = true;
          },
          initFirebaseOverride: ({required bool ativarAppCheck}) async {
            firebaseExecutado = true;
          },
        );

        await fakeWmErro.ultimoHandlerRegistrado!('send_feedback_task', null);
        expect(firebaseExecutado, isTrue);
        expect(closeAposErro, isFalse);
      },
    );

    test(
      'callbackDispatcher captura falha na inicialização do Firebase e registra via logError',
      () async {
        final fakeWm = WorkmanagerFake();
        final mockLogger = AppLoggerFake();
        AppLogger.instance = mockLogger;

        callbackDispatcher(
          workmanager: fakeWm,
          dsnSentry: '',
          initFirebaseOverride: ({required bool ativarAppCheck}) async {
            throw Exception('Erro de conexão com o Firebase');
          },
        );

        expect(fakeWm.ultimoHandlerRegistrado, isNotNull);
        await fakeWm.ultimoHandlerRegistrado!('send_feedback_task', null);

        expect(mockLogger.recordedErrors, hasLength(1));
        final recorded = mockLogger.recordedErrors.first;
        expect(
          recorded['contextMessage'],
          contains('[BackgroundDispatcher] Falha ao inicializar Firebase no background'),
        );
        expect(
          recorded['error'].toString(),
          contains('Erro de conexão com o Firebase'),
        );
        expect(recorded['stackTrace'], isNotNull);
      },
    );

    test('callbackDispatcher sem argumentos utiliza instância padrão e exercita initFirebase e Sentry padrão quando sem override', () async {
      final fakeWm = WorkmanagerFake();
      final mockLogger = AppLoggerFake();
      AppLogger.instance = mockLogger;

      callbackDispatcher(
        workmanager: fakeWm,
        dsnSentry: 'https://pub@127.0.0.1/1',
      );
      await fakeWm.ultimoHandlerRegistrado!('send_feedback_task', null);
      expect(mockLogger.recordedErrors, isNotEmpty);

      expect(() => callbackDispatcher(), returnsNormally);
    });

    test('despacha send_feedback_task para o runner de feedback', () async {
      bool feedbackExecutado = false;

      final result = await BackgroundDispatcher.executarTarefa(
        'send_feedback_task',
        feedbackRunner: () async {
          feedbackExecutado = true;
        },
      );

      expect(result, isTrue);
      expect(feedbackExecutado, isTrue);
    });

    test('despacha tarefa de migracao para o runner de migração', () async {
      bool migracaoExecutada = false;

      final result = await BackgroundDispatcher.executarTarefa(
        MigracaoBackgroundOrchestrator.kNomeTarefaMigracao,
        migracaoRunner: () async {
          migracaoExecutada = true;
          return true;
        },
      );

      expect(result, isTrue);
      expect(migracaoExecutada, isTrue);
    });

    test('retorna false (Result.retry) se o runner de migração retornar false', () async {
      final resultado = await BackgroundDispatcher.executarTarefa(
        MigracaoBackgroundOrchestrator.kNomeTarefaMigracao,
        migracaoRunner: () async => false,
      );
      expect(resultado, isFalse);
    });

    test(
      'aceita tarefa desconhecida sem lançar erro e registra via logError',
      () async {
        final mockLogger = AppLoggerFake();
        AppLogger.instance = mockLogger;

        final result = await BackgroundDispatcher.executarTarefa(
          'tarefa_inexistente_123',
        );
        expect(result, isTrue);

        expect(mockLogger.recordedErrors, hasLength(1));
        final erro = mockLogger.recordedErrors.first;
        expect(
          erro['contextMessage'],
          contains('Tarefa desconhecida recebida: tarefa_inexistente_123'),
        );
        expect(erro['stackTrace'], isNotNull);
      },
    );

    test(
      'captura ExcecaoHttpFeedback 503 ou SocketException registrando apenas logAviso e retornando false (Result.retry) para backoff do Workmanager',
      () async {
        final mockLogger = AppLoggerFake();
        AppLogger.instance = mockLogger;

        final resultado503 = await BackgroundDispatcher.executarTarefa(
          'send_feedback_task',
          feedbackRunner: () async {
            throw const ExcecaoHttpFeedback(
              codigoStatusHttp: 503,
              corpoResposta: 'Service Unavailable',
            );
          },
        );

        expect(resultado503, isFalse);
        expect(mockLogger.recordedWarnings, hasLength(1));
        expect(mockLogger.recordedErrors, isEmpty);

        mockLogger.recordedWarnings.clear();
        final resultadoSocket = await BackgroundDispatcher.executarTarefa(
          'send_feedback_task',
          feedbackRunner: () async {
            throw const SocketException('Software caused connection abort');
          },
        );

        expect(resultadoSocket, isFalse);
        expect(mockLogger.recordedWarnings, hasLength(1));
        expect(mockLogger.recordedErrors, isEmpty);
      },
    );

    test(
      'captura HTTP 500 registrando logError e retornando false (Result.retry), e erro definitivo não-5xx retornando true sem loop infinito',
      () async {
        final mockLogger = AppLoggerFake();
        AppLogger.instance = mockLogger;

        final resultado500 = await BackgroundDispatcher.executarTarefa(
          'send_feedback_task',
          feedbackRunner: () async {
            throw const ExcecaoHttpFeedback(
              codigoStatusHttp: 500,
              corpoResposta: 'Internal Error',
            );
          },
        );

        expect(resultado500, isFalse);
        expect(mockLogger.recordedErrors, hasLength(1));
        expect(mockLogger.recordedWarnings, isEmpty);

        mockLogger.recordedErrors.clear();
        final resultadoDefinitivo = await BackgroundDispatcher.executarTarefa(
          'send_feedback_task',
          feedbackRunner: () async {
            throw StateError('erro interno definitivo inesperado');
          },
        );

        expect(resultadoDefinitivo, isTrue);
        expect(mockLogger.recordedErrors, hasLength(1));
        expect(mockLogger.recordedWarnings, isEmpty);

        mockLogger.recordedErrors.clear();
        mockLogger.recordedWarnings.clear();
        final resultadoTimeout = await BackgroundDispatcher.executarTarefa(
          'send_feedback_task',
          feedbackRunner: () async {
            throw TimeoutException('Timeout ao enviar feedback');
          },
        );

        expect(resultadoTimeout, isFalse);
        expect(mockLogger.recordedErrors, hasLength(1));
        expect(mockLogger.recordedWarnings, isEmpty);
      },
    );

    test(
      'executa branches padrão quando runners não são fornecidos',
      () async {
        final feedbackResult = await BackgroundDispatcher.executarTarefa(
          'send_feedback_task',
        );
        expect(feedbackResult, isTrue);

        SharedPreferences.setMockInitialValues({'cached_data_version': 999});
        final migracaoResult = await BackgroundDispatcher.executarTarefa(
          MigracaoBackgroundOrchestrator.kNomeTarefaMigracao,
        );
        expect(migracaoResult, isTrue);

        SharedPreferences.setMockInitialValues({'cached_data_version': 0});
        final migracaoFalha = await BackgroundDispatcher.executarTarefa(
          MigracaoBackgroundOrchestrator.kNomeTarefaMigracao,
        );
        expect(migracaoFalha, isFalse);
      },
    );
  });
}
