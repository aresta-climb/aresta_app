// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/interacao_via.dart';
import 'package:frontend/data/modelos/item_fila_interacao.dart';
import 'package:frontend/data/modelos/mutacao_fila_interacao.dart';
import 'package:frontend/services/comunidade/armazenamento_fila_interacoes.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const picoPadrao = 'serra_do_cipo';
  const outroPico = 'pedra_do_bau';

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AppLogger.resetForTesting();
  });

  tearDown(AppLogger.resetForTesting);

  test(
    'carrega lista vazia inicialmente, persiste itens na fila e remove chave ao esvaziar ou limpar',
    () async {
      final prefs = await SharedPreferences.getInstance();
      final armazenamento = ArmazenamentoFilaInteracoes(preferencias: prefs);

      expect(await armazenamento.carregarItensPendentes(), isEmpty);

      final itens = <ItemFilaInteracao>[
        ItemFilaInteracao.votoGrau(
          picoId: picoPadrao,
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          autorNomePublico: 'Mariana Silva',
          escaladaUid: 'x8siJek3FiG3aB',
          deltaGrau: 1,
        ),
        ItemFilaInteracao.alertaSeguranca(
          picoId: picoPadrao,
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          autorNomePublico: 'Mariana Silva',
          escaladaUid: 'x8siJek3FiG3aB',
          alertaAlvoUid: 'a9Rt3M2y0Z8aXr',
          categoriaAlerta: CategoriaAlertaSeguranca.fauna,
          detalhe: 'Colmeia na 3ª costura',
        ),
      ];

      await armazenamento.salvarItensPendentes(itens);

      final reaberto = ArmazenamentoFilaInteracoes();
      final carregados = await reaberto.carregarItensPendentes();
      expect(carregados, hasLength(2));
      expect(carregados.first.tipo, TipoFilaInteracao.votoGrau);
      expect(carregados.first.picoId, picoPadrao);
      expect(carregados.last.textoComentario, 'Colmeia na 3ª costura');

      await reaberto.salvarItensPendentes(const []);
      expect(
        prefs.getString(ArmazenamentoFilaInteracoes.chaveFilaPendente),
        isNull,
      );

      await reaberto.salvarItensPendentes(itens);
      await reaberto.limparFila();
      expect(await reaberto.carregarItensPendentes(), isEmpty);

      expect(await reaberto.carregarCacheAlertasUsuario(), isEmpty);
      await reaberto.salvarCacheAlertasUsuario(itens);
      expect(await reaberto.carregarCacheAlertasUsuario(), hasLength(2));
      await reaberto.salvarCacheAlertasUsuario(const []);
      expect(await reaberto.carregarCacheAlertasUsuario(), isEmpty);
    },
  );

  test(
    'reporta logError com StackTrace ao carregar JSON raiz corrompido ou não-lista',
    () async {
      final errosRegistrados = <(String, StackTrace)>[];
      AppLogger.instance.aoRegistrarErroOuCrash =
          (erro, st, msg, {required fatal}) => errosRegistrados.add((msg, st));

      SharedPreferences.setMockInitialValues({
        ArmazenamentoFilaInteracoes.chaveFilaPendente: '{json_invalido',
        ArmazenamentoFilaInteracoes.chaveMutacoesPendentes:
            '{"nao_eh":"lista"}',
      });
      final armazenamento = ArmazenamentoFilaInteracoes();
      expect(await armazenamento.carregarItensPendentes(), isEmpty);
      expect(await armazenamento.carregarMutacoesPendentes(), isEmpty);
      expect(errosRegistrados, hasLength(2));
      expect(errosRegistrados[0].$2.toString(), isNotEmpty);
      expect(errosRegistrados[1].$2.toString(), isNotEmpty);
    },
  );

  test(
    'descarta entrada legada sem pico_id com aviso e preserva itens válidos da mesma lista',
    () async {
      final errosRegistrados = <String>[];
      AppLogger.instance.aoRegistrarErroOuCrash =
          (erro, st, msg, {required fatal}) => errosRegistrados.add(msg);

      final valido = ItemFilaInteracao.votoGrau(
        picoId: picoPadrao,
        autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        autorNomePublico: 'Mariana',
        escaladaUid: 'x8siJek3FiG3aB',
        deltaGrau: 0,
      );
      final legadoSemPico = Map<String, dynamic>.from(valido.toJson())
        ..remove('pico_id');

      final mutacaoValida = MutacaoFilaInteracao.excluirComentario(
        alvoUid: 'f47ac10b-58cc-4372-a567-0e02b2c3d479',
        picoId: picoPadrao,
        escaladaUid: 'x8siJek3FiG3aB',
        autorIdPublico: 'c3Lk9P1x4Vw8Mn',
      );
      final mutacaoLegada = Map<String, dynamic>.from(mutacaoValida.toJson())
        ..remove('pico_id');

      SharedPreferences.setMockInitialValues({
        ArmazenamentoFilaInteracoes.chaveFilaPendente: jsonEncode([
          legadoSemPico,
          valido.toJson(),
        ]),
        ArmazenamentoFilaInteracoes.chaveMutacoesPendentes: jsonEncode([
          mutacaoLegada,
          mutacaoValida.toJson(),
        ]),
      });

      final armazenamento = ArmazenamentoFilaInteracoes();
      final itens = await armazenamento.carregarItensPendentes();
      final mutacoes = await armazenamento.carregarMutacoesPendentes();

      expect(itens, hasLength(1));
      expect(itens.single.id, valido.id);
      expect(mutacoes, hasLength(1));
      expect(mutacoes.single.alvoUid, mutacaoValida.alvoUid);
      expect(errosRegistrados, isEmpty);
    },
  );

  test(
    'isola entradas corrompidas item a item reportando logError e preservando itens válidos',
    () async {
      final errosRegistrados = <String>[];
      AppLogger.instance.aoRegistrarErroOuCrash =
          (erro, st, msg, {required fatal}) => errosRegistrados.add(msg);

      final valido = ItemFilaInteracao.comentario(
        id: 'f47ac10b-58cc-4372-a567-0e02b2c3d479',
        picoId: picoPadrao,
        autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        autorNomePublico: 'Mariana',
        escaladaUid: 'x8siJek3FiG3aB',
        textoComentario: 'Beta válida',
      );
      final picoIdCorrompido = Map<String, dynamic>.from(valido.toJson())
        ..['pico_id'] = 'pico invalido com espaco!';
      final tipoInvalido = Map<String, dynamic>.from(valido.toJson())
        ..['tipo'] = 'TIPO_INEXISTENTE';

      SharedPreferences.setMockInitialValues({
        ArmazenamentoFilaInteracoes.chaveFilaPendente: jsonEncode([
          'nao_eh_objeto',
          picoIdCorrompido,
          tipoInvalido,
          valido.toJson(),
        ]),
      });

      final armazenamento = ArmazenamentoFilaInteracoes();
      final itens = await armazenamento.carregarItensPendentes();

      expect(itens, hasLength(1));
      expect(itens.single.textoComentario, 'Beta válida');
      expect(errosRegistrados, hasLength(3));
    },
  );

  test(
    'persiste mutações de edição/exclusão e gerencia cache em memória de alertas por via',
    () async {
      final prefs = await SharedPreferences.getInstance();
      final armazenamento = ArmazenamentoFilaInteracoes(preferencias: prefs);
      expect(await armazenamento.carregarMutacoesPendentes(), isEmpty);

      final mutacao = MutacaoFilaInteracao.editarComentario(
        alvoUid: 'f47ac10b-58cc-4372-a567-0e02b2c3d479',
        picoId: picoPadrao,
        escaladaUid: 'x8siJek3FiG3aB',
        autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        novoTexto: 'Novo texto',
      );
      await armazenamento.salvarMutacoesPendentes([mutacao]);
      expect(await armazenamento.carregarMutacoesPendentes(), hasLength(1));
      await armazenamento.salvarMutacoesPendentes(const []);
      expect(
        prefs.getString(ArmazenamentoFilaInteracoes.chaveMutacoesPendentes),
        isNull,
      );

      final eventoAlerta = ItemFilaInteracao.alertaSeguranca(
        picoId: picoPadrao,
        autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        autorNomePublico: 'Mariana',
        escaladaUid: 'x8siJek3FiG3aB',
        alertaAlvoUid: 'alertaAbelha01',
        categoriaAlerta: CategoriaAlertaSeguranca.fauna,
        detalhe: 'Vespas',
      );
      await armazenamento.adicionarEventoAlerta(eventoAlerta);
      expect(
        armazenamento.eventosAlertasPorVia['x8siJek3FiG3aB'],
        hasLength(1),
      );

      final outroArmazenamento = ArmazenamentoFilaInteracoes(
        preferencias: prefs,
      );
      await outroArmazenamento.hidratarMemoriaAlertas();
      expect(
        outroArmazenamento.eventosAlertasPorVia['x8siJek3FiG3aB'],
        hasLength(1),
      );

      await outroArmazenamento.aplicarMutacaoAlertaNaVia(
        'viaAusente0001',
        MutacaoFilaInteracao.excluirAlerta(
          alvoUid: 'alertaAbelha01',
          picoId: picoPadrao,
          escaladaUid: 'viaAusente0001',
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        ),
      );
      await outroArmazenamento.aplicarMutacaoAlertaNaVia(
        'x8siJek3FiG3aB',
        MutacaoFilaInteracao.editarAlerta(
          alvoUid: 'alertaAbelha01',
          picoId: picoPadrao,
          escaladaUid: 'x8siJek3FiG3aB',
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          novaCategoria: CategoriaAlertaSeguranca.protecaoPrecaria,
          detalhe: 'Grampo frouxo',
        ),
      );
      expect(
        outroArmazenamento
            .eventosAlertasPorVia['x8siJek3FiG3aB']!
            .single
            .categoriaAlerta,
        CategoriaAlertaSeguranca.protecaoPrecaria,
      );
      await outroArmazenamento.aplicarMutacaoAlertaNaVia(
        'x8siJek3FiG3aB',
        MutacaoFilaInteracao.excluirAlerta(
          alvoUid: 'alertaAbelha01',
          picoId: picoPadrao,
          escaladaUid: 'x8siJek3FiG3aB',
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        ),
      );
      expect(
        outroArmazenamento.eventosAlertasPorVia.containsKey('x8siJek3FiG3aB'),
        isFalse,
      );

      await outroArmazenamento.substituirTodosEventosAlertas([eventoAlerta]);
      expect(
        outroArmazenamento.eventosAlertasPorVia['x8siJek3FiG3aB'],
        hasLength(1),
      );
    },
  );

  test(
    'rejeita JSON malformado ao desserializar ItemOtimistaConfirmado e MutacaoOtimistaConfirmada',
    () {
      expect(
        () => ItemOtimistaConfirmado.fromJson(const {'item': 'invalido'}),
        throwsFormatException,
      );
      expect(
        () => MutacaoOtimistaConfirmada.fromJson(const {'mutacao': 42}),
        throwsFormatException,
      );
    },
  );

  test(
    'persiste overlay otimista confirmado e expurga seletivamente por picoId até corteUtc inclusivo',
    () async {
      final prefs = await SharedPreferences.getInstance();
      final armazenamento = ArmazenamentoFilaInteracoes(preferencias: prefs);

      final t1000 = DateTime.utc(2026, 12, 24, 10, 0, 0);
      final t1002 = DateTime.utc(2026, 12, 24, 10, 2, 0);
      final t1005 = DateTime.utc(2026, 12, 24, 10, 5, 0);

      final itemAntigoPicoA = ItemOtimistaConfirmado(
        item: ItemFilaInteracao.comentario(
          id: '11111111-1111-4111-8111-111111111111',
          picoId: picoPadrao,
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          autorNomePublico: 'Mariana',
          escaladaUid: 'x8siJek3FiG3aB',
          textoComentario: 'Antigo pico A',
        ),
        enviadoEm: t1000,
      );
      final itemRecentePicoA = ItemOtimistaConfirmado(
        item: ItemFilaInteracao.comentario(
          id: '22222222-2222-4222-8222-222222222222',
          picoId: picoPadrao,
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          autorNomePublico: 'Mariana',
          escaladaUid: 'x8siJek3FiG3aB',
          textoComentario: 'Recente pico A',
        ),
        enviadoEm: t1005,
      );
      final itemAntigoPicoB = ItemOtimistaConfirmado(
        item: ItemFilaInteracao.votoGrau(
          picoId: outroPico,
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          autorNomePublico: 'Mariana',
          escaladaUid: 'y9tjKfl4GjH4bC',
          deltaGrau: 1,
        ),
        enviadoEm: t1000,
      );

      final mutAntigaPicoA = MutacaoOtimistaConfirmada(
        mutacao: MutacaoFilaInteracao.editarComentario(
          alvoUid: itemAntigoPicoA.item.id,
          picoId: picoPadrao,
          escaladaUid: 'x8siJek3FiG3aB',
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          novoTexto: 'Editado em 10:02',
        ),
        enviadoEm: t1002,
      );
      final mutRecentePicoA = MutacaoOtimistaConfirmada(
        mutacao: MutacaoFilaInteracao.excluirComentario(
          alvoUid: itemRecentePicoA.item.id,
          picoId: picoPadrao,
          escaladaUid: 'x8siJek3FiG3aB',
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        ),
        enviadoEm: t1005,
      );
      final mutPicoB = MutacaoOtimistaConfirmada(
        mutacao: MutacaoFilaInteracao.excluirAlerta(
          alvoUid: 'alertaPicoB001',
          picoId: outroPico,
          escaladaUid: 'y9tjKfl4GjH4bC',
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        ),
        enviadoEm: t1000,
      );

      await armazenamento.salvarItensOtimistasConfirmados([
        itemAntigoPicoA,
        itemRecentePicoA,
        itemAntigoPicoB,
      ]);
      await armazenamento.salvarMutacoesOtimistasConfirmadas([
        mutAntigaPicoA,
        mutRecentePicoA,
        mutPicoB,
      ]);

      // Expurgo com corte exato em 10:02 remove <= 10:02 do picoA e preserva > 10:02 e todo picoB
      final aposExpurgo = await armazenamento.expurgarOtimismoAte(
        picoPadrao,
        t1002,
      );
      expect(aposExpurgo.itens.map((e) => e.item.id), [
        itemRecentePicoA.item.id,
        itemAntigoPicoB.item.id,
      ]);
      expect(aposExpurgo.mutacoes.map((e) => e.mutacao.alvoUid), [
        mutRecentePicoA.mutacao.alvoUid,
        mutPicoB.mutacao.alvoUid,
      ]);

      // Novo expurgo sem itens elegíveis mantém estado intacto
      final semMudanca = await armazenamento.expurgarOtimismoAte(
        picoPadrao,
        t1002,
      );
      expect(semMudanca.itens, hasLength(2));
      expect(semMudanca.mutacoes, hasLength(2));

      // Esvaziar explicitamente remove chaves do SharedPreferences
      await armazenamento.salvarItensOtimistasConfirmados(const []);
      await armazenamento.salvarMutacoesOtimistasConfirmadas(const []);
      expect(
        prefs.getString(
          ArmazenamentoFilaInteracoes.chaveItensOtimistasConfirmados,
        ),
        isNull,
      );
      expect(
        prefs.getString(
          ArmazenamentoFilaInteracoes.chaveMutacoesOtimistasConfirmadas,
        ),
        isNull,
      );
    },
  );

  test(
    'limparTodosDadosConta limpa fila pendente, mutações, overlay otimista, cache de alertas e mapa em memória',
    () async {
      final prefs = await SharedPreferences.getInstance();
      final armazenamento = ArmazenamentoFilaInteracoes(preferencias: prefs);
      final alerta = ItemFilaInteracao.alertaSeguranca(
        picoId: picoPadrao,
        autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        autorNomePublico: 'Mariana',
        escaladaUid: 'x8siJek3FiG3aB',
        alertaAlvoUid: 'alertaLimpar01',
        categoriaAlerta: CategoriaAlertaSeguranca.fauna,
      );
      final mutacao = MutacaoFilaInteracao.excluirAlerta(
        alvoUid: 'alertaLimpar01',
        picoId: picoPadrao,
        escaladaUid: 'x8siJek3FiG3aB',
        autorIdPublico: 'c3Lk9P1x4Vw8Mn',
      );
      await armazenamento.salvarItensPendentes([alerta]);
      await armazenamento.salvarMutacoesPendentes([mutacao]);
      await armazenamento.salvarItensOtimistasConfirmados([
        ItemOtimistaConfirmado(
          item: alerta,
          enviadoEm: DateTime.utc(2026, 12, 24, 10, 0),
        ),
      ]);
      await armazenamento.salvarMutacoesOtimistasConfirmadas([
        MutacaoOtimistaConfirmada(
          mutacao: mutacao,
          enviadoEm: DateTime.utc(2026, 12, 24, 10, 1),
        ),
      ]);
      await armazenamento.adicionarEventoAlerta(alerta);

      await armazenamento.limparTodosDadosConta();

      expect(armazenamento.eventosAlertasPorVia, isEmpty);
      expect(
        prefs.getString(ArmazenamentoFilaInteracoes.chaveFilaPendente),
        isNull,
      );
      expect(
        prefs.getString(ArmazenamentoFilaInteracoes.chaveMutacoesPendentes),
        isNull,
      );
      expect(
        prefs.getString(ArmazenamentoFilaInteracoes.chaveCacheAlertasUsuario),
        isNull,
      );
      expect(
        prefs.getString(
          ArmazenamentoFilaInteracoes.chaveItensOtimistasConfirmados,
        ),
        isNull,
      );
      expect(
        prefs.getString(
          ArmazenamentoFilaInteracoes.chaveMutacoesOtimistasConfirmadas,
        ),
        isNull,
      );
    },
  );

  test(
    'expurgarDadosDoAutor remove fila, mutações, overlay otimista e alertas apenas do autor encerrado preservando outros autores',
    () async {
      final prefs = await SharedPreferences.getInstance();
      final armazenamento = ArmazenamentoFilaInteracoes(preferencias: prefs);
      final alertaA = ItemFilaInteracao.alertaSeguranca(
        picoId: picoPadrao,
        autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        autorNomePublico: 'Mariana',
        escaladaUid: 'x8siJek3FiG3aB',
        alertaAlvoUid: 'alertaAbelha01',
        categoriaAlerta: CategoriaAlertaSeguranca.fauna,
        detalhe: 'Vespas',
      );
      final votoB = ItemFilaInteracao.votoGrau(
        picoId: picoPadrao,
        autorIdPublico: 'outroAutor9999',
        autorNomePublico: 'Outro',
        escaladaUid: 'x8siJek3FiG3aB',
        deltaGrau: 1,
      );
      final alertaB = ItemFilaInteracao.alertaSeguranca(
        picoId: picoPadrao,
        autorIdPublico: 'outroAutor9999',
        autorNomePublico: 'Outro',
        escaladaUid: 'viaCompart0001',
        alertaAlvoUid: 'alertaOutro001',
        categoriaAlerta: CategoriaAlertaSeguranca.fauna,
      );
      final mutA = MutacaoFilaInteracao.editarComentario(
        alvoUid: 'f47ac10b-58cc-4372-a567-0e02b2c3d479',
        picoId: picoPadrao,
        escaladaUid: 'x8siJek3FiG3aB',
        autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        novoTexto: 'Novo texto',
      );
      final mutB = MutacaoFilaInteracao.excluirComentario(
        alvoUid: 'a17ac10b-58cc-4372-a567-0e02b2c3d479',
        picoId: picoPadrao,
        escaladaUid: 'x8siJek3FiG3aB',
        autorIdPublico: 'outroAutor9999',
      );
      final agora = DateTime.utc(2026, 12, 24, 12, 0);

      await armazenamento.salvarItensPendentes([alertaA, votoB]);
      await armazenamento.salvarMutacoesPendentes([mutA, mutB]);
      await armazenamento.salvarItensOtimistasConfirmados([
        ItemOtimistaConfirmado(item: alertaA, enviadoEm: agora),
        ItemOtimistaConfirmado(item: votoB, enviadoEm: agora),
      ]);
      await armazenamento.salvarMutacoesOtimistasConfirmadas([
        MutacaoOtimistaConfirmada(mutacao: mutA, enviadoEm: agora),
        MutacaoOtimistaConfirmada(mutacao: mutB, enviadoEm: agora),
      ]);
      await armazenamento.substituirTodosEventosAlertas([alertaA, alertaB]);

      await armazenamento.expurgarDadosDoAutor('c3Lk9P1x4Vw8Mn');

      expect(
        (await armazenamento.carregarItensPendentes()).single.autorIdPublico,
        equals('outroAutor9999'),
      );
      expect(
        (await armazenamento.carregarMutacoesPendentes()).single.autorIdPublico,
        equals('outroAutor9999'),
      );
      expect(
        (await armazenamento.carregarItensOtimistasConfirmados())
            .single
            .item
            .autorIdPublico,
        equals('outroAutor9999'),
      );
      expect(
        (await armazenamento.carregarMutacoesOtimistasConfirmadas())
            .single
            .mutacao
            .autorIdPublico,
        equals('outroAutor9999'),
      );
      expect(
        armazenamento.eventosAlertasPorVia.containsKey('x8siJek3FiG3aB'),
        isFalse,
      );
      expect(
        armazenamento.eventosAlertasPorVia['viaCompart0001'],
        hasLength(1),
      );
    },
  );
}
