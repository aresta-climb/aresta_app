// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../../aresta_api/proto/generated/croqui.pb.dart';
import '../../navigation/funcoes_navegacao.dart';
import '../../navigation/hierarquia_mapas.dart';
import '../../theme/cores_app.dart';
import '../../view/view_models/alertas_mapa_interativo_view_model.dart';
import '../via/camada_bolhas_alerta_mapa.dart';
import 'geometria_area_mapa.dart';
import 'pintor_marcador_mapa.dart';

/// Contrato de delegação entre [MapaInterativoPage] e um carrossel pai
/// (`MapasCarrosselPage`) para coordenar o swipe horizontal de 1 dedo em visão
/// panorâmica (`scale <= 1.01`) sem conflitar com o pan e zoom do [InteractiveViewer].
class DelegadoArrastoCarrossel {
  final void Function(ScaleStartDetails details) aoIniciarArrasto;
  final void Function(ScaleUpdateDetails details) aoAtualizarArrasto;
  final void Function(ScaleEndDetails details) aoFinalizarArrasto;
  final VoidCallback aoCancelarArrasto;

  const DelegadoArrastoCarrossel({
    required this.aoIniciarArrasto,
    required this.aoAtualizarArrasto,
    required this.aoFinalizarArrasto,
    required this.aoCancelarArrasto,
  });
}

/// Superfície interativa (Dumb UI) que renderiza a imagem base do croqui, as caixas de toque
/// vetoriais ([MarkerPainter]), as bolhas de alerta de segurança ([CamadaBolhasAlertaMapa]) e a
/// coordenação de gestos entre [InteractiveViewer] e [DelegadoArrastoCarrossel].
class CanvasCroquiMapaInterativo extends StatefulWidget {
  final Mapa mapa;
  final Future<ImageProvider?>? imageProviderFuture;
  final TransformationController transformationController;
  final Animation<double> highlightAnimation;
  final AlertasMapaInterativoViewModel alertasViewModel;
  final Map<String, List<Mapa_Referencia>> poiToRefs;
  final String? selectedId;
  final int focusedItemIndex;
  final bool estaAmpliado;
  final Size viewportSize;
  final DelegadoArrastoCarrossel? delegadoArrastoCarrossel;
  final void Function(Size imageSize, BoxConstraints constraints)
  aoAtualizarDimensoesImagem;
  final VoidCallback aoRenderizarPrimeiroQuadro;
  final void Function(
    Mapa_PontoDeInteresse ponto,
    BoxConstraints constraints,
    Size viewportSize,
  )
  aoTocarMarcador;
  final VoidCallback aoDetectarZoomManual;

  const CanvasCroquiMapaInterativo({
    super.key,
    required this.mapa,
    required this.imageProviderFuture,
    required this.transformationController,
    required this.highlightAnimation,
    required this.alertasViewModel,
    required this.poiToRefs,
    required this.selectedId,
    required this.focusedItemIndex,
    required this.estaAmpliado,
    required this.viewportSize,
    required this.delegadoArrastoCarrossel,
    required this.aoAtualizarDimensoesImagem,
    required this.aoRenderizarPrimeiroQuadro,
    required this.aoTocarMarcador,
    required this.aoDetectarZoomManual,
  });

  @override
  State<CanvasCroquiMapaInterativo> createState() =>
      _CanvasCroquiMapaInterativoState();
}

