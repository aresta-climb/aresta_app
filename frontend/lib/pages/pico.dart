// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:frontend/main.dart';
import '../aresta_api/proto/generated/croqui.pb.dart';
import '../data/modelos/dados_cartao_compartilhamento.dart';
import '../idioma/tradutor_app.dart';
import '../navigation/arvore_navegacao.dart';
import '../navigation/funcoes_navegacao.dart';
import '../theme/cores_app.dart';
import '../utils/construtor_caminho_trajeto.dart';
import '../utils/matematica_layout_segura.dart';
import '../view/function_library/biblioteca_funcoes_comuns.dart';
import '../view/function_library/funcoes_explorar.dart';
import '../view/function_library/pico_functions.dart';
import '../view/view_models/pico_view_model.dart';
import '../widgets/banner_modo_online.dart';
import '../widgets/clima/selo_umidade_pico.dart';
import '../widgets/compartilhamento/modal_compartilhamento_entidade.dart';
import '../widgets/idioma/botao_bolha_idioma.dart';
import '../widgets/linha_credito_autor.dart';
import '../widgets/modal_confirmacao_saida.dart';
import '../widgets/navegacao/botao_voltar_com_retorno_inicio.dart';
import '../widgets/pico_menu_card.dart';

/// Página principal do Hub do Pico (Dumb UI / MVVM).
///
/// Apresenta cabeçalho adaptativo sem bordas, status hídrico, ações do guia e cards
/// das seções do croqui, delegando regras de negócio, telemetria e decisões de roteamento
/// ao [PicoViewModel] e transições de tela ao [AppNav].
class PicoDetailsPage extends StatefulWidget {
  final PicoViewModel? viewModel;
  final PicoViewModel Function()? construtorViewModel;
  final Pico? picoAtivo;
  final Croqui? croquiAtivo;
  final bool scrollToMapaGeral;
  final Setor? returnToSetor;

  const PicoDetailsPage({
    super.key,
    this.viewModel,
    this.construtorViewModel,
    this.picoAtivo,
    this.croquiAtivo,
    this.scrollToMapaGeral = false,
    this.returnToSetor,
  }) : assert(
         viewModel != null || construtorViewModel != null,
         'Informe viewModel ou construtorViewModel em PicoDetailsPage.',
       );

  @override
  State<PicoDetailsPage> createState() => PicoDetailsPageState();
}

class PicoDetailsPageState extends State<PicoDetailsPage> {
  static final ValueNotifier<Map<String, double>> _semDownloadsAtivos =
      ValueNotifier<Map<String, double>>(const {});

  late PicoViewModel _viewModel;
  bool _possuiViewModelProprio = false;
  TreeNavigationController? _treeControllerRegistrado;
  NavNode? _noProprietarioRegistrado;
  InterceptadorSaidaNo? _interceptadorSaidaRegistrado;
  double? _proporcaoCapa;

  /// Instância ativa do [PicoViewModel] gerenciada por esta página.
  PicoViewModel get viewModel => _viewModel;

