// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/openapi/generated/dart/midia_perfil.dart';
import 'package:frontend/services/autenticacao/cliente_supabase_autenticacao.dart';
import 'package:frontend/services/autenticacao/servico_autenticacao.dart';
import 'package:frontend/services/caderneta/armazenamento_local_caderneta.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/http/cliente_http_aresta.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../fakes/cliente_cadenas_supabase_fake.dart';
import '../../fakes/armazenamento_seguro_sessao_fake.dart';
import '../../fakes/autenticador_nativo_fake.dart';
import '../../fakes/cliente_http_fake.dart';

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
      final corposOtp = <Map<String, dynamic>>[];
      final clienteFake = ClienteHttpAresta.paraTestes(
        ClienteHttpFake.comRequisicao((request) async {
          if (request.url.path.endsWith('/auth/v1/otp')) {
            corposOtp.add(jsonDecode(request.body) as Map<String, dynamic>);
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
        autenticadorNativo: AutenticadorNativoFake.jwtDeterministico(),
      );
      final servico = ServicoAutenticacaoLocal(
        repositorio: repositorio,
        clienteSupabase: clienteSupabase,
        obterAnonKeySupabase: () => 'sb_publishable_teste',
        obterCodigoIdiomaAtual: () => 'ja',
      );

      final idPublicoAntesLogin = repositorio.obterPerfil().autorIdPublico;
      expect(idPublicoAntesLogin, isEmpty);

      // 1. 1º login via OTP sem public.perfis -> envia data.idioma_preferido ativo, gera autorIdPublico NanoID 14c somente no login, nome vazio e precisaCompletarPerfil = true
      await servico.solicitarCodigoOtpEmail(email: '  lucas.rocha@aresta.com ');
      expect(
        corposOtp.last['data'],
        equals({'idioma_preferido': 'ja'}),
      );
      final perfilOtp = await servico.verificarCodigoOtpEmail(
        email: '  lucas.rocha@aresta.com ',
        codigo: ' 1234 5678 ',
      );
      expect(servico.estaAutenticado, isTrue);
      expect(perfilOtp.userId, equals('uuid-otp-ok'));
      expect(perfilOtp.autorIdPublico.length, equals(14));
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
      await repositorio.salvarPerfil(
        repositorio.obterPerfil().copyWith(
          userId: 'usr-1',
          autorIdPublico: 'x8siJek3FiG3aB',
          accessToken: 'jwt-ativo-1',
        ),
      );
      final idLocal = repositorio.obterPerfil().autorIdPublico;
      final urlR2 =
          'https://perfil.arestaclimb.com/$idLocal/avatar.webp?v=$hashValido';

      final clienteFake = ClienteHttpAresta.paraTestes(
        ClienteHttpFake.comRequisicao((request) async {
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

      final servico = ServicoAutenticacaoLocal(
        repositorio: repositorio,
        clienteHttp: clienteFake,
        obterUrlSupabase: () => 'https://yzkhiaoqtxvvcyyuwmqg.supabase.co',
        obterUrlMidiaPerfil: () => urlServidorPadraoMidiaPerfil,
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

      requisicoes.clear();
      final comNovaUrl = await servico.atualizarPerfilRemoto(
        novaFotoUrl: urlR2,
      );
      expect(comNovaUrl.fotoUrl, equals(urlR2));
      expect(
        requisicoes.any((r) => r.url.path.startsWith('/api/v1/perfil/midia')),
        isFalse,
      );
    });

    test('garantirSessaoEPerfilSincronizados renova JWT expirado via refreshToken e reconcilia public.perfis', () async {
      var chamadasRefresh = 0;
      var chamadasPerfis = 0;
      final clienteFake = ClienteHttpAresta.paraTestes(
        ClienteHttpFake.comRequisicao((request) async {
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
                      'https://perfil.arestaclimb.com/z9Yx8Wv7Ut6Sr5/avatar.webp',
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
          ClienteHttpFake.comRequisicao((_) async => http.Response('[]', 200)),
        ),
        obterUrlSupabase: () => 'https://yzkhiaoqtxvvcyyuwmqg.supabase.co',
        obterAnonKeySupabase: () => 'anon-key-1',
      );
      final preservado = await servicoVazio.garantirSessaoEPerfilSincronizados();
      expect(preservado.perfilRemotoConfirmado, isTrue);
    });

    group('agendarExclusaoConta (carência de 7 dias)', () {
      Future<void> prepararSessao({
        String accessToken = 'jwt-ok',
        String? refreshToken = 'refresh-valido',
      }) async {
        await repositorio.salvarPerfil(
          repositorio.obterPerfil().copyWith(
            userId: 'usr-del-1',
            autorNomePublico: 'Escalador',
            accessToken: accessToken,
            refreshToken: refreshToken,
            limparRefreshToken: refreshToken == null,
            perfilRemotoConfirmado: true,
          ),
        );
      }

      ServicoAutenticacaoLocal criarServicoAgendamento({
        required Future<http.Response> Function(http.Request request) handler,
        Future<void> Function()? aoLimparInteracoesLocais,
      }) => ServicoAutenticacaoLocal(
        repositorio: repositorio,
        clienteHttp: ClienteHttpAresta.paraTestes(ClienteHttpFake.comRequisicao(handler)),
        obterUrlSupabase: () => 'https://yzkhiaoqtxvvcyyuwmqg.supabase.co',
        obterUrlMidiaPerfil: () => urlServidorPadraoMidiaPerfil,
        obterAnonKeySupabase: () => 'anon-key-1',
        aoLimparInteracoesLocais: aoLimparInteracoesLocais ?? () async {},
        obterCodigoIdiomaAtual: () => 'pt-BR',
      );

      test('falha rápido sem conta autenticada ou sem tokens de acesso', () async {
        final servico = criarServicoAgendamento(
          handler: (_) async => http.Response('{}', 200),
        );

        await expectLater(
          servico.agendarExclusaoConta,
          throwsA(isA<ExcecaoAutenticacao>()),
        );

        await repositorio.salvarPerfil(
          repositorio.obterPerfil().copyWith(userId: 'usr-del-1'),
        );
        await expectLater(
          servico.agendarExclusaoConta,
          throwsA(isA<ExcecaoAutenticacao>()),
        );
      });

      test('mantém sessão ativa sem erro no Sentry ao receber PT404', () async {
        AppLogger.resetForTesting();
        addTearDown(AppLogger.resetForTesting);
        final errosSentry = <String>[];
        AppLogger.instance.aoRegistrarErroOuCrash =
            (erro, st, msg, {required fatal}) => errosSentry.add(msg);

        await prepararSessao();
        final servico = criarServicoAgendamento(
          handler: (_) async => http.Response(
            jsonEncode({'code': 'PT404', 'message': 'Perfil ausente'}),
            404,
          ),
        );

        await expectLater(
          servico.agendarExclusaoConta,
          throwsA(
            isA<ExcecaoAutenticacao>()
                .having((e) => e.ehErroUsuario, 'ehErroUsuario', isTrue),
          ),
        );
        expect(servico.estaAutenticado, isTrue);
        expect(errosSentry, isEmpty);
      });

      test('reporta erro HTTP 500 ao Sentry e mantém sessão ativa', () async {
        AppLogger.resetForTesting();
        addTearDown(AppLogger.resetForTesting);
        final errosSentry = <String>[];
        AppLogger.instance.aoRegistrarErroOuCrash =
            (erro, st, msg, {required fatal}) => errosSentry.add(msg);

        await prepararSessao();
        final servico = criarServicoAgendamento(
          handler: (_) async =>
              http.Response('{"message":"Internal error"}', 500),
        );

        await expectLater(
          servico.agendarExclusaoConta,
          throwsA(isA<ExcecaoAutenticacao>()),
        );
        expect(servico.estaAutenticado, isTrue);
        expect(errosSentry, hasLength(1));
      });

      test(
        'mantém sessão ativa após timeout quando GET somente-leitura não confirma agendamento',
        () async {
          await prepararSessao();
          final servico = criarServicoAgendamento(
            handler: (request) async {
              if (request.url.path.endsWith('/rest/v1/perfis')) {
                return http.Response(
                  jsonEncode([
                    {
                      'autor_id_publico': 'x8siJek3FiG3aB',
                      'autor_nome_publico': 'Escalador',
                      'exclusao_agendada_em': null,
                    },
                  ]),
                  200,
                );
              }
              throw const SocketException('Offline real');
            },
          );

          await expectLater(
            servico.agendarExclusaoConta,
            throwsA(isA<SocketException>()),
          );
          expect(servico.estaAutenticado, isTrue);
        },
      );

      test(
        'conclui logout global e limpeza local quando timeout ocorre após commit confirmado em GET somente-leitura',
        () async {
          AppLogger.resetForTesting();
          addTearDown(AppLogger.resetForTesting);
          final errosSentry = <String>[];
          AppLogger.instance.aoRegistrarErroOuCrash =
              (erro, st, msg, {required fatal}) => errosSentry.add(msg);
          var interacoesLimpas = 0;

          await prepararSessao();
          final servico = criarServicoAgendamento(
            aoLimparInteracoesLocais: () async => interacoesLimpas++,
            handler: (request) async {
              if (request.url.path.endsWith('/rest/v1/perfis')) {
                return http.Response(
                  jsonEncode([
                    {
                      'autor_id_publico': 'x8siJek3FiG3aB',
                      'autor_nome_publico': 'Escalador',
                      'exclusao_agendada_em': '2026-12-31T04:15:00Z',
                    },
                  ]),
                  200,
                );
              }
              if (request.url.path.endsWith('/auth/v1/logout')) {
                throw const SocketException('Offline no logout');
              }
              throw const SocketException('Timeout após commit');
            },
          );

          final data = await servico.agendarExclusaoConta();
          expect(data, equals(DateTime.utc(2026, 12, 31, 4, 15)));
          expect(servico.estaAutenticado, isFalse);
          expect(interacoesLimpas, 1);
          expect(errosSentry, isEmpty);
        },
      );

      test(
        'reporta payload 2xx malformado ao Sentry e conclui limpeza se GET somente-leitura confirmar',
        () async {
          AppLogger.resetForTesting();
          addTearDown(AppLogger.resetForTesting);
          final errosSentry = <String>[];
          AppLogger.instance.aoRegistrarErroOuCrash =
              (erro, st, msg, {required fatal}) => errosSentry.add(msg);

          await prepararSessao();
          final servico = criarServicoAgendamento(
            handler: (request) async {
              if (request.url.path.endsWith('/rest/v1/perfis')) {
                return http.Response(
                  jsonEncode([
                    {
                      'autor_id_publico': 'x8siJek3FiG3aB',
                      'autor_nome_publico': 'Escalador',
                      'exclusao_agendada_em': '2026-12-31T04:15:00Z',
                    },
                  ]),
                  200,
                );
              }
              if (request.url.path.endsWith('/auth/v1/logout')) {
                return http.Response('{"error":"server_error"}', 500);
              }
              return http.Response('{"exclusao_agendada_em":"invalido"}', 200);
            },
          );

          final data = await servico.agendarExclusaoConta();
          expect(data, equals(DateTime.utc(2026, 12, 31, 4, 15)));
          expect(servico.estaAutenticado, isFalse);
          expect(errosSentry, hasLength(2));
        },
      );

      test(
        'renova JWT em 401, chama logout global, preserva avatar no R2 e limpa caderneta e interações',
        () async {
          var chamadasDeleteR2 = 0;
          final escoposLogout = <String>[];
          var interacoesLimpas = 0;

          await prepararSessao(accessToken: 'jwt-expirado');
          final servico = criarServicoAgendamento(
            aoLimparInteracoesLocais: () async => interacoesLimpas++,
            handler: (request) async {
              if (request.url.path == '/api/v1/perfil/midia' &&
                  request.method == 'DELETE') {
                chamadasDeleteR2++;
                return http.Response('{}', 200);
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
                return http.Response(
                  jsonEncode([
                    {
                      'autor_id_publico': 'x8siJek3FiG3aB',
                      'autor_nome_publico': 'Escalador',
                      'idioma_preferido': 'pt',
                    },
                  ]),
                  200,
                );
              }
              if (request.url.path.endsWith(
                '/rest/v1/rpc/agendar_exclusao_minha_conta',
              )) {
                if (request.headers['Authorization'] == 'Bearer jwt-expirado') {
                  return http.Response('{"message":"JWT expired"}', 401);
                }
                return http.Response(
                  jsonEncode({'exclusao_agendada_em': '2026-12-31T04:15:00Z'}),
                  200,
                );
              }
              if (request.url.path.endsWith('/auth/v1/logout')) {
                escoposLogout.add(request.url.queryParameters['scope'] ?? '');
                return http.Response('', 204);
              }
              return http.Response('{}', 200);
            },
          );

          final data = await servico.agendarExclusaoConta();
          expect(data, equals(DateTime.utc(2026, 12, 31, 4, 15)));
          expect(escoposLogout, equals(['global']));
          expect(chamadasDeleteR2, 0);
          expect(servico.estaAutenticado, isFalse);
          expect(repositorio.cadenasNotifier.value, isEmpty);
          expect(interacoesLimpas, 1);
        },
      );
    });

    group('cancelarExclusaoConta e encerrarSessao', () {
      Future<void> prepararSessaoEmCarencia() async {
        await repositorio.salvarPerfil(
          repositorio.obterPerfil().copyWith(
            userId: 'usr-cancel',
            autorNomePublico: 'Atleta',
            accessToken: 'jwt-1',
            refreshToken: 'ref-1',
            perfilRemotoConfirmado: true,
            exclusaoAgendadaEm: DateTime.utc(2026, 12, 31, 4, 15),
          ),
        );
      }

      ServicoAutenticacaoLocal criarServicoCancelamento(
        Future<http.Response> Function(http.Request request) handler,
      ) => ServicoAutenticacaoLocal(
        repositorio: repositorio,
        clienteHttp: ClienteHttpAresta.paraTestes(ClienteHttpFake.comRequisicao(handler)),
        obterUrlSupabase: () => 'https://yzkhiaoqtxvvcyyuwmqg.supabase.co',
        obterAnonKeySupabase: () => 'anon-key-1',
        obterCodigoIdiomaAtual: () => 'pt-BR',
      );

      test('PT404 marca contaJaExcluidaListenable sem abrir erro no Sentry', () async {
        AppLogger.resetForTesting();
        addTearDown(AppLogger.resetForTesting);
        final errosSentry = <String>[];
        AppLogger.instance.aoRegistrarErroOuCrash =
            (erro, st, msg, {required fatal}) => errosSentry.add(msg);

        await prepararSessaoEmCarencia();
        final servico = criarServicoCancelamento(
          (_) async => http.Response(
            jsonEncode({'code': 'PT404', 'message': 'Conta purgada'}),
            404,
          ),
        );

        await expectLater(
          servico.cancelarExclusaoConta,
          throwsA(
            isA<ExcecaoAutenticacao>()
                .having((e) => e.codigoErroServidor, 'code', 'PT404')
                .having((e) => e.ehErroUsuario, 'ehErroUsuario', isTrue),
          ),
        );
        expect(servico.contaJaExcluidaListenable.value, isTrue);
        expect(errosSentry, isEmpty);
      });

      test('PGRST202 reporta erro técnico no Sentry sem marcar conta purgada', () async {
        AppLogger.resetForTesting();
        addTearDown(AppLogger.resetForTesting);
        final errosSentry = <String>[];
        AppLogger.instance.aoRegistrarErroOuCrash =
            (erro, st, msg, {required fatal}) => errosSentry.add(msg);

        await prepararSessaoEmCarencia();
        final servico = criarServicoCancelamento(
          (_) async => http.Response(
            jsonEncode({'code': 'PGRST202', 'message': 'RPC ausente'}),
            404,
          ),
        );

        await expectLater(
          servico.cancelarExclusaoConta,
          throwsA(isA<ExcecaoAutenticacao>()),
        );
        expect(servico.contaJaExcluidaListenable.value, isFalse);
        expect(errosSentry, hasLength(1));
      });

      test('falha offline lança erro de conexão sem abrir erro no Sentry', () async {
        AppLogger.resetForTesting();
        addTearDown(AppLogger.resetForTesting);
        final errosSentry = <String>[];
        AppLogger.instance.aoRegistrarErroOuCrash =
            (erro, st, msg, {required fatal}) => errosSentry.add(msg);

        await prepararSessaoEmCarencia();
        final servico = criarServicoCancelamento(
          (_) async => throw const SocketException('Sem sinal'),
        );

        await expectLater(
          servico.cancelarExclusaoConta,
          throwsA(
            isA<ExcecaoAutenticacao>()
                .having((e) => e.ehErroUsuario, 'ehErroUsuario', isTrue),
          ),
        );
        expect(errosSentry, isEmpty);
      });

      test('401 seguido de refresh revogado encerra sessão local sem Sentry', () async {
        AppLogger.resetForTesting();
        addTearDown(AppLogger.resetForTesting);
        final errosSentry = <String>[];
        AppLogger.instance.aoRegistrarErroOuCrash =
            (erro, st, msg, {required fatal}) => errosSentry.add(msg);

        await prepararSessaoEmCarencia();
        final servico = criarServicoCancelamento((request) async {
          if (request.url.path.endsWith('/auth/v1/token')) {
            return http.Response(
              jsonEncode({
                'code': 400,
                'error_code': 'refresh_token_not_found',
              }),
              400,
            );
          }
          return http.Response(
            jsonEncode({'code': 401, 'error_code': 'bad_jwt'}),
            401,
          );
        });

        await expectLater(
          servico.cancelarExclusaoConta,
          throwsA(
            isA<ExcecaoAutenticacao>()
                .having((e) => e.sessaoRevogada, 'sessaoRevogada', isTrue),
          ),
        );
        expect(servico.estaAutenticado, isFalse);
        expect(errosSentry, isEmpty);
      });

      test('HTTP 204 limpa carência local e restaura acesso ao aplicativo', () async {
        await prepararSessaoEmCarencia();
        final servico = criarServicoCancelamento((request) async {
          if (request.url.path.endsWith(
            '/rest/v1/rpc/cancelar_exclusao_minha_conta',
          )) {
            return http.Response('', 204);
          }
          return http.Response(
            jsonEncode([
              {
                'autor_id_publico': 'x8siJek3FiG3aB',
                'autor_nome_publico': 'Atleta',
                'idioma_preferido': 'pt-BR',
              },
            ]),
            200,
          );
        });

        await servico.cancelarExclusaoConta();
        expect(servico.obterPerfil().estaEmCarenciaExclusao, isFalse);
        expect(servico.contaJaExcluidaListenable.value, isFalse);
      });

      test('encerrarSessao dispara logout?scope=local sem bloquear limpeza local', () async {
        final escoposLogout = <String>[];
        await prepararSessaoEmCarencia();
        final servico = criarServicoCancelamento((request) async {
          if (request.url.path.endsWith('/auth/v1/logout')) {
            escoposLogout.add(request.url.queryParameters['scope'] ?? '');
            return http.Response('', 204);
          }
          return http.Response('{}', 200);
        });

        await servico.encerrarSessao();
        await Future<void>.delayed(Duration.zero);
        expect(servico.estaAutenticado, isFalse);
        expect(escoposLogout, equals(['local']));
      });
    });

    group('proteção contra corridas com _geracaoSessao', () {
      ServicoAutenticacaoLocal criarServicoComPorta(
        Completer<http.Response> portaGetPerfis,
      ) => ServicoAutenticacaoLocal(
        repositorio: repositorio,
        clienteHttp: ClienteHttpAresta.paraTestes(
          ClienteHttpFake.comRequisicao((request) async {
            if (request.url.path.endsWith('/rest/v1/perfis') &&
                request.method == 'GET') {
              return portaGetPerfis.future;
            }
            if (request.url.path.endsWith(
              '/rest/v1/rpc/cancelar_exclusao_minha_conta',
            )) {
              return http.Response('', 204);
            }
            if (request.url.path.endsWith(
              '/rest/v1/rpc/agendar_exclusao_minha_conta',
            )) {
              return http.Response(
                jsonEncode({'exclusao_agendada_em': '2026-12-31T04:15:00Z'}),
                200,
              );
            }
            return http.Response('', 204);
          }),
        ),
        obterUrlSupabase: () => 'https://yzkhiaoqtxvvcyyuwmqg.supabase.co',
        obterAnonKeySupabase: () => 'anon-key-1',
        aoLimparInteracoesLocais: () async {},
        obterCodigoIdiomaAtual: () => 'pt-BR',
      );

      test('Sair durante reconciliação lenta impede ressuscitação da sessão', () async {
        final porta = Completer<http.Response>();
        final servico = criarServicoComPorta(porta);
        await repositorio.salvarPerfil(
          repositorio.obterPerfil().copyWith(
            userId: 'usr-race-1',
            autorNomePublico: 'Atleta',
            accessToken: 'jwt-1',
            perfilRemotoConfirmado: true,
            exclusaoAgendadaEm: DateTime.utc(2026, 12, 31, 4, 15),
          ),
        );

        final futReconciliacao = servico.garantirSessaoEPerfilSincronizados();
        await servico.encerrarSessao();
        porta.complete(
          http.Response(
            jsonEncode([
              {
                'autor_id_publico': 'x8siJek3FiG3aB',
                'autor_nome_publico': 'Atleta',
                'exclusao_agendada_em': '2026-12-31T04:15:00Z',
              },
            ]),
            200,
          ),
        );
        await futReconciliacao;

        expect(servico.estaAutenticado, isFalse);
      });

      test('Cancelar exclusão durante reconciliação lenta impede reativação do portão', () async {
        final porta = Completer<http.Response>();
        final servico = criarServicoComPorta(porta);
        await repositorio.salvarPerfil(
          repositorio.obterPerfil().copyWith(
            userId: 'usr-race-2',
            autorNomePublico: 'Atleta',
            accessToken: 'jwt-2',
            perfilRemotoConfirmado: true,
            exclusaoAgendadaEm: DateTime.utc(2026, 12, 31, 4, 15),
          ),
        );

        final futReconciliacao = servico.garantirSessaoEPerfilSincronizados();
        await servico.cancelarExclusaoConta();
        porta.complete(
          http.Response(
            jsonEncode([
              {
                'autor_id_publico': 'x8siJek3FiG3aB',
                'autor_nome_publico': 'Atleta',
                'exclusao_agendada_em': '2026-12-31T04:15:00Z',
              },
            ]),
            200,
          ),
        );
        await futReconciliacao;

        expect(servico.obterPerfil().estaEmCarenciaExclusao, isFalse);
      });

      test('Agendar exclusão durante reconciliação lenta impede restauração de tokens revogados', () async {
        final porta = Completer<http.Response>();
        final servico = criarServicoComPorta(porta);
        await repositorio.salvarPerfil(
          repositorio.obterPerfil().copyWith(
            userId: 'usr-race-3',
            autorNomePublico: 'Atleta',
            accessToken: 'jwt-3',
            perfilRemotoConfirmado: true,
          ),
        );

        final futReconciliacao = servico.garantirSessaoEPerfilSincronizados();
        await servico.agendarExclusaoConta();
        porta.complete(
          http.Response(
            jsonEncode([
              {
                'autor_id_publico': 'x8siJek3FiG3aB',
                'autor_nome_publico': 'Atleta',
              },
            ]),
            200,
          ),
        );
        await futReconciliacao;

        expect(servico.estaAutenticado, isFalse);
        expect(servico.obterPerfil().accessToken, isNull);
      });
    });

    group('sincronizarIdiomaPreferido e conta purgada', () {
      test('lê linha fresca de public.perfis preservando nome, foto e clube remotos', () async {
        final upserts = <Map<String, dynamic>>[];
        final servico = ServicoAutenticacaoLocal(
          repositorio: repositorio,
          clienteHttp: ClienteHttpAresta.paraTestes(
            ClienteHttpFake.comRequisicao((request) async {
              if (request.url.path.endsWith('/rest/v1/perfis') &&
                  request.method == 'GET') {
                return http.Response(
                  jsonEncode([
                    {
                      'autor_id_publico': 'x8siJek3FiG3aB',
                      'autor_nome_publico': 'Editado No Fixalog',
                      'avatar_url':
                          'https://perfil.arestaclimb.com/x8siJek3FiG3aB/avatar.webp?v=abc',
                      'clube_associacao': 'FEMERJ',
                      'idioma_preferido': 'pt',
                    },
                  ]),
                  200,
                );
              }
              upserts.add(jsonDecode(request.body) as Map<String, dynamic>);
              return http.Response('{}', 201);
            }),
          ),
          obterUrlSupabase: () => 'https://yzkhiaoqtxvvcyyuwmqg.supabase.co',
          obterAnonKeySupabase: () => 'anon-key-1',
        );
        await repositorio.salvarPerfil(
          repositorio.obterPerfil().copyWith(
            userId: 'usr-idioma',
            autorNomePublico: 'Nome Antigo Local',
            accessToken: 'jwt-1',
            perfilRemotoConfirmado: true,
          ),
        );

        await servico.sincronizarIdiomaPreferido('en-US');
        expect(upserts, hasLength(1));
        expect(upserts.single['autor_nome_publico'], 'Editado No Fixalog');
        expect(upserts.single['clube_associacao'], 'FEMERJ');
        expect(upserts.single['idioma_preferido'], 'en-US');
      });

      test('aborta escrita de idioma e ativa portão local se servidor retornou carência', () async {
        final upserts = <Map<String, dynamic>>[];
        final servico = ServicoAutenticacaoLocal(
          repositorio: repositorio,
          clienteHttp: ClienteHttpAresta.paraTestes(
            ClienteHttpFake.comRequisicao((request) async {
              if (request.url.path.endsWith('/rest/v1/perfis') &&
                  request.method == 'GET') {
                return http.Response(
                  jsonEncode([
                    {
                      'autor_id_publico': 'x8siJek3FiG3aB',
                      'autor_nome_publico': 'Escalador',
                      'exclusao_agendada_em': '2026-12-31T04:15:00Z',
                      'idioma_preferido': 'pt',
                    },
                  ]),
                  200,
                );
              }
              upserts.add(jsonDecode(request.body) as Map<String, dynamic>);
              return http.Response('{}', 201);
            }),
          ),
          obterUrlSupabase: () => 'https://yzkhiaoqtxvvcyyuwmqg.supabase.co',
          obterAnonKeySupabase: () => 'anon-key-1',
        );
        await repositorio.salvarPerfil(
          repositorio.obterPerfil().copyWith(
            userId: 'usr-idioma-car',
            autorNomePublico: 'Escalador',
            accessToken: 'jwt-1',
            perfilRemotoConfirmado: true,
          ),
        );

        await servico.sincronizarIdiomaPreferido('fr');
        expect(upserts, isEmpty);
        expect(servico.obterPerfil().estaEmCarenciaExclusao, isTrue);
      });

      test('GET [] com portão ativo marca conta purgada sem desbloquear o portão', () async {
        final servico = ServicoAutenticacaoLocal(
          repositorio: repositorio,
          clienteHttp: ClienteHttpAresta.paraTestes(
            ClienteHttpFake.comRequisicao((_) async => http.Response('[]', 200)),
          ),
          obterUrlSupabase: () => 'https://yzkhiaoqtxvvcyyuwmqg.supabase.co',
          obterAnonKeySupabase: () => 'anon-key-1',
        );
        await repositorio.salvarPerfil(
          repositorio.obterPerfil().copyWith(
            userId: 'usr-purg',
            autorNomePublico: 'Escalador',
            accessToken: 'jwt-1',
            perfilRemotoConfirmado: true,
            exclusaoAgendadaEm: DateTime.utc(2026, 12, 31, 4, 15),
          ),
        );

        final purgado = await servico.garantirSessaoEPerfilSincronizados();
        expect(purgado.estaEmCarenciaExclusao, isTrue);
        expect(servico.contaJaExcluidaListenable.value, isTrue);
      });
    });

    group('garantirSessaoEPerfilSincronizados (reconciliação, coalescência e refresh)', () {
      Future<void> prepararSessaoReconciliacao({
        DateTime? exclusaoAgendadaEm,
      }) async {
        await repositorio.salvarPerfil(
          repositorio.obterPerfil().copyWith(
            userId: 'usr-recon-1',
            autorNomePublico: 'Escalador',
            accessToken: 'jwt-expirado',
            refreshToken: 'ref-1',
            perfilRemotoConfirmado: true,
            exclusaoAgendadaEm: exclusaoAgendadaEm,
            limparExclusaoAgendadaEm: exclusaoAgendadaEm == null,
          ),
        );
      }

      test('GET perfis retornando 401 dispara renovação automática via refresh_token', () async {
        var chamadasGet = 0;
        var chamadasRefresh = 0;
        await prepararSessaoReconciliacao();
        final servico = ServicoAutenticacaoLocal(
          repositorio: repositorio,
          clienteHttp: ClienteHttpAresta.paraTestes(
            ClienteHttpFake.comRequisicao((request) async {
              if (request.url.path.endsWith('/auth/v1/token')) {
                chamadasRefresh++;
                return http.Response(
                  jsonEncode({
                    'access_token': 'jwt-renovado',
                    'refresh_token': 'ref-renovado',
                    'user': {'id': 'usr-recon-1', 'user_metadata': <String, dynamic>{}},
                  }),
                  200,
                );
              }
              chamadasGet++;
              if (chamadasGet == 1) {
                return http.Response('{"message":"JWT expired"}', 401);
              }
              return http.Response(
                jsonEncode([
                  {
                    'autor_id_publico': 'x8siJek3FiG3aB',
                    'autor_nome_publico': 'Escalador',
                    'idioma_preferido': 'pt-BR',
                  },
                ]),
                200,
              );
            }),
          ),
          obterUrlSupabase: () => 'https://yzkhiaoqtxvvcyyuwmqg.supabase.co',
          obterAnonKeySupabase: () => 'anon-key-1',
          obterCodigoIdiomaAtual: () => 'pt-BR',
        );

        final resultado = await servico.garantirSessaoEPerfilSincronizados();
        expect(resultado.accessToken, equals('jwt-renovado'));
        expect(chamadasRefresh, equals(1));
      });

      test('coalesce chamadas simultâneas e encadeia pedido com forcarRenovacaoToken: true', () async {
        var chamadasRefresh = 0;
        var chamadasGet = 0;
        final portaGet = Completer<http.Response>();
        await prepararSessaoReconciliacao();
        final servico = ServicoAutenticacaoLocal(
          repositorio: repositorio,
          clienteHttp: ClienteHttpAresta.paraTestes(
            ClienteHttpFake.comRequisicao((request) async {
              if (request.url.path.endsWith('/auth/v1/token')) {
                chamadasRefresh++;
                return http.Response(
                  jsonEncode({
                    'access_token': 'jwt-forcado',
                    'refresh_token': 'ref-forcado',
                    'user': {'id': 'usr-recon-1', 'user_metadata': <String, dynamic>{}},
                  }),
                  200,
                );
              }
              chamadasGet++;
              if (chamadasGet == 1) return portaGet.future;
              return http.Response(
                jsonEncode([
                  {
                    'autor_id_publico': 'x8siJek3FiG3aB',
                    'autor_nome_publico': 'Escalador',
                    'idioma_preferido': 'pt-BR',
                  },
                ]),
                200,
              );
            }),
          ),
          obterUrlSupabase: () => 'https://yzkhiaoqtxvvcyyuwmqg.supabase.co',
          obterAnonKeySupabase: () => 'anon-key-1',
          obterCodigoIdiomaAtual: () => 'pt-BR',
        );

        final f1 = servico.garantirSessaoEPerfilSincronizados();
        final f2 = servico.garantirSessaoEPerfilSincronizados();
        final f3 = servico.garantirSessaoEPerfilSincronizados(
          forcarRenovacaoToken: true,
        );
        portaGet.complete(
          http.Response(
            jsonEncode([
              {
                'autor_id_publico': 'x8siJek3FiG3aB',
                'autor_nome_publico': 'Escalador',
                'idioma_preferido': 'pt-BR',
              },
            ]),
            200,
          ),
        );
        await Future.wait([f1, f2, f3]);

        expect(chamadasRefresh, equals(1));
        expect(chamadasGet, equals(2));
      });

      test('registra falha anterior no Sentry e prossegue com renovação forçada quando voo anterior falha com 500', () async {
        AppLogger.resetForTesting();
        addTearDown(AppLogger.resetForTesting);
        final errosSentry = <String>[];
        AppLogger.instance.aoRegistrarErroOuCrash =
            (erro, st, msg, {required fatal}) => errosSentry.add(msg);

        final portaGet = Completer<http.Response>();
        var chamadasGet = 0;
        await prepararSessaoReconciliacao();
        final servico = ServicoAutenticacaoLocal(
          repositorio: repositorio,
          clienteHttp: ClienteHttpAresta.paraTestes(
            ClienteHttpFake.comRequisicao((request) async {
              if (request.url.path.endsWith('/auth/v1/token')) {
                return http.Response(
                  jsonEncode({
                    'access_token': 'jwt-pos-500',
                    'refresh_token': 'ref-pos-500',
                    'user': {'id': 'usr-recon-1', 'user_metadata': <String, dynamic>{}},
                  }),
                  200,
                );
              }
              chamadasGet++;
              if (chamadasGet == 1) return portaGet.future;
              return http.Response(
                jsonEncode([
                  {
                    'autor_id_publico': 'x8siJek3FiG3aB',
                    'autor_nome_publico': 'Escalador',
                    'idioma_preferido': 'pt-BR',
                  },
                ]),
                200,
              );
            }),
          ),
          obterUrlSupabase: () => 'https://yzkhiaoqtxvvcyyuwmqg.supabase.co',
          obterAnonKeySupabase: () => 'anon-key-1',
          obterCodigoIdiomaAtual: () => 'pt-BR',
        );

        final f1 = servico.garantirSessaoEPerfilSincronizados();
        final fForcada = servico.garantirSessaoEPerfilSincronizados(
          forcarRenovacaoToken: true,
        );
        portaGet.complete(http.Response('{"message":"boom"}', 500));

        await expectLater(f1, throwsA(isA<ExcecaoAutenticacao>()));
        final resultado = await fForcada;
        expect(resultado.accessToken, equals('jwt-pos-500'));
        expect(errosSentry, isNotEmpty);
      });

      test('registra aviso sem Sentry extra quando voo anterior falha com 401 sem refresh antes de renovação forçada', () async {
        AppLogger.resetForTesting();
        addTearDown(AppLogger.resetForTesting);
        final errosSentry = <String>[];
        AppLogger.instance.aoRegistrarErroOuCrash =
            (erro, st, msg, {required fatal}) => errosSentry.add(msg);

        final portaGet = Completer<http.Response>();
        var chamadasGet = 0;
        await prepararSessaoReconciliacao(exclusaoAgendadaEm: null);
        await repositorio.salvarPerfil(
          repositorio.obterPerfil().copyWith(limparRefreshToken: true),
        );
        final servico = ServicoAutenticacaoLocal(
          repositorio: repositorio,
          clienteHttp: ClienteHttpAresta.paraTestes(
            ClienteHttpFake.comRequisicao((request) async {
              chamadasGet++;
              if (chamadasGet == 1) return portaGet.future;
              return http.Response(
                jsonEncode([
                  {
                    'autor_id_publico': 'x8siJek3FiG3aB',
                    'autor_nome_publico': 'Escalador',
                    'idioma_preferido': 'pt-BR',
                  },
                ]),
                200,
              );
            }),
          ),
          obterUrlSupabase: () => 'https://yzkhiaoqtxvvcyyuwmqg.supabase.co',
          obterAnonKeySupabase: () => 'anon-key-1',
          obterCodigoIdiomaAtual: () => 'pt-BR',
        );

        final f1 = servico.garantirSessaoEPerfilSincronizados();
        final fForcada = servico.garantirSessaoEPerfilSincronizados(
          forcarRenovacaoToken: true,
        );
        portaGet.complete(http.Response('{"message":"expired"}', 401));

        await expectLater(f1, throwsA(isA<ExcecaoAutenticacao>()));
        await fForcada;
        expect(errosSentry, isEmpty);
      });

      test('preserva exclusaoAgendadaEm local quando reconciliação falha offline', () async {
        final dataCarencia = DateTime.utc(2026, 12, 31, 4, 0);
        await prepararSessaoReconciliacao(exclusaoAgendadaEm: dataCarencia);
        final servico = ServicoAutenticacaoLocal(
          repositorio: repositorio,
          clienteHttp: ClienteHttpAresta.paraTestes(
            ClienteHttpFake.comRequisicao((request) async {
              if (request.url.path.endsWith('/auth/v1/token')) {
                return http.Response(
                  jsonEncode({
                    'access_token': 'jwt-novo',
                    'refresh_token': 'ref-novo',
                    'user': {'id': 'usr-recon-1', 'user_metadata': <String, dynamic>{}},
                  }),
                  200,
                );
              }
              throw const SocketException('Sem rede');
            }),
          ),
          obterUrlSupabase: () => 'https://yzkhiaoqtxvvcyyuwmqg.supabase.co',
          obterAnonKeySupabase: () => 'anon-key-1',
        );

        final offlineSemRefresh =
            await servico.garantirSessaoEPerfilSincronizados();
        expect(offlineSemRefresh.exclusaoAgendadaEm, equals(dataCarencia));

        final offlineComRefresh =
            await servico.garantirSessaoEPerfilSincronizados(
              forcarRenovacaoToken: true,
            );
        expect(offlineComRefresh.exclusaoAgendadaEm, equals(dataCarencia));
      });

      test('renovação forçada retornando GET [] com portão ativo marca conta purgada', () async {
        final dataCarencia = DateTime.utc(2026, 12, 31, 4, 0);
        await prepararSessaoReconciliacao(exclusaoAgendadaEm: dataCarencia);
        final servico = ServicoAutenticacaoLocal(
          repositorio: repositorio,
          clienteHttp: ClienteHttpAresta.paraTestes(
            ClienteHttpFake.comRequisicao((request) async {
              if (request.url.path.endsWith('/auth/v1/token')) {
                return http.Response(
                  jsonEncode({
                    'access_token': 'jwt-novo',
                    'refresh_token': 'ref-novo',
                    'user': {'id': 'usr-recon-1', 'user_metadata': <String, dynamic>{}},
                  }),
                  200,
                );
              }
              return http.Response('[]', 200);
            }),
          ),
          obterUrlSupabase: () => 'https://yzkhiaoqtxvvcyyuwmqg.supabase.co',
          obterAnonKeySupabase: () => 'anon-key-1',
        );

        final purgada = await servico.garantirSessaoEPerfilSincronizados(
          forcarRenovacaoToken: true,
        );
        expect(purgada.estaEmCarenciaExclusao, isTrue);
        expect(servico.contaJaExcluidaListenable.value, isTrue);
      });

      test('descarta resultado tardio de refresh (sucesso ou revogado) quando encerrarSessao ocorre em voo', () async {
        var portaRefresh = Completer<http.Response>();
        await prepararSessaoReconciliacao();
        final servico = ServicoAutenticacaoLocal(
          repositorio: repositorio,
          clienteHttp: ClienteHttpAresta.paraTestes(
            ClienteHttpFake.comRequisicao((request) async {
              if (request.url.path.endsWith('/auth/v1/token')) {
                return portaRefresh.future;
              }
              return http.Response('[]', 200);
            }),
          ),
          obterUrlSupabase: () => 'https://yzkhiaoqtxvvcyyuwmqg.supabase.co',
          obterAnonKeySupabase: () => 'anon-key-1',
        );

        final fOkTardio = servico.garantirSessaoEPerfilSincronizados(
          forcarRenovacaoToken: true,
        );
        await servico.encerrarSessao();
        portaRefresh.complete(
          http.Response(
            jsonEncode({
              'access_token': 'jwt-tardio',
              'refresh_token': 'ref-tardio',
              'user': {'id': 'usr-recon-1', 'user_metadata': <String, dynamic>{}},
            }),
            200,
          ),
        );
        await fOkTardio;
        expect(servico.estaAutenticado, isFalse);

        await prepararSessaoReconciliacao();
        portaRefresh = Completer<http.Response>();
        final fRevTardio = servico.garantirSessaoEPerfilSincronizados(
          forcarRenovacaoToken: true,
        );
        await Future<void>.delayed(Duration.zero);
        await servico.encerrarSessao();
        portaRefresh.complete(
          http.Response(
            jsonEncode({
              'code': 400,
              'error_code': 'refresh_token_not_found',
              'msg': 'Invalid Refresh Token',
            }),
            400,
          ),
        );
        await fRevTardio;
        expect(servico.estaAutenticado, isFalse);
      });
    });

    test('deduplica renovações concorrentes de refresh_token sem disparar sync recursivo da caderneta, revoga POST /auth/v1/logout, protege agendarExclusaoConta de token nulo e falha rápido em erro HTTP no upsert de public.perfis', () async {
      var chamadasRefresh = 0;
      var chamadasLogout = 0;
      var retornarTokenNuloNoRefresh = false;
      var falharUpsertPerfis = false;
      final autoresLimpados = <String>[];
      var interacoesLimpas = 0;

      final clienteFake = ClienteHttpAresta.paraTestes(
        ClienteHttpFake.comRequisicao((request) async {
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
          if (request.url.path.endsWith(
            '/rest/v1/rpc/agendar_exclusao_minha_conta',
          )) {
            return http.Response('{"message":"JWT expired"}', 401);
          }
          return http.Response('{}', 200);
        }),
      );

      final servico = ServicoAutenticacaoLocal(
        repositorio: repositorio,
        clienteHttp: clienteFake,
        obterUrlSupabase: () => 'https://yzkhiaoqtxvvcyyuwmqg.supabase.co',
        obterUrlMidiaPerfil: () => urlServidorPadraoMidiaPerfil,
        obterAnonKeySupabase: () => 'anon-key-1',
        aoLimparSessaoAutor: (autorId) async {
          autoresLimpados.add(autorId);
        },
        aoLimparInteracoesLocais: () async {
          interacoesLimpas++;
        },
      );

      expect(repositorio.obterPerfil().autorIdPublico, isEmpty);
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
      final autorIdAutenticado = repositorio.obterPerfil().autorIdPublico;
      expect(autorIdAutenticado.length, equals(14));

      // 2. Falha HTTP 500 no upsert de public.perfis falha rápido e preserva perfilRemotoConfirmado == false
      falharUpsertPerfis = true;
      await expectLater(
        () => servico.atualizarPerfilRemoto(
          novoNome: 'Escalador Sem Confirmacao',
        ),
        throwsA(isA<ExcecaoAutenticacao>()),
      );
      expect(repositorio.obterPerfil().perfilRemotoConfirmado, isFalse);

      // 3. agendarExclusaoConta com refresh retornando accessToken nulo lança ExcecaoAutenticacao limpa sem crash de null-check
      retornarTokenNuloNoRefresh = true;
      await expectLater(
        servico.agendarExclusaoConta,
        throwsA(isA<ExcecaoAutenticacao>()),
      );
      retornarTokenNuloNoRefresh = false;

      // Restaura token válido para testar logout remoto + limpeza do cofre e da fila/overlay
      await repositorio.salvarPerfil(
        repositorio.obterPerfil().copyWith(
          userId: 'usr-conc-1',
          accessToken: 'jwt-ativo-logout',
          refreshToken: 'rt-ativo-logout',
        ),
      );
      expect(cofreSessao.dadosPersistidos, isNotEmpty);

      await servico.encerrarSessao();
      await Future<void>.delayed(Duration.zero);
      expect(chamadasLogout, equals(1));
      expect(autoresLimpados, equals([autorIdAutenticado]));
      expect(interacoesLimpas, equals(1));
      expect(cofreSessao.dadosPersistidos, isEmpty);
      expect(servico.estaAutenticado, isFalse);
      expect(repositorio.obterPerfil().autorIdPublico, isEmpty);
    });
  });
}
