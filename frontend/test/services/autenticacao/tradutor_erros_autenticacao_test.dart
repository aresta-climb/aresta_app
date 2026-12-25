// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/autenticacao/tradutor_erros_autenticacao.dart';

void main() {
  group('tradutor_erros_autenticacao', () {
    test('traduz mensagens de OTP, cooldown em segundos, provedor desabilitado e OAuth para português', () {
      expect(
        traduzirMensagemServidorAutenticacao(
          'For security purposes, you can only request this after 1 second.',
          'Padrão',
        ),
        equals(
          'Por motivos de segurança, você só pode solicitar um novo código após 1 segundo.',
        ),
      );
      expect(
        traduzirMensagemServidorAutenticacao(
          'For security purposes, you can only request this after 45 seconds.',
          'Padrão',
        ),
        equals(
          'Por motivos de segurança, você só pode solicitar um novo código após 45 segundos.',
        ),
      );
      expect(
        traduzirMensagemServidorAutenticacao(
          'For security purposes, you can only request this once every 1 second.',
          'Padrão',
        ),
        equals(
          'Por motivos de segurança, você só pode solicitar um novo código a cada 1 segundo.',
        ),
      );
      expect(
        traduzirMensagemServidorAutenticacao(
          'For security purposes, you can only request this once every 60 seconds.',
          'Padrão',
        ),
        equals(
          'Por motivos de segurança, você só pode solicitar um novo código a cada 60 segundos.',
        ),
      );
      expect(
        traduzirMensagemServidorAutenticacao(
          'Token has expired or is invalid',
          'Padrão',
        ),
        equals('O código de acesso expirou ou é inválido.'),
      );
      expect(
        traduzirMensagemServidorAutenticacao('otp_expired', 'Padrão'),
        equals('O código de acesso expirou ou é inválido.'),
      );
      expect(
        traduzirMensagemServidorAutenticacao(
          'Unable to validate email address',
          'Padrão',
        ),
        equals('Informe um endereço de e-mail válido.'),
      );
      expect(
        traduzirMensagemServidorAutenticacao('invalid_email', 'Padrão'),
        equals('Informe um endereço de e-mail válido.'),
      );
      expect(
        traduzirMensagemServidorAutenticacao(
          'Email rate limit exceeded',
          'Padrão',
        ),
        equals(
          'Limite de envio de códigos atingido. Aguarde alguns instantes e tente novamente.',
        ),
      );
      expect(
        traduzirMensagemServidorAutenticacao(
          'OVER_EMAIL_SEND_RATE_LIMIT',
          'Padrão',
        ),
        equals(
          'Limite de envio de códigos atingido. Aguarde alguns instantes e tente novamente.',
        ),
      );
      expect(
        traduzirMensagemServidorAutenticacao(
          'Unsupported provider: provider is not enabled',
          'Padrão',
        ),
        equals('Provedor de autenticação não está habilitado no servidor.'),
      );
      expect(
        traduzirMensagemServidorAutenticacao('provider_disabled', 'Padrão'),
        equals('Provedor de autenticação não está habilitado no servidor.'),
      );
      expect(
        traduzirMensagemServidorAutenticacao('refresh_token_not_found', 'Padrão'),
        equals('Sua sessão expirou. Faça login novamente.'),
      );
      expect(
        traduzirMensagemServidorAutenticacao('user_banned', 'Padrão'),
        equals('Esta conta foi suspensa ou desativada.'),
      );
      expect(
        traduzirMensagemServidorAutenticacao('User is banned', 'Padrão'),
        equals('Esta conta foi suspensa ou desativada.'),
      );
      expect(
        traduzirMensagemServidorAutenticacao('access_denied', 'Padrão'),
        equals('Autenticação cancelada pelo escalador.'),
      );
      for (final chave in const <String>[
        'no api key',
        'otp_disabled',
        'unacceptable audience',
        'bad_jwt',
        'nonce',
        'rate limit',
        'for security purposes',
        'expired',
        'invalid token',
        'user_cancelled',
      ]) {
        expect(
          traduzirMensagemServidorAutenticacao(chave, 'Padrão'),
          isNot(equals(chave)),
        );
      }
      expect(
        traduzirMensagemServidorAutenticacao(
          '  Erro customizado em português  ',
          'Padrão',
        ),
        equals('Erro customizado em português'),
      );
    });

    test('extrairMensagemErroAutenticacao prioriza error_description, msg, message, error_code e error ou usa mensagem padrão', () {
      expect(
        extrairMensagemErroAutenticacao(
          {'error_description': 'Token has expired or is invalid'},
          'Falha padrão',
        ),
        equals('O código de acesso expirou ou é inválido.'),
      );
      expect(
        extrairMensagemErroAutenticacao(
          {'error_code': 'provider_disabled', 'msg': 'Provider is not enabled'},
          'Falha padrão',
        ),
        equals('Provedor de autenticação não está habilitado no servidor.'),
      );
      expect(
        extrairMensagemErroAutenticacao(
          {'message': 'Invalid API key'},
          'Falha padrão',
        ),
        equals('Chave de acesso do servidor inválida. Tente novamente.'),
      );
      expect(
        extrairMensagemErroAutenticacao(
          {'error': 'invalid_grant'},
          'Falha padrão',
        ),
        equals('Não foi possível validar a credencial nativa no servidor.'),
      );
      expect(
        extrairMensagemErroAutenticacao(
          {'error_description': '   ', 'msg': ''},
          'Falha padrão',
        ),
        equals('Falha padrão'),
      );
      expect(
        extrairMensagemErroAutenticacao(<String, dynamic>{}, 'Falha padrão'),
        equals('Falha padrão'),
      );
    });

    test('ehErroEntradaUsuarioServidor distingue erros de digitação/cooldown OTP de erros de configuração/servidor', () {
      expect(
        ehErroEntradaUsuarioServidor({
          'error_code': 'otp_expired',
          'msg': 'Token has expired or is invalid',
        }),
        isTrue,
      );
      expect(
        ehErroEntradaUsuarioServidor({
          'msg': 'For security purposes, you can only request this after 30 seconds.',
        }),
        isTrue,
      );
      expect(
        ehErroEntradaUsuarioServidor({'error_code': 'invalid_email'}),
        isTrue,
      );
      expect(
        ehErroEntradaUsuarioServidor({'error_code': 'over_email_send_rate_limit'}),
        isTrue,
      );
      expect(
        ehErroEntradaUsuarioServidor({'error_code': 'user_banned', 'msg': 'User is banned'}),
        isTrue,
      );
      expect(
        ehErroEntradaUsuarioServidor({'msg': 'User is banned until 2099-01-01'}),
        isTrue,
      );

      // Erros de servidor / configuração DEVEM retornar false para acionar Sentry
      expect(
        ehErroEntradaUsuarioServidor({
          'error_code': 'provider_disabled',
          'msg': 'Provider (issuer "https://appleid.apple.com") is not enabled',
        }),
        isFalse,
      );
      expect(
        ehErroEntradaUsuarioServidor({'msg': 'Invalid API key'}),
        isFalse,
      );
      expect(
        ehErroEntradaUsuarioServidor({'error': 'unacceptable audience'}),
        isFalse,
      );
      expect(ehErroEntradaUsuarioServidor(<String, dynamic>{}), isFalse);
    });

    test('gera rawNonce OIDC seguro, calcula SHA-256 hex e valida claim nonce no JWT id_token', () {
      final nonce1 = gerarRawNonceOidc();
      final nonce2 = gerarRawNonceOidc(48);
      expect(nonce1.length, equals(32));
      expect(nonce2.length, equals(48));
      expect(nonce1, isNot(equals(nonce2)));
      expect(RegExp(r'^[A-Za-z0-9._~-]+$').hasMatch(nonce1), isTrue);

      final hashEsperado = calcularSha256Hex('nonce-teste-123');
      expect(hashEsperado.length, equals(64));

      String construirJwt(Object payload) {
        final headerB64 = base64UrlEncode(
          '{"alg":"RS256","typ":"JWT"}'.codeUnits,
        ).replaceAll('=', '');
        final payloadTexto = payload is String ? payload : payload.toString();
        final payloadB64 = base64UrlEncode(
          payloadTexto.codeUnits,
        ).replaceAll('=', '');
        return '$headerB64.$payloadB64.assinatura';
      }

      // Aceita claim nonce igual a sha256Hex(rawNonce) ou ao próprio rawNonce
      final jwtComHash = construirJwt('{"sub":"u1","nonce":"$hashEsperado"}');
      expect(
        validarNonceNoIdToken(
          idTokenOidc: jwtComHash,
          rawNonceEsperado: 'nonce-teste-123',
        ),
        isTrue,
      );

      final jwtComRaw = construirJwt('{"sub":"u1","nonce":"nonce-teste-123"}');
      expect(
        validarNonceNoIdToken(
          idTokenOidc: jwtComRaw,
          rawNonceEsperado: 'nonce-teste-123',
        ),
        isTrue,
      );

      // Rejeita JWT malformado, payload não-objeto, sem claim nonce ou com nonce divergente
      expect(
        validarNonceNoIdToken(
          idTokenOidc: 'apenas.duas',
          rawNonceEsperado: 'nonce-teste-123',
        ),
        isFalse,
      );
      expect(
        validarNonceNoIdToken(
          idTokenOidc: 'a.%%%invalido%%%.c',
          rawNonceEsperado: 'nonce-teste-123',
        ),
        isFalse,
      );
      expect(
        validarNonceNoIdToken(
          idTokenOidc: construirJwt('["lista"]'),
          rawNonceEsperado: 'nonce-teste-123',
        ),
        isFalse,
      );
      expect(
        validarNonceNoIdToken(
          idTokenOidc: construirJwt('{"sub":"u1"}'),
          rawNonceEsperado: 'nonce-teste-123',
        ),
        isFalse,
      );
      expect(
        validarNonceNoIdToken(
          idTokenOidc: construirJwt('{"sub":"u1","nonce":"outro"}'),
          rawNonceEsperado: 'nonce-teste-123',
        ),
        isFalse,
      );
    });

    test('extrairSegundosCooldownServidor extrai segundos exatos de rate-limit do GoTrue ou retorna null', () {
      expect(
        extrairSegundosCooldownServidor({
          'msg': 'For security purposes, you can only request this after 37 seconds.',
        }),
        equals(37),
      );
      expect(
        extrairSegundosCooldownServidor({
          'error_description':
              'For security purposes, you can only request this once every 60 seconds.',
        }),
        equals(60),
      );
      expect(
        extrairSegundosCooldownServidor({'msg': 'Token has expired or is invalid'}),
        isNull,
      );
      expect(extrairSegundosCooldownServidor(const <String, dynamic>{}), isNull);
    });

    test('extrairCodigoErroServidorAutenticacao respeita precedência error_code > String code > error e classifica revogação', () {
      expect(
        extrairCodigoErroServidorAutenticacao({
          'code': 400,
          'error_code': 'refresh_token_not_found',
          'error': 'invalid_grant',
        }),
        equals('refresh_token_not_found'),
      );
      expect(
        extrairCodigoErroServidorAutenticacao({
          'code': 'PT404',
          'error': 'ignored',
        }),
        equals('PT404'),
      );
      expect(
        extrairCodigoErroServidorAutenticacao({
          'code': 400,
          'error': 'invalid_grant',
        }),
        equals('invalid_grant'),
      );
      expect(extrairCodigoErroServidorAutenticacao({'code': 500}), isNull);

      expect(
        ehSessaoRevogadaServidorAutenticacao(
          statusCode: 400,
          codigoErro: 'refresh_token_not_found',
        ),
        isTrue,
      );
      expect(
        ehSessaoRevogadaServidorAutenticacao(
          statusCode: 500,
          codigoErro: 'refresh_token_not_found',
        ),
        isFalse,
      );
      expect(
        ehSessaoRevogadaServidorAutenticacao(
          statusCode: 400,
          codigoErro: 'provider_disabled',
        ),
        isFalse,
      );
      expect(
        ehSessaoRevogadaServidorAutenticacao(
          statusCode: 403,
          codigoErro: 'user_banned',
        ),
        isTrue,
      );
      expect(
        ehSessaoRevogadaServidorAutenticacao(
          statusCode: 401,
          codigoErro: null,
        ),
        isFalse,
      );
    });
  });
}
