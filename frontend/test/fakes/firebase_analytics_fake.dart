// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter_test/flutter_test.dart';

/// Biblioteca `test-only` de Fake determinístico em memória para [FirebaseAnalytics].
///
/// Registra eventos, parâmetros e estado de coleta sem depender de rede ou canais
/// nativos, permitindo simular falhas determinísticas em cada operação do SDK.
class FirebaseAnalyticsFake extends Fake implements FirebaseAnalytics {
  /// Histórico ordenado dos nomes de eventos enviados via [logEvent].
  final List<String> eventosRegistrados = [];

  /// Últimos parâmetros registrados indexados por nome de evento.
  final Map<String, Map<String, dynamic>> parametrosPorEvento = {};

  /// Último valor aplicado via [setAnalyticsCollectionEnabled].
  bool? coletaHabilitada;

  /// Identificador de instância retornado por [appInstanceId].
  String? appInstanceIdSimulado = 'fake_app_instance_id';

  /// Exceção determinística opcional lançada por [setAnalyticsCollectionEnabled].
  Object? erroAoConfigurar;

  /// Exceção determinística opcional lançada por [logEvent].
  Object? erroNoLogEvent;

  /// Exceção determinística opcional lançada por [appInstanceId].
  Object? erroNoAppInstanceId;

  /// Cria um [FirebaseAnalyticsFake] determinístico em memória.
  FirebaseAnalyticsFake({
    this.appInstanceIdSimulado = 'fake_app_instance_id',
    this.erroAoConfigurar,
    this.erroNoLogEvent,
    this.erroNoAppInstanceId,
  });

  @override
  Future<void> setAnalyticsCollectionEnabled(bool enabled) async {
    final erro = erroAoConfigurar;
    if (erro != null) {
      throw erro;
    }
    coletaHabilitada = enabled;
  }

  @override
  Future<void> logEvent({
    required String name,
    Map<String, Object?>? parameters,
    AnalyticsCallOptions? callOptions,
    List<AnalyticsEventItem>? items,
  }) async {
    final erro = erroNoLogEvent;
    if (erro != null) {
      throw erro;
    }
    eventosRegistrados.add(name);
    if (parameters != null) {
      parametrosPorEvento[name] = Map<String, dynamic>.from(parameters);
    }
  }

  @override
  Future<String?> get appInstanceId async {
    final erro = erroNoAppInstanceId;
    if (erro != null) {
      throw erro;
    }
    return appInstanceIdSimulado;
  }
}
