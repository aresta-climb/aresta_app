// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/autenticacao/autenticador_nativo.dart';
import 'package:frontend/services/autenticacao/cliente_supabase_autenticacao.dart';
import 'package:frontend/services/autenticacao/servico_autenticacao.dart';
import 'package:frontend/services/autenticacao/tradutor_erros_autenticacao.dart';
import 'package:frontend/services/caderneta/armazenamento_local_caderneta.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/http/cliente_http_aresta.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../caderneta/cliente_cadenas_supabase_fake.dart';
import 'armazenamento_seguro_sessao_fake.dart';

String _jwtTesteComNonce(String rawNonce) {
  final h = base64UrlEncode(utf8.encode('{"alg":"RS256","typ":"JWT"}'))
      .replaceAll('=', '');
  final p = base64UrlEncode(
    utf8.encode(jsonEncode({'sub': 'u1', 'nonce': calcularSha256Hex(rawNonce)})),
  ).replaceAll('=', '');
  return '$h.$p.sig';
}

class _FakeAutenticadorNativo implements AutenticadorNativo {
  @override
  Future<CredencialNativaOAuth?> solicitarCredencialGoogle({
    required String rawNonce,
    required String webClientId,
    required String iosClientId,
  }) async => CredencialNativaOAuth(
    idToken: _jwtTesteComNonce(rawNonce),
    nonce: rawNonce,
  );

