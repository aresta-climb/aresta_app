// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../aresta_api/proto/generated/croqui.pb.dart';
import '../data/modelos/traducao_croqui.dart';
import '../i18n/generated/strings.g.dart';
import '../idioma/controlador_idioma_app.dart';
import '../navigation/funcoes_navegacao.dart';
import '../theme/cores_app.dart';
import '../utils/extrator_detalhes_tecnicos_via.dart';
import '../utils/filtro_grau_escalada.dart';
import '../utils/indexador_escaladas.dart';
import '../widgets/mapa_thumbnail.dart';
import '../view/function_library/pico_functions.dart';
import '../view/view_models/exploracao_croqui_view_model.dart';
import '../widgets/card_indice_escalada.dart';
import '../widgets/compartilhamento/modal_compartilhamento_entidade.dart';
import '../widgets/croqui/cabecalho_exploracao_croqui.dart';
import '../widgets/painel_filtros_indice.dart';

/// Página coordenadora (Dumb UI / MVVM) que exibe os setores e escaladas de um [Grupo] específico.
class GrupoPage extends StatefulWidget {
  final Grupo grupo;
  final String cragId;
  final Croqui? croqui;
  final void Function(ItemIndiceEscalada item)? onViaTap;
  final Future<ImageProvider?>? coverProviderFutureOverride;

  const GrupoPage({
    super.key,
    required this.grupo,
    required this.cragId,
    this.croqui,
    this.onViaTap,
    this.coverProviderFutureOverride,
  });

  @override
  State<GrupoPage> createState() => _GrupoPageState();
}

class _GrupoPageState extends State<GrupoPage> with TickerProviderStateMixin {
  late List<ItemIndiceEscalada> _todasEscaladas;
  late Map<String, List<ItemIndiceEscalada>> _escaladasPorModalidade;
  late List<String> _modalidadesDisponiveis;
  late List<String> _abasDisponiveis;

  TabController? _tabController;
  int _indiceAbaAtual = 0;

