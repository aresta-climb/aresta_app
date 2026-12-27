// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:frontend/services/autenticacao/autenticador_nativo.dart';

/// Biblioteca `test-only` de Fake determinístico em memória para [AutenticadorNativo].
///
/// Substitui canais nativos Android/iOS (`CredentialManager`, `ASWebAuthenticationSession`
/// e Sign in with Apple) em testes de fronteira sem `noSuchMethod` ou mocks dinâmicos.
class AutenticadorNativoFake implements AutenticadorNativo {
  /// Gerador opcional de credencial retornado em [solicitarCredencialGoogle].
  CredencialNativaOAuth? Function(String rawNonce)? geradorGoogle;

  /// Gerador opcional de credencial retornado em [solicitarCredencialApple].
  CredencialNativaOAuth? Function(String rawNonce)? geradorApple;

  /// Último `rawNonce` recebido em [solicitarCredencialGoogle].
  String? ultimoRawNonceGoogle;

  /// Último `webClientId` recebido em [solicitarCredencialGoogle].
  String? ultimoWebClientIdGoogle;

  /// Último `iosClientId` recebido em [solicitarCredencialGoogle].
  String? ultimoIosClientIdGoogle;

  /// Último `rawNonce` recebido em [solicitarCredencialApple].
  String? ultimoRawNonceApple;

  /// Cria um [AutenticadorNativoFake] com geradores opcionais para Google e Apple.
  AutenticadorNativoFake({this.geradorGoogle, this.geradorApple});

  /// Cria um [AutenticadorNativoFake] que emite automaticamente um JWT sintético
  /// contendo o hash SHA-256 do `rawNonce` recebido (contrato OIDC esperado pelo GoTrue).
  factory AutenticadorNativoFake.jwtDeterministico({
    String sub = 'u1',
    String? email,
    String? nomeExibicao,
    String? fotoUrl,
  }) {
    CredencialNativaOAuth gerar(String rawNonce) => CredencialNativaOAuth(
      idToken: gerarJwtDeterministicoComNonce(rawNonce, sub: sub),
      nonce: rawNonce,
      email: email,
      nomeExibicao: nomeExibicao,
      fotoUrl: fotoUrl,
    );
    return AutenticadorNativoFake(geradorGoogle: gerar, geradorApple: gerar);
  }

  /// Gera um JWT sintético em formato Base64URL (`header.payload.sig`) cujo campo
  /// `nonce` corresponde ao hash SHA-256 hexadecimal de [rawNonce].
  static String gerarJwtDeterministicoComNonce(
    String rawNonce, {
    String sub = 'u1',
  }) {
    final cabecalho = base64UrlEncode(
      utf8.encode('{"alg":"RS256","typ":"JWT"}'),
    ).replaceAll('=', '');
    final hashNonce = sha256.convert(utf8.encode(rawNonce)).toString();
    final carga = base64UrlEncode(
      utf8.encode(jsonEncode({'sub': sub, 'nonce': hashNonce})),
    ).replaceAll('=', '');
    return '$cabecalho.$carga.sig';
  }

  @override
  Future<CredencialNativaOAuth?> solicitarCredencialGoogle({
    required String rawNonce,
    required String webClientId,
    required String iosClientId,
  }) async {
    ultimoRawNonceGoogle = rawNonce;
    ultimoWebClientIdGoogle = webClientId;
    ultimoIosClientIdGoogle = iosClientId;
    return geradorGoogle?.call(rawNonce);
  }

  @override
  Future<CredencialNativaOAuth?> solicitarCredencialApple({
    required String rawNonce,
  }) async {
    ultimoRawNonceApple = rawNonce;
    return geradorApple?.call(rawNonce);
  }
}
