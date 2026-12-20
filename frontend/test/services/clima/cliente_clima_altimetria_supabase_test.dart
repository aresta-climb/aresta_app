// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/dinamico.pb.dart';
import 'package:frontend/data/modelos/modelos_clima_pico.dart';
import 'package:frontend/services/clima/cliente_clima_altimetria_supabase.dart';
import 'package:frontend/services/http/cliente_http_aresta.dart';
import 'package:protobuf/protobuf.dart';

void main() {
  HttpOverrides.global = null;

  List<int> criarBytesIndiceDinamicoValido() {
    return IndiceDinamico(
      geradoEm: '2026-12-19T12:00:00Z',
      bolhasChuva: [
        BolhaChuvaDinamica(
          id: 'frente_cipo',
          lat: -19.34,
          lon: -43.62,
          intensidadeMmH: 3.2,
          deslocamentoRumoGraus: 40.0,
          deslocamentoKmh: 19.0,
          fonteDeslocamento: FonteDeslocamentoChuva_Enum.RADAR,
          contornoExternoLonLatGraus: [
            -44.0, -19.8,
            -43.1, -19.7,
            -43.5, -18.9,
          ],
        ),
      ],
      chuva24hPorPico: [
        Chuva24hPicoDinamico(
          picoId: 'cipo',
          status: StatusMedicaoChuvaDinamico_Enum.MEDIDO,
          mm: 9.4,
          estacaoNome: 'Santana do Riacho',
          distanciaKm: 7.4,
        ),
      ],
      picosSobRadar: ['cipo'],
      saudeFontes: [
        SaudeFonteDinamica(
          fonteId: 'rainviewer',
          status: StatusSaudeFonteDinamica_Enum.DEGRADADA,
          verificadoEm: '2026-12-19T11:58:00Z',
          detalhe: 'Catálogo RainViewer HTTP 503',
        ),
      ],
    ).writeToBuffer();
  }

  test(
    'consome /v1/indice.binarypb no host dinâmico sem credenciais Supabase, respeita ETag/304 (strong/weak) e mantém altimetria e histórico no Supabase',
    () async {
      var modoR2 = 'ok_strong';
      var modoSupabase = 'fallback_seguranca';
      String? acceptR2;
      String? apiKeyR2;
      String? authR2;
      String? ifNoneMatchR2;
      String? authSupabase;
      String? apiKeySupabase;
      String? queryDataHistorico;
      var requisicoesR2 = 0;
      var requisicoesAltimetria = 0;
      var requisicoesEstadoClimaLegado = 0;

      final servidorR2 = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final servidorSupabase =
          await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() async {
        await servidorR2.close(force: true);
        await servidorSupabase.close(force: true);
      });

      servidorR2.listen((HttpRequest req) async {
        requisicoesR2++;
        acceptR2 = req.headers.value('accept');
        apiKeyR2 = req.headers.value('apikey');
        authR2 = req.headers.value('authorization');
        ifNoneMatchR2 = req.headers.value('if-none-match');

        if (req.uri.path != '/v1/indice.binarypb') {
          req.response.statusCode = 404;
          await req.response.close();
          return;
        }

        if (modoR2 == 'erro_404') {
          req.response.statusCode = 404;
          req.response.write('Not Found');
          await req.response.close();
          return;
        }
        if (modoR2 == 'erro_503') {
          req.response.statusCode = 503;
          req.response.write('Unavailable');
          await req.response.close();
          return;
        }
        if (modoR2 == 'corrompido') {
          req.response.statusCode = 200;
          req.response.add([0xFF, 0xFF, 0xFF, 0xFF, 0xFF]);
          await req.response.close();
          return;
        }
        if (modoR2 == '304_sem_etag_cabecalho') {
          req.response.statusCode = 304;
          await req.response.close();
          return;
        }
        if (modoR2 == '304_com_etag_weak') {
          req.response.statusCode = 304;
          req.response.headers.set('etag', ' W/"etag-weak-2" ');
          await req.response.close();
          return;
        }

        final etagAtual =
            modoR2 == 'ok_weak' ? 'W/"etag-weak-1"' : '"etag-strong-1"';
        if (ifNoneMatchR2 == etagAtual) {
          req.response.statusCode = 304;
          req.response.headers.set('etag', etagAtual);
          await req.response.close();
          return;
        }

        req.response.statusCode = 200;
        req.response.headers.set('content-type', 'application/x-protobuf');
        req.response.headers.set('etag', ' $etagAtual ');
        req.response.add(criarBytesIndiceDinamicoValido());
        await req.response.close();
      });

      servidorSupabase.listen((HttpRequest req) async {
        authSupabase = req.headers.value('authorization');
        apiKeySupabase = req.headers.value('apikey');
        req.response.headers.contentType = ContentType.json;
        final slot = req.uri.queryParameters['slot'] ?? '';

        if (req.uri.path.endsWith('/estado_clima_picos')) {
          requisicoesEstadoClimaLegado++;
          req.response.statusCode = 410;
          await req.response.close();
          return;
        }
        if (req.uri.path.endsWith('/snapshots_altimetria_picos')) {
          requisicoesAltimetria++;
          if (modoSupabase == 'erro_500') {
            req.response.statusCode = 500;
            await req.response.close();
            return;
          }
          if (modoSupabase == 'ambos_vazios') {
            req.response.write('[]');
            await req.response.close();
            return;
          }
          if (slot == 'eq.atual' && modoSupabase == 'fallback_seguranca') {
            req.response.write('[]');
          } else {
            req.response.write(
              jsonEncode([
                {
                  'slot': slot.replaceFirst('eq.', ''),
                  'gerado_em': '2026-12-19T12:00:00Z',
                  'altimetria_por_pico': {
                    'cipo': {'altitude_base_m': 810, 'altitude_pico_m': 1120},
                  },
                },
              ]),
            );
          }
          await req.response.close();
          return;
        }
        if (req.uri.path.endsWith('/historico_chuva_picos')) {
          queryDataHistorico = req.uri.queryParameters['data'];
          if (modoSupabase == 'erro_500') {
            req.response.statusCode = 503;
            req.response.write('Unavailable');
            await req.response.close();
            return;
          }
          if (modoSupabase == 'historico_objeto_invalido') {
            req.response.write('{"invalido":true}');
          } else {
            req.response.write(
              jsonEncode([
                {
                  'pico_id': 'cipo',
                  'data': '2026-12-14',
                  'status': 'medido',
                  'mm': 11.2,
                  'estacao_nome': 'Santana do Riacho',
                  'distancia_km': 7.4,
                  'registrado_em': '2026-12-15T03:05:00Z',
                },
                {
                  'pico_id': 'cipo',
                  'data': '2026-12-15',
                  'status': 'sem_medicao',
                  'mm': null,
                  'estacao_nome': null,
                  'distancia_km': null,
                  'registrado_em': '2026-12-16T03:05:00Z',
                },
              ]),
            );
          }
          await req.response.close();
          return;
        }

        req.response.statusCode = 404;
        await req.response.close();
      });

      final clienteJwt = ClienteClimaAltimetriaSupabase(
        urlBaseSupabase: 'http://127.0.0.1:${servidorSupabase.port}/',
        urlBaseClimaDinamico: 'http://127.0.0.1:${servidorR2.port}/',
        chaveAnonima: 'eyJhbGciOiJIUzI1NiJ9.teste',
        clienteHttp: ClienteHttpAresta.instancia,
      );

      // 1. Leitura inicial do índice dinâmico sem altimetria: zero credenciais no R2
      final resInicial = await clienteJwt.buscarSnapshotRemoto();
      expect(resInicial.naoModificado, isFalse);
      expect(resInicial.etag, equals('"etag-strong-1"'));
      expect(acceptR2, equals('application/x-protobuf'));
      expect(apiKeyR2, isNull);
      expect(authR2, isNull);
      expect(ifNoneMatchR2, isNull);
      expect(requisicoesEstadoClimaLegado, equals(0));
      expect(requisicoesAltimetria, equals(0));

      final snapInicial = resInicial.snapshot!;
      expect(snapInicial.etagIndiceDinamico, equals('"etag-strong-1"'));
      expect(snapInicial.bolhasChuva.single.id, equals('frente_cipo'));
      expect(
        snapInicial.bolhasChuva.single.deslocamentoRumoGraus,
        closeTo(40.0, 1e-4),
      );
      expect(
        snapInicial.chuva24hPorPico['cipo']?.milimetros,
        closeTo(9.4, 1e-4),
      );
      expect(snapInicial.picosSobRadar, contains('cipo'));
      expect(
        snapInicial.saudeFontes['rainviewer']?.status,
        equals(StatusSaudeFonteClima.falha),
      );
      expect(snapInicial.altimetriaPorPico, isEmpty);

      // 2. Revalidação condicional com mesmo ETag -> HTTP 304 sem altimetria
      final res304 = await clienteJwt.buscarSnapshotRemoto(
        etagAnterior: '"etag-strong-1"',
      );
      expect(res304.naoModificado, isTrue);
      expect(res304.snapshot, isNull);
      expect(res304.etag, equals('"etag-strong-1"'));
      expect(res304.altimetriaAtualizada, isEmpty);
      expect(ifNoneMatchR2, equals('"etag-strong-1"'));
      expect(requisicoesAltimetria, equals(0));

      // 3. HTTP 304 omitindo cabeçalho ETag preserva etagAnterior; + incluirAltimetria busca Supabase (fallback slot)
      modoR2 = '304_sem_etag_cabecalho';
      final res304ComAlt = await clienteJwt.buscarSnapshotRemoto(
        incluirAltimetria: true,
        etagAnterior: '"etag-strong-1"',
      );
      expect(res304ComAlt.naoModificado, isTrue);
      expect(res304ComAlt.etag, equals('"etag-strong-1"'));
      expect(
        res304ComAlt.altimetriaAtualizada['cipo']!.altitudePicoMetros,
        equals(1120),
      );
      expect(authSupabase, equals('Bearer eyJhbGciOiJIUzI1NiJ9.teste'));
      expect(apiKeyR2, isNull);
      expect(authR2, isNull);
      expect(requisicoesAltimetria, equals(2));

      // 4. HTTP 304 com ETag weak atualizado
      modoR2 = '304_com_etag_weak';
      final res304Weak = await clienteJwt.buscarSnapshotRemoto(
        etagAnterior: '"etag-strong-1"',
      );
      expect(res304Weak.naoModificado, isTrue);
      expect(res304Weak.etag, equals('W/"etag-weak-2"'));

      // 5. HTTP 304 inesperado sem If-None-Match -> Fail-Fast HttpException com HTTP 304
      modoR2 = '304_sem_etag_cabecalho';
      await expectLater(
        clienteJwt.buscarSnapshotRemoto(),
        throwsA(
          isA<HttpException>().having(
            (e) => e.message,
            'message',
            contains('HTTP 304'),
          ),
        ),
      );

      // 6. Chave publishable no Supabase + HTTP 200 com weak ETag e altimetria
      modoR2 = 'ok_weak';
      modoSupabase = 'direto_atual';
      final clientePublishable = ClienteClimaAltimetriaSupabase(
        urlBaseSupabase: 'http://127.0.0.1:${servidorSupabase.port}',
        urlBaseClimaDinamico: 'http://127.0.0.1:${servidorR2.port}',
        chaveAnonima: 'sb_publishable_chave_curta',
      );
      final resWeak200 = await clientePublishable.buscarSnapshotRemoto(
        incluirAltimetria: true,
      );
      expect(resWeak200.naoModificado, isFalse);
      expect(resWeak200.etag, equals('W/"etag-weak-1"'));
      expect(apiKeySupabase, equals('sb_publishable_chave_curta'));
      expect(authSupabase, isNull);
      expect(
        resWeak200.snapshot!.altimetriaPorPico['cipo']!.altitudePicoMetros,
        equals(1120),
      );

      // 7. Histórico de chuva observada permanece no Supabase
      final historico = await clienteJwt.buscarHistoricoChuva(
        dataMinima: DateTime.utc(2026, 12, 2),
      );
      expect(queryDataHistorico, equals('gte.2026-12-02'));
      expect(historico, hasLength(2));
      expect(historico.first.milimetros, closeTo(11.2, 1e-6));
      expect(historico.last.status, equals(StatusMedicaoChuva.semMedicao));
      expect(historico.last.milimetros, isNull);

      // 8. Erros Fail-Fast: 404, 503, Protobuf corrompido, altimetria vazia/500, histórico inválido/503
      modoR2 = 'erro_404';
      await expectLater(
        clienteJwt.buscarSnapshotRemoto(),
        throwsA(
          isA<HttpException>().having(
            (e) => e.message,
            'message',
            contains('HTTP 404'),
          ),
        ),
      );

      modoR2 = 'erro_503';
      await expectLater(
        clienteJwt.buscarSnapshotRemoto(),
        throwsA(isA<HttpException>()),
      );

      modoR2 = 'corrompido';
      await expectLater(
        clienteJwt.buscarSnapshotRemoto(),
        throwsA(isA<InvalidProtocolBufferException>()),
      );

      modoR2 = 'ok_strong';
      modoSupabase = 'ambos_vazios';
      await expectLater(
        clienteJwt.buscarSnapshotRemoto(incluirAltimetria: true),
        throwsA(isA<HttpException>()),
      );

      modoSupabase = 'historico_objeto_invalido';
      await expectLater(
        clienteJwt.buscarHistoricoChuva(dataMinima: DateTime.utc(2026, 12, 2)),
        throwsFormatException,
      );

      modoSupabase = 'erro_500';
      await expectLater(
        clienteJwt.buscarSnapshotRemoto(incluirAltimetria: true),
        throwsA(isA<HttpException>()),
      );
      await expectLater(
        clienteJwt.buscarHistoricoChuva(dataMinima: DateTime.utc(2026, 12, 2)),
        throwsA(isA<HttpException>()),
      );

      expect(requisicoesR2, greaterThan(5));
      expect(requisicoesEstadoClimaLegado, equals(0));

      // Porta fechada simula IndiceEtagOffline -> propaga exceção de rede com stackTrace
      final servidorFechado = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final portaFechada = servidorFechado.port;
      await servidorFechado.close(force: true);
      final clienteOffline = ClienteClimaAltimetriaSupabase(
        urlBaseSupabase: 'http://127.0.0.1:$portaFechada',
        urlBaseClimaDinamico: 'http://127.0.0.1:$portaFechada',
        chaveAnonima: 'sb_publishable_offline',
      );
      await expectLater(
        clienteOffline.buscarSnapshotRemoto(),
        throwsA(isA<Exception>()),
      );

      final clientePadrao = ClienteClimaAltimetriaSupabase();
      expect(clientePadrao.urlBaseSupabase, isNotEmpty);
      expect(clientePadrao.urlBaseClimaDinamico, isNotEmpty);
    },
  );
}
