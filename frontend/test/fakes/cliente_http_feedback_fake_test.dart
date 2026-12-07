// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'cliente_http_feedback_fake.dart';

void main() {
  group('ClienteHttpFeedbackFake', () {
    test('retorna resposta padrão e registra MultipartRequest recebida', () async {
      final cliente = ClienteHttpFeedbackFake(
        statusCodePadrao: 201,
        corpoRespostaPadrao: '{"id":"ok"}',
      );
      final req = http.MultipartRequest(
        'POST',
        Uri.parse('https://exemplo.com/app-feedback'),
      )..fields['description'] = 'teste';

      final resp = await cliente.send(req);
      final corpo = await resp.stream.bytesToString();

      expect(resp.statusCode, 201);
      expect(corpo, '{"id":"ok"}');
      expect(cliente.requisicoesRecebidas, hasLength(1));
      expect(cliente.requisicoesMultipart, hasLength(1));
      expect(cliente.requisicoesMultipart.single.fields['description'], 'teste');
    });

    test('lança erroSimulado quando configurado', () async {
      final cliente = ClienteHttpFeedbackFake(
        erroSimulado: const SocketException('Sem rede'),
      );

      await expectLater(
        cliente.send(http.Request('GET', Uri.parse('https://exemplo.com'))),
        throwsA(isA<SocketException>()),
      );
      expect(cliente.requisicoesRecebidas, hasLength(1));
    });

    test('consome filaRespostas em ordem FIFO para respostas e erros', () async {
      final cliente = ClienteHttpFeedbackFake();
      cliente.filaRespostas.addAll(const [
        RespostaHttpSimulada(erro: SocketException('Falha 1')),
        RespostaHttpSimulada(statusCode: 503, corpo: 'indisponivel'),
      ]);

      await expectLater(
        cliente.send(http.Request('POST', Uri.parse('https://exemplo.com'))),
        throwsA(isA<SocketException>()),
      );

      final segunda = await cliente.send(
        http.Request('POST', Uri.parse('https://exemplo.com')),
      );
      expect(segunda.statusCode, 503);
      expect(await segunda.stream.bytesToString(), 'indisponivel');

      final terceiraPadrao = await cliente.send(
        http.Request('POST', Uri.parse('https://exemplo.com')),
      );
      expect(terceiraPadrao.statusCode, 200);
    });
  });
}
