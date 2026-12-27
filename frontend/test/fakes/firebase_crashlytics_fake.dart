// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// Registro imutável de um erro capturado por [FirebaseCrashlyticsFake].
class RegistroErroCrashlyticsFake {
  /// Exceção ou objeto de erro entregue ao Crashlytics.
  final dynamic erro;

  /// Pilha de execução associada ao erro.
  final StackTrace? stackTrace;

  /// Motivo contextual informado em [FirebaseCrashlytics.recordError].
  final dynamic motivo;

  /// Indica se o erro foi marcado como fatal.
  final bool fatal;

  /// Cria um registro de erro capturado no Crashlytics Fake.
  const RegistroErroCrashlyticsFake({
    required this.erro,
    this.stackTrace,
    this.motivo,
    this.fatal = false,
  });
}

/// Biblioteca `test-only` de Fake determinístico em memória para [FirebaseCrashlytics].
///
/// Captura estado de coleta, erros fatais/não fatais e mensagens de log sem
/// canais nativos, permitindo simular falhas determinísticas do SDK.
class FirebaseCrashlyticsFake extends Fake implements FirebaseCrashlytics {
  /// Último estado aplicado por [setCrashlyticsCollectionEnabled].
  bool? coletaHabilitada;

  /// Histórico ordenado de erros fatais do Flutter capturados em [recordFlutterFatalError].
  final List<FlutterErrorDetails> errosFlutterFatais = [];

  /// Histórico ordenado de erros capturados via [recordError].
  final List<RegistroErroCrashlyticsFake> errosRegistrados = [];

  /// Histórico ordenado de mensagens registradas via [log].
  final List<String> logsRegistrados = [];

  /// Exceção determinística opcional lançada por [setCrashlyticsCollectionEnabled].
  Object? erroAoConfigurar;

  /// Exceção determinística opcional lançada por [recordError] ou [recordFlutterFatalError].
  Object? erroAoRegistrar;

  /// Última exceção fatal registrada em [recordFlutterFatalError].
  Object? get ultimoErroFatal =>
      errosFlutterFatais.isEmpty ? null : errosFlutterFatais.last.exception;

  /// Última exceção registrada em [recordError].
  Object? get ultimoErroNaoFatal =>
      errosRegistrados.isEmpty ? null : errosRegistrados.last.erro as Object?;

  @override
  Future<void> setCrashlyticsCollectionEnabled(bool enabled) async {
    final erro = erroAoConfigurar;
    if (erro != null) {
      throw erro;
    }
    coletaHabilitada = enabled;
  }

  @override
  Future<void> recordFlutterFatalError(
    FlutterErrorDetails flutterErrorDetails,
  ) async {
    final erro = erroAoRegistrar;
    if (erro != null) {
      throw erro;
    }
    errosFlutterFatais.add(flutterErrorDetails);
  }

  @override
  Future<void> recordError(
    dynamic exception,
    StackTrace? stack, {
    dynamic reason,
    Iterable<Object> information = const [],
    bool? printDetails,
    bool fatal = false,
  }) async {
    final erro = erroAoRegistrar;
    if (erro != null) {
      throw erro;
    }
    errosRegistrados.add(
      RegistroErroCrashlyticsFake(
        erro: exception,
        stackTrace: stack,
        motivo: reason,
        fatal: fatal,
      ),
    );
  }

  @override
  Future<void> log(String message) async {
    logsRegistrados.add(message);
  }
}
