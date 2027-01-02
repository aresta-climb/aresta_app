// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'modelo_arvore_navegacao.dart';
import 'no_navegacao.dart';
import 'nos_globais.dart';

/// Metadados imutáveis da transição de tela mais recente aplicada pelo [NavegadorArvore].
@immutable
class TransicaoNavegacaoArvore {
  /// Nó ativo imediatamente antes da transição.
  final NavNode origem;

  /// Nó ativo imediatamente após a transição.
  final NavNode destino;

  /// Indica se a saída passou por um interceptador ativo (ex.: Guardião de Saída)
  /// e foi concluída após confirmação via `prosseguir()`.
  final bool interceptadaPorGuardiao;

  /// Cria uma [TransicaoNavegacaoArvore] imutável.
  const TransicaoNavegacaoArvore({
    required this.origem,
    required this.destino,
    this.interceptadaPorGuardiao = false,
  });

  /// Indica se a transição representa o retorno de qualquer tela de croqui
  /// (incluindo [ViaNode] aberto via Caderneta) para uma tela raiz ou lista principal.
  bool get ehRetornoDeCroquiParaRaiz {
    final origemEmCroqui = origem.path.any((n) => n.cragIdAssociado != null);
    final destinoEmCroqui = destino.path.any((n) => n.cragIdAssociado != null);
    final destinoEhRaiz =
        destino is HomeNode ||
        destino is BrowseNode ||
        destino is PerfilNode ||
        destino is MeusCroquisNode;
    return origemEmCroqui && !destinoEmCroqui && destinoEhRaiz;
  }
}

/// Callback de interceptação de saída vinculado a um [NavNode] proprietário.
///
/// Recebe [prosseguir] para concluir integralmente a transição originalmente solicitada
/// (`goBack`, `goHome` ou `navigateTo` externo) após confirmação do escalador.
typedef InterceptadorSaidaNo = bool Function(VoidCallback prosseguir);

/// Orquestrador de estado reativo de navegação baseado na árvore de nós ([ArvoreNavegacao]).
///
/// Atua como a ponte entre o modelo de domínio puro e os widgets reativos do Flutter,
/// notificando ouvintes (`notifyListeners`) a cada transição de tela.
class NavegadorArvore extends ChangeNotifier {
  ArvoreNavegacao _arvore;
  final List<({NavNode noProprietario, InterceptadorSaidaNo interceptador})>
      _interceptadoresPorNo = [];
  bool _executandoTransicaoAutorizada = false;
  TransicaoNavegacaoArvore? _ultimaTransicao;

  /// Permite que uma página intercepte o botão voltar do sistema ou da AppBar.
  ///
  /// Se retornar `true`, a navegação padrão da árvore é cancelada pois a página já tratou a ação.
  bool Function()? onBackInterceptor;

  NavegadorArvore({
    ArvoreNavegacao? estadoInicial,
  }) : _arvore = estadoInicial ?? const ArvoreNavegacao();

  /// Retorna o modelo de árvore atual.
  ArvoreNavegacao get arvore => _arvore;

  /// Retorna o nó atualmente ativo no topo da árvore.
  NavNode get currentNode => _arvore.noAtual;

  /// Apelido em português brasileiro para [currentNode].
  NavNode get noAtual => _arvore.noAtual;

  /// Retorna e consome os metadados da transição mais recente aplicada pela árvore.
  TransicaoNavegacaoArvore? consumirUltimaTransicao() {
    final transicao = _ultimaTransicao;
    _ultimaTransicao = null;
    return transicao;
  }

  void _aplicarTransicao(
    ArvoreNavegacao proximaArvore, {
    required bool interceptadaPorGuardiao,
  }) {
    final origem = _arvore.noAtual;
    _arvore = proximaArvore;
    _ultimaTransicao = TransicaoNavegacaoArvore(
      origem: origem,
      destino: proximaArvore.noAtual,
      interceptadaPorGuardiao: interceptadaPorGuardiao,
    );
    notifyListeners();
  }

  /// Registra um [interceptador] vinculado especificamente à permanência de [noProprietario] na pilha ativa.
  void registrarInterceptadorSaida(
    NavNode noProprietario,
    InterceptadorSaidaNo interceptador,
  ) {
    _interceptadoresPorNo.removeWhere(
      (e) => e.noProprietario.isSameNode(noProprietario),
    );
    _interceptadoresPorNo.add((
      noProprietario: noProprietario,
      interceptador: interceptador,
    ));
  }

