// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import '../idioma/tradutor_app.dart';
import 'package:frontend/navigation/arvore_navegacao.dart';
import 'package:frontend/pages/mapa_interativo.dart';
import 'package:frontend/view/function_library/biblioteca_funcoes_comuns.dart';
import 'package:frontend/navigation/funcoes_navegacao.dart';
import '../widgets/navegacao/botao_voltar_com_retorno_inicio.dart';
import '../widgets/provedor_imagem_aresta.dart';

typedef MapBuilder =
    Widget Function(BuildContext context, int index, CarrosselItemData item);

class MapasCarrosselPage extends StatefulWidget {
  final Pico pico;
  final String cragId;
  final List<CarrosselItemData> mapas;
  final int initialIndex;
  final MapBuilder? mapBuilder;
  final ImageProvider? imageProviderOverride;
  final Future<File?> Function({required String picoId, required String caminho})? preCarregadorDisco;

  const MapasCarrosselPage({
    super.key,
    required this.pico,
    required this.cragId,
    required this.mapas,
    this.initialIndex = 0,
    this.mapBuilder,
    this.imageProviderOverride,
    this.preCarregadorDisco,
  });

  @override
  State<MapasCarrosselPage> createState() => _MapasCarrosselPageState();
}

class _MapasCarrosselPageState extends State<MapasCarrosselPage> {
  static const Duration _duracaoTransicaoPagina = Duration(milliseconds: 280);
  static const Curve _curvaTransicaoPagina = Curves.easeOutCubic;
  static const double _velocidadeMinimaFling = 300.0;

