// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../../aresta_api/proto/generated/croqui.pb.dart';
import '../../data/modelos/traducao_croqui.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../navigation/funcoes_navegacao.dart';
import '../../theme/cores_app.dart';
import '../../view/function_library/biblioteca_funcoes_comuns.dart';
import '../../view/function_library/markdown_offline.dart';
import '../../view/view_models/subpaginas_pico_view_model.dart';
import '../../widgets/pico_menu_card.dart';
import '../../widgets/traducao/selo_transparencia_traducao.dart';

/// Subpágina declarativa (Dumb UI) que apresenta o conteúdo base opcional de Explorar,
/// atalho para o Google Maps e as subpáginas de `Croqui.paginas.explorar.subpaginas`
/// gerenciando o ciclo de vida de [SubpaginasPicoViewModel] fora de `build()`.
class ExplorarLocalPage extends StatefulWidget {
  /// Dados gerais do pico.
  final Pico pico;

  /// Identificador do croqui/crag.
  final String cragId;

  /// Objeto completo do croqui com `Croqui.paginas`.
  final Croqui croqui;

  /// Callback opcional para abertura de link externo em testes.
  final AbridorLinkExternoSubpagina? aoAbrirLinkExterno;

  /// ViewModel opcional injetado externamente.
  final SubpaginasPicoViewModel? viewModel;

  const ExplorarLocalPage({
    super.key,
    required this.pico,
    required this.cragId,
    required this.croqui,
    this.aoAbrirLinkExterno,
    this.viewModel,
  });

  @override
  State<ExplorarLocalPage> createState() => _ExplorarLocalPageState();
}

class _ExplorarLocalPageState extends State<ExplorarLocalPage> {
  late SubpaginasPicoViewModel _viewModel;
  bool _gerenciaViewModel = false;

  @override
  void initState() {
    super.initState();
    _vincularViewModel();
  }

  @override
  void didUpdateWidget(covariant ExplorarLocalPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final mudouDependenciasProprias = _gerenciaViewModel &&
        (widget.cragId != oldWidget.cragId ||
            widget.pico != oldWidget.pico ||
            widget.croqui != oldWidget.croqui ||
            widget.aoAbrirLinkExterno != oldWidget.aoAbrirLinkExterno);
    if (widget.viewModel != oldWidget.viewModel || mudouDependenciasProprias) {
      if (_gerenciaViewModel) {
        _viewModel.dispose();
      }
      _vincularViewModel();
    }
  }

  void _vincularViewModel() {
    if (widget.viewModel != null) {
      _viewModel = widget.viewModel!;
      _gerenciaViewModel = false;
    } else {
      _viewModel = SubpaginasPicoViewModel(
        pico: widget.pico,
        cragId: widget.cragId,
        croqui: widget.croqui,
        aoAbrirLinkExterno: widget.aoAbrirLinkExterno,
      );
      _gerenciaViewModel = true;
    }
    _viewModel.garantirTraducaoCarregada();
  }

  @override
  void dispose() {
    if (_gerenciaViewModel) {
      _viewModel.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = _viewModel;

    return ListenableBuilder(
      listenable: Listenable.merge([
        ControladorIdiomaApp.instancia.notificadorIdioma,
        if (vm.notificadorTraducao != null) vm.notificadorTraducao!,
      ]),
      builder: (context, _) {
        final tituloSobre = context.textos.pico.subSobreLocal;
        final subSobre = context.textos.pico.subSobreLocalSubtitulo;
        final statusSelo = vm.statusTraducaoExplorar;

        return Scaffold(
          backgroundColor: context.colors.deepBasalt,
          appBar: buildCommonAppBar(
            context,
            context.textos.pico.subExplorarTitulo,
            subtitle: widget.pico.nome,
            backgroundColor: context.colors.deepBasalt,
            foregroundColor: context.colors.chalkWhite,
          ),
          body: SingleChildScrollView(
            padding: EdgeInsetsDirectional.fromSTEB(
              20,
              20,
              20,
              20 + MediaQuery.of(context).padding.bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (statusSelo != StatusTransparenciaTraducao.nenhum) ...[
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: SeloTransparenciaTraducao(
                      status: statusSelo,
                      siglaIdiomaOriginal: vm.siglaIdiomaOriginal,
                      aoAlternarOriginal: vm.alternarExibirOriginal,
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                if (vm.exibirConteudoBaseExplorar) ...[
                  OfflineMarkdown(
                    data: vm.conteudoBaseExplorar,
                    cragId: widget.cragId,
                  ),
                  const SizedBox(height: 24),
                ],
                if (vm.urlGoogleMaps != null)
                  PicoMenuCard(
                    title: context.textos.pico.subAbrirMaps,
                    subtitle: context.textos.pico.subAbrirMapsSubtitulo,
                    icon: Icons.map_outlined,
                    iconColor: context.colors.rustIron,
                    backgroundColor: context.colors.caveShadow,
                    titleColor: context.colors.chalkWhite,
                    subtitleColor: context.colors.fishBone,
                    onTap: vm.abrirGoogleMaps,
                  ),
                for (final pagina in vm.paginasExplorar)
                  PicoMenuCard(
                    title: vm.traduzirTituloPagina(pagina),
                    subtitle: vm.traduzirSubtituloPagina(pagina),
                    icon: Icons.explore_outlined,
                    iconColor: context.colors.beastHide,
                    backgroundColor: context.colors.caveShadow,
                    titleColor: context.colors.chalkWhite,
                    subtitleColor: context.colors.fishBone,
                    onTap: () => AppNav.toTextoModal(
                      context,
                      titulo: pagina.titulo,
                      conteudo: pagina.conteudo.conteudo,
                      cragId: widget.cragId,
                      icone: Icons.explore_outlined,
                      croqui: widget.croqui,
                      entidadeUid: pagina.uid,
                      campoTitulo: CamposTraducaoCroqui.titulo,
                      campoConteudo: CamposTraducaoCroqui.conteudo,
                    ),
                  ),
                if (vm.temDescricaoLocal)
                  PicoMenuCard(
                    title: tituloSobre,
                    subtitle: subSobre,
                    icon: Icons.menu_book,
                    iconColor: context.colors.dryMoss,
                    backgroundColor: context.colors.caveShadow,
                    titleColor: context.colors.chalkWhite,
                    subtitleColor: context.colors.fishBone,
                    onTap: () => AppNav.toTextoModal(
                      context,
                      titulo: tituloSobre,
                      conteudo: widget.pico.descricao,
                      cragId: widget.cragId,
                      icone: Icons.menu_book,
                      croqui: widget.croqui,
                      entidadeUid: widget.croqui.uid,
                      campoConteudo: CamposTraducaoCroqui.resumo,
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
