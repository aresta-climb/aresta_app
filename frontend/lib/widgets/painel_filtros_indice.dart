// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../i18n/generated/strings.g.dart';
import '../idioma/controlador_idioma_app.dart';
import '../navigation/arvore_navegacao.dart';
import '../navigation/wrapper_navegacao_arvore.dart';
import '../theme/cores_app.dart';
import '../utils/filtro_grau_escalada.dart';
import '../view/function_library/biblioteca_funcoes_comuns.dart';
import '../view/view_models/telemetria_ui_view_model.dart';
import 'barra_ordenacao_exploracao.dart';
import 'filtros_indice/chips_ativos_filtros_indice.dart';
import 'filtros_indice/regua_grau_filtros_indice.dart';
import 'filtros_indice/seletores_modal_filtros_indice.dart';

/// Painel expansível e colapsável (*expando*) para controle de filtros
/// e ordenação da exploração unificada de Setores & Escaladas.
///
/// Suporta o modo superset (quando na aba 'Setores') e o modo contextual
/// (quando em abas de modalidades individuais), operando exclusivamente sobre
/// [EstadoFiltrosUnificado].
class PainelFiltrosIndice extends StatefulWidget {
  final String? cragId;
  final EstadoFiltrosUnificado estadoUnificado;
  final String? abaAtiva;
  final List<String> modalidadesDisponiveis;
  final List<String> setoresDisponiveis;
  final List<String> gruposDisponiveis;
  final List<String> conquistadoresDisponiveis;
  final bool? possuiConquistadores;
  final bool temClassicasDisponiveis;
  final Map<String, FaixaGrauDisponivel>? faixasGrauDisponiveis;
  final int? totalResultados;
  final ValueChanged<EstadoFiltrosUnificado>? onFiltrosUnificadosChanged;
  final bool inicialmenteExpandido;

  const PainelFiltrosIndice({
    super.key,
    this.cragId,
    required this.estadoUnificado,
    this.abaAtiva,
    this.modalidadesDisponiveis = const [],
    this.setoresDisponiveis = const [],
    this.gruposDisponiveis = const [],
    this.conquistadoresDisponiveis = const [],
    this.possuiConquistadores,
    this.temClassicasDisponiveis = true,
    this.faixasGrauDisponiveis,
    this.totalResultados,
    this.onFiltrosUnificadosChanged,
    this.inicialmenteExpandido = false,
  });

  @override
  State<PainelFiltrosIndice> createState() => _PainelFiltrosIndiceState();
}

class _PainelFiltrosIndiceState extends State<PainelFiltrosIndice> {
  final ValueNotifier<int> _versaoNotificador = ValueNotifier<int>(0);
  bool _modalAberto = false;

  String get _abaEfetiva => widget.abaAtiva ?? 'Esportiva';
  bool get _isModoSetores => _abaEfetiva.toLowerCase() == 'setores';

  void _logTelemetria(String acao, {String? detalhe}) {
    TelemetriaUiViewModel.registrarAcaoPainelFiltros(
      cragId: widget.cragId,
      acao: acao,
      abaEfetiva: _abaEfetiva,
      detalhe: detalhe,
    );
  }

  void _registrarTelemetriaOrdenacao(
    TipoOrdenacaoExploracao tipo,
    bool crescente,
  ) {
    final detalhe = '${tipo.name}_${crescente ? 'asc' : 'desc'}';
    TelemetriaUiViewModel.registrarOrdenacaoPainelFiltros(
      cragId: widget.cragId,
      abaEfetiva: _abaEfetiva,
      detalhe: detalhe,
    );
  }

  void _notificarMudanca() {
    if (mounted) {
      _versaoNotificador.value++;
    }
  }

