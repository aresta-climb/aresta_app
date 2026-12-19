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
import 'cliente_fila_interacoes_supabase.dart';

/// Orquestra a fila persistente de envio offline (*outbox*) para `public.fila_interacoes`,
/// coalescendo inserções, edições e exclusões locais e reconciliando sessão/perfil em `401`/`403`.
class DespachanteFilaInteracoes {
  final RepositorioCaderneta _repositorioCaderneta;
  final ServicoAutenticacao _servicoAutenticacao;
  final ArmazenamentoFilaInteracoes _armazenamentoFila;

  final List<ItemFilaInteracao> _filaPendente = [];
  final List<MutacaoFilaInteracao> _mutacoesPendentes = [];
  final Set<String> _alvosInsercaoEmVoo = <String>{};
  Future<void>? _carregamentoInicial;
  Future<void>? _drenagemEmAndamento;
  bool _novaDrenagemSolicitada = false;

  /// Cria uma instância de [DespachanteFilaInteracoes].
  DespachanteFilaInteracoes({
    required RepositorioCaderneta repositorioCaderneta,
    required ServicoAutenticacao servicoAutenticacao,
    required ArmazenamentoFilaInteracoes armazenamentoFila,
  }) : _repositorioCaderneta = repositorioCaderneta,
       _servicoAutenticacao = servicoAutenticacao,
       _armazenamentoFila = armazenamentoFila;

  /// Itens de criação atualmente retidos na fila offline aguardando conectividade ou sessão válida.
  List<ItemFilaInteracao> get itensPendentes => List.unmodifiable(_filaPendente);

  /// Mutações de edição/exclusão atualmente retidas na fila offline.
  List<MutacaoFilaInteracao> get mutacoesPendentes =>
      List.unmodifiable(_mutacoesPendentes);

  /// Garante a hidratação inicial atômica da fila offline a partir do armazenamento local.
  Future<void> garantirCarregada() =>
      _carregamentoInicial ??= _carregarDoDiscoInicial();

  Future<void> _carregarDoDiscoInicial() async {
    final itensDisco = await _armazenamentoFila.carregarItensPendentes();
    final mutacoesDisco = await _armazenamentoFila.carregarMutacoesPendentes();
    _filaPendente
      ..clear()
      ..addAll(itensDisco);
    _mutacoesPendentes
      ..clear()
      ..addAll(mutacoesDisco);
  }

