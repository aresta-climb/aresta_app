// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import '../../aresta_api/proto/generated/dinamico.pb.dart';
import '../../data/modelos/interacao_via.dart';
import '../../data/modelos/item_fila_interacao.dart';
import '../../data/modelos/mutacao_fila_interacao.dart';
import '../../data/modelos/tipo_ascensao.dart';
import '../../utils/calculadora_delta_grau.dart';

/// Resultado consolidado da projeção comunitária de uma via.
typedef ResultadoSyncEscalada = ({
  DadosComunidadeVia dados,
  Map<String, ({int? deltaGrau, int? grauSugerido})> votosPorAutor,
});

/// Metadados de grau retidos por escalada para re-projeções reativas da borda.
typedef MetadadosGrauEscalada = ({int? codigoGrauOficial, bool ehBoulder});

/// Projetor puro e determinístico da comunidade pública de uma via.
///
/// Combina a base Protobuf da borda (`ComunidadeEscalada`) com o *overlay* otimista
/// recente e a fila pendente local (*outbox*) sob precedência estrutural estrita
/// `outbox > overlayOtimista > base ComunidadePico`, imune a *clock skew*.
abstract final class ProjetorComunidadeBorda {
  static const Map<CategoriaAlertaComunidade_Enum, CategoriaAlertaSeguranca>
  _mapaCategoriaProto = {
    CategoriaAlertaComunidade_Enum.FAUNA: CategoriaAlertaSeguranca.fauna,
    CategoriaAlertaComunidade_Enum.ROCHA_AGARRA_INSTAVEL:
        CategoriaAlertaSeguranca.rochaAgarraInstavel,
    CategoriaAlertaComunidade_Enum.PROTECAO_PRECARIA:
        CategoriaAlertaSeguranca.protecaoPrecaria,
    CategoriaAlertaComunidade_Enum.EXPOSICAO_E4_MAIS:
        CategoriaAlertaSeguranca.exposicaoE4Mais,
  };

  static const Map<TipoAscensaoComunidade_Enum, TipoAscensao>
  _mapaTipoAscensaoProto = {
    TipoAscensaoComunidade_Enum.A_VISTA: TipoAscensao.aVista,
    TipoAscensaoComunidade_Enum.FLASH: TipoAscensao.flash,
    TipoAscensaoComunidade_Enum.TRABALHADO: TipoAscensao.trabalhado,
    TipoAscensaoComunidade_Enum.TENTATIVA: TipoAscensao.tentativa,
  };

  /// Converte [categoria] do Protobuf comunitário para [CategoriaAlertaSeguranca].
  static CategoriaAlertaSeguranca converterCategoriaProto(
    CategoriaAlertaComunidade_Enum categoria,
  ) {
    final convertida = _mapaCategoriaProto[categoria];
    if (convertida == null) {
      throw FormatException(
        'Categoria de alerta inválida no pacote comunitário: $categoria',
      );
    }
    return convertida;
  }

  /// Converte [proto] de alerta ativo da borda preservando integralmente todos os `confirmadoresUids`.
  static AlertaSegurancaVia converterAlertaProto({
    required String picoId,
    required String uidVia,
    required AlertaAtivoComunidade proto,
  }) {
    final confirmadores = <String>{
      proto.autorIdPublico,
      ...proto.confirmadoresUids,
    };
    final detalheLimpo = proto.detalhe.trim();
    return AlertaSegurancaVia(
      uid: proto.uid,
      escaladaUid: uidVia,
      picoId: picoId,
      categoria: converterCategoriaProto(proto.categoria),
      detalhe: detalheLimpo.isEmpty ? null : detalheLimpo,
      autorIdPublico: proto.autorIdPublico,
      autorNomePublico: proto.autorNomePublico,
      criadoEm: DateTime.parse(proto.criadoEm).toUtc(),
      confirmacoesAtivas: confirmadores.length,
      confirmadoresUids: Set.unmodifiable(confirmadores),
    );
  }

