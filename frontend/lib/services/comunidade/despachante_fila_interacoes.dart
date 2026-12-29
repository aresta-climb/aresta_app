// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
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
  final Set<String> _alvosInsercaoEmVoo = <String>{};
  Future<void>? _carregamentoInicial;
  Future<void>? _drenagemEmAndamento;
  bool _novaDrenagemSolicitada = false;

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

  /// Garante a hidratação inicial atômica da fila offline e do overlay otimista a partir do disco.
  Future<void> garantirCarregada() =>
      _carregamentoInicial ??= _carregarDoDiscoInicial();

  Future<void> _carregarDoDiscoInicial() async {
    final itens = await _armazenamentoFila.carregarItensPendentes();
    final mutacoes = await _armazenamentoFila.carregarMutacoesPendentes();
    final otimItens = await _armazenamentoFila.carregarItensOtimistasConfirmados();
    final otimMut = await _armazenamentoFila.carregarMutacoesOtimistasConfirmadas();
    _filaPendente..clear()..addAll(itens);
    _mutacoesPendentes..clear()..addAll(mutacoes);
    _itensOtimistasConfirmados..clear()..addAll(otimItens);
    _mutacoesOtimistasConfirmadas..clear()..addAll(otimMut);
  }

  /// Expurga entradas do overlay otimista de [picoId] já refletidas no snapshot da borda (`<= corteUtc`).
  Future<void> expurgarOtimismoAte(String picoId, DateTime corteUtc) async {
    await garantirCarregada();
    final atualizado = await _armazenamentoFila.expurgarOtimismoAte(picoId, corteUtc);
    _itensOtimistasConfirmados..clear()..addAll(atualizado.itens);
    _mutacoesOtimistasConfirmadas..clear()..addAll(atualizado.mutacoes);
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
    await _armazenamentoFila.salvarItensPendentes(_filaPendente);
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
    if (_alvosInsercaoEmVoo.contains(mutacao.alvoUid)) return false;
    bool corresponde(ItemFilaInteracao p, TipoFilaInteracao tipo, String? alvo) =>
        p.tipo == tipo && alvo == mutacao.alvoUid && p.autorIdPublico == mutacao.autorIdPublico;
    switch (mutacao.tipo) {
      case TipoMutacaoFilaInteracao.editarComentario:
        final idx = _filaPendente.indexWhere((p) => corresponde(p, TipoFilaInteracao.comentario, p.id));
        if (idx < 0) return false;
        _filaPendente[idx] = _filaPendente[idx].comTextoComentario(mutacao.novoTexto!);
        return true;
      case TipoMutacaoFilaInteracao.excluirComentario:
        final antes = _filaPendente.length;
        _filaPendente.removeWhere((p) => corresponde(p, TipoFilaInteracao.comentario, p.id));
        return _filaPendente.length != antes;
      case TipoMutacaoFilaInteracao.editarAlerta:
        final idx = _filaPendente.indexWhere((p) => corresponde(p, TipoFilaInteracao.alertaSeguranca, p.alertaAlvoUid));
        if (idx < 0) return false;
        _filaPendente[idx] = _filaPendente[idx].comEdicaoAlerta(
          categoria: mutacao.novaCategoria!,
          detalhe: mutacao.novoTexto,
        );
        return true;
      case TipoMutacaoFilaInteracao.excluirAlerta:
        final antes = _filaPendente.length;
        _filaPendente.removeWhere((p) => corresponde(p, TipoFilaInteracao.alertaSeguranca, p.alertaAlvoUid));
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

  static String? _alvoMutavelDeItem(ItemFilaInteracao item) {
    return switch (item.tipo) {
      TipoFilaInteracao.comentario => item.id,
      TipoFilaInteracao.alertaSeguranca => item.alertaAlvoUid,
      _ => null,
    };
  }

  void _registrarItemOtimistaConfirmado(ItemFilaInteracao item) {
    if (item.tipo == TipoFilaInteracao.votoGrau) {
      _itensOtimistasConfirmados.removeWhere(
        (e) => e.item.tipo == TipoFilaInteracao.votoGrau && e.item.escaladaUid == item.escaladaUid,
      );
    } else if (item.tipo == TipoFilaInteracao.comentario) {
      _itensOtimistasConfirmados.removeWhere(
        (e) => e.item.tipo == TipoFilaInteracao.comentario && e.item.id == item.id,
      );
    }
    _itensOtimistasConfirmados.add(ItemOtimistaConfirmado(item: item, enviadoEm: _relogio().toUtc()));
  }

  void _registrarMutacaoOtimistaConfirmada(MutacaoFilaInteracao mutacao) {
    _mutacoesOtimistasConfirmadas.removeWhere(
      (e) => e.mutacao.alvoUid == mutacao.alvoUid && _pertenceAoMesmoDominio(e.mutacao.tipo, mutacao.tipo),
    );
    _mutacoesOtimistasConfirmadas.add(MutacaoOtimistaConfirmada(mutacao: mutacao, enviadoEm: _relogio().toUtc()));
  }

  /// Limpa integralmente a fila pendente, mutações pendentes, overlay otimista e cache da conta.
  Future<void> limparDadosContaLocal() async {
    _filaPendente.clear();
    _mutacoesPendentes.clear();
    _itensOtimistasConfirmados.clear();
    _mutacoesOtimistasConfirmadas.clear();
    _carregamentoInicial = null;
    await _armazenamentoFila.limparTodosDadosConta();
  }

  /// Envia os itens e mutações pendentes para [cliente] sob exclusão mútua com reconciliação automática.
  Future<void> drenar(ClienteInteracoesComunidade cliente) {
    if (_drenagemEmAndamento != null) {
      _novaDrenagemSolicitada = true;
      return _drenagemEmAndamento!;
    }
    final futuro = _executarDrenagemSerializada(cliente);
    _drenagemEmAndamento = futuro;
    return futuro;
  }

  Future<void> _executarDrenagemSerializada(
    ClienteInteracoesComunidade cliente,
  ) async {
    try {
      await garantirCarregada();
      do {
        _novaDrenagemSolicitada = false;
        if (_filaPendente.isEmpty && _mutacoesPendentes.isEmpty) return;

        var perfilAtual = await _prepararPerfilAutenticado();
        if (perfilAtual.estaEmCarenciaExclusao) return;
        var interrompido = false;

        if (_filaPendente.isNotEmpty) {
          final resultadoIns = await _drenarInsercoes(cliente, perfilAtual);
          perfilAtual = resultadoIns.perfil;
          if (resultadoIns.interrompido ||
              perfilAtual.estaEmCarenciaExclusao) {
            interrompido = true;
          }
        }
        if (!interrompido && _mutacoesPendentes.isNotEmpty) {
          final interrompeuMut = await _drenarMutacoes(cliente, perfilAtual);
          if (interrompeuMut) {
            interrompido = true;
          }
        }
        if (interrompido) break;
      } while (_novaDrenagemSolicitada &&
          (_filaPendente.isNotEmpty || _mutacoesPendentes.isNotEmpty));
    } finally {
      _drenagemEmAndamento = null;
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

  Future<({PerfilEscalador perfil, bool interrompido})> _drenarInsercoes(
    ClienteInteracoesComunidade cliente,
    PerfilEscalador perfilInicial,
  ) async {
    var perfilAtual = perfilInicial;
    var interrompido = false;
    var alterouOverlay = false;
    final lote = List<ItemFilaInteracao>.from(_filaPendente);

    for (final itemOriginal in lote) {
      final idxAtual = _filaPendente.indexWhere((p) => p.id == itemOriginal.id);
      if (idxAtual < 0) continue;
      var item = _filaPendente[idxAtual];

      if (perfilAtual.estaAutenticado &&
          validarUid(perfilAtual.autorIdPublico) &&
          item.autorIdPublico != perfilAtual.autorIdPublico) {
        AppLogger.instance.logAviso(
          'Descartando rascunho comunitário de conta anterior sem reatribuição de autoria.',
          origem: 'comunidade',
          acao: 'rascunho_conta_anterior_descartado',
        );
        _filaPendente.removeWhere((p) => p.id == itemOriginal.id);
        continue;
      }

      final chaveVoo = _alvoMutavelDeItem(item);
      if (chaveVoo != null) {
        _alvosInsercaoEmVoo.add(chaveVoo);
      }

      try {
        await cliente.inserirInteracao(
          item,
          accessToken: perfilAtual.accessToken,
        );
        _filaPendente.removeWhere((p) => p.id == itemOriginal.id);
        _registrarItemOtimistaConfirmado(item);
        alterouOverlay = true;
      } catch (erroInicial, stackInicial) {
        if (_ehConflitoDuplicado(erroInicial)) {
          _filaPendente.removeWhere((p) => p.id == itemOriginal.id);
          continue;
        }
        if (perfilAtual.estaAutenticado && _ehFalhaSessaoOuRls(erroInicial)) {
          try {
            final res = await _reconciliarSessaoEmFalhaAuth(
              erroInicial,
              perfilAtual,
              contexto: 'interações',
            );
            perfilAtual = res.perfil;
            if (res.interromper) {
              interrompido = true;
              break;
            }
            if (res.mesmoUsuarioComUidValido) {
              item = item.comAutor(
                autorIdPublico: perfilAtual.autorIdPublico,
                autorNomePublico: perfilAtual.autorNomePublico,
              );
            }
            await cliente.inserirInteracao(
              item,
              accessToken: perfilAtual.accessToken,
            );
            _filaPendente.removeWhere((p) => p.id == itemOriginal.id);
            _registrarItemOtimistaConfirmado(item);
            alterouOverlay = true;
            continue;
          } catch (erroRetentativa, stackRetentativa) {
            if (_ehConflitoDuplicado(erroRetentativa)) {
              _filaPendente.removeWhere((p) => p.id == itemOriginal.id);
              continue;
            }
            registrarFalhaRede(
              'Interação retida após reconciliar sessão/perfil (${item.tipo.codigoBanco})',
              erroRetentativa,
              stackRetentativa,
            );
            _substituirItemRetido(itemOriginal.id, item);
            if (AppLogger.isFalhaConexaoOuTimeout(erroRetentativa)) {
              interrompido = true;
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
        _substituirItemRetido(itemOriginal.id, item);
        if (AppLogger.isFalhaConexaoOuTimeout(erroInicial)) {
          interrompido = true;
          break;
        }
      } finally {
        if (chaveVoo != null) {
          _alvosInsercaoEmVoo.remove(chaveVoo);
        }
      }
    }

    await _armazenamentoFila.salvarItensPendentes(_filaPendente);
    if (alterouOverlay) {
      await _armazenamentoFila.salvarItensOtimistasConfirmados(
        _itensOtimistasConfirmados,
      );
    }
    return (perfil: perfilAtual, interrompido: interrompido);
  }

  void _substituirItemRetido(String idOriginal, ItemFilaInteracao atualizado) {
    final idx = _filaPendente.indexWhere((p) => p.id == idOriginal);
    if (idx >= 0) {
      _filaPendente[idx] = atualizado;
    }
  }

  Future<({PerfilEscalador perfil, bool interromper, bool mesmoUsuarioComUidValido})>
  _reconciliarSessaoEmFalhaAuth(
    Object erroInicial,
    PerfilEscalador perfilAntes, {
    required String contexto,
  }) async {
    final eh401 = (erroInicial as ExcecaoComStatusHttp).codigoStatusHttp == 401;
    final reconciliado = await _servicoAutenticacao.garantirSessaoEPerfilSincronizados(
      forcarRenovacaoToken: eh401,
    );
    if (!reconciliado.estaAutenticado || reconciliado.estaEmCarenciaExclusao) {
      AppLogger.instance.logAviso(
        'Drenagem de $contexto interrompida após reconciliação '
        '(conta desautenticada ou em carência de exclusão).',
        origem: 'comunidade',
        acao: 'drenagem_pausada_conta',
      );
      return (perfil: reconciliado, interromper: true, mesmoUsuarioComUidValido: false);
    }
    final mesmoUsuario =
        reconciliado.userId == perfilAntes.userId && validarUid(reconciliado.autorIdPublico);
    if (mesmoUsuario) {
      _atualizarAutorReconciliadoMesmoUsuario(
        autorAntigo: perfilAntes.autorIdPublico,
        novoAutorId: reconciliado.autorIdPublico,
        novoAutorNome: reconciliado.autorNomePublico,
      );
    }
    return (perfil: reconciliado, interromper: false, mesmoUsuarioComUidValido: mesmoUsuario);
  }

  void _atualizarAutorReconciliadoMesmoUsuario({
    required String autorAntigo,
    required String novoAutorId,
    required String novoAutorNome,
  }) {
    if (autorAntigo == novoAutorId) return;
    for (var idx = 0; idx < _filaPendente.length; idx++) {
      if (_filaPendente[idx].autorIdPublico == autorAntigo) {
        _filaPendente[idx] = _filaPendente[idx].comAutor(
          autorIdPublico: novoAutorId,
          autorNomePublico: novoAutorNome,
        );
      }
    }
    for (var idx = 0; idx < _mutacoesPendentes.length; idx++) {
      if (_mutacoesPendentes[idx].autorIdPublico == autorAntigo) {
        _mutacoesPendentes[idx] = _mutacoesPendentes[idx].comAutor(novoAutorId);
      }
    }
  }

  static bool _mesmaMutacaoLogica(
    MutacaoFilaInteracao a,
    MutacaoFilaInteracao b,
  ) {
    return a.alvoUid == b.alvoUid &&
        a.escaladaUid == b.escaladaUid &&
        a.tipo == b.tipo &&
        a.novoTexto == b.novoTexto &&
        a.novaCategoria == b.novaCategoria;
  }

  Future<bool> _drenarMutacoes(
    ClienteInteracoesComunidade cliente,
    PerfilEscalador perfilInicial,
  ) async {
    var perfilAtual = perfilInicial;
    var interrompido = false;
    var alterouOverlay = false;
    final lote = List<MutacaoFilaInteracao>.from(_mutacoesPendentes);

    for (final mutOriginal in lote) {
      if (!_mutacoesPendentes.any((m) => _mesmaMutacaoLogica(m, mutOriginal))) {
        continue;
      }
      var mut = mutOriginal;

      if (perfilAtual.estaAutenticado &&
          validarUid(perfilAtual.autorIdPublico) &&
          mut.autorIdPublico != perfilAtual.autorIdPublico) {
        AppLogger.instance.logAviso(
          'Descartando mutação comunitária offline de conta anterior.',
          origem: 'comunidade',
          acao: 'mutacao_conta_anterior_descartada',
        );
        _mutacoesPendentes.removeWhere((m) => _mesmaMutacaoLogica(m, mutOriginal));
        continue;
      }

      try {
        await _executarMutacaoRemota(cliente, mut, perfilAtual.accessToken);
        _mutacoesPendentes.removeWhere((m) => _mesmaMutacaoLogica(m, mutOriginal));
        _registrarMutacaoOtimistaConfirmada(mut);
        alterouOverlay = true;
      } catch (erroInicial, stackInicial) {
        if (_ehConflitoDuplicado(erroInicial)) {
          _mutacoesPendentes.removeWhere((m) => _mesmaMutacaoLogica(m, mutOriginal));
          continue;
        }
        if (perfilAtual.estaAutenticado && _ehFalhaSessaoOuRls(erroInicial)) {
          try {
            final res = await _reconciliarSessaoEmFalhaAuth(
              erroInicial,
              perfilAtual,
              contexto: 'mutações',
            );
            perfilAtual = res.perfil;
            if (res.interromper) {
              interrompido = true;
              break;
            }
            if (res.mesmoUsuarioComUidValido) {
              mut = mut.comAutor(perfilAtual.autorIdPublico);
            }
            await _executarMutacaoRemota(cliente, mut, perfilAtual.accessToken);
            _mutacoesPendentes.removeWhere(
              (m) => _mesmaMutacaoLogica(m, mutOriginal),
            );
            _registrarMutacaoOtimistaConfirmada(mut);
            alterouOverlay = true;
            continue;
          } catch (erroRetentativa, stackRetentativa) {
            if (_ehConflitoDuplicado(erroRetentativa)) {
              _mutacoesPendentes.removeWhere(
                (m) => _mesmaMutacaoLogica(m, mutOriginal),
              );
              continue;
            }
            registrarFalhaRede(
              'Mutação retida após reconciliar sessão (${mut.tipo.codigo})',
              erroRetentativa,
              stackRetentativa,
            );
            if (AppLogger.isFalhaConexaoOuTimeout(erroRetentativa)) {
              interrompido = true;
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
          interrompido = true;
          break;
        }
      }
    }

    await _armazenamentoFila.salvarMutacoesPendentes(_mutacoesPendentes);
    if (alterouOverlay) {
      await _armazenamentoFila.salvarMutacoesOtimistasConfirmadas(
        _mutacoesOtimistasConfirmadas,
      );
    }
    return interrompido;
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

  /// Remove da fila offline e do overlay otimista (memória e disco) todos os dados de [autorIdPublico].
  Future<void> removerPendentesDoAutor(String autorIdPublico) async {
    final alvo = autorIdPublico.trim();
    if (alvo.isEmpty) return;
    await garantirCarregada();
    _filaPendente.removeWhere((i) => i.autorIdPublico == alvo);
    _mutacoesPendentes.removeWhere((m) => m.autorIdPublico == alvo);
    _itensOtimistasConfirmados.removeWhere((e) => e.item.autorIdPublico == alvo);
    _mutacoesOtimistasConfirmadas.removeWhere(
      (e) => e.mutacao.autorIdPublico == alvo,
    );
    await _armazenamentoFila.expurgarDadosDoAutor(alvo);
  }

  /// Registra falhas transitórias de conectividade como aviso e demais falhas como erro.
  static void registrarFalhaRede(
    String contexto,
    Object erro,
    StackTrace stackTrace,
  ) {
    if (AppLogger.isFalhaConexaoOuTimeout(erro)) {
      AppLogger.instance.logAviso(
        '$contexto: $erro',
        origem: 'comunidade',
        acao: 'falha_conexao_ou_timeout',
      );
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