  /// Remove o interceptador de saída associado a [noProprietario]
  /// (e opcionalmente à instância exata [interceptador], evitando remoção cruzada durante animações de saída).
  void removerInterceptadorSaida(
    NavNode noProprietario, [
    InterceptadorSaidaNo? interceptador,
  ]) {
    _interceptadoresPorNo.removeWhere(
      (e) =>
          e.noProprietario.isSameNode(noProprietario) &&
          (interceptador == null || identical(e.interceptador, interceptador)),
    );
  }

  bool _avaliarInterceptadoresSaida(
    ArvoreNavegacao destino,
    VoidCallback aplicarTransicao,
  ) {
    if (_executandoTransicaoAutorizada || _interceptadoresPorNo.isEmpty) {
      return false;
    }
    final caminhoAtual = _arvore.caminho;
    final caminhoDestino = destino.caminho;

    for (final entrada in _interceptadoresPorNo.reversed.toList()) {
      final estaNaPilhaAtual = caminhoAtual.any(
        (n) => n.isSameNode(entrada.noProprietario),
      );
      final permaneceNoDestino = caminhoDestino.any(
        (n) => n.isSameNode(entrada.noProprietario),
      );
      if (estaNaPilhaAtual && !permaneceNoDestino) {
        final interceptou = entrada.interceptador(() {
          removerInterceptadorSaida(
            entrada.noProprietario,
            entrada.interceptador,
          );
          _executandoTransicaoAutorizada = true;
          try {
            aplicarTransicao();
          } finally {
            _executandoTransicaoAutorizada = false;
          }
        });
        if (interceptou) {
          return true;
        }
      }
    }
    return false;
  }

  /// Navega para um novo [node], aplicando regras de resolução e prevenção de ciclos.
  void navigateTo(NavNode node) {
    final proximaArvore = _arvore.navegarPara(node);
    if (_avaliarInterceptadoresSaida(proximaArvore, () {
      _aplicarTransicao(proximaArvore, interceptadaPorGuardiao: true);
    })) {
      return;
    }
    _aplicarTransicao(proximaArvore, interceptadaPorGuardiao: false);
  }

  /// Retorna para o nó pai anterior.
  ///
  /// Executa primeiro os interceptadores de saída registrados.
  /// Retorna `true` se a ação foi tratada ou se houve retorno com sucesso.
  bool goBack() {
    if (!_executandoTransicaoAutorizada &&
        onBackInterceptor != null &&
        onBackInterceptor!()) {
      return true;
    }

    final proximaArvore = _arvore.voltar();
    if (proximaArvore == null) {
      return false;
    }
    if (_avaliarInterceptadoresSaida(proximaArvore, () {
      _aplicarTransicao(proximaArvore, interceptadaPorGuardiao: true);
    })) {
      return true;
    }
    _aplicarTransicao(proximaArvore, interceptadaPorGuardiao: false);
    return true;
  }

  /// Apelido em português brasileiro para [goBack].
  bool voltar() => goBack();

  /// Retorna diretamente para a raiz da árvore (Home), respeitando interceptadores ativos.
  void goHome() {
    final arvoreRaiz = _arvore.irParaRaiz();
    if (_arvore != arvoreRaiz) {
      if (_avaliarInterceptadoresSaida(arvoreRaiz, () {
        _aplicarTransicao(arvoreRaiz, interceptadaPorGuardiao: true);
      })) {
        return;
      }
      _aplicarTransicao(arvoreRaiz, interceptadaPorGuardiao: false);
    }
  }

  /// Apelido em português brasileiro para [goHome].
  void irParaHome() => goHome();

  /// Remove eventuais nós [MapaGlobalNode] da árvore ativa quando o Mapa 3D experimental é ligado.
  void podarNosMapaGlobal() {
    final arvorePodada = _arvore.podarNosMapaGlobal();
    if (!identical(_arvore, arvorePodada)) {
      _ultimaTransicao = null;
      _arvore = arvorePodada;
      notifyListeners();
    }
  }

  /// Poda cirurgicamente o nó inválido pertencente a [cragId] preservando rotas globais não relacionadas.
  void podarNoInvalido({
    required String cragId,
    String? grupoNome,
    String? setorNome,
    String? escaladaNome,
  }) {
    final arvorePodada = _arvore.podarNoInvalido(
      cragId: cragId,
      grupoNome: grupoNome,
      setorNome: setorNome,
      escaladaNome: escaladaNome,
    );
    if (!identical(_arvore, arvorePodada)) {
      _ultimaTransicao = null;
      _arvore = arvorePodada;
      notifyListeners();
    }
  }
}

/// Alias de compatibilidade retroativa para [NavegadorArvore].
typedef TreeNavigationController = NavegadorArvore;