  /// Projeta votos, comentários e alertas ativos de [uidVia] aplicando a precedência
  /// estrutural `outbox > overlayOtimista > base`.
  static ResultadoSyncEscalada projetarEscalada({
    required String picoId,
    required String uidVia,
    required ComunidadeEscalada? base,
    required List<ItemFilaInteracao> itensOverlay,
    required List<MutacaoFilaInteracao> mutacoesOverlay,
    required List<ItemFilaInteracao> itensOutbox,
    required List<MutacaoFilaInteracao> mutacoesOutbox,
    required int? codigoGrauOficial,
    required bool ehBoulder,
    required Map<String, String> avataresPorAutor,
  }) {
    // 1. Votos: precedência estrutural outbox > overlay > base (imune a clock skew)
    final votosPorAutor = <String, ({int? deltaGrau, int? grauSugerido})>{};
    if (base != null) {
      for (final v in base.votosGrau) {
        if (v.tipoAscensao == TipoAscensaoComunidade_Enum.TENTATIVA) continue;
        votosPorAutor[v.autorIdPublico] = (
          deltaGrau: v.hasDeltaGrau() ? v.deltaGrau : null,
          grauSugerido: v.hasGrauSugerido() ? v.grauSugerido : null,
        );
      }
    }
    for (final camada in [itensOverlay, itensOutbox]) {
      for (final item in camada) {
        if (item.tipo == TipoFilaInteracao.votoGrau &&
            (item.tipoAscensao == null || item.tipoAscensao!.isCadena)) {
          votosPorAutor[item.autorIdPublico] = (
            deltaGrau: item.deltaGrau,
            grauSugerido: item.grauSugerido,
          );
        }
      }
    }

    // 2. Comentários: precedência estrutural outbox > overlay > base
    final comentariosPorUid = <String, ItemFilaInteracao>{};
    if (base != null) {
      for (final c in base.comentarios) {
        comentariosPorUid[c.uid] = ItemFilaInteracao.comentario(
          id: c.uid,
          picoId: picoId,
          autorIdPublico: c.autorIdPublico,
          autorNomePublico: c.autorNomePublico,
          autorAvatarUrl: c.autorAvatarUrl.trim().isEmpty
              ? null
              : c.autorAvatarUrl.trim(),
          escaladaUid: uidVia,
          textoComentario: c.texto,
          tipoAscensao: _mapaTipoAscensaoProto[c.tipoAscensao],
          criadoEm: DateTime.parse(c.criadoEm).toUtc(),
        );
      }
    }
    _aplicarCamadaComentarios(comentariosPorUid, itensOverlay, mutacoesOverlay);
    _aplicarCamadaComentarios(comentariosPorUid, itensOutbox, mutacoesOutbox);

    final comentariosOrdenados = comentariosPorUid.values.toList()
      ..sort((a, b) => b.criadoEm.compareTo(a.criadoEm));
    final comentarios = comentariosOrdenados
        .map(
          (item) => ComentarioComunidadeVia(
            uid: item.id.trim(),
            autorIdPublico: item.autorIdPublico,
            autorNomePublico: item.autorNomePublico,
            autorAvatarUrl:
                item.autorAvatarUrl ?? avataresPorAutor[item.autorIdPublico],
            criadoEm: item.criadoEm,
            estiloAscensao: item.tipoAscensao,
            texto: item.textoComentario!.trim(),
          ),
        )
        .toList(growable: false);

    // 3. Alertas ativos: precedência estrutural outbox > overlay > base
    final alertas = <AlertaSegurancaVia>[
      if (base != null)
        for (final a in base.alertasAtivos)
          converterAlertaProto(picoId: picoId, uidVia: uidVia, proto: a),
    ];
    _aplicarCamadaAlertas(alertas, itensOverlay, mutacoesOverlay);
    _aplicarCamadaAlertas(alertas, itensOutbox, mutacoesOutbox);
    alertas.sort((a, b) => b.criadoEm.compareTo(a.criadoEm));

    final consenso = consolidarConsensoDeVotos(
      votos: votosPorAutor.values.toList(growable: false),
      codigoGrauOficial: codigoGrauOficial,
      ehBoulder: ehBoulder,
    );
    return (
      dados: DadosComunidadeVia(
        consensoGrau: consenso,
        alertasAtivos: List.unmodifiable(alertas),
        comentarios: List.unmodifiable(comentarios),
      ),
      votosPorAutor: votosPorAutor,
    );
  }

