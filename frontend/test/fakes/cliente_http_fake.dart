// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:http/http.dart' as http;

/// Biblioteca `test-only` de Fake determinístico em memória para [http.Client].
///
/// Roteia requisições HTTP por URL exata ou manipulador programável, registra todas as
/// requisições e cabeçalhos enviados e rastreia se [close] foi invocado.
class ClienteHttpFake extends http.BaseClient {
  /// Histórico ordenado de todas as requisições HTTP enviadas através deste cliente.
  final List<http.BaseRequest> requisicoes = [];

  /// Respostas estáticas indexadas pela representação textual completa da URI.
  final Map<String, http.Response> respostasPorUrl = {};

  /// Manipulador assíncrono opcional invocado quando a URL não está em [respostasPorUrl]
  /// (ou para lógica dinâmica baseada em cabeçalhos, tentativas ou query parameters).
  Future<http.Response> Function(http.BaseRequest requisicao)? manipulador;

  /// Exceção de transporte lançada quando nenhum manipulador/rota atende à requisição.
  Object? erroPadrao;

  /// Resposta HTTP padrão retornada quando nenhuma rota ou manipulador é configurado.
  http.Response respostaPadrao;

  /// Indica se o método [close] foi chamado neste cliente.
  bool foiFechado = false;

  /// Cria um [ClienteHttpFake] determinístico em memória.
  ClienteHttpFake({
    this.manipulador,
    this.erroPadrao,
    http.Response? respostaPadrao,
  }) : respostaPadrao = respostaPadrao ?? http.Response('Not Found', 404);

  /// Quantidade de requisições enviadas cuja URI satisfaz [filtro] (ou total, se omitido).
  int contarRequisicoes([bool Function(http.BaseRequest requisicao)? filtro]) {
    if (filtro == null) {
      return requisicoes.length;
    }
    return requisicoes.where(filtro).length;
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requisicoes.add(request);

    final respostaEstatica = respostasPorUrl[request.url.toString()];
    final http.Response resposta;
    if (respostaEstatica != null) {
      resposta = respostaEstatica;
    } else if (manipulador != null) {
      resposta = await manipulador!(request);
    } else if (erroPadrao != null) {
      throw erroPadrao!;
    } else {
      resposta = respostaPadrao;
    }

    return http.StreamedResponse(
      Stream<List<int>>.value(resposta.bodyBytes),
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
