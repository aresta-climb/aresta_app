// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../../aresta_api/proto/generated/croqui.pb.dart';
import '../../idioma/tradutor_app.dart';
import '../../main.dart';
import '../../navigation/arvore_navegacao.dart';
import '../../theme/cores_app.dart';
import '../../view/function_library/biblioteca_funcoes_comuns.dart';
import '../../widgets/pico_menu_card.dart';

/// Subpágina que lista as páginas de regras e recomendações do pico na ordem declarada no Protobuf.
///
/// Utilizada quando `Croqui.paginas.regras` possui duas ou mais páginas; quando há apenas uma
/// página, o Hub do Pico abre diretamente o modal [TextNode] sem passar por este submenu.
class RegrasPicoPage extends StatelessWidget {
  /// Dados gerais do pico.
  final Pico pico;

  /// Identificador do croqui/crag.
  final String cragId;

  /// Páginas de regras provenientes de `Croqui.paginas.regras`.
  final List<PaginaTexto> paginas;

  const RegrasPicoPage({
    super.key,
    required this.pico,
    required this.cragId,
    required this.paginas,
  });

  void _abrirPaginaTexto(BuildContext context, PaginaTexto pagina) {
    final treeNav = TreeNavigationWrapper.maybeOf(context)?.treeController;
    if (treeNav != null) {
      treeNav.navigateTo(
        TextNode(
          title: pagina.titulo,
          content: pagina.conteudo.conteudo,
          cragId: cragId,
          icon: Icons.warning_amber_rounded,
          parent: treeNav.currentNode,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<IdiomaApp>(
      valueListenable: ControladorIdiomaApp.instancia.notificadorIdioma,
      builder: (context, _, _) {
        return Scaffold(
          backgroundColor: context.colors.deepBasalt,
          appBar: buildCommonAppBar(
            context,
            context.tr(ChaveTexto.picoRegrasTitulo),
            subtitle: pico.nome,
            backgroundColor: context.colors.deepBasalt,
            foregroundColor: context.colors.chalkWhite,
          ),
          body: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              20 + MediaQuery.of(context).padding.bottom,
            ),
            child: Column(
              children: [
                for (final pagina in paginas)
                  PicoMenuCard(
                    title: pagina.titulo,
                    subtitle: pagina.subtitulo,
                    icon: Icons.warning_amber_rounded,
                    iconColor: context.colors.dryMoss,
                    backgroundColor: context.colors.caveShadow,
                    titleColor: context.colors.chalkWhite,
                    subtitleColor: context.colors.fishBone,
                    onTap: () => _abrirPaginaTexto(context, pagina),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
