// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../theme/cores_app.dart';
import '../../view/view_models/card_croqui_view_model.dart';
import '../../view/view_models/explorar_view_model.dart';
import '../card_pico.dart';
import 'barra_busca_filtros_explorar.dart';

/// Listagem clássica em tela cheia de `CragCard`s na aba `Explorar` (Dumb UI),
/// equipada com a barra de pesquisa difusa, pílulas rápidas de modalidade,
/// modal unificado de filtros/ordenação e atalho para o Mapa Global clássico
/// quando o novo Mapa 3D experimental está desativado.
class ListaCatalogoExplorarClassica extends StatefulWidget {
  final ExplorarViewModel viewModel;
  final ValueChanged<CardCroquiViewModel> aoAbrirPico;
  final ValueChanged<CardCroquiViewModel> aoBaixarPico;
  final VoidCallback? aoSincronizar;
  final VoidCallback? aoTrocarServing;
  final VoidCallback? aoAbrirMapaGlobal;

  const ListaCatalogoExplorarClassica({
    super.key,
    required this.viewModel,
    required this.aoAbrirPico,
    required this.aoBaixarPico,
    this.aoSincronizar,
    this.aoTrocarServing,
    this.aoAbrirMapaGlobal,
  });

  @override
  State<ListaCatalogoExplorarClassica> createState() =>
      _ListaCatalogoExplorarClassicaState();
}

class _ListaCatalogoExplorarClassicaState
    extends State<ListaCatalogoExplorarClassica> {
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _chaveSetimoPico = GlobalKey();

  @override
  void initState() {
    super.initState();
    widget.viewModel.solicitacaoScrollSetimoPico
        .addListener(_aoSolicitarScrollSetimoPico);
    if (widget.viewModel.solicitacaoScrollSetimoPico.value > 0) {
      _aoSolicitarScrollSetimoPico();
    }
  }

  @override
  void didUpdateWidget(covariant ListaCatalogoExplorarClassica oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.viewModel != widget.viewModel) {
      oldWidget.viewModel.solicitacaoScrollSetimoPico
          .removeListener(_aoSolicitarScrollSetimoPico);
      widget.viewModel.solicitacaoScrollSetimoPico
          .addListener(_aoSolicitarScrollSetimoPico);
      if (widget.viewModel.solicitacaoScrollSetimoPico.value > 0) {
        _aoSolicitarScrollSetimoPico();
      }
    }
  }

  @override
  void dispose() {
    widget.viewModel.solicitacaoScrollSetimoPico
        .removeListener(_aoSolicitarScrollSetimoPico);
    _scrollController.dispose();
    super.dispose();
  }

  void _aoSolicitarScrollSetimoPico() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ctx = _chaveSetimoPico.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          alignment: 0.0,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final cores = context.colors;

    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        final cards = vm.picosCards;
        final ativas = vm.modalidadesAtivas;

        return Column(
          key: const Key('lista_catalogo_explorar_classica'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            BarraBuscaFiltrosExplorar(
              viewModel: vm,
              aoSincronizar: widget.aoSincronizar,
              aoTrocarServing: widget.aoTrocarServing,
            ),
            Expanded(
              child: SingleChildScrollView(
                key: const Key('scroll_vertical_lista_classica_explorar'),
                controller: _scrollController,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final mod in ModalidadeExploracaoPico.values)
                            Padding(
                              padding: const EdgeInsetsDirectional.only(end: 6),
                              child: _PilulaModalidadeClassica(
                                modalidade: mod,
                                selecionada: ativas.contains(mod),
                                cores: cores,
                                aoTocar: () => vm.alternarModalidade(mod),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            context.textos.explorar.contagemPicos(n: cards.length),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: cores.dryMoss,
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        if (widget.aoAbrirMapaGlobal != null) ...[
                          const SizedBox(width: 8),
                          _BotaoVerNoMapaClassico(
                            aoPressionar: widget.aoAbrirMapaGlobal!,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (cards.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 32),
                        child: Center(
                          child: Text(
                            context.textos.explorar.nenhumPicoEncontrado,
                            style: TextStyle(color: cores.ashGrey, fontSize: 15),
                          ),
                        ),
                      )
                    else
                      for (var i = 0; i < cards.length; i++)
                        Padding(
                          key: i == 6
                              ? _chaveSetimoPico
                              : ValueKey<String>('card_classico_${cards[i].id}'),
                          padding: const EdgeInsets.only(bottom: 16),
                          child: CragCard(
                            dados: cards[i],
                            downloadingCrags: vm.picosEmDownload,
                            onDownload: () => widget.aoBaixarPico(cards[i]),
                            onOpen: () => widget.aoAbrirPico(cards[i]),
                          ),
                        ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _PilulaModalidadeClassica extends StatelessWidget {
  final ModalidadeExploracaoPico modalidade;
  final bool selecionada;
  final AppColors cores;
  final VoidCallback aoTocar;

  const _PilulaModalidadeClassica({
    required this.modalidade,
    required this.selecionada,
    required this.cores,
    required this.aoTocar,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: Key('pilula_classica_modalidade_${modalidade.name}'),
      onTap: aoTocar,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: selecionada
              ? cores.rustIron.withValues(alpha: 0.22)
              : const Color(0x881B212A),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selecionada ? cores.rustIron : Colors.white12,
          ),
        ),
        child: Text(
          modalidade.rotulo,
          style: TextStyle(
            color: selecionada ? cores.rustIron : cores.chalkWhite,
            fontSize: 11.5,
            fontWeight: selecionada ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _BotaoVerNoMapaClassico extends StatefulWidget {
  final VoidCallback aoPressionar;

  const _BotaoVerNoMapaClassico({required this.aoPressionar});

  @override
  State<_BotaoVerNoMapaClassico> createState() => _BotaoVerNoMapaClassicoState();
}

class _BotaoVerNoMapaClassicoState extends State<_BotaoVerNoMapaClassico>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controlador;
  late final Animation<double> _escala;

  @override
  void initState() {
    super.initState();
    _controlador = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
      reverseDuration: const Duration(milliseconds: 100),
    );
    _escala = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(parent: _controlador, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controlador.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _controlador.forward(),
      onPointerUp: (_) => _controlador.reverse(),
      onPointerCancel: (_) => _controlador.reverse(),
      child: ScaleTransition(
        scale: _escala,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              key: const Key('botao_ver_no_mapa_classico'),
              onTap: widget.aoPressionar,
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.explore_outlined,
                      color: AppColors.brandColor,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      context.textos.explorar.verNoMapa,
                      style: const TextStyle(
                        color: AppColors.brandColor,
                        fontWeight: FontWeight.w900,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
