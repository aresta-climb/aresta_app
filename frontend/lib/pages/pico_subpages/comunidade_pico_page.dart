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
import '../../widgets/pico_menu_card.dart';

/// Subpágina que exibe as páginas de `Croqui.paginas.comunidade` na ordem declarada no Protobuf
/// e o card estruturado de associação local do pico quando configurado.
class ComunidadePicoPage extends StatelessWidget {
  /// Dados gerais do pico.
  final Pico pico;

  /// Identificador do croqui/crag.
  final String cragId;

  /// Objeto completo do croqui com `Croqui.paginas`.
  final Croqui croqui;

  /// Callback opcional para abertura de link externo, facilitando testes e injeção de dependência.
  final Future<void> Function(String url, String nomeServico)? aoAbrirLinkExterno;

  const ComunidadePicoPage({
    super.key,
    required this.pico,
    required this.cragId,
    required this.croqui,
    this.aoAbrirLinkExterno,
  });

  void _abrirPaginaTexto(BuildContext context, PaginaTexto pagina) {
    final treeNav = TreeNavigationWrapper.maybeOf(context)?.treeController;
    if (treeNav != null) {
      treeNav.navigateTo(
        TextNode(
          title: pagina.titulo,
          content: pagina.conteudo.conteudo,
          cragId: cragId,
          icon: Icons.people_outline,
          parent: treeNav.currentNode,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final paginasComunidade = obterPaginasComunidade(croqui);
    final exibirAssociacao = temAssociacaoLocal(pico);

    return ValueListenableBuilder<IdiomaApp>(
      valueListenable: ControladorIdiomaApp.instancia.notificadorIdioma,
      builder: (context, _, _) {
        return Scaffold(
          backgroundColor: context.colors.deepBasalt,
          appBar: buildCommonAppBar(
            context,
            context.tr(ChaveTexto.picoSubComunidadeTitulo),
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
                for (final pagina in paginasComunidade)
                  PicoMenuCard(
                    title: pagina.titulo,
                    subtitle: pagina.subtitulo,
                    icon: Icons.people_outline,
                    iconColor: context.colors.rustIron,
                    backgroundColor: context.colors.caveShadow,
                    titleColor: context.colors.chalkWhite,
                    subtitleColor: context.colors.fishBone,
                    onTap: () => _abrirPaginaTexto(context, pagina),
                  ),
                if (exibirAssociacao)
                  PicoMenuCard(
                    title: context.tr(ChaveTexto.picoSubAssociacaoLocal),
                    subtitle: pico.nomeAssociacao,
                    icon: Icons.groups,
                    iconColor: context.colors.clayEarth,
                    backgroundColor: context.colors.caveShadow,
                    titleColor: context.colors.chalkWhite,
                    subtitleColor: context.colors.fishBone,
                    onTap: () async {
                      final url = pico.urlFiliacaoAssociacao.trim();
                      if (aoAbrirLinkExterno != null) {
                        await aoAbrirLinkExterno!(url, pico.nomeAssociacao);
                      } else {
                        await abrirLinkExterno(url, pico.nomeAssociacao);
                      }
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