  static void _aplicarCamadaComentarios(
    Map<String, ItemFilaInteracao> porUid,
    List<ItemFilaInteracao> itens,
    List<MutacaoFilaInteracao> mutacoes,
  ) {
    for (final item in itens) {
      if (item.tipo == TipoFilaInteracao.comentario) {
        porUid[item.id] = item;
      }
    }
    for (final m in mutacoes) {
      if (m.tipo == TipoMutacaoFilaInteracao.editarComentario) {
        final atual = porUid[m.alvoUid];
        if (atual != null &&
            atual.autorIdPublico == m.autorIdPublico &&
            m.novoTexto != null) {
          porUid[m.alvoUid] = atual.comTextoComentario(m.novoTexto!);
        }
      } else if (m.tipo == TipoMutacaoFilaInteracao.excluirComentario) {
        final atual = porUid[m.alvoUid];
        if (atual != null && atual.autorIdPublico == m.autorIdPublico) {
          porUid.remove(m.alvoUid);
        }
      }
    }
  }

  static void _aplicarCamadaAlertas(
    List<AlertaSegurancaVia> alertas,
    List<ItemFilaInteracao> itens,
    List<MutacaoFilaInteracao> mutacoes,
  ) {
    for (final item in itens) {
      if (item.tipo == TipoFilaInteracao.alertaSeguranca) {
        final cat = item.categoriaAlerta!;
        final uid = item.alertaAlvoUid!;
        final idxPorUid = alertas.indexWhere((a) => a.uid == uid);
        final idxMesmaCat = idxPorUid >= 0
            ? idxPorUid
            : alertas.indexWhere((a) => a.categoria == cat);
        if (idxMesmaCat >= 0) {
          final existente = alertas[idxMesmaCat];
          final confirmadores = {
            ...existente.confirmadoresUids,
            item.autorIdPublico,
          };
          alertas[idxMesmaCat] = existente.copyWith(
            confirmacoesAtivas: confirmadores.length,
            confirmadoresUids: confirmadores,
            detalhe: item.textoComentario ?? existente.detalhe,
          );
        } else {
          alertas.add(
            AlertaSegurancaVia.criar(
              uid: uid,
              escaladaUid: item.escaladaUid,
              picoId: item.picoId,
              categoria: cat,
              detalhe: item.textoComentario,
              autorIdPublico: item.autorIdPublico,
              autorNomePublico: item.autorNomePublico,
              criadoEm: item.criadoEm,
            ),
          );
        }
      } else if (item.tipo == TipoFilaInteracao.confirmacaoAlerta) {
        final alvoUid = item.alertaAlvoUid!;
        final ativo = item.alertaAtivo!;
        final idx = alertas.indexWhere((a) => a.uid == alvoUid);
        if (idx >= 0) {
          if (ativo) {
            final existente = alertas[idx];
            final confirmadores = {
              ...existente.confirmadoresUids,
              item.autorIdPublico,
            };
            alertas[idx] = existente.copyWith(
              confirmacoesAtivas: confirmadores.length,
              confirmadoresUids: confirmadores,
            );
          } else {
            alertas.removeAt(idx);
          }
        }
      }
    }

    for (final m in mutacoes) {
      if (m.tipo == TipoMutacaoFilaInteracao.editarAlerta) {
        final idx = alertas.indexWhere(
          (a) => a.uid == m.alvoUid && a.foiCriadoPor(m.autorIdPublico),
        );
        if (idx >= 0 && m.novaCategoria != null) {
          final detalheLimpo = m.novoTexto?.trim();
          alertas[idx] = alertas[idx].copyWith(
            categoria: m.novaCategoria,
            detalhe: (detalheLimpo != null && detalheLimpo.isNotEmpty)
                ? detalheLimpo
                : null,
            limparDetalhe: detalheLimpo == null || detalheLimpo.isEmpty,
          );
        }
      } else if (m.tipo == TipoMutacaoFilaInteracao.excluirAlerta) {
        alertas.removeWhere(
          (a) => a.uid == m.alvoUid && a.foiCriadoPor(m.autorIdPublico),
        );
      }
    }
  }
}
