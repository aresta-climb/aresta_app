// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import '../../aresta_api/openapi/generated/dart/identidade_perfil.dart';
import '../../aresta_api/openapi/generated/dart/midia_perfil.dart';
import '../../aresta_api/openapi/generated/dart/perfil.dart';
import '../../i18n/generated/strings.g.dart';
import '../../utils/gerador_uid.dart';
import '../firebase/app_logger.dart';
import '../http/cliente_http_aresta.dart';
import '../midia/seletor_foto_perfil.dart';
import 'servico_autenticacao.dart';

/// Resultado da consulta de identidade em `public.perfis`.
typedef DadosLinhaPerfilRemoto = ({
  String autorIdPublico,
  String nomePublico,
  String? fotoUrl,
  String? clubeAssociacao,
  bool existeNoServidor,
  DateTime? exclusaoAgendadaEm,
  String? idiomaPreferido,
  bool respondeuDoServidor,
});

/// Serviço modular responsável por sincronizar metadados do perfil do escalador
/// com a tabela `public.perfis` (PostgREST), o bucket Cloudflare R2 dedicado `aresta-perfil`
/// (`midia_perfil`) e os metadados de conta no GoTrue (`PUT /auth/v1/user`).
class SincronizadorPerfilSupabase {
  static final RegExp _regexIsoComFuso = RegExp(r'(?:Z|[+-]\d{2}:\d{2})$');

  /// Valida e converte um timestamp ISO-8601 com fuso explícito para UTC.
  static DateTime? parsearTimestampUtcComFuso(dynamic valor) {
    if (valor == null) return null;
    if (valor is! String) {
      throw const FormatException(
        'Timestamp exclusao_agendada_em inválido: esperado String ISO-8601.',
      );
    }
    final aparado = valor.trim();
    if (aparado.isEmpty) return null;
    if (!_regexIsoComFuso.hasMatch(aparado)) {
      throw FormatException(
        'Timestamp exclusao_agendada_em sem fuso horário explícito: $aparado',
      );
    }
    return DateTime.parse(aparado).toUtc();
  }
  final ClienteHttpAresta _clienteHttp;
  final ConversorBytesWebp? _conversorWebpCustomizado;

  /// Cria uma instância de [SincronizadorPerfilSupabase].
  SincronizadorPerfilSupabase({
    ClienteHttpAresta? clienteHttp,
    ConversorBytesWebp? conversorWebp,
  }) : _clienteHttp = clienteHttp ?? ClienteHttpAresta.instancia,
       _conversorWebpCustomizado = conversorWebp;

  Future<Uint8List> _converterBytesParaWebp(Uint8List bytes) {
    final conversor = _conversorWebpCustomizado;
    if (conversor != null) {
      return conversor(bytes);
    }
    return SeletorFotoPerfilNativo.instancia.converterBytesParaWebp(bytes);
  }

  void _registrarFalhaSincronizacao(
    String contexto,
    Object erro,
    StackTrace stackTrace,
  ) {
    if (AppLogger.isFalhaConexaoOuTimeout(erro)) {
      AppLogger.instance.logAviso(
        '$contexto ($erro)',
        origem: 'perfil',
        acao: 'falha_conexao_ou_timeout',
      );
    } else {
      AppLogger.instance.logError(
        contexto,
        error: erro,
        stackTrace: stackTrace,
      );
    }
  }

