// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/openapi/generated/dart/perfil.dart';
import 'package:frontend/data/modelos/perfil_escalador.dart';
import 'package:frontend/services/autenticacao/cliente_supabase_autenticacao.dart';
import 'package:frontend/services/autenticacao/contrato_servico_autenticacao.dart';
import 'package:frontend/services/autenticacao/coordenador_exclusao_conta.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/http/cliente_http_aresta.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../fakes/cliente_http_fake.dart';

void main() {
  final dataUtc = DateTime.utc(2026, 12, 31, 4, 0);

  tearDown(AppLogger.resetForTesting);

  Future<RepositorioCadernetaLocal> criarRepo({
    bool autenticado = true,
    String? accessToken = 'jwt-1',
    String? refreshToken = 'ref-1',
    DateTime? exclusaoAgendadaEm,
  }) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repo = RepositorioCadernetaLocal(preferencias: prefs);
    await repo.inicializar();
    if (autenticado) {
      await repo.salvarPerfil(
        repo.obterPerfil().copyWith(
          userId: 'usr-coord-1',
          autorNomePublico: 'Escala Coord',
          accessToken: accessToken,
          limparAccessToken: accessToken == null,
          refreshToken: refreshToken,
          limparRefreshToken: refreshToken == null,
          perfilRemotoConfirmado: true,
          exclusaoAgendadaEm: exclusaoAgendadaEm,
          limparExclusaoAgendadaEm: exclusaoAgendadaEm == null,
        ),
      );
    }
    return repo;
  }

  CoordenadorExclusaoConta criarCoordenador({
    required RepositorioCadernetaLocal repo,
    required Future<http.Response> Function(http.Request req) manipuladorHttp,
    Future<void> Function()? limpadorInteracoes,
    bool configurarLimpador = true,
    Future<PerfilEscalador> Function({bool forcarRenovacaoToken})?
    garantirSessao,
    void Function(bool)? definirContaJaExcluida,
    int Function()? obterGeracao,
    void Function()? avancarGeracao,
  }) {
    final clienteHttp = ClienteHttpAresta.paraTestes(ClienteHttpFake.comRequisicao(manipuladorHttp));
    return CoordenadorExclusaoConta(
      repositorio: repo,
      clienteSupabase: ClienteSupabaseAutenticacao(
        clienteHttp: clienteHttp,
        obterUrlSupabase: () => 'https://supa.teste.local',
      ),
      exigirAnonKey: () => 'anon-key',
      obterAnonKeyOpcional: () => 'anon-key',
      garantirSessaoSincronizada:
          garantirSessao ??
          ({bool forcarRenovacaoToken = false}) async {
            final atualizado = repo.obterPerfil().copyWith(
              accessToken: 'jwt-renovado',
            );
            await repo.salvarPerfil(atualizado);
            return atualizado;
          },
      obterGeracaoSessao: obterGeracao ?? () => 0,
      avancarGeracaoSessao: avancarGeracao ?? () {},
      definirContaJaExcluida: definirContaJaExcluida ?? (_) {},
      obterLimpadorInteracoesLocais: () =>
          configurarLimpador ? (limpadorInteracoes ?? () async {}) : null,
      obterCodigoIdiomaAtual: () => 'pt-BR',
    );
  }

  group('agendarExclusaoConta', () {
    test('falha rápido quando não há conta autenticada', () async {
      final repo = await criarRepo(autenticado: false);
      final coord = criarCoordenador(
        repo: repo,
        manipuladorHttp: (_) async => http.Response('{}', 200),
      );

      await expectLater(
        coord.agendarExclusaoConta(),
        throwsA(
          isA<ExcecaoAutenticacao>()
              .having((e) => e.ehErroUsuario, 'ehErroUsuario', isTrue),
        ),
      );
    });

    test(
      'falha rápido com StateError e reporta ao Sentry quando limpador de interações não está configurado',
      () async {
        final errosSentry = <String>[];
        AppLogger.instance.aoRegistrarErroOuCrash =
            (erro, st, msg, {required fatal}) => errosSentry.add(msg);
        var chamouServidor = false;
        final repo = await criarRepo();
        final coord = criarCoordenador(
          repo: repo,
          configurarLimpador: false,
          manipuladorHttp: (_) async {
            chamouServidor = true;
            return http.Response('{}', 200);
          },
        );

        await expectLater(
          coord.agendarExclusaoConta(),
          throwsA(isA<StateError>()),
        );
        expect(chamouServidor, isFalse);
        expect(errosSentry, hasLength(1));
      },
    );

    test(
      'executa RPC, dispara logout global, limpa dados locais da conta e avança geração',
      () async {
        var escopoLogout = '';
        var interacoesLimpas = 0;
        var geracoes = 0;
        final repo = await criarRepo();
        final coord = criarCoordenador(
          repo: repo,
          limpadorInteracoes: () async => interacoesLimpas++,
          avancarGeracao: () => geracoes++,
          manipuladorHttp: (req) async {
            if (req.url.path == rotaAgendarExclusaoMinhaConta) {
              return http.Response(
                jsonEncode({'exclusao_agendada_em': dataUtc.toIso8601String()}),
                200,
              );
            }
            if (req.url.path == rotaEncerrarSessaoAuth) {
              escopoLogout = req.url.queryParameters['scope'] ?? '';
              return http.Response('', 204);
            }
            return http.Response('{}', 200);
          },
        );

        final agendada = await coord.agendarExclusaoConta();
        expect(agendada, dataUtc);
        expect(escopoLogout, 'global');
        expect(interacoesLimpas, 1);
        expect(geracoes, 1);
        expect(repo.obterPerfil().estaAutenticado, isFalse);
      },
    );

    test(
      'reporta erros técnicos HTTP (500, PGRST202, 403) ao Sentry mantendo sessão ativa',
      () async {
        for (final caso in const [
          (status: 500, body: '{"message":"Internal error"}'),
          (status: 404, body: '{"code":"PGRST202","message":"Not found"}'),
          (status: 403, body: '{"message":"Forbidden"}'),
        ]) {
          final errosSentry = <String>[];
          var tentativasHttp = 0;
          var renovacoesSessao = 0;
          AppLogger.instance.aoRegistrarErroOuCrash =
              (erro, st, msg, {required fatal}) => errosSentry.add(msg);
          final repo = await criarRepo();
          final coord = criarCoordenador(
            repo: repo,
            garantirSessao: ({bool forcarRenovacaoToken = false}) async {
              renovacoesSessao++;
              return repo.obterPerfil();
            },
            manipuladorHttp: (_) async {
              tentativasHttp++;
              return http.Response(caso.body, caso.status);
            },
          );

          await expectLater(
            coord.agendarExclusaoConta(),
            throwsA(
              isA<ExcecaoAutenticacao>()
                  .having((e) => e.codigoStatusHttp, 'status', caso.status)
                  .having((e) => e.ehErroUsuario, 'ehErroUsuario', isFalse),
            ),
          );
          expect(tentativasHttp, 1);
          expect(renovacoesSessao, 0);
          expect(errosSentry, hasLength(1));
          expect(repo.obterPerfil().estaAutenticado, isTrue);
        }
      },
    );

    test(
      'reclassifica falha técnica após retry de 401 reportando ao Sentry',
      () async {
        final errosSentry = <String>[];
        AppLogger.instance.aoRegistrarErroOuCrash =
            (erro, st, msg, {required fatal}) => errosSentry.add(msg);
        var tentativas = 0;
        final repo = await criarRepo();
        final coord = criarCoordenador(
          repo: repo,
          manipuladorHttp: (req) async {
            if (req.url.path == rotaAgendarExclusaoMinhaConta) {
              tentativas++;
              if (tentativas == 1) return http.Response('{"msg":"expired"}', 401);
              return http.Response('{"message":"db failure"}', 500);
            }
            return http.Response('{}', 200);
          },
        );

        await expectLater(
          coord.agendarExclusaoConta(),
          throwsA(
            isA<ExcecaoAutenticacao>()
                .having((e) => e.codigoStatusHttp, 'status', 500),
          ),
        );
        expect(tentativas, 2);
        expect(errosSentry, hasLength(1));
      },
    );

    test(
      'executa verificação somente-leitura após timeout pós-retry de 401 e conclui quando confirmado',
      () async {
        var tentativas = 0;
        final repo = await criarRepo();
        final coord = criarCoordenador(
          repo: repo,
          manipuladorHttp: (req) async {
            if (req.url.path == rotaAgendarExclusaoMinhaConta) {
              tentativas++;
              if (tentativas == 1) return http.Response('{"msg":"expired"}', 401);
              throw const SocketException('Timeout após commit');
            }
            if (req.url.path == rotaConsultarPerfis) {
              return http.Response(
                jsonEncode([
                  {
                    'autor_id_publico': repo.obterPerfil().autorIdPublico,
                    'autor_nome_publico': 'Escala Coord',
                    'exclusao_agendada_em': dataUtc.toIso8601String(),
                  },
                ]),
                200,
              );
            }
            return http.Response('', 204);
          },
        );

        final confirmada = await coord.agendarExclusaoConta();
        expect(tentativas, 2);
        expect(confirmada, dataUtc);
        expect(repo.obterPerfil().estaAutenticado, isFalse);
      },
    );

    test(
      'registra falha de GET somente-leitura (401) no Sentry e propaga erro de payload malformado',
      () async {
        final errosSentry = <String>[];
        AppLogger.instance.aoRegistrarErroOuCrash =
            (erro, st, msg, {required fatal}) => errosSentry.add(msg);
        final repo = await criarRepo();
        final coord = criarCoordenador(
          repo: repo,
          manipuladorHttp: (req) async {
            if (req.url.path == rotaAgendarExclusaoMinhaConta) {
              return http.Response('{"exclusao_agendada_em":"invalido"}', 200);
            }
            if (req.url.path == rotaConsultarPerfis) {
              return http.Response('{"msg":"expired"}', 401);
            }
            return http.Response('{}', 200);
          },
        );

        await expectLater(
          coord.agendarExclusaoConta(),
          throwsA(
            isA<ExcecaoAutenticacao>()
                .having((e) => e.payloadMalformado, 'payloadMalformado', isTrue),
          ),
        );
        expect(errosSentry.length, greaterThanOrEqualTo(2));
      },
    );

    test(
      'registra erro inesperado não-rede no Sentry ao agendar exclusão',
      () async {
        final errosSentry = <String>[];
        AppLogger.instance.aoRegistrarErroOuCrash =
            (erro, st, msg, {required fatal}) => errosSentry.add(msg);
        final repo = await criarRepo();
        final coord = criarCoordenador(
          repo: repo,
          manipuladorHttp: (_) async => throw StateError('Erro inesperado'),
        );

        await expectLater(
          coord.agendarExclusaoConta(),
          throwsA(isA<StateError>()),
        );
        expect(errosSentry, hasLength(1));
      },
    );
  });

  group('cancelarExclusaoConta', () {
    test('lança 401 quando não há conta autenticada', () async {
      final repo = await criarRepo(autenticado: false);
      final coord = criarCoordenador(
        repo: repo,
        manipuladorHttp: (_) async => http.Response('', 204),
      );

      await expectLater(
        coord.cancelarExclusaoConta(),
        throwsA(
          isA<ExcecaoAutenticacao>()
              .having((e) => e.codigoStatusHttp, 'status', 401),
        ),
      );
    });

    test(
      'marca conta já excluída sem acionar Sentry ao receber PT404 após retry de 401',
      () async {
        final errosSentry = <String>[];
        AppLogger.instance.aoRegistrarErroOuCrash =
            (erro, st, msg, {required fatal}) => errosSentry.add(msg);
        var contaJaExcluida = false;
        var tentativas = 0;
        final repo = await criarRepo(exclusaoAgendadaEm: dataUtc);
        final coord = criarCoordenador(
          repo: repo,
          definirContaJaExcluida: (v) => contaJaExcluida = v,
          manipuladorHttp: (req) async {
            if (req.url.path == rotaCancelarExclusaoMinhaConta) {
              tentativas++;
              if (tentativas == 1) return http.Response('{"msg":"expired"}', 401);
              return http.Response(
                jsonEncode({'code': 'PT404', 'message': 'Já excluída'}),
                404,
              );
            }
            return http.Response('{}', 200);
          },
        );

        await expectLater(
          coord.cancelarExclusaoConta(),
          throwsA(
            isA<ExcecaoAutenticacao>()
                .having((e) => e.codigoErroServidor, 'code', 'PT404'),
          ),
        );
        expect(tentativas, 2);
        expect(contaJaExcluida, isTrue);
        expect(errosSentry, isEmpty);
      },
    );

    test(
      'reporta erro técnico (500) ao Sentry mesmo quando ocorre após retry de 401',
      () async {
        final errosSentry = <String>[];
        AppLogger.instance.aoRegistrarErroOuCrash =
            (erro, st, msg, {required fatal}) => errosSentry.add(msg);
        var tentativas = 0;
        final repo = await criarRepo(exclusaoAgendadaEm: dataUtc);
        final coord = criarCoordenador(
          repo: repo,
          manipuladorHttp: (_) async {
            tentativas++;
            if (tentativas == 1) return http.Response('{"msg":"expired"}', 401);
            return http.Response('{"message":"server crash"}', 500);
          },
        );

        await expectLater(
          coord.cancelarExclusaoConta(),
          throwsA(
            isA<ExcecaoAutenticacao>()
                .having((e) => e.codigoStatusHttp, 'status', 500),
          ),
        );
        expect(tentativas, 2);
        expect(errosSentry, hasLength(1));
      },
    );

    test(
      'trata falha offline como erro de usuário sem acionar Sentry',
      () async {
        final errosSentry = <String>[];
        AppLogger.instance.aoRegistrarErroOuCrash =
            (erro, st, msg, {required fatal}) => errosSentry.add(msg);
        final repo = await criarRepo(exclusaoAgendadaEm: dataUtc);
        final coord = criarCoordenador(
          repo: repo,
          manipuladorHttp: (_) async => throw const SocketException('Sem rede'),
        );

        await expectLater(
          coord.cancelarExclusaoConta(),
          throwsA(
            isA<ExcecaoAutenticacao>()
                .having((e) => e.ehErroUsuario, 'ehErroUsuario', isTrue),
          ),
        );
        expect(errosSentry, isEmpty);
      },
    );

    test(
      'reporta erro inesperado não-rede ao Sentry e lança erro técnico amigável',
      () async {
        final errosSentry = <String>[];
        AppLogger.instance.aoRegistrarErroOuCrash =
            (erro, st, msg, {required fatal}) => errosSentry.add(msg);
        final repo = await criarRepo(exclusaoAgendadaEm: dataUtc);
        final coord = criarCoordenador(
          repo: repo,
          manipuladorHttp: (_) async => throw StateError('Bug inesperado'),
        );

        await expectLater(
          coord.cancelarExclusaoConta(),
          throwsA(
            isA<ExcecaoAutenticacao>()
                .having((e) => e.ehErroUsuario, 'ehErroUsuario', isFalse),
          ),
        );
        expect(errosSentry, hasLength(1));
      },
    );

    test(
      'renova token ausente, cancela com sucesso em 204 e sincroniza idioma preferido',
      () async {
        String? idiomaEnviado;
        final repo = await criarRepo(
          accessToken: null,
          exclusaoAgendadaEm: dataUtc,
        );
        final coord = criarCoordenador(
          repo: repo,
          manipuladorHttp: (req) async {
            if (req.url.path == rotaCancelarExclusaoMinhaConta) {
              return http.Response('', 204);
            }
            if (req.url.path == rotaConsultarPerfis && req.method == 'GET') {
              return http.Response(
                jsonEncode([
                  {
                    'autor_id_publico': repo.obterPerfil().autorIdPublico,
                    'autor_nome_publico': 'Escala Coord',
                    'idioma_preferido': 'en',
                  },
                ]),
                200,
              );
            }
            if (req.url.path == rotaUpsertPerfil && req.method == 'POST') {
              final body = jsonDecode(req.body) as Map<String, dynamic>;
              idiomaEnviado = body['idioma_preferido'] as String?;
              return http.Response('[]', 200);
            }
            return http.Response('[]', 200);
          },
        );

        await coord.cancelarExclusaoConta();
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(repo.obterPerfil().estaEmCarenciaExclusao, isFalse);
        expect(idiomaEnviado, 'pt-BR');
      },
    );

    test(
      'lança sessaoRevogada quando renovação de token encontra sessão revogada',
      () async {
        final repo = await criarRepo(
          accessToken: null,
          exclusaoAgendadaEm: dataUtc,
        );
        final coord = criarCoordenador(
          repo: repo,
          garantirSessao: ({bool forcarRenovacaoToken = false}) async {
            await repo.salvarPerfil(
              repo.obterPerfil().copyWith(limparUserId: true),
            );
            return repo.obterPerfil();
          },
          manipuladorHttp: (_) async => http.Response('', 204),
        );

        await expectLater(
          coord.cancelarExclusaoConta(),
          throwsA(
            isA<ExcecaoAutenticacao>()
                .having((e) => e.sessaoRevogada, 'sessaoRevogada', isTrue),
          ),
        );
      },
    );
  });

  group('encerrarSessaoRemotaBestEffort e sincronizacao de idioma', () {
    test('registra aviso sem Sentry em logout 401 e offline', () async {
      final errosSentry = <String>[];
      AppLogger.instance.aoRegistrarErroOuCrash =
          (erro, st, msg, {required fatal}) => errosSentry.add(msg);
      final repo = await criarRepo();

      final coord401 = criarCoordenador(
        repo: repo,
        manipuladorHttp: (_) async => http.Response('{}', 401),
      );
      await coord401.encerrarSessaoRemotaBestEffort(
        accessToken: 'jwt',
        escopo: 'local',
      );

      final coordOffline = criarCoordenador(
        repo: repo,
        manipuladorHttp: (_) async => throw const SocketException('Offline'),
      );
      await coordOffline.encerrarSessaoRemotaBestEffort(
        accessToken: 'jwt',
        escopo: 'global',
      );

      expect(errosSentry, isEmpty);
    });

    test('registra erro no Sentry em logout 500 e erro inesperado', () async {
      final errosSentry = <String>[];
      AppLogger.instance.aoRegistrarErroOuCrash =
          (erro, st, msg, {required fatal}) => errosSentry.add(msg);
      final repo = await criarRepo();

      final coord500 = criarCoordenador(
        repo: repo,
        manipuladorHttp: (_) async => http.Response('{}', 500),
      );
      await coord500.encerrarSessaoRemotaBestEffort(
        accessToken: 'jwt',
        escopo: 'global',
      );

      final coordErro = criarCoordenador(
        repo: repo,
        manipuladorHttp: (_) async => throw StateError('Falha inesperada'),
      );
      await coordErro.encerrarSessaoRemotaBestEffort(
        accessToken: 'jwt',
        escopo: 'local',
      );

      expect(errosSentry, hasLength(2));
    });

    test(
      'registra 401 em sincronizarIdiomaPreferido no Sentry em vez de engolir silenciosamente',
      () async {
        final errosSentry = <String>[];
        AppLogger.instance.aoRegistrarErroOuCrash =
            (erro, st, msg, {required fatal}) => errosSentry.add(msg);
        final repo = await criarRepo();
        final coord = criarCoordenador(
          repo: repo,
          manipuladorHttp: (req) async {
            if (req.url.path == rotaConsultarPerfis) {
              return http.Response('{"message":"JWT expired"}', 401);
            }
            return http.Response('[]', 200);
          },
        );

        await coord.sincronizarIdiomaPreferido('en-US');
        expect(errosSentry, hasLength(1));
      },
    );

    test(
      'registra apenas aviso sem Sentry quando sincronizarIdiomaPreferido falha offline',
      () async {
        final errosSentry = <String>[];
        AppLogger.instance.aoRegistrarErroOuCrash =
            (erro, st, msg, {required fatal}) => errosSentry.add(msg);
        final repo = await criarRepo();
        final coord = criarCoordenador(
          repo: repo,
          manipuladorHttp: (_) async => throw const SocketException('Offline'),
        );

        await coord.sincronizarIdiomaPreferido('en-US');
        expect(errosSentry, isEmpty);
      },
    );

    test(
      'registra falha de upsert em sincronizarIdiomaSeDivergente no Sentry',
      () async {
        final errosSentry = <String>[];
        AppLogger.instance.aoRegistrarErroOuCrash =
            (erro, st, msg, {required fatal}) => errosSentry.add(msg);
        final repo = await criarRepo();
        final coord = criarCoordenador(
          repo: repo,
          manipuladorHttp: (_) async => http.Response('{"error":"db"}', 500),
        );

        await coord.sincronizarIdiomaSeDivergente(
          anonKey: 'anon-key',
          accessToken: 'jwt',
          userId: 'usr-1',
          autorIdPublico: repo.obterPerfil().autorIdPublico,
          nomePublico: 'Escala Coord',
          fotoUrl: null,
          clubeAssociacao: null,
          idiomaServidor: 'pt',
          idiomaDesejado: 'fr',
        );
        expect(errosSentry, isNotEmpty);
      },
    );

    test(
      'ignora HTTP 204 tardio de cancelarExclusaoConta da Conta A após troca para Conta B em carência',
      () async {
        var geracao = 1;
        var contaJaExcluida = false;
        final portaCancelar = Completer<http.Response>();
        final repo = await criarRepo(exclusaoAgendadaEm: dataUtc);
        final coord = criarCoordenador(
          repo: repo,
          obterGeracao: () => geracao,
          avancarGeracao: () => geracao++,
          definirContaJaExcluida: (v) => contaJaExcluida = v,
          manipuladorHttp: (req) async {
            if (req.url.path == rotaCancelarExclusaoMinhaConta) {
              return portaCancelar.future;
            }
            return http.Response('[]', 200);
          },
        );

        final futCancelarA = coord.cancelarExclusaoConta();
        await Future<void>.delayed(Duration.zero);

        // Simula Sair da Conta A e login na Conta B também em carência
        geracao++;
        final dataContaB = DateTime.utc(2027, 1, 2, 5, 0);
        await repo.salvarPerfil(
          repo.obterPerfil().copyWith(
            userId: 'usr-conta-b',
            accessToken: 'jwt-b',
            exclusaoAgendadaEm: dataContaB,
          ),
        );

        portaCancelar.complete(http.Response('', 204));
        await futCancelarA;

        expect(repo.obterPerfil().userId, 'usr-conta-b');
        expect(repo.obterPerfil().estaEmCarenciaExclusao, isTrue);
        expect(repo.obterPerfil().exclusaoAgendadaEm, dataContaB);
        expect(contaJaExcluida, isFalse);
      },
    );

    test(
      'ignora PT404 tardio de cancelarExclusaoConta da Conta A após troca para Conta B em carência',
      () async {
        var geracao = 1;
        var contaJaExcluida = false;
        final portaCancelar = Completer<http.Response>();
        final repo = await criarRepo(exclusaoAgendadaEm: dataUtc);
        final coord = criarCoordenador(
          repo: repo,
          obterGeracao: () => geracao,
          avancarGeracao: () => geracao++,
          definirContaJaExcluida: (v) => contaJaExcluida = v,
          manipuladorHttp: (_) => portaCancelar.future,
        );

        final futCancelarA = coord.cancelarExclusaoConta();
        await Future<void>.delayed(Duration.zero);

        geracao++;
        await repo.salvarPerfil(
          repo.obterPerfil().copyWith(
            userId: 'usr-conta-b',
            accessToken: 'jwt-b',
            exclusaoAgendadaEm: dataUtc,
          ),
        );

        portaCancelar.complete(
          http.Response(
            jsonEncode({'code': 'PT404', 'message': 'Conta A purgada'}),
            404,
          ),
        );
        await expectLater(futCancelarA, throwsA(isA<ExcecaoAutenticacao>()));

        expect(contaJaExcluida, isFalse);
        expect(repo.obterPerfil().userId, 'usr-conta-b');
      },
    );

    test(
      'preserva dados da nova sessão se agendarExclusaoConta da sessão anterior concluir tardiamente',
      () async {
        var geracao = 1;
        var interacoesLimpas = 0;
        final portaAgendar = Completer<http.Response>();
        final repo = await criarRepo();
        final coord = criarCoordenador(
          repo: repo,
          obterGeracao: () => geracao,
          avancarGeracao: () => geracao++,
          limpadorInteracoes: () async => interacoesLimpas++,
          manipuladorHttp: (req) async {
            if (req.url.path == rotaAgendarExclusaoMinhaConta) {
              return portaAgendar.future;
            }
            return http.Response('', 204);
          },
        );

        final futAgendarA = coord.agendarExclusaoConta();
        await Future<void>.delayed(Duration.zero);

        geracao++;
        await repo.salvarPerfil(
          repo.obterPerfil().copyWith(
            userId: 'usr-conta-b',
            accessToken: 'jwt-b',
          ),
        );

        portaAgendar.complete(
          http.Response(
            jsonEncode({'exclusao_agendada_em': dataUtc.toIso8601String()}),
            200,
          ),
        );
        final data = await futAgendarA;

        expect(data, dataUtc);
        expect(interacoesLimpas, 0);
        expect(repo.obterPerfil().userId, 'usr-conta-b');
        expect(repo.obterPerfil().estaAutenticado, isTrue);
      },
    );
  });
}
