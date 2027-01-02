// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:io';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/cadena.dart';
import 'package:frontend/data/modelos/tipo_ascensao.dart';
import 'package:frontend/data/modelos/tipo_escalada.dart';
import 'package:frontend/services/autenticacao/servico_autenticacao.dart';
import 'package:frontend/services/caderneta/cliente_cadenas_supabase.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../fakes/fabrica_servicos_reais_teste.dart';
import '../../fakes/cliente_cadenas_supabase_fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late RepositorioCadernetaLocal repositorio;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    repositorio = RepositorioCadernetaLocal(preferencias: prefs);
    await repositorio.inicializar();
  });

  group('RepositorioCadernetaLocal', () {
    test('inicializa com perfil padrão deslogado sem UID e caderneta vazia', () {
      expect(repositorio.cadenasNotifier.value, isEmpty);
      final perfil = repositorio.obterPerfil();
      expect(perfil.autorIdPublico, isEmpty);
      expect(perfil.autorNomePublico, '');
      expect(repositorio.perfilNotifier.value, equals(perfil));
    });

    test(
      'salva uma nova cadena, persiste e notifica o cadenasNotifier',
      () async {
        final cadena = Cadena.criar(
          escaladaUid: 'via-1234567890',
          dataAscensao: DateTime(2026, 9, 15),
          tipoAscensao: TipoAscensao.flash,
          tipoEscalada: TipoEscalada.guiado,
          notasPrivadas: 'Costurou leve',
        );

        bool notificado = false;
        repositorio.cadenasNotifier.addListener(() {
          notificado = true;
        });

        await repositorio.salvarCadena(cadena);

        expect(notificado, isTrue);
        expect(repositorio.cadenasNotifier.value.length, 1);
        expect(repositorio.cadenasNotifier.value.first, equals(cadena));

        // Testa persistência recarregando novo repositório com o mesmo prefs
        final prefs = await SharedPreferences.getInstance();
        final novoRepositorio = RepositorioCadernetaLocal(preferencias: prefs);
        await novoRepositorio.inicializar();
        expect(novoRepositorio.cadenasNotifier.value.length, 1);
        expect(novoRepositorio.cadenasNotifier.value.first.id, cadena.id);
      },
    );

    test(
      'atualiza uma cadena existente quando o mesmo id é salvo novamente',
      () async {
        final cadenaOriginal = Cadena.criar(
          escaladaUid: 'via-1234567890',
          dataAscensao: DateTime(2026, 9, 15),
          tipoAscensao: TipoAscensao.tentativa,
        );

        await repositorio.salvarCadena(cadenaOriginal);
        expect(
          repositorio.cadenasNotifier.value.first.tipoAscensao,
          TipoAscensao.tentativa,
        );

        final cadenaAtualizada = cadenaOriginal.copyWith(
          tipoAscensao: TipoAscensao.trabalhado,
          notasPrivadas: 'Encadenada na segunda tentativa',
        );

        await repositorio.salvarCadena(cadenaAtualizada);
        expect(repositorio.cadenasNotifier.value.length, 1);
        expect(
          repositorio.cadenasNotifier.value.first.tipoAscensao,
          TipoAscensao.trabalhado,
        );
        expect(
          repositorio.cadenasNotifier.value.first.notasPrivadas,
          'Encadenada na segunda tentativa',
        );
      },
    );

    test('exclui uma cadena pelo id e atualiza o estado reativo', () async {
      final c1 = Cadena.criar(
        escaladaUid: 'via-1',
        dataAscensao: DateTime(2026, 9, 1),
      );
      final c2 = Cadena.criar(
        escaladaUid: 'via-2',
        dataAscensao: DateTime(2026, 9, 2),
      );

      await repositorio.salvarCadena(c1);
      await repositorio.salvarCadena(c2);
      expect(repositorio.cadenasNotifier.value.length, 2);

      await repositorio.excluirCadena(c1.id);
      expect(repositorio.cadenasNotifier.value.length, 1);
      expect(repositorio.cadenasNotifier.value.first.id, c2.id);
    });

    test(
      'obterCadenasPorEscalada retorna ascensões ordenadas por data descrescente',
      () async {
        final c1 = Cadena.criar(
          escaladaUid: 'via-alvo',
          dataAscensao: DateTime(2026, 8, 10),
          tipoAscensao: TipoAscensao.tentativa,
        );
        final c2 = Cadena.criar(
          escaladaUid: 'via-alvo',
          dataAscensao: DateTime(2026, 9, 20),
          tipoAscensao: TipoAscensao.trabalhado,
        );
        final cOutra = Cadena.criar(
          escaladaUid: 'outra-via',
          dataAscensao: DateTime(2026, 9, 25),
        );

        await repositorio.salvarCadena(c1);
        await repositorio.salvarCadena(c2);
        await repositorio.salvarCadena(cOutra);

        final resultados = repositorio.obterCadenasPorEscalada('via-alvo');
        expect(resultados.length, 2);
        // c2 (20/09) deve vir antes de c1 (10/08)
        expect(resultados.first.id, c2.id);
        expect(resultados.last.id, c1.id);
      },
    );

    test(
      'obterMelhorAscensao prioriza estilo esportivo e data recente',
      () async {
        expect(repositorio.obterMelhorAscensao('inexistente'), isNull);

        final tentativa = Cadena.criar(
          escaladaUid: 'via-destaque',
          dataAscensao: DateTime(2026, 9, 10),
          tipoAscensao: TipoAscensao.tentativa,
        );
        final trabalhado = Cadena.criar(
          escaladaUid: 'via-destaque',
          dataAscensao: DateTime(2026, 9, 12),
          tipoAscensao: TipoAscensao.trabalhado,
        );
        final flash = Cadena.criar(
          escaladaUid: 'via-destaque',
          dataAscensao: DateTime(2026, 9, 5),
          tipoAscensao: TipoAscensao.flash,
        );

        await repositorio.salvarCadena(tentativa);
        expect(
          repositorio.obterMelhorAscensao('via-destaque')?.tipoAscensao,
          TipoAscensao.tentativa,
        );

        await repositorio.salvarCadena(trabalhado);
        expect(
          repositorio.obterMelhorAscensao('via-destaque')?.tipoAscensao,
          TipoAscensao.trabalhado,
        );

        await repositorio.salvarCadena(flash);
        // Mesmo com data anterior, Flash tem maior prioridade visual
        expect(
          repositorio.obterMelhorAscensao('via-destaque')?.tipoAscensao,
          TipoAscensao.flash,
        );

        // Em caso de empate de prioridade esportiva, escolhe a data mais recente
        final flashMaisRecente = Cadena.criar(
          escaladaUid: 'via-destaque',
          dataAscensao: DateTime(2026, 9, 25),
          tipoAscensao: TipoAscensao.flash,
        );
        await repositorio.salvarCadena(flashMaisRecente);
        expect(
          repositorio.obterMelhorAscensao('via-destaque')?.id,
          flashMaisRecente.id,
        );
      },
    );

    test('salvarPerfil persiste e notifica perfilNotifier', () async {
      final perfilOriginal = repositorio.obterPerfil();
      final novoPerfil = perfilOriginal.copyWith(
        autorNomePublico: 'Mestre da Fenda',
      );

      bool perfilNotificado = false;
      repositorio.perfilNotifier.addListener(() {
        perfilNotificado = true;
      });

      await repositorio.salvarPerfil(novoPerfil);

      expect(perfilNotificado, isTrue);
      expect(repositorio.obterPerfil().autorNomePublico, 'Mestre da Fenda');
      expect(
        repositorio.perfilNotifier.value.autorNomePublico,
        'Mestre da Fenda',
      );
    });

    test(
      'calcularEstatisticas compila os dados cadastrados no repositório',
      () async {
        await repositorio.salvarCadena(
          Cadena.criar(
            escaladaUid: 'via-1',
            dataAscensao: DateTime(2026, 9, 1),
            tipoAscensao: TipoAscensao.aVista,
          ),
        );

        final stats = repositorio.calcularEstatisticas(
          obterGrauDaVia: (_) => '7a',
        );

        expect(stats.totalCadenas, 1);
        expect(stats.maiorGrauVia, '7a');
      },
    );

    test(
      'recupera graciosamente caso json de perfil ou cadenas esteja corrompido',
      () async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('aresta_perfil_escalador_v1', '{invalido json');
        await prefs.setString('aresta_cadenas_v1', 'not a json list');

        final repoCorrompido = RepositorioCadernetaLocal(preferencias: prefs);
        await repoCorrompido.inicializar();

        expect(
          repoCorrompido.obterPerfil().autorNomePublico,
          '',
        );
        expect(repoCorrompido.cadenasNotifier.value, isEmpty);
      },
    );

    test('instancia singleton é acessível e configurável para testes', () {
      final padrao = RepositorioCadernetaLocal.instancia;
      expect(padrao, isNotNull);

      RepositorioCadernetaLocal.instancia = repositorio;
      expect(RepositorioCadernetaLocal.instancia, equals(repositorio));

      // Restaura para não vazar estado entre outros testes
      RepositorioCadernetaLocal.instancia = null;
    });

    test('sincroniza cadenas locais pré-login, fila offline (upsert/delete), renovação 401 e limpeza de conta excluída', () async {
      final prefs = await SharedPreferences.getInstance();
      final clienteFake = ClienteCadenasFake();

      // Nuvem já possui 1 cadena salva anteriormente em outro aparelho
      final cadenaOutroAparelho = Cadena(
        id: '11111111-1111-4111-8111-111111111111',
        userId: 'uuid-atleta-1',
        escaladaUid: 'm8Kq2L1x9Y7zWq',
        dataAscensao: DateTime(2026, 8, 1),
        tipoAscensao: TipoAscensao.aVista,
      );
      clienteFake.semearCadenas('uuid-atleta-1', [cadenaOutroAparelho]);

      var renovacoes401 = 0;
      late RepositorioCadernetaLocal repoSinc;
      repoSinc = RepositorioCadernetaLocal(
        preferencias: prefs,
        clienteCadenas: clienteFake,
        aoReconciliarSessao: ({required bool forcarRenovacaoToken}) async {
          renovacoes401++;
          final novo = repoSinc.obterPerfil().copyWith(
            accessToken: 'jwt-renovado-$renovacoes401',
          );
          await repoSinc.salvarPerfil(novo);
          return novo;
        },
      );
      await repoSinc.inicializar();

      // 1. Escalador usa o app offline sem conta e registra 1 cadena com NanoID válido
      final cadenaPreLogin = Cadena.criar(
        escaladaUid: 'x8siJek3FiG3aB',
        dataAscensao: DateTime(2026, 9, 10),
        tipoAscensao: TipoAscensao.flash,
        notasPrivadas: 'Anotada antes de criar conta',
      );
      await repoSinc.salvarCadena(cadenaPreLogin);
      expect(clienteFake.cadenasDaConta('uuid-atleta-1'), hasLength(1));

      // 2. Faz login -> sincronizarComNuvem envia a cadena pré-login e baixa a do outro aparelho
      await repoSinc.salvarPerfil(
        repoSinc.obterPerfil().copyWith(
          userId: 'uuid-atleta-1',
          accessToken: 'jwt-inicial',
          refreshToken: 'refresh-inicial',
        ),
      );
      await repoSinc.sincronizarComNuvem();
      expect(repoSinc.cadenasNotifier.value, hasLength(2));
      expect(clienteFake.cadenasDaConta('uuid-atleta-1'), hasLength(2));

      // 3. Sem sinal na rocha: cria nova cadena e exclui a antiga -> retidas na fila offline em disco
      clienteFake.erroSimulado = const SocketException('Sem sinal na falésia');
      final cadenaOffline = Cadena.criar(
        escaladaUid: 'p9Rt3M2y0Z8aXr',
        dataAscensao: DateTime(2026, 10, 12),
        tipoAscensao: TipoAscensao.trabalhado,
      );
      await repoSinc.salvarCadena(cadenaOffline);
      await repoSinc.excluirCadena(cadenaOutroAparelho.id);
      expect(repoSinc.cadenasNotifier.value.map((c) => c.id), equals([cadenaOffline.id, cadenaPreLogin.id]));
      // Na nuvem ainda não refletiu porque estava offline
      expect(
        clienteFake.cadenasDaConta('uuid-atleta-1').map((c) => c.id),
        contains(cadenaOutroAparelho.id),
      );

      // 4. Falha na retentativa após 401 preserva fila em disco; depois reabre com renovador padrão (ServicoAutenticacaoLocal.instancia)
      clienteFake.erroSimulado = null;
      clienteFake.filaErros.addAll([
        const ExcecaoHttpCadenas(
          codigoStatusHttp: 401,
          message: 'JWT expired',
        ),
        const SocketException('Queda durante retentativa'),
      ]);
      await repoSinc.sincronizarComNuvem();
      expect(renovacoes401, 1);

      clienteFake.filaErros.add(
        const ExcecaoHttpCadenas(
          codigoStatusHttp: 401,
          message: 'JWT expired novamente',
        ),
      );
      final repoReaberto = RepositorioCadernetaLocal(
        preferencias: prefs,
        clienteCadenas: clienteFake,
      );
      await repoReaberto.inicializar();
      final authPadrao = await criarAutenticacaoRealTeste(
        repositorio: repoReaberto,
        instalarComoInstanciaGlobal: true,
      );
      addTearDown(ServicoAutenticacaoLocal.redefinirParaTestes);

      await repoReaberto.sincronizarComNuvem();

      expect(authPadrao.backend.totalRenovacoesToken, greaterThanOrEqualTo(1));
      final naNuvem = clienteFake.cadenasDaConta('uuid-atleta-1');
      expect(
        naNuvem.map((c) => c.id),
        equals([cadenaOffline.id, cadenaPreLogin.id]),
      );

      // Erro HTTP definitivo 500 registra erro sem derrubar o app
      clienteFake.filaErros.add(
        const ExcecaoHttpCadenas(
          codigoStatusHttp: 500,
          message: 'Erro interno',
        ),
      );
      await repoReaberto.sincronizarComNuvem();

      // 5. Exclusão definitiva da conta limpa cadenas locais, filas e gera novo perfil anônimo limpo
      final idPublicoAntigo = repoReaberto.obterPerfil().autorIdPublico;
      await repoReaberto.limparDadosContaExcluida();
      expect(repoReaberto.cadenasNotifier.value, isEmpty);
      expect(repoReaberto.obterPerfil().estaAutenticado, isFalse);
      expect(repoReaberto.obterPerfil().autorIdPublico, isNot(equals(idPublicoAntigo)));
    });

    test(
      'serializa sincronizarComNuvem sob exclusão mútua, preserva nova ascensão salva durante listagem em trânsito e não ressuscita ascensão excluída durante listagem em trânsito',
      () async {
        final prefs = await SharedPreferences.getInstance();
        final clienteFake = ClienteCadenasFake();

        final cadenaRemotaAntiga = Cadena(
          id: '22222222-2222-4222-8222-222222222222',
          userId: 'uuid-atleta-conc',
          escaladaUid: 'm8Kq2L1x9Y7zWq',
          dataAscensao: DateTime(2026, 8, 10),
          tipoAscensao: TipoAscensao.aVista,
        );
        clienteFake.semearCadenas('uuid-atleta-conc', [cadenaRemotaAntiga]);

        final repoConc = RepositorioCadernetaLocal(
          preferencias: prefs,
          clienteCadenas: clienteFake,
        );
        await repoConc.inicializar();
        await repoConc.salvarPerfil(
          repoConc.obterPerfil().copyWith(
            userId: 'uuid-atleta-conc',
            accessToken: 'jwt-conc',
            refreshToken: 'ref-conc',
          ),
        );
        await repoConc.sincronizarComNuvem();
        expect(repoConc.cadenasNotifier.value.single.id, cadenaRemotaAntiga.id);

        // 1. Chamadas simultâneas de sincronizarComNuvem sem mutações locais compartilham a mesma execução
        final listagemEmVoo1 = Completer<void>();
        final liberarListagem1 = Completer<void>();
        final contagensAntes = clienteFake.chamadasListagem;
        clienteFake.aoRetornarListagemEmTransito = () async {
          if (!listagemEmVoo1.isCompleted) listagemEmVoo1.complete();
          await liberarListagem1.future;
        };

        final syncA = repoConc.sincronizarComNuvem();
        await listagemEmVoo1.future;
        final syncB = repoConc.sincronizarComNuvem();
        liberarListagem1.complete();
        await Future.wait([syncA, syncB]);
        expect(
          clienteFake.chamadasListagem - contagensAntes,
          equals(1),
          reason: 'Chamadas concorrentes sem novas mutações locais devem coalescer em 1 listagem',
        );

        // 2. Enquanto uma listagem remota está em trânsito, escalador salva nova ascensão E exclui a antiga
        final listagemEmVoo2 = Completer<void>();
        final liberarListagem2 = Completer<void>();
        var primeiraPassagem = true;
        clienteFake.aoRetornarListagemEmTransito = () async {
          if (primeiraPassagem) {
            primeiraPassagem = false;
            listagemEmVoo2.complete();
            await liberarListagem2.future;
          }
        };

        final syncEmTransito = repoConc.sincronizarComNuvem();
        await listagemEmVoo2.future;

        final novaCadenaEmVoo = Cadena.criar(
          escaladaUid: 'x8siJek3FiG3aB',
          dataAscensao: DateTime(2026, 10, 20),
          tipoAscensao: TipoAscensao.flash,
          notasPrivadas: 'Criada durante listagem remota em trânsito',
        );
        final futuroSalvar = repoConc.salvarCadena(novaCadenaEmVoo);
        final futuroExcluir = repoConc.excluirCadena(cadenaRemotaAntiga.id);

        // Libera a resposta desatualizada da 1ª listagem (que ainda continha cadenaRemotaAntiga e NÃO continha novaCadenaEmVoo)
        liberarListagem2.complete();
        await Future.wait([syncEmTransito, futuroSalvar, futuroExcluir]);

        // Nem novaCadenaEmVoo pode ser perdida, nem cadenaRemotaAntiga pode ressuscitar!
        expect(
          repoConc.cadenasNotifier.value.map((c) => c.id),
          equals([novaCadenaEmVoo.id]),
        );
        expect(
          clienteFake.cadenasDaConta('uuid-atleta-conc').map((c) => c.id),
          equals([novaCadenaEmVoo.id]),
        );

        // E no disco local (SharedPreferences) também permanece íntegra
        final repoRecarregado = RepositorioCadernetaLocal(preferencias: prefs);
        await repoRecarregado.inicializar();
        expect(
          repoRecarregado.cadenasNotifier.value.map((c) => c.id),
          equals([novaCadenaEmVoo.id]),
        );
      },
    );

    test(
      'ignora sincronização em nuvem enquanto a conta está em carência de exclusão',
      () async {
        final prefs = await SharedPreferences.getInstance();
        final clienteFake = ClienteCadenasFake();
        final repoCarencia = RepositorioCadernetaLocal(
          preferencias: prefs,
          clienteCadenas: clienteFake,
        );
        await repoCarencia.inicializar();
        await repoCarencia.salvarPerfil(
          repoCarencia.obterPerfil().copyWith(
            userId: 'uuid-carencia',
            accessToken: 'jwt-carencia',
            exclusaoAgendadaEm: DateTime.utc(2026, 12, 31, 4, 15),
          ),
        );

        final reaberto = RepositorioCadernetaLocal(
          preferencias: prefs,
          clienteCadenas: clienteFake,
        );
        await reaberto.inicializar();
        final cadena = Cadena.criar(
          escaladaUid: 'x8siJek3FiG3aB',
          dataAscensao: DateTime(2026, 12, 24),
        );
        await reaberto.salvarCadena(cadena);
        await reaberto.excluirCadena(cadena.id);
        await reaberto.sincronizarComNuvem();

        expect(clienteFake.cadenasDaConta('uuid-carencia'), isEmpty);
      },
    );

    test(
      'trata HTTP 403 como sinal de reconciliação e encerra com logAviso sem Sentry quando conta entrou em carência',
      () async {
        AppLogger.resetForTesting();
        addTearDown(AppLogger.resetForTesting);
        final errosSentry = <String>[];
        AppLogger.instance.aoRegistrarErroOuCrash =
            (erro, st, msg, {required fatal}) => errosSentry.add(msg);

        final prefs = await SharedPreferences.getInstance();
        final clienteFake = ClienteCadenasFake()
          ..filaErros.add(
            const ExcecaoHttpCadenas(
              codigoStatusHttp: 403,
              message: 'RLS blocked during grace period',
            ),
          );

        late RepositorioCadernetaLocal repo;
        var reconciliou = 0;
        repo = RepositorioCadernetaLocal(
          preferencias: prefs,
          clienteCadenas: clienteFake,
          aoReconciliarSessao: ({required bool forcarRenovacaoToken}) async {
            reconciliou++;
            expect(forcarRenovacaoToken, isFalse);
            final atualizado = repo.obterPerfil().copyWith(
              exclusaoAgendadaEm: DateTime.utc(2026, 12, 31, 4, 15),
            );
            await repo.salvarPerfil(atualizado);
            return atualizado;
          },
        );
        await repo.inicializar();
        await repo.salvarPerfil(
          repo.obterPerfil().copyWith(
            userId: 'uuid-403',
            accessToken: 'jwt-403',
          ),
        );

        await repo.sincronizarComNuvem();

        expect(reconciliou, 1);
        expect(repo.obterPerfil().estaEmCarenciaExclusao, isTrue);
        expect(errosSentry, isEmpty);
      },
    );

    test('instanciaOuNula retorna null quando singleton não foi inicializado e expõe a instância quando configurada', () {
      RepositorioCadernetaLocal.instancia = null;
      expect(RepositorioCadernetaLocal.instanciaOuNula, isNull);
      RepositorioCadernetaLocal.instancia = repositorio;
      expect(RepositorioCadernetaLocal.instanciaOuNula, same(repositorio));
      RepositorioCadernetaLocal.instancia = null;
      expect(RepositorioCadernetaLocal.instanciaOuNula, isNull);
    });
  });
}
