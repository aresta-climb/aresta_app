// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import '../../i18n/generated/strings.g.dart';

final RegExp _regexCooldownAposSegundos = RegExp(
  r'for security purposes,\s*you can only request this after (\d+) seconds?',
  caseSensitive: false,
);

final RegExp _regexCooldownCadaSegundos = RegExp(
  r'for security purposes,\s*you can only request this once every (\d+) seconds?',
  caseSensitive: false,
);

/// Mapa de resolvedores localizados para mensagens de erro retornadas pelo servidor GoTrue / OAuth / OTP.
final Map<String, String Function()> _errosServidorAutenticacao = {
  'invalid api key': () => t.auth.srvChaveInvalida,
  'no api key': () => t.auth.srvChaveInvalida,
  'token has expired or is invalid': () => t.auth.srvCodigoExpirado,
  'otp_expired': () => t.auth.srvCodigoExpirado,
  'unable to validate email': () => t.auth.srvEmailInvalido,
  'invalid_email': () => t.auth.srvEmailInvalido,
  'provider_disabled': () => t.auth.srvProvedorDesabilitado,
  'provider is not enabled': () => t.auth.srvProvedorDesabilitado,
  'otp_disabled': () => t.auth.srvProvedorDesabilitado,
  'unacceptable audience': () => t.auth.srvCredencialInvalida,
  'bad_jwt': () => t.auth.srvCredencialInvalida,
  'invalid_grant': () => t.auth.srvCredencialInvalida,
  'nonce': () => t.auth.srvCredencialInvalida,
  'email rate limit exceeded': () => t.auth.srvLimiteEnvio,
  'over_email_send_rate_limit': () => t.auth.srvLimiteEnvio,
  'rate limit': () => t.auth.srvLimiteEnvio,
  'for security purposes': () => t.auth.srvLimiteEnvio,
  'expired': () => t.auth.srvSessaoExpirada,
  'invalid token': () => t.auth.srvSessaoExpirada,
  'refresh_token_not_found': () => t.auth.srvSessaoExpirada,
  'user_banned': () => t.auth.srvContaSuspensa,
  'user is banned': () => t.auth.srvContaSuspensa,
  'access_denied': () => t.auth.srvCancelado,
  'user_cancelled': () => t.auth.srvCancelado,
};

const List<String> _padroesErroEntradaUsuario = [
  'token has expired or is invalid',
  'otp_expired',
  'unable to validate email',
  'invalid_email',
  'validation_failed',
  'for security purposes',
  'over_email_send_rate_limit',
  'email rate limit exceeded',
  'over_request_rate_limit',
  'user_banned',
  'user is banned',
];

/// Traduz uma mensagem de erro bruta retornada pelo servidor GoTrue/OAuth/OTP para português.
String traduzirMensagemServidorAutenticacao(
  String textoBruto,
  String mensagemPadrao,
) {
  final limpo = textoBruto.trim();
  if (limpo.isEmpty) {
    return mensagemPadrao;
  }

  final matchApos = _regexCooldownAposSegundos.firstMatch(limpo);
  if (matchApos != null) {
    final segundos = int.parse(matchApos.group(1)!);
    return t.auth.srvCooldownApos(n: segundos);
  }

  final matchCada = _regexCooldownCadaSegundos.firstMatch(limpo);
  if (matchCada != null) {
    final segundos = int.parse(matchCada.group(1)!);
    return t.auth.srvCooldownCada(n: segundos);
  }

  final minusculo = limpo.toLowerCase();
  for (final entrada in _errosServidorAutenticacao.entries) {
    if (minusculo.contains(entrada.key)) {
      return entrada.value();
    }
  }
  return limpo;
}

/// Extrai os segundos exatos de bloqueio informados pelo GoTrue em respostas de rate-limit
/// (`after X seconds` / `once every X seconds`), ou `null` quando não especificado.
int? extrairSegundosCooldownServidor(Map<String, dynamic> mapa) {
  final candidatos = [
    mapa['error_description'],
    mapa['msg'],
    mapa['message'],
  ];
  for (final candidato in candidatos) {
    final texto = candidato?.toString().trim() ?? '';
    if (texto.isEmpty) continue;
    final match =
        _regexCooldownAposSegundos.firstMatch(texto) ??
        _regexCooldownCadaSegundos.firstMatch(texto);
    if (match != null) {
      return int.tryParse(match.group(1)!);
    }
  }
  return null;
}

