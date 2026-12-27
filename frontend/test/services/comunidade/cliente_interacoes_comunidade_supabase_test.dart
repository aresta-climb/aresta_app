// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/openapi/generated/dart/interacoes_comunidade.dart';
import 'package:frontend/data/modelos/interacao_via.dart';
import 'package:frontend/data/modelos/item_fila_interacao.dart';
import 'package:frontend/services/comunidade/cliente_interacoes_comunidade_supabase.dart';
import 'package:frontend/services/http/cliente_http_aresta.dart';
import '../../fakes/cliente_http_fake.dart';

void main() {
  late HttpServer servidor;
  late String baseUrl;
  Map<String, dynamic>? ultimoPayloadRecebido;
  String? ultimoMetodoHttp;
  String? ultimoAuthHeader;
  String? ultimoApikeyHeader;
  String? ultimoPreferHeader;
  Uri? ultimaUriRequisitada;
  int statusResposta = 200;
  Object corpoRespostaGet = <Map<String, dynamic>>[];

  setUp(() async {
    HttpOverrides.global = null;
    ultimoPayloadRecebido = null;
    ultimoMetodoHttp = null;
    ultimoAuthHeader = null;
    ultimoApikeyHeader = null;
    ultimoPreferHeader = null;
    ultimaUriRequisitada = null;
    statusResposta = 200;
    corpoRespostaGet = <Map<String, dynamic>>[];

    servidor = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    baseUrl = 'http://127.0.0.1:${servidor.port}/';

    servidor.listen((req) async {
      ultimoMetodoHttp = req.method;
      ultimoAuthHeader = req.headers.value('authorization');
      ultimoApikeyHeader = req.headers.value('apikey');
      ultimoPreferHeader = req.headers.value('prefer');
      ultimaUriRequisitada = req.uri;
      if (req.method == 'POST' || req.method == 'PATCH') {
        final texto = await utf8.decoder.bind(req).join();
        ultimoPayloadRecebido = texto.isNotEmpty
            ? jsonDecode(texto) as Map<String, dynamic>
            : null;
        req.response.statusCode = statusResposta == 200
            ? (req.method == 'POST' ? 201 : 204)
            : statusResposta;
        await req.response.close();
      } else if (req.method == 'DELETE') {
        ultimoPayloadRecebido = null;
        req.response.statusCode = statusResposta == 200 ? 204 : statusResposta;
        await req.response.close();
      } else {
        req.response.statusCode = statusResposta;
        req.response.headers.contentType = ContentType.json;
        req.response.write(jsonEncode(corpoRespostaGet));
        await req.response.close();
      }
    });
  });

  tearDown(() async {
    await servidor.close(force: true);
  });

  test(
    'insere voto com pico_id sem coluna status e envia JWT Bearer sem confundir apikey',
    () async {
      final cliente = ClienteInteracoesComunidadeSupabase(
        resolvedorBaseUrl: () => baseUrl,
        resolvedorAnonKey: () => 'sb_publishable_teste123',
      );

      final voto = ItemFilaInteracao.votoGrau(
        picoId: 'br_mg_serra_do_cipo',
        autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        autorNomePublico: 'Mariana',
        escaladaUid: 'x8siJek3FiG3aB',
        deltaGrau: 1,
        grauSugerido: 26,
      );
      await cliente.inserirInteracao(voto, accessToken: 'jwt-atleta');
      expect(ultimoApikeyHeader, 'sb_publishable_teste123');
      expect(ultimoAuthHeader, 'Bearer jwt-atleta');
      expect(ultimaUriRequisitada?.path, rotaInserirInteracaoComunidade);
      expect(ultimoPayloadRecebido!.containsKey('id'), isFalse);
      expect(ultimoPayloadRecebido!.containsKey('status'), isFalse);
      expect(ultimoPayloadRecebido!['pico_id'], 'br_mg_serra_do_cipo');
      expect(ultimoPayloadRecebido!['tipo'], 'VOTO_GRAU');
      expect(ultimoPayloadRecebido!['delta_grau'], 1);

      statusResposta = 403;
      await expectLater(
        () => cliente.inserirInteracao(voto, accessToken: 'jwt-atleta'),
        throwsA(
          isA<ExcecaoHttpInteracoesComunidade>()
              .having((e) => e.codigoStatusHttp, 'codigoStatusHttp', 403)
              .having((e) => e.toString(), 'toString', contains('403')),
        ),
      );
    },
  );

  test(
    'buscarInteracoesRelacionadasAoAutor exige accessToken não vazio, envia GET autenticado e propaga erro HTTP',
    () async {
      corpoRespostaGet = [
        {
          'id': 'f47ac10b-58cc-4372-a567-0e02b2c3d479',
          'pico_id': 'br_mg_serra_do_cipo',
          'autor_id_publico': 'c3Lk9P1x4Vw8Mn',
          'autor_nome_publico': 'Mariana',
          'escalada_uid': 'x8siJek3FiG3aB',
          'tipo': 'ALERTA_SEGURANCA',
          'categoria_alerta': 'FAUNA',
          'alerta_alvo_uid': 'alertaAbelha01',
          'criado_em': '2026-11-19T18:00:00Z',
        },
      ];

      final cliente = ClienteInteracoesComunidadeSupabase(
        resolvedorBaseUrl: () => baseUrl,
        resolvedorAnonKey: () => 'sb_publishable_teste123',
      );

      await expectLater(
        () => cliente.buscarInteracoesRelacionadasAoAutor(accessToken: '   '),
        throwsA(
          isA<ExcecaoHttpInteracoesComunidade>().having(
            (e) => e.codigoStatusHttp,
            'codigoStatusHttp',
            401,
          ),
        ),
      );

      final lista = await cliente.buscarInteracoesRelacionadasAoAutor(
        accessToken: 'jwt-mariana',
      );
      expect(ultimoApikeyHeader, 'sb_publishable_teste123');
      expect(ultimoAuthHeader, 'Bearer jwt-mariana');
      expect(ultimaUriRequisitada?.path, rotaListarInteracoesComunidade);
      expect(ultimaUriRequisitada?.query, contains('order=criado_em.asc'));
      expect(ultimaUriRequisitada?.query, isNot(contains('status=')));
      expect(lista, hasLength(1));
      expect(lista.single.picoId, 'br_mg_serra_do_cipo');

      statusResposta = 401;
      await expectLater(
        () => cliente.buscarInteracoesRelacionadasAoAutor(
          accessToken: 'jwt-expirado',
        ),
        throwsA(
          isA<ExcecaoHttpInteracoesComunidade>().having(
            (e) => e.codigoStatusHttp,
            'codigoStatusHttp',
            401,
          ),
        ),
      );

      // Valida resolvedores padrão do RemoteConfig usando ClienteHttpAresta.paraTestes
      Uri? uriPadraoConsultada;
      final clientePadrao = ClienteInteracoesComunidadeSupabase(
        clienteHttp: ClienteHttpAresta.paraTestes(
          ClienteHttpFake.comRequisicao((req) async {
            uriPadraoConsultada = req.url;
            return Response('[]', 200);
          }),
        ),
      );
      expect(
        await clientePadrao.buscarInteracoesRelacionadasAoAutor(
          accessToken: 'jwt-padrao',
        ),
        isEmpty,
      );
      expect(uriPadraoConsultada?.path, rotaListarInteracoesComunidade);
    },
  );

  test(
    'inclui id UUID ao inserir comentário e executa PATCH/DELETE autenticados sem filtro status',
    () async {
      final cliente = ClienteInteracoesComunidadeSupabase(
        resolvedorBaseUrl: () => baseUrl,
        resolvedorAnonKey: () => 'sb_publishable_teste123',
      );

      final comentario = ItemFilaInteracao.comentario(
        id: 'f47ac10b-58cc-4372-a567-0e02b2c3d479',
        picoId: 'br_mg_serra_do_cipo',
        autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        autorNomePublico: 'Mariana',
        escaladaUid: 'x8siJek3FiG3aB',
        textoComentario: 'Beta inicial',
      );
      await cliente.inserirInteracao(comentario, accessToken: 'jwt-mariana');
      expect(ultimoMetodoHttp, 'POST');
      expect(
        ultimoPayloadRecebido!['id'],
        'f47ac10b-58cc-4372-a567-0e02b2c3d479',
      );
      expect(ultimoPayloadRecebido!['pico_id'], 'br_mg_serra_do_cipo');

      await cliente.atualizarComentario(
        comentarioId: comentario.id,
        autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        novoTexto: 'Beta editado',
        accessToken: 'jwt-mariana',
      );
      expect(ultimoMetodoHttp, 'PATCH');
      expect(ultimoAuthHeader, 'Bearer jwt-mariana');
      expect(ultimoPreferHeader, 'return=minimal');
      expect(ultimaUriRequisitada?.path, rotaAtualizarInteracaoComunidade);
      expect(ultimaUriRequisitada?.query, contains('id=eq.${comentario.id}'));
      expect(ultimaUriRequisitada?.query, contains('tipo=eq.COMENTARIO'));
      expect(ultimaUriRequisitada?.query, isNot(contains('status=')));
      expect(ultimoPayloadRecebido, {'texto_comentario': 'Beta editado'});

      await cliente.excluirComentario(
        comentarioId: comentario.id,
        autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        accessToken: 'jwt-mariana',
      );
      expect(ultimoMetodoHttp, 'DELETE');
      expect(ultimaUriRequisitada?.path, rotaExcluirInteracaoComunidade);
      expect(ultimaUriRequisitada?.query, contains('id=eq.${comentario.id}'));
      expect(ultimaUriRequisitada?.query, isNot(contains('status=')));

      await cliente.atualizarAlerta(
        alertaAlvoUid: 'alertaAbelha01',
        autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        categoria: CategoriaAlertaSeguranca.protecaoPrecaria,
        detalhe: 'Chapeleta 2 girando',
        accessToken: 'jwt-mariana',
      );
      expect(ultimoMetodoHttp, 'PATCH');
      expect(
        ultimaUriRequisitada?.query,
        contains('alerta_alvo_uid=eq.alertaAbelha01'),
      );
      expect(ultimaUriRequisitada?.query, isNot(contains('status=')));
      expect(ultimoPayloadRecebido, {
        'categoria_alerta': 'PROTECAO_PRECARIA',
        'texto_comentario': 'Chapeleta 2 girando',
      });

      await cliente.atualizarAlerta(
        alertaAlvoUid: 'alertaAbelha01',
        autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        categoria: CategoriaAlertaSeguranca.fauna,
        detalhe: '   ',
        accessToken: 'jwt-mariana',
      );
      expect(ultimoPayloadRecebido, {
        'categoria_alerta': 'FAUNA',
        'texto_comentario': null,
      });

      await cliente.excluirAlerta(
        alertaAlvoUid: 'alertaAbelha01',
        autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        accessToken: 'jwt-mariana',
      );
      expect(ultimoMetodoHttp, 'DELETE');
      expect(ultimaUriRequisitada?.query, contains('tipo=eq.ALERTA_SEGURANCA'));
      expect(ultimaUriRequisitada?.query, isNot(contains('status=')));

      statusResposta = 403;
      await expectLater(
        () => cliente.excluirAlerta(
          alertaAlvoUid: 'alertaAbelha01',
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          accessToken: 'jwt-mariana',
        ),
        throwsA(
          isA<ExcecaoHttpInteracoesComunidade>().having(
            (e) => e.codigoStatusHttp,
            'codigoStatusHttp',
            403,
          ),
        ),
      );
    },
  );

  test(
    'codifica parâmetros de query PostgREST com Uri.replace impedindo injeção via &, # e %',
    () async {
      final cliente = ClienteInteracoesComunidadeSupabase(
        resolvedorBaseUrl: () => baseUrl,
        resolvedorAnonKey: () => 'sb_publishable_teste123',
      );

      await cliente.atualizarComentario(
        comentarioId: 'abc&or=(id.neq.0)#frag%20',
        autorIdPublico: 'autor&injetado=1',
        novoTexto: 'Seguro',
        accessToken: 'jwt-mariana',
      );

      expect(
        ultimaUriRequisitada?.queryParameters['id'],
        equals('eq.abc&or=(id.neq.0)#frag%20'),
      );
      expect(
        ultimaUriRequisitada?.queryParameters['autor_id_publico'],
        equals('eq.autor&injetado=1'),
      );
      expect(ultimaUriRequisitada?.queryParameters.containsKey('or'), isFalse);
      expect(
        ultimaUriRequisitada?.queryParameters.containsKey('injetado'),
        isFalse,
      );
      expect(ultimaUriRequisitada?.fragment, isEmpty);
    },
  );
}
