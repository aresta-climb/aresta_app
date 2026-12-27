// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../aresta_api/proto/generated/croqui.pb.dart';
import '../idioma/controlador_idioma_app.dart';
import '../navigation/funcoes_navegacao.dart';
import '../theme/cores_app.dart';
import '../utils/consulta_dataset.dart';
import '../view/function_library/biblioteca_funcoes_comuns.dart';
import '../view/function_library/via_functions.dart';
import '../view/view_models/alertas_mapa_interativo_view_model.dart';
import '../view/view_models/mapa_interativo_view_model.dart';
import '../widgets/mapa_interativo/canvas_croqui_mapa_interativo.dart';
import '../widgets/mapa_interativo/cartao_flutuante_mapa_interativo.dart';
import '../widgets/mapa_interativo/geometria_area_mapa.dart';
import '../widgets/navegacao/botao_voltar_com_retorno_inicio.dart';

export '../widgets/mapa_interativo/canvas_croqui_mapa_interativo.dart';
export '../widgets/mapa_interativo/geometria_area_mapa.dart';
export '../widgets/mapa_interativo/pintor_marcador_mapa.dart';
export '../widgets/mapa_interativo/resolvedor_contexto_mapa.dart';

/// Página coordenadora (Dumb UI / MVVM) para visualização e interação com croquis topográficos offline.
class MapaInterativoPage extends StatefulWidget {
  final Pico pico;
  final Mapa mapa;
  final String cragId;
  final bool autoZoomEnabled;
  final ImageProvider? imageProviderOverride;
  final Future<ImageProvider?>? imageProviderFutureOverride;
  final String? initialSelectedId;
  final Setor? setorContext;
  final Grupo? grupoContext;
  final String? escaladaContextNome;
  final bool hideAppBar;
  final bool popOnActionIfOriginal;
  final DelegadoArrastoCarrossel? delegadoArrastoCarrossel;

  const MapaInterativoPage({
    super.key,
    required this.pico,
    required this.mapa,
    required this.cragId,
    this.autoZoomEnabled = true,
    this.imageProviderOverride,
    this.imageProviderFutureOverride,
    this.initialSelectedId,
    this.setorContext,
    this.grupoContext,
    this.escaladaContextNome,
    this.hideAppBar = false,
    this.popOnActionIfOriginal = true,
    this.delegadoArrastoCarrossel,
  });

  @override
  State<MapaInterativoPage> createState() => _MapaInterativoPageState();
}

