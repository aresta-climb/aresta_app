// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:frontend/aresta_api/openapi/generated/dart/identidade_perfil.dart';
import 'package:frontend/aresta_api/openapi/generated/dart/midia_perfil.dart';
import 'package:frontend/aresta_api/openapi/generated/dart/perfil.dart';
import 'package:frontend/services/autenticacao/contrato_servico_autenticacao.dart';
import 'package:http/http.dart' as http;
import 'cliente_http_fake.dart';

/// Biblioteca `test-only` de fronteira HTTP determinística em memória que simula os
/// endpoints oficiais do Supabase GoTrue, PostgREST (`public.perfis`, RPCs de exclusão)
/// e Cloudflare R2 (`/api/v1/perfil/midia/avatar.webp`) sobre [ClienteHttpFake].
///
/// Permite testar 100% da implementação real de [ServicoAutenticacaoLocal],
/// [ClienteSupabaseAutenticacao], [SincronizadorPerfilSupabase] e [CoordenadorExclusaoConta]
/// sem duplicar regras de domínio em Fakes de serviço interno.
class BackendAuthHttpFake {
  /// Código OTP numérico (6 a 8 dígitos) aceito em `POST /auth/v1/verify`.
  String codigoOtpEsperado;

  /// Quando `true`, `GET /rest/v1/perfis` retorna `[]` até o primeiro `POST /rest/v1/perfis`
  /// (simulando 1º login sem perfil remoto confirmado).
  bool simularPrimeiroLoginSemPerfil;

  /// Nome sugerido no `user_metadata` retornado pelo GoTrue no login social (Google/Apple).
  String? nomeSugeridoOAuth;

  /// URL de foto sugerida no `user_metadata` retornado pelo GoTrue no login social.
  String? fotoSugeridaOAuth;

  /// Timestamp UTC de carência de exclusão persistido no banco simulado.
  DateTime? exclusaoAgendadaEm;

  /// Quando `true`, `POST /rest/v1/rpc/cancelar_exclusao_minha_conta` retorna HTTP 404 `PT404`.
  bool simularContaJaPurgada;

  /// Identificador `user_id` retornado pelo GoTrue nas trocas e renovações de token.
  String userIdRemoto;

  /// Identificador público NanoID 14c retornado em `GET /rest/v1/perfis` quando configurado.
  String? autorIdPublicoRemoto;

  /// Nome público persistido em `public.perfis` quando já existe perfil remoto.
  String? nomePublicoRemoto;

  /// Foto pública persistida em `public.perfis`.
  String? avatarUrlRemoto;

  /// Clube/associação persistido em `public.perfis`.
  String? clubeAssociacaoRemoto;

  /// Idioma preferido persistido em `public.perfis`.
  String? idiomaPreferidoRemoto;

  /// Exceções ou falhas HTTP injetáveis por operação da fronteira.
  Object? erroAoSolicitarOtp;
  Object? erroAoVerificarOtp;
  Object? erroNoLoginSocial;
  Object? erroAoConsultarPerfis;
  Object? erroAoRenovarToken;
  Object? erroAoAtualizarPerfil;
  Object? erroAoAgendarExclusaoConta;
  Object? erroAoCancelarExclusaoConta;

  /// Portões assíncronos opcionais (`Completer`) para exercitar corridas e estados de carregamento.
  Completer<void>? bloqueadorSolicitarOtp;
  Completer<void>? bloqueadorVerificarOtp;
  Completer<void>? bloqueadorLoginSocial;
  Completer<void>? bloqueadorAgendarExclusao;
  Completer<void>? bloqueadorCancelarExclusao;
  Completer<void>? bloqueadorUploadAvatar;
  Completer<void>? bloqueadorPerfis;
  Completer<void>? bloqueadorLogout;

  /// Telemetria determinística das requisições recebidas pela fronteira HTTP.
  String? ultimoEmailOtpSolicitado;
  String? ultimoIdiomaOtpSolicitado;
  String? ultimoRedirectToOtpSolicitado;
  final List<String> idiomasOtpSolicitados = <String>[];
  int totalEnviosOtp = 0;
  int totalRenovacoesToken = 0;
  int totalConsultasPerfis = 0;
  int totalSaidas = 0;
  int totalContasAgendadasExclusao = 0;
  int totalExclusoesCanceladas = 0;
  final List<String> idiomasSincronizados = <String>[];

  late final ClienteHttpFake clienteHttp;

