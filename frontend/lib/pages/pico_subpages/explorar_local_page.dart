// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../../aresta_api/proto/generated/croqui.pb.dart';
import '../../idioma/tradutor_app.dart';
import '../../main.dart';
import '../../navigation/arvore_navegacao.dart';
import '../../theme/cores_app.dart';
import '../../utils/paginas_croqui.dart';
import '../../view/function_library/biblioteca_funcoes_comuns.dart';
import '../../view/function_library/comunidade_functions.dart';
import '../../view/function_library/markdown_offline.dart';
import '../../widgets/pico_menu_card.dart';

/// Subpágina dedicada a apresentar a capa opcional, atalho para o Google Maps
/// e as páginas informativas de `Croqui.paginas.explorar` na ordem declarada no Protobuf.
class ExplorarLocalPage extends StatelessWidget {
  /// Dados gerais do pico.
  final Pico pico;

  /// Identificador do croqui/crag.
  final String cragId;

  /// Objeto completo do croqui com `Croqui.paginas`.
  final Croqui croqui;

  /// Callback opcional para abertura de link externo, facilitando testes e injeção de dependência.
  final Future<void> Function(String url, String nomeServico)? aoAbrirLinkExterno;

  const ExplorarLocalPage({
    super.key,
    required this.pico,
    required this.cragId,
    required this.croqui,
    this.aoAbrirLinkExterno,
  });

  void _abrirTextoUnico(
    BuildContext context,
    String title,
    String content, {
    IconData? icon,
  }) {
    final treeNav = TreeNavigationWrapper.maybeOf(context)?.treeController;
    if (treeNav != null) {
      treeNav.navigateTo(
        TextNode(
          title: title,
          content: content,
          cragId: cragId,
          icon: icon,
          parent: treeNav.currentNode,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final urlMaps = resolverUrlGoogleMapsPico(pico);
    final paginasExplorar = obterPaginasExplorar(croqui);
    final exibirCapa = temCapaCroqui(croqui);

    return ValueListenableBuilder<IdiomaApp>(
      valueListenable: ControladorIdiomaApp.instancia.notificadorIdioma,
      builder: (context, _, _) {
        final tituloSobre = context.tr(ChaveTexto.picoSubSobreLocal);
        final subSobre = context.tr(ChaveTexto.picoSubSobreLocalSubtitulo);

        return Scaffold(
          backgroundColor: context.colors.deepBasalt,
          appBar: buildCommonAppBar(
            context,
            context.tr(ChaveTexto.picoSubExplorarTitulo),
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
                if (exibirCapa) ...[
                  OfflineMarkdown(
                    data: croqui.paginas.capa.conteudo,
                    cragId: cragId,
                  ),
                  const SizedBox(height: 24),
                ],
                if (urlMaps != null)
                  PicoMenuCard(
                    title: context.tr(ChaveTexto.picoSubAbrirMaps),
                    subtitle: context.tr(ChaveTexto.picoSubAbrirMapsSubtitulo),
                    icon: Icons.map_outlined,
                    iconColor: context.colors.rustIron,
                    backgroundColor: context.colors.caveShadow,
                    titleColor: context.colors.chalkWhite,
                    subtitleColor: context.colors.fishBone,
                    onTap: () async {
                      if (aoAbrirLinkExterno != null) {
                        await aoAbrirLinkExterno!(urlMaps, 'Google Maps');
                      } else {
                        await abrirLinkExterno(urlMaps, 'Google Maps');
                      }
                    },
                  ),
                for (final pagina in paginasExplorar)
                  PicoMenuCard(
                    title: pagina.titulo,
                    subtitle: pagina.subtitulo,
                    icon: Icons.explore_outlined,
                    iconColor: context.colors.beastHide,
                    backgroundColor: context.colors.caveShadow,
                    titleColor: context.colors.chalkWhite,
                    subtitleColor: context.colors.fishBone,
                    onTap: () => _abrirTextoUnico(
                      context,
                      pagina.titulo,
                      pagina.conteudo.conteudo,
                      icon: Icons.explore_outlined,
                    ),
                  ),
                if (pico.descricao.trim().isNotEmpty)
                  PicoMenuCard(
                    title: tituloSobre,
                    subtitle: subSobre,
                    icon: Icons.menu_book,
                    iconColor: context.colors.dryMoss,
                    backgroundColor: context.colors.caveShadow,
                    titleColor: context.colors.chalkWhite,
                    subtitleColor: context.colors.fishBone,
                    onTap: () => _abrirTextoUnico(
                      context,
                      tituloSobre,
                      pico.descricao,
                      icon: Icons.menu_book,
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
