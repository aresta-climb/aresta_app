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

/// Subpágina declarativa (Dumb UI) que exibe o conteúdo base opcional de
/// `Croqui.paginas.regras.conteudo` inline no topo seguido pelas subpáginas de
/// `Croqui.paginas.regras.subpaginas` na ordem do Protobuf via [SubpaginasPicoViewModel] e [AppNav].
class RegrasPicoPage extends StatelessWidget {
  /// Dados gerais do pico.
  final Pico pico;

  /// Identificador do croqui/crag.
  final String cragId;

  /// Objeto completo do croqui com `Croqui.paginas`.
  final Croqui croqui;

  /// ViewModel opcional injetado externamente.
  final SubpaginasPicoViewModel? viewModel;

  const RegrasPicoPage({
    super.key,
    required this.pico,
    required this.cragId,
    required this.croqui,
    this.viewModel,
  });

  @override
  Widget build(BuildContext context) {
    final vm = viewModel ??
        SubpaginasPicoViewModel(
          pico: pico,
          cragId: cragId,
          croqui: croqui,
        );

    return ValueListenableBuilder<IdiomaApp>(
      valueListenable: ControladorIdiomaApp.instancia.notificadorIdioma,
      builder: (context, _, _) {
        return Scaffold(
          backgroundColor: context.colors.deepBasalt,
          appBar: buildCommonAppBar(
            context,
            context.textos.pico.regrasTitulo,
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
                if (vm.exibirConteudoBaseRegras) ...[
                  OfflineMarkdown(
                    data: vm.conteudoBaseRegras,
                    cragId: cragId,
                  ),
                  const SizedBox(height: 24),
                ],
                for (final pagina in vm.paginasRegras)
                  PicoMenuCard(
                    title: pagina.titulo,
                    subtitle: pagina.subtitulo,
                    icon: Icons.warning_amber_rounded,
                    iconColor: context.colors.dryMoss,
                    backgroundColor: context.colors.caveShadow,
                    titleColor: context.colors.chalkWhite,
                    subtitleColor: context.colors.fishBone,
                    onTap: () => AppNav.toTextoModal(
                      context,
                      titulo: pagina.titulo,
                      conteudo: pagina.conteudo.conteudo,
                      cragId: cragId,
                      icone: Icons.warning_amber_rounded,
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
