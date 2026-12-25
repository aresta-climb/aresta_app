// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'no_navegacao.dart';
import 'nos_globais.dart';
import 'nos_modais.dart';
import 'nos_pico.dart';

/// Modelo de domínio puro e imutável que representa o estado e as regras estruturais
/// da árvore de navegação do aplicativo.
///
/// Encapsula a pilha hierárquica de nós, prevenção de loops infinitos e resolução
/// de ancestrais sem dependência do framework de UI do Flutter.
class ArvoreNavegacao {
  /// O nó folha atualmente ativo no topo da árvore de navegação.
  final NavNode noAtual;

  const ArvoreNavegacao({NavNode? noAtual})
      : noAtual = noAtual ?? const HomeNode();

  /// Retorna o nó atualmente ativo (apelido em inglês para compatibilidade).
  NavNode get currentNode => noAtual;

  /// Retorna a lista completa de nós desde a raiz até o nó ativo atual.
  List<NavNode> get caminho => noAtual.path;

  /// Retorna o caminho de nós (apelido em inglês para compatibilidade).
  List<NavNode> get path => caminho;

  /// Profundidade atual da árvore de navegação (número de nós no caminho).
  int get profundidade => caminho.length;

  /// Indica se o nó ativo atual é a raiz da árvore (sem pai).
  bool get estaNaRaiz => noAtual.parent == null;

  /// Percorre a cadeia de ancestrais a partir do nó atual para localizar
  /// um nó pré-existente equivalente a [novoNo].
  NavNode? encontrarAncestralCorrespondente(NavNode novoNo) {
    NavNode? current = noAtual;
    while (current != null) {
      if (current.isSameNode(novoNo)) {
        return current;
      }
      current = current.parent;
    }
    return null;
  }

  /// Calcula a próxima transição da árvore ao navegar para [novoNo].
  ///
  /// Se um nó equivalente já existir na cadeia de ancestrais, a árvore é podada
  /// até esse ancestral e o estado é mesclado via `copyWithMergedAncestor`,
  /// impedindo loops infinitos de navegação (ex: mapas <-> vias).
  ArvoreNavegacao navegarPara(NavNode novoNo) {
    final matchingAncestor = encontrarAncestralCorrespondente(novoNo);

    if (matchingAncestor != null) {
      return ArvoreNavegacao(
        noAtual: novoNo.copyWithMergedAncestor(matchingAncestor),
      );
    } else {
      return ArvoreNavegacao(noAtual: novoNo);
    }
  }

  /// Retorna um novo estado retrocedendo para o nó pai (`parent`), saltando [PerfilNode]
  /// intermediários quando [pularPerfil] for `true` (usuário sem conta autenticada).
  ///
  /// Retorna `null` se a navegação já estiver na raiz da árvore.
  ArvoreNavegacao? voltar({bool pularPerfil = false}) {
    NavNode? destino = noAtual.parent;
    while (pularPerfil && destino is PerfilNode) {
      destino = destino.parent;
    }
    if (destino != null) {
      return ArvoreNavegacao(noAtual: destino);
    }
    return null;
  }

  /// Retorna um novo estado apontando diretamente para a raiz da árvore (Home).
  ArvoreNavegacao irParaRaiz() {
    NavNode node = noAtual;
    while (node.parent != null) {
      node = node.parent!;
    }
    if (noAtual == node) {
      return this;
    }
    return ArvoreNavegacao(noAtual: node);
  }

  /// Remove quaisquer nós [MapaGlobalNode] da cadeia ativa de ancestrais quando o
  /// novo Mapa 3D experimental é ativado, reancorando eventuais nós de configurações
  /// sobreviventes ao ancestral válido imediatamente anterior.
  ArvoreNavegacao podarNosMapaGlobal() {
    final nos = caminho;
    if (!nos.any((n) => n is MapaGlobalNode)) {
      return this;
    }

    NavNode ancestralValido = nos.first;
    var houvePoda = false;
    for (final no in nos.skip(1)) {
      if (no is MapaGlobalNode) {
        houvePoda = true;
        continue;
      }
      if (!houvePoda) {
        ancestralValido = no;
        continue;
      }
      if (no is SettingsNode) {
        ancestralValido = SettingsNode(ancestralValido);
      } else if (no is SobreTimeNode) {
        ancestralValido = SobreTimeNode(ancestralValido);
      }
    }
    return ArvoreNavegacao(noAtual: ancestralValido);
  }

  /// Remove cirurgicamente um nó inválido pertencente a [cragId] (e seus descendentes
  /// dependentes daquele croqui/grupo/setor/via), reancorando nós globais sobreviventes
  /// ao ancestral válido imediatamente anterior.
  ArvoreNavegacao podarNoInvalido({
    required String cragId,
    String? grupoNome,
    String? setorNome,
    String? escaladaNome,
  }) {
    bool ehNoInvalido(NavNode no) {
      if (no.cragIdAssociado != cragId) return false;
      if (escaladaNome != null) {
        return (no is ViaNode && no.escaladaNome == escaladaNome) ||
            (no is MapasCarrosselNode &&
                no.mapas.any((m) => m.escaladaContextNome == escaladaNome));
      }
      if (setorNome != null) {
        return (no is SetorNode && no.setorNome == setorNome) ||
            (no is ViaNode && no.setorNome == setorNome) ||
            (no is MapasCarrosselNode &&
                no.mapas.any((m) => m.setorContextNome == setorNome));
      }
      if (grupoNome != null) {
        return (no is GrupoNode && no.grupoNome == grupoNome) ||
            (no is SetorNode && no.grupoNome == grupoNome) ||
            (no is ViaNode && no.grupoNome == grupoNome) ||
            (no is MapasCarrosselNode &&
                no.mapas.any((m) => m.grupoContextNome == grupoNome));
      }
      return true;
    }

    final nos = caminho;
    if (!nos.any(ehNoInvalido)) {
      return this;
    }

    NavNode ancestralValido = nos.first;
    var houvePoda = false;
    for (final no in nos.skip(1)) {
      if (ehNoInvalido(no)) {
        houvePoda = true;
        continue;
      }
      if (!houvePoda) {
        ancestralValido = no;
        continue;
      }
      final reancorado = _reancorarNoGlobal(no, ancestralValido);
      if (reancorado != null) {
        ancestralValido = reancorado;
      }
    }
    return ArvoreNavegacao(noAtual: ancestralValido);
  }

  static NavNode? _reancorarNoGlobal(NavNode no, NavNode pai) {
    if (no is SettingsNode) return SettingsNode(pai);
    if (no is SobreTimeNode) return SobreTimeNode(pai);
    if (no is LoginNode) return LoginNode(pai);
    if (no is PerfilNode) return PerfilNode(pai);
    if (no is CadernetaNode) return CadernetaNode(pai);
    if (no is MeusCroquisNode) return MeusCroquisNode(pai);
    if (no is EstatisticasClimaNode) return EstatisticasClimaNode(pai);
    if (no is BrowseNode) return BrowseNode(pai);
    if (no is ComunidadeNode) return ComunidadeNode(pai);
    return null;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ArvoreNavegacao &&
          runtimeType == other.runtimeType &&
          noAtual.isSameNode(other.noAtual);

  @override
  int get hashCode => noAtual.hashCode;

  @override
  String toString() => 'ArvoreNavegacao(noAtual: $noAtual, profundidade: $profundidade)';
}
