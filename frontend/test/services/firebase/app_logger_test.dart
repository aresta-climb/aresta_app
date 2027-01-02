// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:io';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/http/cliente_http_aresta.dart';
import '../../fakes/app_logger_fake.dart';

void main() {
  group('AppLogger - Comportamento com AppLoggerFake', () {
    late AppLoggerFake loggerFalso;

    setUp(() {
      loggerFalso = AppLoggerFake();
      AppLogger.instance = loggerFalso;
    });

    test('deve registrar erro no AppLoggerFake com stackTrace obrigatório', () {
      final exception = Exception('Falha grave');
      final stack = StackTrace.fromString('linha 1, arquivo teste.dart');

      AppLogger.instance.logError(
        'Erro de teste',
        error: exception,
        stackTrace: stack,
      );

      expect(loggerFalso.recordedErrors.length, 1);
      expect(
        loggerFalso.recordedErrors.first['contextMessage'],
        'Erro de teste',
      );
      expect(loggerFalso.recordedErrors.first['error'], exception);
      expect(loggerFalso.recordedErrors.first['stackTrace'], stack);
    });

    test('logCrash deve registrar erro com fatal = true e stackTrace no AppLoggerFake', () {
      final exception = Exception('Falha crítica de download');
      final stack = StackTrace.fromString('stack crash falso');

      AppLogger.instance.logCrash(
        'Falha no download offline',
        error: exception,
        stackTrace: stack,
      );

      expect(loggerFalso.recordedErrors.length, 1);
      expect(
        loggerFalso.recordedErrors.first['contextMessage'],
        'Falha no download offline',
      );
      expect(loggerFalso.recordedErrors.first['error'], exception);
      expect(loggerFalso.recordedErrors.first['stackTrace'], stack);
      expect(loggerFalso.recordedErrors.first['fatal'], isTrue);
    });

    test('logInfo deve registrar mensagem informativa no AppLoggerFake', () {
      AppLogger.instance.logInfo('Live reload conectado');

      expect(loggerFalso.recordedInfos.length, 1);
      expect(loggerFalso.recordedInfos.first, 'Live reload conectado');
    });

    test('logAviso deve registrar aviso estruturado no AppLoggerFake', () {
      AppLogger.instance.logAviso(
        'Aviso de rede lenta',
        origem: 'rede',
        acao: 'rede_lenta',
      );

      expect(loggerFalso.recordedWarnings.length, 1);
      expect(loggerFalso.recordedWarnings.first, 'Aviso de rede lenta');
      expect(loggerFalso.recordedStructuredWarnings.first, {
        'origem': 'rede',
        'acao': 'rede_lenta',
        'mensagem': 'Aviso de rede lenta',
      });
    });
  });

  group('AppLogger - Instância Real com Sobrescritas de Telemetria', () {
    test(
      'deve enviar erro para Crashlytics quando modo debug está desativado',
      () async {
        AppLogger.resetForTesting();

        // Simula modo release (debug false)
        AppLogger.instance.debugModeOverride = false;

        bool crashlyticsCalled = false;
        dynamic capturedException;
        String? capturedReason;
        StackTrace? capturedStack;

        final stack = StackTrace.fromString('stack trace de producao');

        // Injeta sobrescrita determinística do Crashlytics
        AppLogger.instance.crashlyticsOverride =
            (
              exception,
              st, {
              reason,
              printDetails = false,
              fatal = false,
            }) async {
              crashlyticsCalled = true;
              capturedException = exception;
              capturedReason = reason;
              capturedStack = st;
            };

        AppLogger.instance.logError(
          'Erro de produção fake',
          error: Exception('Crash'),
          stackTrace: stack,
        );

        expect(crashlyticsCalled, isTrue);
        expect(capturedReason, 'Erro de produção fake');
        expect(capturedException.toString(), contains('Crash'));
        expect(capturedStack, stack);
      },
    );

    test(
      'logCrash deve enviar erro para Crashlytics com fatal = true e stackTrace',
      () async {
        AppLogger.resetForTesting();
        AppLogger.instance.debugModeOverride = false;

        bool crashlyticsCalled = false;
        bool? capturedFatal;
        String? capturedReason;
        StackTrace? capturedStack;

        final stack = StackTrace.fromString('stack crash real');

        AppLogger.instance.crashlyticsOverride =
            (
              exception,
              st, {
              reason,
              printDetails = false,
              fatal = false,
            }) async {
              crashlyticsCalled = true;
              capturedReason = reason;
              capturedFatal = fatal;
              capturedStack = st;
            };

        AppLogger.instance.logCrash(
          'Falha crítica no sync offline',
          error: Exception('Checksum mismatch'),
          stackTrace: stack,
        );

        expect(crashlyticsCalled, isTrue);
        expect(capturedReason, 'Falha crítica no sync offline');
        expect(capturedFatal, isTrue);
        expect(capturedStack, stack);
      },
    );

    test('logInfo deve registrar breadcrumb no Crashlytics em modo release', () {
      AppLogger.resetForTesting();
      AppLogger.instance.debugModeOverride = false;

      String? loggedMessage;
      AppLogger.instance.crashlyticsLogOverride = (msg) {
        loggedMessage = msg;
      };

      AppLogger.instance.logInfo('Iniciando download do croqui pico_1');

      expect(loggedMessage, 'Iniciando download do croqui pico_1');
    });

    test('logAviso deve registrar exclusivamente breadcrumb no Crashlytics em release sem chamar recordError', () {
      AppLogger.resetForTesting();
      AppLogger.instance.debugModeOverride = false;

      String? loggedMessage;
      AppLogger.instance.crashlyticsLogOverride = (msg) {
        loggedMessage = msg;
      };

      bool errorReported = false;
      AppLogger.instance.crashlyticsOverride = (
        exception,
        st, {
        reason,
        printDetails = false,
        fatal = false,
      }) async {
        errorReported = true;
      };

      AppLogger.instance.logAviso(
        'Instabilidade momentânea',
        origem: 'rede',
        acao: 'instabilidade_momentanea',
      );

      expect(loggedMessage, '⚠️ AVISO [rede/instabilidade_momentanea]: Instabilidade momentânea');
      expect(errorReported, isFalse, reason: 'logAviso nunca deve acionar recordError no Crashlytics');
    });

    test('Deve enviar erro para Crashlytics mesmo quando modo debug está ativado (debugModeOverride = true)', () async {
      AppLogger.resetForTesting();
      AppLogger.instance.debugModeOverride = true;

      bool crashlyticsCalled = false;
      dynamic capturedException;
      String? capturedReason;
      StackTrace? capturedStack;

      final stack = StackTrace.fromString('stack trace de desenvolvimento');

      AppLogger.instance.crashlyticsOverride = (
        exception,
        st, {
        reason,
        printDetails = false,
        fatal = false,
      }) async {
        crashlyticsCalled = true;
        capturedException = exception;
        capturedReason = reason;
        capturedStack = st;
      };

      AppLogger.instance.logError(
        'Erro em modo desenvolvimento',
        error: Exception('Falha dev'),
        stackTrace: stack,
      );

      expect(crashlyticsCalled, isTrue);
      expect(capturedReason, 'Erro em modo desenvolvimento');
      expect(capturedException.toString(), contains('Falha dev'));
      expect(capturedStack, stack);
    });

    test('logCrash deve enviar erro fatal para Crashlytics mesmo quando debugModeOverride = true', () async {
      AppLogger.resetForTesting();
      AppLogger.instance.debugModeOverride = true;

      bool crashlyticsCalled = false;
      bool? capturedFatal;
      String? capturedReason;
      StackTrace? capturedStack;

      final stack = StackTrace.fromString('stack crash dev');

      AppLogger.instance.crashlyticsOverride = (
        exception,
        st, {
        reason,
        printDetails = false,
        fatal = false,
      }) async {
        crashlyticsCalled = true;
        capturedReason = reason;
        capturedFatal = fatal;
        capturedStack = st;
      };

      AppLogger.instance.logCrash(
        'Falha crítica em dev',
        error: Exception('Erro grave'),
        stackTrace: stack,
      );

      expect(crashlyticsCalled, isTrue);
      expect(capturedReason, 'Falha crítica em dev');
      expect(capturedFatal, isTrue);
      expect(capturedStack, stack);
    });

    test('logInfo deve registrar breadcrumb no Crashlytics quando modo debug está ativado (debugModeOverride = true)', () {
      AppLogger.resetForTesting();
      AppLogger.instance.debugModeOverride = true;

      String? loggedMessage;
      AppLogger.instance.crashlyticsLogOverride = (msg) {
        loggedMessage = msg;
      };

      AppLogger.instance.logInfo('Info em ambiente dev');

      expect(loggedMessage, 'Info em ambiente dev');
    });

    test('logAviso deve registrar breadcrumb no Crashlytics quando modo debug está ativado (debugModeOverride = true)', () {
      AppLogger.resetForTesting();
      AppLogger.instance.debugModeOverride = true;

      String? loggedMessage;
      AppLogger.instance.crashlyticsLogOverride = (msg) {
        loggedMessage = msg;
      };

      bool errorReported = false;
      AppLogger.instance.crashlyticsOverride = (
        exception,
        st, {
        reason,
        printDetails = false,
        fatal = false,
      }) async {
        errorReported = true;
      };

      AppLogger.instance.logAviso(
        'Aviso em ambiente dev',
        origem: 'teste',
        acao: 'aviso_dev',
      );

      expect(loggedMessage, '⚠️ AVISO [teste/aviso_dev]: Aviso em ambiente dev');
      expect(errorReported, isFalse);
    });

    test('Não deve tentar acessar FirebaseCrashlytics.instance nativo em ambiente de teste quando overrides forem nulos', () {
      AppLogger.resetForTesting();
      expect(AppLogger.instance.crashlyticsOverride, isNull);
      expect(AppLogger.instance.crashlyticsLogOverride, isNull);

      expect(() => AppLogger.instance.logInfo('Info sem Firebase'), returnsNormally);
      expect(
        () => AppLogger.instance.logAviso(
          'Aviso sem Firebase',
          origem: 'teste',
          acao: 'sem_firebase',
        ),
        returnsNormally,
      );
      expect(
        () => AppLogger.instance.logError(
          'Erro sem Firebase',
          stackTrace: StackTrace.current,
        ),
        returnsNormally,
      );
    });

    test('isFalhaConexaoOuTimeout identifica corretamente exceções de rede e timeout', () {
      expect(AppLogger.isFalhaConexaoOuTimeout(const SocketException('Failed host lookup')), isTrue);
      expect(AppLogger.isFalhaConexaoOuTimeout(const HttpException('Connection closed')), isTrue);
      expect(AppLogger.isFalhaConexaoOuTimeout(const HandshakeException('Handshake failed')), isTrue);
      expect(AppLogger.isFalhaConexaoOuTimeout(TimeoutException('Timed out')), isTrue);
      expect(AppLogger.isFalhaConexaoOuTimeout(ClientException('Connection reset by peer')), isTrue);
      expect(AppLogger.isFalhaConexaoOuTimeout('Exceção ao baixar: TimeoutException after 0:00:30'), isTrue);
      expect(AppLogger.isFalhaConexaoOuTimeout('SocketException: Network is unreachable'), isTrue);
      expect(AppLogger.isFalhaConexaoOuTimeout(Exception('Falha de rede')), isTrue);
      expect(
        AppLogger.isFalhaConexaoOuTimeout(
          'Falha ao obter id_token Google: [28404] Failed to retrieve an ID token.',
        ),
        isTrue,
      );

      // Não são falhas de rede/timeout
      expect(AppLogger.isFalhaConexaoOuTimeout(Exception('Checksum SHA-256 mismatch')), isFalse);
      expect(AppLogger.isFalhaConexaoOuTimeout('HTTP 404 ao baixar arquivo'), isFalse);
      expect(AppLogger.isFalhaConexaoOuTimeout('HTTP 500 Erro Interno'), isFalse);
      expect(AppLogger.isFalhaConexaoOuTimeout(const FileSystemException('No space')), isFalse);
    });

    test(
      'logFalhaSyncOuDownload deve delegar para logAviso (breadcrumb) e NÃO gerar issue no Crashlytics se for falha de conexão ou timeout',
      () async {
        AppLogger.resetForTesting();
        AppLogger.instance.debugModeOverride = false;

        String? loggedBreadcrumb;
        AppLogger.instance.crashlyticsLogOverride = (msg) {
          loggedBreadcrumb = msg;
        };

        bool errorReported = false;
        final stack = StackTrace.fromString('stack timeout');

        AppLogger.instance.crashlyticsOverride = (
          exception,
          st, {
          reason,
          printDetails = false,
          fatal = false,
        }) async {
          errorReported = true;
        };

        AppLogger.instance.logFalhaSyncOuDownload(
          'Falha ao baixar fotos do croqui',
          error: TimeoutException('Conexão instável'),
          stackTrace: stack,
        );

        expect(errorReported, isFalse, reason: 'Timeouts não devem gerar issues no Crashlytics');
        expect(loggedBreadcrumb, contains('Falha ao baixar fotos do croqui'));
      },
    );

    test(
      'logFalhaSyncOuDownload DEVE gerar crash (fatal = true) se for erro de integridade, 404, 500 ou hash',
      () async {
        AppLogger.resetForTesting();
        AppLogger.instance.debugModeOverride = false;

        bool? capturedFatal;
        String? capturedReason;
        final stack = StackTrace.fromString('stack integridade');

        AppLogger.instance.crashlyticsOverride =
            (
              exception,
              st, {
              reason,
              printDetails = false,
              fatal = false,
            }) async {
              capturedFatal = fatal;
              capturedReason = reason;
            };

        AppLogger.instance.logFalhaSyncOuDownload(
          'Falha definitiva no download do croqui pico_1',
          error: 'Checksum SHA-256 inválido para setor_1.webp',
          stackTrace: stack,
        );

        expect(capturedFatal, isTrue);
        expect(capturedReason, contains('pico_1'));
      },
    );

    test('isFalhaConexaoOuTimeout identifica códigos de erro transitórios HTTP 502, 503, 504, 429 e Gateway Timeout', () {
      expect(AppLogger.isFalhaConexaoOuTimeout('HTTP 504 ao baixar https://serving.arestaclimb.com/crags/1/crag_sector_13.webp'), isTrue);
      expect(AppLogger.isFalhaConexaoOuTimeout('504 Gateway Timeout'), isTrue);
      expect(AppLogger.isFalhaConexaoOuTimeout('HTTP 502 Bad Gateway'), isTrue);
      expect(AppLogger.isFalhaConexaoOuTimeout('HTTP 503 Service Unavailable'), isTrue);
      expect(AppLogger.isFalhaConexaoOuTimeout('HTTP 429 Too Many Requests'), isTrue);
      expect(AppLogger.isFalhaConexaoOuTimeout(504), isTrue);
      expect(AppLogger.isFalhaConexaoOuTimeout(502), isTrue);
      expect(AppLogger.isFalhaConexaoOuTimeout(503), isTrue);
      expect(AppLogger.isFalhaConexaoOuTimeout(429), isTrue);

      // Erros não transitórios devem continuar retornando false
      expect(AppLogger.isFalhaConexaoOuTimeout('HTTP 404 Not Found'), isFalse);
      expect(AppLogger.isFalhaConexaoOuTimeout('HTTP 500 Internal Server Error'), isFalse);
      expect(AppLogger.isFalhaConexaoOuTimeout(404), isFalse);
      expect(AppLogger.isFalhaConexaoOuTimeout(500), isFalse);
    });

    test('logFalhaSyncOuDownload registra HTTP 504 como logAviso (breadcrumb) sem gerar issue no Crashlytics', () async {
      AppLogger.resetForTesting();
      AppLogger.instance.debugModeOverride = false;

      String? loggedBreadcrumb;
      AppLogger.instance.crashlyticsLogOverride = (msg) {
        loggedBreadcrumb = msg;
      };

      bool errorReported = false;
      final stack = StackTrace.fromString('stack 504');

      AppLogger.instance.crashlyticsOverride = (
        exception,
        st, {
        reason,
        printDetails = false,
        fatal = false,
      }) async {
        errorReported = true;
      };

      AppLogger.instance.logFalhaSyncOuDownload(
        'Falha ao baixar imagem de setor: HTTP 504 ao baixar https://serving.arestaclimb.com/.../crag_sector_13.webp',
        error: 'HTTP 504 ao baixar https://serving.arestaclimb.com/.../crag_sector_13.webp',
        stackTrace: stack,
      );

      expect(errorReported, isFalse,
          reason: 'Erros HTTP 504 transitórios não devem gerar issue no Crashlytics');
      expect(loggedBreadcrumb, contains('504'));
    });

    test('isFalhaConexaoOuTimeout reconhece falhas de rede nativas de SDKs do Firebase (Remote Config, Installations e App Check)', () {
      expect(
        AppLogger.isFalhaConexaoOuTimeout(
          FirebaseException(
            plugin: 'firebase_remote_config',
            code: 'internal',
            message: 'Firebase Installations failed to get installation auth token for fetch.',
          ),
        ),
        isTrue,
      );
      expect(
        AppLogger.isFalhaConexaoOuTimeout(
          FirebaseException(
            plugin: 'firebase_remote_config',
            code: 'internal',
            message: 'The client had an error while calling the backend!',
          ),
        ),
        isTrue,
      );
      expect(
        AppLogger.isFalhaConexaoOuTimeout(
          FirebaseException(
            plugin: 'firebase_remote_config',
            code: 'internal',
            message: 'Unable to connect to the server. Check your connection and try again.',
          ),
        ),
        isTrue,
      );
      expect(
        AppLogger.isFalhaConexaoOuTimeout(
          FirebaseException(
            plugin: 'firebase_remote_config',
            code: 'internal',
            message: 'Fetch failed: server returned error.',
          ),
        ),
        isTrue,
      );
      expect(
        AppLogger.isFalhaConexaoOuTimeout(
          FirebaseException(
            plugin: 'firebase_app_check',
            code: 'unavailable',
            message: 'Service unavailable',
          ),
        ),
        isTrue,
      );
      expect(
        AppLogger.isFalhaConexaoOuTimeout(
          FirebaseException(
            plugin: 'firebase_auth',
            code: 'network-request-failed',
            message: 'A network error has occurred.',
          ),
        ),
        isTrue,
      );
      expect(
        AppLogger.isFalhaConexaoOuTimeout(
          FirebaseException(
            plugin: 'firebase_remote_config',
            code: 'throttled',
            message: 'Fetch throttled.',
          ),
        ),
        isTrue,
      );

      // Exceções do Firebase não relacionadas a conectividade/indisponibilidade devem retornar false
      expect(
        AppLogger.isFalhaConexaoOuTimeout(
          FirebaseException(
            plugin: 'firebase_core',
            code: 'permission-denied',
            message: 'Missing or insufficient permissions.',
          ),
        ),
        isFalse,
      );
    });

    test(
      'logInfo e logAviso devem enviar breadcrumbs simultaneamente para o Crashlytics e para o Sentry',
      () {
        AppLogger.resetForTesting();
        AppLogger.instance.debugModeOverride = false;

        final logsCrashlytics = <String>[];
        final breadcrumbsSentry = <Breadcrumb>[];

        AppLogger.instance.crashlyticsLogOverride = logsCrashlytics.add;
        AppLogger.instance.sentryBreadcrumbOverride = breadcrumbsSentry.add;

        AppLogger.instance.logInfo('Catálogo sincronizado com sucesso');
        AppLogger.instance.logAviso(
          'Latência elevada na CDN',
          origem: 'cdn',
          acao: 'latencia_elevada',
        );

        expect(logsCrashlytics, [
          'Catálogo sincronizado com sucesso',
          '⚠️ AVISO [cdn/latencia_elevada]: Latência elevada na CDN',
        ]);
        expect(breadcrumbsSentry.length, 2);
        expect(breadcrumbsSentry[0].message, 'Catálogo sincronizado com sucesso');
        expect(breadcrumbsSentry[0].level, SentryLevel.info);
        expect(
          breadcrumbsSentry[1].message,
          '⚠️ AVISO [cdn/latencia_elevada]: Latência elevada na CDN',
        );
        expect(breadcrumbsSentry[1].level, SentryLevel.warning);
      },
    );

    test(
      'logError e logCrash devem enviar exceções com StackTrace simultaneamente para o Crashlytics e para o Sentry',
      () async {
        AppLogger.resetForTesting();
        AppLogger.instance.debugModeOverride = false;

        final errosCrashlytics = <Map<String, dynamic>>[];
        final errosSentry = <Map<String, dynamic>>[];

        AppLogger.instance.crashlyticsOverride =
            (exception, st, {reason, printDetails = false, fatal = false}) async {
          errosCrashlytics.add({
            'exception': exception,
            'stackTrace': st,
            'reason': reason,
            'fatal': fatal,
          });
        };

        AppLogger.instance.sentryCaptureOverride =
            (exception, {stackTrace, reason, fatal = false, contextosExtras, fingerprint}) async {
          errosSentry.add({
            'exception': exception,
            'stackTrace': stackTrace,
            'reason': reason,
            'fatal': fatal,
          });
        };

        final stackNaoFatal = StackTrace.fromString('stack nao fatal');
        final stackFatal = StackTrace.fromString('stack fatal');

        AppLogger.instance.logError(
          'Falha ao decodificar manifesto local',
          error: const FormatException('Protobuf truncado'),
          stackTrace: stackNaoFatal,
        );

        AppLogger.instance.logCrash(
          'Corrupção detectada no arquivo de índice',
          error: null,
          stackTrace: stackFatal,
        );

        expect(errosCrashlytics.length, 2);
        expect(errosSentry.length, 2);

        expect(errosSentry[0]['reason'], 'Falha ao decodificar manifesto local');
        expect(errosSentry[0]['stackTrace'], stackNaoFatal);
        expect(errosSentry[0]['fatal'], isFalse);

        expect(errosSentry[1]['reason'], 'Corrupção detectada no arquivo de índice');
        expect(errosSentry[1]['stackTrace'], stackFatal);
        expect(errosSentry[1]['fatal'], isTrue);
        expect(
          errosSentry[1]['exception'].toString(),
          contains('Corrupção detectada no arquivo de índice'),
        );
      },
    );

    test(
      'logFalhaSyncOuDownload não deve abrir issue no Sentry nem no Crashlytics quando for falha de conexão ou timeout',
      () {
        AppLogger.resetForTesting();
        AppLogger.instance.debugModeOverride = false;

        final breadcrumbsSentry = <Breadcrumb>[];
        var capturouExcecaoSentry = false;

        AppLogger.instance.sentryBreadcrumbOverride = breadcrumbsSentry.add;
        AppLogger.instance.sentryCaptureOverride =
            (exception, {stackTrace, reason, fatal = false, contextosExtras, fingerprint}) async {
          capturouExcecaoSentry = true;
        };

        AppLogger.instance.logFalhaSyncOuDownload(
          'Falha ao baixar imagem',
          error: const SocketException('Sem rota para o host'),
          stackTrace: StackTrace.fromString('stack socket'),
        );

        expect(capturouExcecaoSentry, isFalse);
        expect(breadcrumbsSentry.length, 1);
        expect(breadcrumbsSentry.first.level, SentryLevel.warning);
        expect(breadcrumbsSentry.first.message, contains('Sem rota para o host'));
      },
    );

    test(
      'Executa caminhos nativos de fallback com segurança quando ignorarAmbienteDeTestesOverride está ativo',
      () async {
        AppLogger.resetForTesting();
        AppLogger.instance.debugModeOverride = false;
        AppLogger.instance.ignorarAmbienteDeTestesOverride = false;

        // Com ignorarAmbienteDeTestesOverride = false e sem SDK inicializado, consulta firebaseInicializado / Sentry.isEnabled
        expect(() => AppLogger.instance.logInfo('Checagem estado inicializado'), returnsNormally);
        expect(
          () => AppLogger.instance.logError(
            'Checagem erro estado inicializado',
            stackTrace: StackTrace.fromString('stack'),
          ),
          returnsNormally,
        );

        AppLogger.resetForTesting();
        AppLogger.instance.debugModeOverride = true;
        AppLogger.instance.ignorarAmbienteDeTestesOverride = true;

        expect(AppLogger.firebaseInicializado, isFalse);

        // Quando callbacks de override lançam erro ou SDK nativo não está inicializado,
        // o AppLogger deve capturar internamente sem propagar exceção para a aplicação
        AppLogger.instance.crashlyticsLogOverride = (_) => throw StateError('Falha simulada Crashlytics log');
        AppLogger.instance.sentryBreadcrumbOverride = (_) => throw StateError('Falha simulada Sentry breadcrumb');
        AppLogger.instance.crashlyticsOverride = (_, _, {reason, printDetails = false, fatal = false}) =>
            throw StateError('Falha simulada Crashlytics recordError');
        AppLogger.instance.sentryCaptureOverride = (_, {stackTrace, reason, fatal = false, contextosExtras, fingerprint}) =>
            throw StateError('Falha simulada Sentry capture');

        expect(() => AppLogger.instance.logInfo('Teste resiliência info'), returnsNormally);
        expect(
          () => AppLogger.instance.logAviso(
            'Teste resiliência aviso',
            origem: 'teste',
            acao: 'resiliencia_aviso',
          ),
          returnsNormally,
        );
        expect(
          () => AppLogger.instance.logError(
            'Teste resiliência erro',
            stackTrace: StackTrace.fromString('stack resiliencia'),
          ),
          returnsNormally,
        );

        // Exercita chamadas diretas ao SDK Sentry com Hub inicializado em memória
        await Sentry.init((options) {
          options.dsn = 'https://examplePublicKey@o0.ingest.sentry.io/0';
        });
        addTearDown(() async => await Sentry.close());

        AppLogger.resetForTesting();
        AppLogger.instance.debugModeOverride = false;
        AppLogger.instance.ignorarAmbienteDeTestesOverride = true;

        expect(() => AppLogger.instance.logInfo('Breadcrumb direto Sentry'), returnsNormally);
        expect(
          () => AppLogger.instance.logAviso(
            'Aviso direto Sentry',
            origem: 'teste',
            acao: 'aviso_direto_sentry',
          ),
          returnsNormally,
        );
        expect(
          () => AppLogger.instance.logError(
            'Erro direto Sentry',
            error: Exception('Exceção direta'),
            stackTrace: StackTrace.fromString('stack direta'),
            fatal: true,
          ),
          returnsNormally,
        );
      },
    );

    test(
      'Constantes centralizadas de modo de compilação refletem kModoDesenvolvimento e kModoReleaseOficial',
      () {
        expect(kReleaseLocal, isFalse);
        expect(kModoReleaseOficial, isFalse);
        expect(kModoDesenvolvimento, isTrue);
        expect(kModoDesenvolvimento, equals(!kModoReleaseOficial));
      },
    );

    test(
      'configurarEscopoSentry, logError e logCrash anexam contextosExtras no Scope do Sentry preservando contexto_erro e breadcrumbs',
      () async {
        final options = SentryOptions(
          dsn: 'https://examplePublicKey@o0.ingest.sentry.io/0',
        );
        final scope = Scope(options);
        final receitaTeste = <String, dynamic>{
          'seed': 849201,
          'dataset': 'toxico',
          'passos_minimos': [
            {'acao': 'tap', 'alvo': 'BackButton'},
          ],
        };

        AppLogger.configurarEscopoSentry(
          scope,
          'Crash encontrado pelo Robô Caótico',
          fatal: true,
          contextosExtras: {'receita_robo_caotico': receitaTeste},
        );

        expect(scope.level, SentryLevel.fatal);
        expect(scope.contexts['contexto_erro'], {
          'mensagem': 'Crash encontrado pelo Robô Caótico',
          'fatal': true,
        });
        expect(scope.contexts['receita_robo_caotico'], receitaTeste);

        // Verifica também via logCrash / logError com sentryCaptureOverride e AppLoggerFake
        AppLogger.resetForTesting();
        Map<String, Map<String, dynamic>>? contextosCapturados;
        AppLogger.instance.sentryCaptureOverride = (
          exception, {
          stackTrace,
          reason,
          fatal = false,
          contextosExtras,
          fingerprint,
        }) async {
          contextosCapturados = contextosExtras;
        };

        AppLogger.instance.logCrash(
          'Crash no robô caótico',
          error: StateError('Elemento desmontado'),
          stackTrace: StackTrace.fromString('stack robo'),
          contextosExtras: {'receita_robo_caotico': receitaTeste},
        );

        expect(contextosCapturados, isNotNull);
        expect(contextosCapturados!['receita_robo_caotico'], receitaTeste);

        final loggerFalso = AppLoggerFake();
        AppLogger.instance = loggerFalso;
        AppLogger.instance.logCrash(
          'Crash mock com receita',
          error: StateError('Erro'),
          stackTrace: StackTrace.fromString('stack'),
          contextosExtras: {'receita_robo_caotico': receitaTeste},
        );
        expect(
          loggerFalso.recordedErrors.last['contextosExtras'],
          {'receita_robo_caotico': receitaTeste},
        );

        AppLogger.resetForTesting();
        Object? erroCapturadoHook;
        String? msgCapturadaHook;
        bool? fatalCapturadoHook;
        AppLogger.instance.aoRegistrarErroOuCrash = (
          erro,
          stackTrace,
          mensagem, {
          required fatal,
        }) {
          erroCapturadoHook = erro;
          msgCapturadaHook = mensagem;
          fatalCapturadoHook = fatal;
        };

        AppLogger.instance.logError(
          'Erro monitorado pelo hook',
          error: const FormatException('Formato inválido'),
          stackTrace: StackTrace.fromString('stack hook'),
        );
        expect(erroCapturadoHook, isA<FormatException>());
        expect(msgCapturadaHook, 'Erro monitorado pelo hook');
        expect(fatalCapturadoHook, isFalse);
      },
    );

    test(
      'isFalhaConexaoOuTimeout inspeciona código HTTP em HttpException e ExcecaoComStatusHttp sem rebaixar 400/401/403/404/422/500',
      () {
        expect(AppLogger.isCodigoHttpTransitorio(408), isTrue);
        expect(AppLogger.isCodigoHttpTransitorio(429), isTrue);
        expect(AppLogger.isCodigoHttpTransitorio(502), isTrue);
        expect(AppLogger.isCodigoHttpTransitorio(503), isTrue);
        expect(AppLogger.isCodigoHttpTransitorio(504), isTrue);
        expect(AppLogger.isCodigoHttpTransitorio(400), isFalse);
        expect(AppLogger.isCodigoHttpTransitorio(401), isFalse);
        expect(AppLogger.isCodigoHttpTransitorio(403), isFalse);
        expect(AppLogger.isCodigoHttpTransitorio(404), isFalse);
        expect(AppLogger.isCodigoHttpTransitorio(422), isFalse);
        expect(AppLogger.isCodigoHttpTransitorio(500), isFalse);

        // HttpException com status definitivos NÃO pode ser rebaixada para aviso offline
        expect(
          AppLogger.isFalhaConexaoOuTimeout(
            HttpException(
              'Falha ao autenticar no Supabase (400): {"code":400,"error_code":"provider_disabled"}',
              uri: Uri.parse('https://yzkhiaoqtxvvcyyuwmqg.supabase.co/auth/v1/token'),
            ),
          ),
          isFalse,
        );
        expect(
          AppLogger.isFalhaConexaoOuTimeout(
            const HttpException('HTTP 401 Unauthorized'),
          ),
          isFalse,
        );
        expect(
          AppLogger.isFalhaConexaoOuTimeout(
            const HttpException('Status 403 Forbidden'),
          ),
          isFalse,
        );
        expect(
          AppLogger.isFalhaConexaoOuTimeout(
            const HttpException('Erro HTTP 500 no servidor'),
          ),
          isFalse,
        );

        // HttpException pura de transporte ou com código transitório retorna true
        expect(
          AppLogger.isFalhaConexaoOuTimeout(
            const HttpException('Connection closed before full header was received'),
          ),
          isTrue,
        );
        expect(
          AppLogger.isFalhaConexaoOuTimeout(
            const HttpException('HTTP 503 Service Unavailable'),
          ),
          isTrue,
        );
        expect(
          AppLogger.isFalhaConexaoOuTimeout(
            const HttpException('Falha temporária (408)'),
          ),
          isTrue,
        );

        // ExcecaoComStatusHttp tipada respeita o status HTTP antes do texto
        expect(
          AppLogger.isFalhaConexaoOuTimeout(
            const _ExcecaoHttpTeste(400, 'provider_disabled unavailable'),
          ),
          isFalse,
        );
        expect(
          AppLogger.isFalhaConexaoOuTimeout(
            const _ExcecaoHttpTeste(503, 'Indisponível'),
          ),
          isTrue,
        );
        expect(
          AppLogger.isFalhaConexaoOuTimeout(
            const _ExcecaoHttpTeste(null, 'Falha de rede local'),
          ),
          isTrue,
        );
      },
    );

    test(
      'isFalhaConexaoOuTimeout reconhece falhas offline nativas do iOS no Firebase e NSURLErrorDomain sem rebaixar HTTP 4xx/5xx',
      () {
        // Exceção real emitida pelo Firebase Remote Config + Installations no iOS sem sinal (ARESTA-APP-K)
        final excecaoOfflineIos = FirebaseException(
          plugin: 'firebase_remote_config',
          code: 'network-error',
          message:
              'Failed to get installations token. Error : Error Domain=com.firebase.installations Code=0 '
              '"Underlying error: The Internet connection appears to be offline." '
              'UserInfo={NSUnderlyingError={Error Domain=NSURLErrorDomain Code=-1009 '
              '"The Internet connection appears to be offline."}}',
        );
        expect(AppLogger.isFalhaConexaoOuTimeout(excecaoOfflineIos), isTrue);

        // Código 'network-error' com hífen isolado em FirebaseException
        expect(
          AppLogger.isFalhaConexaoOuTimeout(
            FirebaseException(
              plugin: 'firebase_remote_config',
              code: 'network-error',
              message: 'Falha de transporte nativo',
            ),
          ),
          isTrue,
        );

        // Mensagem nativa do SDK iOS do Firebase Installations isolada
        expect(
          AppLogger.isFalhaConexaoOuTimeout(
            Exception('Failed to get installations token.'),
          ),
          isTrue,
        );

        // Substring 'network-error' com hífen em exceção textual
        expect(
          AppLogger.isFalhaConexaoOuTimeout(
            Exception('[firebase_app_check/network-error] Falha temporária'),
          ),
          isTrue,
        );

        // Mensagens nativas de NSURLErrorDomain / CFNetwork (iOS e macOS)
        expect(
          AppLogger.isFalhaConexaoOuTimeout(
            Exception(
              'Error Domain=NSURLErrorDomain Code=-1009 "The Internet connection appears to be offline."',
            ),
          ),
          isTrue,
        );
        expect(
          AppLogger.isFalhaConexaoOuTimeout(
            Exception(
              'Error Domain=NSURLErrorDomain Code=-1005 "The network connection was lost."',
            ),
          ),
          isTrue,
        );
        expect(
          AppLogger.isFalhaConexaoOuTimeout(
            Exception(
              'Error Domain=NSURLErrorDomain Code=-1004 "Could not connect to the server."',
            ),
          ),
          isTrue,
        );
        expect(
          AppLogger.isFalhaConexaoOuTimeout(
            Exception(
              'Error Domain=NSURLErrorDomain Code=-1003 "A server with the specified hostname could not be found."',
            ),
          ),
          isTrue,
        );
        expect(
          AppLogger.isFalhaConexaoOuTimeout(
            Exception(
              'Error Domain=kCFErrorDomainCFNetwork Code=-1003 "Cannot find host"',
            ),
          ),
          isTrue,
        );
        expect(
          AppLogger.isFalhaConexaoOuTimeout(
            Exception(
              'Error Domain=NSURLErrorDomain Code=-1020 "A data connection is not currently allowed."',
            ),
          ),
          isTrue,
        );

        // Códigos HTTP definitivos continuam nunca sendo rebaixados mesmo com palavras de rede no corpo
        expect(
          AppLogger.isFalhaConexaoOuTimeout(
            const HttpException(
              'Falha na API (400): {"error":"network-error","detail":"The Internet connection appears to be offline"}',
            ),
          ),
          isFalse,
        );

        // logFalhaSyncOuDownload rebaixa a exceção iOS offline para logAviso sem acionar erro/crash
        final loggerFalso = AppLoggerFake();
        AppLogger.instance = loggerFalso;
        AppLogger.instance.logFalhaSyncOuDownload(
          'Falha ao buscar configurações no iOS offline',
          error: excecaoOfflineIos,
          stackTrace: StackTrace.fromString('stack ios offline'),
        );
        expect(loggerFalso.recordedWarnings, hasLength(1));
        expect(loggerFalso.recordedErrors, isEmpty);
      },
    );

    test(
      'isFalhaConexaoOuTimeout ignora dígitos 408/429/502/503/504 embutidos em hashes SHA-256 ou nomes de arquivo e exige contexto HTTP explícito',
      () {
        const hashComDigitos =
            'f0429e502a8b503d504f408b1c0d9e8f7a6b5c4d3e2f1a0b9c8d7e6f5a4b3c2d';
        expect(
          AppLogger.isFalhaConexaoOuTimeout(
            Exception(
              'Checksum SHA-256 divergente ao validar https://catalogo.arestaclimb.com/picos/cipo/setor.webp?v=$hashComDigitos',
            ),
          ),
          isFalse,
        );
        expect(
          AppLogger.isFalhaConexaoOuTimeout(
            'HTTP 404 ao baixar https://catalogo.arestaclimb.com/picos/cipo/setor.webp?v=$hashComDigitos',
          ),
          isFalse,
        );
        expect(
          AppLogger.isFalhaConexaoOuTimeout(
            'HTTP 500 Internal Server Error em https://catalogo.arestaclimb.com/picos/cipo/compilado.binarypb?v=$hashComDigitos',
          ),
          isFalse,
        );
        expect(
          AppLogger.isFalhaConexaoOuTimeout(
            Exception('Imagem corrompida em setor_502.webp (4290 bytes)'),
          ),
          isFalse,
        );

        // Contextos explícitos de status HTTP transitório continuam retornando true
        expect(
          AppLogger.isFalhaConexaoOuTimeout('status 503 ao consultar catálogo'),
          isTrue,
        );
        expect(
          AppLogger.isFalhaConexaoOuTimeout('erro 504 na borda CDN'),
          isTrue,
        );
        expect(
          AppLogger.isFalhaConexaoOuTimeout('429 Too Many Requests'),
          isTrue,
        );
        expect(
          AppLogger.isFalhaConexaoOuTimeout('408 Request Timeout'),
          isTrue,
        );
      },
    );

    test(
      'isFalhaConexaoOuTimeout reconhece falhas nativas de DNS do Android (UnknownHostException via Pigeon)',
      () {
        expect(
          AppLogger.isFalhaConexaoOuTimeout(
            FirebaseException(
              plugin: 'firebase_app_check',
              code: 'unknown',
              message:
                  'Unable to resolve host "firebaseappcheck.googleapis.com": No address associated with hostname',
            ),
          ),
          isTrue,
        );
        expect(
          AppLogger.isFalhaConexaoOuTimeout(
            Exception('No address associated with hostname'),
          ),
          isTrue,
        );
        expect(
          AppLogger.isFalhaConexaoOuTimeout(
            const HttpException(
              'HTTP 400: Unable to resolve host no corpo da resposta',
            ),
          ),
          isFalse,
        );
      },
    );

    test(
      'aguardarEnviosSentryPendentes aguarda capturas assíncronas em andamento e absorve falhas assíncronas de envio',
      () async {
        AppLogger.resetForTesting();
        addTearDown(AppLogger.resetForTesting);
        AppLogger.instance.debugModeOverride = false;

        final envioConcluido = Completer<void>();
        bool erroAssincronoDisparado = false;
        int chamadas = 0;

        AppLogger.instance.sentryCaptureOverride =
            (
              excecao, {
              stackTrace,
              reason,
              fatal = false,
              contextosExtras,
              fingerprint,
            }) {
              chamadas++;
              if (chamadas == 1) {
                return envioConcluido.future;
              }
              erroAssincronoDisparado = true;
              return Future<void>.error(Exception('Falha assíncrona no transporte Sentry'));
            };

        AppLogger.instance.logError(
          'Falha em background 1',
          error: Exception('Erro 1'),
          stackTrace: StackTrace.fromString('stack 1'),
        );
        AppLogger.instance.logError(
          'Falha em background 2',
          error: Exception('Erro 2'),
          stackTrace: StackTrace.fromString('stack 2'),
        );

        bool finalizado = false;
        final espera = AppLogger.instance
            .aguardarEnviosSentryPendentes()
            .then((_) => finalizado = true);

        await Future<void>.delayed(Duration.zero);
        expect(finalizado, isFalse);

        envioConcluido.complete();
        await espera;

        expect(finalizado, isTrue);
        expect(erroAssincronoDisparado, isTrue);
      },
    );

    test(
      'gerarFingerprintFalhaSync produz chave determinística sem query string e configurarEscopoSentry/logFalhaSyncOuDownload propagam fingerprint ao Sentry',
      () {
        // 1. HttpException com URI contendo query string volátil
        final fp1 = AppLogger.gerarFingerprintFalhaSync(
          servico: 'servico-clima-altimetria',
          error: HttpException(
            'Erro HTTP 404 ao consultar /rest/v1/estado_clima_picos (atual).',
            uri: Uri.parse(
              'https://yzkhiaoqtxvvcyyuwmqg.supabase.co/rest/v1/estado_clima_picos?slot=eq.atual&limit=1',
            ),
          ),
        );
        final fp2 = AppLogger.gerarFingerprintFalhaSync(
          servico: 'servico-clima-altimetria',
          error: HttpException(
            'Erro HTTP 404 ao consultar /rest/v1/estado_clima_picos (copia_seguranca).',
            uri: Uri.parse(
              'https://yzkhiaoqtxvvcyyuwmqg.supabase.co/rest/v1/estado_clima_picos?slot=eq.copia_seguranca&limit=1',
            ),
          ),
        );
        expect(fp1, equals([
          'servico-clima-altimetria',
          'HttpException',
          'yzkhiaoqtxvvcyyuwmqg.supabase.co/rest/v1/estado_clima_picos',
          'http-404',
        ]));
        expect(fp1, equals(fp2));

        // 2. ExcecaoComStatusHttp e URI/status explícitos
        final fpExcecaoTipada = AppLogger.gerarFingerprintFalhaSync(
          servico: 'buscador-indice-etag',
          error: const _ExcecaoHttpTeste(500, 'Erro interno'),
          uri: Uri.parse('https://dinamico.arestaclimb.com/v1/indice.binarypb?t=12345'),
        );
        expect(fpExcecaoTipada, equals([
          'buscador-indice-etag',
          '_ExcecaoHttpTeste',
          'dinamico.arestaclimb.com/v1/indice.binarypb',
          'http-500',
        ]));

        // 3. Sem erro, com status explícito e sem URI
        final fpSemUri = AppLogger.gerarFingerprintFalhaSync(
          servico: 'sync-dinamico',
          statusCode: 304,
        );
        expect(fpSemUri, equals([
          'sync-dinamico',
          'ErroSincronizacao',
          'sem-uri',
          'http-304',
        ]));

        // 4. Sem status HTTP
        final fpFormat = AppLogger.gerarFingerprintFalhaSync(
          servico: 'sync-dinamico',
          error: const FormatException('Protobuf inválido'),
          uri: Uri.parse('https://dinamico.arestaclimb.com/v1/indice.binarypb'),
        );
        expect(fpFormat, equals([
          'sync-dinamico',
          'FormatException',
          'dinamico.arestaclimb.com/v1/indice.binarypb',
          'sem-status',
        ]));

        // 5. configurarEscopoSentry aplica fingerprint quando não vazio e preserva padrão quando vazio/nulo
        final options = SentryOptions(
          dsn: 'https://examplePublicKey@o0.ingest.sentry.io/0',
        );
        final scopeComFp = Scope(options);
        AppLogger.configurarEscopoSentry(
          scopeComFp,
          'Falha HTTP 404',
          fatal: true,
          fingerprint: fp1,
        );
        expect(scopeComFp.fingerprint, equals(fp1));

        final scopeSemFp = Scope(options);
        AppLogger.configurarEscopoSentry(
          scopeSemFp,
          'Falha genérica',
          fatal: false,
          fingerprint: const [],
        );
        expect(scopeSemFp.fingerprint, isEmpty);

        // 6. logFalhaSyncOuDownload / logCrash / logError propagam fingerprint para sentryCaptureOverride e AppLoggerFake
        AppLogger.resetForTesting();
        addTearDown(AppLogger.resetForTesting);
        List<String>? fpCapturado;
        AppLogger.instance.sentryCaptureOverride = (
          exception, {
          stackTrace,
          reason,
          fatal = false,
          contextosExtras,
          fingerprint,
        }) async {
          fpCapturado = fingerprint;
        };

        AppLogger.instance.logFalhaSyncOuDownload(
          'Falha HTTP 404',
          error: const HttpException('Erro HTTP 404'),
          stackTrace: StackTrace.fromString('stack'),
          fingerprint: fp1,
        );
        expect(fpCapturado, equals(fp1));

        final loggerFalso = AppLoggerFake();
        loggerFalso.logFalhaSyncOuDownload(
          'Falha HTTP 404',
          error: const HttpException('Erro HTTP 404'),
          stackTrace: StackTrace.fromString('stack'),
          fingerprint: fp1,
        );
        expect(loggerFalso.recordedErrors.last['fingerprint'], equals(fp1));
      },
    );

    test(
      'logAviso invoca aoRegistrarAviso com proteção anti-reentrância e absorve falhas do callback',
      () {
        AppLogger.resetForTesting();
        addTearDown(AppLogger.resetForTesting);
        AppLogger.instance.debugModeOverride = false;

        final capturados = <Map<String, String>>[];
        AppLogger.instance.aoRegistrarAviso = ({
          required origem,
          required acao,
          required mensagem,
        }) {
          capturados.add({
            'origem': origem,
            'acao': acao,
            'mensagem': mensagem,
          });
          // Tenta provocar reentrância chamando logAviso dentro do próprio observador
          AppLogger.instance.logAviso(
            'Aviso reentrante',
            origem: 'reentrante',
            acao: 'bloqueado',
          );
        };

        AppLogger.instance.logAviso(
          'Aviso inicial',
          origem: 'app_check',
          acao: 'indisponibilidade_transitoria',
        );

        expect(capturados, hasLength(1));
        expect(capturados.single['origem'], 'app_check');
        expect(capturados.single['acao'], 'indisponibilidade_transitoria');
        expect(capturados.single['mensagem'], 'Aviso inicial');

        // Exceção no observador não deve propagar para quem chamou logAviso
        AppLogger.instance.aoRegistrarAviso = ({
          required origem,
          required acao,
          required mensagem,
        }) {
          throw StateError('falha no callback de telemetria');
        };
        expect(
          () => AppLogger.instance.logAviso(
            'Aviso com falha no hook',
            origem: 'teste',
            acao: 'falha_hook',
          ),
          returnsNormally,
        );
      },
    );

    test(
      'guardas de ambiente de testes impedem chamadas nativas ao Crashlytics/Sentry por padrão e liberam apenas com ignorarAmbienteDeTestesOverride = true',
      () {
        AppLogger.resetForTesting();
        final debugPrintOriginal = debugPrint;
        final impressoes = <String>[];
        debugPrint = (String? msg, {int? wrapWidth}) {
          if (msg != null) impressoes.add(msg);
        };
        addTearDown(() {
          debugPrint = debugPrintOriginal;
          AppLogger.resetForTesting();
        });

        expect(AppLogger.firebaseInicializado, isFalse);

        // 1. Padrão em flutter test (ignorarAmbienteDeTestesOverride == null): não tenta invocar Crashlytics nativo
        AppLogger.instance.debugModeOverride = false;
        AppLogger.instance.logInfo('Silencioso em testes');
        AppLogger.instance.logAviso(
          'Aviso em testes',
          origem: 'teste',
          acao: 'isolamento_nativo',
        );
        AppLogger.instance.logError(
          'Erro em testes',
          error: StateError('isolado'),
          stackTrace: StackTrace.empty,
        );
        expect(
          impressoes.where((m) => m.contains('Erro ao enviar')),
          isEmpty,
        );

        // 2. Com ignorarAmbienteDeTestesOverride == false (consulta firebaseInicializado == false): ainda não invoca nativo
        impressoes.clear();
        AppLogger.instance.ignorarAmbienteDeTestesOverride = false;
        AppLogger.instance.logInfo('Sem Firebase inicializado');
        expect(
          impressoes.where((m) => m.contains('Erro ao enviar')),
          isEmpty,
        );

        // 3. Com ignorarAmbienteDeTestesOverride == true: tenta invocar Crashlytics nativo (falhando com captura local)
        impressoes.clear();
        AppLogger.instance.ignorarAmbienteDeTestesOverride = true;
        AppLogger.instance.logInfo('Forçando nativo em teste');
        expect(
          impressoes.any((m) => m.contains('Erro ao enviar log para Crashlytics')),
          isTrue,
        );
      },
    );
  });
}

class _ExcecaoHttpTeste implements Exception, ExcecaoComStatusHttp {
  @override
  final int? codigoStatusHttp;
  final String mensagem;

  const _ExcecaoHttpTeste(this.codigoStatusHttp, this.mensagem);

  @override
  String toString() => mensagem;
}
