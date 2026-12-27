// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../../aresta_api/proto/generated/croqui.pb.dart';
import '../../data/modelos/traducao_croqui.dart';
import '../../navigation/funcoes_navegacao.dart';
import '../../theme/cores_app.dart';
import '../../utils/matematica_layout_segura.dart';
import '../../view/function_library/biblioteca_funcoes_comuns.dart';
import '../../view/function_library/markdown_offline.dart';
import '../mapa_thumbnail.dart';
import '../navegacao/botao_voltar_com_retorno_inicio.dart';
import '../traducao/selo_transparencia_traducao.dart';

/// Cabeçalho colapsável (`SliverAppBar`) compartilhado entre `SetorPage` e `GrupoPage`,
/// exibindo capa fotográfica animada com gradientes de contraste ou barra compacta quando sem capa.
class CabecalhoSliverExploracaoCroqui extends StatelessWidget {
  final String titulo;
  final bool temCapa;
  final Future<ImageProvider?>? coverProviderFuture;
  final bool mostrarCompartilhar;
  final String tooltipCompartilhar;
  final VoidCallback aoCompartilhar;

  const CabecalhoSliverExploracaoCroqui({
    super.key,
    required this.titulo,
    required this.temCapa,
    required this.coverProviderFuture,
    required this.mostrarCompartilhar,
    required this.tooltipCompartilhar,
    required this.aoCompartilhar,
  });

