// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:flutter/material.dart';
import '../idioma/controlador_idioma_app.dart';
import '../main.dart';
import '../navigation/arvore_navegacao.dart';
import '../navigation/localizador_destino_uid.dart';
import '../theme/cores_app.dart';
import '../view/function_library/funcoes_home.dart';
import '../view/view_models/busca_global_view_model.dart';
import 'bottom_sheets/modal_croqui_sem_conexao.dart';

/// Barra e tela declarativa (Dumb UI / MVVM) de Busca Global.
///
/// Delega a coleta relacional de `catalogo.db`, mesclagem com sessão online, indexação `Fuzzy`
/// memoizada e telemetria ao [BuscaGlobalViewModel], mantendo-se responsável apenas pela
/// árvore visual, foco de teclado e modais de transição/conectividade.
class GlobalSearch extends StatefulWidget {
  final Object datasetRepo;
  final List<Object> downloadedPicos;
  final bool autoFocus;
  final TreeNavigationController? treeController;

  const GlobalSearch({
    super.key,
    required this.datasetRepo,
    required this.downloadedPicos,
    this.autoFocus = true,
    this.treeController,
  });

  @override
  State<GlobalSearch> createState() => _GlobalSearchState();
}

class _GlobalSearchState extends State<GlobalSearch> {
  late final BuscaGlobalViewModel _viewModel;
  final FocusNode _searchFocusNode = FocusNode();
  final TextEditingController _searchController = TextEditingController();
  Timer? _timerCarregamento;
  bool _abrindoDestino = false;

