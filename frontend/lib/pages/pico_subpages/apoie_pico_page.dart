// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../../aresta_api/proto/generated/croqui.pb.dart';
import '../../idioma/tradutor_app.dart';
import '../../theme/cores_app.dart';
import '../../view/function_library/biblioteca_funcoes_comuns.dart';
import '../../view/view_models/subpaginas_pico_view_model.dart';
import '../../widgets/pico_menu_card.dart';

/// Subpágina declarativa (Dumb UI) dedicada às ações de apoio, doação via PIX e contato
/// de manutenção do pico, delegando área de transferência, telemetria e URIs ao [SubpaginasPicoViewModel].
class ApoiePicoPage extends StatelessWidget {
  final Pico pico;
  final String cragId;
  final SubpaginasPicoViewModel? viewModel;

  const ApoiePicoPage({
    super.key,
    required this.pico,
    required this.cragId,
    this.viewModel,
  });

  @override
  Widget build(BuildContext context) {
    final vm = viewModel ??
        SubpaginasPicoViewModel(
          pico: pico,
          cragId: cragId,
        );

    return ValueListenableBuilder<IdiomaApp>(
      valueListenable: ControladorIdiomaApp.instancia.notificadorIdioma,
      builder: (context, _, _) {
        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: buildCommonAppBar(
            context,
            context.tr(ChaveTexto.picoSubApoieTitulo),
            subtitle: pico.nome,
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
                if (vm.temChavePix)
                  PicoMenuCard(
                    title: context.tr(ChaveTexto.picoSubDoacaoPix),
                    subtitle: context.tr(
                      ChaveTexto.picoSubDoacaoPixSubtitulo,
                      {'chave': pico.chavePixManutencao},
                    ),
                    icon: Icons.attach_money,
                    iconColor: Colors.green,
                    backgroundColor: context.colors.caveShadow,
                    titleColor: context.colors.chalkWhite,
                    subtitleColor:
                        context.colors.chalkWhite.withValues(alpha: 0.7),
                    onTap: () {
                      vm.copiarChavePix();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(tr(ChaveTexto.picoSubPixCopiadoToast)),
                          backgroundColor: context.colors.mossRock,
                        ),
                      );
                    },
                  ),
                if (vm.temPatrocinadores)
                  PicoMenuCard(
                    title: context.tr(ChaveTexto.picoSubPatrocinador),
                    subtitle: context.tr(
                      ChaveTexto.picoSubPatrocinadorSubtitulo,
                    ),
                    icon: Icons.star_border,
                    iconColor: context.colors.dryMoss,
                    backgroundColor: context.colors.caveShadow,
                    titleColor: context.colors.chalkWhite,
                    subtitleColor:
                        context.colors.chalkWhite.withValues(alpha: 0.7),
                    onTap: vm.abrirContatoPatrocinio,
                  ),
                PicoMenuCard(
                  title: context.tr(ChaveTexto.picoSubEnviarInfo),
                  subtitle: context.tr(ChaveTexto.picoSubEnviarInfoSubtitulo),
                  icon: Icons.camera_alt_outlined,
                  iconColor: context.colors.rustIron,
                  backgroundColor: context.colors.caveShadow,
                  titleColor: context.colors.chalkWhite,
                  subtitleColor:
                      context.colors.chalkWhite.withValues(alpha: 0.7),
                  onTap: vm.abrirEnvioSugestao,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
