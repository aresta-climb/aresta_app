// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/firebase/validador_app.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../fakes/firebase_app_check_fake.dart';
import '../../fakes/app_logger_fake.dart';

String _criarJwtComExpiracao(DateTime expiraEmUtc) {
  final header = base64Url.encode(utf8.encode('{"alg":"RS256","typ":"JWT"}')).replaceAll('=', '');
  final expSegundos = expiraEmUtc.millisecondsSinceEpoch ~/ 1000;
  final payload = base64Url
      .encode(utf8.encode('{"sub":"app-escalada","exp":$expSegundos}'))
      .replaceAll('=', '');
  return '$header.$payload.assinatura_teste';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FirebaseAppCheckFake fakeFirebaseAppCheck;
  late AppCheckService service;
  late AppLoggerFake mockLogger;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    fakeFirebaseAppCheck = FirebaseAppCheckFake();
    service = AppCheckService.instance;
    service.limparCacheParaTestes();
    service.debugAppCheck = fakeFirebaseAppCheck;
    mockLogger = AppLoggerFake();
    AppLogger.instance = mockLogger;
  });

  tearDown(() {
    service.limparCacheParaTestes();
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
      'obterResultadoToken retorna JWT, mantém cache em memória pelo TTL do JWT e renova após expiração ou forceRefresh',
      () async {
        var agora = DateTime.utc(2026, 12, 30, 3, 0, 0);
        service.relogio = () => agora;
        final jwt1 = _criarJwtComExpiracao(agora.add(const Duration(hours: 1)));
        fakeFirebaseAppCheck.tokenParaRetornar = jwt1;

        final primeiro = await service.obterResultadoToken();
        expect(primeiro.status, StatusTokenAppCheck.obtido);
        expect(primeiro.token, jwt1);
        expect(primeiro.motivo, isNull);
        expect(fakeFirebaseAppCheck.totalChamadasGetToken, 1);

        // 40 minutos depois ainda está antes da margem de 5 min -> reusa cache sem chamar SDK
        agora = agora.add(const Duration(minutes: 40));
        final emCache = await service.obterResultadoToken();
        expect(emCache.status, StatusTokenAppCheck.obtido);
        expect(emCache.token, jwt1);
        expect(fakeFirebaseAppCheck.totalChamadasGetToken, 1);

        // 56 minutos depois entrou na margem de segurança de 5 min -> renova no SDK
        agora = DateTime.utc(2026, 12, 30, 3, 56, 0);
        final jwt2 = _criarJwtComExpiracao(agora.add(const Duration(hours: 1)));
        fakeFirebaseAppCheck.tokenParaRetornar = jwt2;
        final renovadoPorTtl = await service.obterResultadoToken();
        expect(renovadoPorTtl.status, StatusTokenAppCheck.obtido);
        expect(renovadoPorTtl.token, jwt2);
        expect(fakeFirebaseAppCheck.totalChamadasGetToken, 2);

        // forceRefresh ignora cache em memória e repassa true ao SDK
        final jwt3 = _criarJwtComExpiracao(agora.add(const Duration(hours: 2)));
        fakeFirebaseAppCheck.tokenParaRetornar = jwt3;
        final forcado = await service.obterResultadoToken(true);
        expect(forcado.status, StatusTokenAppCheck.obtido);
        expect(forcado.token, jwt3);
        expect(fakeFirebaseAppCheck.ultimoForceRefresh, isTrue);
        expect(fakeFirebaseAppCheck.totalChamadasGetToken, 3);
      },
    );

    test(
      'obterResultadoToken aplica cache padrão em memória para token opaco e não cacheia JWT já expirado',
      () async {
        var agora = DateTime.utc(2026, 12, 30, 3, 0, 0);
        service.relogio = () => agora;
        fakeFirebaseAppCheck.tokenParaRetornar = 'token-opaco-sem-pontos';

        final r1 = await service.obterResultadoToken();
        final r2 = await service.obterResultadoToken();
        expect(r1.token, 'token-opaco-sem-pontos');
        expect(r2.token, 'token-opaco-sem-pontos');
        expect(fakeFirebaseAppCheck.totalChamadasGetToken, 1);

        // JWT com payload inválido cai no fallback de TTL padrão
        service.limparCacheParaTestes();
        service.relogio = () => agora;
        fakeFirebaseAppCheck.tokenParaRetornar = 'a.payload_invalido!.c';
        await service.obterResultadoToken();
        await service.obterResultadoToken();
        expect(fakeFirebaseAppCheck.totalChamadasGetToken, 2);

        // JWT já expirado (ou expirando em < 5 min) é retornado mas não fica preso no cache
        service.limparCacheParaTestes();
        service.relogio = () => agora;
        fakeFirebaseAppCheck.tokenParaRetornar = _criarJwtComExpiracao(
          agora.add(const Duration(minutes: 2)),
        );
        await service.obterResultadoToken();
        await service.obterResultadoToken();
        expect(fakeFirebaseAppCheck.totalChamadasGetToken, 4);
      },
    );

    test(
      'obterResultadoToken aplica single-flight para chamadas concorrentes sem duplicar requisições ao SDK',
      () async {
        final completer = Completer<String?>();
        fakeFirebaseAppCheck.aoObterToken = (_) => completer.future;

        final futuro1 = service.obterResultadoToken();
        final futuro2 = service.obterResultadoToken();
        final futuro3 = service.obterResultadoToken();

        expect(fakeFirebaseAppCheck.totalChamadasGetToken, 1);

        completer.complete('jwt-compartilhado');
        final resultados = await Future.wait([futuro1, futuro2, futuro3]);

        expect(
          resultados.every(
            (r) =>
                r.status == StatusTokenAppCheck.obtido &&
                r.token == 'jwt-compartilhado',
          ),
          isTrue,
        );
        expect(fakeFirebaseAppCheck.totalChamadasGetToken, 1);

        // Single-flight também para chamadas concorrentes com forcarAtualizacao = true
        final completerForcado = Completer<String?>();
        fakeFirebaseAppCheck.aoObterToken = (_) => completerForcado.future;

        final forcado1 = service.obterResultadoToken(true);
        final forcado2 = service.obterResultadoToken(true);
        expect(fakeFirebaseAppCheck.totalChamadasGetToken, 2);

        completerForcado.complete('jwt-forcado-compartilhado');
        final resForcados = await Future.wait([forcado1, forcado2]);
        expect(
          resForcados.every((r) => r.token == 'jwt-forcado-compartilhado'),
          isTrue,
        );
      },
    );

    test(
      'obterResultadoToken aplica timeout explícito, reporta TimeoutException como logError no Sentry e retorna erroInesperado',
      () async {
        final completerNuncaCompleta = Completer<String?>();
        fakeFirebaseAppCheck.aoObterToken = (_) => completerNuncaCompleta.future;
        service.timeoutObtencaoToken = const Duration(milliseconds: 20);

        final resultado = await service.obterResultadoToken();

        expect(resultado.status, StatusTokenAppCheck.erroInesperado);
        expect(resultado.token, isNull);
        expect(resultado.motivo, contains('TimeoutException'));
        expect(mockLogger.recordedErrors, hasLength(1));
        expect(mockLogger.recordedErrors.single['error'], isA<TimeoutException>());
        expect(mockLogger.recordedWarnings, isEmpty);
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
      'obterResultadoToken classifica APENAS ausência/incompatibilidade explícita de GMS ou App Attest como naoAtestado com logAviso curto',
      () async {
        fakeFirebaseAppCheck.erroNoGetToken = PlatformException(
          code: 'PLAY_SERVICES_NOT_FOUND',
          message: 'Google Play Services ausente no LineageOS',
        );

        final resultadoSemGms = await service.obterResultadoToken();

        expect(resultadoSemGms.status, StatusTokenAppCheck.naoAtestado);
        expect(resultadoSemGms.token, isNull);
        expect(resultadoSemGms.motivo, 'dispositivo_sem_suporte');
        expect(mockLogger.recordedWarnings, hasLength(1));
        expect(mockLogger.recordedStructuredWarnings.single['origem'], 'app_check');
        expect(
          mockLogger.recordedStructuredWarnings.single['acao'],
          'dispositivo_sem_suporte',
        );
        expect(
          mockLogger.recordedStructuredWarnings.single['mensagem'],
          startsWith('AppCheck sem suporte: '),
        );
        expect(mockLogger.recordedErrors, isEmpty);
      },
    );

    test(
      'obterResultadoToken classifica APENAS aparelho offline confirmado como falhaRede com logAviso curto',
      () async {
        fakeFirebaseAppCheck.erroNoGetToken = const SocketException(
          'Network is unreachable',
        );

        final resultadoSocket = await service.obterResultadoToken();

        expect(resultadoSocket.status, StatusTokenAppCheck.falhaRede);
        expect(resultadoSocket.token, isNull);
        expect(resultadoSocket.motivo, 'dispositivo_offline');
        expect(mockLogger.recordedWarnings, hasLength(1));
        expect(
          mockLogger.recordedStructuredWarnings.single['mensagem'],
          startsWith('AppCheck offline: '),
        );
        expect(mockLogger.recordedErrors, isEmpty);

        mockLogger.recordedWarnings.clear();
        mockLogger.recordedStructuredWarnings.clear();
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
      'obterResultadoToken NÃO esconde no logAviso falhas reais de App Check (Too many attempts, App attestation failed, backend error, unavailable, 403)',
      () async {
        final falhasQueDevemIrProSentry = <Object>[
          FirebaseException(
            plugin: 'firebase_app_check',
            code: 'unknown',
            message: 'Too many attempts.',
          ),
          FirebaseException(
            plugin: 'firebase_app_check',
            code: 'unknown',
            message:
                'Error returned from API. code: 403 body: {"error":{"message":"App attestation failed."}}',
          ),
          FirebaseException(
            plugin: 'firebase_app_check',
            code: 'unavailable',
            message: 'The client had an error while calling the backend!',
          ),
          Exception('IntegrityServiceException: -12 GOOGLE_SERVER_UNAVAILABLE'),
          Exception('IntegrityServiceException: -9 CANNOT_BIND_TO_SERVICE'),
          FirebaseException(
            plugin: 'firebase_app_check',
            code: 'unknown',
            message: 'HTTP 403 Forbidden: API Play Integrity disabled for project',
          ),
        ];

        for (final erro in falhasQueDevemIrProSentry) {
          mockLogger.recordedErrors.clear();
          mockLogger.recordedWarnings.clear();
          fakeFirebaseAppCheck.erroNoGetToken = erro;

          final resultado = await service.obterResultadoToken();

          expect(
            resultado.status,
            StatusTokenAppCheck.erroInesperado,
            reason: 'Erro "$erro" não pode ser escondido como falhaRede ou naoAtestado',
          );
          expect(resultado.token, isNull);
          expect(
            mockLogger.recordedErrors,
            hasLength(1),
            reason: 'Erro "$erro" deve ser reportado no Sentry via logError',
          );
          expect(
            mockLogger.recordedWarnings,
            isEmpty,
            reason: 'Erro "$erro" não deve ser rebaixado para logAviso',
          );
        }
      },
    );

    test(
      'persiste no SharedPreferences falha de atestação (naoAtestado ou App attestation failed), preserva em offline/timeout e limpa ao voltar a obter token',
      () async {
        // Estado inicial limpo
        expect(await service.consultarUltimaExecucaoFalhou(), isFalse);

        // Falha offline NÃO marca o aparelho como sem atestação
        fakeFirebaseAppCheck.erroNoGetToken = const SocketException(
          'Network is unreachable',
        );
        await service.obterResultadoToken();
        expect(await service.consultarUltimaExecucaoFalhou(), isFalse);
        var prefs = await SharedPreferences.getInstance();
        expect(
          prefs.getBool(AppCheckService.chaveUltimaFalhaAtestacao),
          isNull,
        );

        // Timeout também NÃO marca como desbloqueado/sem suporte
        final completerTravado = Completer<String?>();
        fakeFirebaseAppCheck.erroNoGetToken = null;
        fakeFirebaseAppCheck.aoObterToken = (_) => completerTravado.future;
        service.timeoutObtencaoToken = const Duration(milliseconds: 20);
        await service.obterResultadoToken();
        expect(await service.consultarUltimaExecucaoFalhou(), isFalse);

        // Ausência de Play Services (naoAtestado) persiste true no SharedPreferences
        fakeFirebaseAppCheck.aoObterToken = null;
        fakeFirebaseAppCheck.erroNoGetToken = PlatformException(
          code: 'PLAY_SERVICES_NOT_FOUND',
          message: 'Sem GMS',
        );
        await service.obterResultadoToken();
        expect(service.ultimaExecucaoFalhou, isTrue);
        expect(await service.consultarUltimaExecucaoFalhou(), isTrue);
        prefs = await SharedPreferences.getInstance();
        expect(
          prefs.getBool(AppCheckService.chaveUltimaFalhaAtestacao),
          isTrue,
        );

        // Quando voltar a obter token com sucesso, limpa para false no SharedPreferences
        fakeFirebaseAppCheck.erroNoGetToken = null;
        fakeFirebaseAppCheck.tokenParaRetornar = 'jwt-recuperado';
        await service.obterResultadoToken();
        expect(service.ultimaExecucaoFalhou, isFalse);
        expect(await service.consultarUltimaExecucaoFalhou(), isFalse);
        prefs = await SharedPreferences.getInstance();
        expect(
          prefs.getBool(AppCheckService.chaveUltimaFalhaAtestacao),
          isFalse,
        );

        // App attestation failed (ex.: celular desbloqueado) vai pro Sentry E marca true no SharedPreferences
        service.limparCacheParaTestes();
        mockLogger.recordedErrors.clear();
        fakeFirebaseAppCheck.erroNoGetToken = FirebaseException(
          plugin: 'firebase_app_check',
          code: 'unknown',
          message:
              'Error returned from API. code: 403 body: {"error":{"message":"App attestation failed."}}',
        );
        final resAtestacaoFalhou = await service.obterResultadoToken();
        expect(resAtestacaoFalhou.status, StatusTokenAppCheck.erroInesperado);
        expect(mockLogger.recordedErrors, hasLength(1));
        expect(service.ultimaExecucaoFalhou, isTrue);
        prefs = await SharedPreferences.getInstance();
        expect(
          prefs.getBool(AppCheckService.chaveUltimaFalhaAtestacao),
          isTrue,
        );
      },
    );

    test(
      'preAquecerAtestacaoNaAbertura carrega estado persistido em debug sem chamar SDK e aquece token em release',
      () async {
        SharedPreferences.setMockInitialValues({
          AppCheckService.chaveUltimaFalhaAtestacao: true,
        });
        service.limparCacheParaTestes();

        await service.preAquecerAtestacaoNaAbertura(emModoRelease: false);
        expect(service.ultimaExecucaoFalhou, isTrue);
        expect(fakeFirebaseAppCheck.totalChamadasGetToken, 0);

        // Em release aquece o token e, ao obter sucesso, limpa o bit persistido para false
        fakeFirebaseAppCheck.tokenParaRetornar = 'jwt-pre-aquecido';
        await service.preAquecerAtestacaoNaAbertura(emModoRelease: true);
        expect(fakeFirebaseAppCheck.totalChamadasGetToken, 1);
        expect(service.ultimaExecucaoFalhou, isFalse);
        final prefs = await SharedPreferences.getInstance();
        expect(
          prefs.getBool(AppCheckService.chaveUltimaFalhaAtestacao),
          isFalse,
        );
      },
    );
  });
}