  /// Adiciona [novosItens] à fila (substituindo voto anterior da mesma via) e drena em [cliente].
  Future<void> enfileirarEDespachar(
    ClienteFilaInteracoes cliente,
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

  /// Registra uma edição ou exclusão, coalescendo em memória caso o item original ainda esteja
  /// retido em [_filaPendente] (sem jamais enviar tráfego desnecessário à rede), ou enfileirando
  /// em [_mutacoesPendentes] e drenando quando `cliente` estiver disponível.
  Future<void> registrarMutacao(
    ClienteFilaInteracoes? cliente,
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
    if (_alvosInsercaoEmVoo.contains(mutacao.alvoUid)) {
      return false;
    }
    switch (mutacao.tipo) {
      case TipoMutacaoFilaInteracao.editarComentario:
        final idx = _filaPendente.indexWhere(
          (p) =>
              p.tipo == TipoFilaInteracao.comentario && p.id == mutacao.alvoUid,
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
              p.tipo == TipoFilaInteracao.comentario && p.id == mutacao.alvoUid,
        );
        return _filaPendente.length != antes;
      case TipoMutacaoFilaInteracao.editarAlerta:
        final idx = _filaPendente.indexWhere(
          (p) =>
              p.tipo == TipoFilaInteracao.alertaSeguranca &&
              p.alertaAlvoUid == mutacao.alvoUid,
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
              p.alertaAlvoUid == mutacao.alvoUid,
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

  static String? _alvoMutavelDeItem(ItemFilaInteracao item) {
    return switch (item.tipo) {
      TipoFilaInteracao.comentario => item.id,
      TipoFilaInteracao.alertaSeguranca => item.alertaAlvoUid,
      _ => null,
    };
  }

  /// Envia os itens e mutações pendentes para [cliente] sob exclusão mútua com reconciliação automática.
  Future<void> drenar(ClienteFilaInteracoes cliente) {
    if (_drenagemEmAndamento != null) {
      _novaDrenagemSolicitada = true;
      return _drenagemEmAndamento!;
    }
    final futuro = _executarDrenagemSerializada(cliente);
    _drenagemEmAndamento = futuro;
    return futuro;
  }

  Future<void> _executarDrenagemSerializada(
    ClienteFilaInteracoes cliente,
  ) async {
    try {
      await garantirCarregada();
      do {
        _novaDrenagemSolicitada = false;
        if (_filaPendente.isEmpty && _mutacoesPendentes.isEmpty) return;

        var perfilAtual = await _prepararPerfilAutenticado();
        var interrompidoPorRede = false;

        if (_filaPendente.isNotEmpty) {
          final resultadoIns = await _drenarInsercoes(cliente, perfilAtual);
          perfilAtual = resultadoIns.perfil;
          if (resultadoIns.interrompidoPorRede) {
            interrompidoPorRede = true;
          }
        }
        if (!interrompidoPorRede && _mutacoesPendentes.isNotEmpty) {
          final interrompeuMut = await _drenarMutacoes(cliente, perfilAtual);
          if (interrompeuMut) {
            interrompidoPorRede = true;
          }
        }
        if (interrompidoPorRede) break;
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

  Future<({PerfilEscalador perfil, bool interrompidoPorRede})> _drenarInsercoes(
    ClienteFilaInteracoes cliente,
    PerfilEscalador perfilInicial,
  ) async {
    var perfilAtual = perfilInicial;
    var interrompidoPorRede = false;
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
      } catch (erroInicial, stackInicial) {
        if (_ehConflitoDuplicado(erroInicial)) {
          _filaPendente.removeWhere((p) => p.id == itemOriginal.id);
          continue;
        }
        if (perfilAtual.estaAutenticado && _ehFalhaSessaoOuRls(erroInicial)) {
          final autorAntes = perfilAtual.autorIdPublico;
          final userIdAntes = perfilAtual.userId;
          try {
            final eh401 =
                (erroInicial as ExcecaoComStatusHttp).codigoStatusHttp == 401;
            final reconciliado = await _servicoAutenticacao
                .garantirSessaoEPerfilSincronizados(
                  forcarRenovacaoToken: eh401,
                );
            perfilAtual = reconciliado;
            if (reconciliado.userId == userIdAntes &&
                validarUid(reconciliado.autorIdPublico)) {
              item = item.comAutor(
                autorIdPublico: reconciliado.autorIdPublico,
                autorNomePublico: reconciliado.autorNomePublico,
              );
              _atualizarAutorReconciliadoMesmoUsuario(
                autorAntigo: autorAntes,
                novoAutorId: reconciliado.autorIdPublico,
                novoAutorNome: reconciliado.autorNomePublico,
              );
            }
            await cliente.inserirInteracao(
              item,
              accessToken: perfilAtual.accessToken,
            );
            _filaPendente.removeWhere((p) => p.id == itemOriginal.id);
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
              interrompidoPorRede = true;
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
          interrompidoPorRede = true;
          break;
        }
      } finally {
        if (chaveVoo != null) {
          _alvosInsercaoEmVoo.remove(chaveVoo);
        }
      }
    }

    await _armazenamentoFila.salvarItensPendentes(_filaPendente);
    return (perfil: perfilAtual, interrompidoPorRede: interrompidoPorRede);
  }

  void _substituirItemRetido(String idOriginal, ItemFilaInteracao atualizado) {
    final idx = _filaPendente.indexWhere((p) => p.id == idOriginal);
    if (idx >= 0) {
      _filaPendente[idx] = atualizado;
    }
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
    ClienteFilaInteracoes cliente,
    PerfilEscalador perfilInicial,
  ) async {
    var perfilAtual = perfilInicial;
    var interrompidoPorRede = false;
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
        );
        _mutacoesPendentes.removeWhere((m) => _mesmaMutacaoLogica(m, mutOriginal));
        continue;
      }

      try {
        await _executarMutacaoRemota(cliente, mut, perfilAtual.accessToken);
        _mutacoesPendentes.removeWhere((m) => _mesmaMutacaoLogica(m, mutOriginal));
      } catch (erroInicial, stackInicial) {
        if (_ehConflitoDuplicado(erroInicial)) {
          _mutacoesPendentes.removeWhere((m) => _mesmaMutacaoLogica(m, mutOriginal));
          continue;
        }
        if (perfilAtual.estaAutenticado && _ehFalhaSessaoOuRls(erroInicial)) {
          final autorAntes = perfilAtual.autorIdPublico;
          final userIdAntes = perfilAtual.userId;
          try {
            final eh401 =
                (erroInicial as ExcecaoComStatusHttp).codigoStatusHttp == 401;
            final reconciliado = await _servicoAutenticacao
                .garantirSessaoEPerfilSincronizados(
                  forcarRenovacaoToken: eh401,
                );
            perfilAtual = reconciliado;
            if (reconciliado.userId == userIdAntes &&
                validarUid(reconciliado.autorIdPublico)) {
              mut = mut.comAutor(reconciliado.autorIdPublico);
              _atualizarAutorReconciliadoMesmoUsuario(
                autorAntigo: autorAntes,
                novoAutorId: reconciliado.autorIdPublico,
                novoAutorNome: reconciliado.autorNomePublico,
              );
            }
            await _executarMutacaoRemota(cliente, mut, perfilAtual.accessToken);
            _mutacoesPendentes.removeWhere(
              (m) => _mesmaMutacaoLogica(m, mutOriginal),
            );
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
              interrompidoPorRede = true;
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
          interrompidoPorRede = true;
          break;
        }
      }
    }

    await _armazenamentoFila.salvarMutacoesPendentes(_mutacoesPendentes);
    return interrompidoPorRede;
  }

  Future<void> _executarMutacaoRemota(
    ClienteFilaInteracoes cliente,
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

  /// Remove da fila offline (memória e disco) todos os rascunhos e mutações pertencentes a [autorIdPublico].
  Future<void> removerPendentesDoAutor(String autorIdPublico) async {
    final alvo = autorIdPublico.trim();
    if (alvo.isEmpty) return;
    await garantirCarregada();
    _filaPendente.removeWhere((i) => i.autorIdPublico == alvo);
    _mutacoesPendentes.removeWhere((m) => m.autorIdPublico == alvo);
    await _armazenamentoFila.expurgarDadosDoAutor(alvo);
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
