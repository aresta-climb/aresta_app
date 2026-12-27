// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import '../../aresta_api/proto/generated/croqui.pb.dart';
import '../../data/modelos/traducao_croqui.dart';
import '../../services/dataset/normalizador_croqui.dart';
import '../../services/feedback/feedback_metadata_collector.dart';
import '../../services/firebase/app_logger.dart';
import '../../services/firebase/performance_telemetria.dart';
import '../../services/firebase/telemetria.dart';
import '../../services/midia/provedor_imagem_aresta.dart';
import '../../services/repositorio_dataset.dart';
import '../../utils/consulta_dataset.dart';
import '../../utils/formatador_escalada.dart';

/// Modelo de apresentação puro (MVVM, sem `material.dart` nem `BuildContext`) para `MapaInterativoPage`.
///
/// Centraliza a normalização/resolução de referências Protobuf do mapa, a resolução de imagem
/// com rastreamento de camada de origem, o estado de nó ativo para metadados de feedback,
/// o acesso reativo às traduções e a observabilidade de performance e telemetria.
class MapaInterativoViewModel {
  /// Identificador único do croqui/pico explorado.
  final String cragId;

  /// Cria uma instância de [MapaInterativoViewModel] vinculada ao croqui [cragId].
  const MapaInterativoViewModel({required this.cragId});

  /// Inicia o monitoramento de fluidez de quadros da tela de mapa interativo.
  void iniciarMonitoramentoFluidez() {
    ServicoPerformance.instancia.iniciarMonitoramentoFluidez('mapa_interativo');
  }

  /// Encerra o monitoramento de fluidez e limpa o contexto global de feedback.
  void encerrarSessaoMapa() {
    ServicoPerformance.instancia.encerrarMonitoramentoFluidez(
      'mapa_interativo',
      idCroqui: cragId,
    );
    FeedbackMetadataCollector.globalActiveNodeOverride = null;
  }

  /// Normaliza [mapa] e constrói os dicionários de consulta de POIs e referências resolvidas,
  /// reportando referências quebradas ao [AppLogger].
  ({
    Map<String, List<Mapa_Referencia>> poiParaReferencias,
    Map<Mapa_Referencia, ResolvedDataset> referenciaParaResolvido,
  })
  construirMapasReferencia({
    required Pico pico,
    required Mapa mapa,
    Setor? setorContext,
    Grupo? grupoContext,
  }) {
    final consultaCroqui = DatasetResolver(pico: pico);
    NormalizadorCroqui.normalizarMapa(
      mapa,
      grupoNomeContexto: grupoContext?.nome,
      setorNomeContexto: setorContext?.nome,
    );

    final poiToRefs = <String, List<Mapa_Referencia>>{};
    final refToResolved = <Mapa_Referencia, ResolvedDataset>{};
    final defaultSetorNome = setorContext?.nome;
    final defaultGrupoNome = grupoContext?.nome;

    for (final ref in mapa.referencias) {
      try {
        final resolved =
            (ref.alvoUid.isNotEmpty
                ? consultaCroqui.obterPorUid(ref.alvoUid)
                : null) ??
            DatasetResolver.resolveReferencia(
              pico: pico,
              referencia: ref,
              defaultGrupoNome: defaultGrupoNome,
              defaultSetorNome: defaultSetorNome,
            );

        refToResolved[ref] = resolved;
        for (final uid in ref.pontosUids) {
          if (uid.isNotEmpty) {
            poiToRefs.putIfAbsent(uid, () => <Mapa_Referencia>[]).add(ref);
          }
        }
      } catch (e, stackTrace) {
        AppLogger.instance.logError(
          'Unresolved reference in map',
          error: e,
          stackTrace: stackTrace,
        );
      }
    }

    return (
      poiParaReferencias: poiToRefs,
      referenciaParaResolvido: refToResolved,
    );
  }