  late final ExploracaoCroquiViewModel _viewModel;
  EstadoFiltrosUnificado get _estadoFiltros => _viewModel.estadoFiltros;
  Future<ImageProvider?>? _coverProviderFuture;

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
  }

  void _onFiltrosGlobaisAlterados() {
    if (mounted) {
      setState(() {});
    }
  }

  void _atualizarEstadoFiltros(EstadoFiltrosUnificado novo) {
    _viewModel.atualizarFiltros(novo, contextoOrdenacao: 'grupo');
  }

  @override
  void didUpdateWidget(GrupoPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.grupo != widget.grupo ||
        oldWidget.cragId != widget.cragId ||
        oldWidget.coverProviderFutureOverride !=
            widget.coverProviderFutureOverride) {
      _coverProviderFuture =
          widget.coverProviderFutureOverride ?? _resolveCoverImage();
      _tabController?.dispose();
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
  }

  @override
  void dispose() {
    _viewModel.removeListener(_onFiltrosGlobaisAlterados);
    _viewModel.dispose();
    _tabController?.dispose();
    super.dispose();
  }

  bool get _temCapa =>
      widget.grupo.hasCaminhoImagemCapa() &&
      widget.grupo.caminhoImagemCapa.isNotEmpty;

  Future<ImageProvider?> _resolveCoverImage() async {
    if (_temCapa) {
      return resolveImagePathProvider(
        widget.cragId,
        widget.grupo.caminhoImagemCapa,
        larguraAlvo: 600,
      );
    }
    return null;
  }

  void _inicializarDados() {
    _todasEscaladas = indexarEscaladasDoGrupo(widget.grupo, widget.cragId);

    const ordemPreferencial = [
      'Esportiva',
      'Boulder',
      'Móvel',
      'Multienfiada',
      'Highline',
    ];

    _escaladasPorModalidade = {};
    for (final item in _todasEscaladas) {
      final mod = item.modalidade.isNotEmpty ? item.modalidade : 'Outras';
      _escaladasPorModalidade.putIfAbsent(mod, () => []).add(item);
    }

    _modalidadesDisponiveis = ordemPreferencial
        .where((m) => _escaladasPorModalidade.containsKey(m))
        .toList();

    for (final mod in _escaladasPorModalidade.keys) {
      if (!_modalidadesDisponiveis.contains(mod)) {
        _modalidadesDisponiveis.add(mod);
      }
    }

    _abasDisponiveis = ['Setores', ..._modalidadesDisponiveis];

    _indiceAbaAtual = 0;
    _tabController = TabController(
      length: _abasDisponiveis.length,
      initialIndex: 0,
      vsync: this,
    );

    _tabController!.addListener(() {
      if (!_tabController!.indexIsChanging &&
          _tabController!.index != _indiceAbaAtual) {
        final novaAba = _abasDisponiveis[_tabController!.index];
        _indiceAbaAtual = _tabController!.index;
        _viewModel.registrarTrocaAba(novaAba: novaAba, detalhe: novaAba);
        setState(() {});
      }
    });
  }

  String _formatarRotuloAba(String aba) {
    if (aba == 'Setores') {
      final total = widget.grupo.setores.where((s) => s.hasConteudo()).length;
      final rotuloSetores = t.home.buscaSetores;
      if (_estadoFiltros.temFiltrosAtivos) {
        final filtrados = _obterSetoresFiltrados().length;
        return '$rotuloSetores ($filtrados/$total)';
      }
      return '$rotuloSetores ($total)';
    }

    final nomePlural = ExtratorDetalhesTecnicosVia.traduzirRotuloModalidade(
      aba,
      plural: true,
    );
    final contador = _estadoFiltros.obterContadorModalidade(
      aba,
      _todasEscaladas,
    );
    return '$nomePlural $contador';
  }

  List<String> _obterSetoresDisponiveis(String abaAtual) {
    if (abaAtual == 'Setores') {
      return widget.grupo.setores
          .where((s) => s.hasConteudo())
          .map((s) => s.conteudo.nome)
          .toList()
        ..sort((a, b) => a.compareTo(b));
    }
    final vias = _escaladasPorModalidade[abaAtual] ?? [];
    return vias
        .map((v) => v.setor.nome)
        .where((n) => n.isNotEmpty)
        .toSet()
        .toList()
      ..sort((a, b) => a.compareTo(b));
  }

  List<String> _obterConquistadoresDisponiveis(String abaAtual) {
    final viasBase = abaAtual == 'Setores'
        ? _todasEscaladas
        : (_escaladasPorModalidade[abaAtual] ?? []);

    return viasBase
        .expand((v) => v.conquistadores)
        .map((c) => c.trim())
        .where((c) => c.isNotEmpty)
        .toSet()
        .toList()
      ..sort((a, b) => a.compareTo(b));
  }

  bool _temClassicasDisponiveis(String abaAtual) {
    final viasBase = abaAtual == 'Setores'
        ? _todasEscaladas
        : (_escaladasPorModalidade[abaAtual] ?? []);

    return viasBase.any((v) => v.isDestaque);
  }

  Map<String, FaixaGrauDisponivel> _obterFaixasGrauDisponiveis(
    String abaAtual,
  ) {
    final viasBase = abaAtual == 'Setores'
        ? _todasEscaladas
        : (_escaladasPorModalidade[abaAtual] ?? []);
    return calcularFaixasGrauDisponiveis(viasBase);
  }

  List<Setor> _obterSetoresFiltrados() {
    final setoresValidos = widget.grupo.setores
        .where((s) => s.hasConteudo())
        .map((s) => s.conteudo)
        .toList();

    List<Setor> filtrados;
    if (_estadoFiltros.temFiltrosAtivos) {
      final viasValidas = _estadoFiltros.filtrarEscaladas(_todasEscaladas);
      final nomesSetoresComVias = viasValidas.map((v) => v.setor.nome).toSet();
      filtrados = setoresValidos
          .where((setor) => nomesSetoresComVias.contains(setor.nome))
          .toList();
    } else {
      filtrados = List<Setor>.from(setoresValidos);
    }

    switch (_estadoFiltros.tipoOrdenacao) {
      case TipoOrdenacaoExploracao.padrao:
        return _estadoFiltros.direcaoCrescente
            ? filtrados
            : filtrados.reversed.toList();
      case TipoOrdenacaoExploracao.alfabetico:
        filtrados.sort((a, b) {
          final comp = a.nome.toLowerCase().compareTo(b.nome.toLowerCase());
          return _estadoFiltros.direcaoCrescente ? comp : -comp;
        });
        return filtrados;
      case TipoOrdenacaoExploracao.grau:
        filtrados.sort((a, b) {
          final medA = calcularMedianaGrauSetor(a.escaladas);
          final medB = calcularMedianaGrauSetor(b.escaladas);
          final comp = _estadoFiltros.direcaoCrescente
              ? medA.compareTo(medB)
              : medB.compareTo(medA);
          if (comp != 0) return comp;
          return a.nome.toLowerCase().compareTo(b.nome.toLowerCase());
        });
        return filtrados;
    }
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
    final validMapas = widget.grupo.mapas
        .where(
          (m) =>
              m.caminhoImagemMapa.isNotEmpty &&
              m.larguraMapa > 0 &&
              m.alturaMapa > 0,
        )
        .toList();

    final abaAtual = _abasDisponiveis[_tabController?.index ?? 0];
    final isAbaSetores = abaAtual == 'Setores';

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: CustomScrollView(
        slivers: [
          CabecalhoSliverExploracaoCroqui(
            titulo: widget.grupo.nome,
            temCapa: _temCapa,
            coverProviderFuture: _coverProviderFuture,
            mostrarCompartilhar: widget.grupo.uid.isNotEmpty,
            tooltipCompartilhar:
                context.textos.pico.setorCompartilharGrupoTooltip,
            aoCompartilhar: () {
              exibirModalCompartilhamentoEntidade(
                context,
                dados: _viewModel.construirCompartilhamentoGrupo(widget.grupo),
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
                    entidadeUid: widget.grupo.uid,
                    nomeContexto: widget.grupo.nome,
                    descricaoOriginal: widget.grupo.descricao,
                    estadoTraducao: estadoTraducao,
                    aoAlternarOriginal: aoAlternarOriginal,
                    mapasValidos: validMapas,
                    grupoContext: widget.grupo,
                    tabController: _tabController,
                    rotulosAbas: _abasDisponiveis
                        .map(_formatarRotuloAba)
                        .toList(),
                    aoTocarAba: () => setState(() {}),
                  ),
                  PainelFiltrosIndice(
                    cragId: widget.cragId,
                    estadoUnificado: _estadoFiltros,
                    abaAtiva: abaAtual,
                    modalidadesDisponiveis: _modalidadesDisponiveis,
                    setoresDisponiveis: _obterSetoresDisponiveis(abaAtual),
                    gruposDisponiveis: const [],
                    conquistadoresDisponiveis:
                        _obterConquistadoresDisponiveis(abaAtual),
                    temClassicasDisponiveis: _temClassicasDisponiveis(abaAtual),
                    faixasGrauDisponiveis:
                        _obterFaixasGrauDisponiveis(abaAtual),
                    totalResultados: isAbaSetores
                        ? _obterSetoresFiltrados().length
                        : _estadoFiltros
                              .filtrarEscaladas(
                                _todasEscaladas,
                                modalidadeEspecifica: abaAtual,
                              )
                              .length,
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
            sliver: isAbaSetores
                ? _buildSliverSetores(context)
                : _buildSliverModalidade(context, abaAtual),
          ),
        ],
      ),
    );
  }

  Widget _buildSliverSetores(BuildContext context) {
    final colors = context.colors;
    final setoresFiltrados = _obterSetoresFiltrados();

    if (setoresFiltrados.isEmpty) {
      return SliverToBoxAdapter(
        child: SafeArea(
          top: false,
          bottom: true,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: Text(
                context.textos.pico.setorNenhumSetorDisponivel,
                style: TextStyle(color: colors.ashGrey, fontSize: 14),
              ),
            ),
          ),
        ),
      );
    }

    return SliverList(
      delegate: SliverChildBuilderDelegate((context, index) {
        final setor = setoresFiltrados[index];
        final viasDoSetor = _todasEscaladas
            .where((e) => e.setor.nome == setor.nome)
            .toList();
        final viasFiltradas = _estadoFiltros.temFiltrosAtivos
            ? _estadoFiltros.filtrarEscaladas(viasDoSetor)
            : viasDoSetor;
        final escaladasFiltradas = _estadoFiltros.temFiltrosAtivos
            ? viasFiltradas.map((e) => e.escalada)
            : null;

        return SafeArea(
          top: false,
          bottom: index == setoresFiltrados.length - 1,
          child: buildSectorTile(
            context,
            setor,
            widget.cragId,
            grupoContext: widget.grupo,
            escaladasFiltradas: escaladasFiltradas,
          ),
        );
      }, childCount: setoresFiltrados.length),
    );
  }

  Widget _buildSliverModalidade(BuildContext context, String modalidade) {
    final colors = context.colors;
    final viasBase = _escaladasPorModalidade[modalidade] ?? [];
    final viasFiltradas = _estadoFiltros.filtrarEscaladas(
      viasBase,
      modalidadeEspecifica: modalidade,
    );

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
        return SafeArea(
          top: false,
          bottom: index == viasFiltradas.length - 1,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: CardIndiceEscalada(
              item: item,
              onTap: () {
                _viewModel.registrarAberturaVia(
                  nomeSetor: item.setor.nome,
                  nomeVia: item.nome,
                  origem: 'grupo_${modalidade.toLowerCase()}',
                );
                if (widget.onViaTap != null) {
                  widget.onViaTap!(item);
                } else {
                  AppNav.toVia(
                    context,
                    escalada: item.escalada,
                    setor: item.setor,
                    grupo: widget.grupo,
                    croqui: widget.croqui,
                    cragId: widget.cragId,
                  );
                }
              },
            ),
          ),
        );
      }, childCount: viasFiltradas.length),
    );
  }
}
