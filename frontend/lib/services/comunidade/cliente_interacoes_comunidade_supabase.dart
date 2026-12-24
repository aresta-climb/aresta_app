// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'dart:io';
import '../../aresta_api/openapi/generated/dart/interacoes_comunidade.dart';
import '../../data/modelos/interacao_via.dart';
import '../../data/modelos/item_fila_interacao.dart';
import '../firebase/app_logger.dart';
import '../firebase/remote_config.dart';
import '../http/cliente_http_aresta.dart';

/// Exceção tipada de transporte da tabela `public.interacoes_comunidade`, expondo
/// [codigoStatusHttp] para distinguir expiração de JWT (`401`), violação de RLS (`403`)
/// e falhas transitórias.
class ExcecaoHttpInteracoesComunidade
    implements HttpException, ExcecaoComStatusHttp {
  /// Código de status HTTP retornado pelo PostgREST.
  @override
  final int codigoStatusHttp;

  @override
  final String message;

  @override
  final Uri? uri;

  /// Cria uma instância imutável de [ExcecaoHttpInteracoesComunidade].
  const ExcecaoHttpInteracoesComunidade({
    required this.codigoStatusHttp,
    required this.message,
    this.uri,
  });

  @override
  String toString() =>
      'ExcecaoHttpInteracoesComunidade($codigoStatusHttp): $message';
}

/// Contrato de comunicação HTTP autenticada com a tabela `public.interacoes_comunidade` (PostgREST).
///
/// Toda leitura pública da comunidade ocorre exclusivamente via `dinamico.arestaclimb.com`
/// (`ComunidadePico` Protobuf). Este cliente realiza apenas escritas autenticadas e a leitura
/// restrita ao titular autenticado para *"Meus Alertas"* na Caderneta.
abstract interface class ClienteInteracoesComunidade {
  /// Consulta via JWT autenticado as linhas da tabela `public.interacoes_comunidade`
  /// visíveis ao titular sob RLS (próprias linhas + confirmações em alertas próprios).
  Future<List<ItemFilaInteracao>> buscarInteracoesRelacionadasAoAutor({
    required String accessToken,
  });

  /// Insere um novo evento em `public.interacoes_comunidade` autenticado pelo perfil do escalador.
  Future<void> inserirInteracao(
    ItemFilaInteracao item, {
    String? accessToken,
  });

  /// Atualiza o texto de um `COMENTARIO` pertencente a [autorIdPublico] sob RLS.
  Future<void> atualizarComentario({
    required String comentarioId,
    required String autorIdPublico,
    required String novoTexto,
    String? accessToken,
  });

  /// Exclui permanentemente um `COMENTARIO` pertencente a [autorIdPublico] sob RLS.
  Future<void> excluirComentario({
    required String comentarioId,
    required String autorIdPublico,
    String? accessToken,
  });

  /// Atualiza a categoria e/ou o detalhe de um `ALERTA_SEGURANCA` pertencente a [autorIdPublico].
  Future<void> atualizarAlerta({
    required String alertaAlvoUid,
    required String autorIdPublico,
    required CategoriaAlertaSeguranca categoria,
    String? detalhe,
    String? accessToken,
  });

  /// Exclui permanentemente um `ALERTA_SEGURANCA` pertencente a [autorIdPublico] sob RLS.
  Future<void> excluirAlerta({
    required String alertaAlvoUid,
    required String autorIdPublico,
    String? accessToken,
  });
}

