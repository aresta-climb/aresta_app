// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/navigation/arvore_navegacao.dart';
import 'package:frontend/navigation/funcoes_navegacao.dart';
import 'package:frontend/pages/mapa_interativo.dart';
import 'package:frontend/view/function_library/biblioteca_funcoes_comuns.dart';
import 'package:frontend/view/view_models/mapas_carrossel_view_model.dart';
import '../idioma/tradutor_app.dart';
import '../widgets/navegacao/botao_voltar_com_retorno_inicio.dart';

typedef MapBuilder =
    Widget Function(BuildContext context, int index, CarrosselItemData item);

/// Página declarativa (Dumb UI) que apresenta um mapa único ou um carrossel deslizável
/// de mapas interativos, delegando estado de paginação, resolução de contexto e
/// pré-carregamento em disco ao [MapasCarrosselViewModel].
class MapasCarrosselPage extends StatefulWidget {
  final Pico pico;
  final String cragId;
  final List<CarrosselItemData> mapas;
  final int initialIndex;
  final MapBuilder? mapBuilder;
  final ImageProvider? imageProviderOverride;
  final PreCarregadorDiscoMapa? preCarregadorDisco;
  final MapasCarrosselViewModel? viewModel;

  const MapasCarrosselPage({
    super.key,
    required this.pico,
    required this.cragId,
    required this.mapas,
    this.initialIndex = 0,
    this.mapBuilder,
    this.imageProviderOverride,
    this.preCarregadorDisco,
    this.viewModel,
  });

  @override
  State<MapasCarrosselPage> createState() => _MapasCarrosselPageState();
}

class _MapasCarrosselPageState extends State<MapasCarrosselPage> {
  static const Duration _duracaoTransicaoPagina = Duration(milliseconds: 280);
  static const Curve _curvaTransicaoPagina = Curves.easeOutCubic;

  late MapasCarrosselViewModel _viewModel;
  late bool _gerenciaViewModel;
  late PageController _pageController;
  int? _indiceInicioArrasto;

