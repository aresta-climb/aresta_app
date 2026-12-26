// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

/// Modelo enriquecido de uma entidade do catálogo SQLite (`catalogo_aresta`)
/// combinada via `LEFT JOIN` com os nomes do setor pai, grupo pai e metadados do croqui.
///
/// Reside na camada pura de modelos de domínio (`lib/data/modelos/`) para permitir
/// consumo tanto por serviços de persistência quanto por componentes declarativos (Dumb UI)
/// sem acoplamento de interface com o banco SQLite.
class ItemCatalogoBusca {
  /// Identificador universal imutável (NanoID 14c) da entidade.
  final String uid;

  /// Categoria da entidade (`'escalada'`, `'setor'` ou `'grupo'`).
  final String tipo;

  /// Identificador universal do croqui ao qual esta entidade pertence.
  final String croquiUid;

  /// Slug identificador do croqui (ex: `'br_mg_igarape_pedra_grande'`).
  final String idSlug;

  /// Nome da via, setor ou grupo.
  final String nome;

  /// Graduação formatada da escalada (ex: `'6sup'`, `'V4'`, `'45m'`) quando `tipo == 'escalada'`.
  final String? escaladaGrau;

  /// Modalidade da escalada (`'esportiva'`, `'tradicional'`, `'boulder'`, `'multienfiada'`, `'highline'`).
  final String? escaladaTipo;

  /// UID do setor pai imediato (quando aplicável).
  final String? setorUid;

  /// Nome do setor pai resolvido via `LEFT JOIN` (quando aplicável).
  final String? setorNome;

  /// UID do grupo pai (quando aplicável).
  final String? grupoUid;

  /// Nome do grupo pai resolvido via `LEFT JOIN` (quando aplicável).
  final String? grupoNome;

  /// Nome do pico/croqui hospedeiro.
  final String picoNome;

  /// Município onde o pico está localizado.
  final String? cidade;

  /// Sigla da unidade federativa (ex: `'MG'`, `'RJ'`, `'SP'`).
  final String? estado;

  /// Cria uma instância imutável de [ItemCatalogoBusca].
  const ItemCatalogoBusca({
    required this.uid,
    required this.tipo,
    required this.croquiUid,
    required this.idSlug,
    required this.nome,
    this.escaladaGrau,
    this.escaladaTipo,
    this.setorUid,
    this.setorNome,
    this.grupoUid,
    this.grupoNome,
    required this.picoNome,
    this.cidade,
    this.estado,
  });

  /// Constrói a instância a partir de uma linha da query relacional do SQLite.
  factory ItemCatalogoBusca.deMapa(Map<String, Object?> mapa) {
    return ItemCatalogoBusca(
      uid: (mapa['uid'] as String?) ?? '',
      tipo: (mapa['tipo'] as String?) ?? '',
      croquiUid: (mapa['croqui_uid'] as String?) ?? '',
      idSlug: (mapa['id_slug'] as String?) ?? '',
      nome: (mapa['nome'] as String?) ?? '',
      escaladaGrau: mapa['escalada_grau'] as String?,
      escaladaTipo: mapa['escalada_tipo'] as String?,
      setorUid: mapa['setor_uid'] as String?,
      setorNome: mapa['setor_nome'] as String?,
      grupoUid: mapa['grupo_uid'] as String?,
      grupoNome: mapa['grupo_nome'] as String?,
      picoNome: (mapa['pico_nome'] as String?) ?? '',
      cidade: mapa['cidade'] as String?,
      estado: mapa['estado'] as String?,
    );
  }
}