/// Implementação de produção de [ClienteInteracoesComunidade] apoiada em [ClienteHttpAresta].
class ClienteInteracoesComunidadeSupabase
    implements ClienteInteracoesComunidade {
  final ClienteHttpAresta _clienteHttp;
  final String Function() _resolvedorBaseUrl;
  final String Function() _resolvedorAnonKey;

  /// Cria uma instância de [ClienteInteracoesComunidadeSupabase].
  ClienteInteracoesComunidadeSupabase({
    ClienteHttpAresta? clienteHttp,
    String Function()? resolvedorBaseUrl,
    String Function()? resolvedorAnonKey,
  }) : _clienteHttp = clienteHttp ?? ClienteHttpAresta.instancia,
       _resolvedorBaseUrl =
           resolvedorBaseUrl ?? (() => RemoteConfigService.instance.supabaseUrl),
       _resolvedorAnonKey =
           resolvedorAnonKey ??
           (() => RemoteConfigService.instance.supabaseAnonKey);

  String get _baseUrl =>
      _resolvedorBaseUrl().trim().replaceAll(RegExp(r'/+$'), '');

  Map<String, String> _construirCabecalhos({
    String? accessToken,
    bool comCorpoJson = false,
  }) {
    final anonKey = _resolvedorAnonKey().trim();
    final tokenAutenticado = accessToken?.trim();
    return <String, String>{
      'apikey': anonKey,
      if (tokenAutenticado != null && tokenAutenticado.isNotEmpty)
        'Authorization': 'Bearer $tokenAutenticado',
      if (comCorpoJson) ...{
        'Content-Type': 'application/json',
        'Prefer': 'return=minimal',
      },
    };
  }

  @override
  Future<List<ItemFilaInteracao>> buscarInteracoesRelacionadasAoAutor({
    required String accessToken,
  }) async {
    final tokenLimpo = accessToken.trim();
    if (tokenLimpo.isEmpty) {
      throw const ExcecaoHttpInteracoesComunidade(
        codigoStatusHttp: 401,
        message:
            'Token JWT autenticado obrigatório para consultar interacoes_comunidade.',
      );
    }

    final uri = Uri.parse(
      '$_baseUrl$rotaListarInteracoesComunidade'
      '?order=criado_em.asc'
      '&select=*',
    );
    final resposta = await _clienteHttp.get(
      uri,
      headers: _construirCabecalhos(accessToken: tokenLimpo),
    );

    if (resposta.statusCode < 200 || resposta.statusCode >= 300) {
      throw ExcecaoHttpInteracoesComunidade(
        codigoStatusHttp: resposta.statusCode,
        message: 'HTTP ${resposta.statusCode}: ${resposta.body}',
        uri: uri,
      );
    }

    final decodificado = jsonDecode(resposta.body) as List<dynamic>;
    return decodificado
        .whereType<Map<String, dynamic>>()
        .map(
          (m) => ItemFilaInteracao.deContrato(
            LinhaInteracaoComunidadePostgrest.fromJson(m),
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<void> inserirInteracao(
    ItemFilaInteracao item, {
    String? accessToken,
  }) async {
    final uri = Uri.parse('$_baseUrl$rotaInserirInteracaoComunidade');
    final incluirUuidProprio = ItemFilaInteracao.ehUuidValido(item.id);
    final dto = item.paraContrato(incluirId: incluirUuidProprio);

    final resposta = await _clienteHttp.post(
      uri,
      headers: _construirCabecalhos(
        accessToken: accessToken,
        comCorpoJson: true,
      ),
      body: jsonEncode(dto.toJson()),
    );

    if (resposta.statusCode < 200 || resposta.statusCode >= 300) {
      throw ExcecaoHttpInteracoesComunidade(
        codigoStatusHttp: resposta.statusCode,
        message: 'HTTP ${resposta.statusCode}: ${resposta.body}',
        uri: uri,
      );
    }
  }

  @override
  Future<void> atualizarComentario({
    required String comentarioId,
    required String autorIdPublico,
    required String novoTexto,
    String? accessToken,
  }) {
    final uri = Uri.parse(
      '$_baseUrl$rotaAtualizarInteracaoComunidade'
      '?id=eq.${Uri.encodeQueryComponent(comentarioId.trim())}'
      '&autor_id_publico=eq.${Uri.encodeQueryComponent(autorIdPublico.trim())}'
      '&tipo=eq.COMENTARIO',
    );
    final payload = AtualizacaoComentarioComunidadePostgrest(
      textoComentario: novoTexto.trim(),
    );
    return _enviarMutacaoRest(
      metodo: 'PATCH',
      uri: uri,
      accessToken: accessToken,
      corpoJson: payload.toJson(),
    );
  }

  @override
  Future<void> excluirComentario({
    required String comentarioId,
    required String autorIdPublico,
    String? accessToken,
  }) {
    final uri = Uri.parse(
      '$_baseUrl$rotaExcluirInteracaoComunidade'
      '?id=eq.${Uri.encodeQueryComponent(comentarioId.trim())}'
      '&autor_id_publico=eq.${Uri.encodeQueryComponent(autorIdPublico.trim())}'
      '&tipo=eq.COMENTARIO',
    );
    return _enviarMutacaoRest(
      metodo: 'DELETE',
      uri: uri,
      accessToken: accessToken,
    );
  }

  @override
  Future<void> atualizarAlerta({
    required String alertaAlvoUid,
    required String autorIdPublico,
    required CategoriaAlertaSeguranca categoria,
    String? detalhe,
    String? accessToken,
  }) {
    final uri = Uri.parse(
      '$_baseUrl$rotaAtualizarInteracaoComunidade'
      '?alerta_alvo_uid=eq.${Uri.encodeQueryComponent(alertaAlvoUid.trim())}'
      '&autor_id_publico=eq.${Uri.encodeQueryComponent(autorIdPublico.trim())}'
      '&tipo=eq.ALERTA_SEGURANCA',
    );
    final detalheLimpo = detalhe?.trim();
    final payload = AtualizacaoAlertaComunidadePostgrest(
      categoriaAlerta: categoria.codigoBanco,
      textoComentario:
          (detalheLimpo != null && detalheLimpo.isNotEmpty) ? detalheLimpo : null,
    );
    return _enviarMutacaoRest(
      metodo: 'PATCH',
      uri: uri,
      accessToken: accessToken,
      corpoJson: payload.toJson(),
    );
  }

  @override
  Future<void> excluirAlerta({
    required String alertaAlvoUid,
    required String autorIdPublico,
    String? accessToken,
  }) {
    final uri = Uri.parse(
      '$_baseUrl$rotaExcluirInteracaoComunidade'
      '?alerta_alvo_uid=eq.${Uri.encodeQueryComponent(alertaAlvoUid.trim())}'
      '&autor_id_publico=eq.${Uri.encodeQueryComponent(autorIdPublico.trim())}'
      '&tipo=eq.ALERTA_SEGURANCA',
    );
    return _enviarMutacaoRest(
      metodo: 'DELETE',
      uri: uri,
      accessToken: accessToken,
    );
  }

  Future<void> _enviarMutacaoRest({
    required String metodo,
    required Uri uri,
    String? accessToken,
    Map<String, dynamic>? corpoJson,
  }) async {
    final requisicao = Request(metodo, uri)
      ..headers.addAll(<String, String>{
        ..._construirCabecalhos(
          accessToken: accessToken,
          comCorpoJson: corpoJson != null,
        ),
        'Prefer': 'return=minimal',
      });
    if (corpoJson != null) {
      requisicao.body = jsonEncode(corpoJson);
    }

    final resposta = await _clienteHttp.send(requisicao);
    final corpo = await resposta.stream.bytesToString();
    if (resposta.statusCode < 200 || resposta.statusCode >= 300) {
      throw ExcecaoHttpInteracoesComunidade(
        codigoStatusHttp: resposta.statusCode,
        message: 'HTTP ${resposta.statusCode}: $corpo',
        uri: uri,
      );
    }
  }
}
