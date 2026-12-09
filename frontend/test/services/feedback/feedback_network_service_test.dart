// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/openapi/generated/dart/feedback.dart';
import 'package:frontend/data/modelos/metadados_feedback.dart';
import 'package:frontend/data/modelos/tipo_feedback.dart';
import 'package:frontend/services/feedback/feedback_network_service.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/http/cliente_http_aresta.dart';
import '../../fakes/cliente_http_feedback_fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('FeedbackNetworkService', () {
    late ClienteHttpFeedbackFake clienteHttpFake;
    late FeedbackNetworkService service;
    late Directory tempDir;

    setUp(() async {
      clienteHttpFake = ClienteHttpFeedbackFake();
      tempDir = await Directory.systemTemp.createTemp('network_service_test');
      service = FeedbackNetworkService(
        httpClient: ClienteHttpAresta.paraTestes(clienteHttpFake),
        edgeFunctionUrl:
            'https://test-supabase.supabase.co/functions/v1/app-feedback',
        appCheckToken: 'fake-app-check-jwt',
      );
    });

    tearDown(() async {
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    });

    test(
      'sendFeedback anexa cabeçalho X-Firebase-AppCheck e envia payload multipart com FeedbackMetadata ou Map',
      () async {
        final screenshotFile = File('${tempDir.path}/screenshot.png');
        await screenshotFile.writeAsBytes([1, 2, 3]);

        const objetoMetadata = FeedbackMetadata(
          feedbackId: 'uuid-obj',
          submittedAt: '2026-12-06',
          submittedAtTimestamp: '2026-12-06T21:00:00Z',
          appVersion: '0.7.2+111',
          os: 'android',
          osVersion: '17',
          deviceModel: 'SM-A525M',
          screenSize: '360x800',
          deviceOrientation: 'portrait',
          isDarkMode: 'true',
          connectivity: 'wifi',
          navigationTree: 'Home',
          appInstanceId: 'inst-1',
          tipoFeedback: TipoFeedback.aplicativo,
        );

        await service.sendFeedback(
          description: 'Bug no mapa',
          metadata: objetoMetadata,
          dispatcher: 'connectivity_plus',
          pngFile: screenshotFile,
        );

        expect(clienteHttpFake.requisicoesMultipart, hasLength(1));

        final request = clienteHttpFake.requisicoesMultipart.single;
        expect(
          request.url.toString(),
          'https://test-supabase.supabase.co/functions/v1/app-feedback',
        );
        expect(request.method, 'POST');
        expect(request.headers['X-Firebase-AppCheck'], 'fake-app-check-jwt');
        expect(request.headers.containsKey('x-api-key'), isFalse);
        expect(request.fields['description'], 'Bug no mapa');

        final metadata = jsonDecode(request.fields['metadata']!);
        expect(metadata['dispatcher'], 'connectivity_plus');
        expect(metadata['feedbackId'], 'uuid-obj');
        expect(metadata['os'], 'android');

        expect(request.files, hasLength(1));
        expect(request.files.first.field, 'screenshot');
        expect(request.files.first.contentType.mimeType, 'image/png');
      },
    );

    test(
      'sendFeedback omite X-Firebase-AppCheck quando token for nulo ou vazio',
      () async {
        final serviceWithoutToken = FeedbackNetworkService(
          httpClient: ClienteHttpAresta.paraTestes(clienteHttpFake),
          edgeFunctionUrl:
              'https://test-supabase.supabase.co/functions/v1/app-feedback',
          appCheckToken: null,
        );

        await serviceWithoutToken.sendFeedback(
          description: 'Feedback sem token',
          metadata: {'feedbackId': 'uuid-456'},
          dispatcher: 'manual',
        );

        final request = clienteHttpFake.requisicoesMultipart.single;
        expect(request.headers.containsKey('X-Firebase-AppCheck'), isFalse);
      },
    );

    test(
      'sendFeedback lança ExcecaoHttpFeedback compatível com ExcecaoComStatusHttp em respostas 403, 429 e 503',
      () async {
        clienteHttpFake.filaRespostas.addAll(const [
          RespostaHttpSimulada(
            statusCode: 403,
            corpo: '{"error":"Token inválido"}',
          ),
          RespostaHttpSimulada(
            statusCode: 429,
            corpo: '{"error":"Muitas requisições"}',
          ),
          RespostaHttpSimulada(
            statusCode: 503,
            corpo: '{"error":"Servidor indisponível"}',
          ),
        ]);

        await expectLater(
          service.sendFeedback(
            description: 'Erro 403',
            metadata: {'feedbackId': 'uuid-403'},
            dispatcher: 'work_manager',
          ),
          throwsA(
            isA<ExcecaoHttpFeedback>()
                .having((e) => e.codigoStatusHttp, 'codigoStatusHttp', 403)
                .having((e) => e.corpoResposta, 'corpoResposta', contains('Token inválido'))
                .having(
                  (e) => AppLogger.isFalhaConexaoOuTimeout(e),
                  'isFalhaConexaoOuTimeout para 403',
                  isFalse,
                ),
          ),
        );

        await expectLater(
          service.sendFeedback(
            description: 'Erro 429',
            metadata: {'feedbackId': 'uuid-429'},
            dispatcher: 'work_manager',
          ),
          throwsA(
            isA<ExcecaoHttpFeedback>()
                .having((e) => e.codigoStatusHttp, 'codigoStatusHttp', 429)
                .having(
                  (e) => AppLogger.isFalhaConexaoOuTimeout(e),
                  'isFalhaConexaoOuTimeout para 429',
                  isTrue,
                ),
          ),
        );

        await expectLater(
          service.sendFeedback(
            description: 'Erro 503',
            metadata: {'feedbackId': 'uuid-503'},
            dispatcher: 'work_manager',
          ),
          throwsA(
            isA<ExcecaoHttpFeedback>()
                .having((e) => e.codigoStatusHttp, 'codigoStatusHttp', 503)
                .having((e) => e.toString(), 'toString', contains('HTTP Status 503'))
                .having(
                  (e) => AppLogger.isFalhaConexaoOuTimeout(e),
                  'isFalhaConexaoOuTimeout para 503',
                  isTrue,
                ),
          ),
        );
      },
    );

    test(
      'sendFeedback anexa indice_file e croqui_file quando fornecidos',
      () async {
        final screenshotFile = File('${tempDir.path}/screenshot.png')
          ..writeAsBytesSync([1, 2, 3]);
        final indiceFile = File('${tempDir.path}/indice.binarypb')
          ..writeAsBytesSync([4, 5, 6]);
        final croquiFile = File('${tempDir.path}/compilado.binarypb')
          ..writeAsBytesSync([7, 8, 9]);

        await service.sendFeedback(
          description: 'Teste com binários',
          metadata: {'croqui_id': 'pico_anexo'},
          dispatcher: 'manual',
          pngFile: screenshotFile,
          indiceFile: indiceFile,
          croquiFile: croquiFile,
        );

        final request = clienteHttpFake.requisicoesMultipart.single;
        expect(request.files, hasLength(3));

        final camposArquivos = request.files.map((f) => f.field).toList();
        expect(
          camposArquivos,
          containsAll(['screenshot', 'indice_file', 'croqui_file']),
        );
      },
    );

    test(
      'sendFeedback anexa imagem com MIME image/webp e filename screenshot.webp quando for .webp',
      () async {
        final webpFile = File('${tempDir.path}/screenshot.webp')
          ..writeAsBytesSync([82, 73, 70, 70]);

        await service.sendFeedback(
          description: 'Feedback com imagem WebP',
          metadata: {'feedbackId': 'uuid-webp'},
          dispatcher: 'workmanager',
          screenshotFile: webpFile,
        );

        final screenshotUpload =
            clienteHttpFake.requisicoesMultipart.single.files.single;
        expect(screenshotUpload.field, 'screenshot');
        expect(screenshotUpload.filename, 'screenshot.webp');
        expect(screenshotUpload.contentType.mimeType, 'image/webp');
      },
    );

    test(
      'sendFeedback aceita DTO gerado MetadadosFeedbackApp e rejeita tipo desconhecido',
      () async {
        const dto = MetadadosFeedbackApp(
          feedbackId: 'uuid-dto-canonico',
          tipoFeedback: 'app',
          os: 'ios',
          isDarkMode: true,
        );

        await service.sendFeedback(
          description: 'Feedback via contrato canônico',
          metadata: dto,
          dispatcher: 'manual',
        );

        final req = clienteHttpFake.requisicoesMultipart.single;
        final meta = jsonDecode(req.fields['metadata']!) as Map<String, dynamic>;
        expect(meta['feedbackId'], 'uuid-dto-canonico');
        expect(meta['tipo_feedback'], 'app');
        expect(meta['dispatcher'], 'manual');

        await expectLater(
          service.sendFeedback(
            description: 'Tipo inválido',
            metadata: 42,
            dispatcher: 'manual',
          ),
          throwsArgumentError,
        );
      },
    );
  });
}
