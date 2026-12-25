// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../../aresta_api/proto/generated/croqui.pb.dart';
import 'no_navegacao.dart';

/// Nó que representa um modal textual aberto sobre a página atual.
class TextNode extends NavNode {
  final String title;
  final String content;
  final String cragId;
  final IconData? icon;
  final Croqui? croqui;
  final String? entidadeUid;
  final String? campoTitulo;
  final String? campoConteudo;

  const TextNode({
    required this.title,
    required this.content,
    required this.cragId,
    required NavNode parent,
    this.icon,
    this.croqui,
    this.entidadeUid,
    this.campoTitulo,
    this.campoConteudo,
  }) : super(parent: parent);

  @override
  String? get cragIdAssociado => cragId;

  @override
  bool isSameNode(NavNode other) {
    if (other is! TextNode) return false;
    return cragId == other.cragId &&
        title == other.title &&
        entidadeUid == other.entidadeUid &&
        campoConteudo == other.campoConteudo;
  }

  @override
  NavNode copyWithMergedAncestor(covariant TextNode matchingAncestor) {
    return TextNode(
      title: title,
      content: content,
      cragId: cragId,
      icon: icon,
      croqui: croqui ?? matchingAncestor.croqui,
      entidadeUid: entidadeUid ?? matchingAncestor.entidadeUid,
      campoTitulo: campoTitulo ?? matchingAncestor.campoTitulo,
      campoConteudo: campoConteudo ?? matchingAncestor.campoConteudo,
      parent: matchingAncestor.parent!,
    );
  }

  @override
  String get rotuloAmigavel => 'Texto ($title)';

  @override
  String obterCaminhoCurto() => '${parent!.obterCaminhoCurto()} -> $rotuloAmigavel';

  @override
  String toString() => 'TextNode($cragId, $title)';
}

/// Dados necessários para renderizar um item de mapa dentro do carrossel.
class CarrosselItemData {
  /// Caminho da imagem (asset ou arquivo local) do mapa/croqui.
  final String mapaCaminhoImagem;

  /// Nome do Setor ao qual este mapa pertence (se houver), usado para resolver SVG aninhado.
  final String? setorContextNome;

  /// Nome do Grupo ao qual este mapa pertence (se houver), usado para resolver SVG aninhado.
  final String? grupoContextNome;

  /// Nome da via/escalada que motivou a abertura deste mapa.
  final String? escaladaContextNome;

  /// ID opcional (Ponto de Interesse) que deve receber o auto-zoom inicial.
  final String? initialSelectedId;

  const CarrosselItemData({
    required this.mapaCaminhoImagem,
    this.setorContextNome,
    this.grupoContextNome,
    this.escaladaContextNome,
    this.initialSelectedId,
  });
}

/// Nó que representa a tela do Carrossel de Mapas (múltiplos mapas sequenciais).
class MapasCarrosselNode extends NavNode {
  final String cragId;
  final int initialIndex;
  final List<CarrosselItemData> mapas;
  final ImageProvider? imageProviderOverride;

  const MapasCarrosselNode({
    required this.cragId,
    required this.initialIndex,
    required this.mapas,
    this.imageProviderOverride,
    required super.parent,
  });

  @override
  String? get cragIdAssociado => cragId;

  @override
  bool isSameNode(NavNode other) {
    if (other is! MapasCarrosselNode) return false;
    if (cragId != other.cragId || mapas.length != other.mapas.length) {
      return false;
    }
    for (var i = 0; i < mapas.length; i++) {
      if (mapas[i].mapaCaminhoImagem != other.mapas[i].mapaCaminhoImagem ||
          mapas[i].escaladaContextNome != other.mapas[i].escaladaContextNome) {
        return false;
      }
    }
    return true;
  }

  @override
  NavNode copyWithMergedAncestor(
    covariant MapasCarrosselNode matchingAncestor,
  ) {
    return MapasCarrosselNode(
      cragId: cragId,
      initialIndex: initialIndex,
      mapas: mapas,
      imageProviderOverride:
          imageProviderOverride ?? matchingAncestor.imageProviderOverride,
      parent: matchingAncestor.parent!,
    );
  }

  @override
  String get rotuloAmigavel => 'Mapa';

  @override
  String obterCaminhoCurto() {
    if (parent != null) {
      return '${parent!.obterCaminhoCurto()} -> Mapa';
    }
    return 'Início -> Pico ($cragId) -> Mapa';
  }

  @override
  String toString() =>
      'MapasCarrosselNode($cragId, ${mapas.map((m) => m.escaladaContextNome != null ? '${m.mapaCaminhoImagem}@${m.escaladaContextNome}' : m.mapaCaminhoImagem).join(',')})';
}

/// Nó que representa o Modal Bottom Sheet de Controles (ordenação e filtros) aberto sobre a página de exploração.
///
/// Permite rastrear na árvore de navegação ativa quando o usuário estiver configurando
/// critérios de ordenação e filtros no croqui, possibilitando auditoria de contexto e
/// captura precisa da trilha no fluxo de feedback in-app.
class ControlesNode extends NavNode {
  /// Identificador do croqui/pico atual, caso exista.
  final String? cragId;

  const ControlesNode({
    this.cragId,
    required super.parent,
  });

  @override
  String? get cragIdAssociado => cragId;

  @override
  bool isSameNode(NavNode other) {
    if (other is! ControlesNode) return false;
    return cragId == other.cragId;
  }

  @override
  NavNode copyWithMergedAncestor(covariant ControlesNode matchingAncestor) {
    return ControlesNode(
      cragId: cragId ?? matchingAncestor.cragId,
      parent: matchingAncestor.parent,
    );
  }

  @override
  String get rotuloAmigavel => 'Filtros e Ordenação';

  @override
  String obterCaminhoCurto() {
    if (parent != null) {
      return '${parent!.obterCaminhoCurto()} -> $rotuloAmigavel';
    }
    return 'Início -> $rotuloAmigavel';
  }

  @override
  String toString() => 'ControlesNode($cragId)';
}

