// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_secure_storage_platform_interface/flutter_secure_storage_platform_interface.dart';

/// Biblioteca `test-only` de Fake determinístico em memória para [FlutterSecureStoragePlatform].
///
/// Suporta armazenamento completo em memória e injeção determinística de falhas
/// por operação (Keystore/Keychain corrompido ou indisponível) sem stubs ad-hoc inline.
class FlutterSecureStoragePlatformFake extends FlutterSecureStoragePlatform {
  /// Armazenamento em memória das chaves e valores gravados.
  final Map<String, String> dados;

  /// Exceção determinística opcional para [containsKey].
  Object? erroContainsKey;

  /// Exceção determinística opcional para [read].
  Object? erroRead;

  /// Exceção determinística opcional para [readAll].
  Object? erroReadAll;

  /// Exceção determinística opcional para [write].
  Object? erroWrite;

  /// Exceção determinística opcional para [delete].
  Object? erroDelete;

  /// Exceção determinística opcional para [deleteAll].
  Object? erroDeleteAll;

  /// Exceção determinística padrão lançada em qualquer operação quando não há erro específico.
  Object? erroPadrao;

  /// Cria um [FlutterSecureStoragePlatformFake] com estado inicial opcional.
  FlutterSecureStoragePlatformFake({
    Map<String, String> dadosIniciais = const {},
    this.erroContainsKey,
    this.erroRead,
    this.erroReadAll,
    this.erroWrite,
    this.erroDelete,
    this.erroDeleteAll,
    this.erroPadrao,
  }) : dados = Map<String, String>.from(dadosIniciais);

  @override
  Future<bool> containsKey({
    required String key,
    required Map<String, String> options,
  }) async {
    final erro = erroContainsKey ?? erroPadrao;
    if (erro != null) {
      throw erro;
    }
    return dados.containsKey(key);
  }

  @override
  Future<void> delete({
    required String key,
    required Map<String, String> options,
  }) async {
    final erro = erroDelete ?? erroPadrao;
    if (erro != null) {
      throw erro;
    }
    dados.remove(key);
  }

  @override
  Future<void> deleteAll({required Map<String, String> options}) async {
    final erro = erroDeleteAll ?? erroPadrao;
    if (erro != null) {
      throw erro;
    }
    dados.clear();
  }

  @override
  Future<String?> read({
    required String key,
    required Map<String, String> options,
  }) async {
    final erro = erroRead ?? erroPadrao;
    if (erro != null) {
      throw erro;
    }
    return dados[key];
  }

  @override
  Future<Map<String, String>> readAll({
    required Map<String, String> options,
  }) async {
    final erro = erroReadAll ?? erroPadrao;
    if (erro != null) {
      throw erro;
    }
    return Map<String, String>.from(dados);
  }

  @override
  Future<void> write({
    required String key,
    required String value,
    required Map<String, String> options,
  }) async {
    final erro = erroWrite ?? erroPadrao;
    if (erro != null) {
      throw erro;
    }
    dados[key] = value;
  }
}
