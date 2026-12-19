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
import 'package:http/testing.dart';
import '../../mocks/mock_app_logger.dart';

Uint8List _webpTeste() => Uint8List.fromList([
  0x52, 0x49, 0x46, 0x46, 0x10, 0x00, 0x00, 0x00,
  0x57, 0x45, 0x42, 0x50, 0x01, 0x02, 0x03, 0x04,
]);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SincronizadorPerfilSupabase', () {
    const baseUrl = 'https://yzkhiaoqtxvvcyyuwmqg.supabase.co';
    const urlMidia = 'https://serving.arestaclimb.com';
    const anonKey = 'anon-key-teste';
    const idLocal = 'x8siJek3FiG3aB';
    const hashValido =
        'a1b2c3d4e5f60123456789abcdefa1b2c3d4e5f60123456789abcdef01234567';

    test('extrairESincronizarUsuario lê linha existente em public.perfis ou sinaliza 1º login sem auto-upsert quando vazia', () async {
      final requisicoes = <http.Request>[];
      final clienteHttp = ClienteHttpAresta.paraTestes(
        MockClient((request) async {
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
                          'https://serving.arestaclimb.com/perfil/r9siJek3FiG3aZ/avatar.webp?v=$hashValido',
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
          'https://serving.arestaclimb.com/perfil/r9siJek3FiG3aZ/avatar.webp?v=$hashValido',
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
        MockClient((request) async {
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
          '$urlMidia/perfil/$idLocal/avatar.webp?v=$hashValido';

      final clienteHttp = ClienteHttpAresta.paraTestes(
        MockClient((request) async {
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
      expect(resPublica.fotoUrl, equals(urlAvatarR2));
      expect(resPublica.confirmadoNoServidor, isTrue);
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
      expect(resDeOAuth.fotoUrl, equals(urlAvatarR2));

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
      expect(resDeOAuth404.fotoUrl, isNull);

      // 3. URL que já está no R2 é preservada sem novo upload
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
      expect(resMantida.fotoUrl, equals(urlAvatarR2));
      expect(
        requisicoes.any((r) => r.url.path.startsWith('/api/v1/perfil/midia')),
        isFalse,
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
      expect(resRemovida.fotoUrl, isNull);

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
      expect(resFallback.fotoUrl, equals(dataUri));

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
      expect(resSemVirgula.fotoUrl, equals('data:image/webp;base64_invalido'));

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
        resBase64Invalido.fotoUrl,
        equals('data:image/webp;base64,%%%invalido%%%'),
      );
    });

    test('rejeita falhas de rede transitórias com logAviso e reporta erros HTTP definitivos com StackTrace em logError', () async {
      final mockLogger = MockAppLogger();
      AppLogger.instance = mockLogger;
      addTearDown(AppLogger.resetForTesting);

      final clienteComFalhaRede = ClienteHttpAresta.paraTestes(
        MockClient((_) async => throw Exception('Sem conexão com a internet')),
      );
      final sincronizador = SincronizadorPerfilSupabase(
        clienteHttp: clienteComFalhaRede,
      );

      final resLogin = await sincronizador.extrairESincronizarUsuario(
        baseUrl: baseUrl,
        anonKey: anonKey,
        accessToken: 'jwt-offline',
        usuario: {'id': 'usr-1'},
        autorIdPublicoLocal: idLocal,
        nomeFallback: 'Atleta Local',
      );
      expect(resLogin.autorIdPublicoRemoto, equals(idLocal));
      expect(resLogin.nomeExibicao, equals('Atleta Local'));

      // Também exercita falha de rede no download de foto OAuth externa e no conversor padrão
      await sincronizador.sincronizarPerfilAtualizado(
        baseUrl: baseUrl,
        urlMidiaPerfil: urlMidia,
        anonKey: anonKey,
        accessToken: 'jwt-offline',
        userId: 'usr-1',
        autorIdPublico: idLocal,
        nomeFinal: 'Atleta Local',
        fotoFinal: 'https://lh3.googleusercontent.com/offline.jpg',
      );

      final dataUri = 'data:image/webp;base64,${base64Encode(_webpTeste())}';
      final fotoMantida = await sincronizador.sincronizarPerfilAtualizado(
        baseUrl: baseUrl,
        urlMidiaPerfil: urlMidia,
        anonKey: anonKey,
        accessToken: 'jwt-offline',
        userId: 'usr-1',
        autorIdPublico: idLocal,
        nomeFinal: 'Atleta Local',
        fotoFinal: dataUri,
      );
      expect(fotoMantida.fotoUrl, equals(dataUri));
      expect(fotoMantida.confirmadoNoServidor, isFalse);
      expect(mockLogger.recordedWarnings, isNotEmpty);
      expect(mockLogger.recordedErrors, isEmpty);

      // Simula erros HTTP definitivos nas 4 fronteiras (GET perfis, PUT R2, PUT user e POST perfis)
      mockLogger.recordedWarnings.clear();
      final clienteErroServidor = ClienteHttpAresta.paraTestes(
        MockClient((request) async {
          if (request.url.path.endsWith('/rest/v1/perfis') &&
              request.method == 'GET') {
            return http.Response('{"message":"RLS denied"}', 403);
          }
          if (request.url.path == '/api/v1/perfil/midia/avatar.webp') {
            return http.Response('{"erro":"Bucket error"}', 403);
          }
          if (request.url.path.endsWith('/auth/v1/user') &&
              request.method == 'PUT') {
            return http.Response('{"msg":"Internal error"}', 500);
          }
          if (request.url.path.endsWith('/rest/v1/perfis') &&
              request.method == 'POST') {
            return http.Response('{"message":"Constraint violation"}', 400);
          }
          return http.Response('{}', 500);
        }),
      );
      final sincronizadorErro = SincronizadorPerfilSupabase(
        clienteHttp: clienteErroServidor,
      );

      await sincronizadorErro.extrairESincronizarUsuario(
        baseUrl: baseUrl,
        anonKey: anonKey,
        accessToken: 'jwt-valido',
        usuario: {'id': 'usr-1'},
        autorIdPublicoLocal: idLocal,
      );
      final resultadoErro = await sincronizadorErro.sincronizarPerfilAtualizado(
        baseUrl: baseUrl,
        urlMidiaPerfil: urlMidia,
        anonKey: anonKey,
        accessToken: 'jwt-valido',
        userId: 'usr-1',
        autorIdPublico: idLocal,
        nomeFinal: 'Atleta Local',
        fotoFinal: dataUri,
      );
      expect(resultadoErro.confirmadoNoServidor, isFalse);

      expect(mockLogger.recordedErrors.length, equals(4));
      for (final registro in mockLogger.recordedErrors) {
        expect(registro['stackTrace'], isNotNull);
      }
      expect(mockLogger.recordedWarnings, isEmpty);
    });
  });
}