  /// Extrai os campos de identidade do payload `user` retornado pelo GoTrue e
  /// consulta `public.perfis` sem criar automaticamente linhas com defaults sintéticos.
  ///
  /// Quando [exigirRespostaRemota] é `true` (fluxos de login), qualquer falha de rede,
  /// HTTP ou contrato aborta a operação (fail-closed) sem recorrer ao cache local.
  Future<ResultadoProvedorAutenticacao> extrairESincronizarUsuario({
    required String baseUrl,
    required String anonKey,
    required String? accessToken,
    String? refreshToken,
    required Map<String, dynamic> usuario,
    required String autorIdPublicoLocal,
    String nomeFallback = '',
    DateTime? exclusaoAgendadaEmSugerida,
    bool exigirRespostaRemota = false,
  }) async {
    final userId = usuario['id'].toString();
    final metadados = usuario['user_metadata'] as Map<String, dynamic>?;
    final nomeCandidatoMeta =
        (metadados?['autor_nome_publico'] ??
                metadados?['full_name'] ??
                metadados?['name'])
            as String?;
    var nomeEfetivo =
        (nomeCandidatoMeta != null && nomeCandidatoMeta.trim().isNotEmpty)
        ? nomeCandidatoMeta.trim()
        : nomeFallback.trim();
    var fotoEfetiva =
        (metadados?['foto_url'] ??
                metadados?['avatar_url'] ??
                metadados?['picture'])
            as String?;
    var clubeEfetivo = metadados?['clube_associacao'] as String?;
    var autorIdEfetivo = validarUid(metadados?['autor_id_publico'] as String?)
        ? (metadados!['autor_id_publico'] as String)
        : (validarUid(autorIdPublicoLocal) ? autorIdPublicoLocal : gerarUid());
    var existeNoServidor = false;
    DateTime? exclusaoAgendadaEm = exclusaoAgendadaEmSugerida;
    String? idiomaPreferido;
    var respondeuDoServidor = false;

    if (accessToken != null && accessToken.isNotEmpty) {
      final consultado = await consultarLinhaPerfis(
        baseUrl: baseUrl,
        anonKey: anonKey,
        accessToken: accessToken,
        userId: userId,
        autorIdPublicoSugerido: autorIdEfetivo,
        nomeSugerido: nomeEfetivo,
        fotoUrlSugerida: fotoEfetiva,
        clubeSugerido: clubeEfetivo,
        exclusaoAgendadaEmSugerida: exclusaoAgendadaEmSugerida,
        exigirRespostaRemota: exigirRespostaRemota,
      );
      autorIdEfetivo = consultado.autorIdPublico;
      nomeEfetivo = consultado.nomePublico;
      fotoEfetiva = consultado.fotoUrl;
      clubeEfetivo = consultado.clubeAssociacao;
      existeNoServidor = consultado.existeNoServidor;
      exclusaoAgendadaEm = consultado.exclusaoAgendadaEm;
      idiomaPreferido = consultado.idiomaPreferido;
      respondeuDoServidor = consultado.respondeuDoServidor;
    }

    return ResultadoProvedorAutenticacao(
      userId: userId,
      nomeExibicao: nomeEfetivo.isEmpty ? null : nomeEfetivo,
      fotoUrl: fotoEfetiva,
      clubeAssociacao: clubeEfetivo,
      accessToken: accessToken,
      refreshToken: refreshToken,
      autorIdPublicoRemoto: autorIdEfetivo,
      perfilExisteNoServidor: existeNoServidor,
      exclusaoAgendadaEm: exclusaoAgendadaEm,
      idiomaPreferido: idiomaPreferido,
      respondeuDoServidor: respondeuDoServidor,
    );
  }

