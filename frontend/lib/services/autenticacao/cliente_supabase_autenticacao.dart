// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import '../../aresta_api/openapi/generated/dart/midia_perfil.dart';
import '../../aresta_api/openapi/generated/dart/perfil.dart';
import '../../idioma/tradutor_app.dart';
import '../firebase/app_logger.dart';
import '../firebase/remote_config.dart';
import '../http/cliente_http_aresta.dart';
import 'autenticador_nativo.dart';
import 'servico_autenticacao.dart';
import 'sincronizador_perfil_supabase.dart';
import 'tradutor_erros_autenticacao.dart';

/// Cliente modular dedicado à comunicação HTTP sem senha (OTP de 6 a 8 dígitos e OIDC in-app `id_token` com `nonce`) com o Supabase GoTrue.
class ClienteSupabaseAutenticacao {
  final ClienteHttpAresta _clienteHttp;
  final SincronizadorPerfilSupabase _sincronizadorPerfil;
  final String Function() _obterUrlSupabase;
  final String Function()? _obterUrlMidiaPerfil;
  final AutenticadorNativo _autenticadorNativo;
  final String _idClienteWebGoogle;
  final String _idClienteIosGoogle;

  /// Cria uma instância de [ClienteSupabaseAutenticacao].
  ClienteSupabaseAutenticacao({
    ClienteHttpAresta? clienteHttp,
    SincronizadorPerfilSupabase? sincronizadorPerfil,
    String Function()? obterUrlSupabase,
    String Function()? obterUrlMidiaPerfil,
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
       _obterUrlMidiaPerfil = obterUrlMidiaPerfil,
       _autenticadorNativo =
           autenticadorNativo ?? AutenticadorNativoCanal.instancia,
       _idClienteWebGoogle = idClienteWebGoogle,
       _idClienteIosGoogle = idClienteIosGoogle;

  String get _baseUrl =>
      _obterUrlSupabase().trim().replaceAll(RegExp(r'/+$'), '');

  String get _urlMidiaPerfil {
    if (_obterUrlMidiaPerfil != null) {
      return _obterUrlMidiaPerfil().trim().replaceAll(RegExp(r'/+$'), '');
    }
    final supa = _baseUrl;
    if (supa.startsWith('http://127.0.0.1') ||
        supa.startsWith('http://10.0.2.2') ||
        supa.startsWith('http://localhost')) {
      return supa;
    }
    return urlServidorPadraoMidiaPerfil;
  }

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

  /// Solicita ao Supabase Auth (`/auth/v1/otp`) o envio de um código OTP numérico de 6 a 8 dígitos.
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
        segundosCooldownServidor: extrairSegundosCooldownServidor(mapa),
        causaTecnica:
            'HTTP ${resposta.statusCode} $rotaSolicitarOtpAuth: ${resposta.body}',
      );
    }
  }

  /// Valida o código numérico de 6 a 8 dígitos [codigo] informado para [email] em `/auth/v1/verify`
  /// (`type: "email"`) e consulta `public.perfis` sem fabricar nome padrão sintético.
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
    );
  }

  /// Autentica com o Google 100% dentro do aplicativo via `id_token` OIDC com `nonce` SHA-256.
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
      autorIdPublicoLocal: autorIdPublicoLocal,
      anonKey: anonKey,
    );
  }

  /// Autentica com a Apple exclusivamente pelo modal nativo do iOS (`ASAuthorizationAppleIDProvider`).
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
      autorIdPublicoLocal: autorIdPublicoLocal,
      anonKey: anonKey,
    );
  }

  /// Autentica diretamente no GoTrue (`/auth/v1/token?grant_type=id_token`).
  Future<ResultadoProvedorAutenticacao> autenticarComIdToken({
    required String provedor,
    required String idToken,
    String? nonce,
    String? nomeSugeridoNativo,
    String? fotoSugeridaNativa,
    String nomeFallback = '',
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

  /// Renova a sessão JWT expirada no GoTrue (`/auth/v1/token?grant_type=refresh_token`).
  Future<ResultadoProvedorAutenticacao> renovarSessaoComRefreshToken({
    required String refreshToken,
    required String autorIdPublicoLocal,
    String nomeFallback = '',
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

  /// Consulta e reconcilia a linha do escalador em `public.perfis`.
  Future<DadosLinhaPerfilRemoto> garantirLinhaPerfisSincronizada({
    required String anonKey,
    required String accessToken,
    required String userId,
    required String autorIdPublico,
    required String nomePublico,
    required String? fotoUrl,
    String? clubeAssociacao,
  }) {
    return _sincronizadorPerfil.consultarLinhaPerfis(
      baseUrl: _baseUrl,
      anonKey: anonKey,
      accessToken: accessToken,
      userId: userId,
      autorIdPublicoSugerido: autorIdPublico,
      nomeSugerido: nomePublico,
      fotoUrlSugerida: fotoUrl,
      clubeSugerido: clubeAssociacao,
    );
  }

  /// Sincroniza alterações de nome, foto e clube com `public.perfis`, Cloudflare R2 e GoTrue.
  Future<({String? fotoUrl, bool confirmadoNoServidor})>
  sincronizarPerfilAtualizado({
    required String anonKey,
    required String accessToken,
    required String userId,
    required String autorIdPublico,
    required String nomeFinal,
    required String? fotoFinal,
    Uint8List? bytesFotoWebp,
    bool removerFoto = false,
    String? clubeFinal,
  }) {
    return _sincronizadorPerfil.sincronizarPerfilAtualizado(
      baseUrl: _baseUrl,
      urlMidiaPerfil: _urlMidiaPerfil,
      anonKey: anonKey,
      accessToken: accessToken,
      userId: userId,
      autorIdPublico: autorIdPublico,
      nomeFinal: nomeFinal,
      fotoFinal: fotoFinal,
      bytesFotoWebp: bytesFotoWebp,
      removerFoto: removerFoto,
      clubeFinal: clubeFinal,
    );
  }

  /// Revoga no servidor a sessão GoTrue ativa (`POST /auth/v1/logout?scope=local`)
  /// usando a rota canônica compilada em `openapi/generated/dart/perfil.dart`.
  ///
  /// Falhas transitórias de rede ou tokens já expirados (`401`/`403`) não bloqueiam
  /// o encerramento local da sessão em campo sem sinal.
  Future<void> encerrarSessaoRemota({
    required String anonKey,
    required String accessToken,
  }) async {
    final uri = Uri.parse(
      '$_baseUrl$rotaEncerrarSessaoAuth',
    ).replace(queryParameters: const {'scope': 'local'});
    try {
      final resposta = await _clienteHttp.post(
        uri,
        headers: {
          'apikey': anonKey.trim(),
          'Authorization': 'Bearer $accessToken',
        },
      );
      if (resposta.statusCode >= 200 && resposta.statusCode < 300) {
        return;
      }
      if (resposta.statusCode == 401 || resposta.statusCode == 403) {
        return;
      }
      throw HttpException(
        'HTTP ${resposta.statusCode} $rotaEncerrarSessaoAuth: ${resposta.body}',
        uri: uri,
      );
    } catch (erro, stackTrace) {
      if (AppLogger.isFalhaConexaoOuTimeout(erro)) {
        AppLogger.instance.logAviso(
          '[Autenticacao] Revogação remota de logout adiada por falta de conexão ($erro)',
        );
      } else {
        AppLogger.instance.logError(
          '[Autenticacao] Falha inesperada ao revogar sessão em $rotaEncerrarSessaoAuth',
          error: erro,
          stackTrace: stackTrace,
        );
      }
    }
  }

  /// Limpa a pasta do usuário no Cloudflare R2 (*Fail-Fast*) quando há perfil remoto confirmado
  /// e em seguida executa a exclusão irreversível da conta via RPC `public.excluir_minha_conta`.
  Future<void> excluirContaAutenticada({
    required String anonKey,
    required String accessToken,
    bool limparMidiaR2 = true,
  }) async {
    if (limparMidiaR2) {
      await _sincronizadorPerfil.removerMidiaPerfilR2(
        urlMidiaPerfil: _urlMidiaPerfil,
        accessToken: accessToken,
      );
    }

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
