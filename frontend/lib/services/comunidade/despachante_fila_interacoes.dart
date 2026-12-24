// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import '../../data/modelos/item_fila_interacao.dart';
import '../../data/modelos/mutacao_fila_interacao.dart';
import '../../data/modelos/perfil_escalador.dart';
import '../../utils/gerador_uid.dart';
import '../autenticacao/servico_autenticacao.dart';
import '../caderneta/repositorio_caderneta.dart';
import '../firebase/app_logger.dart';
import 'armazenamento_fila_interacoes.dart';
import 'cliente_interacoes_comunidade_supabase.dart';

/// Orquestra a fila persistente de envio offline (*outbox*) e o overlay otimista confirmado
/// para `public.interacoes_comunidade`, coalescendo apenas mutações sobre itens ainda retidos
/// localmente e reconciliando sessão/perfil em `401`/`403`.
class DespachanteFilaInteracoes {
  final RepositorioCaderneta _repositorioCaderneta;
  final ServicoAutenticacao _servicoAutenticacao;
  final ArmazenamentoFilaInteracoes _armazenamentoFila;
  final DateTime Function() _relogio;

  final List<ItemFilaInteracao> _filaPendente = [];
  final List<MutacaoFilaInteracao> _mutacoesPendentes = [];
  final List<ItemOtimistaConfirmado> _itensOtimistasConfirmados = [];
  final List<MutacaoOtimistaConfirmada> _mutacoesOtimistasConfirmadas = [];
  bool _carregada = false;

  /// Cria uma instância de [DespachanteFilaInteracoes].
  DespachanteFilaInteracoes({
    required RepositorioCaderneta repositorioCaderneta,
    required ServicoAutenticacao servicoAutenticacao,
    required ArmazenamentoFilaInteracoes armazenamentoFila,
    DateTime Function()? relogio,
  }) : _repositorioCaderneta = repositorioCaderneta,
       _servicoAutenticacao = servicoAutenticacao,
       _armazenamentoFila = armazenamentoFila,
       _relogio = relogio ?? (() => DateTime.now().toUtc());

  /// Itens de criação atualmente retidos na fila offline aguardando conectividade ou sessão válida.
  List<ItemFilaInteracao> get itensPendentes =>
      List.unmodifiable(_filaPendente);

  /// Mutações de edição/exclusão atualmente retidas na fila offline.
  List<MutacaoFilaInteracao> get mutacoesPendentes =>
      List.unmodifiable(_mutacoesPendentes);

  /// Inserções já confirmadas (`2xx`) no Supabase mantidas em overlay até o próximo snapshot do R2.
  List<ItemOtimistaConfirmado> get itensOtimistasConfirmados =>
      List.unmodifiable(_itensOtimistasConfirmados);

  /// Mutações (`PATCH`/`DELETE`) já confirmadas (`2xx`) no Supabase mantidas em overlay até o R2.
  List<MutacaoOtimistaConfirmada> get mutacoesOtimistasConfirmadas =>
      List.unmodifiable(_mutacoesOtimistasConfirmadas);

  /// Garante a hidratação inicial da fila offline e do overlay otimista a partir do disco.
  Future<void> garantirCarregada() async {
    if (_carregada) return;
    _carregada = true;
    _filaPendente
      ..clear()
      ..addAll(await _armazenamentoFila.carregarItensPendentes());
    _mutacoesPendentes
      ..clear()
      ..addAll(await _armazenamentoFila.carregarMutacoesPendentes());
    _itensOtimistasConfirmados
      ..clear()
      ..addAll(await _armazenamentoFila.carregarItensOtimistasConfirmados());
    _mutacoesOtimistasConfirmadas
      ..clear()
      ..addAll(await _armazenamentoFila.carregarMutacoesOtimistasConfirmadas());
  }

  /// Expurga entradas do overlay otimista de [picoId] já refletidas no snapshot da borda (`<= corteUtc`).
  Future<void> expurgarOtimismoAte(String picoId, DateTime corteUtc) async {
    await garantirCarregada();
    final atualizado = await _armazenamentoFila.expurgarOtimismoAte(
      picoId,
      corteUtc,
    );
    _itensOtimistasConfirmados
      ..clear()
      ..addAll(atualizado.itens);
    _mutacoesOtimistasConfirmadas
      ..clear()
      ..addAll(atualizado.mutacoes);
  }