  @override
  Future<CredencialNativaOAuth?> solicitarCredencialApple({
    required String rawNonce,
  }) async => CredencialNativaOAuth(
    idToken: _jwtTesteComNonce(rawNonce),
    nonce: rawNonce,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late RepositorioCadernetaLocal repositorio;
  late ArmazenamentoSeguroSessaoFake cofreSessao;
  late ClienteCadenasFake clienteCadenasFake;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    cofreSessao = ArmazenamentoSeguroSessaoFake();
    clienteCadenasFake = ClienteCadenasFake();
    repositorio = RepositorioCadernetaLocal(
      armazenamento: ArmazenamentoLocalCaderneta(
        preferencias: prefs,
        armazenamentoSeguro: cofreSessao,
      ),
      clienteCadenas: clienteCadenasFake,
    );
    await repositorio.inicializar();
    RepositorioCadernetaLocal.instancia = repositorio;
    ServicoAutenticacaoLocal.redefinirParaTestes();
  });

  tearDown(() {
    ServicoAutenticacaoLocal.redefinirParaTestes();
  });

  group('ServicoAutenticacaoLocal', () {
    const hashValido =
        'a1b2c3d4e5f60123456789abcdefa1b2c3d4e5f60123456789abcdef01234567';

    test('expõe instância singleton configurável, ExcecaoAutenticacao implementa ExcecaoComStatusHttp e ExcecaoAutenticacaoCancelada formata texto', () async {
      final servico = ServicoAutenticacaoLocal.instancia;
      expect(servico.estaAutenticado, isFalse);
      expect(servico.obterPerfil().estaAutenticado, isFalse);
      expect(servico.perfilListenable.value.estaAutenticado, isFalse);
      await servico.atualizarPerfilRemoto();
      await servico.encerrarSessao();

      const erroComCausa = ExcecaoAutenticacao(
        'Mensagem amigável',
        codigoStatusHttp: 400,
        ehErroUsuario: false,
        segundosCooldownServidor: 30,
        causaTecnica: 'HTTP 400 provider_disabled',
      );
      expect(erroComCausa, isA<ExcecaoComStatusHttp>());
      expect(erroComCausa.codigoStatusHttp, equals(400));
      expect(erroComCausa.segundosCooldownServidor, equals(30));
      expect(erroComCausa.toString(), contains('HTTP 400 provider_disabled'));
      expect(AppLogger.isFalhaConexaoOuTimeout(erroComCausa), isFalse);

      const erroSemCausa = ExcecaoAutenticacao('Informe e-mail válido.');
      expect(
        erroSemCausa.toString(),
        equals('ExcecaoAutenticacao: Informe e-mail válido.'),
      );

      const cancelada = ExcecaoAutenticacaoCancelada();
      expect(cancelada.toString(), contains('ExcecaoAutenticacaoCancelada'));

      final custom = ServicoAutenticacaoLocal(repositorio: repositorio);
      ServicoAutenticacaoLocal.instancia = custom;
      expect(identical(ServicoAutenticacaoLocal.instancia, custom), isTrue);

      ServicoAutenticacaoLocal.redefinirParaTestes();
      expect(identical(ServicoAutenticacaoLocal.instancia, custom), isFalse);
    });

    test('falha explicitamente (Fail-Fast, sem criar conta fictícia usr_*) quando anonKey está vazia', () async {
      final servicoSemChave = ServicoAutenticacaoLocal(
        repositorio: repositorio,
        obterAnonKeySupabase: () => '   ',
      );

      for (final acao in <Future<Object?> Function()>[
        () => servicoSemChave.solicitarCodigoOtpEmail(email: 'ana@aresta.com'),
        () => servicoSemChave.verificarCodigoOtpEmail(
          email: 'ana@aresta.com',
          codigo: '123456',
        ),
        servicoSemChave.entrarComGoogle,
        servicoSemChave.entrarComApple,
      ]) {
        await expectLater(
          acao,
          throwsA(
            isA<ExcecaoAutenticacao>()
                .having((e) => e.ehErroUsuario, 'ehErroUsuario', isFalse)
                .having((e) => e.causaTecnica, 'causaTecnica', isNotNull),
          ),
        );
      }
      expect(servicoSemChave.estaAutenticado, isFalse);
      expect(repositorio.obterPerfil().userId, isNull);
    });

    test('valida formato de e-mail e aceita código numérico de 6 a 8 dígitos rejeitando fora da faixa com ehErroUsuario = true', () async {
      final servico = ServicoAutenticacaoLocal(
        repositorio: repositorio,
        obterAnonKeySupabase: () => 'sb_publishable_teste',
      );

      for (final emailInvalido in [
        '',
        'invalido',
        '@dominio.com',
        'a@.com',
        'a@b.',
        'a@b',
      ]) {
        await expectLater(
          () => servico.solicitarCodigoOtpEmail(email: emailInvalido),
          throwsA(
            isA<ExcecaoAutenticacao>()
                .having((e) => e.ehErroUsuario, 'ehErroUsuario', isTrue)
                .having(
                  (e) => e.mensagem,
                  'mensagem',
                  'Informe um endereço de e-mail válido.',
                ),
          ),
        );
      }

      for (final codigoInvalido in ['', '12345', '123456789', '12a456']) {
        await expectLater(
          () => servico.verificarCodigoOtpEmail(
            email: 'ana@aresta.com',
            codigo: codigoInvalido,
          ),
          throwsA(
            isA<ExcecaoAutenticacao>()
                .having((e) => e.ehErroUsuario, 'ehErroUsuario', isTrue)
                .having(
                  (e) => e.mensagem,
                  'mensagem',
                  'Informe o código numérico de 6 a 8 dígitos enviado por e-mail.',
                ),
          ),
        );
      }
      expect(servico.estaAutenticado, isFalse);
      expect(ServicoAutenticacaoLocal.validarFormatoCodigoOtp('123456'), '123456');
      expect(ServicoAutenticacaoLocal.validarFormatoCodigoOtp('1234567'), '1234567');
      expect(ServicoAutenticacaoLocal.validarFormatoCodigoOtp('1234 5678'), '12345678');
    });

    test('fluxo OTP de 6 a 8 dígitos, Google e Apple distinguem 1º login sem perfil remoto (precisaCompletarPerfil) de conta existente', () async {
      var possuiLinhaPerfis = false;
      final clienteFake = ClienteHttpAresta.paraTestes(
        MockClient((request) async {
          if (request.url.path.endsWith('/auth/v1/otp')) {
            return http.Response('{}', 200);
          }
          if (request.url.path.endsWith('/auth/v1/verify')) {
            return http.Response(
              jsonEncode({
                'access_token': 'jwt-otp-ok',
                'user': {
                  'id': 'uuid-otp-ok',
                  'user_metadata': <String, dynamic>{},
                },
              }),
              200,
            );
          }
          if (request.url.path.endsWith('/auth/v1/token') &&
              request.url.queryParameters['grant_type'] == 'id_token') {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            if (body['provider'] == 'apple') {
              return http.Response(
                jsonEncode({
                  'access_token': 'jwt-apple-ok',
                  'user': {
                    'id': 'uuid-apple-ok',
                    'user_metadata': <String, dynamic>{},
                  },
                }),
                200,
              );
            }
            return http.Response(
              jsonEncode({
                'access_token': 'jwt-google-ok',
                'user': {
                  'id': 'uuid-google-ok',
                  'user_metadata': {
                    'full_name': 'Marina Google',
                    'avatar_url':
                        'https://lh3.googleusercontent.com/a/marina.jpg',
                  },
                },
              }),
              200,
            );
          }
          if (request.url.path.endsWith('/rest/v1/perfis')) {
            if (possuiLinhaPerfis) {
              return http.Response(
                jsonEncode([
                  {
                    'autor_id_publico': 'z9Yx8Wv7Ut6Sr5',
                    'autor_nome_publico': 'Marina Oficial',
                    'avatar_url': null,
                    'clube_associacao': 'ACEMG',
                  },
                ]),
                200,
              );
            }
            return http.Response(jsonEncode([]), 200);
          }
          return http.Response('{}', 200);
        }),
      );

      final clienteSupabase = ClienteSupabaseAutenticacao(
        clienteHttp: clienteFake,
        obterUrlSupabase: () => 'https://yzkhiaoqtxvvcyyuwmqg.supabase.co',
        autenticadorNativo: _FakeAutenticadorNativo(),
      );
      final servico = ServicoAutenticacaoLocal(
        repositorio: repositorio,
        clienteSupabase: clienteSupabase,
        obterAnonKeySupabase: () => 'sb_publishable_teste',
      );

      final idPublicoOriginal = repositorio.obterPerfil().autorIdPublico;

      // 1. 1º login via OTP sem public.perfis -> nome vazio e precisaCompletarPerfil = true
      await servico.solicitarCodigoOtpEmail(email: '  lucas.rocha@aresta.com ');
      final perfilOtp = await servico.verificarCodigoOtpEmail(
        email: '  lucas.rocha@aresta.com ',
        codigo: ' 1234 5678 ',
      );
      expect(servico.estaAutenticado, isTrue);
      expect(perfilOtp.userId, equals('uuid-otp-ok'));
      expect(perfilOtp.autorIdPublico, equals(idPublicoOriginal));
      expect(perfilOtp.autorNomePublico, isEmpty);
      expect(perfilOtp.perfilRemotoConfirmado, isFalse);
      expect(perfilOtp.precisaCompletarPerfil, isTrue);

      // 2. Se o escalador já personalizou o apelido offline antes de entrar com Apple, preserva a sugestão local no onboarding
      await repositorio.salvarPerfil(
        perfilOtp.copyWith(
          autorNomePublico: 'Lucas Montanha',
          limparUserId: true,
        ),
      );
      final perfilApple = await servico.entrarComApple();
      expect(perfilApple.userId, equals('uuid-apple-ok'));
      expect(perfilApple.autorNomePublico, equals('Lucas Montanha'));
      expect(perfilApple.precisaCompletarPerfil, isTrue);

      // 3. 1º login via Google pré-preenche sugestão do provedor mantendo precisaCompletarPerfil = true
      await servico.encerrarSessao();
      expect(servico.estaAutenticado, isFalse);

      final perfilGoogle = await servico.entrarComGoogle();
      expect(perfilGoogle.userId, equals('uuid-google-ok'));
      expect(perfilGoogle.autorNomePublico, equals('Marina Google'));
      expect(
        perfilGoogle.fotoUrl,
        equals('https://lh3.googleusercontent.com/a/marina.jpg'),
      );
      expect(perfilGoogle.precisaCompletarPerfil, isTrue);

      // 4. Conta já existente em public.perfis entra direto com perfilRemotoConfirmado = true
      await servico.encerrarSessao();
      possuiLinhaPerfis = true;
      final perfilExistente = await servico.verificarCodigoOtpEmail(
        email: 'marina@aresta.com',
        codigo: '123456',
      );
      expect(perfilExistente.autorIdPublico, equals('z9Yx8Wv7Ut6Sr5'));
      expect(perfilExistente.autorNomePublico, equals('Marina Oficial'));
      expect(perfilExistente.clubeAssociacao, equals('ACEMG'));
      expect(perfilExistente.fotoUrl, isNull);
      expect(perfilExistente.perfilRemotoConfirmado, isTrue);
      expect(perfilExistente.precisaCompletarPerfil, isFalse);
    });

    test('atualizarPerfilRemoto persiste nome, clube e foto no Cloudflare R2, GoTrue e public.perfis e suporta removerFoto', () async {
      final requisicoes = <http.Request>[];
      final idLocal = repositorio.obterPerfil().autorIdPublico;
      final urlR2 =
          'https://serving.arestaclimb.com/perfil/$idLocal/avatar.webp?v=$hashValido';

      final clienteFake = ClienteHttpAresta.paraTestes(
        MockClient((request) async {
          requisicoes.add(request);
          if (request.url.path == '/api/v1/perfil/midia/avatar.webp' &&
              request.method == 'PUT') {
            return http.Response(
              jsonEncode({
                'autor_id_publico': idLocal,
                'avatar_url': urlR2,
                'sha256': hashValido,
                'tamanho_bytes': 12,
              }),
              200,
            );
          }
          if (request.url.path == '/api/v1/perfil/midia' &&
              request.method == 'DELETE') {
            return http.Response(
              jsonEncode({
                'autor_id_publico': idLocal,
                'arquivos_removidos': 1,
              }),
              200,
            );
          }
          return http.Response('{}', 200);
        }),
      );

      await repositorio.salvarPerfil(
        repositorio.obterPerfil().copyWith(
          userId: 'usr-1',
          accessToken: 'jwt-ativo-1',
        ),
      );

      final servico = ServicoAutenticacaoLocal(
        repositorio: repositorio,
        clienteHttp: clienteFake,
        obterUrlSupabase: () => 'https://yzkhiaoqtxvvcyyuwmqg.supabase.co',
        obterUrlMidiaPerfil: () => 'https://serving.arestaclimb.com',
        obterAnonKeySupabase: () => 'anon-key-1',
      );

      final bytesWebp = Uint8List.fromList([
        0x52, 0x49, 0x46, 0x46, 0x10, 0x00, 0x00, 0x00,
        0x57, 0x45, 0x42, 0x50,
      ]);
      final atualizado = await servico.atualizarPerfilRemoto(
        novoNome: 'Tonico',
        novosBytesFotoWebp: bytesWebp,
        novoClubeAssociacao: 'FEMERJ',
        atualizarClubeAssociacao: true,
      );
      expect(atualizado.autorNomePublico, equals('Tonico'));
      expect(atualizado.clubeAssociacao, equals('FEMERJ'));
      expect(atualizado.fotoUrl, equals(urlR2));
      expect(atualizado.perfilRemotoConfirmado, isTrue);
      expect(atualizado.precisaCompletarPerfil, isFalse);
      expect(
        requisicoes.any(
          (r) => r.url.path.endsWith('/auth/v1/user') && r.method == 'PUT',
        ),
        isTrue,
      );

      final semFotoEClube = await servico.atualizarPerfilRemoto(
        novaFotoUrl: 'https://ignorado-quando-remover-foto.com/a.webp',
        removerFoto: true,
        novoClubeAssociacao: 'Não sou associado',
        atualizarClubeAssociacao: true,
      );
      expect(semFotoEClube.fotoUrl, isNull);
      expect(semFotoEClube.clubeAssociacao, isNull);

      final comNovaUrl = await servico.atualizarPerfilRemoto(
        novaFotoUrl: urlR2,
      );
      expect(comNovaUrl.fotoUrl, equals(urlR2));
    });

    test('garantirSessaoEPerfilSincronizados renova JWT expirado via refreshToken e reconcilia public.perfis', () async {
      var chamadasRefresh = 0;
      var chamadasPerfis = 0;
      final clienteFake = ClienteHttpAresta.paraTestes(
        MockClient((request) async {
          if (request.url.path.endsWith('/auth/v1/token') &&
              request.url.queryParameters['grant_type'] == 'refresh_token') {
            chamadasRefresh++;
            return http.Response(
              jsonEncode({
                'access_token': 'jwt-renovado-$chamadasRefresh',
                'refresh_token': 'refresh-renovado-$chamadasRefresh',
                'user': {
                  'id': 'usr-reconciliado',
                  'user_metadata': <String, dynamic>{},
                },
              }),
              200,
            );
          }
          if (request.url.path.endsWith('/rest/v1/perfis')) {
            chamadasPerfis++;
            return http.Response(
              jsonEncode([
                {
                  'autor_id_publico': 'z9Yx8Wv7Ut6Sr5',
                  'autor_nome_publico': 'Atleta Canônico',
                  'avatar_url':
                      'https://serving.arestaclimb.com/perfil/z9Yx8Wv7Ut6Sr5/avatar.webp',
                  'clube_associacao': 'FEMESP',
                },
              ]),
              200,
            );
          }
          return http.Response('{}', 200);
        }),
      );

      final servico = ServicoAutenticacaoLocal(
        repositorio: repositorio,
        clienteHttp: clienteFake,
        obterUrlSupabase: () => 'https://yzkhiaoqtxvvcyyuwmqg.supabase.co',
        obterAnonKeySupabase: () => 'anon-key-1',
      );

      final semConta = await servico.garantirSessaoEPerfilSincronizados();
      expect(semConta.estaAutenticado, isFalse);
      expect(chamadasRefresh, 0);

      await repositorio.salvarPerfil(
        repositorio.obterPerfil().copyWith(userId: 'usr-reconciliado'),
      );
      final semTokens = await servico.garantirSessaoEPerfilSincronizados();
      expect(semTokens.accessToken, isNull);
      expect(chamadasRefresh, 0);

      await repositorio.salvarPerfil(
        repositorio.obterPerfil().copyWith(
          userId: 'usr-reconciliado',
          accessToken: 'jwt-valido-1',
          refreshToken: 'refresh-valido-1',
        ),
      );
      final reconciliado = await servico.garantirSessaoEPerfilSincronizados();
      expect(chamadasRefresh, 0);
      expect(chamadasPerfis, 1);
      expect(reconciliado.autorIdPublico, 'z9Yx8Wv7Ut6Sr5');
      expect(reconciliado.autorNomePublico, 'Atleta Canônico');
      expect(reconciliado.clubeAssociacao, 'FEMESP');
      expect(reconciliado.perfilRemotoConfirmado, isTrue);

      final renovado = await servico.garantirSessaoEPerfilSincronizados(
        forcarRenovacaoToken: true,
      );
      expect(chamadasRefresh, 1);
      expect(renovado.accessToken, 'jwt-renovado-1');
      expect(renovado.refreshToken, 'refresh-renovado-1');

      final servicoVazio = ServicoAutenticacaoLocal(
        repositorio: repositorio,
        clienteHttp: ClienteHttpAresta.paraTestes(
          MockClient((_) async => http.Response('[]', 200)),
        ),
        obterUrlSupabase: () => 'https://yzkhiaoqtxvvcyyuwmqg.supabase.co',
        obterAnonKeySupabase: () => 'anon-key-1',
      );
      final preservado = await servicoVazio.garantirSessaoEPerfilSincronizados();
      expect(preservado.perfilRemotoConfirmado, isTrue);
    });

    test('excluirConta falha rápido sem sessão/token, limpa R2 quando perfil confirmado, renova JWT em 401 e limpa caderneta local', () async {
      var tentativasRpc = 0;
      var chamadasDeleteR2 = 0;
      final clienteFake = ClienteHttpAresta.paraTestes(
        MockClient((request) async {
          if (request.url.path == '/api/v1/perfil/midia' &&
              request.method == 'DELETE') {
            chamadasDeleteR2++;
            if (request.headers['Authorization'] == 'Bearer jwt-expirado') {
              return http.Response('{"erro":"JWT expired"}', 401);
            }
            return http.Response(
              '{"autor_id_publico":"x8siJek3FiG3aB","arquivos_removidos":1}',
              200,
            );
          }
          if (request.url.path.endsWith('/auth/v1/token') &&
              request.url.queryParameters['grant_type'] == 'refresh_token') {
            return http.Response(
              jsonEncode({
                'access_token': 'jwt-fresco',
                'refresh_token': 'refresh-fresco',
                'user': {'id': 'usr-del-1'},
              }),
              200,
            );
          }
          if (request.url.path.endsWith('/rest/v1/perfis')) {
            return http.Response('[]', 200);
          }
          if (request.url.path.endsWith('/rest/v1/rpc/excluir_minha_conta')) {
            tentativasRpc++;
            if (request.headers['Authorization'] == 'Bearer jwt-expirado') {
              return http.Response('{"message":"JWT expired"}', 401);
            }
            if (request.headers['Authorization'] == 'Bearer jwt-erro-500') {
              return http.Response('{"message":"Internal error"}', 500);
            }
            return http.Response('', 204);
          }
          return http.Response('{}', 200);
        }),
      );

      final servico = ServicoAutenticacaoLocal(
        repositorio: repositorio,
        clienteHttp: clienteFake,
        obterUrlSupabase: () => 'https://yzkhiaoqtxvvcyyuwmqg.supabase.co',
        obterUrlMidiaPerfil: () => 'https://serving.arestaclimb.com',
        obterAnonKeySupabase: () => 'anon-key-1',
      );

      await expectLater(
        servico.excluirConta,
        throwsA(isA<ExcecaoAutenticacao>()),
      );

      await repositorio.salvarPerfil(
        repositorio.obterPerfil().copyWith(userId: 'usr-del-1'),
      );
      await expectLater(
        servico.excluirConta,
        throwsA(isA<ExcecaoAutenticacao>()),
      );

      await repositorio.salvarPerfil(
        repositorio.obterPerfil().copyWith(
          userId: 'usr-del-1',
          accessToken: 'jwt-erro-500',
        ),
      );
      await expectLater(
        servico.excluirConta,
        throwsA(isA<ExcecaoAutenticacao>()),
      );

      await repositorio.salvarPerfil(
        repositorio.obterPerfil().copyWith(
          userId: 'usr-del-1',
          limparAccessToken: true,
          refreshToken: 'refresh-valido',
          perfilRemotoConfirmado: true,
        ),
      );
      await servico.excluirConta();
      expect(servico.estaAutenticado, isFalse);
      expect(chamadasDeleteR2, 1);

      tentativasRpc = 0;
      chamadasDeleteR2 = 0;
      await repositorio.salvarPerfil(
        repositorio.obterPerfil().copyWith(
          userId: 'usr-del-1',
          accessToken: 'jwt-expirado',
          refreshToken: 'refresh-valido',
          perfilRemotoConfirmado: true,
        ),
      );
      await servico.excluirConta();
      expect(chamadasDeleteR2, 2);
      expect(tentativasRpc, 1);
      expect(servico.estaAutenticado, isFalse);
      expect(repositorio.cadenasNotifier.value, isEmpty);
    });

    test('deduplica renovações concorrentes de refresh_token sem disparar sync recursivo da caderneta, revoga POST /auth/v1/logout, protege excluirConta de token nulo e preserva perfilRemotoConfirmado = false em falha HTTP', () async {
      var chamadasRefresh = 0;
      var chamadasLogout = 0;
      var retornarTokenNuloNoRefresh = false;
      var falharUpsertPerfis = false;
      final autoresLimpados = <String>[];

      final clienteFake = ClienteHttpAresta.paraTestes(
        MockClient((request) async {
          if (request.url.path.endsWith('/auth/v1/token') &&
              request.url.queryParameters['grant_type'] == 'refresh_token') {
            chamadasRefresh++;
            await Future<void>.delayed(const Duration(milliseconds: 25));
            return http.Response(
              jsonEncode({
                if (!retornarTokenNuloNoRefresh)
                  'access_token': 'jwt-unico-$chamadasRefresh',
                'refresh_token': 'rt-unico-$chamadasRefresh',
                'user': {'id': 'usr-conc-1'},
              }),
              200,
            );
          }
          if (request.url.path.endsWith('/auth/v1/logout')) {
            chamadasLogout++;
            expect(request.method, equals('POST'));
            expect(request.url.queryParameters['scope'], equals('local'));
            return http.Response('', 204);
          }
          if (request.url.path.endsWith('/rest/v1/perfis')) {
            if (request.method == 'POST' && falharUpsertPerfis) {
              return http.Response('{"message":"Erro no banco"}', 500);
            }
            return http.Response('[]', 200);
          }
          if (request.url.path.endsWith('/rest/v1/rpc/excluir_minha_conta')) {
            return http.Response('{"message":"JWT expired"}', 401);
          }
          return http.Response('{}', 200);
        }),
      );

      final servico = ServicoAutenticacaoLocal(
        repositorio: repositorio,
        clienteHttp: clienteFake,
        obterUrlSupabase: () => 'https://yzkhiaoqtxvvcyyuwmqg.supabase.co',
        obterUrlMidiaPerfil: () => 'https://serving.arestaclimb.com',
        obterAnonKeySupabase: () => 'anon-key-1',
        aoLimparSessaoAutor: (autorId) async {
          autoresLimpados.add(autorId);
        },
      );

      final autorIdInicial = repositorio.obterPerfil().autorIdPublico;
      await repositorio.salvarPerfil(
        repositorio.obterPerfil().copyWith(
          userId: 'usr-conc-1',
          accessToken: 'jwt-antigo',
          refreshToken: 'rt-inicial',
          perfilRemotoConfirmado: false,
        ),
      );
      expect(clienteCadenasFake.ultimoAccessToken, isNull);

      // 1. Duas renovações simultâneas compartilham o mesmo refresh e NÃO disparam sincronizarComNuvem
      final resultados = await Future.wait([
        servico.garantirSessaoEPerfilSincronizados(forcarRenovacaoToken: true),
        servico.garantirSessaoEPerfilSincronizados(forcarRenovacaoToken: true),
      ]);
      expect(chamadasRefresh, equals(1));
      expect(resultados[0].accessToken, equals('jwt-unico-1'));
      expect(resultados[1].accessToken, equals('jwt-unico-1'));
      expect(clienteCadenasFake.ultimoAccessToken, isNull);

      // 2. Falha HTTP no upsert de public.perfis mantém perfilRemotoConfirmado == false
      falharUpsertPerfis = true;
      final perfilFalho = await servico.atualizarPerfilRemoto(
        novoNome: 'Escalador Sem Confirmacao',
      );
      expect(perfilFalho.perfilRemotoConfirmado, isFalse);

      // 3. excluirConta com refresh retornando accessToken nulo lança ExcecaoAutenticacao limpa sem crash de null-check
      retornarTokenNuloNoRefresh = true;
      await expectLater(
        servico.excluirConta,
        throwsA(isA<ExcecaoAutenticacao>()),
      );
      retornarTokenNuloNoRefresh = false;

      // Restaura token válido para testar logout remoto + limpeza do cofre
      await repositorio.salvarPerfil(
        repositorio.obterPerfil().copyWith(
          userId: 'usr-conc-1',
          accessToken: 'jwt-ativo-logout',
          refreshToken: 'rt-ativo-logout',
        ),
      );
      expect(cofreSessao.dadosPersistidos, isNotEmpty);

      await servico.encerrarSessao();
      expect(chamadasLogout, equals(1));
      expect(autoresLimpados, equals([autorIdInicial]));
      expect(cofreSessao.dadosPersistidos, isEmpty);
      expect(servico.estaAutenticado, isFalse);
    });
  });
}
