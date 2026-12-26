// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../aresta_api/proto/generated/croqui.pb.dart';
import '../data/modelos/traducao_croqui.dart';
import '../idioma/controlador_idioma_app.dart';
import '../navigation/funcoes_navegacao.dart';
import '../theme/cores_app.dart';
import '../utils/extrator_detalhes_tecnicos_via.dart';
import '../utils/filtro_grau_escalada.dart';
import '../utils/indexador_escaladas.dart';
import '../widgets/mapa_thumbnail.dart';
import '../view/function_library/setor_functions.dart';
import '../view/view_models/exploracao_croqui_view_model.dart';
import '../widgets/card_indice_escalada.dart';
import '../widgets/compartilhamento/modal_compartilhamento_entidade.dart';
import '../widgets/croqui/cabecalho_exploracao_croqui.dart';
import '../widgets/painel_filtros_indice.dart';

/// Página coordenadora (Dumb UI / MVVM) de exploração de um [Setor] específico de escalada.
class SetorPage extends StatefulWidget {
  final Setor setor;
  final Grupo? grupoContext;
  final String cragId;
  final Croqui? croqui;
  final Escalada? scrollToEscalada;
  final Future<ImageProvider?>? coverProviderFutureOverride;

  const SetorPage({
    super.key,
    required this.setor,
    this.grupoContext,
    required this.cragId,
    this.croqui,
    this.scrollToEscalada,
    this.coverProviderFutureOverride,
  });

  @override
  State<SetorPage> createState() => _SetorPageState();
}

class _SetorPageState extends State<SetorPage> with TickerProviderStateMixin {
  late List<ItemIndiceEscalada> _todasEscaladas;
  late Map<String, List<ItemIndiceEscalada>> _escaladasPorModalidade;
  late List<String> _modalidadesDisponiveis;

  TabController? _tabController;
  int _indiceAbaAtual = 0;

  late final ExploracaoCroquiViewModel _viewModel;
  EstadoFiltrosUnificado get _estadoFiltros => _viewModel.estadoFiltros;
  Future<ImageProvider?>? _coverProviderFuture;
  GlobalKey? _targetKey;

  @override
  void initState() {
    super.initState();
    _coverProviderFuture =
        widget.coverProviderFutureOverride ?? _resolveCoverImage();
    _viewModel = ExploracaoCroquiViewModel(
      cragId: widget.cragId,
      croqui: widget.croqui,
    );
    _viewModel.addListener(_onFiltrosGlobaisAlterados);
    _inicializarDados();

    if (widget.scrollToEscalada != null) {
      _targetKey = GlobalKey();
      _scheduleScrollToTarget();
    }
  }

  void _onFiltrosGlobaisAlterados() {
    if (mounted) {
      setState(() {});
    }
  }

  void _atualizarEstadoFiltros(EstadoFiltrosUnificado novo) {
    _viewModel.atualizarFiltros(novo);
  }

  void _inicializarDados() {
    _todasEscaladas = indexarEscaladasDoSetor(
      widget.setor,
      widget.cragId,
      grupoContext: widget.grupoContext,
    );

    _escaladasPorModalidade = {};
    for (final item in _todasEscaladas) {
      _escaladasPorModalidade.putIfAbsent(item.modalidade, () => []).add(item);
    }

    _modalidadesDisponiveis = _escaladasPorModalidade.keys.toList()
      ..sort((a, b) {
        final countA = _escaladasPorModalidade[a]?.length ?? 0;
        final countB = _escaladasPorModalidade[b]?.length ?? 0;
        final comp = countB.compareTo(countA);
        if (comp != 0) return comp;
        return a.compareTo(b);
      });

    var initialIndex = 0;
    if (widget.scrollToEscalada != null) {
      for (final item in _todasEscaladas) {
        if (item.escalada == widget.scrollToEscalada) {
          final idx = _modalidadesDisponiveis.indexOf(item.modalidade);
          if (idx != -1) {
            initialIndex = idx;
          }
          break;
        }
      }
    }

    _tabController?.dispose();
    if (_modalidadesDisponiveis.length > 1) {
      _tabController = TabController(
        length: _modalidadesDisponiveis.length,
        initialIndex: initialIndex,
        vsync: this,
      );
      _tabController!.addListener(() {
        if (!_tabController!.indexIsChanging &&
            _tabController!.index != _indiceAbaAtual) {
          final novaAba = _modalidadesDisponiveis[_tabController!.index];
          _indiceAbaAtual = _tabController!.index;
          _viewModel.registrarTrocaAba(
            novaAba: novaAba,
            detalhe: 'setor_${widget.setor.nome}',
          );
          setState(() {});
        }
      });
    } else {
      _tabController = null;
    }

    _indiceAbaAtual = initialIndex;
  }

