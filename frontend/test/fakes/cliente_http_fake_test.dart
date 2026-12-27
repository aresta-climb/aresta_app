// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'cliente_http_fake.dart';

void main() {
  group('ClienteHttpFake', () {
    test('serve respostas estáticas por URL, manipulador dinâmico, resposta padrão e registra close', () async {
      final cliente = ClienteHttpFake(
        manipulador: (req) async {
          if (req.headers['If-None-Match'] == '"etag-1"') {
            return http.Response('', 304);
          }
          return http.Response('dinamico', 200);
        },
      );
      cliente.respostasPorUrl['https://exemplo.com/estatico'] =
          http.Response.bytes([1, 2, 3], 200, headers: {'etag': '"v1"'});

      final rEstatica = await cliente.get(Uri.parse('https://exemplo.com/estatico'));
      expect(rEstatica.statusCode, 200);
      expect(rEstatica.bodyBytes, [1, 2, 3]);
      expect(rEstatica.headers['etag'], '"v1"');

      final r304 = await cliente.get(
        Uri.parse('https://exemplo.com/din'),
        headers: {'If-None-Match': '"etag-1"'},
      );
      expect(r304.statusCode, 304);

      final r200 = await cliente.get(Uri.parse('https://exemplo.com/din'));
      expect(r200.body, 'dinamico');

      expect(cliente.contarRequisicoes(), 3);
      expect(
        cliente.contarRequisicoes((r) => r.url.path == '/din'),
        2,
      );
      expect(cliente.caminhosRequisitados, ['/estatico', '/din', '/din']);
      expect(cliente.urisRequisitadas, hasLength(3));
      expect(cliente.urlsRequisitadas.first, 'https://exemplo.com/estatico');
      expect(cliente.cabecalhosRecebidos['If-None-Match'], '"etag-1"');

      expect(cliente.foiFechado, isFalse);
      cliente.close();
      expect(cliente.foiFechado, isTrue);
    });

    test('suporta manipulador tipado comRequisicao (inclusive StreamedRequest) e manipuladorStream', () async {
      final clienteReq = ClienteHttpFake.comRequisicao((req) async {
        return http.Response('${req.method}:${req.body}', 201);
      });

      final rPost = await clienteReq.post(
        Uri.parse('https://exemplo.com/itens'),
        body: 'payload',
      );
      expect(rPost.statusCode, 201);
      expect(rPost.body, 'POST:payload');

      final streamedReq = http.StreamedRequest(
        'PUT',
        Uri.parse('https://exemplo.com/stream'),
      );
      streamedReq.sink.add([65, 66]);
      unawaited(streamedReq.sink.close());
      final rPut = await http.Response.fromStream(await clienteReq.send(streamedReq));
      expect(rPut.body, 'PUT:AB');

      final clienteStream = ClienteHttpFake(
        manipuladorStream: (req) async => http.StreamedResponse(
          Stream<List<int>>.value([79, 75]),
          202,
          request: req,
        ),
      );
      final rStream = await clienteStream.get(Uri.parse('https://exemplo.com/s'));
      expect(rStream.statusCode, 202);
      expect(rStream.body, 'OK');
    });

    test('retorna respostaPadrao ou lança erroPadrao quando não há rota nem manipulador', () async {
      final clientePadrao = ClienteHttpFake();
      final r404 = await clientePadrao.get(Uri.parse('https://exemplo.com/ausente'));
      expect(r404.statusCode, 404);

      final clienteComErro = ClienteHttpFake(
        erroPadrao: const SocketException('offline'),
      );
      await expectLater(
        clienteComErro.get(Uri.parse('https://exemplo.com/offline')),
        throwsA(isA<SocketException>()),
      );
    });
  });
}
