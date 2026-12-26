// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../aresta_api/proto/generated/croqui.pb.dart';
import '../../data/modelos/traducao_croqui.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../navigation/arvore_navegacao.dart';
import '../../navigation/funcoes_navegacao.dart';
import '../../theme/cores_app.dart';
import '../../utils/consolidador_modalidades.dart';
import '../../utils/consulta_dataset.dart';
import '../../utils/extrator_rotulos_referencia.dart';
import '../../view/function_library/biblioteca_funcoes_comuns.dart';
import '../../view/function_library/via_functions.dart';
import '../badges_modalidades.dart';

/// Cartão flutuante declarativo (Dumb UI) exibido na base do `MapaInterativoPage`
/// ao selecionar um POI associado a uma ou mais referências de Escalada, Setor ou Grupo.
class CartaoFlutuanteMapaInterativo extends StatelessWidget {
  final String cragId;
  final Mapa mapa;
  final List<Mapa_Referencia> referencias;
  final Map<Mapa_Referencia, ResolvedDataset> referenciasResolvidas;
  final int indiceFocado;
  final String? initialSelectedId;
  final bool popOnActionIfOriginal;
  final Setor? setorContext;
  final Grupo? grupoContext;
  final ValueListenable<EstadoTraducaoCroqui>? notificadorTraducao;
  final ValueChanged<int> aoMudarIndiceFocado;
  final VoidCallback aoFechar;
  final void Function(String nomeVia, String acao) aoRegistrarAcaoEscalada;

  const CartaoFlutuanteMapaInterativo({
    super.key,
    required this.cragId,
    required this.mapa,
    required this.referencias,
    required this.referenciasResolvidas,
    required this.indiceFocado,
    required this.initialSelectedId,
    required this.popOnActionIfOriginal,
    required this.setorContext,
    required this.grupoContext,
    required this.notificadorTraducao,
    required this.aoMudarIndiceFocado,
    required this.aoFechar,
    required this.aoRegistrarAcaoEscalada,
  });

