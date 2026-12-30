// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

// ignore_for_file: deprecated_member_use

import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter_test/flutter_test.dart';

/// Biblioteca `test-only` de Fake determinístico em memória para a fronteira nativa
/// do `FirebaseAppCheck`, permitindo simular emissão de tokens, falhas transitórias
/// de transporte e recusas permanentes de atestação sem uso de mocks dinâmicos.
class FirebaseAppCheckFake extends Fake implements FirebaseAppCheck {
  /// Último provedor Android recebido em [activate].
  AndroidAppCheckProvider? ultimoProviderAndroid;

  /// Último provedor Apple recebido em [activate].
  AppleAppCheckProvider? ultimoProviderApple;

  /// Último valor de `forceRefresh` recebido em [getToken].
  bool? ultimoForceRefresh;

  /// Quantidade total de chamadas realizadas a [getToken].
  int totalChamadasGetToken = 0;

  /// Token retornado quando [erroNoGetToken] é nulo.
  String? tokenParaRetornar;

  /// Exceção determinística lançada ao invocar [activate], quando configurada.
  Object? erroNoActivate;

  /// Exceção determinística lançada ao invocar [getToken], quando configurada.
  Object? erroNoGetToken;

  /// Callback opcional para controlar assincronamente [getToken] em testes (ex.: `Completer`).
  Future<String?> Function(bool? forceRefresh)? aoObterToken;

  /// Cria uma instância determinística de [FirebaseAppCheckFake].
  FirebaseAppCheckFake({
    this.tokenParaRetornar = 'fake-jwt-app-check-token',
    this.erroNoActivate,
    this.erroNoGetToken,
    this.aoObterToken,
  });

  @override
  Future<void> activate({
    ReCaptchaV3Provider? webProvider,
    AndroidProvider? androidProvider,
    AppleProvider? appleProvider,
    AndroidAppCheckProvider? providerAndroid,
    AppleAppCheckProvider? providerApple,
    dynamic providerWeb,
    dynamic providerWindows,
  }) async {
    final erro = erroNoActivate;
    if (erro != null) {
      throw erro;
    }
    ultimoProviderAndroid = providerAndroid;
    ultimoProviderApple = providerApple;
  }

  @override
  Future<String?> getToken([bool? forceRefresh]) async {
    totalChamadasGetToken++;
    ultimoForceRefresh = forceRefresh;
    final callback = aoObterToken;
    if (callback != null) {
      return callback(forceRefresh);
    }
    final erro = erroNoGetToken;
    if (erro != null) {
      throw erro;
    }
    return tokenParaRetornar;
  }
}
