// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import '../../aresta_api/openapi/generated/dart/identidade_perfil.dart';
import '../../aresta_api/openapi/generated/dart/midia_perfil.dart';
import '../../aresta_api/openapi/generated/dart/perfil.dart';
import '../../i18n/generated/strings.g.dart';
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

  /// Extrai o código estruturado de erro retornado por GoTrue ou PostgREST.
  static String? extrairCodigoErroServidor(Map<String, dynamic> mapa) =>
      extrairCodigoErroServidorAutenticacao(mapa);

  /// Indica se a resposta de renovação de token sinaliza sessão definitivamente revogada ou purgada.
  static bool ehSessaoRevogadaServidor({
    required int statusCode,
    required String? codigoErro,
  }) => ehSessaoRevogadaServidorAutenticacao(
    statusCode: statusCode,
    codigoErro: codigoErro,
  );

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

  /// Solicita ao Supabase Auth (`/auth/v1/otp`) o envio de um código OTP numérico de 6 a 8 dígitos,
  /// validando em modo Fail-Fast e enviando `data.idioma_preferido` no idioma BCP 47 ativo do app
  /// junto ao parâmetro `redirect_to` canônico do aplicativo móvel (`urlRedirectOtpApp`).
  Future<void> solicitarCodigoOtpEmail({
    required String email,
    required String anonKey,
    required String idiomaPreferido,
  }) async {
    final idiomaNormalizado = normalizarIdiomaPreferido(idiomaPreferido)!;
    final baseUrl = _baseUrl;
    final payload = RequisicaoOtpEmailAuth(
      email: email.trim(),
      createUser: true,
      data: DadosOtpEmailAuth(idiomaPreferido: idiomaNormalizado),
    );
    final uri = Uri.parse(
      '$baseUrl$rotaSolicitarOtpAuth',
    ).replace(queryParameters: {'redirect_to': urlRedirectOtpApp});
    final resposta = await _clienteHttp.post(
      uri,
      headers: _cabecalhosPublicosAuth(anonKey),
      body: jsonEncode(payload.toJson()),
    );

    if (resposta.statusCode < 200 || resposta.statusCode >= 300) {
      final mapa = _decodificarJsonSeguro(resposta.body);
      throw ExcecaoAutenticacao(
        extrairMensagemErroAutenticacao(
          mapa,
          t.auth.erroEnviarCodigo,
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
          t.auth.srvCodigoExpirado,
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
      exigirRespostaRemota: true,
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
        t.auth.erroGoogle,
        ehErroUsuario: false,
        causaTecnica: 'Canal nativo Google retornou nulo',
      );
    }
    if (credencial.cancelado) {
      throw const ExcecaoAutenticacaoCancelada();
    }
    if (credencial.semCredencialDispositivo) {
      throw ExcecaoAutenticacao(
        t.auth.semContaGoogleDispositivo,
        ehErroUsuario: false,
        semCredencialDispositivo: true,
        causaTecnica:
            'Canal nativo Google sem conta cadastrada: ${credencial.erroNativo}',
      );
    }
    if (credencial.erroNativo != null) {
      throw ExcecaoAutenticacao(
        t.auth.erroGoogle,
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
        t.auth.srvCredencialInvalida,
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
        t.auth.erroApple,
        ehErroUsuario: false,
        causaTecnica: 'Canal nativo Apple retornou nulo',
      );
    }
    if (credencial.cancelado) {
      throw const ExcecaoAutenticacaoCancelada();
    }
    if (credencial.erroNativo != null) {
      throw ExcecaoAutenticacao(
        t.auth.erroApple,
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
        t.auth.srvCredencialInvalida,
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
          t.auth.srvCredencialInvalida,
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
      exigirRespostaRemota: true,
    );
  }

  /// Renova a sessão JWT expirada no GoTrue (`/auth/v1/token?grant_type=refresh_token`).
  Future<ResultadoProvedorAutenticacao> renovarSessaoComRefreshToken({
    required String refreshToken,
    required String autorIdPublicoLocal,
    String nomeFallback = '',
    required String anonKey,
    DateTime? exclusaoAgendadaEmLocal,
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
      final codigoErro = extrairCodigoErroServidor(mapa);
      throw ExcecaoAutenticacao(
        extrairMensagemErroAutenticacao(
          mapa,
          t.auth.srvSessaoExpirada,
        ),
        codigoStatusHttp: resposta.statusCode,
        codigoErroServidor: codigoErro,
        sessaoRevogada: ehSessaoRevogadaServidor(
          statusCode: resposta.statusCode,
          codigoErro: codigoErro,
        ),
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
      exclusaoAgendadaEmSugerida: exclusaoAgendadaEmLocal,
      exigirRespostaRemota: false,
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
    DateTime? exclusaoAgendadaEmSugerida,
    bool exigirRespostaRemota = false,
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
      exclusaoAgendadaEmSugerida: exclusaoAgendadaEmSugerida,
      exigirRespostaRemota: exigirRespostaRemota,
    );
  }

  /// Realiza upsert *Fail-Fast* na tabela `public.perfis` (usado para atualizar `idioma_preferido` preservando a linha fresca).
  Future<void> upsertLinhaPerfis({
    required String anonKey,
    required String accessToken,
    required String userId,
    required String autorIdPublico,
    required String nomePublico,
    required String? fotoUrl,
    String? clubeAssociacao,
    String? idiomaPreferido,
  }) {
    return _sincronizadorPerfil.upsertLinhaPerfis(
      baseUrl: _baseUrl,
      anonKey: anonKey,
      accessToken: accessToken,
      userId: userId,
      autorIdPublico: autorIdPublico,
      nomePublico: nomePublico,
      fotoUrl: fotoUrl,
      clubeAssociacao: clubeAssociacao,
      idiomaPreferido: idiomaPreferido,
    );
  }

  /// Sincroniza alterações de nome, foto e clube com `public.perfis`, Cloudflare R2 e GoTrue.
  Future<String?> sincronizarPerfilAtualizado({
    required String anonKey,
    required String accessToken,
    required String userId,
    required String autorIdPublico,
    required String nomeFinal,
    required String? fotoFinal,
    Uint8List? bytesFotoWebp,
    bool removerFoto = false,
    String? clubeFinal,
    String? idiomaPreferido,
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
      idiomaPreferido: idiomaPreferido,
    );
  }

  /// Agenda a exclusão definitiva da conta autenticada com carência de 7 dias via RPC
  /// `POST /rest/v1/rpc/agendar_exclusao_minha_conta`, preservando o avatar no R2 durante o prazo.
  Future<DateTime> agendarExclusaoContaAutenticada({
    required String anonKey,
    required String accessToken,
  }) async {
    final baseUrl = _baseUrl;
    final resposta = await _clienteHttp.post(
      Uri.parse('$baseUrl$rotaAgendarExclusaoMinhaConta'),
      headers: {
        'apikey': anonKey,
        'Authorization': 'Bearer $accessToken',
        'Content-Type': 'application/json',
      },
      body: '{}',
    );

    final mapa = _decodificarJsonSeguro(resposta.body);
    if (resposta.statusCode < 200 || resposta.statusCode >= 300) {
      final codigoErro = extrairCodigoErroServidor(mapa);
      final ehPerfilAusente =
          resposta.statusCode == 404 && codigoErro == 'PT404';
      throw ExcecaoAutenticacao(
        ehPerfilAusente
            ? t.perfil.excluirPerfilNaoEncontrado
            : extrairMensagemErroAutenticacao(
                mapa,
                t.perfil.erroExcluirConta,
              ),
        codigoStatusHttp: resposta.statusCode,
        codigoErroServidor: codigoErro,
        ehErroUsuario: ehPerfilAusente,
        causaTecnica:
            'HTTP ${resposta.statusCode} $rotaAgendarExclusaoMinhaConta: ${resposta.body}',
      );
    }

    try {
      final dto = RespostaAgendamentoExclusaoConta.fromJson(mapa);
      final dataUtc = SincronizadorPerfilSupabase.parsearTimestampUtcComFuso(
        dto.exclusaoAgendadaEm,
      );
      if (dataUtc == null) {
        throw const FormatException('exclusao_agendada_em vazio na resposta 2xx.');
      }
      return dataUtc;
    } catch (e) {
      throw ExcecaoAutenticacao(
        t.perfil.erroExcluirConta,
        codigoStatusHttp: resposta.statusCode,
        payloadMalformado: true,
        ehErroUsuario: false,
        causaTecnica:
            'Payload inválido em $rotaAgendarExclusaoMinhaConta: $e (${resposta.body})',
      );
    }
  }

  /// Cancela o agendamento de exclusão de conta dentro da carência de 7 dias via RPC
  /// `POST /rest/v1/rpc/cancelar_exclusao_minha_conta`.
  Future<void> cancelarExclusaoContaAutenticada({
    required String anonKey,
    required String accessToken,
  }) async {
    final baseUrl = _baseUrl;
    final resposta = await _clienteHttp.post(
      Uri.parse('$baseUrl$rotaCancelarExclusaoMinhaConta'),
      headers: {
        'apikey': anonKey,
        'Authorization': 'Bearer $accessToken',
        'Content-Type': 'application/json',
      },
      body: '{}',
    );

    if (resposta.statusCode < 200 || resposta.statusCode >= 300) {
      final mapa = _decodificarJsonSeguro(resposta.body);
      final codigoErro = extrairCodigoErroServidor(mapa);
      final ehContaPurgada =
          resposta.statusCode == 404 && codigoErro == 'PT404';
      final eh401 = resposta.statusCode == 401;
      throw ExcecaoAutenticacao(
        ehContaPurgada
            ? t.perfil.carenciaContaJaExcluida
            : (eh401
                  ? t.perfil.carenciaSessaoExpirada
                  : t.perfil.carenciaErroTecnico),
        codigoStatusHttp: resposta.statusCode,
        codigoErroServidor: codigoErro,
        ehErroUsuario: ehContaPurgada || eh401,
        causaTecnica:
            'HTTP ${resposta.statusCode} $rotaCancelarExclusaoMinhaConta: ${resposta.body}',
      );
    }
  }

  /// Revoga a sessão autenticada no GoTrue (`POST /auth/v1/logout?scope=local|global`).
  Future<void> encerrarSessaoRemota({
    required String anonKey,
    required String accessToken,
    String escopo = 'local',
  }) async {
    final uri = Uri.parse(
      '$_baseUrl$rotaEncerrarSessaoAuth',
    ).replace(queryParameters: {'scope': escopo});
    final resposta = await _clienteHttp.post(
      uri,
      headers: {
        'apikey': anonKey.trim(),
        'Authorization': 'Bearer $accessToken',
        'Content-Type': 'application/json',
      },
      body: '{}',
    );

    if (resposta.statusCode < 200 || resposta.statusCode >= 300) {
      final mapa = _decodificarJsonSeguro(resposta.body);
      final codigoErro = extrairCodigoErroServidor(mapa);
      throw ExcecaoAutenticacao(
        t.auth.srvSessaoExpirada,
        codigoStatusHttp: resposta.statusCode,
        codigoErroServidor: codigoErro,
        ehErroUsuario: false,
        causaTecnica:
            'HTTP ${resposta.statusCode} $rotaEncerrarSessaoAuth?scope=$escopo: ${resposta.body}',
      );
    }
  }
}
