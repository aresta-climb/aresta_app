// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:convert';
import '../../aresta_api/openapi/generated/dart/perfil.dart';
import '../../idioma/tradutor_app.dart';
import '../firebase/remote_config.dart';
import '../http/cliente_http_aresta.dart';
import 'autenticador_nativo.dart';
import 'servico_autenticacao.dart';
import 'sincronizador_perfil_supabase.dart';
import 'tradutor_erros_autenticacao.dart';

/// Cliente modular dedicado à comunicação HTTP sem senha (OTP de 6 dígitos e OIDC in-app `id_token` com `nonce`) com o Supabase GoTrue.
///
/// Isola os protocolos de autenticação do GoTrue (`/auth/v1`), delegando a sincronização
/// de perfil e avatar ao [SincronizadorPerfilSupabase] e a tradução/classificação de erros ao
/// módulo `tradutor_erros_autenticacao.dart`.
class ClienteSupabaseAutenticacao {
  final ClienteHttpAresta _clienteHttp;
  final SincronizadorPerfilSupabase _sincronizadorPerfil;
  final String Function() _obterUrlSupabase;
  final AutenticadorNativo _autenticadorNativo;
  final String _idClienteWebGoogle;
  final String _idClienteIosGoogle;

  /// Cria uma instância de [ClienteSupabaseAutenticacao].
  ClienteSupabaseAutenticacao({
    ClienteHttpAresta? clienteHttp,
    SincronizadorPerfilSupabase? sincronizadorPerfil,
    String Function()? obterUrlSupabase,
    AutenticadorNativo? autenticadorNativo,
    String idClienteWebGoogle =
        AutenticadorNativoCanal.idClienteWebGooglePadrao,
    String idClienteIosGoogle =
        AutenticadorNativoCanal.idClienteIosGooglePadrao,
  }) : _clienteHttp = clienteHttp ?? ClienteHttpAresta.instancia,
       _sincronizadorPerfil =
           sincronizadorPerfil ??
           SincronizadorPerfilSupabase(
             clienteHttp: clienteHttp ?? ClienteHttpAresta.instancia,
           ),
       _obterUrlSupabase =
           obterUrlSupabase ?? (() => RemoteConfigService.instance.supabaseUrl),
       _autenticadorNativo =
           autenticadorNativo ?? AutenticadorNativoCanal.instancia,
       _idClienteWebGoogle = idClienteWebGoogle,
       _idClienteIosGoogle = idClienteIosGoogle;

  String get _baseUrl =>
      _obterUrlSupabase().trim().replaceAll(RegExp(r'/+$'), '');

  /// Monta os cabeçalhos de chamadas públicas do GoTrue (`/auth/v1/otp`, `/verify`, `/token`).
  ///
  /// Chaves opacas `sb_publishable_...` não são JWTs e devem ser enviadas apenas em `apikey`;
  /// o cabeçalho `Authorization: Bearer` só é incluído quando a chave pública é um JWT legado (`eyJ...`).
  static Map<String, String> _cabecalhosPublicosAuth(String anonKey) {
    final chave = anonKey.trim();
    return {
      'apikey': chave,
      if (_ehFormatoJwt(chave)) 'Authorization': 'Bearer $chave',
      'Content-Type': 'application/json',
    };
  }

  static bool _ehFormatoJwt(String valor) =>
      valor.split('.').length == 3 && valor.startsWith('eyJ');

  static Map<String, dynamic> _decodificarJsonSeguro(String corpo) {
    final limpo = corpo.trim();
    if (limpo.isEmpty) {
      return const <String, dynamic>{};
    }
    try {
      final decodificado = jsonDecode(limpo);
      if (decodificado is Map<String, dynamic>) {
        return decodificado;
      }
      return <String, dynamic>{'msg': limpo};
    } catch (_) {
      return <String, dynamic>{'msg': limpo};
    }
  }