  /// Adiciona [novosItens] à fila (substituindo voto anterior da mesma via) e drena em [cliente].
  Future<void> enfileirarEDespachar(
    ClienteInteracoesComunidade cliente,
    List<ItemFilaInteracao> novosItens,
  ) async {
    await garantirCarregada();
    for (final novo in novosItens) {
      if (novo.tipo == TipoFilaInteracao.votoGrau) {
        _filaPendente.removeWhere(
          (p) =>
              p.tipo == TipoFilaInteracao.votoGrau &&
              p.escaladaUid == novo.escaladaUid,
        );
      }
    }
    _filaPendente.addAll(novosItens);
    await drenar(cliente);
  }

  /// Registra uma edição ou exclusão: coalesce em memória **somente** se o item alvo ainda estiver
  /// em [_filaPendente] (nunca enviado ao PostgREST). Se já foi enviado (inclusive quando presente
  /// em [_itensOtimistasConfirmados]), enfileira em [_mutacoesPendentes] e dispara `PATCH`/`DELETE`
  /// real no Supabase quando `cliente` estiver disponível.
  Future<void> registrarMutacao(
    ClienteInteracoesComunidade? cliente,
    MutacaoFilaInteracao mutacao,
  ) async {
    await garantirCarregada();
    if (_absorverMutacaoEmItemAindaNaoEnviado(mutacao)) {
      await _armazenamentoFila.salvarItensPendentes(_filaPendente);
      return;
    }

    _mutacoesPendentes.removeWhere(
      (p) =>
          p.alvoUid == mutacao.alvoUid &&
          _pertenceAoMesmoDominio(p.tipo, mutacao.tipo),
    );
    _mutacoesPendentes.add(mutacao);
    await _armazenamentoFila.salvarMutacoesPendentes(_mutacoesPendentes);

    if (cliente != null) {
      await drenar(cliente);
    }
  }

  bool _absorverMutacaoEmItemAindaNaoEnviado(MutacaoFilaInteracao mutacao) {
    switch (mutacao.tipo) {
      case TipoMutacaoFilaInteracao.editarComentario:
        final idx = _filaPendente.indexWhere(
          (p) =>
              p.tipo == TipoFilaInteracao.comentario &&
              p.id == mutacao.alvoUid &&
              p.autorIdPublico == mutacao.autorIdPublico,
        );
        if (idx < 0) return false;
        _filaPendente[idx] = _filaPendente[idx].comTextoComentario(
          mutacao.novoTexto!,
        );
        return true;
      case TipoMutacaoFilaInteracao.excluirComentario:
        final antes = _filaPendente.length;
        _filaPendente.removeWhere(
          (p) =>
              p.tipo == TipoFilaInteracao.comentario &&
              p.id == mutacao.alvoUid &&
              p.autorIdPublico == mutacao.autorIdPublico,
        );
        return _filaPendente.length != antes;
      case TipoMutacaoFilaInteracao.editarAlerta:
        final idx = _filaPendente.indexWhere(
          (p) =>
              p.tipo == TipoFilaInteracao.alertaSeguranca &&
              p.alertaAlvoUid == mutacao.alvoUid &&
              p.autorIdPublico == mutacao.autorIdPublico,
        );
        if (idx < 0) return false;
        _filaPendente[idx] = _filaPendente[idx].comEdicaoAlerta(
          categoria: mutacao.novaCategoria!,
          detalhe: mutacao.novoTexto,
        );
        return true;
      case TipoMutacaoFilaInteracao.excluirAlerta:
        final antes = _filaPendente.length;
        _filaPendente.removeWhere(
          (p) =>
              p.tipo == TipoFilaInteracao.alertaSeguranca &&
              p.alertaAlvoUid == mutacao.alvoUid &&
              p.autorIdPublico == mutacao.autorIdPublico,
        );
        return _filaPendente.length != antes;
    }
  }

