// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'package:http/http.dart' as http;

/// Resposta HTTP determinística pré-programada para [ClienteHttpFeedbackFake].
class RespostaHttpSimulada {
  /// Código de status HTTP a retornar.
  final int statusCode;

  /// Corpo textual UTF-8 da resposta.
  final String corpo;

  /// Erro de transporte opcional a ser lançado em vez de retornar resposta HTTP.
  final Object? erro;

  /// Cria uma [RespostaHttpSimulada] com status/corpo ou [erro] determinístico.
  const RespostaHttpSimulada({
    this.statusCode = 200,
    this.corpo = '{"success":true}',
    this.erro,
  });
}

/// Biblioteca `test-only` de Fake determinístico em memória para a fronteira HTTP
/// do envio de feedbacks (`ClienteHttpAresta.paraTestes`), substituindo mocks dinâmicos
/// e capturando cabeçalhos, campos e arquivos multipart enviados.
class ClienteHttpFeedbackFake extends http.BaseClient {
  /// Lista ordenada de todas as requisições recebidas pelo cliente.
  final List<http.BaseRequest> requisicoesRecebidas = <http.BaseRequest>[];

  /// Fila opcional FIFO de respostas por requisição; quando vazia, usa o estado padrão.
  final List<RespostaHttpSimulada> filaRespostas = <RespostaHttpSimulada>[];

  /// Código de status HTTP retornado quando [filaRespostas] está vazia e [erroSimulado] é nulo.
  int statusCodePadrao;

  /// Corpo UTF-8 retornado quando [filaRespostas] está vazia e [erroSimulado] é nulo.
  String corpoRespostaPadrao;

  /// Exceção de transporte lançada quando configurada e [filaRespostas] está vazia.
  Object? erroSimulado;

  /// Cria um [ClienteHttpFeedbackFake] determinístico em memória.
  ClienteHttpFeedbackFake({
    this.statusCodePadrao = 200,
    this.corpoRespostaPadrao = '{"success":true}',
    this.erroSimulado,
  });

  /// Retorna apenas as requisições do tipo [http.MultipartRequest] recebidas.
  List<http.MultipartRequest> get requisicoesMultipart =>
      requisicoesRecebidas.whereType<http.MultipartRequest>().toList();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requisicoesRecebidas.add(request);

    if (filaRespostas.isNotEmpty) {
      final proxima = filaRespostas.removeAt(0);
      if (proxima.erro != null) {
        throw proxima.erro!;
      }
      return http.StreamedResponse(
        Stream<List<int>>.value(utf8.encode(proxima.corpo)),
        proxima.statusCode,
        request: request,
      );
    }

    if (erroSimulado != null) {
      throw erroSimulado!;
    }

    return http.StreamedResponse(
      Stream<List<int>>.value(utf8.encode(corpoRespostaPadrao)),
      statusCodePadrao,
      request: request,
    );
  }
}