  /// Solicita ao Supabase Auth (`/auth/v1/otp`) o envio de um código OTP numérico de 6 dígitos
  /// via Resend SMTP para [email] (criando a conta automaticamente quando inexistente).
  Future<void> solicitarCodigoOtpEmail({
    required String email,
    required String anonKey,
  }) async {
    final baseUrl = _baseUrl;
    final payload = RequisicaoOtpEmailAuth(
      email: email.trim(),
      createUser: true,
    );
    final resposta = await _clienteHttp.post(
      Uri.parse('$baseUrl$rotaSolicitarOtpAuth'),
      headers: _cabecalhosPublicosAuth(anonKey),
      body: jsonEncode(payload.toJson()),
    );

    if (resposta.statusCode < 200 || resposta.statusCode >= 300) {
      final mapa = _decodificarJsonSeguro(resposta.body);
      throw ExcecaoAutenticacao(
        extrairMensagemErroAutenticacao(
          mapa,
          tr(ChaveTexto.authErroEnviarCodigo),
        ),
        codigoStatusHttp: resposta.statusCode,
        ehErroUsuario: ehErroEntradaUsuarioServidor(mapa),
        causaTecnica:
            'HTTP ${resposta.statusCode} $rotaSolicitarOtpAuth: ${resposta.body}',
      );
    }
  }

  /// Valida o código numérico de 6 dígitos [codigo] informado para [email] em `/auth/v1/verify`
  /// (`type: "email"`) e sincroniza os metadados do escalador com `public.perfis`.
  Future<ResultadoProvedorAutenticacao> verificarCodigoOtpEmail({
    required String email,
    required String codigo,
    required String autorIdPublicoLocal,
    required String anonKey,
  }) async {
    final baseUrl = _baseUrl;
    final emailLimpo = email.trim();
    final payload = RequisicaoVerificarOtpEmailAuth(
      type: 'email',
      email: emailLimpo,
      token: codigo.trim(),
    );
    final resposta = await _clienteHttp.post(
      Uri.parse('$baseUrl$rotaVerificarOtpAuth'),
      headers: _cabecalhosPublicosAuth(anonKey),
      body: jsonEncode(payload.toJson()),
    );

    final mapa = _decodificarJsonSeguro(resposta.body);
    if (resposta.statusCode < 200 || resposta.statusCode >= 300) {
      throw ExcecaoAutenticacao(
        extrairMensagemErroAutenticacao(
          mapa,
          tr(ChaveTexto.authSrvCodigoExpirado),
        ),
        codigoStatusHttp: resposta.statusCode,
        ehErroUsuario: ehErroEntradaUsuarioServidor(mapa),
        causaTecnica:
            'HTTP ${resposta.statusCode} $rotaVerificarOtpAuth: ${resposta.body}',
      );
    }

    final accessToken = mapa['access_token'] as String?;
    final refreshToken = mapa['refresh_token'] as String?;
    final usuario = (mapa['user'] as Map<String, dynamic>?) ?? mapa;
    return _sincronizadorPerfil.extrairESincronizarUsuario(
      baseUrl: baseUrl,
      anonKey: anonKey,
      accessToken: accessToken,
      refreshToken: refreshToken,
      usuario: usuario,
      autorIdPublicoLocal: autorIdPublicoLocal,
      nomeFallback: emailLimpo.split('@').first,
    );
  }