  static bool _pertenceAoMesmoDominio(
    TipoMutacaoFilaInteracao a,
    TipoMutacaoFilaInteracao b,
  ) {
    final aEhComentario =
        a == TipoMutacaoFilaInteracao.editarComentario ||
        a == TipoMutacaoFilaInteracao.excluirComentario;
    final bEhComentario =
        b == TipoMutacaoFilaInteracao.editarComentario ||
        b == TipoMutacaoFilaInteracao.excluirComentario;
    return aEhComentario == bEhComentario;
  }

  void _registrarItemOtimistaConfirmado(ItemFilaInteracao item) {
    if (item.tipo == TipoFilaInteracao.votoGrau) {
      _itensOtimistasConfirmados.removeWhere(
        (e) =>
            e.item.tipo == TipoFilaInteracao.votoGrau &&
            e.item.escaladaUid == item.escaladaUid,
      );
    } else if (item.tipo == TipoFilaInteracao.comentario) {
      _itensOtimistasConfirmados.removeWhere(
        (e) =>
            e.item.tipo == TipoFilaInteracao.comentario && e.item.id == item.id,
      );
    }
    _itensOtimistasConfirmados.add(
      ItemOtimistaConfirmado(item: item, enviadoEm: _relogio().toUtc()),
    );
  }

  void _registrarMutacaoOtimistaConfirmada(MutacaoFilaInteracao mutacao) {
    _mutacoesOtimistasConfirmadas.removeWhere(
      (e) =>
          e.mutacao.alvoUid == mutacao.alvoUid &&
          _pertenceAoMesmoDominio(e.mutacao.tipo, mutacao.tipo),
    );
    _mutacoesOtimistasConfirmadas.add(
      MutacaoOtimistaConfirmada(
        mutacao: mutacao,
        enviadoEm: _relogio().toUtc(),
      ),
    );
  }

  /// Limpa integralmente a fila pendente, mutações pendentes, overlay otimista e cache da conta.
  Future<void> limparDadosContaLocal() async {
    _filaPendente.clear();
    _mutacoesPendentes.clear();
    _itensOtimistasConfirmados.clear();
    _mutacoesOtimistasConfirmadas.clear();
    _carregada = false;
    await _armazenamentoFila.limparTodosDadosConta();
  }

  /// Envia os itens e mutações pendentes para [cliente] com token JWT e reconciliação automática.
  Future<void> drenar(ClienteInteracoesComunidade cliente) async {
    await garantirCarregada();
    if (_filaPendente.isEmpty && _mutacoesPendentes.isEmpty) return;

    var perfilAtual = await _prepararPerfilAutenticado();
    if (perfilAtual.estaEmCarenciaExclusao) return;

    if (_filaPendente.isNotEmpty) {
      perfilAtual = await _drenarInsercoes(cliente, perfilAtual);
      if (perfilAtual.estaEmCarenciaExclusao) return;
    }
    if (_mutacoesPendentes.isNotEmpty) {
      await _drenarMutacoes(cliente, perfilAtual);
    }
  }

  Future<PerfilEscalador> _prepararPerfilAutenticado() async {
    var perfilAtual = _repositorioCaderneta.obterPerfil();
    if (perfilAtual.estaAutenticado && perfilAtual.accessToken == null) {
      try {
        perfilAtual = await _servicoAutenticacao
            .garantirSessaoEPerfilSincronizados();
      } catch (e, stackTrace) {
        registrarFalhaRede(
          'Não foi possível preparar sessão autenticada antes do envio comunitário',
          e,
          stackTrace,
        );
      }
    }
    return perfilAtual;
  }

