// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:workmanager/workmanager.dart';

import 'package:frontend/application_managers/segundo_plano/despachante_segundo_plano.dart';
import 'package:frontend/application_managers/migracao/migracao_background_orchestrator.dart';
import 'package:frontend/services/feedback/feedback_network_service.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import '../../fakes/telemetria_service_fake.dart';
import '../../fakes/app_logger_fake.dart';

class FakePathProviderPlatform extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  final String tempPath;
  FakePathProviderPlatform(this.tempPath);

  @override
  Future<String?> getApplicationDocumentsPath() async => tempPath;
  @override
  Future<String?> getApplicationSupportPath() async => tempPath;
  @override
  Future<String?> getLibraryPath() async => tempPath;
}

class WorkmanagerFake extends Fake implements Workmanager {
  BackgroundTaskHandler? ultimoHandlerRegistrado;
  int chamadasExecuteTask = 0;

  @override
  void executeTask(
    BackgroundTaskHandler backgroundTask, {
    BackgroundTaskStoppedHandler? onTaskStopped,
  }) {
    chamadasExecuteTask++;
    ultimoHandlerRegistrado = backgroundTask;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('BackgroundDispatcher', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('bg_dispatcher_test_');
      PathProviderPlatform.instance = FakePathProviderPlatform(tempDir.path);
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
      'callbackDispatcher inicializa Sentry antes do Firebase, aguarda envios pendentes e encerra Sentry ao concluir',
      () async {
        final fakeWm = WorkmanagerFake();
        final ordem = <String>[];

        callbackDispatcher(
          workmanager: fakeWm,
          dsnSentry: 'https://pub@o1.ingest.sentry.io/1',
          initSentryOverride: () async {
            ordem.add('initSentry');
          },
          closeSentryOverride: () async {
            ordem.add('closeSentry');
          },
          initFirebaseOverride: () async {
            ordem.add('initFirebase');
          },
        );

        expect(fakeWm.chamadasExecuteTask, 1);
        expect(fakeWm.ultimoHandlerRegistrado, isNotNull);
        await fakeWm.ultimoHandlerRegistrado!('send_feedback_task', null);
        expect(ordem, equals(['initSentry', 'initFirebase', 'closeSentry']));
      },
    );

    test(
      'callbackDispatcher encerra e faz flush do Sentry no finally mesmo quando a tarefa falha e dispara backoff',
      () async {
        final fakeWm = WorkmanagerFake();
        bool sentryFechado = false;
        SharedPreferences.setMockInitialValues({'cached_data_version': 0});

        callbackDispatcher(
          workmanager: fakeWm,
          dsnSentry: 'https://pub@o1.ingest.sentry.io/1',
          initSentryOverride: () async {},
          closeSentryOverride: () async {
            sentryFechado = true;
          },
          initFirebaseOverride: () async {},
        );

        await expectLater(
          fakeWm.ultimoHandlerRegistrado!(
            MigracaoBackgroundOrchestrator.kNomeTarefaMigracao,
            null,
          ),
          throwsA(isA<Exception>()),
        );
        expect(sentryFechado, isTrue);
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
          initFirebaseOverride: () async {},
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
          initFirebaseOverride: () async {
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
          initFirebaseOverride: () async {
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

      try {
        callbackDispatcher();
      } catch (_) {}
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

    test('lança exceção se o runner de migração retornar false', () async {
      expect(
        () async => await BackgroundDispatcher.executarTarefa(
          MigracaoBackgroundOrchestrator.kNomeTarefaMigracao,
          migracaoRunner: () async => false,
        ),
        throwsA(isA<Exception>()),
      );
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
      'captura ExcecaoHttpFeedback 503 ou SocketException registrando apenas logAviso e relançando para ativar backoff do Workmanager',
      () async {
        final mockLogger = AppLoggerFake();
        AppLogger.instance = mockLogger;

        await expectLater(
          BackgroundDispatcher.executarTarefa(
            'send_feedback_task',
            feedbackRunner: () async {
              throw const ExcecaoHttpFeedback(
                codigoStatusHttp: 503,
                corpoResposta: 'Service Unavailable',
              );
            },
          ),
          throwsA(isA<Exception>()),
        );

        expect(mockLogger.recordedWarnings, hasLength(1));
        expect(mockLogger.recordedErrors, isEmpty);

        mockLogger.recordedWarnings.clear();
        await expectLater(
          BackgroundDispatcher.executarTarefa(
            'send_feedback_task',
            feedbackRunner: () async {
              throw const SocketException('Software caused connection abort');
            },
          ),
          throwsA(isA<Exception>()),
        );

        expect(mockLogger.recordedWarnings, hasLength(1));
        expect(mockLogger.recordedErrors, isEmpty);
      },
    );

    test(
      'captura erro definitivo (HTTP 500) registrando logError e relançando para backoff',
      () async {
        final mockLogger = AppLoggerFake();
        AppLogger.instance = mockLogger;

        await expectLater(
          BackgroundDispatcher.executarTarefa(
            'send_feedback_task',
            feedbackRunner: () async {
              throw const ExcecaoHttpFeedback(
                codigoStatusHttp: 500,
                corpoResposta: 'Internal Error',
              );
            },
          ),
          throwsA(isA<Exception>()),
        );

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
        await expectLater(
          BackgroundDispatcher.executarTarefa(
            MigracaoBackgroundOrchestrator.kNomeTarefaMigracao,
          ),
          throwsA(isA<Exception>()),
        );
      },
    );
  });
}