  /// Autentica com o Google 100% dentro do aplicativo via `id_token` OIDC com `nonce` SHA-256:
  /// - No Android: `CredentialManager` (`GetGoogleIdOption.setNonce(sha256(rawNonce))`).
  /// - No iOS: `ASWebAuthenticationSession` direto em `accounts.google.com` + `oauth2.googleapis.com/token`.
  Future<ResultadoProvedorAutenticacao> autenticarGoogleOAuth({
    required String autorIdPublicoLocal,
    required String anonKey,
  }) async {
    final rawNonce = gerarRawNonceOidc();
    final credencial = await _autenticadorNativo.solicitarCredencialGoogle(
      rawNonce: rawNonce,
      webClientId: _idClienteWebGoogle,
      iosClientId: _idClienteIosGoogle,
    );
    if (credencial == null) {
      throw ExcecaoAutenticacao(
        tr(ChaveTexto.authErroGoogle),
        ehErroUsuario: false,
        causaTecnica: 'Canal nativo Google retornou nulo',
      );
    }
    if (credencial.cancelado) {
      throw const ExcecaoAutenticacaoCancelada();
    }
    if (credencial.semCredencialDispositivo) {
      throw ExcecaoAutenticacao(
        tr(ChaveTexto.authSemContaGoogleDispositivo),
        ehErroUsuario: false,
        semCredencialDispositivo: true,
        causaTecnica:
            'Canal nativo Google sem conta cadastrada: ${credencial.erroNativo}',
      );
    }
    if (credencial.erroNativo != null) {
      throw ExcecaoAutenticacao(
        tr(ChaveTexto.authErroGoogle),
        ehErroUsuario: false,
        causaTecnica: 'Canal nativo Google: ${credencial.erroNativo}',
      );
    }

    final nonceEsperado = credencial.nonce ?? rawNonce;
    if (!validarNonceNoIdToken(
      idTokenOidc: credencial.idToken!,
      rawNonceEsperado: nonceEsperado,
    )) {
      throw ExcecaoAutenticacao(
        tr(ChaveTexto.authSrvCredencialInvalida),
        ehErroUsuario: false,
        causaTecnica: 'id_token OIDC Google sem claim nonce correspondente',
      );
    }

    return autenticarComIdToken(
      provedor: 'google',
      idToken: credencial.idToken!,
      nonce: nonceEsperado,
      nomeSugeridoNativo: credencial.nomeExibicao,
      fotoSugeridaNativa: credencial.fotoUrl,
      nomeFallback: 'Escalador Google',
      autorIdPublicoLocal: autorIdPublicoLocal,
      anonKey: anonKey,
    );
  }

  /// Autentica com a Apple exclusivamente pelo modal nativo do iOS (`ASAuthorizationAppleIDProvider`
  /// via `grant_type=id_token` com `nonce` SHA-256), sem fallback de navegador externo.
  Future<ResultadoProvedorAutenticacao> autenticarAppleOAuth({
    required String autorIdPublicoLocal,
    required String anonKey,
  }) async {
    final rawNonce = gerarRawNonceOidc();
    final credencial = await _autenticadorNativo.solicitarCredencialApple(
      rawNonce: rawNonce,
    );
    if (credencial == null) {
      throw ExcecaoAutenticacao(
        tr(ChaveTexto.authErroApple),
        ehErroUsuario: false,
        causaTecnica: 'Canal nativo Apple retornou nulo',
      );
    }
    if (credencial.cancelado) {
      throw const ExcecaoAutenticacaoCancelada();
    }
    if (credencial.erroNativo != null) {
      throw ExcecaoAutenticacao(
        tr(ChaveTexto.authErroApple),
        ehErroUsuario: false,
        causaTecnica: 'Canal nativo Apple: ${credencial.erroNativo}',
      );
    }

    final nonceEsperado = credencial.nonce ?? rawNonce;
    if (!validarNonceNoIdToken(
      idTokenOidc: credencial.idToken!,
      rawNonceEsperado: nonceEsperado,
    )) {
      throw ExcecaoAutenticacao(
        tr(ChaveTexto.authSrvCredencialInvalida),
        ehErroUsuario: false,
        causaTecnica: 'id_token OIDC Apple sem claim nonce correspondente',
      );
    }

    return autenticarComIdToken(
      provedor: 'apple',
      idToken: credencial.idToken!,
      nonce: nonceEsperado,
      nomeSugeridoNativo: credencial.nomeExibicao,
      fotoSugeridaNativa: credencial.fotoUrl,
      nomeFallback: 'Escalador Apple',
      autorIdPublicoLocal: autorIdPublicoLocal,
      anonKey: anonKey,
    );
  }