  /// Cria um [BackendAuthHttpFake] pronto para injetar em `ClienteHttpAresta.paraTestes(...)`.
  BackendAuthHttpFake({
    this.codigoOtpEsperado = '123456',
    this.simularPrimeiroLoginSemPerfil = false,
    this.nomeSugeridoOAuth,
    this.fotoSugeridaOAuth,
    this.exclusaoAgendadaEm,
    this.simularContaJaPurgada = false,
    this.userIdRemoto = 'usr_fake_google',
    this.autorIdPublicoRemoto,
    this.nomePublicoRemoto,
    this.avatarUrlRemoto,
    this.clubeAssociacaoRemoto,
    this.idiomaPreferidoRemoto = 'pt-BR',
    this.erroAoSolicitarOtp,
    this.erroAoVerificarOtp,
    this.erroNoLoginSocial,
    this.erroAoConsultarPerfis,
    this.erroAoRenovarToken,
    this.erroAoAtualizarPerfil,
    this.erroAoAgendarExclusaoConta,
    this.erroAoCancelarExclusaoConta,
  }) {
    clienteHttp = ClienteHttpFake.comRequisicao(_atenderRequisicao);
  }

  /// Converte um erro configurável em resposta HTTP realista ou relança erro de transporte.
  http.Response _resolverErro(Object erro) {
    if (erro is ExcecaoAutenticacao) {
      final status = erro.codigoStatusHttp ?? (erro.ehErroUsuario ? 400 : 500);
      final msgEfetiva = erro.segundosCooldownServidor != null
          ? 'For security purposes, you can only request this after ${erro.segundosCooldownServidor} seconds.'
          : erro.mensagem;
      final corpo = <String, dynamic>{
        'message': msgEfetiva,
        'msg': msgEfetiva,
        if (erro.codigoErroServidor != null) 'code': erro.codigoErroServidor,
        if (erro.codigoErroServidor != null)
          'error_code': erro.codigoErroServidor,
      };
      return http.Response(
        jsonEncode(corpo),
        status,
        headers: const {'content-type': 'application/json; charset=utf-8'},
      );
    }
    throw erro;
  }

  static http.Response _jsonOk(Object corpo, {int status = 200}) =>
      http.Response(
        jsonEncode(corpo),
        status,
        headers: const {'content-type': 'application/json; charset=utf-8'},
      );

