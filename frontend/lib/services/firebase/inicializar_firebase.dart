// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_performance/firebase_performance.dart';
import '../../firebase_options.dart';
import 'validador_app.dart';
import 'remote_config.dart';
import 'telemetria.dart';
import 'performance_telemetria.dart';

Future<void> _garantirFirebaseCoreInicializado(
  Future<void> Function()? inicializadorCore,
) async {
  if (inicializadorCore != null) {
    await inicializadorCore();
  } else if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  }
}

/// Inicializa os serviços do Firebase e os configura globalmente.
/// Esta função encapsula todo o contato direto com a API core do Firebase.
Future<void> initFirebase({
  Future<void> Function()? inicializadorCore,
  Future<void> Function()? ativadorAppCheck,
  Future<void> Function()? configuradorCrashlytics,
  Future<void> Function()? configuradorAnalytics,
  Future<void> Function()? configuradorPerformance,
  Future<void> Function()? inicializadorRemoteConfig,
}) async {
  // Inicialização básica do Core primeiro (seguro para isolates secundários)
  await _garantirFirebaseCoreInicializado(inicializadorCore);

  // Ativação paralela das configurações e integrações locais independentes
  await Future.wait([
    (ativadorAppCheck ?? AppCheckService.instance.activate)(),
    (configuradorCrashlytics ?? initCrashlytics)(),
    (configuradorAnalytics ?? initAnalytics)(),
    (configuradorPerformance ?? initPerformance)(),
  ]);

  // Dispara o carregamento de configurações remotas sem bloquear a inicialização principal
  (inicializadorRemoteConfig ?? RemoteConfigService.instance.initialize)();
}

/// Inicializa apenas o mínimo necessário do Firebase para isolates de curta duração
/// do WorkManager, evitando reconfigurar handlers globais de Crashlytics, disparar
/// Remote Config ou inicializar Analytics/Performance em segundo plano.
///
/// Quando [ativarAppCheck] é `true` (ex.: `send_feedback_task`), ativa o provedor do
/// App Check caso o processo tenha sido acordado em frio pelo SO; em tarefas que não
/// consomem tokens do App Check (ex.: migração pós-atualização), evita sobrescrever
/// o provedor nativo compartilhado no processo.
Future<void> initFirebaseSegundoPlano({
  bool ativarAppCheck = false,
  Future<void> Function()? inicializadorCore,
  Future<void> Function()? ativadorAppCheck,
}) async {
  await _garantirFirebaseCoreInicializado(inicializadorCore);
  if (ativarAppCheck) {
    await (ativadorAppCheck ?? AppCheckService.instance.activate)();
  }
}

/// Inicializa e configura o Crashlytics. Extraído para permitir injeção de dependências nos testes.
Future<void> initCrashlytics({
  bool? isDebugMode,
  FirebaseCrashlytics? crashlyticsInstance,
}) async {
  final crashlytics = crashlyticsInstance ?? FirebaseCrashlytics.instance;

  // Crashlytics global handlers - mantido sempre ativo tanto em desenvolvimento quanto em produção,
  // preservando e encadeando eventuais manipuladores já registrados antes (como os do Sentry).
  await crashlytics.setCrashlyticsCollectionEnabled(true);
  final manipuladorFlutterAnterior = FlutterError.onError;
  FlutterError.onError = (FlutterErrorDetails details) {
    crashlytics.recordFlutterFatalError(details);
    manipuladorFlutterAnterior?.call(details);
  };

  final manipuladorPlataformaAnterior = PlatformDispatcher.instance.onError;
  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    crashlytics.recordError(error, stack, fatal: true);
    if (manipuladorPlataformaAnterior != null) {
      return manipuladorPlataformaAnterior(error, stack);
    }
    return true;
  };
}

/// Inicializa e configura o Analytics. Extraído para permitir injeção de dependências nos testes.
Future<void> initAnalytics({
  bool? isDebugMode,
  FirebaseAnalytics? analyticsInstance,
}) async {
  await TelemetryService.instance.initialize(
    isDebugMode: isDebugMode,
    analyticsInstance: analyticsInstance,
  );
}

/// Inicializa e configura o Firebase Performance (desativando a coleta em modo debug).
Future<void> initPerformance({
  bool? isDebugMode,
  FirebasePerformance? performanceInstance,
}) async {
  await ServicoPerformance.instancia.inicializar(
    emModoDebug: isDebugMode,
    performanceInstance: performanceInstance,
  );
}
