// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/http/buscador_indice_etag.dart';
import 'package:frontend/services/http/cliente_http_aresta.dart';
import '../../fakes/app_logger_fake.dart';
import '../../fakes/cliente_http_fake.dart';

void main() {
  late HttpServer servidor;
  late Uri uriIndice;
  late Future<void> Function(HttpRequest request) tratador;
  late AppLoggerFake logger;

  setUp(() async {
    logger = AppLoggerFake();
    AppLogger.instance = logger;
    servidor = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    uriIndice = Uri.parse('http://127.0.0.1:${servidor.port}/v1/indice.binarypb');
    tratador = (req) async {
      req.response.statusCode = 404;
      await req.response.close();
    };
    servidor.listen((req) async => tratador(req));
  });

  tearDown(() async {
    await servidor.close(force: true);
  });

  group('BuscadorIndiceEtag', () {
    test(
      'envia If-None-Match RFC 9110, cabecalhos extras e forceBypassCache retornando IndiceEtagAtualizado sem credenciais Supabase',
      () async {
        String? ifNoneMatch;
        String? accept;
        String? apikey;
        String? auth;
        String? query;

        tratador = (req) async {
          ifNoneMatch = req.headers.value('if-none-match');
          accept = req.headers.value('accept');
          apikey = req.headers.value('apikey');
          auth = req.headers.value('authorization');
          query = req.uri.query;
          req.response.statusCode = 200;
          req.response.headers.set('etag', '  W/"etag-v2"  ');
          req.response.add(<int>[10, 20, 30]);
          await req.response.close();
        };

        final buscador = BuscadorIndiceEtag(retryDelay: Duration.zero);
        final res = await buscador.buscarBinarioComEtag(
          uriIndice,
          etagLocal: '  "etag-v1"  ',
          forceBypassCache: true,
          cabecalhosExtras: const {'Accept': 'application/x-protobuf'},
        );

        expect(res, isA<IndiceEtagAtualizado>());
        final atualizado = res as IndiceEtagAtualizado;
        expect(atualizado.bytes, equals(Uint8List.fromList([10, 20, 30])));
        expect(atualizado.novoEtag, equals('W/"etag-v2"'));
        expect(ifNoneMatch, equals('"etag-v1"'));
        expect(accept, equals('application/x-protobuf'));
        expect(apikey, isNull);
        expect(auth, isNull);
        expect(query, startsWith('t='));
      },
    );

    test(
      'preserva etagLocal quando servidor responde HTTP 304 sem ecoar ETag e atualiza quando ecoa',
      () async {
        String? etagEcoar;
        tratador = (req) async {
          req.response.statusCode = 304;
          if (etagEcoar != null) {
            req.response.headers.set('etag', etagEcoar);
          }
          await req.response.close();
        };

        final buscador = BuscadorIndiceEtag(retryDelay: Duration.zero);
        final resSemEco = await buscador.buscarBinarioComEtag(
          uriIndice,
          etagLocal: '"etag-antigo"',
        );
        expect(resSemEco, isA<IndiceEtagNaoModificado>());
        expect(
          (resSemEco as IndiceEtagNaoModificado).etagEfetivo,
          equals('"etag-antigo"'),
        );

        etagEcoar = '"etag-ecoado"';
        final resComEco = await buscador.buscarBinarioComEtag(
          uriIndice,
          etagLocal: '"etag-antigo"',
        );
        expect(resComEco, isA<IndiceEtagNaoModificado>());
        expect(
          (resComEco as IndiceEtagNaoModificado).etagEfetivo,
          equals('"etag-ecoado"'),
        );
      },
    );

    test(
      'rejeita Fail-Fast HTTP 304 sem If-None-Match quando rejeitar304SemEtag=true e aceita quando false',
      () async {
        tratador = (req) async {
          req.response.statusCode = 304;
          await req.response.close();
        };

        final buscador = BuscadorIndiceEtag(retryDelay: Duration.zero);

        final resEstrito = await buscador.buscarBinarioComEtag(
          uriIndice,
          etagLocal: '   ',
          rejeitar304SemEtag: true,
        );
        expect(resEstrito, isA<IndiceEtagErroServidor>());
        expect((resEstrito as IndiceEtagErroServidor).statusCode, equals(304));
        expect(resEstrito.mensagem, contains('304'));
        expect(logger.recordedErrors, isNotEmpty);

        logger.recordedErrors.clear();
        final resLegado = await buscador.buscarBinarioComEtag(
          uriIndice,
          etagLocal: null,
          rejeitar304SemEtag: false,
        );
        expect(resLegado, isA<IndiceEtagNaoModificado>());
        expect(logger.recordedErrors, isEmpty);
      },
    );

    test(
      'classifica erros HTTP 503 (aviso), 404 experimental (aviso) e 500 definitivo (erro Sentry) respeitando tratarErrosComoExperimental',
      () async {
        var statusAtual = 503;
        tratador = (req) async {
          req.response.statusCode = statusAtual;
          await req.response.close();
        };

        final buscador = BuscadorIndiceEtag(retryDelay: Duration.zero);

        final r503 = await buscador.buscarBinarioComEtag(uriIndice);
        expect((r503 as IndiceEtagErroServidor).statusCode, equals(503));
        expect(logger.recordedErrors, isEmpty);

        statusAtual = 404;
        final rExp = await buscador.buscarBinarioComEtag(
          uriIndice,
          tratarErrosComoExperimental: true,
        );
        expect((rExp as IndiceEtagErroServidor).statusCode, equals(404));
        expect(logger.recordedErrors, isEmpty);

        statusAtual = 500;
        final r500 = await buscador.buscarBinarioComEtag(
          uriIndice,
          tratarErrosComoExperimental: false,
        );
        expect((r500 as IndiceEtagErroServidor).statusCode, equals(500));
        expect(logger.recordedErrors, isNotEmpty);

        // Quando registrarErroNoLogger=false, não duplica registro no logger
        logger.recordedErrors.clear();
        final rSemLog = await buscador.buscarBinarioComEtag(
          uriIndice,
          registrarErroNoLogger: false,
        );
        expect((rSemLog as IndiceEtagErroServidor).statusCode, equals(500));
        expect(logger.recordedErrors, isEmpty);
      },
    );

    test(
      'retenta falhas de rede respeitando retries e timeoutPorTentativa retornando IndiceEtagOffline com erro preservado',
      () async {
        var tentativas = 0;
        final clienteFalho = ClienteHttpAresta.paraTestes(
          ClienteHttpFake.comRequisicao((_) async {
            tentativas++;
            if (tentativas == 1) {
              throw const SocketException('Sem rede');
            }
            throw StateError('Falha interna');
          }),
        );

        final buscador = BuscadorIndiceEtag(
          client: clienteFalho,
          retryDelay: Duration.zero,
        );
        final res = await buscador.buscarBinarioComEtag(
          uriIndice,
          retries: 2,
        );
        expect(res, isA<IndiceEtagOffline>());
        final offline = res as IndiceEtagOffline;
        expect(offline.erro, isA<StateError>());
        expect(offline.stackTrace, isNotNull);
        expect(tentativas, equals(2));
        expect(logger.recordedErrors, isNotEmpty);

        // Timeout por tentativa
        final clienteLento = ClienteHttpAresta.paraTestes(
          ClienteHttpFake.comRequisicao((_) async {
            await Future<void>.delayed(const Duration(milliseconds: 200));
            throw StateError('nao deveria chegar');
          }),
        );
        final buscadorTimeout = BuscadorIndiceEtag(
          client: clienteLento,
          retryDelay: Duration.zero,
        );
        final resTimeout = await buscadorTimeout.buscarBinarioComEtag(
          uriIndice,
          retries: 1,
          timeoutPorTentativa: const Duration(milliseconds: 25),
          registrarErroNoLogger: false,
        );
        expect(resTimeout, isA<IndiceEtagOffline>());
        expect((resTimeout as IndiceEtagOffline).erro, isA<TimeoutException>());
      },
    );

    test(
      'em modo avião (ConnectivityResult.none) aguarda atraso controlado de 1s e encerra sem retentativas redundantes',
      () {
        fakeAsync((async) {
          var tentativas = 0;
          final clienteOffline = ClienteHttpAresta.paraTestes(
            ClienteHttpFake.comRequisicao((_) async {
              tentativas++;
              throw const SocketException('Network is unreachable');
            }),
          );

          final buscador = BuscadorIndiceEtag(
            client: clienteOffline,
            retryDelay: const Duration(seconds: 2),
            consultarConectividade: () async => const [ConnectivityResult.none],
          );

          ResultadoBuscaIndiceEtag? resultado;
          buscador
              .buscarBinarioComEtag(uriIndice, retries: 3)
              .then((res) => resultado = res);

          async.flushMicrotasks();
          expect(tentativas, equals(1));
          expect(resultado, isNull);

          // Ainda não concluiu antes de completar o atraso de 1 segundo
          async.elapse(const Duration(milliseconds: 999));
          expect(resultado, isNull);
          expect(tentativas, equals(1));

          // Conclui exatamente ao atingir 1 segundo sem executar as retentativas 2 e 3
          async.elapse(const Duration(milliseconds: 1));
          expect(resultado, isA<IndiceEtagOffline>());
          expect(tentativas, equals(1));
          expect(
            logger.recordedWarnings.any(
              (w) => w.contains('modo avião/offline'),
            ),
            isTrue,
          );
        });
      },
    );

    test(
      'com rádio ativo (Wi-Fi) mantém todas as retentativas normais em falha transitória e trata falha na consulta de conectividade',
      () async {
        var tentativasWifi = 0;
        final clienteWifi = ClienteHttpAresta.paraTestes(
          ClienteHttpFake.comRequisicao((_) async {
            tentativasWifi++;
            throw const SocketException('Connection reset');
          }),
        );
        final buscadorWifi = BuscadorIndiceEtag(
          client: clienteWifi,
          retryDelay: Duration.zero,
          consultarConectividade: () async => const [ConnectivityResult.wifi],
        );

        final resWifi = await buscadorWifi.buscarBinarioComEtag(
          uriIndice,
          retries: 3,
        );
        expect(resWifi, isA<IndiceEtagOffline>());
        expect(tentativasWifi, equals(3));

        var tentativasErroPlugin = 0;
        final clienteErroPlugin = ClienteHttpAresta.paraTestes(
          ClienteHttpFake.comRequisicao((_) async {
            tentativasErroPlugin++;
            throw const SocketException('Temporary failure');
          }),
        );
        final buscadorErroPlugin = BuscadorIndiceEtag(
          client: clienteErroPlugin,
          retryDelay: Duration.zero,
          consultarConectividade: () async =>
              throw StateError('Plugin indisponível'),
        );
        final resErroPlugin = await buscadorErroPlugin.buscarBinarioComEtag(
          uriIndice,
          retries: 2,
        );
        expect(resErroPlugin, isA<IndiceEtagOffline>());
        expect(tentativasErroPlugin, equals(2));
        expect(
          logger.recordedWarnings.any(
            (w) => w.contains('Não foi possível consultar conectividade'),
          ),
          isTrue,
        );
      },
    );

    test(
      'envia fingerprint estável sem query string em erros HTTP definitivos e 304 inesperado',
      () async {
        final uriDinamico = Uri.parse(
          'https://dinamico.arestaclimb.com/v1/indice.binarypb',
        );
        final cliente500 = ClienteHttpAresta.paraTestes(
          ClienteHttpFake.comRequisicao((_) async => http.Response('erro', HttpStatus.internalServerError)),
        );
        final buscador500 = BuscadorIndiceEtag(
          client: cliente500,
          retryDelay: Duration.zero,
        );

        await buscador500.buscarBinarioComEtag(
          uriDinamico,
          forceBypassCache: true,
        );
        expect(logger.recordedErrors, hasLength(1));
        expect(
          logger.recordedErrors.last['fingerprint'],
          equals([
            'buscador-indice-etag',
            'ErroSincronizacao',
            'dinamico.arestaclimb.com/v1/indice.binarypb',
            'http-500',
          ]),
        );

        logger.recordedErrors.clear();
        final cliente304 = ClienteHttpAresta.paraTestes(
          ClienteHttpFake.comRequisicao((_) async => http.Response('', HttpStatus.notModified)),
        );
        final buscador304 = BuscadorIndiceEtag(
          client: cliente304,
          retryDelay: Duration.zero,
        );
        await buscador304.buscarBinarioComEtag(uriDinamico);
        expect(logger.recordedErrors, hasLength(1));
        expect(
          logger.recordedErrors.last['fingerprint'],
          equals([
            'buscador-indice-etag',
            'ErroSincronizacao',
            'dinamico.arestaclimb.com/v1/indice.binarypb',
            'http-304',
          ]),
        );
      },
    );
  });
}