class _MapaInterativoPageState extends State<MapaInterativoPage>
    with TickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  static const double _limiarEscalaAmpliada = 1.01;

  @override
  bool get wantKeepAlive => true;

  String? _selectedId;
  late TransformationController _transformationController;
  late AnimationController _animationController;
  Animation<Matrix4>? _zoomAnimation;
  late AnimationController _highlightController;
  late Animation<double> _highlightAnimation;

  final Map<String, List<Mapa_Referencia>> _poiToRefs = {};
  final Map<Mapa_Referencia, ResolvedDataset> _refToResolved = {};
  late MapaInterativoViewModel _mapaViewModel;
  late final AlertasMapaInterativoViewModel _alertasViewModel;
  Future<ImageProvider?>? _imageProviderFuture;
  late bool _autoZoomEnabled;
  bool _initialZoom = false;
  Size? _imageSize;
  Size? _viewportSize;
  int _focusedItemIndex = 0;

  bool _usuarioAjustouZoomManualmente = false;
  bool _estaAmpliado = false;
  DateTime? _ultimoToqueTimestamp;
  Offset? _ultimaPosicaoToque;
  late Stopwatch _cronometroAberturaMapa;
  bool _medicaoMapaConcluida = false;

  @override
  void initState() {
    super.initState();
    _mapaViewModel = MapaInterativoViewModel(cragId: widget.cragId);
    _cronometroAberturaMapa = Stopwatch()..start();
    _medicaoMapaConcluida = false;
    _mapaViewModel.iniciarMonitoramentoFluidez();
    _autoZoomEnabled = widget.autoZoomEnabled;
    _transformationController = TransformationController()
      ..addListener(_aoAlterarTransformacao);
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    )..addListener(() {
        if (_zoomAnimation != null) {
          _transformationController.value = _zoomAnimation!.value;
        }
      });

    _highlightController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _highlightAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _highlightController, curve: Curves.elasticOut),
    );

    _buildReferenceMaps();
    _alertasViewModel = AlertasMapaInterativoViewModel(
      picoId: widget.cragId,
      mapa: widget.mapa,
      referenciasResolvidas: _refToResolved,
    );

    if (widget.initialSelectedId != null) {
      _selectedId = widget.initialSelectedId;
      _focusedItemIndex = MapaInterativoViewModel.resolverIndicePorContexto(
        markerUid: _selectedId!,
        escaladaContextNome: widget.escaladaContextNome,
        poiToRefs: _poiToRefs,
        refToResolved: _refToResolved,
      );
    }
    _updateFeedbackNode();
    _imageProviderFuture = _obterFuturoImagem();
  }

  @override
  void didUpdateWidget(MapaInterativoPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    _buildReferenceMaps();
    _alertasViewModel.atualizarContextoMapa(
      mapa: widget.mapa,
      referenciasResolvidas: _refToResolved,
    );

    final imageChanged =
        widget.mapa.caminhoImagemMapa != oldWidget.mapa.caminhoImagemMapa ||
        widget.imageProviderOverride != oldWidget.imageProviderOverride ||
        widget.imageProviderFutureOverride !=
            oldWidget.imageProviderFutureOverride;
    if (imageChanged) {
      _cronometroAberturaMapa = Stopwatch()..start();
      _medicaoMapaConcluida = false;
      _imageProviderFuture = _obterFuturoImagem();
    }

    final selectionChanged =
        widget.initialSelectedId != oldWidget.initialSelectedId ||
        widget.escaladaContextNome != oldWidget.escaladaContextNome;
    if (selectionChanged) {
      _selectedId = widget.initialSelectedId;
      _focusedItemIndex = _selectedId != null
          ? MapaInterativoViewModel.resolverIndicePorContexto(
              markerUid: _selectedId!,
              escaladaContextNome: widget.escaladaContextNome,
              poiToRefs: _poiToRefs,
              refToResolved: _refToResolved,
            )
          : 0;
      _usuarioAjustouZoomManualmente = false;
      _updateFeedbackNode();

      if (_autoZoomEnabled && _selectedId != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          final targetMarker = MapaInterativoViewModel.buscarMarcadorPorUid(
            widget.mapa,
            _selectedId!,
          );
          if (targetMarker != null &&
              _imageSize != null &&
              _viewportSize != null) {
            final refs = _poiToRefs[targetMarker.uid];
            if (refs != null &&
                refs.isNotEmpty &&
                _focusedItemIndex < refs.length) {
              final ref = refs[_focusedItemIndex];
              _zoomToPoints(
                MapaInterativoViewModel.obterPontosParaReferencia(
                  widget.mapa,
                  ref,
                ),
                _imageSize!,
                _viewportSize!,
                ref: ref,
              );
            } else {
              _zoomToPoints([targetMarker], _imageSize!, _viewportSize!);
            }
          }
        });
      }
    }
    setState(() {});
  }

  Future<ImageProvider?> _obterFuturoImagem() {
    if (widget.imageProviderFutureOverride != null) {
      return widget.imageProviderFutureOverride!;
    }
    if (widget.imageProviderOverride != null) {
      return Future.value(widget.imageProviderOverride);
    }
    return _mapaViewModel.resolverProvedorImagemMapa(
      widget.mapa.caminhoImagemMapa,
    );
  }

  void _buildReferenceMaps() {
    _mapaViewModel = MapaInterativoViewModel(cragId: widget.cragId);
    final resolvidos = _mapaViewModel.construirMapasReferencia(
      pico: widget.pico,
      mapa: widget.mapa,
      setorContext: widget.setorContext,
      grupoContext: widget.grupoContext,
    );
    _poiToRefs
      ..clear()
      ..addAll(resolvidos.poiParaReferencias);
    _refToResolved
      ..clear()
      ..addAll(resolvidos.referenciaParaResolvido);
  }

  void _updateFeedbackNode() {
    _mapaViewModel.atualizarNoFeedbackAtivo(
      selectedId: _selectedId,
      focusedItemIndex: _focusedItemIndex,
      mapa: widget.mapa,
      poiToRefs: _poiToRefs,
      refToResolved: _refToResolved,
    );
  }

  void _aoAlterarTransformacao() {
    final ampliado =
        _transformationController.value.getMaxScaleOnAxis() >
        _limiarEscalaAmpliada;
    if (ampliado == _estaAmpliado) return;
    setState(() {
      _estaAmpliado = ampliado;
    });
  }

  @override
  void dispose() {
    _mapaViewModel.encerrarSessaoMapa();
    widget.delegadoArrastoCarrossel?.aoCancelarArrasto();
    _transformationController.removeListener(_aoAlterarTransformacao);
    _animationController.dispose();
    _highlightController.dispose();
    _transformationController.dispose();
    _alertasViewModel.dispose();
    super.dispose();
  }

  void _animarMatrizAlvo(Matrix4 targetMatrix) {
    _zoomAnimation = Matrix4Tween(
      begin: _transformationController.value,
      end: targetMatrix,
    ).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _animationController.forward(from: 0);
  }

  void _onMarkerTap(
    Mapa_PontoDeInteresse marker,
    BoxConstraints constraints,
    Size viewportSize, {
    bool isUserInteraction = true,
  }) {
    setState(() {
      _selectedId = marker.uid;
      _focusedItemIndex = !isUserInteraction
          ? MapaInterativoViewModel.resolverIndicePorContexto(
              markerUid: marker.uid,
              escaladaContextNome: widget.escaladaContextNome,
              poiToRefs: _poiToRefs,
              refToResolved: _refToResolved,
            )
          : 0;
      _updateFeedbackNode();
    });

    final refs = _poiToRefs[marker.uid];
    if (refs != null && refs.isNotEmpty) {
      final ref = refs[_focusedItemIndex];
      final resolved = _refToResolved[ref];
      if (isUserInteraction && resolved?.escalada != null) {
        _mapaViewModel.registrarAcaoEscalada(
          nomeSetor: widget.setorContext?.nome ?? 'Geral',
          nomeVia: getEscaladaNome(resolved!.escalada!),
          acao: 'selecionar_no_mapa',
        );
      }
      if (_autoZoomEnabled) {
        _zoomToPoints(
          MapaInterativoViewModel.obterPontosParaReferencia(widget.mapa, ref),
          Size(constraints.maxWidth, constraints.maxHeight),
          viewportSize,
          ref: ref,
        );
      }
    } else if (marker.whichTipoArea() == Mapa_PontoDeInteresse_TipoArea.linha &&
        _autoZoomEnabled) {
      _zoomToPoints(
        [marker],
        Size(constraints.maxWidth, constraints.maxHeight),
        viewportSize,
      );
    }
  }

  void _zoomToPoints(
    List<Mapa_PontoDeInteresse> pontos,
    Size childSize,
    Size viewportSize, {
    Mapa_Referencia? ref,
  }) {
    final targetMatrix =
        CalculadoraCameraMapaInterativo.calcularMatrizFocoPontos(
          mapa: widget.mapa,
          pontos: pontos,
          childSize: childSize,
          viewportSize: viewportSize,
          escalaAtual: _transformationController.value.getMaxScaleOnAxis(),
          usuarioAjustouZoomManualmente: _usuarioAjustouZoomManualmente,
          ref: ref,
          referenciaResolvida: ref != null ? _refToResolved[ref] : null,
        );
    if (targetMatrix != null) {
      _animarMatrizAlvo(targetMatrix);
    }
  }

  void _aoExecutarDuploToque(TapDownDetails details, Size viewportSize) {
    final resultado = CalculadoraCameraMapaInterativo.calcularDuploToque(
      matrizAtual: _transformationController.value,
      posicaoLocal: details.localPosition,
      viewportSize: viewportSize,
    );
    _usuarioAjustouZoomManualmente = resultado.ajustouManualmente;
    _animarMatrizAlvo(resultado.matrizAlvo);
  }

  void _recentralizarImagem() {
    _usuarioAjustouZoomManualmente = false;
    _animarMatrizAlvo(Matrix4.identity());
  }

  void _aoMudarIndiceFocadoNoCartao(int novoIndice, Size viewportSize) {
    if (_selectedId == null) return;
    final refs = _poiToRefs[_selectedId!];
    if (refs == null || novoIndice < 0 || novoIndice >= refs.length) return;
    setState(() {
      _focusedItemIndex = novoIndice;
      _updateFeedbackNode();
    });

    final newRef = refs[novoIndice];
    final newResolved = _refToResolved[newRef];
    if (newResolved?.escalada != null) {
      _mapaViewModel.registrarAcaoEscalada(
        nomeSetor: widget.setorContext?.nome ?? 'Geral',
        nomeVia: getEscaladaNome(newResolved!.escalada!),
        acao: 'selecionar_no_mapa',
        origem: 'mapa_swipe',
      );
    }
    if (_autoZoomEnabled && _imageSize != null) {
      _zoomToPoints(
        MapaInterativoViewModel.obterPontosParaReferencia(widget.mapa, newRef),
        _imageSize!,
        viewportSize,
        ref: newRef,
      );
    }
  }

  void _aoAtualizarDimensoesImagem(
    Size imageSize,
    BoxConstraints constraints,
    Size viewportSize,
  ) {
    _imageSize = imageSize;
    if (!_initialZoom && _selectedId != null && _autoZoomEnabled) {
      _initialZoom = true;
      final targetMarker = MapaInterativoViewModel.buscarMarcadorPorUid(
        widget.mapa,
        _selectedId!,
      );
      if (targetMarker != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            _onMarkerTap(
              targetMarker,
              constraints,
              viewportSize,
              isUserInteraction: false,
            );
          }
        });
      }
    }
  }

  void _aoRenderizarPrimeiroQuadro() {
    if (_medicaoMapaConcluida) return;
    _medicaoMapaConcluida = true;
    _cronometroAberturaMapa.stop();
    final nomeContexto =
        widget.setorContext?.nome ?? widget.grupoContext?.nome ?? 'Geral';
    _mapaViewModel.registrarAberturaPrimeiroQuadro(
      caminhoImagemMapa: widget.mapa.caminhoImagemMapa,
      nomeContexto: nomeContexto,
      duracaoMs: _cronometroAberturaMapa.elapsedMilliseconds,
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (widget.mapa.larguraMapa == 0 || widget.mapa.alturaMapa == 0) {
      return const SizedBox.shrink();
    }

    final bodyContent = LayoutBuilder(
      builder: (context, viewportConstraints) {
        final viewportSize = Size(
          viewportConstraints.maxWidth,
          viewportConstraints.maxHeight,
        );
        _viewportSize = viewportSize;
        final refsSelecionadas = _selectedId != null
            ? (_poiToRefs[_selectedId!] ?? const <Mapa_Referencia>[])
            : const <Mapa_Referencia>[];

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (details) {
            final agora = DateTime.now();
            if (_ultimoToqueTimestamp != null &&
                agora.difference(_ultimoToqueTimestamp!) <
                    const Duration(milliseconds: 300) &&
                _ultimaPosicaoToque != null &&
                (details.localPosition - _ultimaPosicaoToque!).distance <
                    40.0) {
              _ultimoToqueTimestamp = null;
              _ultimaPosicaoToque = null;
              _aoExecutarDuploToque(details, viewportSize);
              return;
            }
            _ultimoToqueTimestamp = agora;
            _ultimaPosicaoToque = details.localPosition;
          },
          onTap: () {
            if (_selectedId != null) {
              setState(() {
                _selectedId = null;
                _updateFeedbackNode();
              });
            } else {
              _highlightController.forward(from: 0.0).then((_) {
                if (mounted) {
                  _highlightController.reverse();
                }
              });
            }
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              CanvasCroquiMapaInterativo(
                mapa: widget.mapa,
                imageProviderFuture: _imageProviderFuture,
                transformationController: _transformationController,
                highlightAnimation: _highlightAnimation,
                alertasViewModel: _alertasViewModel,
                poiToRefs: _poiToRefs,
                selectedId: _selectedId,
                focusedItemIndex: _focusedItemIndex,
                estaAmpliado: _estaAmpliado,
                viewportSize: viewportSize,
                delegadoArrastoCarrossel: widget.delegadoArrastoCarrossel,
                aoAtualizarDimensoesImagem: (imageSize, constraints) =>
                    _aoAtualizarDimensoesImagem(
                      imageSize,
                      constraints,
                      viewportSize,
                    ),
                aoRenderizarPrimeiroQuadro: _aoRenderizarPrimeiroQuadro,
                aoTocarMarcador: _onMarkerTap,
                aoDetectarZoomManual: () {
                  _usuarioAjustouZoomManualmente = true;
                },
              ),
              Positioned(
                bottom: 20 + MediaQuery.of(context).padding.bottom,
                left: 20,
                right: 20,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: FloatingActionButton(
                        heroTag: 'recentralizar_mapa_interativo',
                        backgroundColor:
                            Theme.of(context).brightness == Brightness.dark
                            ? context.colors.caveShadow
                            : context.colors.chalkWhite,
                        foregroundColor: AppColors.brandColor,
                        mini: true,
                        onPressed: _recentralizarImagem,
                        tooltip: context.textos.pico.croquiCentralizarTooltip,
                        child: const Icon(Icons.my_location),
                      ),
                    ),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeInOut,
                      child: refsSelecionadas.isNotEmpty
                          ? Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: CartaoFlutuanteMapaInterativo(
                                cragId: widget.cragId,
                                mapa: widget.mapa,
                                referencias: refsSelecionadas,
                                referenciasResolvidas: _refToResolved,
                                indiceFocado: _focusedItemIndex,
                                initialSelectedId: widget.initialSelectedId,
                                popOnActionIfOriginal:
                                    widget.popOnActionIfOriginal,
                                setorContext: widget.setorContext,
                                grupoContext: widget.grupoContext,
                                notificadorTraducao: _mapaViewModel
                                    .obterNotificadorTraducao(),
                                aoMudarIndiceFocado: (idx) =>
                                    _aoMudarIndiceFocadoNoCartao(
                                      idx,
                                      viewportSize,
                                    ),
                                aoFechar: () {
                                  setState(() {
                                    _selectedId = null;
                                    _updateFeedbackNode();
                                  });
                                },
                                aoRegistrarAcaoEscalada: (nomeVia, acao) =>
                                    _mapaViewModel.registrarAcaoEscalada(
                                      nomeSetor:
                                          widget.setorContext?.nome ?? 'Geral',
                                      nomeVia: nomeVia,
                                      acao: acao,
                                    ),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
              BotaoSubidaHierarquiaMapa(
                cragId: widget.cragId,
                pico: widget.pico,
                setorContext: widget.setorContext,
                grupoContext: widget.grupoContext,
                aoRegistrarNavegacao:
                    _mapaViewModel.registrarNavegacaoHierarquica,
              ),
            ],
          ),
        );
      },
    );

    if (widget.hideAppBar) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(child: bodyContent),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black.withValues(alpha: 0.5),
        elevation: 0,
        leading: BotaoVoltarComRetornoInicio(
          corIcone: Colors.white,
          aoVoltar: () => AppNav.back(context),
        ),
        title: Text(
          context.textos.pico.croquiTituloPagina,
          style: const TextStyle(color: Colors.white),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          buildFeedbackButton(context, color: Colors.white),
          const SizedBox(width: 12),
        ],
      ),
      body: bodyContent,
    );
  }
}
