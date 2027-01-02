// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter_test/flutter_test.dart';

/// Biblioteca `test-only` de Fake determinístico em memória para [FirebaseRemoteConfig].
///
/// Mantém valores padrão locais, sobrescritas remotas, configurações de cache aplicadas e
/// ganchos determinísticos de falha em `fetchAndActivate` ou leitura de chaves.
class FirebaseRemoteConfigFake extends Fake implements FirebaseRemoteConfig {
  /// Valores padrão configurados via [setDefaults].
  final Map<String, dynamic> padroesConfigurados = {};

  /// Sobrescritas remotas simuladas (têm precedência sobre [padroesConfigurados]).
  final Map<String, Object> valoresRemotos = {};

  /// Última configuração de cache e timeout aplicada via [setConfigSettings].
  RemoteConfigSettings? configuracoesAplicadas;

  /// Quantidade de chamadas realizadas a [fetchAndActivate].
  int chamadasFetchAndActivate = 0;

  /// Valor booleano retornado por [fetchAndActivate] quando [aoBuscarEAtivar] é nulo.
  bool resultadoFetchAndActivate = true;

  /// Gancho opcional para customizar ou lançar erros determinísticos em [fetchAndActivate].
  Future<bool> Function()? aoBuscarEAtivar;

  /// Exceção opcional lançada nos métodos de leitura (`getBool`, `getInt`, `getDouble`, `getString`).
  Object? erroNasLeituras;

  @override
  Future<void> setDefaults(Map<String, dynamic> defaultParameters) async {
    padroesConfigurados
      ..clear()
      ..addAll(defaultParameters);
  }

  @override
  Future<void> setConfigSettings(
    RemoteConfigSettings remoteConfigSettings,
  ) async {
    configuracoesAplicadas = remoteConfigSettings;
  }

  @override
  Future<bool> fetchAndActivate() async {
    chamadasFetchAndActivate++;
    final callback = aoBuscarEAtivar;
    if (callback != null) {
      return callback();
    }
    return resultadoFetchAndActivate;
  }

  Object? _obterBruto(String chave) {
    final erro = erroNasLeituras;
    if (erro != null) {
      throw erro;
    }
    if (valoresRemotos.containsKey(chave)) {
      return valoresRemotos[chave];
    }
    return padroesConfigurados[chave];
  }

  @override
  bool getBool(String key) {
    final valor = _obterBruto(key);
    return valor is bool ? valor : false;
  }

  @override
  int getInt(String key) {
    final valor = _obterBruto(key);
    return valor is num ? valor.toInt() : 0;
  }

  @override
  double getDouble(String key) {
    final valor = _obterBruto(key);
    return valor is num ? valor.toDouble() : 0.0;
  }

  @override
  String getString(String key) {
    final valor = _obterBruto(key);
    return valor is String ? valor : '';
  }

  @override
  RemoteConfigValue getValue(String key) {
    final erro = erroNasLeituras;
    if (erro != null) {
      throw erro;
    }
    if (valoresRemotos.containsKey(key)) {
      return RemoteConfigValue(
        utf8.encode('${valoresRemotos[key]}'),
        ValueSource.valueRemote,
      );
    }
    if (padroesConfigurados.containsKey(key)) {
      return RemoteConfigValue(
        utf8.encode('${padroesConfigurados[key]}'),
        ValueSource.valueDefault,
      );
    }
    return RemoteConfigValue(null, ValueSource.valueStatic);
  }
}
