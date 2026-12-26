// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:math' as math;
import 'package:fuzzy/fuzzy.dart';

import '../../data/modelos/modelos_clima_pico.dart';
import '../../data/modelos/modelos_rede_viaria_aresta.dart';
import '../../services/dataset/modelos/metadados_indice.dart';
import '../../services/repositorio_dataset.dart';
import '../../widgets/carrossel_picos_proximos.dart';
import '../../widgets/explorar/componentes_marcador_globo.dart';
import '../function_library/biblioteca_funcoes_comuns.dart';
import '../function_library/funcoes_explorar.dart';
import '../function_library/funcoes_home.dart';
import 'card_croqui_view_model.dart';
import 'explorar_view_model.dart';

/// Utilitário para filtragem difusa memoizada, critérios de modalidade/grau
/// e ordenação do catálogo de picos em [ExplorarViewModel].
abstract final class FiltradorCatalogoExplorar {
  static List<MetadadosIndice>? _ultimaListaFuzzy;
  static int _ultimoTamanhoFuzzy = -1;
  static Fuzzy<MetadadosIndice>? _ultimoIndiceFuzzy;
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

  /// Executa busca difusa ponderada por nome e localização formatada quando [termoBusca] não é vazio,
  /// reutilizando o índice [Fuzzy] e as chaves pré-normalizadas para a mesma lista [todos].
  static List<MetadadosIndice> filtrarPorBuscaDifusa(
    List<MetadadosIndice> todos,
    String termoBusca,
  ) {
    if (termoBusca.isEmpty) return todos.toList();
    Fuzzy<MetadadosIndice>? fuse = _ultimoIndiceFuzzy;
    if (fuse == null ||
        !identical(_ultimaListaFuzzy, todos) ||
        _ultimoTamanhoFuzzy != todos.length) {
      final normalizados = <MetadadosIndice, ({String nome, String local})>{
        for (final item in todos)
          item: (
            nome: normalizeSearchString(item.nome),
            local: normalizeSearchString(item.localizacaoFormatada),
          ),
      };
      fuse = Fuzzy<MetadadosIndice>(
        todos,
        options: FuzzyOptions(
          keys: [
            WeightedKey(
              name: 'nome',
              getter: (MetadadosIndice c) => normalizados[c]!.nome,
              weight: 1.0,
            ),
            WeightedKey(
              name: 'local',
              getter: (MetadadosIndice c) => normalizados[c]!.local,
              weight: 0.5,
            ),
          ],
          threshold: 0.4,
        ),
      );
      _ultimaListaFuzzy = todos;
      _ultimoTamanhoFuzzy = todos.length;
      _ultimoIndiceFuzzy = fuse;
    }
    return fuse
        .search(normalizeSearchString(termoBusca))
        .map((r) => r.item)
        .toList();
  }

