// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/openapi/generated/dart/clima.dart';
import 'package:frontend/aresta_api/openapi/generated/dart/clima_dinamico.dart';
import 'package:frontend/aresta_api/openapi/generated/dart/perfil.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/aresta_api/proto/generated/dinamico.pb.dart';
import 'package:frontend/aresta_api/proto/generated/indice.pb.dart';
import '../../../tool/release_tools/servidor_smoke_ci.dart';

void main() {
  HttpOverrides.global = null;

  group('ServidorSmokeCi', () {
    late ServidorSmokeCi servidor;

    setUp(() async {
      HttpOverrides.global = null;
      servidor = await ServidorSmokeCi.iniciar(tokenEsperado: 'tok_secreto');
    });

    tearDown(() async {
      await servidor.encerrar();
    });

    test(
      'emite id_token OIDC, valida sessão GoTrue, serve Indice/Croqui Protobuf v5 com SHA-256 exato e recebe relatório',
      () async {
        final client = HttpClient();
        addTearDown(client.close);

        // 1. Solicita idToken OIDC vinculado a rawNonce
        final reqOidc = await client.postUrl(
          servidor.uriLocalHost.replace(path: '/__smoke__/oidc-token'),
        );
        reqOidc.headers.contentType = ContentType.json;
        reqOidc.write(jsonEncode(<String, dynamic>{
          'rawNonce': 'nonce_bruto_123',
          'webClientId': 'client-aresta',
        }));
        final respOidc = await reqOidc.close();
        expect(respOidc.statusCode, 200);
        final jsonOidc = jsonDecode(
          await utf8.decoder.bind(respOidc).join(),
        ) as Map<String, dynamic>;
        final idToken = jsonOidc['idToken'] as String;
        expect(idToken.split('.').length, 3);

        // 2. Rejeita nonce ausente ou divergente em /auth/v1/token?grant_type=id_token
        for (final nonceInvalido in <String?>[null, '', 'nonce_errado']) {
          final reqInvalido = await client.postUrl(
            servidor.uriLocalHost.replace(
              path: '/auth/v1/token',
              query: 'grant_type=id_token',
            ),
          );
          reqInvalido.headers.contentType = ContentType.json;
          reqInvalido.write(jsonEncode(<String, dynamic>{
            'provider': 'google',
            'id_token': idToken,
            'nonce': ?nonceInvalido,
          }));
          final respInvalido = await reqInvalido.close();
          await respInvalido.drain<void>();
          expect(respInvalido.statusCode, 401);
        }

        // 3. Aceita nonce válido em /auth/v1/token
        final reqToken = await client.postUrl(
          servidor.uriLocalHost.replace(
            path: '/auth/v1/token',
            query: 'grant_type=id_token',
          ),
        );
        reqToken.headers.contentType = ContentType.json;
        reqToken.write(jsonEncode(<String, dynamic>{
          'provider': 'google',
          'id_token': idToken,
          'nonce': 'nonce_bruto_123',
        }));
        final respToken = await reqToken.close();
        expect(respToken.statusCode, 200);
        final sessao = jsonDecode(
          await utf8.decoder.bind(respToken).join(),
        ) as Map<String, dynamic>;
        expect(sessao['access_token'], isNotEmpty);

        // 4. Serve Indice e Croqui Protobuf reais com SHA-256 consistente
        final reqIndice = await client.getUrl(
          servidor.uriLocalHost.replace(path: '/indice.binarypb'),
        );
        final respIndice = await reqIndice.close();
        expect(respIndice.statusCode, 200);
        final bytesIndice = await respIndice.fold<List<int>>(
          <int>[],
          (acc, chunk) => acc..addAll(chunk),
        );
        final indice = Indice.fromBuffer(bytesIndice);
        expect(indice.croquis, isNotEmpty);
        final resumo = indice.croquis.first;
        expect(resumo.id, ServidorSmokeCi.idCroquiSmoke);

        final reqCroqui = await client.getUrl(
          servidor.uriLocalHost.replace(path: '/${resumo.caminhoRelativo}'),
        );
        final respCroqui = await reqCroqui.close();
        expect(respCroqui.statusCode, 200);
        final bytesCroqui = await respCroqui.fold<List<int>>(
          <int>[],
          (acc, chunk) => acc..addAll(chunk),
        );
        expect(
          sha256.convert(bytesCroqui).toString(),
          equals(resumo.checksumSha256Croqui),
        );
        final croqui = Croqui.fromBuffer(bytesCroqui);
        expect(croqui.picos, isNotEmpty);

        // 4b. Serve CRUD em memória para /rest/v1/cadenas (sincronização da caderneta)
        final reqUpsertCadena = await client.postUrl(
          servidor.uriLocalHost.replace(
            path: '/rest/v1/cadenas',
            query: 'on_conflict=id',
          ),
        );
        reqUpsertCadena.headers.contentType = ContentType.json;
        reqUpsertCadena.write(jsonEncode(<Map<String, dynamic>>[
          <String, dynamic>{
            'id': 'cad-smoke-1',
            'user_id': 'usr_smoke_ci',
            'escalada_uid': ServidorSmokeCi.uidEscaladaSmoke,
            'data_ascensao': '2026-11-22T00:00:00.000Z',
            'tipo_ascensao': 1,
            'tipo_escalada': 1,
            'tentativas': 1,
            'notas_privadas': 'Smoke',
            'criado_em': '2026-11-22T00:00:00.000Z',
          },
        ]));
        final respUpsertCadena = await reqUpsertCadena.close();
        await respUpsertCadena.drain<void>();
        expect(respUpsertCadena.statusCode, 201);

        final reqGetCadenas = await client.getUrl(
          servidor.uriLocalHost.replace(path: '/rest/v1/cadenas'),
        );
        final respGetCadenas = await reqGetCadenas.close();
        final listaCadenas = jsonDecode(
          await utf8.decoder.bind(respGetCadenas).join(),
        ) as List<dynamic>;
        expect(listaCadenas, hasLength(1));

        // 5. Rejeita token errado em /__smoke__/relatorio e aceita o correto
        final reqProibido = await client.postUrl(
          servidor.uriLocalHost.replace(path: '/__smoke__/relatorio'),
        );
        reqProibido.write(jsonEncode(<String, dynamic>{'token': 'errado'}));
        final respProibido = await reqProibido.close();
        await respProibido.drain<void>();
        expect(respProibido.statusCode, 403);

        final futuroRelatorio = servidor.aguardarRelatorio();
        final reqRel = await client.postUrl(
          servidor.uriLocalHost.replace(path: '/__smoke__/relatorio'),
        );
        reqRel.write(jsonEncode(<String, dynamic>{
          'token': 'tok_secreto',
          'sucesso': true,
          'etapas': <String>['login_oidc_ok', 'croqui_aberto', 'cadena_salva'],
        }));
        final respRel = await reqRel.close();
        await respRel.drain<void>();
        expect(respRel.statusCode, 200);

        final recebido = await futuroRelatorio;
        expect(recebido['sucesso'], isTrue);
      },
    );

    test(
      'suporta Magic Code OTP, rejeita grant_type legado, suporta refresh_token, fila_interacoes com falha 503 e ciclo completo de carência/offline/cancelamento (PEA-0036)',
      () async {
        final client = HttpClient();
        addTearDown(client.close);

        // 1. Magic Code OTP (/auth/v1/otp e /auth/v1/verify)
        final reqOtp = await client.postUrl(
          servidor.uriLocalHost.replace(path: '/auth/v1/otp'),
        );
        reqOtp.headers.contentType = ContentType.json;
        reqOtp.write(jsonEncode(<String, dynamic>{
          'email': 'escalador@arestaclimb.com',
          'create_user': true,
        }));
        final respOtp = await reqOtp.close();
        await respOtp.drain<void>();
        expect(respOtp.statusCode, 200);

        final reqVerifyErrado = await client.postUrl(
          servidor.uriLocalHost.replace(path: '/auth/v1/verify'),
        );
        reqVerifyErrado.headers.contentType = ContentType.json;
        reqVerifyErrado.write(jsonEncode(<String, dynamic>{
          'type': 'email',
          'email': 'escalador@arestaclimb.com',
          'token': '000000',
        }));
        final respVerifyErrado = await reqVerifyErrado.close();
        await respVerifyErrado.drain<void>();
        expect(respVerifyErrado.statusCode, 401);

        final reqVerifyOk = await client.postUrl(
          servidor.uriLocalHost.replace(path: '/auth/v1/verify'),
        );
        reqVerifyOk.headers.contentType = ContentType.json;
        reqVerifyOk.write(jsonEncode(<String, dynamic>{
          'type': 'email',
          'email': 'escalador@arestaclimb.com',
          'token': ServidorSmokeCi.codigoOtpSmoke,
        }));
        final respVerifyOk = await reqVerifyOk.close();
        expect(respVerifyOk.statusCode, 200);
        final jsonOtp = jsonDecode(
          await utf8.decoder.bind(respVerifyOk).join(),
        ) as Map<String, dynamic>;
        expect(jsonOtp['access_token'], isNotEmpty);
        expect(jsonOtp['refresh_token'], isNotEmpty);

        final refreshToken = jsonOtp['refresh_token'] as String;
        expect(refreshToken, isNotEmpty);

        // 2. Rejeita grant_type legado não suportado (ex.: pkce) com HTTP 400
        final reqGrantInvalido = await client.postUrl(
          servidor.uriLocalHost.replace(
            path: '/auth/v1/token',
            query: 'grant_type=pkce',
          ),
        );
        reqGrantInvalido.headers.contentType = ContentType.json;
        reqGrantInvalido.write(jsonEncode(<String, dynamic>{
          'auth_code': 'qualquer',
          'code_verifier': 'qualquer',
        }));
        final respGrantInvalido = await reqGrantInvalido.close();
        await respGrantInvalido.drain<void>();
        expect(respGrantInvalido.statusCode, 400);

        // 3. Renovação via refresh_token
        final reqRefresh = await client.postUrl(
          servidor.uriLocalHost.replace(
            path: '/auth/v1/token',
            query: 'grant_type=refresh_token',
          ),
        );
        reqRefresh.headers.contentType = ContentType.json;
        reqRefresh.write(jsonEncode(<String, dynamic>{
          'refresh_token': refreshToken,
        }));
        final respRefresh = await reqRefresh.close();
        expect(respRefresh.statusCode, 200);
        final jsonRefresh = jsonDecode(
          await utf8.decoder.bind(respRefresh).join(),
        ) as Map<String, dynamic>;
        expect(jsonRefresh['access_token'], contains('renovado'));

        // 4. Fila de interações semeada + falha 503 controlada + CRUD
        final reqGetInicial = await client.getUrl(
          servidor.uriLocalHost.replace(
            path: '/rest/v1/fila_interacoes',
            queryParameters: <String, String>{
              'escalada_uid': 'eq.${ServidorSmokeCi.uidEscaladaSmoke}',
              'status': 'eq.PENDENTE',
            },
          ),
        );
        final respGetInicial = await reqGetInicial.close();
        expect(respGetInicial.statusCode, 200);
        final listaInicial = jsonDecode(
          await utf8.decoder.bind(respGetInicial).join(),
        ) as List<dynamic>;
        expect(listaInicial, hasLength(1));
        expect(listaInicial.first['alerta_alvo_uid'], 'altFaunaSmk001');

        // Ativa 1 falha 503 na próxima escrita
        final reqArmarFalha = await client.postUrl(
          servidor.uriLocalHost.replace(
            path: '/__smoke__/falhar-proxima-escrita-fila',
          ),
        );
        reqArmarFalha.headers.contentType = ContentType.json;
        reqArmarFalha.write(jsonEncode(<String, dynamic>{'quantidade': 1}));
        final respArmarFalha = await reqArmarFalha.close();
        await respArmarFalha.drain<void>();
        expect(respArmarFalha.statusCode, 200);

        final reqPost503 = await client.postUrl(
          servidor.uriLocalHost.replace(path: '/rest/v1/fila_interacoes'),
        );
        reqPost503.headers.contentType = ContentType.json;
        reqPost503.write(jsonEncode(<String, dynamic>{
          'id': '00000000-0000-4000-8000-000000000099',
          'autor_id_publico': 'autSmokeCi0001',
          'autor_nome_publico': 'Escalador Smoke',
          'escalada_uid': ServidorSmokeCi.uidEscaladaSmoke,
          'tipo': 'COMENTARIO',
          'texto_comentario': 'Beta inicial',
        }));
        final respPost503 = await reqPost503.close();
        await respPost503.drain<void>();
        expect(respPost503.statusCode, 503);

        // Segunda escrita deve suceder normalmente
        final reqPost201 = await client.postUrl(
          servidor.uriLocalHost.replace(path: '/rest/v1/fila_interacoes'),
        );
        reqPost201.headers.contentType = ContentType.json;
        reqPost201.write(jsonEncode(<String, dynamic>{
          'id': '00000000-0000-4000-8000-000000000099',
          'autor_id_publico': 'autSmokeCi0001',
          'autor_nome_publico': 'Escalador Smoke',
          'escalada_uid': ServidorSmokeCi.uidEscaladaSmoke,
          'tipo': 'COMENTARIO',
          'texto_comentario': 'Beta inicial',
        }));
        final respPost201 = await reqPost201.close();
        await respPost201.drain<void>();
        expect(respPost201.statusCode, 201);

        // PATCH comentário
        final reqPatch = await client.patchUrl(
          servidor.uriLocalHost.replace(
            path: '/rest/v1/fila_interacoes',
            queryParameters: <String, String>{
              'id': 'eq.00000000-0000-4000-8000-000000000099',
              'autor_id_publico': 'eq.autSmokeCi0001',
              'tipo': 'eq.COMENTARIO',
            },
          ),
        );
        reqPatch.headers.contentType = ContentType.json;
        reqPatch.write(jsonEncode(<String, dynamic>{
          'texto_comentario': 'Beta editado',
        }));
        final respPatch = await reqPatch.close();
        await respPatch.drain<void>();
        expect(respPatch.statusCode, 204);

        // Sem perfil remoto, agendar/cancelar exclusão retorna 404 PT404; sem JWT retorna 401
        final reqAgendarSemJwt = await client.postUrl(
          servidor.uriLocalHost.replace(path: rotaAgendarExclusaoMinhaConta),
        );
        reqAgendarSemJwt.write('{}');
        final respAgendarSemJwt = await reqAgendarSemJwt.close();
        await respAgendarSemJwt.drain<void>();
        expect(respAgendarSemJwt.statusCode, 401);

        final reqAgendarSemPerfil = await client.postUrl(
          servidor.uriLocalHost.replace(path: rotaAgendarExclusaoMinhaConta),
        );
        reqAgendarSemPerfil.headers.set('Authorization', 'Bearer token-valido');
        reqAgendarSemPerfil.write('{}');
        final respAgendarSemPerfil = await reqAgendarSemPerfil.close();
        final bodySemPerfil = jsonDecode(
          await utf8.decoder.bind(respAgendarSemPerfil).join(),
        ) as Map<String, dynamic>;
        expect(respAgendarSemPerfil.statusCode, 404);
        expect(bodySemPerfil['code'], 'PT404');

        // Cria perfil remoto com idioma_preferido
        final reqCriarPerfil = await client.postUrl(
          servidor.uriLocalHost.replace(path: rotaUpsertPerfil),
        );
        reqCriarPerfil.headers.contentType = ContentType.json;
        reqCriarPerfil.write(jsonEncode(<String, dynamic>{
          'user_id': 'usr_smoke_ci',
          'autor_id_publico': 'autSmokeCi0001',
          'autor_nome_publico': 'Escalador Smoke',
          'idioma_preferido': 'pt-BR',
        }));
        final respCriarPerfil = await reqCriarPerfil.close();
        await respCriarPerfil.drain<void>();
        expect(respCriarPerfil.statusCode, 200);

        // Agendar exclusão (carência de 7 dias) é idempotente e oculta interações do autor
        final reqAgendar = await client.postUrl(
          servidor.uriLocalHost.replace(path: rotaAgendarExclusaoMinhaConta),
        );
        reqAgendar.headers.set('Authorization', 'Bearer token-valido');
        reqAgendar.write('{}');
        final respAgendar = await reqAgendar.close();
        expect(respAgendar.statusCode, 200);
        final jsonAgendar = jsonDecode(
          await utf8.decoder.bind(respAgendar).join(),
        ) as Map<String, dynamic>;
        final dataPrevista = jsonAgendar['exclusao_agendada_em'] as String;
        expect(DateTime.parse(dataPrevista).isUtc, isTrue);

        // Logout global registrado em /__smoke__/estado-exclusao
        final reqLogout = await client.postUrl(
          servidor.uriLocalHost.replace(
            path: rotaEncerrarSessaoAuth,
            queryParameters: const <String, String>{'scope': 'global'},
          ),
        );
        reqLogout.headers.set('Authorization', 'Bearer token-valido');
        final respLogout = await reqLogout.close();
        await respLogout.drain<void>();
        expect(respLogout.statusCode, 204);

        // Interações do autor ficam ocultas durante carência, mas de terceiros continuam visíveis
        final reqGetEmCarencia = await client.getUrl(
          servidor.uriLocalHost.replace(
            path: '/rest/v1/fila_interacoes',
            queryParameters: <String, String>{
              'escalada_uid': 'eq.${ServidorSmokeCi.uidEscaladaSmoke}',
            },
          ),
        );
        final respGetEmCarencia = await reqGetEmCarencia.close();
        final visiveisEmCarencia = jsonDecode(
          await utf8.decoder.bind(respGetEmCarencia).join(),
        ) as List<dynamic>;
        expect(
          visiveisEmCarencia.where((i) => i['autor_id_publico'] == 'autSmokeCi0001'),
          isEmpty,
        );
        expect(
          visiveisEmCarencia.where(
            (i) => i['autor_id_publico'] == ServidorSmokeCi.autorIdOutroSmoke,
          ),
          hasLength(1),
        );

        // Escritas em perfis, cadenas e fila_interacoes retornam 403 e contabilizam telemetria
        final reqWritePerfil = await client.postUrl(
          servidor.uriLocalHost.replace(path: rotaUpsertPerfil),
        );
        reqWritePerfil.headers.contentType = ContentType.json;
        reqWritePerfil.write(jsonEncode(<String, dynamic>{'autor_nome_publico': 'Bloqueado'}));
        final respWritePerfil = await reqWritePerfil.close();
        await respWritePerfil.drain<void>();
        expect(respWritePerfil.statusCode, 403);

        final reqWriteCadena = await client.postUrl(
          servidor.uriLocalHost.replace(path: '/rest/v1/cadenas'),
        );
        reqWriteCadena.headers.contentType = ContentType.json;
        reqWriteCadena.write(jsonEncode(<String, dynamic>{'id': 'cad-bloqueada'}));
        final respWriteCadena = await reqWriteCadena.close();
        await respWriteCadena.drain<void>();
        expect(respWriteCadena.statusCode, 403);

        final reqWriteFila = await client.postUrl(
          servidor.uriLocalHost.replace(path: '/rest/v1/fila_interacoes'),
        );
        reqWriteFila.headers.contentType = ContentType.json;
        reqWriteFila.write(jsonEncode(<String, dynamic>{'tipo': 'COMENTARIO'}));
        final respWriteFila = await reqWriteFila.close();
        await respWriteFila.drain<void>();
        expect(respWriteFila.statusCode, 403);

        // Modo offline destrói socket real nas rotas da API mantendo /__smoke__/* acessível
        final reqOff = await client.postUrl(
          servidor.uriLocalHost.replace(path: '/__smoke__/configurar-offline'),
        );
        reqOff.headers.contentType = ContentType.json;
        reqOff.write(jsonEncode(<String, dynamic>{'offline': true}));
        final respOff = await reqOff.close();
        await respOff.drain<void>();
        expect(respOff.statusCode, 200);

        await expectLater(
          () async {
            final reqBloq = await client.getUrl(
              servidor.uriLocalHost.replace(path: rotaConsultarPerfis),
            );
            await reqBloq.close();
          },
          throwsA(anyOf(isA<HttpException>(), isA<SocketException>())),
        );

        final reqOn = await client.postUrl(
          servidor.uriLocalHost.replace(path: '/__smoke__/configurar-offline'),
        );
        reqOn.headers.contentType = ContentType.json;
        reqOn.write(jsonEncode(<String, dynamic>{'offline': false}));
        final respOn = await reqOn.close();
        await respOn.drain<void>();
        expect(respOn.statusCode, 200);

        // Telemetria de /__smoke__/estado-exclusao confirma tudo
        final reqEstado = await client.getUrl(
          servidor.uriLocalHost.replace(path: '/__smoke__/estado-exclusao'),
        );
        final respEstado = await reqEstado.close();
        final estado = jsonDecode(
          await utf8.decoder.bind(respEstado).join(),
        ) as Map<String, dynamic>;
        expect(estado['em_carencia'], isTrue);
        expect(estado['exclusao_agendada_em'], dataPrevista);
        expect(estado['idioma_preferido'], 'pt-BR');
        expect(estado['scopes_logout'], contains('global'));
        expect(estado['requisicoes_bloqueadas_offline'], greaterThanOrEqualTo(1));
        final bloqueadas =
            estado['escritas_bloqueadas_carencia'] as Map<String, dynamic>;
        expect(bloqueadas['perfis'], 1);
        expect(bloqueadas['cadenas'], 1);
        expect(bloqueadas['fila_interacoes'], 1);

        // Cancelar exclusão retorna 204 e volta a exibir interações do autor
        final reqCancelar = await client.postUrl(
          servidor.uriLocalHost.replace(path: rotaCancelarExclusaoMinhaConta),
        );
        reqCancelar.headers.set('Authorization', 'Bearer token-valido');
        reqCancelar.write('{}');
        final respCancelar = await reqCancelar.close();
        await respCancelar.drain<void>();
        expect(respCancelar.statusCode, 204);

        final reqGetAposCancelar = await client.getUrl(
          servidor.uriLocalHost.replace(
            path: '/rest/v1/fila_interacoes',
            queryParameters: <String, String>{
              'autor_id_publico': 'eq.autSmokeCi0001',
            },
          ),
        );
        final respGetAposCancelar = await reqGetAposCancelar.close();
        final visiveisAposCancelar = jsonDecode(
          await utf8.decoder.bind(respGetAposCancelar).join(),
        ) as List<dynamic>;
        expect(visiveisAposCancelar, hasLength(1));
      },
    );

    test(
      'serve Mapa Protobuf com imagem PNG SHA-256 consistente, Storage de avatares, avatar_url em perfis e snapshots de clima/altimetria',
      () async {
        final client = HttpClient();
        addTearDown(client.close);

        // 1. Verifica Mapa Protobuf + ArquivoExterno + GET da imagem PNG
        final reqCroqui = await client.getUrl(
          servidor.uriLocalHost.replace(
            path: '/croquis/serra_smoke_ci/compilado.binarypb',
          ),
        );
        final respCroqui = await reqCroqui.close();
        final bytesCroqui = await respCroqui.fold<List<int>>(
          <int>[],
          (acc, c) => acc..addAll(c),
        );
        final croqui = Croqui.fromBuffer(bytesCroqui);
        final setor = croqui.picos.first.setoresOuGrupos.first.setor.conteudo;
        expect(setor.mapas, isNotEmpty);
        final mapa = setor.mapas.first;
        expect(mapa.pontosDeInteresse, isNotEmpty);
        expect(mapa.referencias.first.alvoUid, ServidorSmokeCi.uidEscaladaSmoke);
        expect(croqui.arquivosExternos, isNotEmpty);
        final extMapa = croqui.arquivosExternos.first;

        final reqImg = await client.getUrl(
          servidor.uriLocalHost.replace(
            path: '/croquis/serra_smoke_ci/${extMapa.caminho}',
          ),
        );
        final respImg = await reqImg.close();
        expect(respImg.statusCode, 200);
        final bytesImg = await respImg.fold<List<int>>(
          <int>[],
          (acc, c) => acc..addAll(c),
        );
        expect(
          sha256.convert(bytesImg).toString(),
          equals(extMapa.checksumSha256),
        );

        // 2. Upload PUT, GET público e DELETE de avatar WebP no endpoint R2 + avatar_url/clube em perfis
        final bytesAvatar = <int>[
          0x52, 0x49, 0x46, 0x46, 0x10, 0x00, 0x00, 0x00,
          0x57, 0x45, 0x42, 0x50, 1, 2, 3, 4,
        ];
        final reqUpsertInicial = await client.postUrl(
          servidor.uriLocalHost.replace(path: '/rest/v1/perfis'),
        );
        reqUpsertInicial.headers.contentType = ContentType.json;
        reqUpsertInicial.write(jsonEncode(<String, dynamic>{
          'user_id': 'usr_smoke_ci',
          'autor_id_publico': 'autSmokeCi0001',
          'autor_nome_publico': 'Escalador Com Foto',
          'avatar_url': null,
          'clube_associacao': 'ACEMG',
        }));
        final respUpsertInicial = await reqUpsertInicial.close();
        await respUpsertInicial.drain<void>();
        expect(respUpsertInicial.statusCode, 200);

        final reqUpload = await client.putUrl(
          servidor.uriLocalHost.replace(
            path: '/api/v1/perfil/midia/avatar.webp',
          ),
        );
        reqUpload.headers.set('Authorization', 'Bearer token-smoke');
        reqUpload.headers.set('Content-Type', 'image/webp');
        reqUpload.add(bytesAvatar);
        final respUpload = await reqUpload.close();
        expect(respUpload.statusCode, 200);
        final jsonUpload = jsonDecode(
          await utf8.decoder.bind(respUpload).join(),
        ) as Map<String, dynamic>;
        final urlPublicaAvatar = jsonUpload['avatar_url'] as String;
        expect(urlPublicaAvatar, contains('/perfil/autSmokeCi0001/avatar.webp?v='));

        final reqGetAvatar = await client.getUrl(Uri.parse(urlPublicaAvatar));
        final respGetAvatar = await reqGetAvatar.close();
        expect(respGetAvatar.statusCode, 200);
        final bytesBaixados = await respGetAvatar.fold<List<int>>(
          <int>[],
          (acc, c) => acc..addAll(c),
        );
        expect(bytesBaixados, equals(bytesAvatar));

        final reqUpsertPerfil = await client.postUrl(
          servidor.uriLocalHost.replace(path: '/rest/v1/perfis'),
        );
        reqUpsertPerfil.headers.contentType = ContentType.json;
        reqUpsertPerfil.write(jsonEncode(<String, dynamic>{
          'user_id': 'usr_smoke_ci',
          'autor_id_publico': 'autSmokeCi0001',
          'autor_nome_publico': 'Escalador Com Foto',
          'avatar_url': urlPublicaAvatar,
          'clube_associacao': 'ACEMG',
        }));
        final respUpsertPerfil = await reqUpsertPerfil.close();
        await respUpsertPerfil.drain<void>();
        expect(respUpsertPerfil.statusCode, 200);

        final reqGetPerfil = await client.getUrl(
          servidor.uriLocalHost.replace(path: '/rest/v1/perfis'),
        );
        final respGetPerfil = await reqGetPerfil.close();
        final listaPerfis = jsonDecode(
          await utf8.decoder.bind(respGetPerfil).join(),
        ) as List<dynamic>;
        expect(listaPerfis.first['avatar_url'], equals(urlPublicaAvatar));
        expect(listaPerfis.first['clube_associacao'], equals('ACEMG'));

        final reqDelMidia = await client.deleteUrl(
          servidor.uriLocalHost.replace(path: '/api/v1/perfil/midia'),
        );
        reqDelMidia.headers.set('Authorization', 'Bearer token-smoke');
        final respDelMidia = await reqDelMidia.close();
        await respDelMidia.drain<void>();
        expect(respDelMidia.statusCode, 200);

        // 3. Índice dinâmico Protobuf (/v1/indice.binarypb com ETag/304), histórico observado e altimetria em loopback
        final reqDinamico = await client.getUrl(
          servidor.uriLocalHost.replace(path: rotaObterIndiceDinamico),
        );
        final respDinamico = await reqDinamico.close();
        expect(respDinamico.statusCode, 200);
        final etagDinamico = respDinamico.headers.value('etag');
        expect(etagDinamico, isNotNull);
        final bytesDinamico = await respDinamico.fold<List<int>>(
          <int>[],
          (acc, c) => acc..addAll(c),
        );
        final indiceDinamico = IndiceDinamico.fromBuffer(bytesDinamico);
        expect(DateTime.tryParse(indiceDinamico.geradoEm), isNotNull);
        expect(indiceDinamico.resumosPicos, hasLength(1));
        final resumoDin = indiceDinamico.resumosPicos.single;
        expect(resumoDin.picoId, equals(ServidorSmokeCi.idCroquiSmoke));
        expect(resumoDin.arquivos, hasLength(1));
        final artefatoPrev = resumoDin.arquivos.single;
        expect(artefatoPrev.tipo, equals(TipoArtefatoDinamico_Enum.PREVISAO));

        final reqPrevisao = await client.getUrl(
          servidor.uriLocalHost.replace(path: '/${artefatoPrev.caminhoRelativo}'),
        );
        final respPrevisao = await reqPrevisao.close();
        expect(respPrevisao.statusCode, 200);
        final bytesPrevisao = await respPrevisao.fold<List<int>>(
          <int>[],
          (acc, c) => acc..addAll(c),
        );
        expect(
          sha256.convert(bytesPrevisao).toString(),
          equals(artefatoPrev.checksumSha256),
        );
        final previsao = PrevisaoPicoDetalhada.fromBuffer(bytesPrevisao);
        expect(previsao.picoId, equals(ServidorSmokeCi.idCroquiSmoke));
        expect(previsao.series, isNotEmpty);

        final reqDinamico304 = await client.getUrl(
          servidor.uriLocalHost.replace(path: rotaObterIndiceDinamico),
        );
        reqDinamico304.headers.set(HttpHeaders.ifNoneMatchHeader, etagDinamico!);
        final respDinamico304 = await reqDinamico304.close();
        await respDinamico304.drain<void>();
        expect(respDinamico304.statusCode, 304);

        final reqHistorico = await client.getUrl(
          servidor.uriLocalHost.replace(
            path: rotaConsultarHistoricoChuvaPicos,
            query: 'data=gte.2026-12-01&order=data.asc',
          ),
        );
        final respHistorico = await reqHistorico.close();
        expect(respHistorico.statusCode, 200);
        final listaHistorico = jsonDecode(
          await utf8.decoder.bind(respHistorico).join(),
        );
        expect(listaHistorico, isA<List<dynamic>>());

        final reqAltimetria = await client.getUrl(
          servidor.uriLocalHost.replace(
            path: rotaConsultarSnapshotsAltimetriaPicos,
            query: 'slot=eq.atual&limit=1',
          ),
        );
        final respAltimetria = await reqAltimetria.close();
        expect(respAltimetria.statusCode, 200);
        final listaAltimetria = jsonDecode(
          await utf8.decoder.bind(respAltimetria).join(),
        ) as List<dynamic>;
        expect(listaAltimetria, isNotEmpty);
        final altPorPico =
            listaAltimetria.first['altimetria_por_pico'] as Map<String, dynamic>;
        final cotaSmoke =
            altPorPico[ServidorSmokeCi.idCroquiSmoke] as Map<String, dynamic>;
        expect(cotaSmoke['altitude_base_m'], equals(820));
        expect(cotaSmoke['altitude_pico_m'], equals(1150));
      },
    );
  });
}