  Future<http.Response> _atenderRequisicao(http.Request request) async {
    final path = request.url.path;
    final method = request.method.toUpperCase();

    // 1. POST /auth/v1/otp
    if (path.endsWith(rotaSolicitarOtpAuth) && method == 'POST') {
      if (bloqueadorSolicitarOtp != null) {
        await bloqueadorSolicitarOtp!.future;
      }
      if (erroAoSolicitarOtp != null) {
        return _resolverErro(erroAoSolicitarOtp!);
      }
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      ultimoEmailOtpSolicitado = (body['email'] as String?)?.trim();
      final redirectToOtp = request.url.queryParameters['redirect_to']?.trim();
      ultimoRedirectToOtpSolicitado =
          (redirectToOtp != null && redirectToOtp.isNotEmpty)
          ? redirectToOtp
          : null;
      final dadosOtp = body['data'];
      if (dadosOtp is Map<String, dynamic>) {
        final idiomaOtp = (dadosOtp['idioma_preferido'] as String?)?.trim();
        if (idiomaOtp != null && idiomaOtp.isNotEmpty) {
          ultimoIdiomaOtpSolicitado = idiomaOtp;
          idiomasOtpSolicitados.add(idiomaOtp);
        }
      }
      totalEnviosOtp++;
      return _jsonOk(<String, dynamic>{});
    }

    // 2. POST /auth/v1/verify
    if (path.endsWith(rotaVerificarOtpAuth) && method == 'POST') {
      if (bloqueadorVerificarOtp != null) {
        await bloqueadorVerificarOtp!.future;
      }
      if (erroAoVerificarOtp != null) {
        return _resolverErro(erroAoVerificarOtp!);
      }
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final email = (body['email'] as String?)?.trim() ?? 'climb@aresta.cc';
      final token = (body['token'] as String?)?.trim() ?? '';
      if (token != codigoOtpEsperado) {
        return _jsonOk(
          const {
            'error_code': 'otp_expired',
            'msg': 'Token has expired or is invalid',
          },
          status: 403,
        );
      }
      if (!simularPrimeiroLoginSemPerfil) {
        nomePublicoRemoto ??= email.split('@').first;
      }
      userIdRemoto = 'usr_fake_otp';
      return _jsonOk({
        'access_token': 'jwt_fake_otp',
        'refresh_token': 'refresh_fake_otp',
        'user': {
          'id': userIdRemoto,
          'email': email,
          'user_metadata': <String, dynamic>{
            if (autorIdPublicoRemoto != null)
              'autor_id_publico': autorIdPublicoRemoto,
            if (ultimoIdiomaOtpSolicitado != null)
              'idioma_preferido': ultimoIdiomaOtpSolicitado,
          },
        },
      });
    }

    // 3. POST /auth/v1/token (id_token ou refresh_token)
    if (path.endsWith(rotaTrocarTokenAuth) && method == 'POST') {
      final grantType = request.url.queryParameters['grant_type'];
      if (grantType == 'id_token') {
        if (bloqueadorLoginSocial != null) {
          await bloqueadorLoginSocial!.future;
        }
        if (erroNoLoginSocial != null) {
          return _resolverErro(erroNoLoginSocial!);
        }
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final provedor = (body['provider'] as String?) ?? 'google';
        final userId = provedor == 'apple'
            ? 'usr_fake_apple'
            : 'usr_fake_google';
        userIdRemoto = userId;
        final nomePadrao = provedor == 'apple'
            ? 'Escalador Apple'
            : 'Escalador Google';
        final nomeFinal = nomeSugeridoOAuth ?? nomePadrao;
        if (!simularPrimeiroLoginSemPerfil) {
          nomePublicoRemoto ??= nomeFinal;
          avatarUrlRemoto ??= fotoSugeridaOAuth;
        }
        return _jsonOk({
          'access_token': 'jwt_$userId',
          'refresh_token': 'refresh_$userId',
          'user': {
            'id': userId,
            'user_metadata': <String, dynamic>{
              'full_name': nomeFinal,
              if (fotoSugeridaOAuth != null) 'avatar_url': fotoSugeridaOAuth,
              if (autorIdPublicoRemoto != null)
                'autor_id_publico': autorIdPublicoRemoto,
            },
          },
        });
      }
      if (grantType == 'refresh_token') {
        if (erroAoRenovarToken != null) {
          return _resolverErro(erroAoRenovarToken!);
        }
        totalRenovacoesToken++;
        return _jsonOk({
          'access_token': 'jwt_renovado_$totalRenovacoesToken',
          'refresh_token': 'refresh_renovado_$totalRenovacoesToken',
          'user': {
            'id': userIdRemoto,
            'user_metadata': <String, dynamic>{
              if (autorIdPublicoRemoto != null)
                'autor_id_publico': autorIdPublicoRemoto,
            },
          },
        });
      }
    }

    // 4. PUT /auth/v1/user
    if (path.endsWith(rotaAtualizarUsuarioAuth) && method == 'PUT') {
      if (erroAoAtualizarPerfil != null) {
        return _resolverErro(erroAoAtualizarPerfil!);
      }
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final data = body['data'] as Map<String, dynamic>? ?? const {};
      if (data['autor_id_publico'] is String) {
        autorIdPublicoRemoto = data['autor_id_publico'] as String;
      }
      if (data['autor_nome_publico'] is String) {
        nomePublicoRemoto = data['autor_nome_publico'] as String;
      }
      return _jsonOk({'id': 'usr_fake', 'user_metadata': data});
    }

    // 5. POST /auth/v1/logout
    if (path.endsWith(rotaEncerrarSessaoAuth) && method == 'POST') {
      if (bloqueadorLogout != null) {
        await bloqueadorLogout!.future;
      }
      totalSaidas++;
      return http.Response('', 204);
    }

    // 6. GET / POST / PATCH /rest/v1/perfis
    if (path.endsWith(rotaConsultarPerfis)) {
      if (bloqueadorPerfis != null) {
        await bloqueadorPerfis!.future;
      }
      if (method == 'GET') {
        totalConsultasPerfis++;
        if (erroAoConsultarPerfis != null) {
          return _resolverErro(erroAoConsultarPerfis!);
        }
        if (simularPrimeiroLoginSemPerfil || simularContaJaPurgada) {
          return _jsonOk(const <dynamic>[]);
        }
        return _jsonOk([
          <String, dynamic>{
            if (autorIdPublicoRemoto != null)
              'autor_id_publico': autorIdPublicoRemoto,
            if (nomePublicoRemoto != null)
              'autor_nome_publico': nomePublicoRemoto,
            'avatar_url': avatarUrlRemoto,
            'clube_associacao': clubeAssociacaoRemoto,
            'exclusao_agendada_em': exclusaoAgendadaEm
                ?.toUtc()
                .toIso8601String(),
            if (idiomaPreferidoRemoto != null)
              'idioma_preferido': idiomaPreferidoRemoto,
          },
        ]);
      }
      if (method == 'POST' || method == 'PATCH') {
        if (erroAoAtualizarPerfil != null) {
          return _resolverErro(erroAoAtualizarPerfil!);
        }
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        simularPrimeiroLoginSemPerfil = false;
        if (body.containsKey('autor_id_publico') &&
            body['autor_id_publico'] is String) {
          autorIdPublicoRemoto = body['autor_id_publico'] as String;
        }
        if (body.containsKey('autor_nome_publico') &&
            body['autor_nome_publico'] is String) {
          nomePublicoRemoto = body['autor_nome_publico'] as String;
        }
        if (body.containsKey('avatar_url')) {
          avatarUrlRemoto = body['avatar_url'] as String?;
        }
        if (body.containsKey('clube_associacao')) {
          clubeAssociacaoRemoto = body['clube_associacao'] as String?;
        }
        if (body.containsKey('idioma_preferido') &&
            body['idioma_preferido'] is String) {
          final idioma = body['idioma_preferido'] as String;
          idiomaPreferidoRemoto = idioma;
          idiomasSincronizados.add(idioma);
        }
        return _jsonOk([
          <String, dynamic>{
            if (autorIdPublicoRemoto != null)
              'autor_id_publico': autorIdPublicoRemoto,
            if (nomePublicoRemoto != null)
              'autor_nome_publico': nomePublicoRemoto,
            'avatar_url': avatarUrlRemoto,
            'clube_associacao': clubeAssociacaoRemoto,
            'exclusao_agendada_em': exclusaoAgendadaEm
                ?.toUtc()
                .toIso8601String(),
            if (idiomaPreferidoRemoto != null)
              'idioma_preferido': idiomaPreferidoRemoto,
          },
        ], status: method == 'POST' ? 201 : 200);
      }
    }

    // 7. POST /rest/v1/rpc/agendar_exclusao_minha_conta
    if (path.endsWith(rotaAgendarExclusaoMinhaConta) && method == 'POST') {
      if (bloqueadorAgendarExclusao != null) {
        await bloqueadorAgendarExclusao!.future;
      }
      if (erroAoAgendarExclusaoConta != null) {
        return _resolverErro(erroAoAgendarExclusaoConta!);
      }
      totalContasAgendadasExclusao++;
      final dataPrevista =
          exclusaoAgendadaEm ??
          DateTime.now().toUtc().add(const Duration(days: 7));
      exclusaoAgendadaEm = dataPrevista;
      return _jsonOk({
        'exclusao_agendada_em': dataPrevista.toUtc().toIso8601String(),
      });
    }

    // 8. POST /rest/v1/rpc/cancelar_exclusao_minha_conta
    if (path.endsWith(rotaCancelarExclusaoMinhaConta) && method == 'POST') {
      if (bloqueadorCancelarExclusao != null) {
        await bloqueadorCancelarExclusao!.future;
      }
      if (erroAoCancelarExclusaoConta != null) {
        return _resolverErro(erroAoCancelarExclusaoConta!);
      }
      if (simularContaJaPurgada) {
        return _jsonOk(
          const {'code': 'PT404', 'message': 'Conta já excluída'},
          status: 404,
        );
      }
      totalExclusoesCanceladas++;
      exclusaoAgendadaEm = null;
      return http.Response('', 204);
    }

    // 9. PUT /api/v1/perfil/midia/avatar.webp e DELETE /api/v1/perfil/midia
    if (path.endsWith(rotaEnviarAvatarMidiaPerfil) && method == 'PUT') {
      if (bloqueadorUploadAvatar != null) {
        await bloqueadorUploadAvatar!.future;
      }
      if (erroAoAtualizarPerfil != null) {
        return _resolverErro(erroAoAtualizarPerfil!);
      }
      final hashHex = sha256.convert(request.bodyBytes).toString();
      final autor = autorIdPublicoRemoto ?? 'p9Qx7Rt4Wm2Vz8';
      final url = construirUrlPublicaMidiaPerfil(
        autor,
        hashHex,
        baseUrl: request.url.origin,
      );
      avatarUrlRemoto = url;
      return _jsonOk({
        'autor_id_publico': autor,
        'avatar_url': url,
        'sha256': hashHex,
        'tamanho_bytes': request.bodyBytes.length,
      });
    }

    if (path.endsWith(rotaRemoverMidiaPerfil) && method == 'DELETE') {
      if (erroAoAtualizarPerfil != null) {
        return _resolverErro(erroAoAtualizarPerfil!);
      }
      avatarUrlRemoto = null;
      return _jsonOk({
        'autor_id_publico': autorIdPublicoRemoto ?? 'p9Qx7Rt4Wm2Vz8',
        'arquivos_removidos': 1,
      });
    }

    return http.Response('Not Found: $method $path', 404);
  }
}
