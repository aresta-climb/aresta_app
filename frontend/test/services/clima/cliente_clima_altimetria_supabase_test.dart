// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/modelos_clima_pico.dart';
import 'package:frontend/services/clima/cliente_clima_altimetria_supabase.dart';
import 'package:frontend/services/http/cliente_http_aresta.dart';

void main() {
  HttpOverrides.global = null;

  test(
    'ClienteClimaAltimetriaSupabase gerencia cabeçalhos JWT/publishable, fallback de slot e consulta de historico_chuva_picos',
    () async {
      var modoServidor = 'fallback_seguranca';
      String? authRecebido;
      String? apiKeyRecebida;
      String? queryDataHistorico;
      final servidor = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => servidor.close(force: true));

      var requisicoesAltimetria = 0;
      servidor.listen((HttpRequest req) async {
        authRecebido = req.headers.value('authorization');
        apiKeyRecebida = req.headers.value('apikey');
        req.response.headers.contentType = ContentType.json;
        final slot = req.uri.queryParameters['slot'] ?? '';
        if (req.uri.path.endsWith('/snapshots_altimetria_picos')) {
          requisicoesAltimetria++;
        }

        if (modoServidor == 'erro_500') {
          req.response.statusCode = 503;
          req.response.write('Unavailable');
          await req.response.close();
          return;
        }
        if (modoServidor == 'ambos_vazios') {
          req.response.write('[]');
          await req.response.close();
          return;
        }
        if (req.uri.path.endsWith('/historico_chuva_picos')) {
          queryDataHistorico = req.uri.queryParameters['data'];
          if (modoServidor == 'historico_objeto_invalido') {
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

        if (req.uri.path.endsWith('/estado_clima_picos')) {
          if (slot == 'eq.atual' && modoServidor == 'fallback_seguranca') {
            req.response.write('[]');
          } else {
            req.response.write(
              jsonEncode([
                {
                  'slot': slot.replaceFirst('eq.', ''),
                  'gerado_em': '2026-11-25T12:00:00Z',
                  'bolhas_chuva': [
                    {
                      'id': 'frente_cipo',
                      'lat': -19.34,
                      'lon': -43.62,
                      'intensidade_mm_h': 3.2,
                      'vento_rumo_graus': 99.0,
                      'vento_kmh': 99.0,
                      'deslocamento_rumo_graus': 40.0,
                      'deslocamento_kmh': 19.0,
                      'fonte_deslocamento': 'radar',
                      'contorno_externo': [
                        [-44.0, -19.8],
                        [-43.1, -19.7],
                        [-43.5, -18.9],
                      ],
                    },
                  ],
                  'chuva_24h_por_pico': {
                    'cipo': {
                      'status': 'medido',
                      'mm': 9.4,
                      'estacao_nome': 'Santana do Riacho',
                      'distancia_km': 7.4,
                    },
                  },
                  'picos_sob_radar': ['cipo'],
                  'saude_fontes': {
                    'radar_rainviewer': {
                      'status': 'falha',
                      'verificado_em': '2026-11-25T11:58:00Z',
                      'detalhe': 'Catálogo RainViewer HTTP 503',
                    },
                  },
                },
              ]),
            );
          }
        } else if (req.uri.path.endsWith('/snapshots_altimetria_picos')) {
          if (slot == 'eq.atual' && modoServidor == 'fallback_seguranca') {
            req.response.write('[]');
          } else {
            req.response.write(
              jsonEncode([
                {
                  'slot': slot.replaceFirst('eq.', ''),
                  'gerado_em': '2026-11-25T12:00:00Z',
                  'altimetria_por_pico': {
                    'cipo': {'altitude_base_m': 810, 'altitude_pico_m': 1120},
                  },
                },
              ]),
            );
          }
        }
        await req.response.close();
      });

      final clienteJwt = ClienteClimaAltimetriaSupabase(
        urlBaseSupabase: 'http://127.0.0.1:${servidor.port}/',
        chaveAnonima: 'eyJhbGciOiJIUzI1NiJ9.teste',
        clienteHttp: ClienteHttpAresta.instancia,
      );

      final snapApenasClima = await clienteJwt.buscarSnapshotRemoto();
      expect(authRecebido, equals('Bearer eyJhbGciOiJIUzI1NiJ9.teste'));
      expect(snapApenasClima.bolhasChuva.single.id, equals('frente_cipo'));
      expect(
        snapApenasClima.bolhasChuva.single.deslocamentoRumoGraus,
        closeTo(40.0, 1e-6),
      );
      expect(snapApenasClima.chuva24hPorPico['cipo']?.milimetros, closeTo(9.4, 1e-6));
      expect(snapApenasClima.picosSobRadar, contains('cipo'));
      expect(
        snapApenasClima.saudeFontes['radar_rainviewer']?.status,
        equals(StatusSaudeFonteClima.falha),
      );
      expect(snapApenasClima.altimetriaPorPico, isEmpty);
      expect(requisicoesAltimetria, equals(0));

      final historico = await clienteJwt.buscarHistoricoChuva(
        dataMinima: DateTime.utc(2026, 12, 2),
      );
      expect(queryDataHistorico, equals('gte.2026-12-02'));
      expect(historico, hasLength(2));
      expect(historico.first.milimetros, closeTo(11.2, 1e-6));
      expect(historico.last.status, equals(StatusMedicaoChuva.semMedicao));
      expect(historico.last.milimetros, isNull);

      final snapSeg = await clienteJwt.buscarSnapshotRemoto(
        incluirAltimetria: true,
      );
      expect(requisicoesAltimetria, greaterThan(0));
      expect(
        snapSeg.altimetriaPorPico['cipo']!.altitudePicoMetros,
        equals(1120),
      );

      modoServidor = 'direto_atual';
      final clientePublishable = ClienteClimaAltimetriaSupabase(
        urlBaseSupabase: 'http://127.0.0.1:${servidor.port}',
        chaveAnonima: 'sb_publishable_chave_curta',
      );
      final snapAtual = await clientePublishable.buscarSnapshotRemoto(
        incluirAltimetria: true,
      );
      expect(apiKeyRecebida, equals('sb_publishable_chave_curta'));
      expect(authRecebido, isNull);
      expect(
        snapAtual.altimetriaPorPico['cipo']!.altitudePicoMetros,
        equals(1120),
      );

      modoServidor = 'historico_objeto_invalido';
      await expectLater(
        clienteJwt.buscarHistoricoChuva(dataMinima: DateTime.utc(2026, 12, 2)),
        throwsFormatException,
      );

      modoServidor = 'ambos_vazios';
      await expectLater(
        clienteJwt.buscarSnapshotRemoto(),
        throwsA(isA<HttpException>()),
      );

      modoServidor = 'erro_500';
      await expectLater(
        clienteJwt.buscarSnapshotRemoto(),
        throwsA(isA<HttpException>()),
      );
      await expectLater(
        clienteJwt.buscarHistoricoChuva(dataMinima: DateTime.utc(2026, 12, 2)),
        throwsA(isA<HttpException>()),
      );

      final clientePadrao = ClienteClimaAltimetriaSupabase();
      expect(clientePadrao.urlBaseSupabase, isNotEmpty);
    },
  );
}
