// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:firebase_performance/firebase_performance.dart';
import 'package:flutter_test/flutter_test.dart';

/// Biblioteca `test-only` de Fake determinístico em memória para [Trace] do Firebase Performance.
class TraceFake implements Trace {
  /// Nome identificador da trace criada.
  final String nome;

  /// Indica se [start] já foi invocado.
  bool iniciada = false;

  /// Indica se [stop] já foi invocado.
  bool finalizada = false;

  /// Atributos chave-valor registrados nesta trace.
  final Map<String, String> atributos = {};

  /// Métricas inteiras registradas nesta trace.
  final Map<String, int> metricas = {};

  /// Cria uma [TraceFake] com o [nome] informado.
  TraceFake(this.nome);

  @override
  Future<void> start() async {
    iniciada = true;
  }

  @override
  Future<void> stop() async {
    finalizada = true;
  }

  @override
  void putAttribute(String name, String value) {
    atributos[name] = value;
  }

  @override
  String? getAttribute(String name) => atributos[name];

  @override
  Map<String, String> getAttributes() => Map.unmodifiable(atributos);

  @override
  void removeAttribute(String name) {
    atributos.remove(name);
  }

  @override
  void setMetric(String name, int value) {
    metricas[name] = value;
  }

  @override
  int getMetric(String name) => metricas[name] ?? 0;

  @override
  void incrementMetric(String name, int value) {
    metricas[name] = (metricas[name] ?? 0) + value;
  }
}

/// Biblioteca `test-only` de Fake determinístico em memória para [FirebasePerformance].
class FirebasePerformanceFake extends Fake implements FirebasePerformance {
  /// Último estado aplicado via [setPerformanceCollectionEnabled].
  bool? coletaHabilitada;

  /// Histórico ordenado de traces criadas via [newTrace].
  final List<TraceFake> tracesCriadas = [];

  /// Exceção determinística opcional lançada por [setPerformanceCollectionEnabled].
  Object? erroAoConfigurar;

  /// Exceção determinística opcional lançada por [newTrace].
  Object? erroNaTrace;

  @override
  Future<void> setPerformanceCollectionEnabled(bool enabled) async {
    final erro = erroAoConfigurar;
    if (erro != null) {
      throw erro;
    }
    coletaHabilitada = enabled;
  }

  @override
  Future<bool> isPerformanceCollectionEnabled() async =>
      coletaHabilitada ?? false;

  @override
  Trace newTrace(String name) {
    final erro = erroNaTrace;
    if (erro != null) {
      throw erro;
    }
    final trace = TraceFake(name);
    tracesCriadas.add(trace);
    return trace;
  }
}
