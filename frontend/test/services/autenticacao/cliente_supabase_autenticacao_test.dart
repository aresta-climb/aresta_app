// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/openapi/generated/dart/identidade_perfil.dart';
import 'package:frontend/services/autenticacao/autenticador_nativo.dart';
import 'package:frontend/services/autenticacao/cliente_supabase_autenticacao.dart';
import 'package:frontend/services/autenticacao/servico_autenticacao.dart';
import 'package:frontend/services/autenticacao/tradutor_erros_autenticacao.dart';
import 'package:frontend/services/http/cliente_http_aresta.dart';
import 'package:http/http.dart' as http;
import '../../fakes/autenticador_nativo_fake.dart';
import '../../fakes/cliente_http_fake.dart';

String _construirJwtComNonce(String sub, String rawNonce) {
  final header = base64UrlEncode(utf8.encode('{"alg":"RS256","typ":"JWT"}'))
      .replaceAll('=', '');
  final payload = base64UrlEncode(
    utf8.encode(
      jsonEncode({
        'sub': sub,
        'nonce': calcularSha256Hex(rawNonce),
      }),
    ),
  ).replaceAll('=', '');
  return '$header.$payload.assinatura';
}
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ClienteSupabaseAutenticacao', () {
    const urlBase = 'https://yzkhiaoqtxvvcyyuwmqg.supabase.co';
    const anonKey = 'sb_publishable_teste';
    const idPublicoLocal = 'x8siJek3FiG3aB';
    const hashValido =
        'a1b2c3d4e5f60123456789abcdefa1b2c3d4e5f60123456789abcdef01234567';

    test('solicitarCodigoOtpEmail e verificarCodigoOtpEmail realizam fluxo Magic Code 6 a 8 dígitos, expõem segundosCooldownServidor e não fabricam nome padrão', () async {
      final requisicoes = <http.Request>[];
      final clienteHttp = ClienteHttpAresta.paraTestes(
        ClienteHttpFake.comRequisicao((request) async {
          requisicoes.add(request);
          if (request.url.path.endsWith('/auth/v1/otp')) {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            if (body['email'] == 'cooldown@aresta.com') {
              return http.Response(
                jsonEncode({
                  'msg':
                      'For security purposes, you can only request this after 25 seconds.',
                }),
                429,
              );
            }
            if (body['email'] == 'desabilitado@aresta.com') {
              return http.Response(
                jsonEncode({
                  'error_code': 'otp_disabled',
                  'msg': 'Signups not allowed for otp',
                }),
                422,
              );
            }
            return http.Response('', 200);
          }

          if (request.url.path.endsWith('/auth/v1/verify')) {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            if (body['token'] == '000000') {
              return http.Response(
                jsonEncode({
                  'error_code': 'otp_expired',
                  'msg': 'Token has expired or is invalid',
                }),
                403,
              );
            }
            if (body['token'] == '999999') {
              return http.Response('Erro interno de gateway HTML', 500);
            }
            if (body['token'] == '888888') {
              return http.Response('["erro_em_array_json"]', 500);
            }
            return http.Response(
              jsonEncode({
                'access_token': 'jwt-otp-1',
                'refresh_token': 'refresh-otp-1',
                'user': {
                  'id': 'uuid-otp-1',
                  'user_metadata': <String, dynamic>{},
                },
              }),
              200,
            );
          }

          if (request.url.path.endsWith('/rest/v1/perfis')) {
            return http.Response(jsonEncode([]), 200);
          }
          return http.Response('{}', 404);
        }),
      );

      final cliente = ClienteSupabaseAutenticacao(
        clienteHttp: clienteHttp,
        obterUrlSupabase: () => '$urlBase///',
      );

      await cliente.solicitarCodigoOtpEmail(
        email: '  atleta@aresta.com  ',
        anonKey: anonKey,
        idiomaPreferido: 'ja',
      );
      final reqOtp = requisicoes.first;
      expect(reqOtp.url.origin + reqOtp.url.path, equals('$urlBase/auth/v1/otp'));
      expect(
        reqOtp.url.queryParameters['redirect_to'],
        equals(urlRedirectOtpApp),
      );
      expect(reqOtp.headers['apikey'], equals(anonKey));
      expect(reqOtp.headers.containsKey('Authorization'), isFalse);
      expect(
        jsonDecode(reqOtp.body),
        equals({
          'email': 'atleta@aresta.com',
          'create_user': true,
          'data': {'idioma_preferido': 'ja'},
        }),
      );

      // Fail-Fast: rejeita idiomaPreferido vazio ou malformado antes de disparar rede
      await expectLater(
        () => cliente.solicitarCodigoOtpEmail(
          email: 'atleta@aresta.com',
          anonKey: anonKey,
          idiomaPreferido: '   ',
        ),
        throwsArgumentError,
      );
      await expectLater(
        () => cliente.solicitarCodigoOtpEmail(
          email: 'atleta@aresta.com',
          anonKey: anonKey,
          idiomaPreferido: 'idioma-invalido-123',
        ),
        throwsArgumentError,
      );

      const anonJwtLegado = 'eyJhbGciOiJIUzI1NiJ9.eyJyb2xlIjoiYW5vbiJ9.assinatura';
      await cliente.solicitarCodigoOtpEmail(
        email: 'atleta@aresta.com',
        anonKey: anonJwtLegado,
        idiomaPreferido: 'pt-BR',
      );
      expect(
        requisicoes.last.headers['Authorization'],
        equals('Bearer $anonJwtLegado'),
      );
      expect(
        jsonDecode(requisicoes.last.body)['data'],
        equals({'idioma_preferido': 'pt-BR'}),
      );

      // Cooldown OTP -> ehErroUsuario = true, codigoStatusHttp = 429 e segundosCooldownServidor = 25
      await expectLater(
        () => cliente.solicitarCodigoOtpEmail(
          email: 'cooldown@aresta.com',
          anonKey: anonKey,
          idiomaPreferido: 'en',
        ),
        throwsA(
          isA<ExcecaoAutenticacao>()
              .having((e) => e.ehErroUsuario, 'ehErroUsuario', isTrue)
              .having((e) => e.codigoStatusHttp, 'codigoStatusHttp', 429)
              .having(
                (e) => e.segundosCooldownServidor,
                'segundosCooldownServidor',
                25,
              )
              .having(
                (e) => e.mensagem,
                'mensagem',
                contains('25 segundos'),
              ),
        ),
      );

      await expectLater(
        () => cliente.solicitarCodigoOtpEmail(
          email: 'desabilitado@aresta.com',
          anonKey: anonKey,
          idiomaPreferido: 'en',
        ),
        throwsA(
          isA<ExcecaoAutenticacao>()
              .having((e) => e.ehErroUsuario, 'ehErroUsuario', isFalse)
              .having((e) => e.codigoStatusHttp, 'codigoStatusHttp', 422),
        ),
      );

      await expectLater(
        () => cliente.verificarCodigoOtpEmail(
          email: 'atleta@aresta.com',
          codigo: '000000',
          autorIdPublicoLocal: idPublicoLocal,
          anonKey: anonKey,
        ),
        throwsA(
          isA<ExcecaoAutenticacao>()
              .having((e) => e.ehErroUsuario, 'ehErroUsuario', isTrue)
              .having(
                (e) => e.mensagem,
                'mensagem',
                'O código de acesso expirou ou é inválido.',
              ),
        ),
      );

      await expectLater(
        () => cliente.verificarCodigoOtpEmail(
          email: 'atleta@aresta.com',
          codigo: '999999',
          autorIdPublicoLocal: idPublicoLocal,
          anonKey: anonKey,
        ),
        throwsA(
          isA<ExcecaoAutenticacao>()
              .having((e) => e.ehErroUsuario, 'ehErroUsuario', isFalse)
              .having((e) => e.codigoStatusHttp, 'codigoStatusHttp', 500),
        ),
      );

      await expectLater(
        () => ClienteSupabaseAutenticacao(clienteHttp: clienteHttp)
            .verificarCodigoOtpEmail(
              email: 'atleta@aresta.com',
              codigo: '888888',
              autorIdPublicoLocal: idPublicoLocal,
              anonKey: anonKey,
            ),
        throwsA(isA<ExcecaoAutenticacao>()),
      );

      // Sucesso na verificação de código de 8 dígitos em 1º login sem fabricar prefixo do e-mail
      final resOtp = await cliente.verificarCodigoOtpEmail(
        email: 'atleta@aresta.com',
        codigo: '12345678',
        autorIdPublicoLocal: idPublicoLocal,
        anonKey: anonKey,
      );
      expect(resOtp.userId, equals('uuid-otp-1'));
      expect(resOtp.accessToken, equals('jwt-otp-1'));
      expect(resOtp.refreshToken, equals('refresh-otp-1'));
      expect(resOtp.nomeExibicao, isNull);
      expect(resOtp.perfilExisteNoServidor, isFalse);
      expect(resOtp.autorIdPublicoRemoto, equals(idPublicoLocal));
    });

    test('autenticarGoogleOAuth unifica Android e iOS em id_token com validação de nonce SHA-256 e classifica sem_credencial_dispositivo', () async {
      Map<String, dynamic>? ultimoCorpoIdToken;
      var rejeitarAudience = false;
      final clienteHttp = ClienteHttpAresta.paraTestes(
        ClienteHttpFake.comRequisicao((request) async {
          if (request.url.path.endsWith('/auth/v1/token') &&
              request.url.queryParameters['grant_type'] == 'id_token') {
            ultimoCorpoIdToken =
                jsonDecode(request.body) as Map<String, dynamic>;
            if (rejeitarAudience) {
              return http.Response(
                jsonEncode({'message': 'Unacceptable audience in id_token'}),
                400,
              );
            }
            return http.Response(
              jsonEncode({
                'access_token': 'jwt-google-unificado',
                'user': {
                  'id': 'uuid-google-unificado',
                  'user_metadata': <String, dynamic>{},
                },
              }),
              200,
            );
          }
          if (request.url.path.endsWith('/rest/v1/perfis')) {
            return http.Response(jsonEncode([]), 200);
          }
          return http.Response('{}', 200);
        }),
      );

      final fakeNativo = AutenticadorNativoFake(
        geradorGoogle: (rawNonce) => CredencialNativaOAuth(
          idToken: _construirJwtComNonce('sub-google', rawNonce),
          nonce: rawNonce,
          nomeExibicao: 'Eduardo Google',
          fotoUrl: 'https://lh3.googleusercontent.com/a/android.jpg',
        ),
      );
      final cliente = ClienteSupabaseAutenticacao(
        clienteHttp: clienteHttp,
        obterUrlSupabase: () => urlBase,
        autenticadorNativo: fakeNativo,
      );

      final resGoogle = await cliente.autenticarGoogleOAuth(
        autorIdPublicoLocal: idPublicoLocal,
        anonKey: anonKey,
      );
      expect(resGoogle.userId, equals('uuid-google-unificado'));
      expect(resGoogle.nomeExibicao, equals('Eduardo Google'));
      expect(
        resGoogle.fotoUrl,
        equals('https://lh3.googleusercontent.com/a/android.jpg'),
      );
      expect(resGoogle.perfilExisteNoServidor, isFalse);
      expect(fakeNativo.ultimoRawNonceGoogle, isNotEmpty);
      expect(
        fakeNativo.ultimoWebClientIdGoogle,
        equals(AutenticadorNativoCanal.idClienteWebGooglePadrao),
      );
      expect(
        fakeNativo.ultimoIosClientIdGoogle,
        equals(AutenticadorNativoCanal.idClienteIosGooglePadrao),
      );
      expect(ultimoCorpoIdToken?['provider'], equals('google'));

      fakeNativo.geradorGoogle = (_) =>
          const CredencialNativaOAuth(cancelado: true);
      await expectLater(
        () => cliente.autenticarGoogleOAuth(
          autorIdPublicoLocal: idPublicoLocal,
          anonKey: anonKey,
        ),
        throwsA(isA<ExcecaoAutenticacaoCancelada>()),
      );

      fakeNativo.geradorGoogle = (_) => const CredencialNativaOAuth(
        codigoErroNativo: 'sem_credencial_dispositivo',
        erroNativo: 'sem_credencial_dispositivo: No credentials available',
        semCredencialDispositivo: true,
      );
      await expectLater(
        () => cliente.autenticarGoogleOAuth(
          autorIdPublicoLocal: idPublicoLocal,
          anonKey: anonKey,
        ),
        throwsA(
          isA<ExcecaoAutenticacao>()
              .having(
                (e) => e.semCredencialDispositivo,
                'semCredencialDispositivo',
                isTrue,
              )
              .having((e) => e.mensagem, 'mensagem', contains('conta Google')),
        ),
      );

      for (final gerador in <CredencialNativaOAuth? Function(String)>[
        (_) => null,
        (_) => const CredencialNativaOAuth(
          erroNativo: 'GetCredentialProviderConfigurationException',
        ),
        (_) => const CredencialNativaOAuth(
          idToken: 'a.eyJzdWIiOiIxIiwibm9uY2UiOiJlcnJhZG8ifQ.c',
        ),
      ]) {
        fakeNativo.geradorGoogle = gerador;
        await expectLater(
          () => cliente.autenticarGoogleOAuth(
            autorIdPublicoLocal: idPublicoLocal,
            anonKey: anonKey,
          ),
          throwsA(
            isA<ExcecaoAutenticacao>()
                .having((e) => e.ehErroUsuario, 'ehErroUsuario', isFalse)
                .having(
                  (e) => e.semCredencialDispositivo,
                  'semCredencialDispositivo',
                  isFalse,
                ),
          ),
        );
      }

      rejeitarAudience = true;
      fakeNativo.geradorGoogle = (rawNonce) => CredencialNativaOAuth(
        idToken: _construirJwtComNonce('sub-google', rawNonce),
      );
      await expectLater(
        () => cliente.autenticarGoogleOAuth(
          autorIdPublicoLocal: idPublicoLocal,
          anonKey: anonKey,
        ),
        throwsA(
          isA<ExcecaoAutenticacao>()
              .having((e) => e.codigoStatusHttp, 'codigoStatusHttp', 400)
              .having((e) => e.ehErroUsuario, 'ehErroUsuario', isFalse),
        ),
      );
    });

    test('autenticarAppleOAuth valida id_token nativo + nonce SHA-256, trata cancelamento silencioso e falha rápido sem navegador', () async {
      var desabilitarProvedor = false;
      final clienteHttp = ClienteHttpAresta.paraTestes(
        ClienteHttpFake.comRequisicao((request) async {
          if (request.url.path.endsWith('/auth/v1/token') &&
              request.url.queryParameters['grant_type'] == 'id_token') {
            if (desabilitarProvedor) {
              return http.Response(
                jsonEncode({
                  'code': 400,
                  'error_code': 'provider_disabled',
                  'msg':
                      'Provider (issuer "https://appleid.apple.com") is not enabled',
                }),
                400,
              );
            }
            return http.Response(
              jsonEncode({
                'access_token': 'jwt-supabase-apple',
                'user': {
                  'id': 'uuid-apple-nativo',
                  'user_metadata': <String, dynamic>{},
                },
              }),
              200,
            );
          }
          if (request.url.path.endsWith('/rest/v1/perfis')) {
            return http.Response(jsonEncode([]), 200);
          }
          return http.Response('{}', 200);
        }),
      );

      final fakeNativo = AutenticadorNativoFake(
        geradorApple: (rawNonce) => CredencialNativaOAuth(
          idToken: _construirJwtComNonce('sub-apple', rawNonce),
          nonce: rawNonce,
          nomeExibicao: 'Escalador Apple',
        ),
      );
      final cliente = ClienteSupabaseAutenticacao(
        clienteHttp: clienteHttp,
        obterUrlSupabase: () => urlBase,
        autenticadorNativo: fakeNativo,
      );

      final resApple = await cliente.autenticarAppleOAuth(
        autorIdPublicoLocal: idPublicoLocal,
        anonKey: anonKey,
      );
      expect(resApple.userId, equals('uuid-apple-nativo'));
      expect(resApple.nomeExibicao, equals('Escalador Apple'));
      expect(fakeNativo.ultimoRawNonceApple, isNotEmpty);

      fakeNativo.geradorApple = (_) =>
          const CredencialNativaOAuth(cancelado: true);
      await expectLater(
        () => cliente.autenticarAppleOAuth(
          autorIdPublicoLocal: idPublicoLocal,
          anonKey: anonKey,
        ),
        throwsA(isA<ExcecaoAutenticacaoCancelada>()),
      );

      for (final gerador in <CredencialNativaOAuth? Function(String)>[
        (_) => null,
        (_) => const CredencialNativaOAuth(erroNativo: 'AuthorizationError 1000'),
        (_) => const CredencialNativaOAuth(idToken: 'token-apple-sem-nonce'),
      ]) {
        fakeNativo.geradorApple = gerador;
        await expectLater(
          () => cliente.autenticarAppleOAuth(
            autorIdPublicoLocal: idPublicoLocal,
            anonKey: anonKey,
          ),
          throwsA(
            isA<ExcecaoAutenticacao>().having(
              (e) => e.ehErroUsuario,
              'ehErroUsuario',
              isFalse,
            ),
          ),
        );
      }

      desabilitarProvedor = true;
      fakeNativo.geradorApple = (rawNonce) => CredencialNativaOAuth(
        idToken: _construirJwtComNonce('sub-apple', rawNonce),
      );
      await expectLater(
        () => cliente.autenticarAppleOAuth(
          autorIdPublicoLocal: idPublicoLocal,
          anonKey: anonKey,
        ),
        throwsA(
          isA<ExcecaoAutenticacao>()
              .having((e) => e.codigoStatusHttp, 'codigoStatusHttp', 400)
              .having((e) => e.ehErroUsuario, 'ehErroUsuario', isFalse),
        ),
      );
    });

    test('sincronizarPerfilAtualizado roteia para serving.arestaclimb.com em produção, loopback local em Smoke CI e obterUrlMidiaPerfil customizado', () async {
      final padrao = ClienteSupabaseAutenticacao();
      expect(padrao, isNotNull);

      final hostsMidia = <String>[];
      final clienteHttp = ClienteHttpAresta.paraTestes(
        ClienteHttpFake.comRequisicao((request) async {
          if (request.url.path == '/api/v1/perfil/midia/avatar.webp') {
            hostsMidia.add(request.url.origin);
            return http.Response(
              jsonEncode({
                'autor_id_publico': idPublicoLocal,
                'avatar_url':
                    'https://serving.arestaclimb.com/perfil/$idPublicoLocal/avatar.webp?v=$hashValido',
                'sha256': hashValido,
                'tamanho_bytes': 12,
              }),
              200,
            );
          }
          return http.Response('{}', 200);
        }),
      );

      final bytesWebp = Uint8List.fromList([
        0x52, 0x49, 0x46, 0x46, 0x10, 0x00, 0x00, 0x00,
        0x57, 0x45, 0x42, 0x50,
      ]);

      // 1. Produção -> serving.arestaclimb.com
      final clienteProd = ClienteSupabaseAutenticacao(
        clienteHttp: clienteHttp,
        obterUrlSupabase: () => urlBase,
      );
      final fotoUrlProd = await clienteProd.sincronizarPerfilAtualizado(
        anonKey: anonKey,
        accessToken: 'jwt-1',
        userId: 'usr-1',
        autorIdPublico: idPublicoLocal,
        nomeFinal: 'Atleta',
        fotoFinal: null,
        bytesFotoWebp: bytesWebp,
      );
      expect(
        fotoUrlProd,
        equals(
          'https://serving.arestaclimb.com/perfil/$idPublicoLocal/avatar.webp?v=$hashValido',
        ),
      );
      expect(hostsMidia.last, equals('https://serving.arestaclimb.com'));

      // 2. Loopback Smoke CI -> reutiliza _baseUrl automaticamente
      final clienteLoopback = ClienteSupabaseAutenticacao(
        clienteHttp: clienteHttp,
        obterUrlSupabase: () => 'http://127.0.0.1:41234',
      );
      await clienteLoopback.sincronizarPerfilAtualizado(
        anonKey: anonKey,
        accessToken: 'jwt-1',
        userId: 'usr-1',
        autorIdPublico: idPublicoLocal,
        nomeFinal: 'Atleta',
        fotoFinal: null,
        bytesFotoWebp: bytesWebp,
      );
      expect(hostsMidia.last, equals('http://127.0.0.1:41234'));

      // 3. obterUrlMidiaPerfil explícito
      final clienteCustom = ClienteSupabaseAutenticacao(
        clienteHttp: clienteHttp,
        obterUrlSupabase: () => urlBase,
        obterUrlMidiaPerfil: () => 'https://midia-teste.arestaclimb.com///',
      );
      await clienteCustom.sincronizarPerfilAtualizado(
        anonKey: anonKey,
        accessToken: 'jwt-1',
        userId: 'usr-1',
        autorIdPublico: idPublicoLocal,
        nomeFinal: 'Atleta',
        fotoFinal: null,
        bytesFotoWebp: bytesWebp,
      );
      expect(hostsMidia.last, equals('https://midia-teste.arestaclimb.com'));
    });

    test('renovarSessaoComRefreshToken e garantirLinhaPerfisSincronizada renovam JWT e reconciliam public.perfis', () async {
      final clienteHttp = ClienteHttpAresta.paraTestes(
        ClienteHttpFake.comRequisicao((request) async {
          if (request.url.path.endsWith('/auth/v1/token') &&
              request.url.queryParameters['grant_type'] == 'refresh_token') {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            if (body['refresh_token'] == 'refresh-invalido') {
              return http.Response(
                jsonEncode({
                  'error_code': 'refresh_token_not_found',
                  'msg': 'Invalid Refresh Token',
                }),
                400,
              );
            }
            return http.Response(
              jsonEncode({
                'access_token': 'jwt-renovado-99',
                if (body['refresh_token'] == 'refresh-rotacionado')
                  'refresh_token': 'refresh-novo-99',
                'user': {
                  'id': 'uuid-usr-99',
                  'user_metadata': <String, dynamic>{},
                },
              }),
              200,
            );
          }
          if (request.url.path.endsWith('/rest/v1/perfis')) {
            if (request.method == 'GET') {
              return http.Response(
                jsonEncode([
                  {
                    'autor_id_publico': 'z9Yx8Wv7Ut6Sr5',
                    'autor_nome_publico': 'Atleta Reconciliado',
                    'avatar_url': null,
                    'clube_associacao': 'CEB',
                  },
                ]),
                200,
              );
            }
            return http.Response('[]', 201);
          }
          return http.Response('{}', 404);
        }),
      );

      final cliente = ClienteSupabaseAutenticacao(
        clienteHttp: clienteHttp,
        obterUrlSupabase: () => urlBase,
      );

      final renovadoRotacionado = await cliente.renovarSessaoComRefreshToken(
        refreshToken: '  refresh-rotacionado  ',
        autorIdPublicoLocal: idPublicoLocal,
        nomeFallback: 'Fallback',
        anonKey: anonKey,
      );
      expect(renovadoRotacionado.accessToken, 'jwt-renovado-99');
      expect(renovadoRotacionado.refreshToken, 'refresh-novo-99');
      expect(renovadoRotacionado.autorIdPublicoRemoto, 'z9Yx8Wv7Ut6Sr5');
      expect(renovadoRotacionado.clubeAssociacao, 'CEB');
      expect(renovadoRotacionado.perfilExisteNoServidor, isTrue);

      final renovadoMantido = await cliente.renovarSessaoComRefreshToken(
        refreshToken: 'refresh-sem-rotacao',
        autorIdPublicoLocal: idPublicoLocal,
        nomeFallback: 'Fallback',
        anonKey: anonKey,
      );
      expect(renovadoMantido.refreshToken, 'refresh-sem-rotacao');

      await expectLater(
        () => cliente.renovarSessaoComRefreshToken(
          refreshToken: 'refresh-invalido',
          autorIdPublicoLocal: idPublicoLocal,
          nomeFallback: 'Fallback',
          anonKey: anonKey,
        ),
        throwsA(
          isA<ExcecaoAutenticacao>()
              .having((e) => e.codigoStatusHttp, 'codigoStatusHttp', 400)
              .having((e) => e.codigoErroServidor, 'codigoErroServidor', 'refresh_token_not_found')
              .having((e) => e.sessaoRevogada, 'sessaoRevogada', isTrue)
              .having((e) => e.ehErroUsuario, 'ehErroUsuario', isFalse),
        ),
      );

      final linha = await cliente.garantirLinhaPerfisSincronizada(
        anonKey: anonKey,
        accessToken: 'jwt-renovado-99',
        userId: 'uuid-usr-99',
        autorIdPublico: idPublicoLocal,
        nomePublico: 'Local',
        fotoUrl: null,
      );
      expect(linha.autorIdPublico, 'z9Yx8Wv7Ut6Sr5');
      expect(linha.nomePublico, 'Atleta Reconciliado');
      expect(linha.clubeAssociacao, 'CEB');
    });

    test('agendarExclusaoContaAutenticada, cancelarExclusaoContaAutenticada e encerrarSessaoRemota seguem contratos da PEA-0036', () async {
      final chamadas = <String>[];
      final clienteHttp = ClienteHttpAresta.paraTestes(
        ClienteHttpFake.comRequisicao((request) async {
          chamadas.add('${request.method} ${request.url.path}${request.url.hasQuery ? '?${request.url.query}' : ''}');
          if (request.url.path.endsWith('/rest/v1/rpc/agendar_exclusao_minha_conta')) {
            if (request.headers['Authorization'] == 'Bearer jwt-pt404') {
              return http.Response(jsonEncode({'code': 'PT404', 'message': 'Perfil ausente'}), 404);
            }
            if (request.headers['Authorization'] == 'Bearer jwt-malformado') {
              return http.Response(jsonEncode({'exclusao_agendada_em': 'invalido'}), 200);
            }
            if (request.headers['Authorization'] == 'Bearer jwt-500') {
              return http.Response(jsonEncode({'code': 500, 'error_code': 'internal_error', 'msg': 'Erro'}), 500);
            }
            return http.Response(
              jsonEncode({'exclusao_agendada_em': '2026-12-31T04:15:00Z'}),
              200,
            );
          }
          if (request.url.path.endsWith('/rest/v1/rpc/cancelar_exclusao_minha_conta')) {
            if (request.headers['Authorization'] == 'Bearer jwt-pt404') {
              return http.Response(jsonEncode({'code': 'PT404', 'message': 'Conta purgada'}), 404);
            }
            if (request.headers['Authorization'] == 'Bearer jwt-pgrst202') {
              return http.Response(jsonEncode({'code': 'PGRST202', 'message': 'Funcao ausente'}), 404);
            }
            if (request.headers['Authorization'] == 'Bearer jwt-401') {
              return http.Response(jsonEncode({'code': 401, 'error_code': 'bad_jwt', 'msg': 'JWT'}), 401);
            }
            return http.Response('', 204);
          }
          if (request.url.path.endsWith('/auth/v1/logout')) {
            if (request.headers['Authorization'] == 'Bearer jwt-500') {
              return http.Response(jsonEncode({'error': 'server_error'}), 500);
            }
            return http.Response('', 204);
          }
          return http.Response('{}', 200);
        }),
      );

      final cliente = ClienteSupabaseAutenticacao(
        clienteHttp: clienteHttp,
        obterUrlSupabase: () => urlBase,
      );

      // 1. Agendamento retorna DateTime UTC e NÃO chama DELETE R2
      final data = await cliente.agendarExclusaoContaAutenticada(
        anonKey: anonKey,
        accessToken: 'jwt-valido',
      );
      expect(data, equals(DateTime.utc(2026, 12, 31, 4, 15)));
      expect(chamadas, equals(['POST /rest/v1/rpc/agendar_exclusao_minha_conta']));

      await expectLater(
        () => cliente.agendarExclusaoContaAutenticada(anonKey: anonKey, accessToken: 'jwt-pt404'),
        throwsA(
          isA<ExcecaoAutenticacao>()
              .having((e) => e.codigoStatusHttp, 'codigoStatusHttp', 404)
              .having((e) => e.codigoErroServidor, 'codigoErroServidor', 'PT404')
              .having((e) => e.ehErroUsuario, 'ehErroUsuario', isTrue),
        ),
      );
      await expectLater(
        () => cliente.agendarExclusaoContaAutenticada(anonKey: anonKey, accessToken: 'jwt-malformado'),
        throwsA(
          isA<ExcecaoAutenticacao>()
              .having((e) => e.payloadMalformado, 'payloadMalformado', isTrue)
              .having((e) => e.ehErroUsuario, 'ehErroUsuario', isFalse),
        ),
      );
      await expectLater(
        () => cliente.agendarExclusaoContaAutenticada(anonKey: anonKey, accessToken: 'jwt-500'),
        throwsA(
          isA<ExcecaoAutenticacao>()
              .having((e) => e.codigoStatusHttp, 'codigoStatusHttp', 500)
              .having((e) => e.codigoErroServidor, 'codigoErroServidor', 'internal_error'),
        ),
      );

      // 2. Cancelamento distingue 204, PT404, PGRST202 e 401 (com precedência error_code > code String > error)
      await cliente.cancelarExclusaoContaAutenticada(anonKey: anonKey, accessToken: 'jwt-valido');
      await expectLater(
        () => cliente.cancelarExclusaoContaAutenticada(anonKey: anonKey, accessToken: 'jwt-pt404'),
        throwsA(
          isA<ExcecaoAutenticacao>()
              .having((e) => e.codigoStatusHttp, 'codigoStatusHttp', 404)
              .having((e) => e.codigoErroServidor, 'codigoErroServidor', 'PT404')
              .having((e) => e.ehErroUsuario, 'ehErroUsuario', isTrue),
        ),
      );
      await expectLater(
        () => cliente.cancelarExclusaoContaAutenticada(anonKey: anonKey, accessToken: 'jwt-pgrst202'),
        throwsA(
          isA<ExcecaoAutenticacao>()
              .having((e) => e.codigoStatusHttp, 'codigoStatusHttp', 404)
              .having((e) => e.codigoErroServidor, 'codigoErroServidor', 'PGRST202')
              .having((e) => e.ehErroUsuario, 'ehErroUsuario', isFalse),
        ),
      );
      await expectLater(
        () => cliente.cancelarExclusaoContaAutenticada(anonKey: anonKey, accessToken: 'jwt-401'),
        throwsA(
          isA<ExcecaoAutenticacao>()
              .having((e) => e.codigoStatusHttp, 'codigoStatusHttp', 401)
              .having((e) => e.codigoErroServidor, 'codigoErroServidor', 'bad_jwt')
              .having((e) => e.ehErroUsuario, 'ehErroUsuario', isTrue),
        ),
      );

      // 3. Logout envia escopo local/global e falha em 5xx
      chamadas.clear();
      await cliente.encerrarSessaoRemota(
        anonKey: anonKey,
        accessToken: 'jwt-valido',
        escopo: 'global',
      );
      await cliente.encerrarSessaoRemota(
        anonKey: anonKey,
        accessToken: 'jwt-valido',
        escopo: 'local',
      );
      expect(
        chamadas,
        equals([
          'POST /auth/v1/logout?scope=global',
          'POST /auth/v1/logout?scope=local',
        ]),
      );
      await expectLater(
        () => cliente.encerrarSessaoRemota(
          anonKey: anonKey,
          accessToken: 'jwt-500',
          escopo: 'global',
        ),
        throwsA(
          isA<ExcecaoAutenticacao>()
              .having((e) => e.codigoStatusHttp, 'codigoStatusHttp', 500)
              .having((e) => e.codigoErroServidor, 'codigoErroServidor', 'server_error'),
        ),
      );

      // 4. Precedência de extrairCodigoErroServidor e classificação de sessão revogada
      expect(
        ClienteSupabaseAutenticacao.extrairCodigoErroServidor({'code': 400, 'error_code': 'session_not_found', 'error': 'invalid'}),
        equals('session_not_found'),
      );
      expect(
        ClienteSupabaseAutenticacao.extrairCodigoErroServidor({'code': 'PT404'}),
        equals('PT404'),
      );
      expect(
        ClienteSupabaseAutenticacao.extrairCodigoErroServidor({'code': 400, 'error': 'invalid_grant'}),
        equals('invalid_grant'),
      );
      expect(
        ClienteSupabaseAutenticacao.ehSessaoRevogadaServidor(statusCode: 403, codigoErro: 'user_banned'),
        isTrue,
      );
      expect(
        ClienteSupabaseAutenticacao.ehSessaoRevogadaServidor(statusCode: 500, codigoErro: 'internal'),
        isFalse,
      );
    });

    test('encerrarSessaoRemota utiliza scope=local por padrão e codifica parâmetros de query com segurança', () async {
      Uri? uriRecebida;
      final cliente = ClienteSupabaseAutenticacao(
        obterUrlSupabase: () => urlBase,
        clienteHttp: ClienteHttpAresta.paraTestes(
          ClienteHttpFake.comRequisicao((req) async {
            uriRecebida = req.url;
            return http.Response('', 204);
          }),
        ),
      );

      await cliente.encerrarSessaoRemota(
        anonKey: anonKey,
        accessToken: 'jwt-logout',
      );
      expect(uriRecebida?.path, equals('/auth/v1/logout'));
      expect(uriRecebida?.queryParameters['scope'], equals('local'));
    });

    test(
      'não envia Authorization Bearer para chaves não-JWT parciais e rejeita HTTP 300 nos endpoints de autenticação',
      () async {
        final cabecalhosRecebidos = <Map<String, String>>[];
        var statusParaRetornar = 200;
        final cliente = ClienteSupabaseAutenticacao(
          obterUrlSupabase: () => urlBase,
          clienteHttp: ClienteHttpAresta.paraTestes(
            ClienteHttpFake.comRequisicao((req) async {
              cabecalhosRecebidos.add(Map<String, String>.from(req.headers));
              return http.Response('{"msg":"redirect"}', statusParaRetornar);
            }),
          ),
        );

        // Chave que começa com eyJ mas sem 3 partes, e chave com 3 partes sem prefixo eyJ -> sem Authorization
        await cliente.solicitarCodigoOtpEmail(
          email: 'a@b.com',
          anonKey: 'eyJsemtrespartes',
          idiomaPreferido: 'pt-BR',
        );
        await cliente.solicitarCodigoOtpEmail(
          email: 'a@b.com',
          anonKey: 'nao.eh.jwt',
          idiomaPreferido: 'pt-BR',
        );
        expect(cabecalhosRecebidos[0].containsKey('Authorization'), isFalse);
        expect(cabecalhosRecebidos[1].containsKey('Authorization'), isFalse);

        // Fronteira exata HTTP 300 deve ser tratada como erro em todos os endpoints GoTrue
        statusParaRetornar = 300;
        await expectLater(
          () => cliente.solicitarCodigoOtpEmail(
            email: 'a@b.com',
            anonKey: anonKey,
            idiomaPreferido: 'pt-BR',
          ),
          throwsA(
            isA<ExcecaoAutenticacao>()
                .having((e) => e.codigoStatusHttp, 'status', 300),
          ),
        );
        await expectLater(
          () => cliente.verificarCodigoOtpEmail(
            email: 'a@b.com',
            codigo: '123456',
            autorIdPublicoLocal: idPublicoLocal,
            anonKey: anonKey,
          ),
          throwsA(
            isA<ExcecaoAutenticacao>()
                .having((e) => e.codigoStatusHttp, 'status', 300),
          ),
        );
        await expectLater(
          () => cliente.autenticarComIdToken(
            provedor: 'google',
            idToken: 'id-tok',
            autorIdPublicoLocal: idPublicoLocal,
            anonKey: anonKey,
          ),
          throwsA(
            isA<ExcecaoAutenticacao>()
                .having((e) => e.codigoStatusHttp, 'status', 300),
          ),
        );
        await expectLater(
          () => cliente.renovarSessaoComRefreshToken(
            refreshToken: 'ref-tok',
            autorIdPublicoLocal: idPublicoLocal,
            anonKey: anonKey,
          ),
          throwsA(
            isA<ExcecaoAutenticacao>()
                .having((e) => e.codigoStatusHttp, 'status', 300),
          ),
        );
      },
    );
  });
}