  Future<PerfilEscalador> _drenarInsercoes(
    ClienteInteracoesComunidade cliente,
    PerfilEscalador perfilInicial,
  ) async {
    var perfilAtual = perfilInicial;
    final restantes = <ItemFilaInteracao>[];
    var alterouOverlay = false;

    for (var i = 0; i < _filaPendente.length; i++) {
      var item = _filaPendente[i];
      if (perfilAtual.estaAutenticado && validarUid(perfilAtual.autorIdPublico)) {
        item = item.comAutor(
          autorIdPublico: perfilAtual.autorIdPublico,
          autorNomePublico: perfilAtual.autorNomePublico,
        );
      }

      try {
        await cliente.inserirInteracao(
          item,
          accessToken: perfilAtual.accessToken,
        );
        _registrarItemOtimistaConfirmado(item);
        alterouOverlay = true;
      } catch (erroInicial, stackInicial) {
        if (_ehConflitoDuplicado(erroInicial)) continue;
        if (perfilAtual.estaAutenticado && _ehFalhaSessaoOuRls(erroInicial)) {
          try {
            final eh401 =
                (erroInicial as ExcecaoComStatusHttp).codigoStatusHttp == 401;
            perfilAtual = await _servicoAutenticacao
                .garantirSessaoEPerfilSincronizados(
                  forcarRenovacaoToken: eh401,
                );
            if (!perfilAtual.estaAutenticado ||
                perfilAtual.estaEmCarenciaExclusao) {
              AppLogger.instance.logAviso(
                'Drenagem de interações interrompida após reconciliação '
                '(conta desautenticada ou em carência de exclusão).',
              );
              restantes
                ..add(item)
                ..addAll(_filaPendente.sublist(i + 1));
              break;
            }
            item = item.comAutor(
              autorIdPublico: perfilAtual.autorIdPublico,
              autorNomePublico: perfilAtual.autorNomePublico,
            );
            await cliente.inserirInteracao(
              item,
              accessToken: perfilAtual.accessToken,
            );
            _registrarItemOtimistaConfirmado(item);
            alterouOverlay = true;
            continue;
          } catch (erroRetentativa, stackRetentativa) {
            if (_ehConflitoDuplicado(erroRetentativa)) continue;
            registrarFalhaRede(
              'Interação retida após reconciliar sessão/perfil (${item.tipo.codigoBanco})',
              erroRetentativa,
              stackRetentativa,
            );
            restantes.add(item);
            if (AppLogger.isFalhaConexaoOuTimeout(erroRetentativa)) {
              restantes.addAll(_filaPendente.sublist(i + 1));
              break;
            }
            continue;
          }
        }

        registrarFalhaRede(
          'Interação retida na fila offline (${item.tipo.codigoBanco})',
          erroInicial,
          stackInicial,
        );
        if (AppLogger.isFalhaConexaoOuTimeout(erroInicial)) {
          restantes
            ..add(item)
            ..addAll(_filaPendente.sublist(i + 1));
          break;
        }
        restantes.add(item);
      }
    }

    _filaPendente
      ..clear()
      ..addAll(restantes);
    await _armazenamentoFila.salvarItensPendentes(_filaPendente);
    if (alterouOverlay) {
      await _armazenamentoFila.salvarItensOtimistasConfirmados(
        _itensOtimistasConfirmados,
      );
    }
    return perfilAtual;
  }

