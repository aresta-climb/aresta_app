// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/firebase/inicializar_firebase.dart';
import 'package:frontend/services/firebase/performance_telemetria.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/services/firebase/validador_app.dart';
import '../../fakes/app_logger_fake.dart';
import '../../fakes/firebase_analytics_fake.dart';
import '../../fakes/firebase_app_check_fake.dart';
import '../../fakes/firebase_crashlytics_fake.dart';
import '../../fakes/firebase_performance_fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    ServicoPerformance.resetarParaTestes();
  });

  test(
    'initFirebase inicializa o Core antes e ativa AppCheck, Crashlytics, Analytics e Performance em paralelo',
    () async {
      bool coreConcluido = false;
      bool appCheckIniciado = false;
      bool crashlyticsIniciado = false;
      bool analyticsIniciado = false;
      bool performanceIniciado = false;
      bool remoteConfigIniciado = false;

      final completerAppCheck = Completer<void>();
      final completerCrashlytics = Completer<void>();
      final completerAnalytics = Completer<void>();
      final completerPerformance = Completer<void>();

      final futureInit = initFirebase(
        inicializadorCore: () async {
          coreConcluido = true;
        },
        ativadorAppCheck: () async {
          expect(
            coreConcluido,
            isTrue,
            reason: 'Core deve concluir antes do AppCheck',
          );
          appCheckIniciado = true;
          await completerAppCheck.future;
        },
        configuradorCrashlytics: () async {
          expect(
            coreConcluido,
            isTrue,
            reason: 'Core deve concluir antes do Crashlytics',
          );
          crashlyticsIniciado = true;
          await completerCrashlytics.future;
        },
        configuradorAnalytics: () async {
          expect(
            coreConcluido,
            isTrue,
            reason: 'Core deve concluir antes do Analytics',
          );
          analyticsIniciado = true;
          await completerAnalytics.future;
        },
        configuradorPerformance: () async {
          expect(
            coreConcluido,
            isTrue,
            reason: 'Core deve concluir antes do Performance',
          );
          performanceIniciado = true;
          await completerPerformance.future;
        },
        inicializadorRemoteConfig: () async {
          remoteConfigIniciado = true;
        },
      );

      // Aguarda microtasks para garantir que o Core rodou e todas as 4 etapas iniciaram concorrentemente
      await Future<void>.delayed(Duration.zero);

      expect(coreConcluido, isTrue);
      expect(
        appCheckIniciado,
        isTrue,
        reason: 'AppCheck deve estar rodando em paralelo',
      );
      expect(
        crashlyticsIniciado,
        isTrue,
        reason: 'Crashlytics deve estar rodando em paralelo',
      );
      expect(
        analyticsIniciado,
        isTrue,
        reason: 'Analytics deve estar rodando em paralelo',
      );
      expect(
        performanceIniciado,
        isTrue,
        reason: 'Performance deve estar rodando em paralelo',
      );
      expect(
        remoteConfigIniciado,
        isFalse,
        reason: 'RemoteConfig só inicia após o Future.wait concluir',
      );

      // Completa todas as 4 futures em paralelo
      completerAppCheck.complete();
      completerCrashlytics.complete();
      completerAnalytics.complete();
      completerPerformance.complete();

      await futureInit;
      expect(remoteConfigIniciado, isTrue);
    },
  );

  test(
    'initFirebase delega a inicialização para os pacotes nativos (deve lançar erro em ambiente sem mock)',
    () async {
      // Como a suite de testes não injeta os Platform Channels reais do iOS/Android para o Firebase,
      // a inicialização do Firebase Core obrigatoriamente tem que falhar.
      // Esse teste comprova que a função `initFirebase` está corretamente chamando
      // a API `Firebase.initializeApp` subjacente.
      expect(() async => await initFirebase(), throwsA(anything));
    },
  );

  test(
    'initFirebaseSegundoPlano inicializa apenas o Core e ativa AppCheck somente quando solicitado, sem tocar em RemoteConfig, Crashlytics, Analytics ou Performance',
    () async {
      final eventos = <String>[];

      // 1. Tarefa sem App Check (ex.: migração pós-atualização): só Core
      await initFirebaseSegundoPlano(
        ativarAppCheck: false,
        inicializadorCore: () async => eventos.add('core'),
        ativadorAppCheck: () async => eventos.add('appCheck'),
      );
      expect(eventos, equals(<String>['core']));

      // 2. Tarefa que exige App Check (ex.: envio de feedback): Core -> AppCheck
      eventos.clear();
      await initFirebaseSegundoPlano(
        ativarAppCheck: true,
        inicializadorCore: () async => eventos.add('core'),
        ativadorAppCheck: () async => eventos.add('appCheck'),
      );
      expect(eventos, equals(<String>['core', 'appCheck']));

      // 3. Sem ativadorAppCheck customizado, delega para AppCheckService.instance.activate()
      final fakeAppCheck = FirebaseAppCheckFake();
      final mockLogger = AppLoggerFake();
      AppCheckService.instance.debugAppCheck = fakeAppCheck;
      AppLogger.instance = mockLogger;
      addTearDown(() {
        AppCheckService.instance.debugAppCheck = null;
        AppLogger.resetForTesting();
      });

      await initFirebaseSegundoPlano(
        ativarAppCheck: true,
        inicializadorCore: () async {},
      );
      expect(fakeAppCheck.ultimoProviderAndroid, isNotNull);

      // 4. Sem inicializadorCore, delega ao Firebase.initializeApp real
      expect(() async => await initFirebaseSegundoPlano(), throwsA(anything));
    },
  );

  test(
    'initCrashlytics configura handlers globais preservando e encadeando manipuladores anteriores (como Sentry)',
    () async {
      final flutterAnteriorOriginal = FlutterError.onError;
      final plataformaAnteriorOriginal = PlatformDispatcher.instance.onError;
      addTearDown(() {
        FlutterError.onError = flutterAnteriorOriginal;
        PlatformDispatcher.instance.onError = plataformaAnteriorOriginal;
      });

      final fakeCrash = FirebaseCrashlyticsFake();
      Object? erroFlutterEncadeado;
      Object? erroPlataformaEncadeado;

      FlutterError.onError = (FlutterErrorDetails details) {
        erroFlutterEncadeado = details.exception;
      };
      PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
        erroPlataformaEncadeado = error;
        return false;
      };

      await initCrashlytics(isDebugMode: true, crashlyticsInstance: fakeCrash);
      expect(fakeCrash.coletaHabilitada, isTrue);

      fakeCrash.coletaHabilitada = false;
      await initCrashlytics(isDebugMode: false, crashlyticsInstance: fakeCrash);
      expect(fakeCrash.coletaHabilitada, isTrue);

      // Dispara FlutterError.onError -> deve acionar Crashlytics E handler anterior
      FlutterError.onError!(
        FlutterErrorDetails(exception: Exception('Erro teste Flutter')),
      );
      expect(
        fakeCrash.ultimoErroFatal.toString(),
        contains('Erro teste Flutter'),
      );
      expect(
        erroFlutterEncadeado.toString(),
        contains('Erro teste Flutter'),
      );

      // Dispara PlatformDispatcher.instance.onError -> deve acionar Crashlytics E handler anterior
      final tratadoEncadeado = PlatformDispatcher.instance.onError!(
        Exception('Erro teste Platform'),
        StackTrace.empty,
      );
      expect(tratadoEncadeado, isFalse);
      expect(
        fakeCrash.ultimoErroNaoFatal.toString(),
        contains('Erro teste Platform'),
      );
      expect(
        erroPlataformaEncadeado.toString(),
        contains('Erro teste Platform'),
      );

      // Quando não há handlers anteriores, ainda registra no Crashlytics e retorna true
      FlutterError.onError = null;
      PlatformDispatcher.instance.onError = null;
      await initCrashlytics(crashlyticsInstance: fakeCrash);

      FlutterError.onError!(
        FlutterErrorDetails(exception: Exception('Erro sem anterior')),
      );
      expect(
        fakeCrash.ultimoErroFatal.toString(),
        contains('Erro sem anterior'),
      );

      final tratadoSemAnterior = PlatformDispatcher.instance.onError!(
        Exception('Erro plataforma sem anterior'),
        StackTrace.empty,
      );
      expect(tratadoSemAnterior, isTrue);
      expect(
        fakeCrash.ultimoErroNaoFatal.toString(),
        contains('Erro plataforma sem anterior'),
      );
    },
  );

  test(
    'initCrashlytics utiliza FirebaseCrashlytics.instance por padrão quando não injetado',
    () async {
      expect(() async => await initCrashlytics(), throwsA(anything));
    },
  );

  test(
    'initPerformance desativa coleta em modo debug e ativa fora do modo debug',
    () async {
      final fakePerf = FirebasePerformanceFake();

      await initPerformance(isDebugMode: true, performanceInstance: fakePerf);
      expect(fakePerf.coletaHabilitada, isFalse);
      expect(ServicoPerformance.instancia.coletaAtiva, isFalse);

      await initPerformance(isDebugMode: false, performanceInstance: fakePerf);
      expect(fakePerf.coletaHabilitada, isTrue);
      expect(ServicoPerformance.instancia.coletaAtiva, isTrue);
    },
  );

  test(
    'initAnalytics e TelemetryService.initialize desativam coleta fora de release (!kReleaseMode) e absorvem falhas do SDK',
    () async {
      TelemetryService.resetForTesting();
      final mockLogger = AppLoggerFake();
      AppLogger.instance = mockLogger;
      final fakeAnalytics = FirebaseAnalyticsFake();

      // Por padrão (em debug/profile, onde !kReleaseMode é true), desativa a coleta analítica
      await initAnalytics(analyticsInstance: fakeAnalytics);
      expect(fakeAnalytics.coletaHabilitada, isFalse);
      expect(
        mockLogger.recordedInfos,
        contains(
          '📊 [Telemetry] Modo debug detectado: coleta do Firebase Analytics desativada.',
        ),
      );

      // Em modo release (isDebugMode: false), não desativa a coleta
      fakeAnalytics.coletaHabilitada = null;
      await initAnalytics(isDebugMode: false, analyticsInstance: fakeAnalytics);
      expect(fakeAnalytics.coletaHabilitada, isNull);

      // Absorve erro caso o SDK nativo falhe ao desativar a coleta
      fakeAnalytics.erroAoConfigurar = Exception('Falha simulada no Analytics');
      await initAnalytics(isDebugMode: true, analyticsInstance: fakeAnalytics);
      expect(mockLogger.recordedErrors, isNotEmpty);
      AppLogger.resetForTesting();
    },
  );
}
