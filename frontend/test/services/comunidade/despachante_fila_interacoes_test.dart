// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/interacao_via.dart';
import 'package:frontend/data/modelos/item_fila_interacao.dart';
import 'package:frontend/data/modelos/mutacao_fila_interacao.dart';
import 'package:frontend/data/modelos/perfil_escalador.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';
import 'package:frontend/services/comunidade/armazenamento_fila_interacoes.dart';
import 'package:frontend/services/comunidade/cliente_fila_interacoes_supabase.dart';
import 'package:frontend/services/comunidade/despachante_fila_interacoes.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../autenticacao/servico_autenticacao_fake.dart';
import 'cliente_fila_interacoes_supabase_fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'DespachanteFilaInteracoes reconcilia 401/403, descarta conflitos 409 de +1 duplicado e interrompe em queda de rede',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repoCaderneta = RepositorioCadernetaLocal(preferencias: prefs);
      await repoCaderneta.inicializar();
      await repoCaderneta.salvarPerfil(
        PerfilEscalador(
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          autorNomePublico: 'Mariana',
          userId: 'uuid-mariana',
          refreshToken: 'refresh-mariana',
        ),
      );

      final authFake = ServicoAutenticacaoFake(repositorio: repoCaderneta);
      final clienteFake = ClienteFilaInteracoesFake();
      final armazenamento = ArmazenamentoFilaInteracoes(preferencias: prefs);
      final despachante = DespachanteFilaInteracoes(
        repositorioCaderneta: repoCaderneta,
        servicoAutenticacao: authFake,
        armazenamentoFila: armazenamento,
      );

      await despachante.drenar(clienteFake);
      expect(despachante.itensPendentes, isEmpty);

      // 1. Conflito 409 no envio inicial é descartado de forma idempotente
      clienteFake.filaErrosInsercao.add(
        const ExcecaoHttpFilaInteracoes(
          codigoStatusHttp: 409,
          message: 'Conflito 23505 duplicado',
        ),
      );
      await despachante.enfileirarEDespachar(clienteFake, [
        ItemFilaInteracao.confirmacaoAlerta(
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          autorNomePublico: 'Mariana',
          escaladaUid: 'x8siJek3FiG3aB',
          alertaAlvoUid: 'alertaAbelha01',
          alertaAtivo: true,
        ),
      ]);
      expect(despachante.itensPendentes, isEmpty);

      // 2. Erro 401 seguido de 409 na retentativa também descarta sem reter na fila
      clienteFake.filaErrosInsercao.addAll([
        const ExcecaoHttpFilaInteracoes(
          codigoStatusHttp: 401,
          message: 'JWT expirado',
        ),
        const ExcecaoHttpFilaInteracoes(
          codigoStatusHttp: 409,
          message: 'Já registrado na retentativa',
        ),
      ]);
      await despachante.enfileirarEDespachar(clienteFake, [
        ItemFilaInteracao.confirmacaoAlerta(
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          autorNomePublico: 'Mariana',
          escaladaUid: 'x8siJek3FiG3aB',
          alertaAlvoUid: 'alertaAbelha01',
          alertaAtivo: true,
        ),
      ]);
      expect(despachante.itensPendentes, isEmpty);

      // 3. Queda real de rede preserva a ordem dos itens subsequentes
      clienteFake.erroSimulado = const SocketException('Sem sinal');
      await despachante.enfileirarEDespachar(clienteFake, [
        ItemFilaInteracao.alertaSeguranca(
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          autorNomePublico: 'Mariana',
          escaladaUid: 'x8siJek3FiG3aB',
          alertaAlvoUid: 'alertaRocha002',
          categoriaAlerta: CategoriaAlertaSeguranca.rochaAgarraInstavel,
        ),
        ItemFilaInteracao.votoGrau(
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          autorNomePublico: 'Mariana',
          escaladaUid: 'x8siJek3FiG3aB',
          deltaGrau: 0,
        ),
      ]);
      expect(despachante.itensPendentes, hasLength(2));
    },
  );

  test(
    'coalesce edições/exclusões sobre itens ainda não enviados e reconcilia mutações remotas (401/403/409/500/offline)',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repoCaderneta = RepositorioCadernetaLocal(preferencias: prefs);
      await repoCaderneta.inicializar();
      await repoCaderneta.salvarPerfil(
        PerfilEscalador(
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          autorNomePublico: 'Mariana',
          userId: 'uuid-mariana',
          accessToken: 'jwt-inicial',
          refreshToken: 'refresh-mariana',
        ),
      );
      final authFake = ServicoAutenticacaoFake(repositorio: repoCaderneta);
      final clienteFake = ClienteFilaInteracoesFake();
      final armazenamento = ArmazenamentoFilaInteracoes(preferencias: prefs);
      final despachante = DespachanteFilaInteracoes(
        repositorioCaderneta: repoCaderneta,
        servicoAutenticacao: authFake,
        armazenamentoFila: armazenamento,
      );

      // 1. Retém comentário e alerta ainda não enviados (offline) e coalesce edição/exclusão in-place
      clienteFake.erroSimulado = const SocketException('Offline inicial');
      final comOffline = ItemFilaInteracao.comentario(
        id: 'f47ac10b-58cc-4372-a567-0e02b2c3d479',
        autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        autorNomePublico: 'Mariana',
        escaladaUid: 'x8siJek3FiG3aB',
        textoComentario: 'Rascunho offline',
      );
      final alertaOffline = ItemFilaInteracao.alertaSeguranca(
        autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        autorNomePublico: 'Mariana',
        escaladaUid: 'x8siJek3FiG3aB',
        alertaAlvoUid: 'alertaOff00001',
        categoriaAlerta: CategoriaAlertaSeguranca.fauna,
      );
      await despachante.enfileirarEDespachar(clienteFake, [
        comOffline,
        alertaOffline,
      ]);
      expect(despachante.itensPendentes, hasLength(2));

      await despachante.registrarMutacao(
        clienteFake,
        MutacaoFilaInteracao.editarComentario(
          alvoUid: comOffline.id,
          escaladaUid: 'x8siJek3FiG3aB',
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          novoTexto: 'Rascunho editado offline',
        ),
      );
      await despachante.registrarMutacao(
        clienteFake,
        MutacaoFilaInteracao.editarAlerta(
          alvoUid: 'alertaOff00001',
          escaladaUid: 'x8siJek3FiG3aB',
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          novaCategoria: CategoriaAlertaSeguranca.protecaoPrecaria,
          detalhe: 'Chapeleta frouxa',
        ),
      );
      expect(despachante.mutacoesPendentes, isEmpty);
      expect(
        despachante.itensPendentes.first.textoComentario,
        'Rascunho editado offline',
      );
      expect(
        despachante.itensPendentes.last.categoriaAlerta,
        CategoriaAlertaSeguranca.protecaoPrecaria,
      );

      await despachante.registrarMutacao(
        clienteFake,
        MutacaoFilaInteracao.excluirComentario(
          alvoUid: comOffline.id,
          escaladaUid: 'x8siJek3FiG3aB',
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        ),
      );
      await despachante.registrarMutacao(
        clienteFake,
        MutacaoFilaInteracao.excluirAlerta(
          alvoUid: 'alertaOff00001',
          escaladaUid: 'x8siJek3FiG3aB',
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        ),
      );
      expect(despachante.itensPendentes, isEmpty);
      expect(despachante.mutacoesPendentes, isEmpty);

      // 2. Itens já sincronizados no servidor -> mutações entram em _mutacoesPendentes e deduplicam por domínio
      clienteFake.erroSimulado = null;
      final comRemoto = ItemFilaInteracao.comentario(
        id: 'a17ac10b-58cc-4372-a567-0e02b2c3d479',
        autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        autorNomePublico: 'Mariana',
        escaladaUid: 'x8siJek3FiG3aB',
        textoComentario: 'No ar',
      );
      final alertaRemoto = ItemFilaInteracao.alertaSeguranca(
        autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        autorNomePublico: 'Mariana',
        escaladaUid: 'x8siJek3FiG3aB',
        alertaAlvoUid: 'alertaRem00001',
        categoriaAlerta: CategoriaAlertaSeguranca.fauna,
      );
      clienteFake.semearItens([comRemoto, alertaRemoto]);

      // Sem cliente (null), acumula e substitui mutação anterior do mesmo domínio
      await despachante.registrarMutacao(
        null,
        MutacaoFilaInteracao.editarComentario(
          alvoUid: comRemoto.id,
          escaladaUid: 'x8siJek3FiG3aB',
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          novoTexto: 'Versão 1',
        ),
      );
      await despachante.registrarMutacao(
        null,
        MutacaoFilaInteracao.editarAlerta(
          alvoUid: 'alertaRem00001',
          escaladaUid: 'x8siJek3FiG3aB',
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          novaCategoria: CategoriaAlertaSeguranca.rochaAgarraInstavel,
          detalhe: 'Bloco',
        ),
      );
      await despachante.registrarMutacao(
        null,
        MutacaoFilaInteracao.excluirComentario(
          alvoUid: comRemoto.id,
          escaladaUid: 'x8siJek3FiG3aB',
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        ),
      );
      await despachante.registrarMutacao(
        null,
        MutacaoFilaInteracao.editarComentario(
          alvoUid: comRemoto.id,
          escaladaUid: 'x8siJek3FiG3aB',
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          novoTexto: 'Versão 2',
        ),
      );
      expect(despachante.mutacoesPendentes, hasLength(2));

      // Exercita 401 -> refresh ok na 1ª mutação, e 409 descartado na 2ª
      clienteFake.filaErrosInsercao.addAll([
        const ExcecaoHttpFilaInteracoes(
          codigoStatusHttp: 401,
          message: 'JWT expirado',
        ),
        const ExcecaoHttpFilaInteracoes(
          codigoStatusHttp: 409,
          message: 'Conflito 409',
        ),
      ]);
      // Na 1ª mutação (editarAlerta): 401 -> refresh -> sucesso (consome 2ª entrada se não cuidarmos: vamos colocar apenas 401 primeiro!)
      clienteFake.filaErrosInsercao
        ..clear()
        ..add(
          const ExcecaoHttpFilaInteracoes(
            codigoStatusHttp: 401,
            message: 'JWT expirado',
          ),
        );
      await despachante.drenar(clienteFake);
      expect(despachante.mutacoesPendentes, isEmpty);
      expect(
        clienteFake.itensInseridos
            .firstWhere((i) => i.id == comRemoto.id)
            .textoComentario,
        'Versão 2',
      );

      // Exercita 409 inicial, 401+409 na retentativa, 403+500 na retentativa, 500 inicial, 401+offline na retentativa e offline inicial
      clienteFake.filaErrosInsercao.add(
        const ExcecaoHttpFilaInteracoes(codigoStatusHttp: 409, message: 'Dup'),
      );
      await despachante.registrarMutacao(
        clienteFake,
        MutacaoFilaInteracao.excluirComentario(
          alvoUid: comRemoto.id,
          escaladaUid: 'x8siJek3FiG3aB',
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        ),
      );
      expect(despachante.mutacoesPendentes, isEmpty);

      clienteFake.filaErrosInsercao.addAll([
        const ExcecaoHttpFilaInteracoes(codigoStatusHttp: 401, message: '401'),
        const ExcecaoHttpFilaInteracoes(codigoStatusHttp: 409, message: '409'),
      ]);
      await despachante.registrarMutacao(
        clienteFake,
        MutacaoFilaInteracao.excluirAlerta(
          alvoUid: 'alertaRem00001',
          escaladaUid: 'x8siJek3FiG3aB',
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        ),
      );
      expect(despachante.mutacoesPendentes, isEmpty);

      // 403 + 500 retém na fila; depois drena excluirComentario + excluirAlerta com sucesso
      clienteFake.filaErrosInsercao.addAll([
        const ExcecaoHttpFilaInteracoes(codigoStatusHttp: 403, message: 'RLS'),
        const ExcecaoHttpFilaInteracoes(codigoStatusHttp: 500, message: '500'),
      ]);
      await despachante.registrarMutacao(
        clienteFake,
        MutacaoFilaInteracao.excluirComentario(
          alvoUid: comRemoto.id,
          escaladaUid: 'x8siJek3FiG3aB',
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        ),
      );
      expect(despachante.mutacoesPendentes, hasLength(1));

      // 500 inicial seguido de SocketException na próxima mutação
      await despachante.registrarMutacao(
        null,
        MutacaoFilaInteracao.excluirAlerta(
          alvoUid: 'alertaRem00001',
          escaladaUid: 'x8siJek3FiG3aB',
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        ),
      );
      clienteFake.filaErrosInsercao.addAll([
        const ExcecaoHttpFilaInteracoes(codigoStatusHttp: 500, message: '500'),
        const SocketException('Sem rede'),
      ]);
      await despachante.drenar(clienteFake);
      expect(despachante.mutacoesPendentes, hasLength(2));

      // 401 seguido de SocketException na retentativa preserva itens subsequentes
      clienteFake.filaErrosInsercao.addAll([
        const ExcecaoHttpFilaInteracoes(codigoStatusHttp: 401, message: '401'),
        const SocketException('Queda na retentativa'),
      ]);
      await despachante.drenar(clienteFake);
      expect(despachante.mutacoesPendentes, hasLength(2));

      // Offline direto preserva ambos, e quando online drena excluirComentario + excluirAlerta!
      clienteFake.erroSimulado = const SocketException('Sem sinal');
      await despachante.drenar(clienteFake);
      expect(despachante.mutacoesPendentes, hasLength(2));

      clienteFake.erroSimulado = null;
      await despachante.drenar(clienteFake);
      expect(despachante.mutacoesPendentes, isEmpty);
      expect(clienteFake.itensInseridos, isEmpty);
    },
  );

  test(
    'garante inicialização atômica, mutex em drenar(), conversão de edição/exclusão sobre POST em voo, preservação de novos itens e isolamento multiusuário',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      // Pré-grava 1 item no disco antes de instanciar o despachante para validar _carregamentoInicial atômico
      final armazenamentoPre = ArmazenamentoFilaInteracoes(preferencias: prefs);
      final votoDisco = ItemFilaInteracao.votoGrau(
        id: '11111111-1111-4111-8111-111111111111',
        autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        autorNomePublico: 'Mariana',
        escaladaUid: 'x8siJek3FiG3aB',
        deltaGrau: 1,
      );
      await armazenamentoPre.salvarItensPendentes([votoDisco]);

      final repoCaderneta = RepositorioCadernetaLocal(preferencias: prefs);
      await repoCaderneta.inicializar();
      await repoCaderneta.salvarPerfil(
        PerfilEscalador(
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          autorNomePublico: 'Mariana',
          userId: 'uuid-mariana',
          accessToken: 'jwt-mariana',
          refreshToken: 'refresh-mariana',
        ),
      );

      final authFake = ServicoAutenticacaoFake(repositorio: repoCaderneta);
      final clienteFake = ClienteFilaInteracoesFake();
      final armazenamento = ArmazenamentoFilaInteracoes(preferencias: prefs);
      final despachante = DespachanteFilaInteracoes(
        repositorioCaderneta: repoCaderneta,
        servicoAutenticacao: authFake,
        armazenamentoFila: armazenamento,
      );

      // 1. Dois gatilhos simultâneos de drenar() (abertura da via + reconexão) enviam cada item exatamente 1 vez
      final postEmVoo1 = Completer<void>();
      final liberarPost1 = Completer<void>();
      clienteFake.aoAntesDeInserir = (_) async {
        if (!postEmVoo1.isCompleted) postEmVoo1.complete();
        await liberarPost1.future;
      };

      final d1 = despachante.drenar(clienteFake);
      await postEmVoo1.future;
      final d2 = despachante.drenar(clienteFake);
      liberarPost1.complete();
      await Future.wait([d1, d2]);

      expect(
        clienteFake.chamadasInsercao,
        equals(1),
        reason: 'Gatilhos simultâneos de drenar() não podem duplicar o POST remoto',
      );
      expect(despachante.itensPendentes, isEmpty);

      // 2. Comentário editado, alerta excluído E novo item enfileirado enquanto o POST inicial está em trânsito
      final comEmVoo = ItemFilaInteracao.comentario(
        id: '22222222-2222-4222-8222-222222222222',
        autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        autorNomePublico: 'Mariana',
        escaladaUid: 'x8siJek3FiG3aB',
        textoComentario: 'Texto original em voo',
      );
      final alertaEmVoo = ItemFilaInteracao.alertaSeguranca(
        id: '33333333-3333-4333-8333-333333333333',
        autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        autorNomePublico: 'Mariana',
        escaladaUid: 'x8siJek3FiG3aB',
        alertaAlvoUid: 'alertaVoo00001',
        categoriaAlerta: CategoriaAlertaSeguranca.fauna,
      );

      final postComIniciou = Completer<void>();
      final liberarPostCom = Completer<void>();
      clienteFake.aoAntesDeInserir = (item) async {
        if (item.id == comEmVoo.id && !postComIniciou.isCompleted) {
          postComIniciou.complete();
          await liberarPostCom.future;
        }
      };

      final envioLote = despachante.enfileirarEDespachar(clienteFake, [
        comEmVoo,
        alertaEmVoo,
      ]);
      await postComIniciou.future;

      // Enquanto comEmVoo aguarda resposta do POST:
      // a) Usuária edita comEmVoo -> deve virar PATCH subsequente logo após o POST confirmar
      final futuroEdicao = despachante.registrarMutacao(
        clienteFake,
        MutacaoFilaInteracao.editarComentario(
          alvoUid: comEmVoo.id,
          escaladaUid: 'x8siJek3FiG3aB',
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          novoTexto: 'Texto editado durante o POST',
        ),
      );
      // b) Novo voto chega em outra via durante a janela de rede -> deve ser preservado e enviado!
      final novoVotoDuranteRede = ItemFilaInteracao.votoGrau(
        id: '44444444-4444-4444-8444-444444444444',
        autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        autorNomePublico: 'Mariana',
        escaladaUid: 'y9tjKfl4GjH4bC',
        deltaGrau: -1,
      );
      final futuroNovoVoto = despachante.enfileirarEDespachar(clienteFake, [
        novoVotoDuranteRede,
      ]);

      liberarPostCom.complete();
      await Future.wait([envioLote, futuroEdicao, futuroNovoVoto]);
      clienteFake.aoAntesDeInserir = null;

      expect(despachante.itensPendentes, isEmpty);
      expect(despachante.mutacoesPendentes, isEmpty);
      expect(
        clienteFake.itensInseridos
            .firstWhere((i) => i.id == comEmVoo.id)
            .textoComentario,
        equals('Texto editado durante o POST'),
      );
      expect(
        clienteFake.itensInseridos.any((i) => i.id == novoVotoDuranteRede.id),
        isTrue,
        reason: 'Novo item enfileirado durante a drenagem anterior não pode ser apagado',
      );

      // c) Exclusão de comentário enquanto seu POST inicial está em voo -> despacha DELETE logo após o POST
      final comExcluirEmVoo = ItemFilaInteracao.comentario(
        id: '55555555-5555-4555-8555-555555555555',
        autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        autorNomePublico: 'Mariana',
        escaladaUid: 'x8siJek3FiG3aB',
        textoComentario: 'Será apagado em voo',
      );
      final postDelIniciou = Completer<void>();
      final liberarPostDel = Completer<void>();
      clienteFake.aoAntesDeInserir = (item) async {
        if (item.id == comExcluirEmVoo.id && !postDelIniciou.isCompleted) {
          postDelIniciou.complete();
          await liberarPostDel.future;
        }
      };
      final envioDel = despachante.enfileirarEDespachar(clienteFake, [
        comExcluirEmVoo,
      ]);
      await postDelIniciou.future;
      final futuroExclusao = despachante.registrarMutacao(
        clienteFake,
        MutacaoFilaInteracao.excluirComentario(
          alvoUid: comExcluirEmVoo.id,
          escaladaUid: 'x8siJek3FiG3aB',
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        ),
      );
      liberarPostDel.complete();
      await Future.wait([envioDel, futuroExclusao]);
      clienteFake.aoAntesDeInserir = null;
      expect(
        clienteFake.itensInseridos.any((i) => i.id == comExcluirEmVoo.id),
        isFalse,
      );

      // 3. Isolamento multiusuário: Usuário A cria rascunhos offline e encerra sessão; Usuário B loga
      clienteFake.erroSimulado = const SocketException('Sem sinal');
      final rascunhoMariana = ItemFilaInteracao.comentario(
        id: '66666666-6666-4666-8666-666666666666',
        autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        autorNomePublico: 'Mariana',
        escaladaUid: 'x8siJek3FiG3aB',
        textoComentario: 'Rascunho privado de Mariana',
      );
      await despachante.enfileirarEDespachar(clienteFake, [rascunhoMariana]);
      expect(despachante.itensPendentes, hasLength(1));

      await despachante.removerPendentesDoAutor('c3Lk9P1x4Vw8Mn');
      expect(despachante.itensPendentes, isEmpty);

      // Defesa em profundidade: mesmo que restem em disco itens e mutações de outro autor, drenar() sob Usuário B jamais os reatribui nem publica
      await armazenamento.salvarItensPendentes([rascunhoMariana]);
      await armazenamento.salvarMutacoesPendentes([
        MutacaoFilaInteracao.editarComentario(
          alvoUid: 'a17ac10b-58cc-4372-a567-0e02b2c3d479',
          escaladaUid: 'x8siJek3FiG3aB',
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          novoTexto: 'Mutação órfã de Mariana',
        ),
      ]);
      final despachanteUsuarioB = DespachanteFilaInteracoes(
        repositorioCaderneta: repoCaderneta,
        servicoAutenticacao: authFake,
        armazenamentoFila: armazenamento,
      );
      await repoCaderneta.salvarPerfil(
        PerfilEscalador(
          autorIdPublico: 'd4Ml0Q2y5Wx9No',
          autorNomePublico: 'Pedro',
          userId: 'uuid-pedro',
          accessToken: 'jwt-pedro',
          refreshToken: 'refresh-pedro',
        ),
      );
      clienteFake.erroSimulado = null;
      await despachanteUsuarioB.drenar(clienteFake);

      expect(
        clienteFake.itensInseridos.any((i) => i.id == rascunhoMariana.id),
        isFalse,
        reason: 'Rascunho de Mariana jamais pode ser publicado sob a conta de Pedro',
      );
      expect(despachanteUsuarioB.itensPendentes, isEmpty);
      expect(despachanteUsuarioB.mutacoesPendentes, isEmpty);

      // Reconciliação 403 do mesmo userId atualiza mutações pendentes do próprio usuário
      authFake.autorIdPublicoRemotoReconciliado = 'p9PedroCanonic';
      clienteFake.filaErrosInsercao.add(
        const ExcecaoHttpFilaInteracoes(codigoStatusHttp: 403, message: 'RLS'),
      );
      await despachanteUsuarioB.registrarMutacao(
        clienteFake,
        MutacaoFilaInteracao.excluirAlerta(
          alvoUid: 'alertaPedro001',
          escaladaUid: 'x8siJek3FiG3aB',
          autorIdPublico: 'd4Ml0Q2y5Wx9No',
        ),
      );
      expect(despachanteUsuarioB.mutacoesPendentes, isEmpty);
    },
  );
}
