// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'no_navegacao.dart';

/// O nó raiz da navegação do aplicativo. Representa a tela inicial (HomeView).
class HomeNode extends NavNode {
  const HomeNode() : super(parent: null);

  @override
  NavNode copyWithMergedAncestor(covariant HomeNode matchingAncestor) {
    return const HomeNode();
  }

  @override
  String get rotuloAmigavel => 'Início';

  @override
  String obterCaminhoCurto() => 'Início';

  @override
  String toString() => 'HomeNode';
}

/// Nó que representa a tela de busca e catálogo de picos (BrowseView).
class BrowseNode extends NavNode {
  const BrowseNode(NavNode parent) : super(parent: parent);

  @override
  NavNode copyWithMergedAncestor(covariant BrowseNode matchingAncestor) {
    return BrowseNode(matchingAncestor.parent!);
  }

  @override
  String get rotuloAmigavel => 'Buscar';

  @override
  String obterCaminhoCurto() => 'Início -> Buscar';

  @override
  String toString() => 'BrowseNode';
}

/// Nó que representa o Mapa Global clássico (Google Maps) acessado a partir da aba Explorar
/// exclusivamente quando a flag experimental do Mapa 3D (`globoClimaBetaAtivo`) está desativada.
class MapaGlobalNode extends NavNode {
  /// Identificadores dos picos filtrados na listagem clássica da aba Explorar.
  final List<String> picoIds;

  const MapaGlobalNode({
    this.picoIds = const [],
    required super.parent,
  });

  @override
  NavNode copyWithMergedAncestor(covariant MapaGlobalNode matchingAncestor) {
    return MapaGlobalNode(
      picoIds: picoIds.isNotEmpty ? picoIds : matchingAncestor.picoIds,
      parent: matchingAncestor.parent,
    );
  }

  @override
  String get rotuloAmigavel => 'Mapa Global';

  @override
  String obterCaminhoCurto() => 'Início -> Mapa Global';

  @override
  String toString() => 'MapaGlobalNode(${picoIds.length} picos)';
}

/// Nó que representa a tela de configurações gerais do aplicativo (SettingsView).
class SettingsNode extends NavNode {
  const SettingsNode(NavNode parent) : super(parent: parent);

  @override
  NavNode copyWithMergedAncestor(covariant SettingsNode matchingAncestor) {
    return SettingsNode(matchingAncestor.parent!);
  }

  @override
  String get rotuloAmigavel => 'Configurações';

  @override
  String obterCaminhoCurto() => 'Início -> Configurações';

  @override
  String toString() => 'SettingsNode';
}

/// Nó que representa a tela de comunidade global.
class ComunidadeNode extends NavNode {
  const ComunidadeNode(NavNode parent) : super(parent: parent);

  @override
  NavNode copyWithMergedAncestor(covariant ComunidadeNode matchingAncestor) {
    return ComunidadeNode(matchingAncestor.parent!);
  }

  @override
  String get rotuloAmigavel => 'Comunidade';

  @override
  String obterCaminhoCurto() => 'Início -> Comunidade';

  @override
  String toString() => 'ComunidadeNode';
}

/// Nó que representa a tela sobre o time de desenvolvimento.
class SobreTimeNode extends NavNode {
  const SobreTimeNode(NavNode parent) : super(parent: parent);

  @override
  NavNode copyWithMergedAncestor(covariant SobreTimeNode matchingAncestor) {
    return SobreTimeNode(matchingAncestor.parent!);
  }

  @override
  String get rotuloAmigavel => 'Sobre o Time';

  @override
  String obterCaminhoCurto() => 'Início -> Sobre o Time';

  @override
  String toString() => 'SobreTimeNode';
}

/// Nó que representa a tela dos croquis baixados pelo usuário.
class MeusCroquisNode extends NavNode {
  const MeusCroquisNode(NavNode parent) : super(parent: parent);

  @override
  NavNode copyWithMergedAncestor(covariant MeusCroquisNode matchingAncestor) {
    return MeusCroquisNode(matchingAncestor.parent!);
  }

  @override
  String get rotuloAmigavel => 'Meus Croquis';

  @override
  String obterCaminhoCurto() => 'Início -> Meus Croquis';

  @override
  String toString() => 'MeusCroquisNode';
}

/// Nó que representa a tela de autenticação e criação de conta (LoginPage).
class LoginNode extends NavNode {
  const LoginNode(NavNode parent) : super(parent: parent);

  @override
  NavNode copyWithMergedAncestor(covariant LoginNode matchingAncestor) {
    return LoginNode(matchingAncestor.parent!);
  }

  @override
  String get rotuloAmigavel => 'Entrar';

  @override
  String obterCaminhoCurto() => 'Início -> Entrar';

  @override
  String toString() => 'LoginNode';
}

/// Nó que representa o Hub de Perfil do atleta e caderneta esportiva (HubPerfilCadernetaPage).
class PerfilNode extends NavNode {
  const PerfilNode(NavNode parent) : super(parent: parent);

  @override
  NavNode copyWithMergedAncestor(covariant PerfilNode matchingAncestor) {
    return PerfilNode(matchingAncestor.parent!);
  }

  @override
  String get rotuloAmigavel => 'Perfil';

  @override
  String obterCaminhoCurto() => 'Início -> Perfil';

  @override
  String toString() => 'PerfilNode';
}

/// Nó que representa a tela de Caderneta Esportiva com pirâmide de graduação e histórico (CadernetaPage).
class CadernetaNode extends NavNode {
  const CadernetaNode(NavNode parent) : super(parent: parent);

  @override
  NavNode copyWithMergedAncestor(covariant CadernetaNode matchingAncestor) {
    return CadernetaNode(matchingAncestor.parent!);
  }

  @override
  String get rotuloAmigavel => 'Minha Caderneta';

  @override
  String obterCaminhoCurto() => 'Início -> Perfil -> Minha Caderneta';

  @override
  String toString() => 'CadernetaNode';
}

/// Nó que representa a página de fontes e estado da validação da camada de clima e fogo.
class EstatisticasClimaNode extends NavNode {
  const EstatisticasClimaNode(NavNode parent) : super(parent: parent);

  @override
  NavNode copyWithMergedAncestor(
    covariant EstatisticasClimaNode matchingAncestor,
  ) {
    return EstatisticasClimaNode(matchingAncestor.parent!);
  }

  @override
  String get rotuloAmigavel => 'Estatísticas do Clima';

  @override
  String toString() => 'EstatisticasClimaNode';
}