  @override
  void initState() {
    super.initState();
    _possuiViewModelProprio = widget.viewModel == null;
    _viewModel = widget.viewModel ?? widget.construtorViewModel!();
    _viewModel.addListener(_aoAtualizarViewModel);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _setupBackInterceptor();
    });
  }

  @override
  void didUpdateWidget(covariant PicoDetailsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final capaAnterior = _viewModel.croqui.caminhoThumbnail;
    final cragIdAnterior = _viewModel.cragId;
    if (widget.viewModel != null && widget.viewModel != _viewModel) {
      _viewModel.removeListener(_aoAtualizarViewModel);
      if (_possuiViewModelProprio) {
        _viewModel.cancelarPolling();
        _viewModel.dispose();
      }
      _possuiViewModelProprio = false;
      _viewModel = widget.viewModel!;
      _viewModel.addListener(_aoAtualizarViewModel);
      _setupBackInterceptor();
    } else if (widget.viewModel == null && !_possuiViewModelProprio) {
      _viewModel.removeListener(_aoAtualizarViewModel);
      _possuiViewModelProprio = true;
      _viewModel = widget.construtorViewModel!();
      _viewModel.addListener(_aoAtualizarViewModel);
      _setupBackInterceptor();
    } else if (widget.picoAtivo != null && widget.croquiAtivo != null) {
      _viewModel.sincronizarDadosCroqui(
        novoPico: widget.picoAtivo!,
        novoCroqui: widget.croquiAtivo!,
      );
    }
    if (_viewModel.croqui.caminhoThumbnail != capaAnterior ||
        _viewModel.cragId != cragIdAnterior) {
      _proporcaoCapa = null;
    }
  }

  double _calcularAlturaExpandida(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final collapsedHeight =
        MediaQuery.of(context).padding.top + kToolbarHeight;
    final minExpandedHeight = math.max(220.0, collapsedHeight);
    const maxExpandedHeight = 300.0;
    if (_proporcaoCapa != null &&
        _proporcaoCapa!.isFinite &&
        _proporcaoCapa! > 0) {
      final naturalHeight = screenWidth / _proporcaoCapa!;
      return clampSeguro(
        naturalHeight,
        minExpandedHeight,
        maxExpandedHeight,
        padraoNaoFinito: maxExpandedHeight,
      );
    }
    return maxExpandedHeight;
  }

  void _removerInterceptadorRegistrado() {
    final tree = _treeControllerRegistrado;
    final no = _noProprietarioRegistrado;
    if (tree != null && no != null) {
      tree.removerInterceptadorSaida(no, _interceptadorSaidaRegistrado);
    }
    _noProprietarioRegistrado = null;
    _interceptadorSaidaRegistrado = null;
  }

  void _aoAtualizarViewModel() {
    if (!mounted) return;
    if (_viewModel.isDownloaded) {
      _removerInterceptadorRegistrado();
    } else {
      _setupBackInterceptor();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _setupBackInterceptor();
  }

  void _setupBackInterceptor() {
    if (!mounted) return;
    final tree = TreeNavigationWrapper.maybeOf(context)?.treeController ??
        TreeNavigationWrapper.currentTreeController;
    if (tree == null) return;
    if (_viewModel.isDownloaded) {
      _removerInterceptadorRegistrado();
      return;
    }

    NavNode? noPicoNaPilha;
    for (final no in tree.currentNode.path) {
      if (no is PicoNode && no.cragId == _viewModel.cragId) {
        noPicoNaPilha = no;
      }
    }
    final noAlvo =
        noPicoNaPilha ??
        PicoNode(cragId: _viewModel.cragId, parent: const HomeNode());

    _removerInterceptadorRegistrado();
    _treeControllerRegistrado = tree;
    _noProprietarioRegistrado = noAlvo;
    bool interceptar(VoidCallback prosseguir) {
      if (!mounted ||
          !_viewModel.deveInterceptarSaida(staysInSameCroqui: false)) {
        return false;
      }

      ModalConfirmacaoSaida.mostrar(
        context: context,
        nomePico: _viewModel.pico.nome,
        cragId: _viewModel.cragId,
        tamanhoFormatado: _viewModel.tamanhoFormatado,
        onSalvar: () {
          _iniciarDownload();
          prosseguir();
        },
        onSairSemSalvar: () {
          prosseguir();
        },
      );
      return true;
    }

    _interceptadorSaidaRegistrado = interceptar;
    tree.registrarInterceptadorSaida(noAlvo, interceptar);
  }

  @override
  void dispose() {
    ConstrutorCaminhoTrajeto.limparCache();
    _viewModel.removeListener(_aoAtualizarViewModel);
    _removerInterceptadorRegistrado();
    if (_possuiViewModelProprio) {
      _viewModel.dispose();
    }
    super.dispose();
  }

  Future<void> _iniciarDownload() async {
    if (!mounted) return;
    final syncService = TreeNavigationWrapper.maybeOf(context)?.syncService;

    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(
            tr(ChaveTexto.comumBaixando, {'nome': _viewModel.pico.nome}),
          ),
        ),
      );

    final success = await _viewModel.baixarPico(syncService: syncService);
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(
            success
                ? tr(
                    ChaveTexto.comumSalvoOfflineToast,
                    {'nome': _viewModel.pico.nome},
                  )
                : tr(ChaveTexto.comumFalhaBaixar, {'nome': _viewModel.pico.nome}),
          ),
          backgroundColor: success ? Colors.green : Colors.red,
        ),
      );
  }

  Future<void> _executarBuscaInterna() async {
    _viewModel.registrarAcaoCroqui('buscar');
    final result = await showSearch<Object?>(
      context: context,
      useRootNavigator: true,
      delegate: PicoSearchDelegate(_viewModel.pico, _viewModel.cragId),
    );

    if (!mounted) return;
    final destino = _viewModel.resolverResultadoBuscaInterna(result);
    if (destino is ResultadoBuscaEscaladaPico) {
      if (destino.setor != null) {
        AppNav.toSetor(
          context,
          setor: destino.setor!,
          scrollToEscalada: destino.escalada,
          cragId: _viewModel.cragId,
        );
      }
      AppNav.toVia(
        context,
        escalada: destino.escalada,
        setor: destino.setor,
        cragId: _viewModel.cragId,
      );
    } else if (destino is ResultadoBuscaSetorPico) {
      AppNav.toSetor(
        context,
        setor: destino.setor,
        cragId: _viewModel.cragId,
      );
    }
  }

  Future<void> _confirmarExclusaoPico() async {
    _viewModel.registrarAcaoCroqui('excluir');
    final confirm = await exibirDialogoConfirmarExclusaoGuia(
      context,
      nomePico: _viewModel.pico.nome,
    );

    if (confirm == true && mounted) {
      final success = await _viewModel.excluirPico();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success
                ? tr(ChaveTexto.meusCroquisGuiaRemovidoToast)
                : tr(ChaveTexto.meusCroquisErroExcluirToast),
          ),
          backgroundColor: success
              ? context.colors.dryMoss
              : Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  void _abrirSecaoRegras() {
    switch (_viewModel.resolverAberturaRegras()) {
      case AbrirPaginaTextoDiretaPico(:final titulo, :final conteudo):
        AppNav.toTextoModal(
          context,
          titulo: titulo,
          conteudo: conteudo,
          cragId: _viewModel.cragId,
          icone: Icons.warning_amber_rounded,
        );
      case AbrirSubpaginaSecaoPico():
        AppNav.toRegrasPico(context, cragId: _viewModel.cragId);
    }
  }

  void _abrirSecaoComunidade() {
    switch (_viewModel.resolverAberturaComunidade()) {
      case AbrirPaginaTextoDiretaPico(:final titulo, :final conteudo):
        AppNav.toTextoModal(
          context,
          titulo: titulo,
          conteudo: conteudo,
          cragId: _viewModel.cragId,
          icone: Icons.people_outline,
        );
      case AbrirSubpaginaSecaoPico():
        AppNav.toComunidadePico(context, cragId: _viewModel.cragId);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        _viewModel,
        ControladorIdiomaApp.instancia.notificadorIdioma,
      ]),
      builder: (_, _) {
        final topPadding = MediaQuery.of(context).padding.top;
        final alturaExpandida = _calcularAlturaExpandida(context);
        final cores = context.colors;

        return PopScope(
          canPop: _viewModel.isDownloaded,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            AppNav.back(context);
          },
          child: Scaffold(
          backgroundColor: cores.deepBasalt,
          body: CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: alturaExpandida - topPadding,
                pinned: true,
                backgroundColor: cores.deepBasalt,
                iconTheme: IconThemeData(color: cores.chalkWhite),
                leading: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Container(
                    decoration: const BoxDecoration(
                      color: Colors.black87,
                      shape: BoxShape.circle,
                    ),
                    child: BotaoVoltarComRetornoInicio(
                      corIcone: Colors.white,
                      aoVoltar: () => AppNav.back(context),
                    ),
                  ),
                ),
                actions: const [
                  Padding(
                    padding: EdgeInsets.only(right: 10.0),
                    child: Center(
                      child: BotaoBolhaIdioma(
                        key: Key('bolha_idioma_pico'),
                        sobreFundoFotografico: true,
                      ),
                    ),
                  ),
                ],
                flexibleSpace: LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints constraints) {
                    final top = constraints.biggest.height;
                    final collapsedHeight = topPadding + kToolbarHeight;
                    final range = alturaExpandida - collapsedHeight;
                    final t = clampSeguro(
                      range > 0 ? (top - collapsedHeight) / range : 0.0,
                      0.0,
                      1.0,
                      padraoNaoFinito: 0.0,
                    );

                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        FlexibleSpaceBar(
                          background: Stack(
                            fit: StackFit.expand,
                            children: [
                              buildCragBackground(
                                _viewModel.croqui.caminhoThumbnail,
                                cragId: _viewModel.cragId,
                                checksumSha256: _viewModel.datasetRepo
                                    .obterSha256DaMidia(
                                  _viewModel.cragId,
                                  _viewModel.croqui.caminhoThumbnail,
                                ),
                                larguraAlvo: 1200,
                                aoResolverProporcao: (proporcao) {
                                  if (_proporcaoCapa != proporcao && mounted) {
                                    setState(() {
                                      _proporcaoCapa = proporcao;
                                    });
                                  }
                                },
                              ),
                              DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.black.withValues(alpha: 0.45),
                                      Colors.transparent,
                                      Colors.transparent,
                                      cores.deepBasalt.withValues(alpha: 0.8),
                                      cores.deepBasalt,
                                    ],
                                    stops: const [0.0, 0.22, 0.5, 0.8, 1.0],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Positioned(
                          left: 20 + (52 * (1 - t)),
                          right: 20 + (68 * (1 - t)),
                          bottom: 20,
                          child: Text(
                            _viewModel.pico.nome.toUpperCase(),
                            style: TextStyle(
                              color: cores.chalkWhite,
                              fontWeight: FontWeight.w900,
                              fontSize: 18 + (6 * t),
                            ),
                            maxLines: t > 0.5 ? 2 : 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LinhaCreditoAutor(creditos: _viewModel.croqui.creditos),
                      Text(
                        _viewModel.subtitulo,
                        style: TextStyle(
                          color: cores.mossRock,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      if (_viewModel.exibirStatusUmidade) ...[
                        const SizedBox(height: 12),
                        CartaoCondicaoHidricaPico(
                          key: Key('tarja_umidade_pico_${_viewModel.cragId}'),
                          umidade: _viewModel.umidadePico,
                          historicoChuva: _viewModel.historicoChuvaPico,
                        ),
                      ],
                      const SizedBox(height: 16),
                      Builder(
                        builder: (context) {
                          final syncService =
                              TreeNavigationWrapper.maybeOf(context)?.syncService;
                          final downloadingMapNotifier =
                              syncService?.downloadingCrags ??
                              _semDownloadsAtivos;

                          return ValueListenableBuilder<Map<String, double>>(
                            valueListenable: downloadingMapNotifier,
                            builder: (context, downloadingMap, _) {
                              return BannerModoOnline(
                                cragId: _viewModel.cragId,
                                tamanhoFormatado: _viewModel.tamanhoFormatado,
                                isDownloaded: _viewModel.isDownloaded,
                                progressoDownload:
                                    downloadingMap[_viewModel.cragId],
                                onSalvarOffline: _iniciarDownload,
                              );
                            },
                          );
                        },
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          buildFeedbackButton(
                            context,
                            color: cores.chalkWhite,
                          ),
                          if (_viewModel.croqui.uid.isNotEmpty)
                            IconButton(
                              icon: Icon(
                                Icons.share_outlined,
                                color: cores.chalkWhite,
                              ),
                              tooltip: tr(ChaveTexto.picoCompartilharTooltip),
                              onPressed: () {
                                exibirModalCompartilhamentoEntidade(
                                  context,
                                  dados: DadosCartaoCompartilhamento.dePico(
                                    idCroqui: _viewModel.cragId,
                                    croqui: _viewModel.croqui,
                                    pico: _viewModel.pico,
                                  ),
                                );
                              },
                            ),
                          IconButton(
                            icon: Icon(Icons.search, color: cores.chalkWhite),
                            tooltip: _viewModel.tooltipBusca,
                            onPressed: _executarBuscaInterna,
                          ),
                          IconButton(
                            icon: Icon(
                              Icons.delete_outline,
                              color: cores.chalkWhite,
                            ),
                            tooltip: tr(ChaveTexto.picoExcluirGuiaTooltip),
                            onPressed: _confirmarExclusaoPico,
                          ),
                        ],
                      ),
                      const SizedBox(height: 32),
                      if (_viewModel.temRegras)
                        PicoMenuCard(
                          title: tr(ChaveTexto.picoCardRegrasTitulo),
                          subtitle: tr(ChaveTexto.picoCardRegrasSubtitulo),
                          icon: Icons.warning_amber_rounded,
                          iconColor: cores.dryMoss,
                          backgroundColor: cores.caveShadow,
                          titleColor: cores.chalkWhite,
                          subtitleColor: cores.fishBone,
                          onTap: _abrirSecaoRegras,
                        ),
                      PicoMenuCard(
                        title: tr(ChaveTexto.picoCardSetoresTitulo),
                        subtitle: tr(ChaveTexto.picoCardSetoresSubtitulo),
                        icon: Icons.landscape,
                        iconColor: cores.rustIron,
                        backgroundColor: cores.caveShadow,
                        titleColor: cores.chalkWhite,
                        subtitleColor: cores.fishBone,
                        onTap: () {
                          _viewModel.registrarAberturaSetores();
                          AppNav.toSetores(context, cragId: _viewModel.cragId);
                        },
                      ),
                      if (_viewModel.temExplorarLocal)
                        PicoMenuCard(
                          title: tr(ChaveTexto.picoCardExplorarTitulo),
                          subtitle: tr(ChaveTexto.picoCardExplorarSubtitulo),
                          icon: Icons.explore,
                          iconColor: cores.beastHide,
                          backgroundColor: cores.caveShadow,
                          titleColor: cores.chalkWhite,
                          subtitleColor: cores.fishBone,
                          onTap: () {
                            _viewModel.registrarAberturaExplorarLocal();
                            AppNav.toExplorarLocal(
                              context,
                              cragId: _viewModel.cragId,
                            );
                          },
                        ),
                      if (_viewModel.temComunidade)
                        PicoMenuCard(
                          title: tr(ChaveTexto.picoCardComunidadeTitulo),
                          subtitle: tr(ChaveTexto.picoCardComunidadeSubtitulo),
                          icon: Icons.people_outline,
                          iconColor: cores.rustIron,
                          backgroundColor: cores.caveShadow,
                          titleColor: cores.chalkWhite,
                          subtitleColor: cores.fishBone,
                          onTap: _abrirSecaoComunidade,
                        ),
                      const SizedBox(height: 24),
                      Center(
                        child: Text(
                          _viewModel.textoUltimaAtualizacao,
                          style: TextStyle(
                            color: cores.ashGrey,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 100),
                    ],
                  ),
                ),
              ),
            ],
          ),
          floatingActionButton: widget.returnToSetor != null
              ? FloatingActionButton.extended(
                  onPressed: () {
                    _viewModel.registrarAcaoCroqui('voltar_mapa_setor');
                    AppNav.voltarParaMapaSetor(
                      context,
                      setor: widget.returnToSetor!,
                      cragId: _viewModel.cragId,
                    );
                  },
                  backgroundColor: cores.rustIron,
                  icon: Icon(Icons.map, color: cores.chalkWhite),
                  label: Text(
                    tr(ChaveTexto.picoVoltarMapaSetor),
                    style: TextStyle(
                      color: cores.chalkWhite,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                )
              : null,
          floatingActionButtonLocation:
              FloatingActionButtonLocation.centerFloat,
        ),
        );
      },
    );
  }
}
