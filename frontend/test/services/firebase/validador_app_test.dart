// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/firebase/validador_app.dart';
import '../../fakes/firebase_app_check_fake.dart';
import '../../fakes/app_logger_fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FirebaseAppCheckFake fakeFirebaseAppCheck;
  late AppCheckService service;
  late AppLoggerFake mockLogger;

  setUp(() {
    fakeFirebaseAppCheck = FirebaseAppCheckFake();
    service = AppCheckService.instance;
    service.debugAppCheck = fakeFirebaseAppCheck;
    mockLogger = AppLoggerFake();
    AppLogger.instance = mockLogger;
  });

  tearDown(() {
    service.debugAppCheck = null;
    AppLogger.resetForTesting();
  });

  group('AppCheckService', () {
    test(
      'activate usa DebugProvider fora do modo release e PlayIntegrity/AppAttest em release',
      () async {
        await service.activate(emModoRelease: false);
        expect(
          fakeFirebaseAppCheck.ultimoProviderAndroid,
          isA<AndroidDebugProvider>(),
        );
        expect(
          fakeFirebaseAppCheck.ultimoProviderApple,
          isA<AppleDebugProvider>(),
        );

        await service.activate(emModoRelease: true);
        expect(
          fakeFirebaseAppCheck.ultimoProviderAndroid,
          isA<AndroidPlayIntegrityProvider>(),
        );
        expect(
          fakeFirebaseAppCheck.ultimoProviderApple,
          isA<AppleAppAttestProvider>(),
        );
      },
    );

    test('activate captura erros graciosamente sem lançar exceções', () async {
      fakeFirebaseAppCheck.erroNoActivate = Exception(
        'Falha de ativação simulada',
      );

      await expectLater(service.activate(), completes);
      expect(mockLogger.recordedErrors, hasLength(1));
    });

    test(
      'obterResultadoToken retorna status obtido e o JWT quando disponível',
      () async {
        final resultado = await service.obterResultadoToken();

        expect(resultado.status, StatusTokenAppCheck.obtido);
        expect(resultado.token, 'fake-jwt-app-check-token');
        expect(resultado.motivo, isNull);
        expect(fakeFirebaseAppCheck.ultimoForceRefresh, isFalse);
        expect(mockLogger.recordedWarnings, isEmpty);
        expect(mockLogger.recordedErrors, isEmpty);
      },
    );

    test(
      'obterResultadoToken repassa forcarAtualizacao true ao SDK nativo',
      () async {
        fakeFirebaseAppCheck.tokenParaRetornar = 'refreshed-jwt-token';

        final resultado = await service.obterResultadoToken(true);

        expect(resultado.status, StatusTokenAppCheck.obtido);
        expect(resultado.token, 'refreshed-jwt-token');
        expect(fakeFirebaseAppCheck.ultimoForceRefresh, isTrue);
      },
    );

    test(
      'obterResultadoToken retorna erroInesperado e reporta logError no Sentry quando o SDK devolve token nulo ou vazio',
      () async {
        fakeFirebaseAppCheck.tokenParaRetornar = '';

        final resultado = await service.obterResultadoToken();

        expect(resultado.status, StatusTokenAppCheck.erroInesperado);
        expect(resultado.token, isNull);
        expect(resultado.motivo, 'token_vazio');
        expect(mockLogger.recordedErrors, hasLength(1));
        expect(mockLogger.recordedWarnings, isEmpty);
      },
    );

    test(
      'obterResultadoToken classifica recusa explícita de integridade ou ausência de GMS pela allowlist como naoAtestado com logAviso sem logError',
      () async {
        fakeFirebaseAppCheck.erroNoGetToken = FirebaseException(
          plugin: 'firebase_app_check',
          code: 'unknown',
          message:
              'Error returned from API. code: 403 body: {"error":{"message":"App attestation failed."}}',
        );

        final resultado = await service.obterResultadoToken();

        expect(resultado.status, StatusTokenAppCheck.naoAtestado);
        expect(resultado.token, isNull);
        expect(resultado.motivo, 'dispositivo_nao_atestado');
        expect(mockLogger.recordedWarnings, hasLength(1));
        expect(mockLogger.recordedStructuredWarnings.single['origem'], 'app_check');
        expect(
          mockLogger.recordedStructuredWarnings.single['acao'],
          'dispositivo_nao_atestado',
        );
        expect(mockLogger.recordedErrors, isEmpty);

        mockLogger.recordedWarnings.clear();
        fakeFirebaseAppCheck.erroNoGetToken = PlatformException(
          code: 'PLAY_SERVICES_NOT_FOUND',
          message: 'Google Play Services ausente no LineageOS',
        );

        final resultadoSemGms = await service.obterResultadoToken();

        expect(resultadoSemGms.status, StatusTokenAppCheck.naoAtestado);
        expect(resultadoSemGms.token, isNull);
        expect(mockLogger.recordedWarnings, hasLength(1));
        expect(mockLogger.recordedErrors, isEmpty);
      },
    );

    test(
      'obterResultadoToken classifica falhas de rede, Too many attempts e códigos transitórios da allowlist como falhaRede com logAviso',
      () async {
        fakeFirebaseAppCheck.erroNoGetToken = FirebaseException(
          plugin: 'firebase_app_check',
          code: 'unavailable',
          message: 'Unable to connect to the server.',
        );

        final resultadoOffline = await service.obterResultadoToken();

        expect(resultadoOffline.status, StatusTokenAppCheck.falhaRede);
        expect(resultadoOffline.token, isNull);
        expect(mockLogger.recordedWarnings, hasLength(1));
        expect(mockLogger.recordedErrors, isEmpty);

        mockLogger.recordedWarnings.clear();
        fakeFirebaseAppCheck.erroNoGetToken = Exception(
          'IntegrityServiceException: -12 GOOGLE_SERVER_UNAVAILABLE',
        );

        final resultadoServidorGoogle = await service.obterResultadoToken();

        expect(resultadoServidorGoogle.status, StatusTokenAppCheck.falhaRede);
        expect(resultadoServidorGoogle.token, isNull);
        expect(mockLogger.recordedWarnings, hasLength(1));
        expect(mockLogger.recordedErrors, isEmpty);

        mockLogger.recordedWarnings.clear();
        fakeFirebaseAppCheck.erroNoGetToken = FirebaseException(
          plugin: 'firebase_app_check',
          code: 'unknown',
          message: 'Too many attempts.',
        );

        final resultadoCooldown = await service.obterResultadoToken();

        expect(resultadoCooldown.status, StatusTokenAppCheck.falhaRede);
        expect(resultadoCooldown.token, isNull);
        expect(mockLogger.recordedWarnings, hasLength(1));
        expect(mockLogger.recordedErrors, isEmpty);

        mockLogger.recordedWarnings.clear();
        fakeFirebaseAppCheck.erroNoGetToken = FirebaseException(
          plugin: 'firebase_app_check',
          code: 'unknown',
          message:
              'Unable to resolve host "firebaseappcheck.googleapis.com": No address associated with hostname',
        );

        final resultadoDnsAndroidOffline = await service.obterResultadoToken();

        expect(resultadoDnsAndroidOffline.status, StatusTokenAppCheck.falhaRede);
        expect(resultadoDnsAndroidOffline.token, isNull);
        expect(mockLogger.recordedWarnings, hasLength(1));
        expect(mockLogger.recordedErrors, isEmpty);
      },
    );

    test(
      'obterResultadoToken envia erro inesperado fora da allowlist (incluindo 403 genérico de configuração) para logError no Sentry e retorna erroInesperado',
      () async {
        fakeFirebaseAppCheck.erroNoGetToken = FirebaseException(
          plugin: 'firebase_app_check',
          code: 'unknown',
          message: 'HTTP 403 Forbidden: API Play Integrity disabled for project',
        );

        final resultado = await service.obterResultadoToken();

        expect(resultado.status, StatusTokenAppCheck.erroInesperado);
        expect(resultado.token, isNull);
        expect(resultado.motivo, contains('403 Forbidden'));
        expect(mockLogger.recordedErrors, hasLength(1));
        expect(mockLogger.recordedWarnings, isEmpty);
      },
    );
  });
}