  @override
  void initState() {
    super.initState();
    _gerenciaViewModel = widget.viewModel == null;
    _viewModel = widget.viewModel ??
        MapasCarrosselViewModel(
          pico: widget.pico,
          cragId: widget.cragId,
          mapas: widget.mapas,
          indiceInicial: widget.initialIndex,
          preCarregadorDisco: widget.preCarregadorDisco,
        );
    _pageController = PageController(initialPage: _viewModel.indiceAtual);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_viewModel.preCarregarMapasNoDisco());
    });
  }

  @override
  void didUpdateWidget(MapasCarrosselPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final mudouMidias = _viewModel.atualizarEntradas(
      pico: widget.pico,
      cragId: widget.cragId,
      mapas: widget.mapas,
      preCarregadorDisco: widget.preCarregadorDisco,
    );
    if (widget.initialIndex != oldWidget.initialIndex &&
        _viewModel.sincronizarIndiceInicial(widget.initialIndex) &&
        _pageController.hasClients) {
      _pageController.jumpToPage(_viewModel.indiceAtual);
    }
    if (mudouMidias) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        unawaited(_viewModel.preCarregarMapasNoDisco());
      });
    }
  }

  @override
  void dispose() {
    _indiceInicioArrasto = null;
    _pageController.dispose();
    if (_gerenciaViewModel) {
      _viewModel.dispose();
    }
    super.dispose();
  }

  void _irParaAnterior() {
    if (_viewModel.podeIrAnterior) {
      _animarParaPagina(_viewModel.indiceAtual - 1);
    }
  }

  void _irParaProximo() {
    if (_viewModel.podeIrProximo) {
      _animarParaPagina(_viewModel.indiceAtual + 1);
    }
  }

  void _animarParaPagina(int indiceAlvo) {
    _cancelarArrastoEncaminhado();
    _pageController.animateToPage(
      indiceAlvo,
      duration: _duracaoTransicaoPagina,
      curve: _curvaTransicaoPagina,
    );
  }

  DelegadoArrastoCarrossel _criarDelegadoArrasto() {
    return DelegadoArrastoCarrossel(
      aoIniciarArrasto: _iniciarArrastoEncaminhado,
      aoAtualizarArrasto: _atualizarArrastoEncaminhado,
      aoFinalizarArrasto: _finalizarArrastoEncaminhado,
      aoCancelarArrasto: _cancelarArrastoEncaminhado,
    );
  }

  void _iniciarArrastoEncaminhado(ScaleStartDetails details) {
    _indiceInicioArrasto = _viewModel.indiceAtual;
  }

  void _atualizarArrastoEncaminhado(ScaleUpdateDetails details) {
    final position = _pageController.position;
    final novoPixels = (position.pixels - details.focalPointDelta.dx).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    position.jumpTo(novoPixels);
  }

  void _finalizarArrastoEncaminhado(ScaleEndDetails details) {
    final indiceInicio = _indiceInicioArrasto;
    if (indiceInicio == null) return;
    _indiceInicioArrasto = null;

    final paginaAlvo = _viewModel.calcularPaginaAlvoFling(
      indiceInicio: indiceInicio,
      velocidadePixelsPorSegundoDx: details.velocity.pixelsPerSecond.dx,
      paginaAtualControlador: _pageController.page,
    );
    _animarParaPagina(paginaAlvo);
  }

  void _cancelarArrastoEncaminhado() {
    final indiceInicio = _indiceInicioArrasto;
    if (indiceInicio == null) return;
    _indiceInicioArrasto = null;
    _pageController.jumpToPage(indiceInicio);
  }

  Widget _construirMapaPadrao(
    BuildContext context,
    int index,
    CarrosselItemData item,
  ) {
    final contextoItem = _viewModel.resolverContextoItem(item);

    return MapaInterativoPage(
      key: ValueKey(
        '${widget.cragId}_${item.mapaCaminhoImagem}_${widget.imageProviderOverride.hashCode}',
      ),
      pico: widget.pico,
      mapa: contextoItem.mapa,
      cragId: widget.cragId,
      initialSelectedId: item.initialSelectedId,
      escaladaContextNome: item.escaladaContextNome,
      setorContext: contextoItem.setor,
      grupoContext: contextoItem.grupo,
      imageProviderOverride: widget.imageProviderOverride,
      hideAppBar: _viewModel.possuiMultiplosMapas,
      popOnActionIfOriginal: false,
      delegadoArrastoCarrossel:
          _viewModel.possuiMultiplosMapas ? _criarDelegadoArrasto() : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_viewModel.possuiMultiplosMapas && widget.mapas.length == 1) {
      final builder = widget.mapBuilder ?? _construirMapaPadrao;
      return builder(context, 0, widget.mapas.first);
    }

    return ListenableBuilder(
      listenable: Listenable.merge([
        _viewModel,
        ControladorIdiomaApp.instancia.notificadorIdioma,
      ]),
      builder: (context, _) {
        return Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black.withValues(alpha: 0.5),
            elevation: 0,
            leading: BotaoVoltarComRetornoInicio(
              corIcone: Colors.white,
              aoVoltar: () => AppNav.back(context),
            ),
            title: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left, color: Colors.white),
                  onPressed: _viewModel.podeIrAnterior ? _irParaAnterior : null,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 36,
                    minHeight: 36,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    context.tr(
                      ChaveTexto.croquiPaginacaoDe,
                      _viewModel.parametrosPaginacao,
                    ),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right, color: Colors.white),
                  onPressed: _viewModel.podeIrProximo ? _irParaProximo : null,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 36,
                    minHeight: 36,
                  ),
                ),
              ],
            ),
          ],
        ),
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          buildFeedbackButton(context, color: Colors.white),
          const SizedBox(width: 12),
        ],
      ),
      body: PageView.builder(
        controller: _pageController,
        onPageChanged: _aoMudarPagina,
        // Quando usa o MapaInterativoPage padrão, NeverScrollableScrollPhysics evita
        // disputa na arena de gestos com a pinça do InteractiveViewer; o swipe de
        // 1 dedo em 1.0x é encaminhado via DelegadoArrastoCarrossel mantendo a
        // física PageScrollPhysics para encaixe e inércia nativos.
        physics: widget.mapBuilder == null
            ? const NeverScrollableScrollPhysics()
            : const PageScrollPhysics(),
        itemCount: widget.mapas.length,
        itemBuilder: (context, index) {
          final builder = widget.mapBuilder ?? _defaultMapBuilder;
          return builder(context, index, widget.mapas[index]);
        },
      ),
    );
  }
}