  @override
  void initState() {
    super.initState();
    if (widget.inicialmenteExpandido) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _abrirModalControles(context);
        }
      });
    }
  }

  @override
  void didUpdateWidget(PainelFiltrosIndice oldWidget) {
    super.didUpdateWidget(oldWidget);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _notificarMudanca();
    });
  }

  @override
  void dispose() {
    _versaoNotificador.dispose();
    super.dispose();
  }

  int _contarFiltrosAtivos() => contarFiltrosAtivosIndice(
    estadoUnificado: widget.estadoUnificado,
    isModoSetores: _isModoSetores,
    abaEfetiva: _abaEfetiva,
    modalidadesDisponiveis: widget.modalidadesDisponiveis,
  );

  void _atualizarFiltros({
    Set<String>? modalidadesAtivas,
    bool clearModalidadesAtivas = false,
    Map<String, int>? minGrauPorModalidade,
    Map<String, int>? maxGrauPorModalidade,
    Set<String>? setores,
    Set<String>? grupos,
    Set<String>? conquistadores,
    bool? apenasClassicas,
    TipoOrdenacaoExploracao? tipoOrdenacao,
    bool? direcaoCrescente,
  }) {
    final u = widget.estadoUnificado;
    final normalizarModalidades =
        modalidadesAtivas != null && modalidadesAtivas.isEmpty;
    final novo = u.copyWith(
      modalidadesAtivas: normalizarModalidades ? const {} : modalidadesAtivas,
      clearModalidadesAtivas: clearModalidadesAtivas || normalizarModalidades,
      minGrauPorModalidade: minGrauPorModalidade,
      maxGrauPorModalidade: maxGrauPorModalidade,
      setores: setores,
      grupos: grupos,
      conquistadores: conquistadores,
      apenasClassicas: apenasClassicas,
      tipoOrdenacao: tipoOrdenacao,
      direcaoCrescente: direcaoCrescente,
    );
    widget.onFiltrosUnificadosChanged?.call(novo);
    _notificarMudanca();
  }

  void _limparFiltros() {
    _logTelemetria('limpar_filtros');
    if (_isModoSetores) {
      widget.onFiltrosUnificadosChanged?.call(const EstadoFiltrosUnificado());
    } else {
      final u = widget.estadoUnificado;
      final catAba = EstadoFiltrosUnificado.obterCategoriaGrau(_abaEfetiva);
      final mins = Map<String, int>.from(u.minGrauPorModalidade)
        ..remove(catAba)
        ..removeWhere(
          (k, _) => EstadoFiltrosUnificado.obterCategoriaGrau(k) == catAba,
        );
      final maxs = Map<String, int>.from(u.maxGrauPorModalidade)
        ..remove(catAba)
        ..removeWhere(
          (k, _) => EstadoFiltrosUnificado.obterCategoriaGrau(k) == catAba,
        );
      final limpo = u.copyWith(
        minGrauPorModalidade: mins,
        maxGrauPorModalidade: maxs,
        clearSetores: true,
        clearGrupos: true,
        clearConquistadores: true,
        apenasClassicas: false,
        termoBusca: '',
        tipoOrdenacao: TipoOrdenacaoExploracao.padrao,
        direcaoCrescente: true,
      );
      widget.onFiltrosUnificadosChanged?.call(limpo);
    }
    _notificarMudanca();
  }

  Future<void> _abrirModalControles(BuildContext context) async {
    if (_modalAberto) return;
    _modalAberto = true;
    _logTelemetria('expandir_filtros');

    final ctrl =
        TreeNavigationWrapper.maybeOf(context)?.treeController ??
        TreeNavigationWrapper.currentTreeController;
    final interceptorAnterior = ctrl?.onBackInterceptor;
    if (ctrl != null) {
      ctrl.navigateTo(
        ControlesNode(cragId: widget.cragId, parent: ctrl.currentNode),
      );
      ctrl.onBackInterceptor = () {
        final navigator = Navigator.of(context, rootNavigator: true);
        if (navigator.canPop()) {
          navigator.pop();
          return true;
        }
        return false;
      };
    }

    try {
      await showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        isScrollControlled: true,
        backgroundColor: context.colors.deepBasalt,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (sheetContext) {
          return ListenableBuilder(
            listenable: Listenable.merge([
              _versaoNotificador,
              ControladorIdiomaApp.instancia.notificadorIdioma,
            ]),
            builder: (context, _) {
              return _buildModalControlesConteudo(sheetContext);
            },
          );
        },
      );
    } finally {
      if (ctrl != null) {
        ctrl.onBackInterceptor = interceptorAnterior;
      }
      _modalAberto = false;
      if (ctrl != null && ctrl.currentNode is ControlesNode) {
        ctrl.goBack();
      }
      _logTelemetria('colapsar_filtros');
    }
  }

  Widget _buildSecaoTitulo(BuildContext context, String titulo) {
    return Text(
      titulo,
      style: TextStyle(
        color: context.colors.ashGrey,
        fontSize: 12,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  String _obterTextoBotaoAplicar() {
    final total = widget.totalResultados;
    if (total == null) {
      return t.comum.aplicar;
    }
    return t.comum.aplicarResultados(n: total);
  }

  Widget _buildModalControlesConteudo(BuildContext context) {
    final colors = context.colors;
    final u = widget.estadoUnificado;
    final totalAtivos = _contarFiltrosAtivos();
    final temConquistadoresCadastrados =
        widget.possuiConquistadores ??
        (widget.conquistadoresDisponiveis.isNotEmpty ||
            u.conquistadores.isNotEmpty);
    final apenasClassicasAtivo = u.apenasClassicas;
    final categoriasSliders = obterCategoriasParaSlidersIndice(
      widget.modalidadesDisponiveis,
    );

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 10, bottom: 6),
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.graniteEdge,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.tune_rounded,
                        size: 20,
                        color: colors.rustIron,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          t.explorar.filtrosOrdenacao,
                          style: TextStyle(
                            color: colors.chalkWhite,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      buildFeedbackButton(context, color: colors.ashGrey),
                      const SizedBox(width: 4),
                      IconButton(
                        key: const Key('btn_fechar_painel_filtros_indice'),
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        icon: Icon(
                          Icons.close,
                          size: 20,
                          color: colors.ashGrey,
                        ),
                        onPressed: () => Navigator.of(context).pop(),
                        tooltip: t.comum.fechar,
                      ),
                    ],
                  ),
                  if (totalAtivos > 0) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: colors.rustIron.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: colors.rustIron.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Text(
                            t.pico.filtrosAtivos(n: totalAtivos),
                            style: TextStyle(
                              color: colors.rustIron,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: _limparFiltros,
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 4,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Text(
                            t.comum.limpar,
                            style: TextStyle(
                              color: colors.ashGrey,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            Divider(height: 1, color: colors.graniteEdge),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSecaoTitulo(context, t.explorar.ordenacaoSecao),
                    const SizedBox(height: 10),
                    BarraOrdenacaoExploracao(
                      ordenacaoAtual: u.tipoOrdenacao,
                      direcaoCrescente: u.direcaoCrescente,
                      onOrdenacaoChanged: (tipo) {
                        _registrarTelemetriaOrdenacao(tipo, u.direcaoCrescente);
                        _atualizarFiltros(tipoOrdenacao: tipo);
                      },
                      onDirecaoChanged: (crescente) {
                        _registrarTelemetriaOrdenacao(
                          u.tipoOrdenacao,
                          crescente,
                        );
                        _atualizarFiltros(direcaoCrescente: crescente);
                      },
                    ),
                    const SizedBox(height: 20),
                    _buildSecaoTitulo(context, t.pico.filtroSecaoFiltros),
                    const SizedBox(height: 12),
                    if (_isModoSetores &&
                        widget.modalidadesDisponiveis.isNotEmpty) ...[
                      _buildSecaoTitulo(
                        context,
                        t.pico.filtroModalidadesTitulo,
                      ),
                      const SizedBox(height: 8),
                      SeletorModalidadesAtivasIndice(
                        estadoUnificado: u,
                        modalidadesDisponiveis: widget.modalidadesDisponiveis,
                        aoAtualizarModalidades: _atualizarFiltros,
                        aoRegistrarTelemetria: _logTelemetria,
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (_isModoSetores) ...[
                      ...categoriasSliders.map((cat) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: ReguaGrauFiltrosIndice(
                            categoria: cat,
                            isModoSetores: true,
                            temAmbasCategorias: categoriasSliders.length > 1,
                            estadoUnificado: u,
                            modalidadesDisponiveis:
                                widget.modalidadesDisponiveis,
                            faixaDisponivel:
                                widget.faixasGrauDisponiveis?[cat],
                            aoAtualizarGrau: _atualizarFiltros,
                            aoRegistrarTelemetria: _logTelemetria,
                          ),
                        );
                      }),
                    ] else ...[
                      ReguaGrauFiltrosIndice(
                        categoria: EstadoFiltrosUnificado.obterCategoriaGrau(
                          _abaEfetiva,
                        ),
                        isModoSetores: false,
                        temAmbasCategorias: false,
                        estadoUnificado: u,
                        modalidadesDisponiveis: widget.modalidadesDisponiveis,
                        faixaDisponivel: widget.faixasGrauDisponiveis?[
                          EstadoFiltrosUnificado.obterCategoriaGrau(
                            _abaEfetiva,
                          )
                        ],
                        aoAtualizarGrau: _atualizarFiltros,
                        aoRegistrarTelemetria: _logTelemetria,
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (!_isModoSetores) ...[
                      _buildSecaoTitulo(context, t.pico.filtroLocalizacao),
                      const SizedBox(height: 8),
                      SeletorLocalizacaoIndice(
                        estadoUnificado: u,
                        setoresDisponiveis: widget.setoresDisponiveis,
                        gruposDisponiveis: widget.gruposDisponiveis,
                        aoAtualizarLocalizacao: _atualizarFiltros,
                        aoRegistrarTelemetria: _logTelemetria,
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (temConquistadoresCadastrados) ...[
                      _buildSecaoTitulo(
                        context,
                        t.pico.filtroConquistaAutores,
                      ),
                      const SizedBox(height: 8),
                      SeletorConquistadoresIndice(
                        estadoUnificado: u,
                        conquistadoresDisponiveis:
                            widget.conquistadoresDisponiveis,
                        aoAtualizarConquistadores: (novos) =>
                            _atualizarFiltros(conquistadores: novos),
                        aoRegistrarTelemetria: _logTelemetria,
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (widget.temClassicasDisponiveis)
                      FilterChip(
                        selected: apenasClassicasAtivo,
                        label: Text(
                          t.pico.filtroApenasClassicas,
                          style: TextStyle(
                            color: apenasClassicasAtivo
                                ? colors.deepBasalt
                                : colors.chalkWhite,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                        selectedColor: Colors.amber,
                        backgroundColor: colors.deepBasalt,
                        side: BorderSide(
                          color: apenasClassicasAtivo
                              ? Colors.amber
                              : colors.graniteEdge,
                        ),
                        onSelected: (selecionado) {
                          _logTelemetria(
                            'filtrar_classicas',
                            detalhe: selecionado ? 'true' : 'false',
                          );
                          _atualizarFiltros(apenasClassicas: selecionado);
                        },
                      ),
                  ],
                ),
              ),
            ),
            Divider(height: 1, color: colors.graniteEdge),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 12),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.rustIron,
                    foregroundColor: colors.chalkWhite,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    _obterTextoBotaoAplicar(),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<IdiomaApp>(
      valueListenable: ControladorIdiomaApp.instancia.notificadorIdioma,
      builder: (context, _, _) => _construirPainel(context),
    );
  }

  Widget _construirPainel(BuildContext context) {
    final totalAtivos = _contarFiltrosAtivos();
    final chips = construirListaChipsFiltrosIndice(
      context: context,
      estadoUnificado: widget.estadoUnificado,
      isModoSetores: _isModoSetores,
      abaEfetiva: _abaEfetiva,
      modalidadesDisponiveis: widget.modalidadesDisponiveis,
      aoAtualizarFiltros: _atualizarFiltros,
      aoRegistrarOrdenacao: _registrarTelemetriaOrdenacao,
      aoRegistrarTelemetria: _logTelemetria,
    );

    return BarraResumoFiltrosIndice(
      totalAtivos: totalAtivos,
      chips: chips,
      aoAbrirModal: () => _abrirModalControles(context),
    );
  }
}