class _CanvasCroquiMapaInterativoState
    extends State<CanvasCroquiMapaInterativo> {
  double _escalaNoInicioDoGesto = 1.0;

  List<Widget> _construirMarcadores(BoxConstraints constraints) {
    if (widget.mapa.larguraMapa == 0 || widget.mapa.alturaMapa == 0) {
      return const [];
    }

    return widget.mapa.pontosDeInteresse.map((ponto) {
      final chaveCanonica = '${widget.mapa.caminhoImagemMapa}#${ponto.uid}';
      final areaInfo = AreaHelper.getAreaInfo(ponto, chaveCache: chaveCanonica);
      if (areaInfo == null) return const SizedBox.shrink();

      final minX = areaInfo.bounds.left;
      final maxX = areaInfo.bounds.right;
      final minY = areaInfo.bounds.top;
      final maxY = areaInfo.bounds.bottom;

      final relLeft = minX / widget.mapa.larguraMapa;
      final relTop = minY / widget.mapa.alturaMapa;
      final relWidth = (maxX - minX) / widget.mapa.larguraMapa;
      final relHeight = (maxY - minY) / widget.mapa.alturaMapa;

      final isLinha =
          ponto.whichTipoArea() == Mapa_PontoDeInteresse_TipoArea.linha;
      if (!isLinha && !widget.poiToRefs.containsKey(ponto.uid)) {
        return const SizedBox.shrink();
      }

      var isSelected = false;
      if (widget.selectedId != null) {
        if (widget.selectedId == ponto.uid) {
          isSelected = true;
        } else {
          final refs = widget.poiToRefs[widget.selectedId!];
          if (refs != null &&
              refs.isNotEmpty &&
              widget.focusedItemIndex < refs.length) {
            isSelected =
                refs[widget.focusedItemIndex].pontosUids.contains(ponto.uid);
          }
        }
      }

      const hitBoxPadding = 4.0;
      return Positioned(
        left: (relLeft * constraints.maxWidth) - hitBoxPadding,
        top: (relTop * constraints.maxHeight) - hitBoxPadding,
        width: (relWidth * constraints.maxWidth) + (hitBoxPadding * 2),
        height: (relHeight * constraints.maxHeight) + (hitBoxPadding * 2),
        child: GestureDetector(
          key: Key('marker_${ponto.uid}'),
          onTap: () => widget.aoTocarMarcador(
            ponto,
            constraints,
            widget.viewportSize,
          ),
          child: CustomPaint(
            painter: MarkerPainter(
              polygon: areaInfo.polygon,
              minX: minX,
              minY: minY,
              mapWidth: widget.mapa.larguraMapa.toDouble(),
              mapHeight: widget.mapa.alturaMapa.toDouble(),
              constraints: constraints,
              isSelected: isSelected,
              highlightIntensity: widget.highlightAnimation.value,
              highlightAnimation: widget.highlightAnimation,
              padding: hitBoxPadding,
              isLinha: isLinha,
              linha: isLinha ? ponto.linha : null,
              corHex: ponto.cor.isNotEmpty ? ponto.cor : null,
              chaveCache: chaveCanonica,
              zoomAtual: widget.transformationController.value
                  .getMaxScaleOnAxis(),
              transformationController: widget.transformationController,
            ),
          ),
        ),
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ImageProvider?>(
      future: widget.imageProviderFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(
            child: CircularProgressIndicator(color: context.colors.rustIron),
          );
        }
        if (!snapshot.hasData || snapshot.data == null) {
          return const SizedBox.shrink();
        }

        return AnimatedOpacity(
          opacity: 1.0,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeIn,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: InteractiveViewer(
              transformationController: widget.transformationController,
              boundaryMargin: EdgeInsets.zero,
              minScale: 1.0,
              maxScale: 10.0,
              constrained: true,
              panEnabled:
                  widget.delegadoArrastoCarrossel == null ||
                  widget.estaAmpliado,
              onInteractionStart: (details) {
                _escalaNoInicioDoGesto = widget.transformationController.value
                    .getMaxScaleOnAxis();
                final delegado = widget.delegadoArrastoCarrossel;
                if (delegado != null &&
                    !widget.estaAmpliado &&
                    details.pointerCount == 1) {
                  delegado.aoIniciarArrasto(details);
                }
              },
              onInteractionUpdate: (details) {
                final delegado = widget.delegadoArrastoCarrossel;
                if (delegado == null) return;
                if (widget.estaAmpliado || details.pointerCount != 1) {
                  delegado.aoCancelarArrasto();
                } else {
                  delegado.aoAtualizarArrasto(details);
                }
              },
              onInteractionEnd: (details) {
                final escalaFinal = widget.transformationController.value
                    .getMaxScaleOnAxis();
                if ((escalaFinal - _escalaNoInicioDoGesto).abs() > 0.05) {
                  widget.aoDetectarZoomManual();
                }
                final delegado = widget.delegadoArrastoCarrossel;
                if (delegado != null) {
                  if (details.pointerCount > 0) {
                    delegado.aoCancelarArrasto();
                  } else {
                    delegado.aoFinalizarArrasto(details);
                  }
                }
              },
              child: Center(
                child: AspectRatio(
                  aspectRatio:
                      widget.mapa.larguraMapa / widget.mapa.alturaMapa,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      widget.aoAtualizarDimensoesImagem(
                        Size(constraints.maxWidth, constraints.maxHeight),
                        constraints,
                      );
                      return RepaintBoundary(
                        child: Stack(
                          children: [
                            Image(
                              image: snapshot.data!,
                              fit: BoxFit.contain,
                              width: constraints.maxWidth,
                              height: constraints.maxHeight,
                              frameBuilder: (
                                context,
                                child,
                                frame,
                                wasSynchronouslyLoaded,
                              ) {
                                if (frame != null || wasSynchronouslyLoaded) {
                                  widget.aoRenderizarPrimeiroQuadro();
                                }
                                return child;
                              },
                              errorBuilder: (_, _, _) => const Center(
                                child: Icon(
                                  Icons.broken_image,
                                  color: Colors.grey,
                                  size: 50,
                                ),
                              ),
                            ),
                            ..._construirMarcadores(constraints),
                            CamadaBolhasAlertaMapa(
                              viewModel: widget.alertasViewModel,
                              transformationController:
                                  widget.transformationController,
                              larguraCanvas: constraints.maxWidth,
                              alturaCanvas: constraints.maxHeight,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Pílula flutuante no canto superior esquerdo do mapa interativo para subir na hierarquia (`Setor -> Grupo -> Geral`).
class BotaoSubidaHierarquiaMapa extends StatelessWidget {
  final String cragId;
  final Pico pico;
  final Setor? setorContext;
  final Grupo? grupoContext;
  final ValueChanged<String> aoRegistrarNavegacao;

  const BotaoSubidaHierarquiaMapa({
    super.key,
    required this.cragId,
    required this.pico,
    required this.setorContext,
    required this.grupoContext,
    required this.aoRegistrarNavegacao,
  });

  @override
  Widget build(BuildContext context) {
    final upDest = MapHierarchyResolver.resolveUpDestination(
      pico: pico,
      setorContext: setorContext,
      grupoContext: grupoContext,
    );
    if (upDest == null) return const SizedBox.shrink();

    return Positioned(
      top: 10,
      left: 10,
      child: SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.45,
          ),
          child: ActionChip(
            side: BorderSide.none,
            backgroundColor: AppColors.brandColor,
            avatar: const Icon(
              Icons.turn_left_outlined,
              color: Colors.white,
              size: 18,
            ),
            label: Text(
              upDest.label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
              overflow: TextOverflow.ellipsis,
            ),
            onPressed: () {
              aoRegistrarNavegacao(upDest.label);
              AppNav.toMapas(context, cragId: cragId, mapas: upDest.mapasData);
            },
          ),
        ),
      ),
    );
  }
}
