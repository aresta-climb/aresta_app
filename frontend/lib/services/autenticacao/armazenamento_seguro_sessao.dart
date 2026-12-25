// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../firebase/app_logger.dart';

/// Par imutável de credenciais criptografadas da sessão autenticada do escalador.
class TokensSessao {
  /// Token JWT de acesso emitido pelo Supabase Auth.
  final String? accessToken;

  /// Token opaco de renovação emitido pelo GoTrue (`grant_type=refresh_token`).
  final String? refreshToken;

  /// Cria um contêiner imutável de tokens de sessão.
  const TokensSessao({this.accessToken, this.refreshToken});

  /// Indica se pelo menos um token válido está presente no cofre.
  bool get possuiTokens =>
      (accessToken != null && accessToken!.isNotEmpty) ||
      (refreshToken != null && refreshToken!.isNotEmpty);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is TokensSessao &&
            other.accessToken == accessToken &&
            other.refreshToken == refreshToken);
  }

  @override
  int get hashCode => Object.hash(accessToken, refreshToken);
}

/// Fronteira de armazenamento criptografado por hardware (*Android Keystore* / *iOS Keychain*)
/// dedicada exclusivamente aos segredos `access_token` e `refresh_token`.
abstract interface class ArmazenamentoSeguroSessao {
  /// Chave persistida no cofre seguro para o JWT de acesso.
  static const String chaveAccessToken = 'aresta_sessao_access_token_v1';

  /// Chave persistida no cofre seguro para o token de renovação.
  static const String chaveRefreshToken = 'aresta_sessao_refresh_token_v1';

  /// Lê ambos os tokens do cofre seguro, retornando [TokensSessao] vazio quando ausentes.
  Future<TokensSessao> lerTokens();

  /// Persiste ou remove seletivamente [accessToken] e [refreshToken] no cofre seguro.
  Future<void> salvarTokens({String? accessToken, String? refreshToken});

  /// Remove definitivamente ambos os tokens do cofre seguro do dispositivo.
  Future<void> limparTokens();
}

/// Implementação de produção baseada em [FlutterSecureStorage] (AES-GCM no Android Keystore
/// e `first_unlock_this_device` sem migração entre aparelhos no iOS Keychain).
class ArmazenamentoSeguroSessaoKeystore implements ArmazenamentoSeguroSessao {
  final FlutterSecureStorage _cofre;

  /// Cria o adaptador nativo do cofre criptografado.
  const ArmazenamentoSeguroSessaoKeystore({
    FlutterSecureStorage cofre = const FlutterSecureStorage(
      aOptions: AndroidOptions(
        resetOnError: true,
        migrateOnAlgorithmChange: true,
      ),
      iOptions: IOSOptions(
        accessibility: KeychainAccessibility.first_unlock_this_device,
      ),
    ),
  }) : _cofre = cofre;

  static String? _normalizar(String? valor) {
    final aparado = valor?.trim();
    if (aparado == null || aparado.isEmpty) return null;
    return aparado;
  }

  @override
  Future<TokensSessao> lerTokens() async {
    try {
      final access = _normalizar(
        await _cofre.read(key: ArmazenamentoSeguroSessao.chaveAccessToken),
      );
      final refresh = _normalizar(
        await _cofre.read(key: ArmazenamentoSeguroSessao.chaveRefreshToken),
      );
      return TokensSessao(accessToken: access, refreshToken: refresh);
    } on PlatformException catch (erro, stackTrace) {
      AppLogger.instance.logError(
        '[ArmazenamentoSeguroSessao] Falha ao ler tokens do cofre seguro; degradando sessão para deslogada.',
        error: erro,
        stackTrace: stackTrace,
      );
      return const TokensSessao();
    } on MissingPluginException {
      return const TokensSessao();
    }
  }

  @override
  Future<void> salvarTokens({
    String? accessToken,
    String? refreshToken,
  }) async {
    final accessNormalizado = _normalizar(accessToken);
    final refreshNormalizado = _normalizar(refreshToken);
    try {
      if (accessNormalizado != null) {
        await _cofre.write(
          key: ArmazenamentoSeguroSessao.chaveAccessToken,
          value: accessNormalizado,
        );
      } else {
        await _cofre.delete(key: ArmazenamentoSeguroSessao.chaveAccessToken);
      }

      if (refreshNormalizado != null) {
        await _cofre.write(
          key: ArmazenamentoSeguroSessao.chaveRefreshToken,
          value: refreshNormalizado,
        );
      } else {
        await _cofre.delete(key: ArmazenamentoSeguroSessao.chaveRefreshToken);
      }
    } on PlatformException catch (erro, stackTrace) {
      AppLogger.instance.logError(
        '[ArmazenamentoSeguroSessao] Falha ao gravar tokens no cofre seguro.',
        error: erro,
        stackTrace: stackTrace,
      );
    } on MissingPluginException {
      return;
    }
  }

  @override
  Future<void> limparTokens() async {
    try {
      await _cofre.delete(key: ArmazenamentoSeguroSessao.chaveAccessToken);
      await _cofre.delete(key: ArmazenamentoSeguroSessao.chaveRefreshToken);
    } on PlatformException catch (erro, stackTrace) {
      AppLogger.instance.logError(
        '[ArmazenamentoSeguroSessao] Falha ao limpar tokens do cofre seguro.',
        error: erro,
        stackTrace: stackTrace,
      );
    } on MissingPluginException {
      return;
    }
  }
}
