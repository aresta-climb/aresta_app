// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../idioma/controlador_idioma_app.dart';
import '../navigation/arvore_navegacao.dart';
import '../navigation/funcoes_navegacao.dart';
import '../navigation/wrapper_navegacao_arvore.dart';
import '../theme/cores_app.dart';
import '../view/function_library/biblioteca_funcoes_comuns.dart';
import '../view/function_library/meus_croquis_functions.dart';
import '../view/view_models/card_croqui_view_model.dart';
import '../view/view_models/meus_croquis_view_model.dart';
import '../widgets/meus_croquis/controles_gestao_meus_croquis.dart';
import '../widgets/navegacao/botao_voltar_com_retorno_inicio.dart';

/// Página de apresentação dos croquis armazenados offline (Dumb UI / MVVM / PMA-0063).
///
/// Renderiza espaço ocupado, ordenação em memória e seleção múltipla com exclusão em lote
/// a partir do estado gerenciado por [MeusCroquisViewModel], interceptando o primeiro
/// comando Voltar (Android, iOS swipe-back e cabeçalho) para apenas encerrar a seleção.
class MeusCroquisPage extends StatefulWidget {
  /// ViewModel opcional injetado externamente (ex.: em testes).
  final MeusCroquisViewModel? viewModel;

  /// Construtor preguiçoso opcional do ViewModel (gerenciado e descartado por esta página).
  final MeusCroquisViewModel Function()? construtorViewModel;

  /// Cria uma instância de [MeusCroquisPage].
  const MeusCroquisPage({
    super.key,
    this.viewModel,
    this.construtorViewModel,
  }) : assert(viewModel != null || construtorViewModel != null);

  @override
  State<MeusCroquisPage> createState() => _MeusCroquisPageState();
}

class _MeusCroquisPageState extends State<MeusCroquisPage> {
  late final MeusCroquisViewModel _viewModel;
  late final bool _possuiViewModelProprio;
  NavegadorArvore? _controladorArvore;
  bool Function()? _interceptorAnterior;

  @override
  void initState() {
    super.initState();
    _possuiViewModelProprio = widget.viewModel == null;
    _viewModel = widget.viewModel ?? widget.construtorViewModel!();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final novoControlador = TreeNavigationWrapper.maybeOf(
      context,
    )?.treeController;
    if (!identical(novoControlador, _controladorArvore)) {
      _desvincularControladorArvore();
      _controladorArvore = novoControlador;
      if (novoControlador != null) {
        _interceptorAnterior = novoControlador.onBackInterceptor;
        novoControlador.onBackInterceptor = _aoInterceptarVoltarArvore;
        novoControlador.addListener(_aoMudarNoArvore);
      }
    }
  }

  bool _aoInterceptarVoltarArvore() {
    final tree = _controladorArvore;
    if (tree != null &&
        tree.currentNode is MeusCroquisNode &&
        _viewModel.cancelarModoSelecaoSeAtivo()) {
      return true;
    }
    return _interceptorAnterior?.call() ?? false;
  }

  void _aoMudarNoArvore() {
    final tree = _controladorArvore;
    if (tree == null) return;
    if (tree.currentNode is! MeusCroquisNode && _viewModel.modoSelecaoAtivo) {
      _viewModel.cancelarModoSelecaoSeAtivo();
    }
  }

  void _desvincularControladorArvore() {
    final tree = _controladorArvore;
    if (tree == null) return;
    tree.removeListener(_aoMudarNoArvore);
    if (tree.onBackInterceptor == _aoInterceptarVoltarArvore) {
      tree.onBackInterceptor = _interceptorAnterior;
    }
    _controladorArvore = null;
    _interceptorAnterior = null;
  }

  @override
  void dispose() {
    _desvincularControladorArvore();
    if (_possuiViewModelProprio) {
      _viewModel.dispose();
    }
    super.dispose();
  }

  void _aoTocarVoltarCabecalho() {
    if (_viewModel.cancelarModoSelecaoSeAtivo()) {
      return;
    }
    AppNav.back(context);
  }

  Future<void> _confirmarEExcluir(String cragId, String nome) async {
    if (!await exibirDialogoConfirmarExclusaoCroqui(context, nome)) return;
    final sucesso = await _viewModel.excluirCroqui(cragId);
    if (mounted) {
      exibirResultadoExclusaoCroqui(context, sucesso: sucesso);
    }
  }

  Future<void> _confirmarEExcluirLote() async {
    final qtd = _viewModel.quantidadeSelecionada;
    final confirmou = await exibirDialogoConfirmarExclusaoLoteCroquis(
      context,
      quantidade: qtd,
      tamanhoFormatado: _viewModel.bytesSelecionadosFormatado,
    );
    if (!confirmou) return;
    final resultado = await _viewModel.excluirSelecionados();
    if (mounted) {
      exibirResultadoExclusaoLoteCroquis(context, resultado);
    }
  }

