// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/services.dart';

/// Credencial OIDC in-app emitida pelo canal nativo de autenticação do sistema operacional (Android/iOS).
class CredencialNativaOAuth {
  /// Token JWT (`id_token`) assinado pelo provedor nativo (`CredentialManager` Google, OAuth PKCE iOS ou Apple ID).
  final String? idToken;

  /// Nonce em texto plano utilizado na solicitação nativa para verificação criptográfica no GoTrue.
  final String? nonce;

  /// Endereço de e-mail retornado pelo seletor nativo, quando disponível.
  final String? email;

  /// Nome de exibição retornado pelo seletor nativo, quando disponível.
  final String? nomeExibicao;

  /// URL da foto de perfil retornada pelo seletor nativo, quando disponível.
  final String? fotoUrl;

  /// Código estruturado de erro retornado pelo sistema operacional quando a chamada nativa falha.
  final String? codigoErroNativo;

  /// Diagnóstico técnico consolidado retornado pelo sistema operacional quando a chamada nativa falha sem cancelamento.
  final String? erroNativo;

  /// Indica se a falha decorre da ausência de conta Google cadastrada no sistema operacional Android (`NoCredentialException`).
  final bool semCredencialDispositivo;

  /// Indica se o escalador fechou ou cancelou voluntariamente o modal nativo.
  final bool cancelado;

  /// Cria uma instância imutável de [CredencialNativaOAuth].
  const CredencialNativaOAuth({
    this.idToken,
    this.nonce,
    this.email,
    this.nomeExibicao,
    this.fotoUrl,
    this.codigoErroNativo,
    this.erroNativo,
    this.semCredencialDispositivo = false,
    this.cancelado = false,
  });

  /// Indica se a credencial contém um `id_token` não vazio pronto para validação no Supabase.
  bool get possuiIdToken => idToken != null && idToken!.trim().isNotEmpty;
}

/// Contrato para acionamento dos modais in-app de autenticação (`CredentialManager`, `ASWebAuthenticationSession` e Apple Face ID).
abstract class AutenticadorNativo {
  /// Abre o seletor in-app do Google (`CredentialManager` no Android ou `ASWebAuthenticationSession` direto em `accounts.google.com` no iOS)
  /// vinculando o hash SHA-256 de [rawNonce] ao `id_token` emitido.
  ///
  /// Retorna `null` apenas caso o canal nativo não esteja disponível na plataforma atual.
  Future<CredencialNativaOAuth?> solicitarCredencialGoogle({
    required String rawNonce,
    required String webClientId,
    required String iosClientId,
  });

  /// Abre o modal nativo do Sign in with Apple (Face ID / Touch ID) vinculando o hash SHA-256 de [rawNonce].
  ///
  /// Retorna `null` apenas caso o canal nativo não esteja disponível na plataforma atual.
  Future<CredencialNativaOAuth?> solicitarCredencialApple({
    required String rawNonce,
  });
}

/// Implementação de [AutenticadorNativo] integrada ao `MethodChannel` nativo do Android e iOS.
class AutenticadorNativoCanal implements AutenticadorNativo {
  /// Nome do canal de plataforma registrado em `MainActivity.kt` e `AppDelegate.swift`.
  static const String nomeCanal = 'app.escalada.croquis/autenticacao_nativa';

