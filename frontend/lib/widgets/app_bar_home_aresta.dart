// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../idioma/controlador_idioma_app.dart';
import '../theme/cores_app.dart';
import '../view/function_library/biblioteca_funcoes_comuns.dart';
import '../view/view_models/home_view_model.dart';
import 'micro_badge_beta.dart';
import 'modal_beta_aberto.dart';

/// Barra de aplicativo superior dedicada da página inicial do Aresta Climb (Dumb UI).
///
/// Apresenta o logotipo vetorizado, a marca com selo interativo [MicroBadgeBeta]
/// e os botões de ação para sincronização manual e feedback (o acesso ao Perfil vive
/// na 5ª aba da barra de navegação inferior principal).
class ArestaHomeAppBar extends StatelessWidget implements PreferredSizeWidget {
  /// ViewModel da tela inicial para sincronização manual.
  final HomeViewModel? viewModel;

  /// Callback executado ao pressionar o botão de sincronização.
  final VoidCallback? onSync;

  const ArestaHomeAppBar({
    super.key,
    this.viewModel,
    this.onSync,
  });

  @override
  Size get preferredSize => const Size.fromHeight(60.0);

  void _executarSincronizacao(BuildContext context) {
    if (onSync != null) {
      onSync!();
    } else if (viewModel != null) {
      executarSincronizacaoManualNaView(context, viewModel!.sincronizarManual);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: context.colors.deepBasalt,
      padding: const EdgeInsetsDirectional.fromSTEB(24, 16, 24, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SvgPicture.asset(
                    'assets/logo_app_trace.svg',
                    height: 22,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(width: 7),
                  InkWell(
                    onTap: () => exibirModalBetaAberto(context),
                    borderRadius: BorderRadius.circular(6),
                    child: Stack(
                      alignment: AlignmentDirectional.centerStart,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 7, bottom: 5),
                          child: Text(
                            'ARESTA CLIMB',
                            style: TextStyle(
                              fontFamily: 'Montserrat',
                              fontWeight: FontWeight.w700,
                              fontSize: 15.5,
                              color: context.colors.chalkWhite,
                            ),
                          ),
                        ),
                        const Positioned(
                          right: 0,
                          bottom: 0,
                          child: MicroBadgeBeta(),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: Icon(Icons.sync, color: context.colors.ashGrey),
                tooltip: context.textos.home.sincronizarTooltip,
                onPressed: () => _executarSincronizacao(context),
              ),
              buildFeedbackButton(context, color: context.colors.ashGrey),
            ],
          ),
        ],
      ),
    );
  }
}

/// Sinônimo em português para [ArestaHomeAppBar].
typedef AppBarHomeAresta = ArestaHomeAppBar;