  Future<void> _drenarMutacoes(
    ClienteInteracoesComunidade cliente,
    PerfilEscalador perfilInicial,
  ) async {
    var perfilAtual = perfilInicial;
    final restantes = <MutacaoFilaInteracao>[];
    var alterouOverlay = false;

    for (var i = 0; i < _mutacoesPendentes.length; i++) {
      var mut = _mutacoesPendentes[i];
      if (perfilAtual.estaAutenticado && validarUid(perfilAtual.autorIdPublico)) {
        mut = mut.comAutor(perfilAtual.autorIdPublico);
      }

      try {
        await _executarMutacaoRemota(cliente, mut, perfilAtual.accessToken);
        _registrarMutacaoOtimistaConfirmada(mut);
        alterouOverlay = true;
      } catch (erroInicial, stackInicial) {
        if (_ehConflitoDuplicado(erroInicial)) continue;
        if (perfilAtual.estaAutenticado && _ehFalhaSessaoOuRls(erroInicial)) {
          try {
            final eh401 =
                (erroInicial as ExcecaoComStatusHttp).codigoStatusHttp == 401;
            perfilAtual = await _servicoAutenticacao
                .garantirSessaoEPerfilSincronizados(
                  forcarRenovacaoToken: eh401,
                );
            if (!perfilAtual.estaAutenticado ||
                perfilAtual.estaEmCarenciaExclusao) {
              AppLogger.instance.logAviso(
                'Drenagem de mutações interrompida após reconciliação '
                '(conta desautenticada ou em carência de exclusão).',
              );
              restantes
                ..add(mut)
                ..addAll(_mutacoesPendentes.sublist(i + 1));
              break;
            }
            mut = mut.comAutor(perfilAtual.autorIdPublico);
            await _executarMutacaoRemota(cliente, mut, perfilAtual.accessToken);
            _registrarMutacaoOtimistaConfirmada(mut);
            alterouOverlay = true;
            continue;
          } catch (erroRetentativa, stackRetentativa) {
            if (_ehConflitoDuplicado(erroRetentativa)) continue;
            registrarFalhaRede(
              'Mutação retida após reconciliar sessão (${mut.tipo.codigo})',
              erroRetentativa,
              stackRetentativa,
            );
            restantes.add(mut);
            if (AppLogger.isFalhaConexaoOuTimeout(erroRetentativa)) {
              restantes.addAll(_mutacoesPendentes.sublist(i + 1));
              break;
            }
            continue;
          }
        }

        registrarFalhaRede(
          'Mutação retida na fila offline (${mut.tipo.codigo})',
          erroInicial,
          stackInicial,
        );
        if (AppLogger.isFalhaConexaoOuTimeout(erroInicial)) {
          restantes
            ..add(mut)
            ..addAll(_mutacoesPendentes.sublist(i + 1));
          break;
        }
        restantes.add(mut);
      }
    }

    _mutacoesPendentes
      ..clear()
      ..addAll(restantes);
    await _armazenamentoFila.salvarMutacoesPendentes(_mutacoesPendentes);
    if (alterouOverlay) {
      await _armazenamentoFila.salvarMutacoesOtimistasConfirmadas(
        _mutacoesOtimistasConfirmadas,
      );
    }
  }

  Future<void> _executarMutacaoRemota(
    ClienteInteracoesComunidade cliente,
    MutacaoFilaInteracao mutacao,
    String? accessToken,
  ) {
    return switch (mutacao.tipo) {
      TipoMutacaoFilaInteracao.editarComentario => cliente.atualizarComentario(
        comentarioId: mutacao.alvoUid,
        autorIdPublico: mutacao.autorIdPublico,
        novoTexto: mutacao.novoTexto!,
        accessToken: accessToken,
      ),
      TipoMutacaoFilaInteracao.excluirComentario => cliente.excluirComentario(
        comentarioId: mutacao.alvoUid,
        autorIdPublico: mutacao.autorIdPublico,
        accessToken: accessToken,
      ),
      TipoMutacaoFilaInteracao.editarAlerta => cliente.atualizarAlerta(
        alertaAlvoUid: mutacao.alvoUid,
        autorIdPublico: mutacao.autorIdPublico,
        categoria: mutacao.novaCategoria!,
        detalhe: mutacao.novoTexto,
        accessToken: accessToken,
      ),
      TipoMutacaoFilaInteracao.excluirAlerta => cliente.excluirAlerta(
        alertaAlvoUid: mutacao.alvoUid,
        autorIdPublico: mutacao.autorIdPublico,
        accessToken: accessToken,
      ),
    };
  }

  /// Registra falhas transitórias de conectividade como aviso e demais falhas como erro.
  static void registrarFalhaRede(
    String contexto,
    Object erro,
    StackTrace stackTrace,
  ) {
    if (AppLogger.isFalhaConexaoOuTimeout(erro)) {
      AppLogger.instance.logAviso('$contexto: $erro');
    } else {
      AppLogger.instance.logError(
        contexto,
        error: erro,
        stackTrace: stackTrace,
      );
    }
  }

  static bool _ehConflitoDuplicado(Object erro) =>
      erro is ExcecaoComStatusHttp && erro.codigoStatusHttp == 409;

  static bool _ehFalhaSessaoOuRls(Object erro) =>
      erro is ExcecaoComStatusHttp &&
      (erro.codigoStatusHttp == 401 || erro.codigoStatusHttp == 403);
}