  /// Atualiza a sobrescrita de nó ativo do coletor de metadados de feedback com o POI/via focado.
  void atualizarNoFeedbackAtivo({
    required String? selectedId,
    required int focusedItemIndex,
    required Mapa mapa,
    required Map<String, List<Mapa_Referencia>> poiToRefs,
    required Map<Mapa_Referencia, ResolvedDataset> refToResolved,
  }) {
    if (selectedId == null) {
      FeedbackMetadataCollector.globalActiveNodeOverride = null;
      return;
    }
    final refs = poiToRefs[selectedId];
    final ref =
        (refs != null && refs.isNotEmpty && focusedItemIndex < refs.length)
        ? refs[focusedItemIndex]
        : (refs != null && refs.isNotEmpty ? refs.first : null);
    final viaName = (ref != null ? refToResolved[ref]?.nome : null) ?? selectedId;
    final fileName = mapa.caminhoImagemMapa.split('/').last;
    FeedbackMetadataCollector.globalActiveNodeOverride =
        'MapaInterativoNode($fileName, Ref: $viaName)';
  }

  /// Resolve o [ImageProvider] correspondente ao caminho da imagem do croqui topográfico.
  Future<ImageProvider?> resolverProvedorImagemMapa(String caminhoImagemMapa) {
    return ProvedorImagemAresta.resolver(
      picoId: cragId,
      caminho: caminhoImagemMapa,
    );
  }

  /// Registra a métrica de abertura e decodificação do primeiro quadro do mapa interativo.
  void registrarAberturaPrimeiroQuadro({
    required String caminhoImagemMapa,
    required String nomeContexto,
    required int duracaoMs,
  }) {
    final isBaixado =
        DatasetRepository.instance?.isPicoDownloaded(cragId) ?? false;
    final modoAcesso = isBaixado ? 'offline' : 'online';
    final origemImagem =
        ProvedorImagemAresta.obterUltimaOrigemImagem(
          caminhoImagemMapa,
          picoId: cragId,
        ) ??
        (isBaixado ? 'downloads' : 'cdn_remoto');
    ServicoPerformance.instancia.registrarAbrirMapaInterativo(
      idCroqui: cragId,
      nomeSetor: nomeContexto,
      modoAcesso: modoAcesso,
      origemImagem: origemImagem,
      duracaoMs: duracaoMs,
    );
  }

  /// Retorna o notificador reativo de tradução do croqui ativo, quando disponível.
  ValueListenable<EstadoTraducaoCroqui>? obterNotificadorTraducao() =>
      DatasetRepository.instance?.gerenciadorTraducao.obterNotificador(cragId);

  /// Registra uma ação do usuário sobre uma escalada destacada no mapa interativo.
  void registrarAcaoEscalada({
    required String nomeSetor,
    required String nomeVia,
    required String acao,
    String origem = 'mapa',
  }) {
    TelemetryService.instance.logAcaoEscalada(
      cragId,
      nomeSetor,
      nomeVia,
      acao,
      origem,
    );
  }

  /// Registra o acionamento do botão de subida na hierarquia de mapas (`Setor -> Grupo -> Geral`).
  void registrarNavegacaoHierarquica(String rotuloDestino) {
    TelemetryService.instance.logNavegacaoHierarquica(cragId, rotuloDestino);
  }

  /// Resolve o índice inicial do item focado em [poiToRefs] com base em [escaladaContextNome].
  static int resolverIndicePorContexto({
    required String markerUid,
    required String? escaladaContextNome,
    required Map<String, List<Mapa_Referencia>> poiToRefs,
    required Map<Mapa_Referencia, ResolvedDataset> refToResolved,
  }) {
    if (escaladaContextNome == null) return 0;
    final refs = poiToRefs[markerUid];
    if (refs == null) return 0;
    for (var i = 0; i < refs.length; i++) {
      final resolved = refToResolved[refs[i]];
      if (resolved?.escalada != null &&
          getEscaladaNome(resolved!.escalada!) == escaladaContextNome) {
        return i;
      }
    }
    return 0;
  }

  /// Localiza um ponto de interesse em [mapa] pelo seu [uid], ou `null` quando ausente.
  static Mapa_PontoDeInteresse? buscarMarcadorPorUid(Mapa mapa, String uid) {
    for (final p in mapa.pontosDeInteresse) {
      if (p.uid == uid) return p;
    }
    return null;
  }

  /// Retorna os pontos de interesse de [mapa] vinculados aos UIDs de [ref].
  static List<Mapa_PontoDeInteresse> obterPontosParaReferencia(
    Mapa mapa,
    Mapa_Referencia? ref,
  ) {
    if (ref == null) return const [];
    final uids = ref.pontosUids.where((uid) => uid.isNotEmpty).toSet();
    return mapa.pontosDeInteresse.where((p) => uids.contains(p.uid)).toList();
  }
}
