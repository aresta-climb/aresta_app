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
      'obterResultadoToken aplica timeout explícito, anexa diagnóstico IPv4/IPv6+nativo no Sentry e retorna erroInesperado',
      () async {
        final completerNuncaCompleta = Completer<String?>();
        fakeFirebaseAppCheck.aoObterToken = (_) => completerNuncaCompleta.future;
        service.timeoutObtencaoToken = const Duration(milliseconds: 20);
        service.coletorDiagnosticoTimeout = () async => <String, dynamic>{
          'host': 'firebaseappcheck.googleapis.com',
          'tcp_ipv4_ok': true,
          'tcp_ipv6_ok': false,
        };

        final resultado = await service.obterResultadoToken();

        expect(resultado.status, StatusTokenAppCheck.erroInesperado);
        expect(resultado.token, isNull);
        expect(resultado.motivo, contains('TimeoutException'));
        expect(mockLogger.recordedErrors, hasLength(1));
        expect(mockLogger.recordedErrors.single['error'], isA<TimeoutException>());
        expect(
          mockLogger.recordedErrors.single['contextosExtras'],
          equals(<String, Map<String, dynamic>>{
            'diagnostico_timeout_app_check': <String, dynamic>{
              'host': 'firebaseappcheck.googleapis.com',
              'tcp_ipv4_ok': true,
              'tcp_ipv6_ok': false,
            },
          }),
        );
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
      'obterResultadoToken classifica APENAS ausência/incompatibilidade explícita de GMS, Play Integrity API (-1) ou App Attest como naoAtestado com logAviso curto',
      () async {
        final errosSemSuporte = <Object>[
          PlatformException(
            code: 'PLAY_SERVICES_NOT_FOUND',
            message: 'Google Play Services ausente no LineageOS',
          ),
          FirebaseException(
            plugin: 'firebase_app_check',
            code: 'unknown',
            message:
                '-1: Integrity API error (-1): Integrity API is not available.',
          ),
          PlatformException(
            code: 'API_NOT_AVAILABLE',
            message: 'Play Integrity API indisponível no aparelho de teste',
          ),
        ];

        for (final erro in errosSemSuporte) {
          mockLogger.recordedWarnings.clear();
          mockLogger.recordedStructuredWarnings.clear();
          mockLogger.recordedErrors.clear();
          fakeFirebaseAppCheck.erroNoGetToken = erro;

          final resultadoSemGms = await service.obterResultadoToken();

          expect(
            resultadoSemGms.status,
            StatusTokenAppCheck.naoAtestado,
            reason: 'Erro "$erro" deve ser classificado como naoAtestado',
          );
          expect(resultadoSemGms.token, isNull);
          expect(resultadoSemGms.motivo, 'dispositivo_sem_suporte');
          expect(mockLogger.recordedWarnings, hasLength(1));
          expect(
            mockLogger.recordedStructuredWarnings.single['origem'],
            'app_check',
          );
          expect(
            mockLogger.recordedStructuredWarnings.single['acao'],
            'dispositivo_sem_suporte',
          );
          expect(
            mockLogger.recordedStructuredWarnings.single['mensagem'],
            startsWith('AppCheck sem suporte: '),
          );
          expect(mockLogger.recordedErrors, isEmpty);
        }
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
      'obterResultadoToken classifica recusa explícita de atestação (App attestation failed, attestation_failed, app_not_installed) como naoAtestado com logAviso no GA4 sem chamar logError',
      () async {
        final recusasAtestacao = <Object>[
          FirebaseException(
            plugin: 'firebase_app_check',
            code: 'unknown',
            message:
                'Error returned from API. code: 403 body: {"error":{"message":"App attestation failed."}}',
          ),
          PlatformException(
            code: 'ATTESTATION_FAILED',
            message: 'Falha de integridade attestation_failed no aparelho',
          ),
          PlatformException(
            code: 'APP_NOT_INSTALLED',
            message: 'Aplicativo instalado fora da Google Play (app_not_installed)',
          ),
        ];

        for (final erro in recusasAtestacao) {
          SharedPreferences.setMockInitialValues({});
          service.limparCacheParaTestes();
          mockLogger.recordedWarnings.clear();
          mockLogger.recordedStructuredWarnings.clear();
          mockLogger.recordedErrors.clear();
          fakeFirebaseAppCheck.erroNoGetToken = erro;

          final resultado = await service.obterResultadoToken();

          expect(
            resultado.status,
            StatusTokenAppCheck.naoAtestado,
            reason: 'Erro "$erro" deve ser classificado como naoAtestado',
          );
          expect(resultado.token, isNull);
          expect(resultado.motivo, 'atestacao_recusada');
          expect(service.ultimaExecucaoFalhou, isTrue);
          final prefs = await SharedPreferences.getInstance();
          expect(
            prefs.getBool(AppCheckService.chaveUltimaFalhaAtestacao),
            isTrue,
          );
          expect(mockLogger.recordedWarnings, hasLength(1));
          expect(
            mockLogger.recordedStructuredWarnings.single['origem'],
            'app_check',
          );
          expect(
            mockLogger.recordedStructuredWarnings.single['acao'],
            'atestacao_recusada',
          );
          expect(
            mockLogger.recordedStructuredWarnings.single['mensagem'],
            startsWith('AppCheck atestação recusada: '),
          );
          expect(mockLogger.recordedErrors, isEmpty);
        }
      },
    );

    test(
      'obterResultadoToken NÃO esconde no logAviso falhas reais de serviço/configuração do App Check (Permission denied, Too many attempts, backend error, 5xx, unavailable, 403)',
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
                'Error returned from API. code: 403 body: {"error":{"message":"Permission denied on the service."}}',
          ),
          FirebaseException(
            plugin: 'firebase_app_check',
            code: 'unavailable',
            message: 'The client had an error while calling the backend!',
          ),
          FirebaseException(
            plugin: 'firebase_app_check',
            code: 'internal',
            message: 'Error returned from API. code: 500 body: Internal error',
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
            mockLogger.recordedErrors.single['contextosExtras'],
            isNull,
            reason:
                'Sonda de diagnóstico de timeout não deve ser acionada para erros não-timeout',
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
        service.coletorDiagnosticoTimeout = () async => const <String, dynamic>{
          'tcp_ipv4_ok': true,
        };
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

        // App attestation failed (ex.: celular desbloqueado/custom ROM) gera logAviso no GA4 E marca true no SharedPreferences
        service.limparCacheParaTestes();
        mockLogger.recordedErrors.clear();
        mockLogger.recordedWarnings.clear();
        mockLogger.recordedStructuredWarnings.clear();
        fakeFirebaseAppCheck.erroNoGetToken = FirebaseException(
          plugin: 'firebase_app_check',
          code: 'unknown',
          message:
              'Error returned from API. code: 403 body: {"error":{"message":"App attestation failed."}}',
        );
        final resAtestacaoFalhou = await service.obterResultadoToken();
        expect(resAtestacaoFalhou.status, StatusTokenAppCheck.naoAtestado);
        expect(resAtestacaoFalhou.motivo, 'atestacao_recusada');
        expect(mockLogger.recordedErrors, isEmpty);
        expect(mockLogger.recordedWarnings, hasLength(1));
        expect(service.ultimaExecucaoFalhou, isTrue);
        prefs = await SharedPreferences.getInstance();
        expect(
          prefs.getBool(AppCheckService.chaveUltimaFalhaAtestacao),
          isTrue,
        );
      },
    );

    test(
      'preAquecerAtestacaoNaAbertura carrega estado persistido em debug ou robô de loja sem chamar SDK e aquece token em release real',
      () async {
        SharedPreferences.setMockInitialValues({
          AppCheckService.chaveUltimaFalhaAtestacao: true,
        });
        service.limparCacheParaTestes();

        await service.preAquecerAtestacaoNaAbertura(emModoRelease: false);
        expect(service.ultimaExecucaoFalhou, isTrue);
        expect(fakeFirebaseAppCheck.totalChamadasGetToken, 0);

        // Em ambiente de robô de loja (Firebase Test Lab / Smoke CI), também não chama Play Integrity
        service.limparCacheParaTestes();
        await service.preAquecerAtestacaoNaAbertura(
          emModoRelease: true,
          emRoboLoja: true,
        );
        expect(service.ultimaExecucaoFalhou, isTrue);
        expect(fakeFirebaseAppCheck.totalChamadasGetToken, 0);

        // Em release real aquece o token e, ao obter sucesso, limpa o bit persistido para false
        fakeFirebaseAppCheck.tokenParaRetornar = 'jwt-pre-aquecido';
        await service.preAquecerAtestacaoNaAbertura(
          emModoRelease: true,
          emRoboLoja: false,
        );
        expect(fakeFirebaseAppCheck.totalChamadasGetToken, 1);
        expect(service.ultimaExecucaoFalhou, isFalse);
        final prefs = await SharedPreferences.getInstance();
        expect(
          prefs.getBool(AppCheckService.chaveUltimaFalhaAtestacao),
          isFalse,
        );
      },
    );

    test(
      'coletarDiagnosticoTimeout mede conectividade IPv4/IPv6 local, captura falhas de DNS/socket e consulta canal nativo Android',
      () async {
        const canal = MethodChannel('app.escalada.croquis/ciclo_vida');
        final servidorLocal = await ServerSocket.bind(
          InternetAddress.loopbackIPv4,
          0,
        );
        addTearDown(() async {
          await servidorLocal.close();
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(canal, null);
        });

        // 1. Caminho padrão (InternetAddress.lookup + Socket.connect reais em 127.0.0.1) + canal nativo com sucesso
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(canal, (call) async {
          if (call.method == 'diagnosticarAmbienteAppCheck') {
            return <String, Object>{
              'gmsStatusCodigo': 0,
              'playStoreVersao': 840100,
              'gmsVersao': 250200,
              'playStoreHabilitada': true,
              'gmsHabilitado': true,
            };
          }
          return null;
        });

        final diagPadrao = await AppCheckService.coletarDiagnosticoTimeout(
          host: '127.0.0.1',
          porta: servidorLocal.port,
          timeoutSonda: const Duration(seconds: 2),
        );
        expect(diagPadrao['host'], '127.0.0.1');
        expect(diagPadrao['dns_qtd_ipv4'], 1);
        expect(diagPadrao['dns_qtd_ipv6'], 0);
        expect(diagPadrao['tcp_ipv4_ok'], isTrue);
        expect(diagPadrao['tcp_ipv4_ms'], isA<int>());
        expect(diagPadrao.containsKey('tcp_ipv6_ok'), isFalse);
        expect(
          diagPadrao['ambiente_nativo'],
          equals(<String, Object>{
            'gmsStatusCodigo': 0,
            'playStoreVersao': 840100,
            'gmsVersao': 250200,
            'playStoreHabilitada': true,
            'gmsHabilitado': true,
          }),
        );

        // 2. Cenário dual-stack com buraco negro de IPv6 (IPv4 ok, IPv6 falha com SocketException) + canal retornando null
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(canal, (call) async => null);

        final diagDualStack = await AppCheckService.coletarDiagnosticoTimeout(
          host: 'firebaseappcheck.googleapis.com',
          porta: servidorLocal.port,
          timeoutSonda: const Duration(seconds: 2),
          lookupOverride: (_) async => <InternetAddress>[
            InternetAddress.loopbackIPv4,
            InternetAddress.loopbackIPv6,
          ],
          conectarSocketOverride: (host, port, {timeout}) async {
            final addr = host as InternetAddress;
            if (addr.type == InternetAddressType.IPv6) {
              throw const SocketException('IPv6 blackhole simulado');
            }
            return Socket.connect(addr, port, timeout: timeout);
          },
        );
        expect(diagDualStack['dns_qtd_ipv4'], 1);
        expect(diagDualStack['dns_qtd_ipv6'], 1);
        expect(diagDualStack['tcp_ipv4_ok'], isTrue);
        expect(diagDualStack['tcp_ipv6_ok'], isFalse);
        expect(diagDualStack['tcp_ipv6_erro'], 'SocketException');
        expect(diagDualStack.containsKey('ambiente_nativo'), isFalse);

        // 3. Falha de DNS + MissingPluginException no canal nativo
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(canal, null);

        final diagDnsErro = await AppCheckService.coletarDiagnosticoTimeout(
          lookupOverride: (_) async =>
              throw const SocketException('Failed host lookup'),
        );
        expect(diagDnsErro['dns_erro'], 'SocketException');
        expect(diagDnsErro.containsKey('ambiente_nativo'), isFalse);

        // 4. PlatformException no canal nativo
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(canal, (call) async {
          throw PlatformException(code: 'ERRO_GMS');
        });
        final diagPlataformaErro =
            await AppCheckService.coletarDiagnosticoTimeout(
          lookupOverride: (_) async => const <InternetAddress>[],
        );
        expect(
          diagPlataformaErro['ambiente_nativo'],
          equals(<String, dynamic>{'erro_nativo': 'ERRO_GMS'}),
        );

        // 5. Timeout no canal nativo
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(canal, (call) => Completer<Object?>().future);
        final diagCanalTimeout = await AppCheckService.coletarDiagnosticoTimeout(
          timeoutSonda: const Duration(milliseconds: 20),
          lookupOverride: (_) async => const <InternetAddress>[],
        );
        expect(
          diagCanalTimeout['ambiente_nativo'],
          equals(<String, dynamic>{'erro_nativo': 'timeout'}),
        );
      },
    );
  });
}
