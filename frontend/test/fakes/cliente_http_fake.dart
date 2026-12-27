// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:http/http.dart' as http;

/// Biblioteca `test-only` de Fake determinístico em memória para [http.Client].
///
/// Roteia requisições HTTP por URL exata, manipulador por [http.BaseRequest],
/// manipulador tipado por [http.Request] ou manipulador de stream bruto, registra
/// todas as requisições e cabeçalhos enviados e rastreia se [close] foi invocado.
class ClienteHttpFake extends http.BaseClient {
  /// Histórico ordenado de todas as requisições HTTP enviadas através deste cliente.
  final List<http.BaseRequest> requisicoes = [];

  /// Respostas estáticas indexadas pela representação textual completa da URI.
  final Map<String, http.Response> respostasPorUrl = {};

  /// Manipulador assíncrono opcional invocado quando a URL não está em [respostasPorUrl].
  Future<http.Response> Function(http.BaseRequest requisicao)? manipulador;

  /// Manipulador assíncrono opcional que recebe sempre um [http.Request] materializado
  /// (com acesso direto a `body` e `bodyBytes`), sem depender de clientes de mock dinâmico.
  Future<http.Response> Function(http.Request requisicao)? manipuladorRequisicao;

  /// Manipulador assíncrono opcional para retornar um [http.StreamedResponse] customizado
  /// (ex.: streaming parcial ou erros durante leitura do corpo).
  Future<http.StreamedResponse> Function(http.BaseRequest requisicao)?
  manipuladorStream;

  /// Exceção de transporte lançada quando nenhum manipulador/rota atende à requisição.
  Object? erroPadrao;

  /// Resposta HTTP padrão retornada quando nenhuma rota ou manipulador é configurado.
  http.Response respostaPadrao;

  /// Indica se o método [close] foi chamado neste cliente.
  bool foiFechado = false;

  /// Cria um [ClienteHttpFake] determinístico em memória.
  ClienteHttpFake({
    this.manipulador,
    this.manipuladorRequisicao,
    this.manipuladorStream,
    this.erroPadrao,
    http.Response? respostaPadrao,
  }) : respostaPadrao = respostaPadrao ?? http.Response('Not Found', 404);

  /// Cria um [ClienteHttpFake] dirigido por um manipulador tipado de [http.Request].
  factory ClienteHttpFake.comRequisicao(
    Future<http.Response> Function(http.Request requisicao) manipulador,
  ) => ClienteHttpFake(manipuladorRequisicao: manipulador);

  /// Quantidade de requisições enviadas cuja URI satisfaz [filtro] (ou total, se omitido).
  int contarRequisicoes([bool Function(http.BaseRequest requisicao)? filtro]) {
    if (filtro == null) {
      return requisicoes.length;
    }
    return requisicoes.where(filtro).length;
  }

  /// Lista ordenada das URIs requisitadas.
  List<Uri> get urisRequisitadas => requisicoes.map((r) => r.url).toList();

  /// Lista ordenada dos caminhos (`Uri.path`) requisitados.
  List<String> get caminhosRequisitados =>
      requisicoes.map((r) => r.url.path).toList();

  /// Lista ordenada das URLs completas (`Uri.toString()`) requisitadas.
  List<String> get urlsRequisitadas =>
      requisicoes.map((r) => r.url.toString()).toList();

  /// Mapa consolidado dos cabeçalhos enviados ao longo das requisições registradas.
  Map<String, String> get cabecalhosRecebidos => {
    for (final r in requisicoes) ...r.headers,
  };

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requisicoes.add(request);

    if (manipuladorStream != null) {
      return manipuladorStream!(request);
    }

    final respostaEstatica = respostasPorUrl[request.url.toString()];
    final http.Response resposta;
    if (respostaEstatica != null) {
      resposta = respostaEstatica;
    } else if (manipuladorRequisicao != null) {
      final bytes = await request.finalize().toBytes();
      final reqMaterializada = http.Request(request.method, request.url)
        ..persistentConnection = request.persistentConnection
        ..followRedirects = request.followRedirects
        ..maxRedirects = request.maxRedirects
        ..headers.addAll(request.headers)
        ..bodyBytes = bytes
        ..finalize();
      resposta = await manipuladorRequisicao!(reqMaterializada);
    } else if (manipulador != null) {
      resposta = await manipulador!(request);
    } else if (erroPadrao != null) {
      throw erroPadrao!;
    } else {
      resposta = respostaPadrao;
    }

    return http.StreamedResponse(
      http.ByteStream.fromBytes(resposta.bodyBytes),
      resposta.statusCode,
      contentLength: resposta.bodyBytes.length,
      request: request,
      headers: resposta.headers,
      reasonPhrase: resposta.reasonPhrase,
    );
  }

  @override
  void close() {
    foiFechado = true;
    super.close();
  }
}
