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
import 'package:frontend/services/comunidade/cliente_interacoes_comunidade_supabase.dart';
import 'package:frontend/services/comunidade/despachante_fila_interacoes.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../fakes/fabrica_servicos_reais_teste.dart';
import '../../fakes/cliente_interacoes_comunidade_supabase_fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const picoPadrao = 'serra_do_cipo';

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

      final auth = await criarAutenticacaoRealTeste(
        repositorio: repoCaderneta,
      );
      final clienteFake = ClienteInteracoesComunidadeFake();
      final armazenamento = ArmazenamentoFilaInteracoes(preferencias: prefs);
      final despachante = DespachanteFilaInteracoes(
        repositorioCaderneta: repoCaderneta,
        servicoAutenticacao: auth.servico,
        armazenamentoFila: armazenamento,
      );

      await despachante.drenar(clienteFake);
      expect(despachante.itensPendentes, isEmpty);

      // 1. Conflito 409 no envio inicial é descartado de forma idempotente
      clienteFake.filaErrosInsercao.add(
        const ExcecaoHttpInteracoesComunidade(
          codigoStatusHttp: 409,
          message: 'Conflito 23505 duplicado',
        ),
      );
      await despachante.enfileirarEDespachar(clienteFake, [
        ItemFilaInteracao.confirmacaoAlerta(
          picoId: picoPadrao,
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
        const ExcecaoHttpInteracoesComunidade(
          codigoStatusHttp: 401,
          message: 'JWT expirado',
        ),
        const ExcecaoHttpInteracoesComunidade(
          codigoStatusHttp: 409,
          message: 'Já registrado na retentativa',
        ),
      ]);
      await despachante.enfileirarEDespachar(clienteFake, [
        ItemFilaInteracao.confirmacaoAlerta(
          picoId: picoPadrao,
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          autorNomePublico: 'Mariana',
          escaladaUid: 'x8siJek3FiG3aB',
          alertaAlvoUid: 'alertaAbelha01',
          alertaAtivo: true,
        ),
      ]);
      expect(despachante.itensPendentes, isEmpty);

      // 3. Erro HTTP 500 retém o item problemático sem bloquear itens seguintes
      clienteFake.filaErrosInsercao.add(
        const ExcecaoHttpInteracoesComunidade(
          codigoStatusHttp: 500,
          message: 'Erro interno temporário',
        ),
      );
      await despachante.enfileirarEDespachar(clienteFake, [
        ItemFilaInteracao.votoGrau(
          picoId: picoPadrao,
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          autorNomePublico: 'Mariana',
          escaladaUid: 'x8siJek3FiG3aB',
          deltaGrau: 1,
        ),
        ItemFilaInteracao.alertaSeguranca(
          picoId: picoPadrao,
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          autorNomePublico: 'Mariana',
          escaladaUid: 'x8siJek3FiG3aB',
          alertaAlvoUid: 'alertaOk500001',
          categoriaAlerta: CategoriaAlertaSeguranca.fauna,
        ),
      ]);
      expect(despachante.itensPendentes, hasLength(1));
      expect(
        clienteFake.itensInseridos.any(
          (i) => i.alertaAlvoUid == 'alertaOk500001',
        ),
        isTrue,
      );

      // 4. Queda real de rede preserva a ordem dos itens subsequentes
      clienteFake.erroSimulado = const SocketException('Sem sinal');
      await despachante.enfileirarEDespachar(clienteFake, [
        ItemFilaInteracao.alertaSeguranca(
          picoId: picoPadrao,
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          autorNomePublico: 'Mariana',
          escaladaUid: 'x8siJek3FiG3aB',
          alertaAlvoUid: 'alertaRocha002',
          categoriaAlerta: CategoriaAlertaSeguranca.rochaAgarraInstavel,
        ),
        ItemFilaInteracao.votoGrau(
          picoId: picoPadrao,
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
    'promove inserções 2xx ao overlay otimista, substitui voto anterior da mesma via, força PATCH/DELETE real sobre itens já enviados e expurga por corteUtc',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repoCad = RepositorioCadernetaLocal(preferencias: prefs);
      await repoCad.inicializar();
      await repoCad.salvarPerfil(
        PerfilEscalador(
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          autorNomePublico: 'Mariana',
          userId: 'uuid-mariana',
          accessToken: 'jwt-mariana',
          refreshToken: 'refresh-mariana',
        ),
      );

      var agora = DateTime.utc(2026, 12, 24, 10, 1, 0);
      final auth = await criarAutenticacaoRealTeste(repositorio: repoCad);
      final clienteFake = ClienteInteracoesComunidadeFake();
      final armazenamento = ArmazenamentoFilaInteracoes(preferencias: prefs);
      final despachante = DespachanteFilaInteracoes(
        repositorioCaderneta: repoCad,
        servicoAutenticacao: auth.servico,
        armazenamentoFila: armazenamento,
        relogio: () => agora,
      );

      // 1. Envia comentário e voto com sucesso -> entram em itensOtimistasConfirmados com enviadoEm = 10:01
      final comentario = ItemFilaInteracao.comentario(
        id: 'f47ac10b-58cc-4372-a567-0e02b2c3d479',
        picoId: picoPadrao,
        autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        autorNomePublico: 'Mariana',
        escaladaUid: 'x8siJek3FiG3aB',
        textoComentario: 'Beta original',
      );
      await despachante.enfileirarEDespachar(clienteFake, [
        comentario,
        ItemFilaInteracao.votoGrau(
          picoId: picoPadrao,
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          autorNomePublico: 'Mariana',
          escaladaUid: 'x8siJek3FiG3aB',
          deltaGrau: 1,
        ),
      ]);
      expect(despachante.itensPendentes, isEmpty);
      expect(despachante.itensOtimistasConfirmados, hasLength(2));
      expect(
        despachante.itensOtimistasConfirmados.first.enviadoEm,
        DateTime.utc(2026, 12, 24, 10, 1, 0),
      );

      // 2. Novo voto na mesma via (após 401 -> refresh -> 2xx às 10:02) substitui o voto anterior no overlay
      agora = DateTime.utc(2026, 12, 24, 10, 2, 0);
      clienteFake.filaErrosInsercao.add(
        const ExcecaoHttpInteracoesComunidade(
          codigoStatusHttp: 401,
          message: 'JWT expirado',
        ),
      );
      await despachante.enfileirarEDespachar(clienteFake, [
        ItemFilaInteracao.votoGrau(
          picoId: picoPadrao,
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          autorNomePublico: 'Mariana',
          escaladaUid: 'x8siJek3FiG3aB',
          deltaGrau: -1,
        ),
      ]);
      final votosOverlay = despachante.itensOtimistasConfirmados
          .where((e) => e.item.tipo == TipoFilaInteracao.votoGrau)
          .toList();
      expect(votosOverlay, hasLength(1));
      expect(votosOverlay.single.item.deltaGrau, -1);
      expect(votosOverlay.single.enviadoEm, DateTime.utc(2026, 12, 24, 10, 2));

      // 3. Editar comentário que JÁ está em itensOtimistasConfirmados NÃO é absorvido:
      //    envia PATCH real no PostgREST e grava em mutacoesOtimistasConfirmadas com enviadoEm = 10:03!
      agora = DateTime.utc(2026, 12, 24, 10, 3, 0);
      await despachante.registrarMutacao(
        clienteFake,
        MutacaoFilaInteracao.editarComentario(
          alvoUid: comentario.id,
          picoId: picoPadrao,
          escaladaUid: 'x8siJek3FiG3aB',
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          novoTexto: 'Beta editada remotamente',
        ),
      );
      expect(despachante.mutacoesPendentes, isEmpty);
      expect(
        clienteFake.itensInseridos
            .firstWhere((i) => i.id == comentario.id)
            .textoComentario,
        'Beta editada remotamente',
      );
      expect(despachante.mutacoesOtimistasConfirmadas, hasLength(1));
      expect(
        despachante.mutacoesOtimistasConfirmadas.single.enviadoEm,
        DateTime.utc(2026, 12, 24, 10, 3, 0),
      );

      // 4. Reabertura a frio reidrata ambos os overlays e expurgarOtimismoAte(10:02) remove <= 10:02
      //    mantendo a mutação de 10:03 intacta (evita ressurreição em snapshot intermediário!)
      final despachanteReaberto = DespachanteFilaInteracoes(
        repositorioCaderneta: repoCad,
        servicoAutenticacao: auth.servico,
        armazenamentoFila: ArmazenamentoFilaInteracoes(preferencias: prefs),
        relogio: () => agora,
      );
      await despachanteReaberto.garantirCarregada();
      expect(despachanteReaberto.itensOtimistasConfirmados, hasLength(2));
      expect(despachanteReaberto.mutacoesOtimistasConfirmadas, hasLength(1));

      await despachanteReaberto.expurgarOtimismoAte(
        picoPadrao,
        DateTime.utc(2026, 12, 24, 10, 2, 0),
      );
      expect(despachanteReaberto.itensOtimistasConfirmados, isEmpty);
      expect(despachanteReaberto.mutacoesOtimistasConfirmadas, hasLength(1));

      await despachanteReaberto.expurgarOtimismoAte(
        picoPadrao,
        DateTime.utc(2026, 12, 24, 10, 10, 0),
      );
      expect(despachanteReaberto.mutacoesOtimistasConfirmadas, isEmpty);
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
      final auth = await criarAutenticacaoRealTeste(
        repositorio: repoCaderneta,
      );
      final clienteFake = ClienteInteracoesComunidadeFake();
      final armazenamento = ArmazenamentoFilaInteracoes(preferencias: prefs);
      final despachante = DespachanteFilaInteracoes(
        repositorioCaderneta: repoCaderneta,
        servicoAutenticacao: auth.servico,
        armazenamentoFila: armazenamento,
      );

      // 1. Retém comentário e alerta ainda não enviados (offline) e coalesce edição/exclusão in-place
      clienteFake.erroSimulado = const SocketException('Offline inicial');
      final comOffline = ItemFilaInteracao.comentario(
        id: 'f47ac10b-58cc-4372-a567-0e02b2c3d479',
        picoId: picoPadrao,
        autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        autorNomePublico: 'Mariana',
        escaladaUid: 'x8siJek3FiG3aB',
        textoComentario: 'Rascunho offline',
      );
      final alertaOffline = ItemFilaInteracao.alertaSeguranca(
        picoId: picoPadrao,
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
          picoId: picoPadrao,
          escaladaUid: 'x8siJek3FiG3aB',
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          novoTexto: 'Rascunho editado offline',
        ),
      );
      await despachante.registrarMutacao(
        clienteFake,
        MutacaoFilaInteracao.editarAlerta(
          alvoUid: 'alertaOff00001',
          picoId: picoPadrao,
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
          picoId: picoPadrao,
          escaladaUid: 'x8siJek3FiG3aB',
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        ),
      );
      await despachante.registrarMutacao(
        clienteFake,
        MutacaoFilaInteracao.excluirAlerta(
          alvoUid: 'alertaOff00001',
          picoId: picoPadrao,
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
        picoId: picoPadrao,
        autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        autorNomePublico: 'Mariana',
        escaladaUid: 'x8siJek3FiG3aB',
        textoComentario: 'No ar',
      );
      final alertaRemoto = ItemFilaInteracao.alertaSeguranca(
        picoId: picoPadrao,
        autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        autorNomePublico: 'Mariana',
        escaladaUid: 'x8siJek3FiG3aB',
        alertaAlvoUid: 'alertaRem00001',
        categoriaAlerta: CategoriaAlertaSeguranca.fauna,
      );
      clienteFake.semearItens([comRemoto, alertaRemoto]);

      await despachante.registrarMutacao(
        null,
        MutacaoFilaInteracao.editarComentario(
          alvoUid: comRemoto.id,
          picoId: picoPadrao,
          escaladaUid: 'x8siJek3FiG3aB',
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          novoTexto: 'Versão 1',
        ),
      );
      await despachante.registrarMutacao(
        null,
        MutacaoFilaInteracao.editarAlerta(
          alvoUid: 'alertaRem00001',
          picoId: picoPadrao,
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
          picoId: picoPadrao,
          escaladaUid: 'x8siJek3FiG3aB',
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        ),
      );
      await despachante.registrarMutacao(
        null,
        MutacaoFilaInteracao.editarComentario(
          alvoUid: comRemoto.id,
          picoId: picoPadrao,
          escaladaUid: 'x8siJek3FiG3aB',
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          novoTexto: 'Versão 2',
        ),
      );
      expect(despachante.mutacoesPendentes, hasLength(2));

      clienteFake.filaErrosInsercao.add(
        const ExcecaoHttpInteracoesComunidade(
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
      expect(despachante.mutacoesOtimistasConfirmadas, hasLength(2));

      // Exercita 409 inicial, 401+409 na retentativa, 403+500 na retentativa, 500 inicial, 401+offline e offline direto
      clienteFake.filaErrosInsercao.add(
        const ExcecaoHttpInteracoesComunidade(
          codigoStatusHttp: 409,
          message: 'Dup',
        ),
      );
      await despachante.registrarMutacao(
        clienteFake,
        MutacaoFilaInteracao.excluirComentario(
          alvoUid: comRemoto.id,
          picoId: picoPadrao,
          escaladaUid: 'x8siJek3FiG3aB',
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        ),
      );
      expect(despachante.mutacoesPendentes, isEmpty);

      clienteFake.filaErrosInsercao.addAll([
        const ExcecaoHttpInteracoesComunidade(
          codigoStatusHttp: 401,
          message: '401',
        ),
        const ExcecaoHttpInteracoesComunidade(
          codigoStatusHttp: 409,
          message: '409',
        ),
      ]);
      await despachante.registrarMutacao(
        clienteFake,
        MutacaoFilaInteracao.excluirAlerta(
          alvoUid: 'alertaRem00001',
          picoId: picoPadrao,
          escaladaUid: 'x8siJek3FiG3aB',
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        ),
      );
      expect(despachante.mutacoesPendentes, isEmpty);

      clienteFake.filaErrosInsercao.addAll([
        const ExcecaoHttpInteracoesComunidade(
          codigoStatusHttp: 403,
          message: 'RLS',
        ),
        const ExcecaoHttpInteracoesComunidade(
          codigoStatusHttp: 500,
          message: '500',
        ),
      ]);
      await despachante.registrarMutacao(
        clienteFake,
        MutacaoFilaInteracao.excluirComentario(
          alvoUid: comRemoto.id,
          picoId: picoPadrao,
          escaladaUid: 'x8siJek3FiG3aB',
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        ),
      );
      expect(despachante.mutacoesPendentes, hasLength(1));

      await despachante.registrarMutacao(
        null,
        MutacaoFilaInteracao.excluirAlerta(
          alvoUid: 'alertaRem00001',
          picoId: picoPadrao,
          escaladaUid: 'x8siJek3FiG3aB',
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        ),
      );
      clienteFake.filaErrosInsercao.addAll([
        const ExcecaoHttpInteracoesComunidade(
          codigoStatusHttp: 500,
          message: '500',
        ),
        const SocketException('Sem rede'),
      ]);
      await despachante.drenar(clienteFake);
      expect(despachante.mutacoesPendentes, hasLength(2));

      clienteFake.filaErrosInsercao.addAll([
        const ExcecaoHttpInteracoesComunidade(
          codigoStatusHttp: 401,
          message: '401',
        ),
        const SocketException('Queda na retentativa'),
      ]);
      await despachante.drenar(clienteFake);
      expect(despachante.mutacoesPendentes, hasLength(2));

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
        picoId: picoPadrao,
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

      final auth = await criarAutenticacaoRealTeste(
        repositorio: repoCaderneta,
      );
      final clienteFake = ClienteInteracoesComunidadeFake();
      final armazenamento = ArmazenamentoFilaInteracoes(preferencias: prefs);
      final despachante = DespachanteFilaInteracoes(
        repositorioCaderneta: repoCaderneta,
        servicoAutenticacao: auth.servico,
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
        picoId: picoPadrao,
        autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        autorNomePublico: 'Mariana',
        escaladaUid: 'x8siJek3FiG3aB',
        textoComentario: 'Texto original em voo',
      );
      final alertaEmVoo = ItemFilaInteracao.alertaSeguranca(
        id: '33333333-3333-4333-8333-333333333333',
        picoId: picoPadrao,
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
          picoId: picoPadrao,
          escaladaUid: 'x8siJek3FiG3aB',
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          novoTexto: 'Texto editado durante o POST',
        ),
      );
      // b) Novo voto chega em outra via durante a janela de rede -> deve ser preservado e enviado!
      final novoVotoDuranteRede = ItemFilaInteracao.votoGrau(
        id: '44444444-4444-4444-8444-444444444444',
        picoId: picoPadrao,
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
        picoId: picoPadrao,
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
          picoId: picoPadrao,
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
        picoId: picoPadrao,
        autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        autorNomePublico: 'Mariana',
        escaladaUid: 'x8siJek3FiG3aB',
        textoComentario: 'Rascunho privado de Mariana',
      );
      await despachante.enfileirarEDespachar(clienteFake, [rascunhoMariana]);
      expect(despachante.itensPendentes, hasLength(1));

      await despachante.removerPendentesDoAutor('c3Lk9P1x4Vw8Mn');
      expect(despachante.itensPendentes, isEmpty);
      expect(despachante.itensOtimistasConfirmados, isEmpty);
      expect(despachante.mutacoesOtimistasConfirmadas, isEmpty);

      // Defesa em profundidade: mesmo que restem em disco itens e mutações de outro autor, drenar() sob Usuário B jamais os reatribui nem publica
      await armazenamento.salvarItensPendentes([rascunhoMariana]);
      await armazenamento.salvarMutacoesPendentes([
        MutacaoFilaInteracao.editarComentario(
          alvoUid: 'a17ac10b-58cc-4372-a567-0e02b2c3d479',
          picoId: picoPadrao,
          escaladaUid: 'x8siJek3FiG3aB',
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          novoTexto: 'Mutação órfã de Mariana',
        ),
      ]);
      final despachanteUsuarioB = DespachanteFilaInteracoes(
        repositorioCaderneta: repoCaderneta,
        servicoAutenticacao: auth.servico,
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
      auth.backend.userIdRemoto = 'uuid-pedro';
      auth.backend.autorIdPublicoRemoto = 'p9PedroCanonic';
      clienteFake.filaErrosInsercao.add(
        const ExcecaoHttpInteracoesComunidade(
          codigoStatusHttp: 403,
          message: 'RLS',
        ),
      );
      await despachanteUsuarioB.registrarMutacao(
        clienteFake,
        MutacaoFilaInteracao.excluirAlerta(
          alvoUid: 'alertaPedro001',
          picoId: picoPadrao,
          escaladaUid: 'x8siJek3FiG3aB',
          autorIdPublico: 'd4Ml0Q2y5Wx9No',
        ),
      );
      expect(despachanteUsuarioB.mutacoesPendentes, isEmpty);
    },
  );

  test(
    'não drena fila em carência, interrompe drenagem em 403 de carência sem Sentry e limpa tudo em limparDadosContaLocal',
    () async {
      AppLogger.resetForTesting();
      addTearDown(AppLogger.resetForTesting);
      final errosSentry = <String>[];
      AppLogger.instance.aoRegistrarErroOuCrash =
          (erro, st, msg, {required fatal}) => errosSentry.add(msg);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repoCad = RepositorioCadernetaLocal(preferencias: prefs);
      await repoCad.inicializar();
      await repoCad.salvarPerfil(
        PerfilEscalador(
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          autorNomePublico: 'Mariana',
          userId: 'uuid-carencia-fila',
          accessToken: 'jwt-inicial',
          exclusaoAgendadaEm: DateTime.utc(2026, 12, 31, 4, 15),
        ),
      );

      final auth = await criarAutenticacaoRealTeste(repositorio: repoCad);
      final armazenamento = ArmazenamentoFilaInteracoes(preferencias: prefs);
      final despachante = DespachanteFilaInteracoes(
        repositorioCaderneta: repoCad,
        servicoAutenticacao: auth.servico,
        armazenamentoFila: armazenamento,
      );
      final clienteFake = ClienteInteracoesComunidadeFake();

      final item = ItemFilaInteracao.votoGrau(
        picoId: picoPadrao,
        autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        autorNomePublico: 'Mariana',
        escaladaUid: 'x8siJek3FiG3aB',
        deltaGrau: 1,
      );
      await despachante.enfileirarEDespachar(clienteFake, [item]);
      expect(clienteFake.itensInseridos, isEmpty);
      expect(despachante.itensPendentes, hasLength(1));

      await repoCad.salvarPerfil(
        repoCad.obterPerfil().copyWith(limparExclusaoAgendadaEm: true),
      );
      auth.backend.exclusaoAgendadaEm = DateTime.utc(2026, 12, 31, 4, 15);
      clienteFake.filaErrosInsercao.add(
        const ExcecaoHttpInteracoesComunidade(
          codigoStatusHttp: 403,
          message: 'RLS',
        ),
      );
      await despachante.drenar(clienteFake);
      expect(errosSentry, isEmpty);
      expect(despachante.itensPendentes, hasLength(1));

      await repoCad.salvarPerfil(
        repoCad.obterPerfil().copyWith(limparExclusaoAgendadaEm: true),
      );
      await despachante.limparDadosContaLocal();
      expect(despachante.itensPendentes, isEmpty);
      expect(despachante.mutacoesPendentes, isEmpty);
      expect(despachante.itensOtimistasConfirmados, isEmpty);
      expect(despachante.mutacoesOtimistasConfirmadas, isEmpty);

      await despachante.registrarMutacao(
        null,
        MutacaoFilaInteracao.excluirComentario(
          alvoUid: 'f47ac10b-58cc-4372-a567-0e02b2c3d479',
          picoId: picoPadrao,
          escaladaUid: 'x8siJek3FiG3aB',
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
        ),
      );
      clienteFake.filaErrosInsercao.add(
        const ExcecaoHttpInteracoesComunidade(
          codigoStatusHttp: 403,
          message: 'RLS',
        ),
      );
      await despachante.drenar(clienteFake);
      expect(errosSentry, isEmpty);
      expect(despachante.mutacoesPendentes, hasLength(1));

      await despachante.limparDadosContaLocal();
      expect(despachante.mutacoesPendentes, isEmpty);
    },
  );

  test(
    'preserva isolamento na coalescência offline entre votos de vias distintas, comentários e mutações de alvos/autores diferentes',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repoCad = RepositorioCadernetaLocal(preferencias: prefs);
      await repoCad.inicializar();
      await repoCad.salvarPerfil(
        PerfilEscalador(
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          autorNomePublico: 'Mariana',
          userId: 'uuid-mariana',
          accessToken: 'jwt-mariana',
          refreshToken: 'refresh-mariana',
        ),
      );

      final auth = await criarAutenticacaoRealTeste(repositorio: repoCad);
      final armazenamento = ArmazenamentoFilaInteracoes(preferencias: prefs);
      final despachante = DespachanteFilaInteracoes(
        repositorioCaderneta: repoCad,
        servicoAutenticacao: auth.servico,
        armazenamentoFila: armazenamento,
      );
      final clienteOffline = ClienteInteracoesComunidadeFake()
        ..erroSimulado = const SocketException('Sem sinal');

      const viaA = 'x8siJek3FiG3aB';
      const viaB = 'y9tjKfl4GjH4bC';
      const idComentViaA = '77777777-7777-4777-8777-777777777777';
      const idComentOutroAutor = '88888888-8888-4888-8888-888888888888';
      const idComentRemoto2 = '99999999-9999-4999-8999-999999999999';

      // 1. Voto na via A + comentário na via A + voto na via B devem coexistir na fila
      await despachante.enfileirarEDespachar(clienteOffline, [
        ItemFilaInteracao.votoGrau(
          picoId: picoPadrao,
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          autorNomePublico: 'Mariana',
          escaladaUid: viaA,
          deltaGrau: 1,
        ),
        ItemFilaInteracao.comentario(
          id: idComentViaA,
          picoId: picoPadrao,
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          autorNomePublico: 'Mariana',
          escaladaUid: viaA,
          textoComentario: 'Beta inicial',
        ),
        ItemFilaInteracao.comentario(
          id: idComentOutroAutor,
          picoId: picoPadrao,
          autorIdPublico: 'outroAutor1234',
          autorNomePublico: 'Pedro',
          escaladaUid: viaA,
          textoComentario: 'Beta de Pedro',
        ),
        ItemFilaInteracao.alertaSeguranca(
          picoId: picoPadrao,
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          autorNomePublico: 'Mariana',
          escaladaUid: viaA,
          alertaAlvoUid: 'alertaViaA0001',
          categoriaAlerta: CategoriaAlertaSeguranca.fauna,
        ),
      ]);
      expect(despachante.itensPendentes, hasLength(4));

      // Novo voto na via B e novo comentário na via A NÃO podem apagar voto pendente da via A
      await despachante.enfileirarEDespachar(clienteOffline, [
        ItemFilaInteracao.votoGrau(
          picoId: picoPadrao,
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          autorNomePublico: 'Mariana',
          escaladaUid: viaB,
          deltaGrau: -1,
        ),
        ItemFilaInteracao.comentario(
          id: '66666666-6666-4666-8666-666666666666',
          picoId: picoPadrao,
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          autorNomePublico: 'Mariana',
          escaladaUid: viaA,
          textoComentario: 'Segundo beta sem apagar voto',
        ),
      ]);
      expect(despachante.itensPendentes, hasLength(6));
      expect(
        despachante.itensPendentes.any(
          (i) => i.tipo == TipoFilaInteracao.votoGrau && i.escaladaUid == viaA,
        ),
        isTrue,
      );

      // 2. Mutação de comentário para alvo inexistente ou de outro autor NÃO absorve item errado da fila
      await despachante.registrarMutacao(
        null,
        MutacaoFilaInteracao.editarComentario(
          alvoUid: idComentOutroAutor,
          picoId: picoPadrao,
          escaladaUid: viaA,
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          novoTexto: 'Tentativa outro autor',
        ),
      );
      expect(
        despachante.itensPendentes
            .firstWhere((i) => i.id == idComentOutroAutor)
            .textoComentario,
        'Beta de Pedro',
      );
      expect(despachante.mutacoesPendentes, hasLength(1));

      // 3. Mutações pendentes de alvos distintos no mesmo domínio coexistem sem sobrescrever umas às outras
      await despachante.registrarMutacao(
        null,
        MutacaoFilaInteracao.editarComentario(
          alvoUid: idComentRemoto2,
          picoId: picoPadrao,
          escaladaUid: viaB,
          autorIdPublico: 'c3Lk9P1x4Vw8Mn',
          novoTexto: 'Edição independente',
        ),
      );
      expect(despachante.mutacoesPendentes, hasLength(2));
    },
  );
}
