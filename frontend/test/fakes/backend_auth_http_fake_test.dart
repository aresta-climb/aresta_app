// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/openapi/generated/dart/identidade_perfil.dart';
import 'package:frontend/aresta_api/openapi/generated/dart/midia_perfil.dart';
import 'package:frontend/aresta_api/openapi/generated/dart/perfil.dart';
import 'package:frontend/services/autenticacao/contrato_servico_autenticacao.dart';
import 'backend_auth_http_fake.dart';

void main() {
  group('BackendAuthHttpFake', () {
    const base = 'https://yzkhiaoqtxvvcyyuwmqg.supabase.co';
    const midia = urlServidorPadraoMidiaPerfil;

    test('atende OTP, token OIDC/refresh, perfis, exclusão/cancelamento e mídia R2', () async {
      final backend = BackendAuthHttpFake(
        autorIdPublicoRemoto: 'a1B2c3D4e5F6g7',
      );
      final c = backend.clienteHttp;

      final otp = await c.post(
        Uri.parse(
          '$base$rotaSolicitarOtpAuth',
        ).replace(queryParameters: {'redirect_to': urlRedirectOtpApp}),
        body: jsonEncode({
          'email': 'escalador@aresta.cc',
          'data': {'idioma_preferido': 'ar'},
        }),
      );
      expect(otp.statusCode, 200);
      expect(backend.ultimoEmailOtpSolicitado, 'escalador@aresta.cc');
      expect(backend.ultimoIdiomaOtpSolicitado, 'ar');
      expect(backend.ultimoRedirectToOtpSolicitado, urlRedirectOtpApp);
      expect(backend.idiomasOtpSolicitados, ['ar']);
      expect(backend.totalEnviosOtp, 1);

      final verifyErrado = await c.post(
        Uri.parse('$base$rotaVerificarOtpAuth'),
        body: jsonEncode({'email': 'escalador@aresta.cc', 'token': '000000'}),
      );
      expect(verifyErrado.statusCode, 403);

      final verifyOk = await c.post(
        Uri.parse('$base$rotaVerificarOtpAuth'),
        body: jsonEncode({'email': 'escalador@aresta.cc', 'token': '123456'}),
      );
      expect(verifyOk.statusCode, 200);
      final metaVerify =
          (jsonDecode(verifyOk.body)['user'] as Map<String, dynamic>)['user_metadata']
              as Map<String, dynamic>;
      expect(metaVerify['idioma_preferido'], 'ar');

      final social = await c.post(
        Uri.parse('$base$rotaTrocarTokenAuth?grant_type=id_token'),
        body: jsonEncode({'provider': 'google', 'id_token': 'tok'}),
      );
      expect(social.statusCode, 200);

      final refresh = await c.post(
        Uri.parse('$base$rotaTrocarTokenAuth?grant_type=refresh_token'),
        body: jsonEncode({'refresh_token': 'r1'}),
      );
      expect(refresh.statusCode, 200);
      expect(backend.totalRenovacoesToken, 1);

      final upsert = await c.post(
        Uri.parse('$base$rotaConsultarPerfis'),
        body: jsonEncode({
          'autor_nome_publico': 'Ana',
          'idioma_preferido': 'pt-BR',
        }),
      );
      expect(upsert.statusCode, 201);
      expect(backend.idiomasSincronizados, ['pt-BR']);

      final upload = await c.put(
        Uri.parse('$midia$rotaEnviarAvatarMidiaPerfil'),
        body: const [1, 2, 3, 4],
      );
      expect(upload.statusCode, 200);
      final avatarUrlPadrao = jsonDecode(upload.body)['avatar_url'] as String;
      expect(
        avatarUrlPadrao,
        startsWith('https://perfil.arestaclimb.com/a1B2c3D4e5F6g7/avatar.webp?v='),
      );
      expect(avatarUrlPadrao, isNot(contains('/perfil/')));

      // Origem customizada/loopback é preservada fielmente pelo Fake
      final uploadLoopback = await c.put(
        Uri.parse('http://127.0.0.1:41234$rotaEnviarAvatarMidiaPerfil'),
        body: const [1, 2, 3, 4],
      );
      expect(uploadLoopback.statusCode, 200);
      expect(
        jsonDecode(uploadLoopback.body)['avatar_url'],
        startsWith('http://127.0.0.1:41234/a1B2c3D4e5F6g7/avatar.webp?v='),
      );

      final remocao = await c.delete(
        Uri.parse('$midia$rotaRemoverMidiaPerfil'),
      );
      expect(remocao.statusCode, 200);
      expect(backend.avatarUrlRemoto, isNull);

      final agendar = await c.post(
        Uri.parse('$base$rotaAgendarExclusaoMinhaConta'),
      );
      expect(agendar.statusCode, 200);
      expect(backend.totalContasAgendadasExclusao, 1);

      final cancelar = await c.post(
        Uri.parse('$base$rotaCancelarExclusaoMinhaConta'),
      );
      expect(cancelar.statusCode, 204);
      expect(backend.totalExclusoesCanceladas, 1);

      backend.simularContaJaPurgada = true;
      final purgada = await c.post(
        Uri.parse('$base$rotaCancelarExclusaoMinhaConta'),
      );
      expect(purgada.statusCode, 404);
      expect(jsonDecode(purgada.body)['code'], 'PT404');
    });

    test('converte ExcecaoAutenticacao configurada em resposta HTTP correspondente', () async {
      final backend = BackendAuthHttpFake(
        erroAoSolicitarOtp: const ExcecaoAutenticacao(
          'Rate limit',
          codigoStatusHttp: 429,
          codigoErroServidor: 'over_email_send_rate_limit',
          segundosCooldownServidor: 45,
        ),
      );
      final resp = await backend.clienteHttp.post(
        Uri.parse('$base$rotaSolicitarOtpAuth'),
        body: jsonEncode({'email': 'a@b.com'}),
      );
      expect(resp.statusCode, 429);
      expect(jsonDecode(resp.body)['error_code'], 'over_email_send_rate_limit');
      expect(jsonDecode(resp.body)['msg'], contains('45 seconds'));

      final consultaPerfis = await backend.clienteHttp.get(
        Uri.parse('$base$rotaConsultarPerfis?select=*'),
      );
      expect(consultaPerfis.statusCode, 200);
      expect(backend.totalConsultasPerfis, 1);

      final bloq = Completer<void>();
      backend.bloqueadorLogout = bloq;
      var logoutConcluiu = false;
      final futuroLogout = backend.clienteHttp
          .post(Uri.parse('$base$rotaEncerrarSessaoAuth'))
          .then((r) {
            logoutConcluiu = true;
            return r;
          });
      await Future<void>.delayed(Duration.zero);
      expect(logoutConcluiu, isFalse);
      bloq.complete();
      expect((await futuroLogout).statusCode, 204);
      expect(backend.totalSaidas, 1);
    });
  });
}