  @override
  void initState() {
    super.initState();
    _viewModel = BuscaGlobalViewModel(
      datasetRepo: widget.datasetRepo,
      downloadedPicos: widget.downloadedPicos,
      expandirInicialmente: widget.autoFocus,
    );
    if (widget.autoFocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _searchFocusNode.requestFocus();
        }
      });
    }
  }

  @override
  void didUpdateWidget(GlobalSearch oldWidget) {
    super.didUpdateWidget(oldWidget);
    _viewModel.atualizarFontes(
      datasetRepo: widget.datasetRepo,
      downloadedPicos: widget.downloadedPicos,
    );
  }

  @override
  void dispose() {
    _timerCarregamento?.cancel();
    _searchFocusNode.dispose();
    _searchController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  String _rotuloCategoriaFiltro(BuildContext context, String chaveFiltro) {
    switch (chaveFiltro) {
      case 'Todos':
        return context.textos.home.buscaTodos;
      case 'Picos':
        return context.textos.home.buscaPicos;
      case 'Setores':
        return context.textos.home.buscaSetores;
      case 'Esportivas':
        return context.textos.modalidades.esportivas;
      case 'Móveis':
        return context.textos.modalidades.moveis;
      case 'Boulders':
        return context.textos.modalidades.boulders;
      case 'Highlines':
        return context.textos.modalidades.highlines;
      default:
        return chaveFiltro;
    }
  }

  IconData _resolverIcone(TipoIconeBuscaGlobal tipo) {
    switch (tipo) {
      case TipoIconeBuscaGlobal.picoOffline:
      case TipoIconeBuscaGlobal.boulder:
        return Icons.landscape;
      case TipoIconeBuscaGlobal.picoCatalogo:
        return Icons.travel_explore;
      case TipoIconeBuscaGlobal.setorOuGrupo:
        return Icons.terrain;
      case TipoIconeBuscaGlobal.escaladaPadrao:
        return Icons.trending_up;
      case TipoIconeBuscaGlobal.highline:
        return Icons.straighten;
    }
  }

  void _fecharModalSePossivel() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  void _navegarParaDestino(NavNode destino) {
    _fecharModalSePossivel();
    final controlador =
        widget.treeController ?? TreeNavigationWrapper.currentTreeController;
    controlador?.navigateTo(destino);
  }

  void _alternarExpansao() {
    if (Navigator.of(context).canPop() && _viewModel.expandido) {
      Navigator.of(context).pop();
      return;
    }
    _viewModel.alternarExpansao();
    if (_viewModel.expandido) {
      _searchFocusNode.requestFocus();
    } else {
      _searchFocusNode.unfocus();
      _searchController.clear();
    }
  }

  void _acionarItemDominio(ItemResultadoBuscaDominio item) {
    _viewModel.registrarToqueResultado(item.titulo);
    final uid = item.uidDestino;
    final idSlug = item.idSlug;
    if (uid != null && idSlug != null) {
      unawaited(
        _abrirDestinoPorUid(
          uid: uid,
          idSlug: idSlug,
          titulo: item.titulo,
          isDownloaded: item.estaBaixado,
          ehEscalada: item.ehEscalada,
        ),
      );
      return;
    }

    final contextoEstavel =
        TreeNavigationWrapper.navKey.currentContext ??
        Navigator.of(context, rootNavigator: true).context;
    _fecharModalSePossivel();
    _viewModel.supervisionarAberturaPico(
      handlePicoSelection(
        contextoEstavel,
        _viewModel.fonteDatasetRepo,
        item.itemOriginal,
        source: 'busca_global',
      ),
    );
  }

  Future<void> _abrirDestinoPorUid({
    required String uid,
    required String idSlug,
    required String titulo,
    required bool isDownloaded,
    required bool ehEscalada,
  }) async {
    if (_abrindoDestino) return;
    _abrindoDestino = true;

    final navegadorRaiz = Navigator.of(context, rootNavigator: true);
    final coresDialogo = context.colors;
    RawDialogRoute<void>? rotaCarregamento;
    _timerCarregamento?.cancel();
    _timerCarregamento = Timer(const Duration(milliseconds: 150), () {
      if (!mounted || !navegadorRaiz.mounted) return;
      _searchFocusNode.unfocus();
      rotaCarregamento = RawDialogRoute<void>(
        barrierDismissible: false,
        barrierColor: Colors.black54,
        pageBuilder: (dialogContext, _, _) => PopScope(
          canPop: false,
          child: Center(
            child: Card(
              color: coresDialogo.caveShadow,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: coresDialogo.graniteEdge),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 20,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(color: Color(0xFFC04F34)),
                    const SizedBox(height: 16),
                    Text(
                      dialogContext.textos.comum.abrindo(titulo: titulo),
                      style: TextStyle(
                        color: coresDialogo.chalkWhite,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      unawaited(navegadorRaiz.push<void>(rotaCarregamento!));
    });

    final ResultadoBuscaDestinoUid diagnostico;
    try {
      diagnostico = await _viewModel.localizarDestinoPorUid(
        uid: uid,
        idSlug: idSlug,
        titulo: titulo,
        estaBaixado: isDownloaded,
        ehEscalada: ehEscalada,
      );
    } finally {
      _timerCarregamento?.cancel();
      _timerCarregamento = null;
      if (rotaCarregamento != null &&
          rotaCarregamento!.isActive &&
          navegadorRaiz.mounted) {
        navegadorRaiz.removeRoute(rotaCarregamento!);
      }
      _abrindoDestino = false;
    }

    if (!mounted) return;

    final resultado = diagnostico.destino;
    if (resultado != null) {
      _navegarParaDestino(resultado.noNavegacao);
      return;
    }

    final itemSemConexao = diagnostico.itemSemConexao;
    if (itemSemConexao != null) {
      _searchFocusNode.unfocus();
      _viewModel.registrarBloqueioSemConexao(uid, itemSemConexao);
      DestinoUidLocalizado? destinoRecuperado;
      final abriuNaTentativa = await ModalCroquiSemConexao.mostrar(
        context: context,
        item: itemSemConexao,
        aoTentarNovamente: () async {
          destinoRecuperado = await _viewModel.tentarLocalizarNovamente(uid);
          return destinoRecuperado != null;
        },
      );
      if (abriuNaTentativa == true && destinoRecuperado != null && mounted) {
        _navegarParaDestino(destinoRecuperado!.noNavegacao);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final caveShadowColor = context.colors.caveShadow;
    final searchTextColor = context.colors.chalkWhite;

    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        final expandido = _viewModel.expandido;
        final consulta = _viewModel.consulta;
        final filtroSelecionado = _viewModel.filtroSelecionado;
        final resultados = _viewModel.resultadosFiltrados;

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                height: 50,
                decoration: BoxDecoration(
                  color: caveShadowColor,
                  border: Border.all(color: context.colors.graniteEdge),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    IconButton(
                      icon: Icon(
                        expandido ? Icons.arrow_back : Icons.search,
                        color: searchTextColor,
                      ),
                      onPressed: _alternarExpansao,
                    ),
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        focusNode: _searchFocusNode,
                        onTapOutside: (_) =>
                            FocusManager.instance.primaryFocus?.unfocus(),
                        onChanged: _viewModel.atualizarConsulta,
                        style: TextStyle(color: searchTextColor),
                        cursorColor: const Color(0xFFC04F34),
                        decoration: InputDecoration(
                          hintText: context.textos.home.buscaHint,
                          hintStyle: TextStyle(
                            color: searchTextColor.withValues(alpha: 0.6),
                          ),
                          border: InputBorder.none,
                        ),
                        readOnly: false,
                        onTap: () {
                          if (!expandido) _alternarExpansao();
                        },
                      ),
                    ),
                    if (consulta.isNotEmpty)
                      IconButton(
                        icon: Icon(Icons.clear, color: searchTextColor),
                        onPressed: () {
                          _searchController.clear();
                          _viewModel.limparConsulta();
                        },
                      ),
                  ],
                ),
              ),
              if (expandido) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    PopupMenuButton<String>(
                      onSelected: _viewModel.atualizarFiltro,
                      color: caveShadowColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: context.colors.graniteEdge),
                      ),
                      itemBuilder: (BuildContext context) {
                        return BuscaGlobalViewModel.filtrosDisponiveis.map((
                          String filter,
                        ) {
                          final isSelected = filtroSelecionado == filter;
                          return PopupMenuItem<String>(
                            value: filter,
                            child: Text(
                              _rotuloCategoriaFiltro(context, filter),
                              style: TextStyle(
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                color: isSelected
                                    ? const Color(0xFFC04F34)
                                    : context.colors.chalkWhite,
                              ),
                            ),
                          );
                        }).toList();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: caveShadowColor,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: context.colors.graniteEdge),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.filter_list,
                              size: 16,
                              color: context.colors.ashGrey,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              context.textos.home.buscaFiltroPrefixo(
                                filtro: _rotuloCategoriaFiltro(
                                  context,
                                  filtroSelecionado,
                                ),
                              ),
                              style: TextStyle(
                                color: context.colors.ashGrey,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        context.textos.home.buscaDica,
                        style: TextStyle(
                          color: context.colors.ashGrey,
                          fontSize: 11,
                          fontStyle: FontStyle.italic,
                        ),
                        textAlign: TextAlign.end,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_viewModel.carregando)
                  const Expanded(
                    child: Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFFC04F34),
                      ),
                    ),
                  )
                else if (consulta.isNotEmpty && resultados.isEmpty)
                  Expanded(
                    child: Center(
                      child: Text(
                        context.textos.home.buscaNenhumResultado,
                        style: TextStyle(color: context.colors.ashGrey),
                      ),
                    ),
                  )
                else if (consulta.isNotEmpty && resultados.isNotEmpty)
                  Expanded(
                    child: Material(
                      color: caveShadowColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(color: context.colors.graniteEdge),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: ListView.separated(
                        itemCount: resultados.length,
                        separatorBuilder: (context, index) => Divider(
                          color: context.colors.graniteEdge.withValues(
                            alpha: 0.5,
                          ),
                          height: 1,
                        ),
                        itemBuilder: (context, index) {
                          final item = resultados[index];
                          return ListTile(
                            leading: Icon(
                              _resolverIcone(item.tipoIcone),
                              color: item.estaBaixado
                                  ? context.colors.dryMoss
                                  : const Color(0xFFC04F34),
                            ),
                            title: Text(
                              item.titulo,
                              style: TextStyle(
                                color: context.colors.chalkWhite,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Text(
                              item.subtitulo,
                              style: TextStyle(
                                color: context.colors.ashGrey,
                                fontSize: 12,
                              ),
                            ),
                            trailing: item.estaBaixado
                                ? Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: context.colors.dryMoss.withValues(
                                        alpha: 0.15,
                                      ),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.check_circle_outline,
                                          size: 14,
                                          color: context.colors.dryMoss,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          context.textos.comum.offline,
                                          style: TextStyle(
                                            color: context.colors.dryMoss,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  )
                                : Icon(
                                    Icons.cloud_outlined,
                                    size: 16,
                                    color: context.colors.ashGrey,
                                  ),
                            onTap: () => _acionarItemDominio(item),
                          );
                        },
                      ),
                    ),
                  ),
                const SizedBox(height: 10),
              ],
            ],
          ),
        );
      },
    );
  }
}