/// Extrai e traduz a mensagem de erro de um payload JSON do GoTrue (`error_description`, `msg`, `message`, `error_code` ou `error`).
String extrairMensagemErroAutenticacao(
  Map<String, dynamic> mapa,
  String mensagemPadrao,
) {
  final candidatos = [
    mapa['error_description'],
    mapa['msg'],
    mapa['message'],
    mapa['error_code'],
    mapa['error'],
  ];
  for (final candidato in candidatos) {
    final texto = candidato?.toString().trim() ?? '';
    if (texto.isNotEmpty) {
      return traduzirMensagemServidorAutenticacao(texto, mensagemPadrao);
    }
  }
  return mensagemPadrao;
}

/// Indica se o payload JSON de erro retornado pelo GoTrue decorre de entrada inválida do usuário
/// (e-mail inválido, código OTP expirado/incorreto ou limite de reenvio OTP) em vez de falha operacional/configuração.
bool ehErroEntradaUsuarioServidor(Map<String, dynamic> mapa) {
  final consolidado = [
    mapa['error_code'],
    mapa['error'],
    mapa['error_description'],
    mapa['msg'],
    mapa['message'],
  ].where((v) => v != null).map((v) => v.toString().toLowerCase()).join(' | ');

  if (consolidado.isEmpty) {
    return false;
  }
  for (final padrao in _padroesErroEntradaUsuario) {
    if (consolidado.contains(padrao)) {
      return true;
    }
  }
  return false;
}

/// Códigos retornados por GoTrue que indicam sessão definitivamente revogada ou conta purgada.
const Set<String> _codigosSessaoRevogada = <String>{
  'refresh_token_not_found',
  'session_not_found',
  'invalid_grant',
  'user_not_found',
  'bad_jwt',
};

/// Extrai o código estruturado de erro retornado por GoTrue ou PostgREST.
///
/// Respeita estritamente a precedência: `error_code` (string GoTrue) →
/// `code` apenas quando `String` (PostgREST, ignorando o status numérico do GoTrue) →
/// `error` (string GoTrue).
String? extrairCodigoErroServidorAutenticacao(Map<String, dynamic> mapa) {
  final errorCode = mapa['error_code'];
  if (errorCode is String && errorCode.trim().isNotEmpty) {
    return errorCode.trim();
  }
  final code = mapa['code'];
  if (code is String && code.trim().isNotEmpty) {
    return code.trim();
  }
  final error = mapa['error'];
  if (error is String && error.trim().isNotEmpty) {
    return error.trim();
  }
  return null;
}

/// Indica se a resposta de renovação de token sinaliza sessão definitivamente revogada ou purgada.
bool ehSessaoRevogadaServidorAutenticacao({
  required int statusCode,
  required String? codigoErro,
}) {
  final normalizado = codigoErro?.trim().toLowerCase();
  if (normalizado == null || normalizado.isEmpty) return false;
  if ((statusCode == 400 || statusCode == 401) &&
      _codigosSessaoRevogada.contains(normalizado)) {
    return true;
  }
  return statusCode == 403 && normalizado == 'user_banned';
}

/// Gera um `rawNonce` criptograficamente seguro para vinculação de sessões OIDC (`id_token`).
String gerarRawNonceOidc([int tamanho = 32]) {
  const caracteres =
      'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~';
  final random = Random.secure();
  return List.generate(
    tamanho,
    (_) => caracteres[random.nextInt(caracteres.length)],
  ).join();
}

/// Calcula o resumo SHA-256 em representação hexadecimal minúscula de [texto].
String calcularSha256Hex(String texto) =>
    sha256.convert(utf8.encode(texto)).toString();

/// Valida que o JWT [idTokenOidc] contém o claim `nonce` correspondente a [rawNonceEsperado]
/// (em texto plano ou sob hash `sha256([rawNonceEsperado])`).
bool validarNonceNoIdToken({
  required String idTokenOidc,
  required String rawNonceEsperado,
}) {
  final partes = idTokenOidc.trim().split('.');
  if (partes.length != 3) {
    return false;
  }
  try {
    final payloadJson = utf8.decode(
      base64Url.decode(base64Url.normalize(partes[1])),
    );
    final mapa = jsonDecode(payloadJson);
    if (mapa is! Map<String, dynamic>) {
      return false;
    }
    final nonceClaim = mapa['nonce'] as String?;
    if (nonceClaim == null || nonceClaim.isEmpty) {
      return false;
    }
    return nonceClaim == rawNonceEsperado ||
        nonceClaim == calcularSha256Hex(rawNonceEsperado);
  } catch (_) {
    return false;
  }
}
