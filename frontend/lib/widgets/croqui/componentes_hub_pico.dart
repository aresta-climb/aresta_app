// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../../i18n/generated/strings.g.dart';
import '../../navigation/funcoes_navegacao.dart';
import '../../theme/cores_app.dart';
import '../../utils/matematica_layout_segura.dart';
import '../../view/function_library/funcoes_explorar.dart';
import '../navegacao/botao_voltar_com_retorno_inicio.dart';
import '../pico_menu_card.dart';

/// Cabeçalho colapsável (`SliverAppBar`) sem bordas da `PicoDetailsPage`, com proporção adaptativa da foto de capa.
class CabecalhoSliverHubPico extends StatelessWidget {
  final double alturaExpandida;
  final double topPadding;
  final String nomePico;
  final String caminhoThumbnail;
  final String cragId;
  final String? checksumSha256;
  final ValueChanged<double> aoResolverProporcao;

  const CabecalhoSliverHubPico({
    super.key,
    required this.alturaExpandida,
    required this.topPadding,
    required this.nomePico,
    required this.caminhoThumbnail,
    required this.cragId,
    required this.checksumSha256,
    required this.aoResolverProporcao,
  });

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;
    return SliverAppBar(
      expandedHeight: alturaExpandida - topPadding,
      pinned: true,
      backgroundColor: cores.deepBasalt,
      iconTheme: IconThemeData(color: cores.chalkWhite),
      leading: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.black87,
            shape: BoxShape.circle,
          ),
          child: BotaoVoltarComRetornoInicio(
            corIcone: Colors.white,
            aoVoltar: () => AppNav.back(context),
          ),
        ),
      ),
      flexibleSpace: LayoutBuilder(
        builder: (context, constraints) {
          final top = constraints.biggest.height;
          final collapsedHeight = topPadding + kToolbarHeight;
          final range = alturaExpandida - collapsedHeight;
          final fator = clampSeguro(
            range > 0 ? (top - collapsedHeight) / range : 0.0,
            0.0,
            1.0,
            padraoNaoFinito: 0.0,
          );

          return Stack(
            fit: StackFit.expand,
            children: [
              FlexibleSpaceBar(
                background: Stack(
                  fit: StackFit.expand,
                  children: [
                    buildCragBackground(
                      caminhoThumbnail,
                      cragId: cragId,
                      checksumSha256: checksumSha256,
                      larguraAlvo: 1200,
                      aoResolverProporcao: aoResolverProporcao,
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.45),
                            Colors.transparent,
                            Colors.transparent,
                            cores.deepBasalt.withValues(alpha: 0.8),
                            cores.deepBasalt,
                          ],
                          stops: const [0.0, 0.22, 0.5, 0.8, 1.0],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 20 + (52 * (1 - fator)),
                right: 20 + (68 * (1 - fator)),
                bottom: 20,
                child: Text(
                  nomePico.toUpperCase(),
                  style: TextStyle(
                    color: cores.chalkWhite,
                    fontWeight: FontWeight.w900,
                    fontSize: 18 + (6 * fator),
                  ),
                  maxLines: fator > 0.5 ? 2 : 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Lista declarativa de cartões de navegação das seções do Hub do Pico (`Regras`, `Setores`, `Explorar`, `Comunidade`).
class ListaCartoesSecoesHubPico extends StatelessWidget {
  final bool temRegras;
  final bool temExplorarLocal;
  final bool temComunidade;
  final String textoUltimaAtualizacao;
  final VoidCallback aoAbrirRegras;
  final VoidCallback aoAbrirSetores;
  final VoidCallback aoAbrirExplorarLocal;
  final VoidCallback aoAbrirComunidade;

  const ListaCartoesSecoesHubPico({
    super.key,
    required this.temRegras,
    required this.temExplorarLocal,
    required this.temComunidade,
    required this.textoUltimaAtualizacao,
    required this.aoAbrirRegras,
    required this.aoAbrirSetores,
    required this.aoAbrirExplorarLocal,
    required this.aoAbrirComunidade,
  });

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (temRegras)
          PicoMenuCard(
            title: t.pico.cardRegrasTitulo,
            subtitle: t.pico.cardRegrasSubtitulo,
            icon: Icons.warning_amber_rounded,
            iconColor: cores.dryMoss,
            backgroundColor: cores.caveShadow,
            titleColor: cores.chalkWhite,
            subtitleColor: cores.fishBone,
            onTap: aoAbrirRegras,
          ),
        PicoMenuCard(
          title: t.pico.cardSetoresTitulo,
          subtitle: t.pico.cardSetoresSubtitulo,
          icon: Icons.landscape,
          iconColor: cores.rustIron,
          backgroundColor: cores.caveShadow,
          titleColor: cores.chalkWhite,
          subtitleColor: cores.fishBone,
          destaque: true,
          onTap: aoAbrirSetores,
        ),
        if (temExplorarLocal)
          PicoMenuCard(
            title: t.pico.cardExplorarTitulo,
            subtitle: t.pico.cardExplorarSubtitulo,
            icon: Icons.explore,
            iconColor: cores.beastHide,
            backgroundColor: cores.caveShadow,
            titleColor: cores.chalkWhite,
            subtitleColor: cores.fishBone,
            onTap: aoAbrirExplorarLocal,
          ),
        if (temComunidade)
          PicoMenuCard(
            title: t.pico.cardComunidadeTitulo,
            subtitle: t.pico.cardComunidadeSubtitulo,
            icon: Icons.people_outline,
            iconColor: cores.rustIron,
            backgroundColor: cores.caveShadow,
            titleColor: cores.chalkWhite,
            subtitleColor: cores.fishBone,
            onTap: aoAbrirComunidade,
          ),
        const SizedBox(height: 24),
        Center(
          child: Text(
            textoUltimaAtualizacao,
            style: TextStyle(
              color: cores.ashGrey,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(height: 100),
      ],
    );
  }
}