  /// Consulta a linha do escalador em `public.perfis` em modo *fail-closed*.
  ///
  /// Erros HTTP (`401`, `403`, `5xx`) e violações de contrato sempre lançam [ExcecaoAutenticacao].
  /// Falhas puras de conectividade/timeout só preservam o estado em cache quando
  /// [exigirRespostaRemota] é `false` (reconciliação/renovação do mesmo `userId`).
  Future<DadosLinhaPerfilRemoto> consultarLinhaPerfis({
    required String baseUrl,
    required String anonKey,
    required String accessToken,
    required String userId,
    required String autorIdPublicoSugerido,
    required String nomeSugerido,
    required String? fotoUrlSugerida,
    String? clubeSugerido,
    DateTime? exclusaoAgendadaEmSugerida,
    bool exigirRespostaRemota = false,
  }) async {
    var idFinal = autorIdPublicoSugerido;
    var nomeFinal = nomeSugerido;
    var fotoFinal = fotoUrlSugerida;
    var clubeFinal = clubeSugerido;
    var existeNoServidor = false;
    DateTime? exclusaoAgendadaEm;
    String? idiomaPreferido;

    final uri = Uri.parse('$baseUrl$rotaConsultarPerfis').replace(
      queryParameters: {
        'user_id': 'eq.$userId',
        'select':
            'autor_id_publico,autor_nome_publico,avatar_url,clube_associacao,exclusao_agendada_em,idioma_preferido',
      },
    );

    final Response consulta;
    try {
      consulta = await _clienteHttp.get(
        uri,
        headers: {
          'apikey': anonKey,
          'Authorization': 'Bearer $accessToken',
        },
      );
    } catch (e, stackTrace) {
      if (AppLogger.isFalhaConexaoOuTimeout(e)) {
        AppLogger.instance.logAviso(
          'Falha de conexão ao consultar public.perfis no Supabase ($e)',
          origem: 'perfil',
          acao: 'consulta_perfil_offline',
        );
        if (exigirRespostaRemota) {
          throw ExcecaoAutenticacao(
            t.auth.semConexao,
            ehErroUsuario: false,
            causaTecnica: 'Falha de rede em GET $rotaConsultarPerfis: $e',
          );
        }
        return (
          autorIdPublico: idFinal,
          nomePublico: nomeFinal,
          fotoUrl: fotoFinal,
          clubeAssociacao: clubeFinal,
          existeNoServidor: false,
          exclusaoAgendadaEm: exclusaoAgendadaEmSugerida,
          idiomaPreferido: null,
          respondeuDoServidor: false,
        );
      }
      AppLogger.instance.logError(
        'Falha inesperada ao consultar public.perfis no Supabase',
        error: e,
        stackTrace: stackTrace,
      );
      throw ExcecaoAutenticacao(
        t.auth.servicoIndisponivel,
        ehErroUsuario: false,
        causaTecnica: 'Erro inesperado em GET $rotaConsultarPerfis: $e',
      );
    }

    if (consulta.statusCode == 401) {
      throw ExcecaoAutenticacao(
        t.auth.srvSessaoExpirada,
        codigoStatusHttp: 401,
        ehErroUsuario: false,
        causaTecnica: 'HTTP 401 $rotaConsultarPerfis: ${consulta.body}',
      );
    }

    if (consulta.statusCode < 200 || consulta.statusCode >= 300) {
      final erroHttp = HttpException(
        'HTTP ${consulta.statusCode}: ${consulta.body}',
        uri: uri,
      );
      AppLogger.instance.logError(
        'Falha HTTP ao consultar public.perfis no Supabase',
        error: erroHttp,
        stackTrace: StackTrace.current,
      );
      throw ExcecaoAutenticacao(
        t.auth.servicoIndisponivel,
        codigoStatusHttp: consulta.statusCode,
        ehErroUsuario: false,
        causaTecnica:
            'HTTP ${consulta.statusCode} $rotaConsultarPerfis: ${consulta.body}',
      );
    }

    try {
      final decodificado = jsonDecode(consulta.body);
      if (decodificado is! List<dynamic>) {
        throw FormatException(
          'Resposta de GET $rotaConsultarPerfis não é uma lista JSON.',
        );
      }
      if (decodificado.isNotEmpty) {
        final linhaBruta = decodificado.first;
        if (linhaBruta is! Map<String, dynamic>) {
          throw FormatException(
            'Item retornado em GET $rotaConsultarPerfis não é um objeto JSON.',
          );
        }
        final idBanco = linhaBruta['autor_id_publico'] as String?;
        final nomeBanco = linhaBruta['autor_nome_publico'] as String?;
        final fotoBanco = linhaBruta['avatar_url'] as String?;
        final clubeBanco = linhaBruta['clube_associacao'] as String?;
        exclusaoAgendadaEm = parsearTimestampUtcComFuso(
          linhaBruta['exclusao_agendada_em'],
        );
        final idiomaBruto = linhaBruta['idioma_preferido'];
        if (idiomaBruto != null && idiomaBruto is! String) {
          throw FormatException(
            'Campo idioma_preferido inválido em GET $rotaConsultarPerfis.',
          );
        }
        idiomaPreferido = (idiomaBruto as String?)?.trim();
        if (idiomaPreferido != null && idiomaPreferido.isEmpty) {
          idiomaPreferido = null;
        }
        if (validarUid(idBanco)) {
          idFinal = idBanco!;
        }
        if (nomeBanco != null && nomeBanco.trim().isNotEmpty) {
          nomeFinal = nomeBanco.trim();
          existeNoServidor = true;
        }
        fotoFinal = (fotoBanco != null && fotoBanco.trim().isNotEmpty)
            ? fotoBanco.trim()
            : null;
        clubeFinal = (clubeBanco != null && clubeBanco.trim().isNotEmpty)
            ? clubeBanco.trim()
            : null;
      }
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        'Payload fora do contrato em GET public.perfis',
        error: e,
        stackTrace: stackTrace,
      );
      throw ExcecaoAutenticacao(
        t.auth.servicoIndisponivel,
        ehErroUsuario: false,
        causaTecnica: 'Payload inválido em GET $rotaConsultarPerfis: $e',
      );
    }