  Future<void> _abrirCroquiSalvo(String cragId) async {
    final resultado = await _viewModel.abrirCroqui(cragId);
    if (!mounted) return;
    if (resultado.sucesso) {
      AppNav.toPico(
        context,
        pico: resultado.pico!,
        croqui: resultado.croqui!,
        cragId: resultado.cragId,
      );
      await resultado.concluirTelemetriaPosNavegacao?.call();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.textos.meus_croquis.croquisErroAbrir)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<IdiomaApp>(
      valueListenable: ControladorIdiomaApp.instancia.notificadorIdioma,
      builder: (context, _, _) {
        final cores = context.colors;
        return ListenableBuilder(
          listenable: _viewModel,
          builder: (context, _) {
            final List<CardCroquiViewModel> croquis = _viewModel.croquisSalvos;

            return PopScope(
              canPop: !_viewModel.modoSelecaoAtivo,
              onPopInvokedWithResult: (didPop, _) {
                if (!didPop) {
                  _viewModel.cancelarModoSelecaoSeAtivo();
                }
              },
              child: Scaffold(
                backgroundColor: cores.deepBasalt,
                bottomNavigationBar: _viewModel.modoSelecaoAtivo
                    ? SafeArea(
                        top: false,
                        child: BarraInferiorExclusaoLoteMeusCroquis(
                          quantidadeSelecionada:
                              _viewModel.quantidadeSelecionada,
                          bytesSelecionadosFormatado:
                              _viewModel.bytesSelecionadosFormatado,
                          excluindoEmLote: _viewModel.excluindoEmLote,
                          aoAcionarExclusao: _confirmarEExcluirLote,
                        ),
                      )
                    : null,
                body: SafeArea(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          12,
                          16,
                          16,
                          14,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            BotaoVoltarComRetornoInicio(
                              key: const Key('btn_voltar_meus_croquis'),
                              corIcone: cores.chalkWhite,
                              dica: context.textos.comum.voltar,
                              aoVoltar: _aoTocarVoltarCabecalho,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    context.textos.meus_croquis.croquisTitulo,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 24,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    context
                                        .textos
                                        .meus_croquis
                                        .croquisSubtitulo,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: cores.dryMoss,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: Icon(Icons.sync, color: cores.ashGrey),
                              onPressed: () =>
                                  executarSincronizacaoManualNaView(
                                    context,
                                    _viewModel.sincronizarManual,
                                  ),
                            ),
                            buildFeedbackButton(context, color: cores.ashGrey),
                          ],
                        ),
                      ),
                      if (croquis.isNotEmpty)
                        BarraControleMeusCroquis(
                          totalCroquis: _viewModel.totalCroquisSalvos,
                          totalBytesFormatado:
                              _viewModel.totalBytesOcupadosFormatado,
                          ordenacaoAtual: _viewModel.ordenacaoAtual,
                          modoSelecaoAtivo: _viewModel.modoSelecaoAtivo,
                          possuiElegiveisSelecao:
                              _viewModel.croquisElegiveisSelecao.isNotEmpty,
                          quantidadeSelecionada:
                              _viewModel.quantidadeSelecionada,
                          todosElegiveisSelecionados:
                              _viewModel.todosElegiveisSelecionados,
                          aoSelecionarOrdenacao: _viewModel.definirOrdenacao,
                          aoEntrarModoSelecao: _viewModel.entrarModoSelecao,
                          aoAlternarSelecionarTodos:
                              _viewModel.alternarSelecionarTodosElegiveis,
                          aoCancelarModoSelecao:
                              _viewModel.cancelarModoSelecaoSeAtivo,
                        ),
                      Expanded(
                        child: croquis.isEmpty
                            ? Center(
                                child: Padding(
                                  padding:
                                      const EdgeInsetsDirectional.symmetric(
                                        horizontal: 24,
                                      ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        context
                                            .textos
                                            .meus_croquis
                                            .croquisVazio,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(color: cores.ashGrey),
                                      ),
                                      const SizedBox(height: 16),
                                      OutlinedButton.icon(
                                        key: const Key(
                                          'btn_meus_croquis_ir_explorar',
                                        ),
                                        onPressed: () => AppNav.toBrowse(
                                          context,
                                          naRaiz: true,
                                        ),
                                        icon: const Icon(
                                          Icons.explore_outlined,
                                          size: 18,
                                        ),
                                        label: Text(
                                          context
                                              .textos
                                              .meus_croquis
                                              .croquisExplorarBtn,
                                        ),
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: cores.chalkWhite,
                                          side: BorderSide(
                                            color: cores.graniteEdge,
                                          ),
                                          padding:
                                              const EdgeInsetsDirectional.symmetric(
                                                horizontal: 18,
                                                vertical: 12,
                                              ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              14,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            : ListView.builder(
                                padding: const EdgeInsetsDirectional.symmetric(
                                  horizontal: 24,
                                ),
                                itemCount: croquis.length,
                                itemBuilder: (context, index) {
                                  final CardCroquiViewModel dados =
                                      croquis[index];
                                  return OfflineCragCard(
                                    dados: dados,
                                    modoSelecao: _viewModel.modoSelecaoAtivo,
                                    selecionado: _viewModel.idsSelecionados
                                        .contains(dados.id),
                                    emDownloadAtivo: _viewModel.estaBaixando(
                                      dados.id,
                                    ),
                                    onAlternarSelecao: () => _viewModel
                                        .alternarSelecaoCroqui(dados.id),
                                    onLongPressSelecionar: () =>
                                        _viewModel.entrarModoSelecao(
                                          idInicial: dados.id,
                                        ),
                                    onAbrir: () => _abrirCroquiSalvo(dados.id),
                                    onExcluir: () => _confirmarEExcluir(
                                      dados.id,
                                      dados.titulo,
                                    ),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