  /// Autentica diretamente no GoTrue (`/auth/v1/token?grant_type=id_token`) utilizando
  /// um `id_token` emitido pelo modal nativo do sistema operacional.
  Future<ResultadoProvedorAutenticacao> autenticarComIdToken({
    required String provedor,
    required String idToken,
    String? nonce,
    String? nomeSugeridoNativo,
    String? fotoSugeridaNativa,
    required String nomeFallback,
    required String autorIdPublicoLocal,
    required String anonKey,
  }) async {
    final baseUrl = _baseUrl;
    final payload = RequisicaoIdTokenOidcAuth(
      provider: provedor,
      idToken: idToken,
      nonce: nonce,
    );
    final resposta = await _clienteHttp.post(
      Uri.parse('$baseUrl$rotaTrocarTokenAuth?grant_type=id_token'),
      headers: _cabecalhosPublicosAuth(anonKey),
      body: jsonEncode(payload.toJson()),
    );

    final mapa = _decodificarJsonSeguro(resposta.body);
    if (resposta.statusCode < 200 || resposta.statusCode >= 300) {
      throw ExcecaoAutenticacao(
        extrairMensagemErroAutenticacao(
          mapa,
          tr(ChaveTexto.authSrvCredencialInvalida),
        ),
        codigoStatusHttp: resposta.statusCode,
        ehErroUsuario: false,
        causaTecnica:
            'HTTP ${resposta.statusCode} $rotaTrocarTokenAuth?grant_type=id_token ($provedor): ${resposta.body}',
      );
    }

    final accessToken = mapa['access_token'] as String?;
    final refreshToken = mapa['refresh_token'] as String?;
    final usuarioBruto = (mapa['user'] as Map<String, dynamic>?) ?? mapa;
    final metadadosAtuais = Map<String, dynamic>.from(
      (usuarioBruto['user_metadata'] as Map<String, dynamic>?) ?? const {},
    );
    if (nomeSugeridoNativo != null && nomeSugeridoNativo.trim().isNotEmpty) {
      metadadosAtuais.putIfAbsent('full_name', () => nomeSugeridoNativo.trim());
    }
    if (fotoSugeridaNativa != null && fotoSugeridaNativa.trim().isNotEmpty) {
      metadadosAtuais.putIfAbsent('avatar_url', () => fotoSugeridaNativa.trim());
    }
    final usuarioEnriquecido = <String, dynamic>{
      ...usuarioBruto,
      'user_metadata': metadadosAtuais,
    };

    return _sincronizadorPerfil.extrairESincronizarUsuario(
      baseUrl: baseUrl,
      anonKey: anonKey,
      accessToken: accessToken,
      refreshToken: refreshToken,
      usuario: usuarioEnriquecido,
      autorIdPublicoLocal: autorIdPublicoLocal,
      nomeFallback: nomeFallback,
    );
  }

