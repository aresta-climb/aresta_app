// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/cadena.dart';
import 'package:frontend/data/modelos/perfil_escalador.dart';
import 'package:frontend/data/modelos/tipo_ascensao.dart';
import 'package:frontend/services/autenticacao/armazenamento_seguro_sessao.dart';
import 'package:frontend/services/caderneta/armazenamento_local_caderneta.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../mocks/mock_app_logger.dart';
import '../autenticacao/armazenamento_seguro_sessao_fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockAppLogger mockLogger;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    mockLogger = MockAppLogger();
    AppLogger.instance = mockLogger;
  });

  tearDown(AppLogger.resetForTesting);

  group('ArmazenamentoLocalCaderneta', () {
    test(
      'cria, persiste e recarrega perfil padrão inicializando SharedPreferences sob demanda',
      () async {
        final armazenamento = ArmazenamentoLocalCaderneta();
        final perfilGerado = await armazenamento.carregarOuCriarPerfil();

        expect(perfilGerado.autorIdPublico.length, 14);
        expect(perfilGerado.autorNomePublico, '');

        final prefs = await SharedPreferences.getInstance();
        final outroArmazenamento = ArmazenamentoLocalCaderneta(
          preferencias: prefs,
        );
        final perfilRecarregado =
            await outroArmazenamento.carregarOuCriarPerfil();

        expect(
          perfilRecarregado.autorIdPublico,
          equals(perfilGerado.autorIdPublico),
        );
        expect(
          perfilRecarregado.autorNomePublico,
          equals(perfilGerado.autorNomePublico),
        );
      },
    );

    test(
      'grava tokens exclusivamente no cofre seguro, migra JSON legado uma única vez e preserva chave corrompida reportando ao AppLogger',
      () async {
        final prefs = await SharedPreferences.getInstance();
        final cofre = ArmazenamentoSeguroSessaoFake();
        final armazenamento = ArmazenamentoLocalCaderneta(
          preferencias: prefs,
          armazenamentoSeguro: cofre,
        );

        final personalizado = PerfilEscalador.criarPadrao(
          autorNomePublico: 'Escaladora Cipó',
          userId: 'usr-cipo-1',
          accessToken: 'jwt-cofre-1',
          refreshToken: 'rt-cofre-1',
          perfilRemotoConfirmado: true,
        );
        await armazenamento.salvarPerfil(personalizado);

        final jsonSalvo = prefs.getString(ArmazenamentoLocalCaderneta.chavePerfil)!;
        expect(jsonSalvo, isNot(contains('jwt-cofre-1')));
        expect(jsonSalvo, isNot(contains('rt-cofre-1')));
        expect(jsonSalvo, isNot(contains('access_token')));
        expect(jsonSalvo, isNot(contains('refresh_token')));
        expect(
          cofre.dadosPersistidos[ArmazenamentoSeguroSessao.chaveAccessToken],
          equals('jwt-cofre-1'),
        );
        expect(
          cofre.dadosPersistidos[ArmazenamentoSeguroSessao.chaveRefreshToken],
          equals('rt-cofre-1'),
        );

        final carregado = await armazenamento.carregarOuCriarPerfil();
        expect(carregado.autorNomePublico, equals('Escaladora Cipó'));
        expect(carregado.accessToken, equals('jwt-cofre-1'));
        expect(carregado.refreshToken, equals('rt-cofre-1'));

        // Simula JSON legado contendo tokens em texto plano em SharedPreferences
        final cofreMigracao = ArmazenamentoSeguroSessaoFake();
        await prefs.setString(
          ArmazenamentoLocalCaderneta.chavePerfil,
          json.encode({
            'autor_id_publico': personalizado.autorIdPublico,
            'autor_nome_publico': 'Legado Migrado',
            'user_id': 'usr-legado-9',
            'access_token': 'jwt-legado-9',
            'refresh_token': 'rt-legado-9',
            'perfil_remoto_confirmado': true,
          }),
        );
        final armazenamentoMigracao = ArmazenamentoLocalCaderneta(
          preferencias: prefs,
          armazenamentoSeguro: cofreMigracao,
        );

        final migrado = await armazenamentoMigracao.carregarOuCriarPerfil();
        expect(migrado.autorNomePublico, equals('Legado Migrado'));
        expect(migrado.accessToken, equals('jwt-legado-9'));
        expect(migrado.refreshToken, equals('rt-legado-9'));
        expect(
          cofreMigracao
              .dadosPersistidos[ArmazenamentoSeguroSessao.chaveAccessToken],
          equals('jwt-legado-9'),
        );
        expect(
          cofreMigracao
              .dadosPersistidos[ArmazenamentoSeguroSessao.chaveRefreshToken],
          equals('rt-legado-9'),
        );
        final jsonRegravadoLimpo =
            prefs.getString(ArmazenamentoLocalCaderneta.chavePerfil)!;
        expect(jsonRegravadoLimpo, isNot(contains('access_token')));
        expect(jsonRegravadoLimpo, isNot(contains('refresh_token')));

        // Perfil deslogado (sem user_id) expurga eventuais tokens órfãos residuais do cofre
        await prefs.setString(
          ArmazenamentoLocalCaderneta.chavePerfil,
          json.encode({
            'autor_id_publico': personalizado.autorIdPublico,
            'autor_nome_publico': 'Escalador Anônimo',
            'access_token': 'token_orfao',
          }),
        );
        final anonimoLimpo = await armazenamentoMigracao.carregarOuCriarPerfil();
        expect(anonimoLimpo.estaAutenticado, isFalse);
        expect(anonimoLimpo.accessToken, isNull);
        expect(cofreMigracao.dadosPersistidos, isEmpty);

        // JSON corrompido NÃO pode sobrescrever a chave persistida e deve reportar erro ao Sentry
        await prefs.setString(
          ArmazenamentoLocalCaderneta.chavePerfil,
          '{json_corrompido',
        );
        final recuperado = await armazenamentoMigracao.carregarOuCriarPerfil();
        expect(recuperado.autorNomePublico, equals(''));
        expect(
          prefs.getString(ArmazenamentoLocalCaderneta.chavePerfil),
          equals('{json_corrompido'),
        );
        expect(mockLogger.recordedErrors, isNotEmpty);

        // limparDadosLocais também esvazia o cofre criptografado
        await armazenamentoMigracao.limparDadosLocais();
        expect(cofreMigracao.dadosPersistidos, isEmpty);
      },
    );

    test(
      'persiste e recarrega lista de cadenas, retornando lista vazia quando ausente',
      () async {
        final prefs = await SharedPreferences.getInstance();
        final armazenamento = ArmazenamentoLocalCaderneta(preferencias: prefs);

        expect(await armazenamento.carregarCadenas(), isEmpty);

        final cadena = Cadena.criar(
          escaladaUid: 'via-armazenamento-1',
          dataAscensao: DateTime(2026, 10, 5),
          tipoAscensao: TipoAscensao.aVista,
          notasPrivadas: 'Reglete técnico',
        );

        await armazenamento.salvarCadenas([cadena]);

        final recarregadas = await armazenamento.carregarCadenas();
        expect(recarregadas.length, 1);
        expect(recarregadas.first, equals(cadena));
      },
    );

    test(
      'ignora entradas não estruturadas e retorna lista vazia quando JSON de cadenas está corrompido',
      () async {
        final prefs = await SharedPreferences.getInstance();
        final armazenamento = ArmazenamentoLocalCaderneta(preferencias: prefs);

        final cadenaValida = Cadena.criar(
          escaladaUid: 'via-valida',
          dataAscensao: DateTime(2026, 10, 10),
        );
        await prefs.setString(
          ArmazenamentoLocalCaderneta.chaveCadenas,
          json.encode([cadenaValida.toMap(), 'item_invalido', 42]),
        );

        final filtradas = await armazenamento.carregarCadenas();
        expect(filtradas.length, 1);
        expect(filtradas.first.id, equals(cadenaValida.id));

        await prefs.setString(
          ArmazenamentoLocalCaderneta.chaveCadenas,
          'json_nao_lista{{{',
        );
        expect(await armazenamento.carregarCadenas(), isEmpty);
      },
    );

    test(
      'opera como no-op seguro em memória ao salvar antes da inicialização sem SharedPreferences injetado',
      () async {
        final armazenamentoEmMemoria = ArmazenamentoLocalCaderneta();

        await armazenamentoEmMemoria.salvarPerfil(
          PerfilEscalador.criarPadrao(autorNomePublico: 'Apenas Memória'),
        );
        await armazenamentoEmMemoria.salvarCadenas([
          Cadena.criar(
            escaladaUid: 'via-mem',
            dataAscensao: DateTime(2026, 11, 1),
          ),
        ]);

        final prefs = await SharedPreferences.getInstance();
        expect(
          prefs.getString(ArmazenamentoLocalCaderneta.chavePerfil),
          isNull,
        );
        expect(
          prefs.getString(ArmazenamentoLocalCaderneta.chaveCadenas),
          isNull,
        );
      },
    );

    test(
      'persiste fila de mutações pendentes (upsert e exclusão), ignora JSON corrompido e limpa tudo em limparDadosLocais',
      () async {
        final semPrefs = ArmazenamentoLocalCaderneta();
        await semPrefs.salvarFilaSincronizacao(
          idsUpsertPendentes: {'id-1'},
          idsExclusaoPendentes: {'id-2'},
        );
        await semPrefs.limparDadosLocais();

        final prefs = await SharedPreferences.getInstance();
        final armazenamento = ArmazenamentoLocalCaderneta(preferencias: prefs);
        expect(await armazenamento.carregarIdsUpsertPendentes(), isEmpty);
        expect(await armazenamento.carregarIdsExclusaoPendentes(), isEmpty);

        await armazenamento.salvarFilaSincronizacao(
          idsUpsertPendentes: {'uuid-up-1', 'uuid-up-2'},
          idsExclusaoPendentes: {'uuid-del-1'},
        );
        expect(
          await armazenamento.carregarIdsUpsertPendentes(),
          equals({'uuid-up-1', 'uuid-up-2'}),
        );
        expect(
          await armazenamento.carregarIdsExclusaoPendentes(),
          equals({'uuid-del-1'}),
        );

        await armazenamento.salvarFilaSincronizacao(
          idsUpsertPendentes: const {},
          idsExclusaoPendentes: const {},
        );
        expect(
          prefs.getString(ArmazenamentoLocalCaderneta.chaveIdsUpsertPendentes),
          isNull,
        );
        expect(
          prefs.getString(ArmazenamentoLocalCaderneta.chaveIdsExclusaoPendentes),
          isNull,
        );

        await prefs.setString(
          ArmazenamentoLocalCaderneta.chaveIdsUpsertPendentes,
          '{corrompido',
        );
        await prefs.setString(
          ArmazenamentoLocalCaderneta.chaveIdsExclusaoPendentes,
          '{corrompido',
        );
        expect(await armazenamento.carregarIdsUpsertPendentes(), isEmpty);
        expect(await armazenamento.carregarIdsExclusaoPendentes(), isEmpty);

        await armazenamento.salvarCadenas([
          Cadena.criar(
            escaladaUid: 'x8siJek3FiG3aB',
            dataAscensao: DateTime(2026, 10, 10),
          ),
        ]);
        await armazenamento.salvarFilaSincronizacao(
          idsUpsertPendentes: {'id-a'},
          idsExclusaoPendentes: {'id-b'},
        );
        await armazenamento.limparDadosLocais();
        expect(await armazenamento.carregarCadenas(), isEmpty);
        expect(await armazenamento.carregarIdsUpsertPendentes(), isEmpty);
        expect(await armazenamento.carregarIdsExclusaoPendentes(), isEmpty);
      },
    );

    test(
      'carregarOuCriarPerfil falha fechado para perfil desautenticado com logError quando exclusao_agendada_em está corrompida',
      () async {
        AppLogger.resetForTesting();
        addTearDown(AppLogger.resetForTesting);
        final errosSentry = <String>[];
        AppLogger.instance.aoRegistrarErroOuCrash =
            (erro, st, msg, {required fatal}) => errosSentry.add(msg);

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(
          ArmazenamentoLocalCaderneta.chavePerfil,
          json.encode({
            'autor_id_publico': 'x8siJek3FiG3aB',
            'autor_nome_publico': 'Atleta',
            'user_id': 'usr-corrompido',
            'access_token': 'jwt-corrompido',
            'exclusao_agendada_em': 'data-corrompida',
          }),
        );

        final armazenamento = ArmazenamentoLocalCaderneta(preferencias: prefs);
        final recuperado = await armazenamento.carregarOuCriarPerfil();

        expect(recuperado.estaAutenticado, isFalse);
        expect(recuperado.exclusaoAgendadaEm, isNull);
        expect(errosSentry, isNotEmpty);
      },
    );

    test(
      'limparDadosLocais inicializa SharedPreferences sob demanda e apaga dados persistidos',
      () async {
        final prefs = await SharedPreferences.getInstance();
        final gravador = ArmazenamentoLocalCaderneta(preferencias: prefs);
        await gravador.salvarPerfil(
          PerfilEscalador.criarPadrao(userId: 'usr-limpar', autorNomePublico: 'A'),
        );
        await gravador.salvarCadenas([
          Cadena.criar(
            escaladaUid: 'x8siJek3FiG3aB',
            dataAscensao: DateTime(2026, 10, 10),
          ),
        ]);

        // Nova instância sem preferencias pré-injetadas não pode ser no-op silencioso
        final limpadorFrio = ArmazenamentoLocalCaderneta();
        await limpadorFrio.limparDadosLocais();

        expect(prefs.getString(ArmazenamentoLocalCaderneta.chavePerfil), isNull);
        expect(prefs.getString(ArmazenamentoLocalCaderneta.chaveCadenas), isNull);
      },
    );
  });
}