  @override
  void didUpdateWidget(SetorPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.setor != widget.setor ||
        oldWidget.cragId != widget.cragId ||
        oldWidget.coverProviderFutureOverride !=
            widget.coverProviderFutureOverride) {
      _coverProviderFuture =
          widget.coverProviderFutureOverride ?? _resolveCoverImage();
      _viewModel.atualizarContexto(
        novoCragId: widget.cragId,
        novoCroqui: widget.croqui,
      );
      _inicializarDados();
    } else if (oldWidget.croqui != widget.croqui) {
      _viewModel.atualizarContexto(
        novoCragId: widget.cragId,
        novoCroqui: widget.croqui,
      );
    }

    if (widget.scrollToEscalada != oldWidget.scrollToEscalada &&
        widget.scrollToEscalada != null) {
      _targetKey = GlobalKey();
      _scheduleScrollToTarget();
    }
  }

  @override
  void dispose() {
    _viewModel.removeListener(_onFiltrosGlobaisAlterados);
    _viewModel.dispose();
    _tabController?.dispose();
    super.dispose();
  }

  void _scheduleScrollToTarget() {
    Future.delayed(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final targetContext = _targetKey?.currentContext;
        if (targetContext != null) {
          final renderObject = targetContext.findRenderObject();
          if (renderObject is RenderBox &&
              renderObject.attached &&
              renderObject.hasSize) {
            Scrollable.ensureVisible(
              targetContext,
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeInOut,
              alignment: 0.5,
            );
          }
        }
      });
    });
  }

  bool get _temCapa =>
      widget.setor.hasCaminhoImagemCapa() &&
      widget.setor.caminhoImagemCapa.isNotEmpty;

  Future<ImageProvider?> _resolveCoverImage() async {
    if (_temCapa) {
      return resolveImagePathProvider(
        widget.cragId,
        widget.setor.caminhoImagemCapa,
        larguraAlvo: 600,
      );
    }
    return null;
  }

  String _formatarRotuloAba(String modalidade) {
    final nomePlural = ExtratorDetalhesTecnicosVia.traduzirRotuloModalidade(
      modalidade,
      plural: true,
    );
    final viasBase = _escaladasPorModalidade[modalidade] ?? [];
    if (_estadoFiltros.temFiltrosAtivosParaModalidade(modalidade)) {
      final filtradas = _estadoFiltros
          .filtrarEscaladas(viasBase, modalidadeEspecifica: modalidade)
          .length;
      return '$nomePlural ($filtradas/${viasBase.length})';
    }
    return '$nomePlural (${viasBase.length})';
  }

  List<String> _obterConquistadoresDisponiveis(String modalidade) {
    final viasBase = _escaladasPorModalidade[modalidade] ?? _todasEscaladas;
    return viasBase
        .expand((v) => v.conquistadores)
        .map((c) => c.trim())
        .where((c) => c.isNotEmpty)
        .toSet()
        .toList()
      ..sort((a, b) => a.compareTo(b));
  }

  bool _temClassicasDisponiveis(String modalidade) {
    final viasBase = _escaladasPorModalidade[modalidade] ?? _todasEscaladas;
    return viasBase.any((v) => v.isDestaque);
  }

  Map<String, FaixaGrauDisponivel> _obterFaixasGrauDisponiveis(
    String modalidade,
  ) {
    final viasBase = _escaladasPorModalidade[modalidade] ?? _todasEscaladas;
    return calcularFaixasGrauDisponiveis(viasBase);
  }

  @override
  Widget build(BuildContext context) {
    final notificadorTraducao = _viewModel.notificadorTraducao;
    return ListenableBuilder(
      listenable: Listenable.merge([
        ControladorIdiomaApp.instancia.notificadorIdioma,
        ?notificadorTraducao,
      ]),
      builder: (context, _) => _construirConteudo(
        context,
        estadoTraducao: notificadorTraducao?.value,
        aoAlternarOriginal: _viewModel.alternadorIdiomaOriginal,
      ),
    );
  }

  Widget _construirConteudo(
    BuildContext context, {
    EstadoTraducaoCroqui? estadoTraducao,
    VoidCallback? aoAlternarOriginal,
  }) {
    final validMapas = widget.setor.mapas
        .where(
          (m) =>
              m.caminhoImagemMapa.isNotEmpty &&
              m.larguraMapa > 0 &&
              m.alturaMapa > 0,
        )
        .toList();

    final abaAtual = _modalidadesDisponiveis.isNotEmpty
        ? _modalidadesDisponiveis[_tabController?.index ?? _indiceAbaAtual]
        : '';

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: CustomScrollView(
        slivers: [
          CabecalhoSliverExploracaoCroqui(
            titulo: widget.setor.nome,
            temCapa: _temCapa,
            coverProviderFuture: _coverProviderFuture,
            mostrarCompartilhar: widget.setor.uid.isNotEmpty,
            tooltipCompartilhar: context.textos.pico.setorCompartilharTooltip,
            aoCompartilhar: () {
              exibirModalCompartilhamentoEntidade(
                context,
                dados: _viewModel.construirCompartilhamentoSetor(
                  widget.setor,
                  grupoContext: widget.grupoContext,
                ),
              );
            },
          ),
          SliverToBoxAdapter(
            child: SafeArea(
              top: false,
              bottom: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SecaoIntroducaoExploracaoCroqui(
                    cragId: widget.cragId,
                    entidadeUid: widget.setor.uid,
                    nomeContexto: widget.setor.nome,
                    descricaoOriginal: widget.setor.descricao,
                    estadoTraducao: estadoTraducao,
                    aoAlternarOriginal: aoAlternarOriginal,
                    mapasValidos: validMapas,
                    setorContext: widget.setor,
                    grupoContext: widget.grupoContext,
                    tabController: _tabController,
                    rotulosAbas: _modalidadesDisponiveis
                        .map(_formatarRotuloAba)
                        .toList(),
                    aoTocarAba: () => setState(() {}),
                  ),
                  PainelFiltrosIndice(
                    cragId: widget.cragId,
                    estadoUnificado: _estadoFiltros,
                    abaAtiva: abaAtual,
                    modalidadesDisponiveis: _modalidadesDisponiveis,
                    setoresDisponiveis: [widget.setor.nome],
                    gruposDisponiveis: widget.grupoContext != null
                        ? [widget.grupoContext!.nome]
                        : const [],
                    conquistadoresDisponiveis:
                        _obterConquistadoresDisponiveis(abaAtual),
                    temClassicasDisponiveis:
                        _temClassicasDisponiveis(abaAtual),
                    faixasGrauDisponiveis:
                        _obterFaixasGrauDisponiveis(abaAtual),
                    totalResultados: _obterEscaladasFiltradas(abaAtual).length,
                    onFiltrosUnificadosChanged: _atualizarEstadoFiltros,
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: EdgeInsetsDirectional.fromSTEB(
              16,
              12,
              16,
              24 + MediaQuery.of(context).padding.bottom,
            ),
            sliver: _buildSliverEscaladas(context, abaAtual),
          ),
        ],
      ),
    );
  }

  List<ItemIndiceEscalada> _obterEscaladasFiltradas(String modalidade) {
    final viasBase = modalidade.isNotEmpty
        ? (_escaladasPorModalidade[modalidade] ?? [])
        : _todasEscaladas;

    return _estadoFiltros.filtrarEscaladas(
      viasBase,
      modalidadeEspecifica: modalidade.isNotEmpty ? modalidade : null,
    );
  }

  Widget _buildSliverEscaladas(BuildContext context, String modalidade) {
    final colors = context.colors;
    final viasFiltradas = _obterEscaladasFiltradas(modalidade);

    if (viasFiltradas.isEmpty) {
      return SliverToBoxAdapter(
        child: SafeArea(
          top: false,
          bottom: true,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: Text(
                context.textos.pico.setorNenhumaEscaladaFiltrosAtuais,
                style: TextStyle(color: colors.ashGrey, fontSize: 14),
              ),
            ),
          ),
        ),
      );
    }

    return SliverList(
      delegate: SliverChildBuilderDelegate((context, index) {
        final item = viasFiltradas[index];
        final rotulos = resolveRouteLabels(item.escalada, widget.setor);
        final isTarget =
            widget.scrollToEscalada != null &&
            item.escalada == widget.scrollToEscalada;

        final card = CardIndiceEscalada(
          item: item,
          rotuloCroqui: rotulos,
          mostrarLocalizacao: false,
          isTarget: isTarget,
          onTap: () {
            _viewModel.registrarAberturaVia(
              nomeSetor: widget.setor.nome,
              nomeVia: item.nome,
              origem: 'setor_${modalidade.toLowerCase()}',
            );
            AppNav.toVia(
              context,
              escalada: item.escalada,
              setor: widget.setor,
              grupo: widget.grupoContext,
            );
          },
        );

        return SafeArea(
          top: false,
          bottom: index == viasFiltradas.length - 1,
          child: isTarget ? KeyedSubtree(key: _targetKey, child: card) : card,
        );
      }, childCount: viasFiltradas.length),
    );
  }
}