  late PageController _pageController;
  late int _currentIndex;
  int? _indiceInicioArrasto;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: _currentIndex);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _iniciarPreCarregamentoMapasCarrossel();
    });
  }

  @override
  void didUpdateWidget(MapasCarrosselPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    setState(() {
      if (widget.initialIndex != oldWidget.initialIndex) {
        _currentIndex = widget.initialIndex;
        // jumpToPage sincroniza a página quando o índice inicial é alterado.
        if (_pageController.hasClients) {
          _pageController.jumpToPage(_currentIndex);
        }
      }
    });
    if (widget.mapas != oldWidget.mapas || widget.cragId != oldWidget.cragId) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _iniciarPreCarregamentoMapasCarrossel();
      });
    }
  }

  void _iniciarPreCarregamentoMapasCarrossel() {
    final preCarregador = widget.preCarregadorDisco ?? ProvedorImagemAresta.preCarregarNoDisco;
    for (final mapa in widget.mapas) {
      if (mapa.mapaCaminhoImagem.isNotEmpty) {
        preCarregador(
          picoId: widget.cragId,
          caminho: mapa.mapaCaminhoImagem,
        ).catchError((e, stack) {
          // Captura erros de I/O ou conexão graciosamente sem interferir na UI
          return null;
        });
      }
    }
  }

  @override
  void dispose() {
    _indiceInicioArrasto = null;
    _pageController.dispose();
    super.dispose();
  }

  /// Navega suavemente para o mapa anterior no carrossel quando disponível.
  void _goToPrevious() {
    if (_currentIndex > 0) {
      _animarParaPagina(_currentIndex - 1);
    }
  }

  /// Navega suavemente para o próximo mapa no carrossel quando disponível.
  void _goToNext() {
    if (_currentIndex < widget.mapas.length - 1) {
      _animarParaPagina(_currentIndex + 1);
    }
  }

  /// Executa transição deslizante suave no [PageController] até o [indiceAlvo].
  void _animarParaPagina(int indiceAlvo) {
    _cancelarArrastoEncaminhado();
    _pageController.animateToPage(
      indiceAlvo,
      duration: _duracaoTransicaoPagina,
      curve: _curvaTransicaoPagina,
    );
  }

  /// Sincroniza o índice ativo do carrossel sempre que o [PageView] muda de página
  /// (seja por swipe horizontal ou pelos botões de seta).
  void _aoMudarPagina(int novoIndice) {
    setState(() {
      _currentIndex = novoIndice;
    });
  }

  /// Cria o [DelegadoArrastoCarrossel] compartilhado pelas páginas de mapa para
  /// encaminhar arrastos horizontais de 1 dedo diretamente ao [PageController].
  DelegadoArrastoCarrossel _criarDelegadoArrasto() {
    return DelegadoArrastoCarrossel(
      aoIniciarArrasto: _iniciarArrastoEncaminhado,
      aoAtualizarArrasto: _atualizarArrastoEncaminhado,
      aoFinalizarArrasto: _finalizarArrastoEncaminhado,
      aoCancelarArrasto: _cancelarArrastoEncaminhado,
    );
  }

  /// Inicia o acompanhamento de um arrasto horizontal de 1 dedo capturado pelo
  /// [InteractiveViewer] em visão panorâmica (`1.0x`), memorizando a página de origem.
  void _iniciarArrastoEncaminhado(ScaleStartDetails details) {
    _indiceInicioArrasto = _currentIndex;
  }

  /// Desloca o [PageController] 1:1 acompanhando o dedo sem iniciar uma
  /// `DragScrollActivity` (que ativaria `IgnorePointer` no viewport e impediria
  /// um segundo dedo de alcançar o [InteractiveViewer] durante uma pinça).
  void _atualizarArrastoEncaminhado(ScaleUpdateDetails details) {
    final position = _pageController.position;
    final novoPixels = (position.pixels - details.focalPointDelta.dx).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    position.jumpTo(novoPixels);
  }

  /// Finaliza o arrasto horizontal definindo a página de destino pela
  /// velocidade de fling ou pela proximidade (> 50%) e animando suavemente.
  void _finalizarArrastoEncaminhado(ScaleEndDetails details) {
    final indiceInicio = _indiceInicioArrasto;
    if (indiceInicio == null) return;
    _indiceInicioArrasto = null;

    final ultimoIndice = widget.mapas.length - 1;
    final vx = details.velocity.pixelsPerSecond.dx;
    final int paginaAlvo;
    if (vx < -_velocidadeMinimaFling) {
      paginaAlvo = (indiceInicio + 1).clamp(0, ultimoIndice);
    } else if (vx > _velocidadeMinimaFling) {
      paginaAlvo = (indiceInicio - 1).clamp(0, ultimoIndice);
    } else {
      paginaAlvo = (_pageController.page ?? indiceInicio.toDouble())
          .round()
          .clamp(0, ultimoIndice);
    }
    _animarParaPagina(paginaAlvo);
  }

  /// Cancela o arrasto em andamento (ex.: ao iniciar pinça com 2 dedos) e
  /// restaura imediatamente a página inicial sem bloquear novos ponteiros.
  void _cancelarArrastoEncaminhado() {
    final indiceInicio = _indiceInicioArrasto;
    if (indiceInicio == null) return;
    _indiceInicioArrasto = null;
    _pageController.jumpToPage(indiceInicio);
  }

  Widget _defaultMapBuilder(
    BuildContext context,
    int index,
    CarrosselItemData item,
  ) {
    final result = MapHelper.resolveMapaAndContext(
      pico: widget.pico,
      mapaCaminhoImagem: item.mapaCaminhoImagem,
      setorContextNome: item.setorContextNome,
      grupoContextNome: item.grupoContextNome,
    );

    Setor? resolvedSetor;
    Grupo? resolvedGrupo;

    for (var sg in widget.pico.setoresOuGrupos) {
      if (sg.hasGrupo() && sg.grupo.hasConteudo()) {
        final g = sg.grupo.conteudo;
        if (g.nome == item.grupoContextNome) {
          resolvedGrupo = g;
          for (var s in g.setores) {
            if (s.hasConteudo() && s.conteudo.nome == item.setorContextNome) {
              resolvedSetor = s.conteudo;
              break;
            }
          }
        }
      } else if (sg.hasSetor() && sg.setor.hasConteudo()) {
        final s = sg.setor.conteudo;
        if (s.nome == item.setorContextNome) {
          resolvedSetor = s;
        }
      }
    }

    return MapaInterativoPage(
      key: ValueKey('${widget.cragId}_${item.mapaCaminhoImagem}_${widget.imageProviderOverride.hashCode}'),
      pico: widget.pico,
      mapa: result.mapa,
      cragId: widget.cragId,
      initialSelectedId: item.initialSelectedId,
      escaladaContextNome: item.escaladaContextNome,
      setorContext: resolvedSetor,
      grupoContext: resolvedGrupo,
      imageProviderOverride: widget.imageProviderOverride,
      hideAppBar: widget.mapas.length > 1,
      popOnActionIfOriginal:
          false, // Previne que o clique em 'Mais Info' do carrossel feche a tela
      delegadoArrastoCarrossel: widget.mapas.length > 1
          ? _criarDelegadoArrasto()
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.mapas.length == 1) {
      final builder = widget.mapBuilder ?? _defaultMapBuilder;
      return builder(context, 0, widget.mapas.first);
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
        title: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              icon: const Icon(Icons.chevron_left, color: Colors.white),
              onPressed: _currentIndex > 0 ? _goToPrevious : null,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                context.tr(
                  ChaveTexto.croquiPaginacaoDe,
                  {
                    'atual': (_currentIndex + 1).toString().padLeft(2, '0'),
                    'total': widget.mapas.length.toString().padLeft(2, '0'),
                  },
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
              onPressed: _currentIndex < widget.mapas.length - 1
                  ? _goToNext
                  : null,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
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
