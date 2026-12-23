// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../../aresta_api/proto/generated/croqui.pb.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../navigation/funcoes_navegacao.dart';
import '../../theme/cores_app.dart';
import '../../view/function_library/biblioteca_funcoes_comuns.dart';
import '../../view/function_library/markdown_offline.dart';
import '../../view/view_models/subpaginas_pico_view_model.dart';
import '../../widgets/pico_menu_card.dart';

/// Subpágina declarativa (Dumb UI) que apresenta o conteúdo base opcional de Explorar,
/// atalho para o Google Maps e as subpáginas de `Croqui.paginas.explorar.subpaginas`
/// delegando projeções ao [SubpaginasPicoViewModel].
class ExplorarLocalPage extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final vm = viewModel ??
        SubpaginasPicoViewModel(
          pico: pico,
          cragId: cragId,
          croqui: croqui,
          aoAbrirLinkExterno: aoAbrirLinkExterno,
        );

    return ValueListenableBuilder<IdiomaApp>(
      valueListenable: ControladorIdiomaApp.instancia.notificadorIdioma,
      builder: (context, _, _) {
        final tituloSobre = context.textos.pico.subSobreLocal;
        final subSobre = context.textos.pico.subSobreLocalSubtitulo;

        return Scaffold(
          backgroundColor: context.colors.deepBasalt,
          appBar: buildCommonAppBar(
            context,
            context.textos.pico.subExplorarTitulo,
            subtitle: pico.nome,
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
                if (vm.exibirConteudoBaseExplorar) ...[
                  OfflineMarkdown(
                    data: vm.conteudoBaseExplorar,
                    cragId: cragId,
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
                    title: pagina.titulo,
                    subtitle: pagina.subtitulo,
                    icon: Icons.explore_outlined,
                    iconColor: context.colors.beastHide,
                    backgroundColor: context.colors.caveShadow,
                    titleColor: context.colors.chalkWhite,
                    subtitleColor: context.colors.fishBone,
                    onTap: () => AppNav.toTextoModal(
                      context,
                      titulo: pagina.titulo,
                      conteudo: pagina.conteudo.conteudo,
                      cragId: cragId,
                      icone: Icons.explore_outlined,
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
                      conteudo: pico.descricao,
                      cragId: cragId,
                      icone: Icons.menu_book,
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