    return (
      autorIdPublico: idFinal,
      nomePublico: nomeFinal,
      fotoUrl: fotoFinal,
      clubeAssociacao: clubeFinal,
      existeNoServidor: existeNoServidor,
      exclusaoAgendadaEm: exclusaoAgendadaEm,
      idiomaPreferido: idiomaPreferido,
      respondeuDoServidor: true,
    );
  }

  /// Sincroniza alterações confirmadas de perfil com `public.perfis` (PostgREST),
  /// Cloudflare R2 (`PUT /api/v1/perfil/midia/avatar.webp` ou `DELETE /api/v1/perfil/midia`)
  /// e GoTrue (`PUT /auth/v1/user`), falhando explicitamente caso `public.perfis` não confirme.
  Future<String?> sincronizarPerfilAtualizado({
    required String baseUrl,
    String urlMidiaPerfil = urlServidorPadraoMidiaPerfil,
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
  }) async {
    final baseMidia = urlMidiaPerfil.trim().replaceAll(RegExp(r'/+$'), '');
    final enderecoExistente = !removerFoto && fotoFinal != null
        ? extrairEnderecoMidiaPerfilDeUrl(fotoFinal, baseUrl: baseMidia)
        : null;
    final fotoJaNoR2 =
        enderecoExistente != null &&
        enderecoExistente.autorIdPublico == autorIdPublico;
    var urlFotoResolvida = removerFoto
        ? null
        : (fotoJaNoR2 ? fotoFinal!.trim() : null);

    // 1. Grava primeiro a linha em public.perfis garantindo posse sob RLS para o Worker R2
    await upsertLinhaPerfis(
      baseUrl: baseUrl,
      anonKey: anonKey,
      accessToken: accessToken,
      userId: userId,
      autorIdPublico: autorIdPublico,
      nomePublico: nomeFinal,
      fotoUrl: urlFotoResolvida,
      clubeAssociacao: clubeFinal,
      idiomaPreferido: idiomaPreferido,
    );

    // 2. Processa remoção ou upload da foto 512x512 WebP no Cloudflare R2
    if (removerFoto) {
      await removerMidiaPerfilR2(
        urlMidiaPerfil: baseMidia,
        accessToken: accessToken,
      );
      urlFotoResolvida = null;
    } else {
      var bytesParaUpload = bytesFotoWebp;
      if (bytesParaUpload == null &&
          fotoFinal != null &&
          fotoFinal.startsWith('data:image/')) {
        final indiceVirgula = fotoFinal.indexOf(',');
        if (indiceVirgula != -1) {
          try {
            final decodificados = base64Decode(
              fotoFinal.substring(indiceVirgula + 1),
            );
            bytesParaUpload = await _converterBytesParaWebp(decodificados);
          } catch (_) {
            urlFotoResolvida = fotoFinal;
          }
        } else {
          urlFotoResolvida = fotoFinal;
        }
      } else if (bytesParaUpload == null &&
          fotoFinal != null &&
          !fotoJaNoR2 &&
          (fotoFinal.startsWith('http://') ||
              fotoFinal.startsWith('https://'))) {
        bytesParaUpload = await _baixarEConverterFotoExternaOAuth(fotoFinal);
      }

      if (bytesParaUpload != null && bytesParaUpload.isNotEmpty) {
        final urlR2 = await enviarAvatarParaR2(
          urlMidiaPerfil: baseMidia,
          accessToken: accessToken,
          bytesWebp: bytesParaUpload,
        );
        if (urlR2 != null) {
          urlFotoResolvida = urlR2;
          await upsertLinhaPerfis(
            baseUrl: baseUrl,
            anonKey: anonKey,
            accessToken: accessToken,
            userId: userId,
            autorIdPublico: autorIdPublico,
            nomePublico: nomeFinal,
            fotoUrl: urlFotoResolvida,
            clubeAssociacao: clubeFinal,
          );
        } else if (fotoFinal != null && fotoFinal.startsWith('data:image/')) {
          urlFotoResolvida = fotoFinal;
        }
      }
    }

    // 3. Sincroniza metadados no Supabase Auth (GoTrue)
    await atualizarMetadadosAuthUsuario(
      baseUrl: baseUrl,
      anonKey: anonKey,
      accessToken: accessToken,
      autorIdPublico: autorIdPublico,
      nomePublico: nomeFinal,
      fotoUrl: urlFotoResolvida,
      clubeAssociacao: clubeFinal,
    );

    return urlFotoResolvida;
  }

  Future<Uint8List?> _baixarEConverterFotoExternaOAuth(String urlExterna) async {
    try {
      final resp = await _clienteHttp.get(Uri.parse(urlExterna.trim()));
      if (resp.statusCode >= 200 &&
          resp.statusCode < 300 &&
          resp.bodyBytes.isNotEmpty) {
        return await _converterBytesParaWebp(resp.bodyBytes);
      }
    } catch (e, stackTrace) {
      _registrarFalhaSincronizacao(
        'Falha ao baixar foto sugerida pelo provedor OAuth',
        e,
        stackTrace,
      );
    }
    return null;
  }

  /// Envia os bytes WebP (`512x512`, `<= 512 KB`) ao endpoint autenticado do Cloudflare R2.
  Future<String?> enviarAvatarParaR2({
    String urlMidiaPerfil = urlServidorPadraoMidiaPerfil,
    required String accessToken,
    required Uint8List bytesWebp,
  }) async {
    final baseMidia = urlMidiaPerfil.trim().replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.parse('$baseMidia$rotaEnviarAvatarMidiaPerfil');
    try {
      final reqPut = Request('PUT', uri)
        ..headers.addAll({
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'image/webp',
        })
        ..bodyBytes = bytesWebp;
      final resposta = await _clienteHttp.send(reqPut);
      final corpo = await resposta.stream.bytesToString();
      if (resposta.statusCode >= 200 && resposta.statusCode < 300) {
        final json = jsonDecode(corpo) as Map<String, dynamic>;
        return RespostaUploadMidiaPerfil.fromJson(json).avatarUrl;
      }
      throw HttpException('HTTP ${resposta.statusCode}: $corpo', uri: uri);
    } catch (e, stackTrace) {
      _registrarFalhaSincronizacao(
        'Falha ao enviar avatar WebP para o Cloudflare R2',
        e,
        stackTrace,
      );
    }
    return null;
  }

  /// Remove de forma *Fail-Fast* toda a pasta `{autor_id_publico}/*` no bucket Cloudflare R2 `aresta-perfil`.
  Future<void> removerMidiaPerfilR2({
    String urlMidiaPerfil = urlServidorPadraoMidiaPerfil,
    required String accessToken,
  }) async {
    final baseMidia = urlMidiaPerfil.trim().replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.parse('$baseMidia$rotaRemoverMidiaPerfil');
    final reqDel = Request('DELETE', uri)
      ..headers['Authorization'] = 'Bearer $accessToken';
    final resposta = await _clienteHttp.send(reqDel);
    final corpo = await resposta.stream.bytesToString();
    if (resposta.statusCode < 200 || resposta.statusCode >= 300) {
      throw ExcecaoAutenticacao(
        'Não foi possível limpar a foto de perfil na nuvem.',
        codigoStatusHttp: resposta.statusCode,
        ehErroUsuario: false,
        causaTecnica:
            'HTTP ${resposta.statusCode} $rotaRemoverMidiaPerfil: $corpo',
      );
    }
  }

  /// Atualiza os metadados públicos do usuário (`user_metadata`) no GoTrue (`PUT /auth/v1/user`).
  Future<void> atualizarMetadadosAuthUsuario({
    required String baseUrl,
    required String anonKey,
    required String accessToken,
    required String autorIdPublico,
    required String nomePublico,
    required String? fotoUrl,
    String? clubeAssociacao,
  }) async {
    final uri = Uri.parse('$baseUrl$rotaAtualizarUsuarioAuth');
    try {
      final payload = RequisicaoAtualizarUsuarioAuth(
        data: MetadadosUsuarioAuth(
          autorIdPublico: autorIdPublico,
          autorNomePublico: nomePublico,
          avatarUrl: fotoUrl,
          clubeAssociacao: clubeAssociacao,
        ),
      );
      final mapaPayload = <String, dynamic>{
        'data': <String, dynamic>{
          ...payload.data.toJson(),
          'avatar_url': fotoUrl,
          'clube_associacao': clubeAssociacao,
        },
      };
      final reqPut = Request('PUT', uri)
        ..headers.addAll({
          'apikey': anonKey,
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        })
        ..body = jsonEncode(mapaPayload);
      final resposta = await _clienteHttp.send(reqPut);
      final corpo = await resposta.stream.bytesToString();
      if (resposta.statusCode < 200 || resposta.statusCode >= 300) {
        throw HttpException('HTTP ${resposta.statusCode}: $corpo', uri: uri);
      }
    } catch (e, stackTrace) {
      _registrarFalhaSincronizacao(
        'Falha ao atualizar metadados do usuário no Supabase Auth',
        e,
        stackTrace,
      );
    }
  }

  /// Realiza upsert *Fail-Fast* da linha do escalador na tabela `public.perfis` via PostgREST,
  /// omitindo `idioma_preferido` quando `null` e lançando [ExcecaoAutenticacao] em respostas não-2xx.
  Future<void> upsertLinhaPerfis({
    required String baseUrl,
    required String anonKey,
    required String accessToken,
    required String userId,
    required String autorIdPublico,
    required String nomePublico,
    required String? fotoUrl,
    String? clubeAssociacao,
    String? idiomaPreferido,
  }) async {
    final uri = Uri.parse(
      '$baseUrl$rotaUpsertPerfil',
    ).replace(queryParameters: const {'on_conflict': 'user_id'});
    final payload = LinhaPerfilPublico(
      userId: userId,
      autorIdPublico: autorIdPublico,
      autorNomePublico: nomePublico,
      avatarUrl: fotoUrl,
      clubeAssociacao: clubeAssociacao,
      idiomaPreferido: idiomaPreferido,
    );
    final Response resposta;
    try {
      resposta = await _clienteHttp.post(
        uri,
        headers: {
          'apikey': anonKey,
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
          'Prefer': 'resolution=merge-duplicates',
        },
        body: jsonEncode(payload.toJson()),
      );
    } catch (e, stackTrace) {
      _registrarFalhaSincronizacao(
        'Falha ao realizar upsert em public.perfis no Supabase',
        e,
        stackTrace,
      );
      throw ExcecaoAutenticacao(
        AppLogger.isFalhaConexaoOuTimeout(e)
            ? t.auth.semConexao
            : t.auth.servicoIndisponivel,
        ehErroUsuario: false,
        causaTecnica: 'Falha em POST $rotaUpsertPerfil: $e',
      );
    }

    if (resposta.statusCode < 200 || resposta.statusCode >= 300) {
      final erroHttp = HttpException(
        'HTTP ${resposta.statusCode}: ${resposta.body}',
        uri: uri,
      );
      _registrarFalhaSincronizacao(
        'Falha ao realizar upsert em public.perfis no Supabase',
        erroHttp,
        StackTrace.current,
      );
      throw ExcecaoAutenticacao(
        t.auth.servicoIndisponivel,
        codigoStatusHttp: resposta.statusCode,
        ehErroUsuario: false,
        causaTecnica:
            'HTTP ${resposta.statusCode} $rotaUpsertPerfil: ${resposta.body}',
      );
    }
  }
}
