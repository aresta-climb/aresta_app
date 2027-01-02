// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/autenticacao/servico_autenticacao.dart';
import 'package:frontend/services/autenticacao/sincronizador_perfil_supabase.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/http/cliente_http_aresta.dart';
import 'package:http/http.dart' as http;
import '../../fakes/app_logger_fake.dart';
import '../../fakes/cliente_http_fake.dart';

Uint8List _webpTeste() => Uint8List.fromList([
  0x52, 0x49, 0x46, 0x46, 0x10, 0x00, 0x00, 0x00,
  0x57, 0x45, 0x42, 0x50, 0x01, 0x02, 0x03, 0x04,
]);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SincronizadorPerfilSupabase', () {
    const baseUrl = 'https://yzkhiaoqtxvvcyyuwmqg.supabase.co';
    const urlMidia = 'https://perfil.arestaclimb.com';
    const anonKey = 'anon-key-teste';
    const idLocal = 'x8siJek3FiG3aB';
    const hashValido =
        'a1b2c3d4e5f60123456789abcdefa1b2c3d4e5f60123456789abcdef01234567';

    test('extrairESincronizarUsuario lê linha existente em public.perfis ou sinaliza 1º login sem auto-upsert quando vazia', () async {
      final requisicoes = <http.Request>[];
      final clienteHttp = ClienteHttpAresta.paraTestes(
        ClienteHttpFake.comRequisicao((request) async {
          requisicoes.add(request);
          if (request.url.path.endsWith('/rest/v1/perfis')) {
            if (request.method == 'GET') {
              if (request.url.queryParameters['user_id'] == 'eq.usr-existente') {
                return http.Response(
                  jsonEncode([
                    {
                      'autor_id_publico': 'r9siJek3FiG3aZ',
                      'autor_nome_publico': 'Nome Do Banco',
                      'avatar_url':
                          'https://perfil.arestaclimb.com/r9siJek3FiG3aZ/avatar.webp?v=$hashValido',
                      'clube_associacao': 'ACEMG',
                    },
                  ]),
                  200,
                );
              }
              return http.Response(jsonEncode([]), 200);
            }
            return http.Response(jsonEncode([{}]), 201);
          }
          return http.Response('{}', 404);
        }),
      );

      final sincronizador = SincronizadorPerfilSupabase(clienteHttp: clienteHttp);

      // 1. Linha existente em public.perfis sobrescreve metadados locais e marca perfilExisteNoServidor = true
      final resExistente = await sincronizador.extrairESincronizarUsuario(
        baseUrl: baseUrl,
        anonKey: anonKey,
        accessToken: 'jwt-1',
        usuario: {
          'id': 'usr-existente',
          'user_metadata': {
            'autor_id_publico': 'm9siJek3FiG3aZ',
            'autor_nome_publico': 'Nome Meta',
          },
        },
        autorIdPublicoLocal: idLocal,
      );
      expect(resExistente.userId, equals('usr-existente'));
      expect(resExistente.autorIdPublicoRemoto, equals('r9siJek3FiG3aZ'));
      expect(resExistente.nomeExibicao, equals('Nome Do Banco'));
      expect(
        resExistente.fotoUrl,
        equals(
          'https://perfil.arestaclimb.com/r9siJek3FiG3aZ/avatar.webp?v=$hashValido',
        ),
      );
      expect(resExistente.clubeAssociacao, equals('ACEMG'));
      expect(resExistente.perfilExisteNoServidor, isTrue);

      // 2. Linha inexistente em public.perfis NÃO dispara POST /rest/v1/perfis e marca perfilExisteNoServidor = false
      final resNovo = await sincronizador.extrairESincronizarUsuario(
        baseUrl: baseUrl,
        anonKey: anonKey,
        accessToken: 'jwt-2',
        usuario: {'id': 'usr-novo'},
        autorIdPublicoLocal: idLocal,
      );
      expect(resNovo.userId, equals('usr-novo'));
      expect(resNovo.autorIdPublicoRemoto, equals(idLocal));
      expect(resNovo.nomeExibicao, isNull);
      expect(resNovo.perfilExisteNoServidor, isFalse);
      expect(
        requisicoes.any(
          (r) => r.url.path.endsWith('/rest/v1/perfis') && r.method == 'POST',
        ),
        isFalse,
      );

      // 3. Sem accessToken, não realiza chamadas PostgREST
      final resPendente = await SincronizadorPerfilSupabase()
          .extrairESincronizarUsuario(
            baseUrl: baseUrl,
            anonKey: anonKey,
            accessToken: null,
            usuario: {'id': 'usr-pendente'},
            autorIdPublicoLocal: idLocal,
            nomeFallback: 'Pendente',
          );
      expect(resPendente.accessToken, isNull);
      expect(resPendente.nomeExibicao, equals('Pendente'));
      expect(resPendente.perfilExisteNoServidor, isFalse);

      // 4. userId com caracteres especiais (&, #, %) é codificado integralmente como literal em user_id
      const uidEspecial = 'usr&select=*#frag%99';
      await sincronizador.consultarLinhaPerfis(
        baseUrl: baseUrl,
        anonKey: anonKey,
        accessToken: 'jwt-esp',
        userId: uidEspecial,
        autorIdPublicoSugerido: idLocal,
        nomeSugerido: 'Teste',
        fotoUrlSugerida: null,
      );
      expect(
        requisicoes.last.url.queryParameters['user_id'],
        equals('eq.$uidEspecial'),
      );
    });

    test('extrairESincronizarUsuario respeita prioridade de metadados OAuth (full_name/name, avatar_url/picture) e rejeita NanoID inválido', () async {
      final clienteHttp = ClienteHttpAresta.paraTestes(
        ClienteHttpFake.comRequisicao((request) async {
          if (request.method == 'GET') {
            return http.Response(
              jsonEncode([
                {
                  'autor_id_publico': 'id-curto-invalido',
                  'autor_nome_publico': '   ',
                  'avatar_url': '',
                  'clube_associacao': '   ',
                },
              ]),
              200,
            );
          }
          return http.Response('{}', 201);
        }),
      );
      final sincronizador = SincronizadorPerfilSupabase(clienteHttp: clienteHttp);

      final resFullName = await sincronizador.extrairESincronizarUsuario(
        baseUrl: baseUrl,
        anonKey: anonKey,
        accessToken: 'jwt-oauth',
        usuario: {
          'id': 'usr-oauth-1',
          'user_metadata': {
            'autor_id_publico': 'invalido',
            'full_name': 'Escaladora Google',
            'picture': 'https://lh3.googleusercontent.com/foto.webp',
          },
        },
        autorIdPublicoLocal: idLocal,
      );
      expect(resFullName.autorIdPublicoRemoto, equals(idLocal));
      expect(resFullName.nomeExibicao, equals('Escaladora Google'));
      expect(resFullName.fotoUrl, isNull);
      expect(resFullName.clubeAssociacao, isNull);
      expect(resFullName.perfilExisteNoServidor, isFalse);

      final resName = await sincronizador.extrairESincronizarUsuario(
        baseUrl: baseUrl,
        anonKey: anonKey,
        accessToken: null,
        usuario: {
          'id': 'usr-oauth-2',
          'user_metadata': {
            'name': 'Escalador Apple',
            'avatar_url': 'https://apple.com/avatar.webp',
          },
        },
        autorIdPublicoLocal: idLocal,
      );
      expect(resName.nomeExibicao, equals('Escalador Apple'));
      expect(resName.fotoUrl, equals('https://apple.com/avatar.webp'));
    });

    test('sincronizarPerfilAtualizado envia avatar 512x512 WebP ao R2 (bytes, Data URI ou foto externa OAuth), preserva URL R2 existente e remove foto no R2', () async {
      var r2Disponivel = true;
      var r2DeleteFalhar = false;
      final requisicoes = <http.Request>[];
      final urlAvatarR2 =
          '$urlMidia/$idLocal/avatar.webp?v=$hashValido';

      final clienteHttp = ClienteHttpAresta.paraTestes(
        ClienteHttpFake.comRequisicao((request) async {
          requisicoes.add(request);
          if (request.url.host == 'lh3.googleusercontent.com') {
            if (request.url.path.contains('erro')) {
              return http.Response('', 404);
            }
            return http.Response.bytes([0xFF, 0xD8, 0xFF, 0xE0], 200);
          }
          if (request.url.path == '/api/v1/perfil/midia/avatar.webp' &&
              request.method == 'PUT') {
            if (!r2Disponivel) {
              return http.Response('{"erro":"R2 indisponivel"}', 503);
            }
            return http.Response(
              jsonEncode({
                'autor_id_publico': idLocal,
                'avatar_url': urlAvatarR2,
                'sha256': hashValido,
                'tamanho_bytes': 16,
              }),
              200,
            );
          }
          if (request.url.path == '/api/v1/perfil/midia' &&
              request.method == 'DELETE') {
            return r2DeleteFalhar
                ? http.Response('{"erro":"Falha R2"}', 500)
                : http.Response(
                    jsonEncode({
                      'autor_id_publico': idLocal,
                      'arquivos_removidos': 1,
                    }),
                    200,
                  );
          }
          if (request.url.path.endsWith('/auth/v1/user') &&
              request.method == 'PUT') {
            return http.Response('{}', 200);
          }
          if (request.url.path.endsWith('/rest/v1/perfis') &&
              request.method == 'POST') {
            return http.Response('{}', 201);
          }
          return http.Response('{}', 200);
        }),
      );

      final sincronizador = SincronizadorPerfilSupabase(
        clienteHttp: clienteHttp,
        conversorWebp: (_) async => _webpTeste(),
      );

      // 1. Data URI convertida e enviada ao R2 após upsert inicial em public.perfis
      final dataUri = 'data:image/webp;base64,${base64Encode([1, 2, 3, 4])}';
      final resPublica = await sincronizador.sincronizarPerfilAtualizado(
        baseUrl: baseUrl,
        urlMidiaPerfil: urlMidia,
        anonKey: anonKey,
        accessToken: 'jwt-1',
        userId: 'usr-1',
        autorIdPublico: idLocal,
        nomeFinal: 'Atleta WebP',
        fotoFinal: dataUri,
        clubeFinal: 'FEMERJ',
      );
      expect(resPublica, equals(urlAvatarR2));
      final reqPutR2 = requisicoes.firstWhere(
        (r) => r.url.path == '/api/v1/perfil/midia/avatar.webp',
      );
      expect(reqPutR2.headers['Content-Type'], startsWith('image/webp'));
      expect(reqPutR2.headers['Authorization'], equals('Bearer jwt-1'));

      // 2. Foto externa OAuth (Google) baixada, convertida para WebP e enviada ao R2
      final resDeOAuth = await sincronizador.sincronizarPerfilAtualizado(
        baseUrl: baseUrl,
        urlMidiaPerfil: urlMidia,
        anonKey: anonKey,
        accessToken: 'jwt-1',
        userId: 'usr-1',
        autorIdPublico: idLocal,
        nomeFinal: 'Atleta Google',
        fotoFinal: 'https://lh3.googleusercontent.com/foto.jpg',
      );
      expect(resDeOAuth, equals(urlAvatarR2));

      // Foto externa OAuth com 404 resulta em null sem derrubar o cadastro do nome
      final resDeOAuth404 = await sincronizador.sincronizarPerfilAtualizado(
        baseUrl: baseUrl,
        urlMidiaPerfil: urlMidia,
        anonKey: anonKey,
        accessToken: 'jwt-1',
        userId: 'usr-1',
        autorIdPublico: idLocal,
        nomeFinal: 'Atleta Google',
        fotoFinal: 'https://lh3.googleusercontent.com/erro.jpg',
      );
      expect(resDeOAuth404, isNull);

      // 3. URL que já está no R2 é preservada sem novo upload (tanto produção quanto origem loopback customizada)
      requisicoes.clear();
      final resMantida = await sincronizador.sincronizarPerfilAtualizado(
        baseUrl: baseUrl,
        urlMidiaPerfil: urlMidia,
        anonKey: anonKey,
        accessToken: 'jwt-1',
        userId: 'usr-1',
        autorIdPublico: idLocal,
        nomeFinal: 'Atleta R2',
        fotoFinal: urlAvatarR2,
      );
      expect(resMantida, equals(urlAvatarR2));
      expect(
        requisicoes.any((r) => r.url.path.startsWith('/api/v1/perfil/midia')),
        isFalse,
      );

      // 3b. Origem loopback customizada é reconhecida como canônica via baseUrl: baseMidia (0 chamadas de mídia)
      const urlMidiaLoopback = 'http://127.0.0.1:41234';
      const urlAvatarLoopback =
          '$urlMidiaLoopback/$idLocal/avatar.webp?v=$hashValido';
      requisicoes.clear();
      final resMantidaLoopback = await sincronizador.sincronizarPerfilAtualizado(
        baseUrl: baseUrl,
        urlMidiaPerfil: urlMidiaLoopback,
        anonKey: anonKey,
        accessToken: 'jwt-1',
        userId: 'usr-1',
        autorIdPublico: idLocal,
        nomeFinal: 'Atleta Loopback',
        fotoFinal: urlAvatarLoopback,
      );
      expect(resMantidaLoopback, equals(urlAvatarLoopback));
      final upsertLoopback = requisicoes.firstWhere(
        (r) => r.url.path.endsWith('/rest/v1/perfis') && r.method == 'POST',
      );
      expect(
        (jsonDecode(upsertLoopback.body) as Map<String, dynamic>)['avatar_url'],
        equals(urlAvatarLoopback),
      );
      expect(
        requisicoes.any((r) => r.url.path.startsWith('/api/v1/perfil/midia')),
        isFalse,
      );

      // 3c. URL legada serving.arestaclimb.com/perfil/... NÃO é reconhecida como canônica (1º upsert envia avatar_url: null e tenta importar)
      requisicoes.clear();
      await sincronizador.sincronizarPerfilAtualizado(
        baseUrl: baseUrl,
        urlMidiaPerfil: urlMidia,
        anonKey: anonKey,
        accessToken: 'jwt-1',
        userId: 'usr-1',
        autorIdPublico: idLocal,
        nomeFinal: 'Atleta Legado',
        fotoFinal:
            'https://serving.arestaclimb.com/perfil/$idLocal/avatar.webp?v=$hashValido',
      );
      final primeiroUpsertLegado = requisicoes.firstWhere(
        (r) => r.url.path.endsWith('/rest/v1/perfis') && r.method == 'POST',
      );
      expect(
        (jsonDecode(primeiroUpsertLegado.body)
            as Map<String, dynamic>)['avatar_url'],
        isNull,
      );

      // 3d. URL na mesma origem porém de outro autor_id_publico NÃO é preservada como canônica
      requisicoes.clear();
      await sincronizador.sincronizarPerfilAtualizado(
        baseUrl: baseUrl,
        urlMidiaPerfil: urlMidia,
        anonKey: anonKey,
        accessToken: 'jwt-1',
        userId: 'usr-1',
        autorIdPublico: idLocal,
        nomeFinal: 'Atleta Outro Id',
        fotoFinal:
            'https://perfil.arestaclimb.com/z9zzZzz9ZzZ9zZ/avatar.webp?v=$hashValido',
      );
      final primeiroUpsertOutroAutor = requisicoes.firstWhere(
        (r) => r.url.path.endsWith('/rest/v1/perfis') && r.method == 'POST',
      );
      expect(
        (jsonDecode(primeiroUpsertOutroAutor.body)
            as Map<String, dynamic>)['avatar_url'],
        isNull,
      );

      // 4. Remoção de foto chama DELETE /api/v1/perfil/midia e propaga falha Fail-Fast em erro HTTP
      final resRemovida = await sincronizador.sincronizarPerfilAtualizado(
        baseUrl: baseUrl,
        urlMidiaPerfil: urlMidia,
        anonKey: anonKey,
        accessToken: 'jwt-1',
        userId: 'usr-1',
        autorIdPublico: idLocal,
        nomeFinal: 'Atleta Sem Foto',
        fotoFinal: null,
        removerFoto: true,
      );
      expect(resRemovida, isNull);

      r2DeleteFalhar = true;
      await expectLater(
        () => sincronizador.sincronizarPerfilAtualizado(
          baseUrl: baseUrl,
          urlMidiaPerfil: urlMidia,
          anonKey: anonKey,
          accessToken: 'jwt-1',
          userId: 'usr-1',
          autorIdPublico: idLocal,
          nomeFinal: 'Atleta Sem Foto',
          fotoFinal: null,
          removerFoto: true,
        ),
        throwsA(isA<ExcecaoAutenticacao>()),
      );
      r2DeleteFalhar = false;

      // 5. Fallback para Data URI quando R2 está indisponível ou base64 é malformado
      r2Disponivel = false;
      final resFallback = await sincronizador.sincronizarPerfilAtualizado(
        baseUrl: baseUrl,
        urlMidiaPerfil: urlMidia,
        anonKey: anonKey,
        accessToken: 'jwt-1',
        userId: 'usr-1',
        autorIdPublico: idLocal,
        nomeFinal: 'Atleta WebP',
        fotoFinal: dataUri,
      );
      expect(resFallback, equals(dataUri));

      final resSemVirgula = await sincronizador.sincronizarPerfilAtualizado(
        baseUrl: baseUrl,
        urlMidiaPerfil: urlMidia,
        anonKey: anonKey,
        accessToken: 'jwt-1',
        userId: 'usr-1',
        autorIdPublico: idLocal,
        nomeFinal: 'Atleta WebP',
        fotoFinal: 'data:image/webp;base64_invalido',
      );
      expect(resSemVirgula, equals('data:image/webp;base64_invalido'));

      final resBase64Invalido = await sincronizador.sincronizarPerfilAtualizado(
        baseUrl: baseUrl,
        urlMidiaPerfil: urlMidia,
        anonKey: anonKey,
        accessToken: 'jwt-1',
        userId: 'usr-1',
        autorIdPublico: idLocal,
        nomeFinal: 'Atleta WebP',
        fotoFinal: 'data:image/webp;base64,%%%invalido%%%',
      );
      expect(
        resBase64Invalido,
        equals('data:image/webp;base64,%%%invalido%%%'),
      );
    });

    test('rejeita falhas de rede transitórias com logAviso na reconciliação, aborta login offline e falha fechado em HTTP não-2xx ou payload inválido', () async {
      final mockLogger = AppLoggerFake();
      AppLogger.instance = mockLogger;
      addTearDown(AppLogger.resetForTesting);

      final dataCarencia = DateTime.utc(2026, 12, 31, 4, 15);
      final clienteComFalhaRede = ClienteHttpAresta.paraTestes(
        ClienteHttpFake.comRequisicao((_) async => throw Exception('Sem conexão com a internet')),
      );
      final sincronizador = SincronizadorPerfilSupabase(
        clienteHttp: clienteComFalhaRede,
      );

      // 1. No login (exigirRespostaRemota: true), falha de rede/timeout ABORTA sem usar cache
      await expectLater(
        () => sincronizador.extrairESincronizarUsuario(
          baseUrl: baseUrl,
          anonKey: anonKey,
          accessToken: 'jwt-offline',
          usuario: {'id': 'usr-1'},
          autorIdPublicoLocal: idLocal,
          nomeFallback: 'Atleta Local',
          exigirRespostaRemota: true,
        ),
        throwsA(isA<ExcecaoAutenticacao>()),
      );

      // 2. Na reconciliação (exigirRespostaRemota: false), offline preserva exclusaoAgendadaEm em cache
      final resReconciliacaoOffline = await sincronizador.consultarLinhaPerfis(
        baseUrl: baseUrl,
        anonKey: anonKey,
        accessToken: 'jwt-offline',
        userId: 'usr-1',
        autorIdPublicoSugerido: idLocal,
        nomeSugerido: 'Atleta Local',
        fotoUrlSugerida: null,
        exclusaoAgendadaEmSugerida: dataCarencia,
      );
      expect(resReconciliacaoOffline.respondeuDoServidor, isFalse);
      expect(resReconciliacaoOffline.exclusaoAgendadaEm, equals(dataCarencia));
      expect(resReconciliacaoOffline.idiomaPreferido, isNull);

      // 3. upsertLinhaPerfis agora falha explicitamente offline com logAviso
      await expectLater(
        () => sincronizador.sincronizarPerfilAtualizado(
          baseUrl: baseUrl,
          urlMidiaPerfil: urlMidia,
          anonKey: anonKey,
          accessToken: 'jwt-offline',
          userId: 'usr-1',
          autorIdPublico: idLocal,
          nomeFinal: 'Atleta Local',
          fotoFinal: 'https://lh3.googleusercontent.com/offline.jpg',
        ),
        throwsA(isA<ExcecaoAutenticacao>()),
      );
      expect(mockLogger.recordedWarnings, isNotEmpty);
      expect(mockLogger.recordedErrors, isEmpty);

      // 4. Falha no download de foto OAuth externa e PUT R2/PUT user com erro continuam isoladas após upsert 201
      mockLogger.recordedWarnings.clear();
      final clienteOAuthOffline = ClienteHttpAresta.paraTestes(
        ClienteHttpFake.comRequisicao((request) async {
          if (request.url.path.endsWith('/rest/v1/perfis') &&
              request.method == 'POST') {
            return http.Response('{}', 201);
          }
          throw Exception('Sem conexão com a internet');
        }),
      );
      final sincOAuthOffline = SincronizadorPerfilSupabase(
        clienteHttp: clienteOAuthOffline,
      );
      await sincOAuthOffline.sincronizarPerfilAtualizado(
        baseUrl: baseUrl,
        urlMidiaPerfil: urlMidia,
        anonKey: anonKey,
        accessToken: 'jwt-1',
        userId: 'usr-1',
        autorIdPublico: idLocal,
        nomeFinal: 'Atleta Local',
        fotoFinal: 'https://lh3.googleusercontent.com/offline.jpg',
      );
      final dataUri = 'data:image/webp;base64,${base64Encode(_webpTeste())}';
      final fotoMantida = await sincOAuthOffline.sincronizarPerfilAtualizado(
        baseUrl: baseUrl,
        urlMidiaPerfil: urlMidia,
        anonKey: anonKey,
        accessToken: 'jwt-1',
        userId: 'usr-1',
        autorIdPublico: idLocal,
        nomeFinal: 'Atleta Local',
        fotoFinal: dataUri,
      );
      expect(fotoMantida, equals(dataUri));
      expect(mockLogger.recordedWarnings, isNotEmpty);
      expect(mockLogger.recordedErrors, isEmpty);

      // 5. HTTP 401 em GET perfis lança 401 sem poluir Sentry; 403/500/payload inválido falham fechado com Sentry
      mockLogger.recordedWarnings.clear();
      final cliente401 = ClienteHttpAresta.paraTestes(
        ClienteHttpFake.comRequisicao((_) async => http.Response('{"message":"JWT expired"}', 401)),
      );
      await expectLater(
        () => SincronizadorPerfilSupabase(clienteHttp: cliente401)
            .consultarLinhaPerfis(
              baseUrl: baseUrl,
              anonKey: anonKey,
              accessToken: 'jwt-exp',
              userId: 'usr-1',
              autorIdPublicoSugerido: idLocal,
              nomeSugerido: 'A',
              fotoUrlSugerida: null,
            ),
        throwsA(
          isA<ExcecaoAutenticacao>().having(
            (e) => e.codigoStatusHttp,
            'codigoStatusHttp',
            401,
          ),
        ),
      );
      expect(mockLogger.recordedErrors, isEmpty);

      // 403 em GET perfis, 400/403 em POST perfis, payload sem fuso / tipo inválido / não-lista / item não-objeto
      for (final resposta in [
        http.Response('{"message":"RLS denied"}', 403),
        http.Response('{"nao_eh_lista":true}', 200),
        http.Response('[123]', 200),
        http.Response(
          jsonEncode([
            {
              'autor_id_publico': idLocal,
              'autor_nome_publico': 'A',
              'exclusao_agendada_em': '2026-12-31T04:15:00', // sem fuso explícito
            },
          ]),
          200,
        ),
        http.Response(
          jsonEncode([
            {
              'autor_id_publico': idLocal,
              'autor_nome_publico': 'A',
              'exclusao_agendada_em': 999999,
            },
          ]),
          200,
        ),
        http.Response(
          jsonEncode([
            {
              'autor_id_publico': idLocal,
              'autor_nome_publico': 'A',
              'idioma_preferido': 42,
            },
          ]),
          200,
        ),
      ]) {
        final sincInvalido = SincronizadorPerfilSupabase(
          clienteHttp: ClienteHttpAresta.paraTestes(
            ClienteHttpFake.comRequisicao((_) async => resposta),
          ),
        );
        await expectLater(
          () => sincInvalido.consultarLinhaPerfis(
            baseUrl: baseUrl,
            anonKey: anonKey,
            accessToken: 'jwt-valido',
            userId: 'usr-1',
            autorIdPublicoSugerido: idLocal,
            nomeSugerido: 'A',
            fotoUrlSugerida: null,
          ),
          throwsA(isA<ExcecaoAutenticacao>()),
        );
      }

      // Falha inesperada (não-rede) em GET perfis e POST perfis registra Sentry e falha fechado
      final sincErroInesperado = SincronizadorPerfilSupabase(
        clienteHttp: ClienteHttpAresta.paraTestes(
          ClienteHttpFake.comRequisicao((_) async => throw StateError('Falha inesperada HTTP')),
        ),
      );
      await expectLater(
        () => sincErroInesperado.consultarLinhaPerfis(
          baseUrl: baseUrl,
          anonKey: anonKey,
          accessToken: 'jwt-valido',
          userId: 'usr-1',
          autorIdPublicoSugerido: idLocal,
          nomeSugerido: 'A',
          fotoUrlSugerida: null,
        ),
        throwsA(isA<ExcecaoAutenticacao>()),
      );
      await expectLater(
        () => sincErroInesperado.upsertLinhaPerfis(
          baseUrl: baseUrl,
          anonKey: anonKey,
          accessToken: 'jwt-valido',
          userId: 'usr-1',
          autorIdPublico: idLocal,
          nomePublico: 'Atleta',
          fotoUrl: null,
        ),
        throwsA(isA<ExcecaoAutenticacao>()),
      );

      // POST perfis 403 falha fechado com Sentry
      final sincUpsert403 = SincronizadorPerfilSupabase(
        clienteHttp: ClienteHttpAresta.paraTestes(
          ClienteHttpFake.comRequisicao((_) async => http.Response('{"message":"RLS blocked"}', 403)),
        ),
      );
      await expectLater(
        () => sincUpsert403.upsertLinhaPerfis(
          baseUrl: baseUrl,
          anonKey: anonKey,
          accessToken: 'jwt-valido',
          userId: 'usr-1',
          autorIdPublico: idLocal,
          nomePublico: 'Atleta',
          fotoUrl: null,
        ),
        throwsA(
          isA<ExcecaoAutenticacao>().having(
            (e) => e.codigoStatusHttp,
            'codigoStatusHttp',
            403,
          ),
        ),
      );

      // PUT R2 403 e PUT user 500 reportam logError
      final sincMidiaErro = SincronizadorPerfilSupabase(
        clienteHttp: ClienteHttpAresta.paraTestes(
          ClienteHttpFake.comRequisicao((request) async {
            if (request.url.path.endsWith('/rest/v1/perfis')) {
              return http.Response('{}', 201);
            }
            if (request.url.path == '/api/v1/perfil/midia/avatar.webp') {
              return http.Response('{"erro":"Bucket error"}', 403);
            }
            return http.Response('{"msg":"Internal error"}', 500);
          }),
        ),
      );
      await sincMidiaErro.sincronizarPerfilAtualizado(
        baseUrl: baseUrl,
        urlMidiaPerfil: urlMidia,
        anonKey: anonKey,
        accessToken: 'jwt-valido',
        userId: 'usr-1',
        autorIdPublico: idLocal,
        nomeFinal: 'Atleta Local',
        fotoFinal: dataUri,
      );

      expect(mockLogger.recordedErrors.length, equals(11));
      for (final registro in mockLogger.recordedErrors) {
        expect(registro['stackTrace'], isNotNull);
      }
      expect(mockLogger.recordedWarnings, isEmpty);
    });

    test('lê exclusao_agendada_em UTC e idioma_preferido em consultarLinhaPerfis e omite idioma_preferido quando nulo em upsertLinhaPerfis', () async {
      final corposPost = <Map<String, dynamic>>[];
      final clienteHttp = ClienteHttpAresta.paraTestes(
        ClienteHttpFake.comRequisicao((request) async {
          if (request.method == 'GET' && request.url.path.endsWith('/rest/v1/perfis')) {
            expect(request.url.queryParameters['select'], contains('exclusao_agendada_em'));
            expect(request.url.queryParameters['select'], contains('idioma_preferido'));
            return http.Response(
              jsonEncode([
                {
                  'autor_id_publico': idLocal,
                  'autor_nome_publico': 'Escalador',
                  'avatar_url': null,
                  'clube_associacao': null,
                  'exclusao_agendada_em': '2026-12-31T04:15:00+00:00',
                  'idioma_preferido': 'es',
                },
              ]),
              200,
            );
          }
          if (request.method == 'POST' && request.url.path.endsWith('/rest/v1/perfis')) {
            corposPost.add(jsonDecode(request.body) as Map<String, dynamic>);
            return http.Response('{}', 201);
          }
          return http.Response('{}', 200);
        }),
      );
      final sinc = SincronizadorPerfilSupabase(clienteHttp: clienteHttp);

      final dados = await sinc.consultarLinhaPerfis(
        baseUrl: baseUrl,
        anonKey: anonKey,
        accessToken: 'jwt-1',
        userId: 'usr-1',
        autorIdPublicoSugerido: idLocal,
        nomeSugerido: '',
        fotoUrlSugerida: null,
      );
      expect(dados.respondeuDoServidor, isTrue);
      expect(dados.exclusaoAgendadaEm, equals(DateTime.utc(2026, 12, 31, 4, 15)));
      expect(dados.idiomaPreferido, equals('es'));

      await sinc.upsertLinhaPerfis(
        baseUrl: baseUrl,
        anonKey: anonKey,
        accessToken: 'jwt-1',
        userId: 'usr-1',
        autorIdPublico: idLocal,
        nomePublico: 'Escalador',
        fotoUrl: null,
      );
      expect(corposPost.last.containsKey('idioma_preferido'), isFalse);

      await sinc.upsertLinhaPerfis(
        baseUrl: baseUrl,
        anonKey: anonKey,
        accessToken: 'jwt-1',
        userId: 'usr-1',
        autorIdPublico: idLocal,
        nomePublico: 'Escalador',
        fotoUrl: null,
        idiomaPreferido: 'fr',
      );
      expect(corposPost.last['idioma_preferido'], equals('fr'));
    });
  });
}
