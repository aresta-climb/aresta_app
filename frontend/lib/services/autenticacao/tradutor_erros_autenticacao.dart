// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import '../../idioma/tradutor_app.dart';

final RegExp _regexCooldownAposSegundos = RegExp(
  r'for security purposes,\s*you can only request this after (\d+) seconds?',
  caseSensitive: false,
);

final RegExp _regexCooldownCadaSegundos = RegExp(
  r'for security purposes,\s*you can only request this once every (\d+) seconds?',
  caseSensitive: false,
);

/// Mapa de chaves localizadas para mensagens de erro retornadas pelo servidor GoTrue / OAuth / OTP.
const Map<String, ChaveTexto> _chavesErrosServidorAutenticacao = {
  'invalid api key': ChaveTexto.authSrvChaveInvalida,
  'no api key': ChaveTexto.authSrvChaveInvalida,
  'token has expired or is invalid': ChaveTexto.authSrvCodigoExpirado,
  'otp_expired': ChaveTexto.authSrvCodigoExpirado,
  'unable to validate email': ChaveTexto.authSrvEmailInvalido,
  'invalid_email': ChaveTexto.authSrvEmailInvalido,
  'provider_disabled': ChaveTexto.authSrvProvedorDesabilitado,
  'provider is not enabled': ChaveTexto.authSrvProvedorDesabilitado,
  'otp_disabled': ChaveTexto.authSrvProvedorDesabilitado,
  'unacceptable audience': ChaveTexto.authSrvCredencialInvalida,
  'bad_jwt': ChaveTexto.authSrvCredencialInvalida,
  'invalid_grant': ChaveTexto.authSrvCredencialInvalida,
  'nonce': ChaveTexto.authSrvCredencialInvalida,
  'email rate limit exceeded': ChaveTexto.authSrvLimiteEnvio,
  'over_email_send_rate_limit': ChaveTexto.authSrvLimiteEnvio,
  'rate limit': ChaveTexto.authSrvLimiteEnvio,
  'for security purposes': ChaveTexto.authSrvLimiteEnvio,
  'expired': ChaveTexto.authSrvSessaoExpirada,
  'invalid token': ChaveTexto.authSrvSessaoExpirada,
  'refresh_token_not_found': ChaveTexto.authSrvSessaoExpirada,
  'access_denied': ChaveTexto.authSrvCancelado,
  'user_cancelled': ChaveTexto.authSrvCancelado,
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
    return segundos == 1
        ? tr(ChaveTexto.authSrvCooldownAposUm)
        : tr(ChaveTexto.authSrvCooldownAposVarios, {'s': '$segundos'});
  }

  final matchCada = _regexCooldownCadaSegundos.firstMatch(limpo);
  if (matchCada != null) {
    final segundos = int.parse(matchCada.group(1)!);
    return segundos == 1
        ? tr(ChaveTexto.authSrvCooldownCadaUm)
        : tr(ChaveTexto.authSrvCooldownCadaVarios, {'s': '$segundos'});
  }

  final minusculo = limpo.toLowerCase();
  for (final entrada in _chavesErrosServidorAutenticacao.entries) {
    if (minusculo.contains(entrada.key)) {
      return tr(entrada.value);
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