  @override
  Widget build(BuildContext context) {
    if (referencias.isEmpty) return const SizedBox.shrink();

    Widget content;
    if (referencias.length > 1) {
      void changeItem(int newIndex) {
        if (newIndex < 0 || newIndex >= referencias.length) return;
        aoMudarIndiceFocado(newIndex);
      }

      final refAtiva = referencias[indiceFocado];
      content = GestureDetector(
        onHorizontalDragEnd: (details) {
          final velocity = details.primaryVelocity ?? 0.0;
          if (velocity > 0 && indiceFocado > 0) {
            changeItem(indiceFocado - 1);
          } else if (velocity < 0 && indiceFocado < referencias.length - 1) {
            changeItem(indiceFocado + 1);
          }
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left),
                    color: indiceFocado > 0
                        ? rustIron
                        : fishBone.withValues(alpha: 0.3),
                    onPressed: indiceFocado > 0
                        ? () => changeItem(indiceFocado - 1)
                        : null,
                  ),
                  ...List.generate(referencias.length, (index) {
                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: index == indiceFocado
                            ? rustIron
                            : fishBone.withValues(alpha: 0.3),
                      ),
                    );
                  }),
                  IconButton(
                    icon: const Icon(Icons.chevron_right),
                    color: indiceFocado < referencias.length - 1
                        ? rustIron
                        : fishBone.withValues(alpha: 0.3),
                    onPressed: indiceFocado < referencias.length - 1
                        ? () => changeItem(indiceFocado + 1)
                        : null,
                  ),
                ],
              ),
            ),
            Flexible(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: KeyedSubtree(
                  key: ValueKey(indiceFocado),
                  child: _construirConteudoResolvido(
                    context,
                    refAtiva,
                    referenciasResolvidas[refAtiva]!,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    } else {
      content = _construirConteudoResolvido(
        context,
        referencias.first,
        referenciasResolvidas[referencias.first]!,
      );
    }

    return GestureDetector(
      onTap: () {},
      child: Card(
        color: context.colors.caveShadow,
        elevation: 8,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: context.colors.graniteEdge, width: 1),
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.5,
          ),
          child: content,
        ),
      ),
    );
  }

  Widget _construirConteudoResolvido(
    BuildContext context,
    Mapa_Referencia ref,
    ResolvedDataset resolved,
  ) {
    if (resolved.escalada != null) {
      return _construirCartaoEscalada(context, ref, resolved.escalada!);
    }
    if (resolved.setor != null) {
      return _construirCartaoSetor(context, ref, resolved.setor!);
    }
    if (resolved.grupo != null) {
      return _construirCartaoGrupo(context, ref, resolved.grupo!);
    }
    return const SizedBox.shrink();
  }

  Widget _construirCartaoEscalada(
    BuildContext context,
    Mapa_Referencia ref,
    Escalada escalada,
  ) {
    var title = '';
    var subtitle = '';
    String? descricao;

    final modalidade = getModalidadeEscalada(escalada);
    final protecoes = getProtecoesString(escalada);

    switch (escalada.whichTipo()) {
      case Escalada_Tipo.viaEsportiva:
        title = escalada.viaEsportiva.nome;
        final grau = formatGradeString(escalada.viaEsportiva.dificuldade.name);
        subtitle = [
          modalidade,
          if (grau.isNotEmpty) grau,
          if (protecoes.isNotEmpty) protecoes,
        ].join(' | ');
        descricao = escalada.viaEsportiva.descricao;
      case Escalada_Tipo.boulder:
        title = escalada.boulder.nome;
        final grau = formatGradeString(escalada.boulder.dificuldade.name);
        subtitle = [modalidade, if (grau.isNotEmpty) grau].join(' | ');
        descricao = escalada.boulder.descricao;
      case Escalada_Tipo.viaMovel:
        title = escalada.viaMovel.nome;
        final grau = formatGradeString(escalada.viaMovel.dificuldade.name);
        subtitle = [
          modalidade,
          if (grau.isNotEmpty) grau,
          if (protecoes.isNotEmpty) protecoes,
        ].join(' | ');
        descricao = escalada.viaMovel.descricao;
      case Escalada_Tipo.viaMultiplasEnfiadas:
        title = escalada.viaMultiplasEnfiadas.nome;
        final grau = formatGradeString(
          escalada.viaMultiplasEnfiadas.dificuldadeMaxima.name,
        );
        subtitle = [
          modalidade,
          if (grau.isNotEmpty) grau,
          if (protecoes.isNotEmpty) protecoes,
        ].join(' | ');
        descricao = escalada.viaMultiplasEnfiadas.descricao;
      case Escalada_Tipo.highline:
        title = escalada.highline.nome;
        subtitle = '$modalidade | ${escalada.highline.distancia}m';
        descricao = escalada.highline.descricao;
      default:
        break;
    }

    final resolved = referenciasResolvidas[ref];
    final rotuloRef = extrairRotuloReferencia(mapa, ref);

    Widget construirCartao(EstadoTraducaoCroqui? estadoTraducao) {
      var previewDescricao = '';
      if (descricao != null && descricao.isNotEmpty) {
        final textoTraduzido =
            estadoTraducao
                ?.resolver(
                  escalada.uid,
                  CamposTraducaoCroqui.descricao,
                  descricao,
                )
                .texto ??
            descricao;
        previewDescricao = stripMarkdownForSubtitle(textoTraduzido);
      }

      return _construirCartaoBase(
        context: context,
        title: title,
        subtitle: subtitle,
        description: previewDescricao.isNotEmpty ? previewDescricao : null,
        resolvedLabel: rotuloRef,
        onClose: aoFechar,
        actionLabel: context.textos.pico.croquiMaisInfo,
        onAction: () {
          final isOriginal =
              initialSelectedId != null &&
              ref.pontosUids.contains(initialSelectedId);
          if (isOriginal && popOnActionIfOriginal) {
            AppNav.back(context);
          } else {
            aoRegistrarAcaoEscalada(title, 'abrir_detalhes');
            AppNav.toVia(
              context,
              cragId: cragId,
              escalada: escalada,
              setor: resolved?.setor,
              grupo: resolved?.grupo,
            );
          }
        },
        secondaryActionLabel: escalada.mapas.isNotEmpty
            ? context.textos.pico.croquiVerMapas
            : null,
        onSecondaryAction: escalada.mapas.isNotEmpty
            ? () {
                aoRegistrarAcaoEscalada(title, 'abrir_mapas_escalada');
                final mapasData = resolved!.resolverCarrosselUnificado();
                AppNav.toMapas(context, cragId: cragId, mapas: mapasData);
              }
            : null,
      );
    }

    final traducaoListenable = notificadorTraducao;
    if (traducaoListenable == null) {
      return construirCartao(null);
    }
    return ValueListenableBuilder<EstadoTraducaoCroqui>(
      valueListenable: traducaoListenable,
      builder: (context, estadoTraducao, _) => construirCartao(estadoTraducao),
    );
  }

  Widget _construirCartaoSetor(
    BuildContext context,
    Mapa_Referencia ref,
    Setor setor,
  ) {
    final itens = ConsolidadorModalidades.consolidarSetor(setor);
    final resolved = referenciasResolvidas[ref];
    return _construirCartaoBase(
      context: context,
      title: setor.nome,
      badges: itens.isNotEmpty ? BadgesModalidades(itens: itens) : null,
      resolvedLabel: extrairRotuloReferencia(mapa, ref),
      onClose: aoFechar,
      actionLabel: context.textos.pico.croquiIrParaSetor,
      onAction: () => AppNav.toSetor(context, setor: setor),
      secondaryActionLabel: setor.mapas.isNotEmpty
          ? context.textos.pico.croquiVerMapas
          : null,
      onSecondaryAction: setor.mapas.isNotEmpty
          ? () {
              final mapasData = setor.mapas
                  .map(
                    (m) => CarrosselItemData(
                      mapaCaminhoImagem: m.caminhoImagemMapa,
                      setorContextNome: setor.nome,
                      grupoContextNome: resolved?.grupo?.nome,
                    ),
                  )
                  .toList();
              AppNav.toMapas(
                context,
                cragId: cragId,
                mapas: mapasData,
                initialIndex: 0,
              );
            }
          : null,
    );
  }

  Widget _construirCartaoGrupo(
    BuildContext context,
    Mapa_Referencia ref,
    Grupo grupo,
  ) {
    final itens = ConsolidadorModalidades.consolidarGrupo(grupo);
    var totalEscaladas = 0;
    for (final s in grupo.setores) {
      if (s.hasConteudo()) {
        totalEscaladas += s.conteudo.escaladas.length;
      }
    }
    if (totalEscaladas == 0 && grupo.hasPrecomputados()) {
      totalEscaladas = grupo.precomputados.totalEscaladas;
    }
    final resumoTexto = ConsolidadorModalidades.formatarResumoGrupo(
      totalSetores: grupo.setores.length,
      totalEscaladas: totalEscaladas,
    );

    return _construirCartaoBase(
      context: context,
      title: grupo.nome,
      subtitle: resumoTexto,
      badges: itens.isNotEmpty ? BadgesModalidades(itens: itens) : null,
      resolvedLabel: extrairRotuloReferencia(mapa, ref),
      onClose: aoFechar,
      actionLabel: context.textos.pico.croquiIrParaGrupo,
      onAction: () => AppNav.toGrupo(context, grupo: grupo),
      secondaryActionLabel: grupo.mapas.isNotEmpty
          ? context.textos.pico.croquiVerMapas
          : null,
      onSecondaryAction: grupo.mapas.isNotEmpty
          ? () {
              final mapasData = grupo.mapas
                  .map(
                    (m) => CarrosselItemData(
                      mapaCaminhoImagem: m.caminhoImagemMapa,
                      grupoContextNome: grupo.nome,
                    ),
                  )
                  .toList();
              AppNav.toMapas(
                context,
                cragId: cragId,
                mapas: mapasData,
                initialIndex: 0,
              );
            }
          : null,
    );
  }

  Widget _construirCartaoBase({
    required BuildContext context,
    required String title,
    String? subtitle,
    Widget? badges,
    String? description,
    required String resolvedLabel,
    required VoidCallback onClose,
    required String actionLabel,
    required VoidCallback onAction,
    String? secondaryActionLabel,
    VoidCallback? onSecondaryAction,
  }) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          if (resolvedLabel.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: rustIron.withValues(alpha: 0.5),
                                ),
                              ),
                              child: Text(
                                resolvedLabel,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          if (title.toUpperCase() !=
                              resolvedLabel.toUpperCase())
                            Text(
                              title,
                              style: TextStyle(
                                color: rustIron,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                        ],
                      ),
                      if (subtitle != null && subtitle.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          style: TextStyle(
                            color: context.colors.ashGrey,
                            fontSize: 14,
                          ),
                        ),
                      ],
                      if (badges != null) ...[
                        const SizedBox(height: 6),
                        badges,
                      ],
                      if (description != null && description.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: onClose,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: Row(
                children: [
                  if (secondaryActionLabel != null &&
                      onSecondaryAction != null) ...[
                    Expanded(
                      child: TextButton.icon(
                        onPressed: onSecondaryAction,
                        icon: const Icon(
                          Icons.map,
                          color: Colors.white,
                          size: 16,
                        ),
                        label: Text(
                          secondaryActionLabel,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: TextButton.icon(
                      onPressed: onAction,
                      icon: const Icon(
                        Icons.open_in_new,
                        color: AppColors.brandColor,
                        size: 16,
                      ),
                      label: Text(
                        actionLabel,
                        style: const TextStyle(
                          color: AppColors.brandColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