  /// Renova a sessão JWT expirada no GoTrue (`/auth/v1/token?grant_type=refresh_token`)
  /// e reconcilia os metadados do escalador em `public.perfis`.
  Future<ResultadoProvedorAutenticacao> renovarSessaoComRefreshToken({
    required String refreshToken,
    required String autorIdPublicoLocal,
    required String nomeFallback,
    required String anonKey,
  }) async {
    final baseUrl = _baseUrl;
    final tokenLimpo = refreshToken.trim();
    final payload = RequisicaoRefreshTokenAuth(refreshToken: tokenLimpo);
    final resposta = await _clienteHttp.post(
      Uri.parse('$baseUrl$rotaTrocarTokenAuth?grant_type=refresh_token'),
      headers: _cabecalhosPublicosAuth(anonKey),
      body: jsonEncode(payload.toJson()),
    );

    final mapa = _decodificarJsonSeguro(resposta.body);
    if (resposta.statusCode < 200 || resposta.statusCode >= 300) {
      throw ExcecaoAutenticacao(
        extrairMensagemErroAutenticacao(
          mapa,
          tr(ChaveTexto.authSrvSessaoExpirada),
        ),
        codigoStatusHttp: resposta.statusCode,
        ehErroUsuario: false,
        causaTecnica:
            'HTTP ${resposta.statusCode} $rotaTrocarTokenAuth?grant_type=refresh_token: ${resposta.body}',
      );
    }

    final novoAccessToken = mapa['access_token'] as String?;
    final novoRefreshToken =
        (mapa['refresh_token'] as String?) ?? tokenLimpo;
    final usuario = (mapa['user'] as Map<String, dynamic>?) ?? mapa;
    return _sincronizadorPerfil.extrairESincronizarUsuario(
      baseUrl: baseUrl,
      anonKey: anonKey,
      accessToken: novoAccessToken,
      refreshToken: novoRefreshToken,
      usuario: usuario,
      autorIdPublicoLocal: autorIdPublicoLocal,
      nomeFallback: nomeFallback,
    );
  }

  /// Garante que a linha do escalador exista em `public.perfis` e devolve a identidade reconciliada.
  Future<({String autorIdPublico, String nomePublico, String? fotoUrl})>
  garantirLinhaPerfisSincronizada({
    required String anonKey,
    required String accessToken,
    required String userId,
    required String autorIdPublico,
    required String nomePublico,
    required String? fotoUrl,
  }) {
    return _sincronizadorPerfil.sincronizarLinhaPerfis(
      baseUrl: _baseUrl,
      anonKey: anonKey,
      accessToken: accessToken,
      userId: userId,
      autorIdPublico: autorIdPublico,
      nomePublico: nomePublico,
      fotoUrl: fotoUrl,
    );
  }

  /// Sincroniza alterações de nome e foto de perfil com o Supabase Storage (`avatars`),
  /// GoTrue (`PUT /auth/v1/user`) e PostgREST (`public.perfis`).
  Future<String?> sincronizarPerfilAtualizado({
    required String anonKey,
    required String accessToken,
    required String userId,
    required String autorIdPublico,
    required String nomeFinal,
    required String? fotoFinal,
  }) {
    return _sincronizadorPerfil.sincronizarPerfilAtualizado(
      baseUrl: _baseUrl,
      anonKey: anonKey,
      accessToken: accessToken,
      userId: userId,
      autorIdPublico: autorIdPublico,
      nomeFinal: nomeFinal,
      fotoFinal: fotoFinal,
    );
  }

  /// Executa a exclusão irreversível da conta autenticada via RPC `public.excluir_minha_conta`
  /// (`SECURITY DEFINER`), removendo avatares no Storage e cascateando `perfis` e `cadenas`.
  Future<void> excluirContaAutenticada({
    required String anonKey,
    required String accessToken,
  }) async {
    final baseUrl = _baseUrl;
    final resposta = await _clienteHttp.post(
      Uri.parse('$baseUrl$rotaExcluirMinhaConta'),
      headers: {
        'apikey': anonKey,
        'Authorization': 'Bearer $accessToken',
        'Content-Type': 'application/json',
      },
      body: '{}',
    );

    if (resposta.statusCode < 200 || resposta.statusCode >= 300) {
      final mapa = _decodificarJsonSeguro(resposta.body);
      throw ExcecaoAutenticacao(
        extrairMensagemErroAutenticacao(
          mapa,
          'Não foi possível excluir a conta neste momento.',
        ),
        codigoStatusHttp: resposta.statusCode,
        ehErroUsuario: false,
        causaTecnica:
            'HTTP ${resposta.statusCode} $rotaExcluirMinhaConta: ${resposta.body}',
      );
    }
  }
}
