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
    'ClienteClimaAltimetriaSupabase gerencia cabecalhos JWT e publishable, recorre a copia_seguranca e falha em HTTP 503 ou slots vazios',
    () async {
      var modoServidor = 'fallback_seguranca';
      String? authRecebido;
      String? apiKeyRecebida;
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
                      'vento_rumo_graus': 40.0,
                      'vento_kmh': 19.0,
                      'contorno_externo': [
                        [-44.0, -19.8],
                        [-43.1, -19.7],
                        [-43.5, -18.9],
                      ],
                    },
                  ],
                  'chuva_por_pico': {
                    'cipo': [
                      {
                        'data': '2026-11-24',
                        'mm': 9.4,
                        'bolha_id': 'frente_cipo',
                      },
                    ],
                  },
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
        snapApenasClima.saudeFontes['radar_rainviewer']?.status,
        equals(StatusSaudeFonteClima.falha),
      );
      expect(snapApenasClima.altimetriaPorPico, isEmpty);
      expect(requisicoesAltimetria, equals(0));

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

      final clientePadrao = ClienteClimaAltimetriaSupabase();
      expect(clientePadrao.urlBaseSupabase, isNotEmpty);
    },
  );
}