  /// Combina busca difusa, filtros de modalidade, faixa de grau, offline, raio e ordenação em um único passo.
  static List<MetadadosIndice> filtrarEOrdenarCatalogo({
    required List<MetadadosIndice> todosPicos,
    required String termoBusca,
    required Set<ModalidadeExploracaoPico> modalidadesAtivas,
    required Map<String, PerfilGrauPico> perfisGrauPorPico,
    required int? minGrauVia,
    required int? maxGrauVia,
    required int? minGrauBoulder,
    required int? maxGrauBoulder,
    required bool apenasSalvosOffline,
    required bool Function(String picoId) estaBaixado,
    required double? raioMaximoKm,
    required Map<String, PicoProximo> proximidadePorId,
    required OrdemOrdenacaoPico ordem,
  }) {
    final filtrados = filtrarPorBuscaDifusa(todosPicos, termoBusca).where((m) {
      if (!atendeModalidades(m, modalidadesAtivas)) return false;
      if (!atendeFaixasGrau(
        metadados: m,
        perfisGrauPorPico: perfisGrauPorPico,
        minGrauVia: minGrauVia,
        maxGrauVia: maxGrauVia,
        minGrauBoulder: minGrauBoulder,
        maxGrauBoulder: maxGrauBoulder,
      )) {
        return false;
      }
      if (apenasSalvosOffline && !estaBaixado(m.id)) return false;
      if (raioMaximoKm != null && proximidadePorId.isNotEmpty) {
        final prox = proximidadePorId[m.id];
        if (prox == null || prox.distanciaKm > raioMaximoKm) return false;
      }
      return true;
    }).toList();

    return ordenarPicosFiltrados(
      itens: filtrados,
      ordem: ordem,
      proximidadePorId: proximidadePorId,
    );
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

  /// Projeta os metadados filtrados em [CardCroquiViewModel] prontos para a Dumb UI com badges de viagem/distância.
  static List<CardCroquiViewModel> projetarCardsPicos({
    required List<MetadadosIndice> filtrados,
    required Map<String, PicoProximo> proximidadePorId,
    required bool Function(String picoId) estaBaixado,
  }) {
    return filtrados.map((m) {
      final prox = proximidadePorId[m.id];
      String textoDist = '';
      String? distanciaRotaKm;
      if (prox != null) {
        if (prox.duracaoMinutos != null) {
          final estimativa = EstimativaViagemPico(
            distanciaMetros: prox.distanciaKm * 1000.0,
            duracaoMinutos: prox.duracaoMinutos,
          );
          textoDist = estimativa.formatarBadge();
          distanciaRotaKm = estimativa.formatarDistanciaKm();
        } else {
          textoDist = formatarDistanciaKm(prox.distanciaKm);
        }
      }
      return mapearMetadadosParaCard(
        m,
        salvoOffline: estaBaixado(m.id),
        textoDistancia: textoDist.isNotEmpty ? textoDist : null,
        distanciaRotaKm: distanciaRotaKm,
      );
    }).toList();
  }

  /// Constrói o mapa indexado de proximidade geográfica/viária por `id` de pico.
  static Map<String, PicoProximo> construirMapaProximidade({
    required double userLat,
    required double userLon,
    required List<MetadadosIndice> todosPicos,
    required CalculadoraDistanciaEstrada? calculadoraDistancia,
  }) {
    final calculados = calcularPicosMaisProximos(
      userLat: userLat,
      userLon: userLon,
      picosDisponiveis: todosPicos,
      limite: null,
      calculadoraDistancia: calculadoraDistancia,
    );
    return <String, PicoProximo>{
      for (final item in calculados) item.id: item,
    };
  }

  /// Projeta os picos filtrados em marcadores visuais imutáveis para renderização na superfície do globo.
  static List<MarcadorPicoGlobo> projetarMarcadoresGlobo({
    required List<MetadadosIndice> picosFiltrados,
    required bool radarClimaMapaAtivo,
    required CotaAltimetricaPico? Function(String picoId) obterCota,
    required EstadoUmidadePico Function(String picoId) obterUmidade,
  }) =>
      [
        for (final m in picosFiltrados)
          if (m.latitude != null && m.longitude != null)
            construirMarcadorGloboPico(
              id: m.id,
              nome: m.nome,
              caminhoRelativo: m.caminhoRelativo,
              estado: m.estado,
              latitude: m.latitude!,
              longitude: m.longitude!,
              cota: obterCota(m.id),
              umidade: radarClimaMapaAtivo
                  ? obterUmidade(m.id)
                  : const EstadoUmidadePico.seco(),
            ),
      ];

  /// Projeta referências topográficas e viárias imutáveis de todo o catálogo ativo.
  static List<PicoRelevoReferencia> projetarReferenciasRelevo({
    required List<MetadadosIndice> metadadosDisponiveis,
    required CotaAltimetricaPico? Function(String picoId) obterCota,
  }) =>
      List<PicoRelevoReferencia>.unmodifiable([
        for (final m in metadadosDisponiveis)
          if (m.id.isNotEmpty && m.latitude != null && m.longitude != null)
            construirMarcadorGloboPico(
              id: m.id,
              nome: m.nome,
              caminhoRelativo: m.caminhoRelativo,
              estado: m.estado,
              latitude: m.latitude!,
              longitude: m.longitude!,
              cota: obterCota(m.id),
              umidade: const EstadoUmidadePico.seco(),
            ).paraReferenciaRelevo(),
      ]);

  /// Calcula o destino geográfico e o nível de detalhe alvo para voar até um pico selecionado na gaveta.
  static ({
    double latitude,
    double longitude,
    double? altitudeBaseMetros,
    double destinoLod,
  })? calcularDestinoVooPico({
    required String picoId,
    required List<MetadadosIndice> picosFiltrados,
    required double lodAtual,
    required CotaAltimetricaPico? Function(String picoId) obterCota,
  }) {
    for (final m in picosFiltrados) {
      if (m.id != picoId) continue;
      if (m.latitude == null || m.longitude == null) return null;
      return (
        latitude: m.latitude!,
        longitude: m.longitude!,
        altitudeBaseMetros: obterCota(picoId)?.altitudeBaseMetros.toDouble(),
        destinoLod: lodAtual >= 2.25 ? 3.65 : math.max(2.35, lodAtual),
      );
    }
    return null;
  }
}
