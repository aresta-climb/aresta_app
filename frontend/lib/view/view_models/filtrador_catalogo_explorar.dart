// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:fuzzy/fuzzy.dart';

import '../../services/dataset/modelos/metadados_indice.dart';
import '../../services/repositorio_dataset.dart';
import '../../widgets/carrossel_picos_proximos.dart';
import '../function_library/biblioteca_funcoes_comuns.dart';
import '../function_library/funcoes_home.dart';
import 'explorar_view_model.dart';

/// Utilitário puro e sem estado para filtragem difusa, critérios de modalidade/grau
/// e ordenação do catálogo de picos em [ExplorarViewModel].
abstract final class FiltradorCatalogoExplorar {
  /// Avalia se o pico [metadados] possui ao menos uma das [modalidadesAtivas] selecionadas.
  static bool atendeModalidades(
    MetadadosIndice metadados,
    Set<ModalidadeExploracaoPico> modalidadesAtivas,
  ) {
    if (modalidadesAtivas.isEmpty) return true;
    if (!metadados.hasPrecomputados()) return false;
    final p = metadados.precomputados;
    for (final mod in modalidadesAtivas) {
      switch (mod) {
        case ModalidadeExploracaoPico.esportiva:
          if (p.totalEsportivas > 0) return true;
        case ModalidadeExploracaoPico.boulder:
          if (p.totalBoulders > 0) return true;
        case ModalidadeExploracaoPico.movel:
          if (p.totalMoveis > 0) return true;
        case ModalidadeExploracaoPico.paredao:
          if (p.totalMultiplasEnfiadas > 0) return true;
        case ModalidadeExploracaoPico.highline:
          if (p.totalHighlines > 0) return true;
      }
    }
    return false;
  }

  /// Avalia se o perfil de graduação do pico [metadados] atende às faixas de via e boulder.
  static bool atendeFaixasGrau({
    required MetadadosIndice metadados,
    required Map<String, PerfilGrauPico> perfisGrauPorPico,
    required int? minGrauVia,
    required int? maxGrauVia,
    required int? minGrauBoulder,
    required int? maxGrauBoulder,
  }) {
    final filtraVia = minGrauVia != null || maxGrauVia != null;
    final filtraBld = minGrauBoulder != null || maxGrauBoulder != null;
    if (!filtraVia && !filtraBld) return true;

    final perfil = perfisGrauPorPico[metadados.id] ??
        (metadados.croquiUid.isNotEmpty
            ? perfisGrauPorPico[metadados.croquiUid]
            : null);
    if (perfil == null) return false;

    if (filtraVia && !filtraBld) {
      return perfil.atendeIntervaloVia(minGrauVia, maxGrauVia);
    }
    if (filtraBld && !filtraVia) {
      return perfil.atendeIntervaloBoulder(minGrauBoulder, maxGrauBoulder);
    }
    return perfil.atendeIntervaloVia(minGrauVia, maxGrauVia) ||
        perfil.atendeIntervaloBoulder(minGrauBoulder, maxGrauBoulder);
  }

  /// Executa busca difusa ponderada por nome e localização formatada quando [termoBusca] não é vazio.
  static List<MetadadosIndice> filtrarPorBuscaDifusa(
    List<MetadadosIndice> todos,
    String termoBusca,
  ) {
    if (termoBusca.isEmpty) return todos.toList();
    final fuse = Fuzzy<MetadadosIndice>(
      todos,
      options: FuzzyOptions(
        keys: [
          WeightedKey(
            name: 'nome',
            getter: (MetadadosIndice c) => normalizeSearchString(c.nome),
            weight: 1.0,
          ),
          WeightedKey(
            name: 'local',
            getter: (MetadadosIndice c) =>
                normalizeSearchString(c.localizacaoFormatada),
            weight: 0.5,
          ),
        ],
        threshold: 0.4,
      ),
    );
    return fuse
        .search(normalizeSearchString(termoBusca))
        .map((r) => r.item)
        .toList();
  }

  /// Ordena os picos filtrados conforme o critério [ordem] e o mapa opcional [proximidadePorId].
  static List<MetadadosIndice> ordenarPicosFiltrados({
    required List<MetadadosIndice> itens,
    required OrdemOrdenacaoPico ordem,
    required Map<String, PicoProximo> proximidadePorId,
  }) {
    switch (ordem) {
      case OrdemOrdenacaoPico.proximidade:
        if (proximidadePorId.isEmpty) {
          return itens..sort((a, b) => a.nome.compareTo(b.nome));
        }
        final comCoords = itens
            .where((m) => proximidadePorId.containsKey(m.id))
            .toList()
          ..sort(
            (a, b) => compararPicosPorProximidade(
              proximidadePorId[a.id]!,
              proximidadePorId[b.id]!,
            ),
          );
        final semCoords = itens
            .where((m) => !proximidadePorId.containsKey(m.id))
            .toList()
          ..sort((a, b) => a.nome.compareTo(b.nome));
        return [...comCoords, ...semCoords];
      case OrdemOrdenacaoPico.alfabetico:
        return itens..sort((a, b) => a.nome.compareTo(b.nome));
      case OrdemOrdenacaoPico.escaladas:
        return itens
          ..sort((a, b) {
            final cmp = b.precomputados.totalEscaladas
                .compareTo(a.precomputados.totalEscaladas);
            return cmp != 0 ? cmp : a.nome.compareTo(b.nome);
          });
    }
  }

  /// Retorna até [limite] sugestões rápidas de croquis para autocompletar na barra de busca,
  /// ordenadas por proximidade quando o usuário compartilha sua localização.
  static List<MetadadosIndice> sugerirCroquisPorBuscaProximidade({
    required List<MetadadosIndice> todos,
    required String termoBusca,
    required Map<String, PicoProximo> proximidadePorId,
    int limite = 5,
  }) {
    if (termoBusca.trim().isEmpty || todos.isEmpty) return const [];
    final encontrados = filtrarPorBuscaDifusa(todos, termoBusca);
    final ordenados = ordenarPicosFiltrados(
      itens: encontrados,
      ordem: OrdemOrdenacaoPico.proximidade,
      proximidadePorId: proximidadePorId,
    );
    return ordenados.take(limite).toList(growable: false);
  }
}