  /// Client ID Web OAuth 2.0 padrão do projeto Aresta Climb (`737982062809`) para emissão de `id_token` no Android.
  static const String idClienteWebGooglePadrao = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
    defaultValue:
        '737982062809-8tsnq2eb3a8c30rsiolfrl75f1u6h8tr.apps.googleusercontent.com',
  );

  /// Client ID iOS OAuth 2.0 padrão do projeto Aresta Climb (`737982062809`) para fluxo OAuth nativo no iOS.
  static const String idClienteIosGooglePadrao = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
    defaultValue:
        '737982062809-ctpcrb4vrv67es39kaqi83sfgp8mk11k.apps.googleusercontent.com',
  );

  static const MethodChannel _canal = MethodChannel(nomeCanal);

  static AutenticadorNativo? _instanciaCompartilhada;

  /// Instância compartilhada padrão do autenticador nativo.
  static AutenticadorNativo get instancia =>
      _instanciaCompartilhada ??= AutenticadorNativoCanal();

  /// Permite substituir a instância compartilhada em testes.
  static set instancia(AutenticadorNativo valor) {
    _instanciaCompartilhada = valor;
  }

  /// Redefine a instância compartilhada para o estado inicial em testes.
  static void redefinirParaTestes() {
    _instanciaCompartilhada = null;
  }

  /// Cria uma instância de [AutenticadorNativoCanal].
  AutenticadorNativoCanal();

  @override
  Future<CredencialNativaOAuth?> solicitarCredencialGoogle({
    required String rawNonce,
    required String webClientId,
    required String iosClientId,
  }) async {
    try {
      final resposta = await _canal.invokeMapMethod<String, dynamic>(
        'solicitarIdTokenGoogle',
        <String, dynamic>{
          'rawNonce': rawNonce,
          'webClientId': webClientId,
          'iosClientId': iosClientId,
        },
      );
      return _interpretarRespostaCanal(
        resposta,
        rawNonceSolicitado: rawNonce,
      );
    } on PlatformException catch (e) {
      return CredencialNativaOAuth(
        codigoErroNativo: e.code,
        erroNativo: e.message ?? e.code,
      );
    } on MissingPluginException {
      return null;
    }
  }

  @override
  Future<CredencialNativaOAuth?> solicitarCredencialApple({
    required String rawNonce,
  }) async {
    try {
      final resposta = await _canal.invokeMapMethod<String, dynamic>(
        'solicitarIdTokenApple',
        <String, dynamic>{'rawNonce': rawNonce},
      );
      return _interpretarRespostaCanal(
        resposta,
        rawNonceSolicitado: rawNonce,
      );
    } on PlatformException catch (e) {
      return CredencialNativaOAuth(
        codigoErroNativo: e.code,
        erroNativo: e.message ?? e.code,
      );
    } on MissingPluginException {
      return null;
    }
  }

  static CredencialNativaOAuth? _interpretarRespostaCanal(
    Map<String, dynamic>? mapa, {
    required String rawNonceSolicitado,
  }) {
    if (mapa == null) {
      return null;
    }
    if (mapa['cancelado'] == true) {
      return const CredencialNativaOAuth(cancelado: true);
    }
    final erroCodigo = (mapa['erroCodigo'] as String?)?.trim();
    final erroMensagem =
        ((mapa['erroMensagem'] ?? mapa['erro']) as String?)?.trim();
    final possuiCodigo = erroCodigo != null && erroCodigo.isNotEmpty;
    final possuiMensagem = erroMensagem != null && erroMensagem.isNotEmpty;
    if (possuiCodigo || possuiMensagem) {
      final semCredencial =
          erroCodigo == 'sem_credencial_dispositivo' ||
          (possuiMensagem &&
              erroMensagem.toLowerCase().contains('no credentials available'));
      final detalhe = (possuiCodigo && possuiMensagem)
          ? '$erroCodigo: $erroMensagem'
          : (possuiMensagem ? erroMensagem : erroCodigo!);
      return CredencialNativaOAuth(
        codigoErroNativo: possuiCodigo ? erroCodigo : null,
        erroNativo: detalhe,
        semCredencialDispositivo: semCredencial,
      );
    }

    final token = (mapa['idToken'] as String?)?.trim();
    if (token == null || token.isEmpty) {
      return null;
    }
    final nonceMapa = (mapa['nonce'] as String?)?.trim();
    final nonceEfetivo = (nonceMapa != null && nonceMapa.isNotEmpty)
        ? nonceMapa
        : rawNonceSolicitado;
    return CredencialNativaOAuth(
      idToken: token,
      nonce: nonceEfetivo,
      email: (mapa['email'] as String?)?.trim(),
      nomeExibicao: (mapa['nomeExibicao'] as String?)?.trim(),
      fotoUrl: (mapa['fotoUrl'] as String?)?.trim(),
    );
  }
}