  @override
  Widget build(BuildContext context) {
    return SliverAppBar(
      expandedHeight: temCapa ? 300.0 : null,
      pinned: true,
      backgroundColor: context.colors.deepBasalt,
      iconTheme: IconThemeData(color: context.colors.chalkWhite),
      leading:
          ModalRoute.of(context)?.canPop == true || AppNav.canGoBack(context)
          ? const BotaoVoltarComRetornoInicio()
          : null,
      title: !temCapa
          ? Text(
              titulo.toUpperCase(),
              style: const TextStyle(
                fontFamily: 'BebasNeue',
                fontFamilyFallback: ['Montserrat', 'NotoSansArabic'],
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            )
          : null,
      centerTitle: false,
      actions: [
        if (mostrarCompartilhar)
          IconButton(
            icon: Icon(Icons.share_outlined, color: context.colors.chalkWhite),
            tooltip: tooltipCompartilhar,
            onPressed: aoCompartilhar,
          ),
        buildFeedbackButton(context, color: context.colors.chalkWhite),
        const SizedBox(width: 8),
      ],
      flexibleSpace: temCapa
          ? LayoutBuilder(
              builder: (context, constraints) {
                final top = constraints.biggest.height;
                final collapsedHeight =
                    MediaQuery.of(context).padding.top + kToolbarHeight;
                const expandedHeight = 300.0;
                final faixa = expandedHeight - collapsedHeight;
                final t = clampSeguro(
                  faixa > 0 ? (top - collapsedHeight) / faixa : 0.0,
                  0.0,
                  1.0,
                );

                return Stack(
                  fit: StackFit.expand,
                  children: [
                    FlexibleSpaceBar(
                      background: FutureBuilder<ImageProvider?>(
                        future: coverProviderFuture,
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return Container(color: context.colors.deepBasalt);
                          }
                          if (snapshot.hasData && snapshot.data != null) {
                            return Stack(
                              fit: StackFit.expand,
                              children: [
                                Image(
                                  image: snapshot.data!,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) =>
                                      const SizedBox.shrink(),
                                ),
                                Positioned(
                                  top: 0,
                                  left: 0,
                                  right: 0,
                                  height: 200,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Colors.black,
                                          Colors.black.withValues(alpha: 0.7),
                                          Colors.transparent,
                                        ],
                                        stops: const [0.0, 0.4, 1.0],
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  bottom: 0,
                                  left: 0,
                                  right: 0,
                                  height: 200,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.bottomCenter,
                                        end: Alignment.topCenter,
                                        colors: [
                                          Colors.black.withValues(alpha: 0.9),
                                          Colors.black.withValues(alpha: 0.6),
                                          Colors.transparent,
                                        ],
                                        stops: const [0.0, 0.4, 1.0],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            );
                          }
                          return Container(color: context.colors.deepBasalt);
                        },
                      ),
                    ),
                    Positioned(
                      left: 16 + (56 * (1 - t)),
                      right: 16 + (72 * (1 - t)),
                      bottom: 16,
                      child: Text(
                        titulo.toUpperCase(),
                        style: TextStyle(
                          fontFamily: 'BebasNeue',
                          fontFamilyFallback: const [
                            'Montserrat',
                            'NotoSansArabic',
                          ],
                          fontSize: 20 + (8 * t),
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        maxLines: t > 0.5 ? 2 : 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                );
              },
            )
          : null,
    );
  }
}

/// Bloco introdutório (Dumb UI) de `SetorPage` e `GrupoPage` exibindo descrição traduzida em Markdown,
/// miniatura do mapa topográfico ([MapaThumbnail]) e barra dinâmica de abas de modalidade ([TabBar]).
class SecaoIntroducaoExploracaoCroqui extends StatelessWidget {
  final String cragId;
  final String entidadeUid;
  final String nomeContexto;
  final String descricaoOriginal;
  final EstadoTraducaoCroqui? estadoTraducao;
  final VoidCallback? aoAlternarOriginal;
  final List<Mapa> mapasValidos;
  final Setor? setorContext;
  final Grupo? grupoContext;
  final TabController? tabController;
  final List<String> rotulosAbas;
  final VoidCallback aoTocarAba;

  const SecaoIntroducaoExploracaoCroqui({
    super.key,
    required this.cragId,
    required this.entidadeUid,
    required this.nomeContexto,
    required this.descricaoOriginal,
    required this.estadoTraducao,
    required this.aoAlternarOriginal,
    required this.mapasValidos,
    this.setorContext,
    this.grupoContext,
    required this.tabController,
    required this.rotulosAbas,
    required this.aoTocarAba,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final descResolvida =
        estadoTraducao
            ?.resolver(
              entidadeUid,
              CamposTraducaoCroqui.descricao,
              descricaoOriginal,
            )
            .texto ??
        descricaoOriginal;
    final statusSelo =
        estadoTraducao?.avaliarStatusSecao([
          CampoTraduzivelReferencia(
            uid: entidadeUid,
            campo: CamposTraducaoCroqui.descricao,
            textoOriginal: descricaoOriginal,
          ),
        ]) ??
        StatusTransparenciaTraducao.nenhum;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (descricaoOriginal.isNotEmpty)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (statusSelo != StatusTransparenciaTraducao.nenhum &&
                    estadoTraducao != null) ...[
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: SeloTransparenciaTraducao(
                      status: statusSelo,
                      siglaIdiomaOriginal:
                          estadoTraducao!.resolvedor.siglaIdiomaOriginal,
                      aoAlternarOriginal: aoAlternarOriginal,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                OfflineMarkdown(data: descResolvida, cragId: cragId),
              ],
            ),
          ),
        if (mapasValidos.isNotEmpty)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 12),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: AspectRatio(
                aspectRatio:
                    mapasValidos.first.larguraMapa /
                    mapasValidos.first.alturaMapa,
                child: MapaThumbnail(
                  mapas: mapasValidos,
                  cragId: cragId,
                  setorContext: setorContext,
                  grupoContext: grupoContext,
                  nomeContexto: nomeContexto,
                ),
              ),
            ),
          ),
        if (rotulosAbas.length > 1 && tabController != null)
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: BoxDecoration(
              color: colors.caveShadow,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: colors.graniteEdge),
            ),
            child: TabBar(
              controller: tabController,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              labelPadding: const EdgeInsets.symmetric(horizontal: 14),
              indicatorColor: colors.rustIron,
              indicatorWeight: 3,
              labelColor: colors.chalkWhite,
              unselectedLabelColor: colors.ashGrey,
              dividerColor: Colors.transparent,
              onTap: (_) => aoTocarAba(),
              labelStyle: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
              tabs: rotulosAbas.map((rotulo) => Tab(text: rotulo)).toList(),
            ),
          ),
      ],
    );
  }
}
