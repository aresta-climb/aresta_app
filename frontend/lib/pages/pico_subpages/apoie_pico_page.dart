// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../../aresta_api/proto/generated/croqui.pb.dart';
import '../../i18n/generated/strings.g.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../theme/cores_app.dart';
import '../../view/function_library/biblioteca_funcoes_comuns.dart';
import '../../view/view_models/subpaginas_pico_view_model.dart';
import '../../widgets/pico_menu_card.dart';

/// Subpágina declarativa (Dumb UI) dedicada às ações de apoio, doação via PIX e contato
/// de manutenção do pico, gerenciando o ciclo de vida de [SubpaginasPicoViewModel] fora de `build()`.
class ApoiePicoPage extends StatefulWidget {
  final Pico pico;
  final String cragId;
  final Croqui? croqui;
  final SubpaginasPicoViewModel? viewModel;

  const ApoiePicoPage({
    super.key,
    required this.pico,
    required this.cragId,
    this.croqui,
    this.viewModel,
  });

  @override
  State<ApoiePicoPage> createState() => _ApoiePicoPageState();
}

class _ApoiePicoPageState extends State<ApoiePicoPage> {
  late SubpaginasPicoViewModel _viewModel;
  bool _gerenciaViewModel = false;

  @override
  void initState() {
    super.initState();
    _vincularViewModel();
  }

  @override
  void didUpdateWidget(covariant ApoiePicoPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final mudouDependenciasProprias = _gerenciaViewModel &&
        (widget.cragId != oldWidget.cragId ||
            widget.pico != oldWidget.pico ||
            widget.croqui != oldWidget.croqui);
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
      );
      _gerenciaViewModel = true;
    }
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

    return ValueListenableBuilder<IdiomaApp>(
      valueListenable: ControladorIdiomaApp.instancia.notificadorIdioma,
      builder: (context, _, _) {
        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: buildCommonAppBar(
            context,
            context.textos.pico.subApoieTitulo,
            subtitle: widget.pico.nome,
          ),
          body: SingleChildScrollView(
            padding: EdgeInsetsDirectional.fromSTEB(
              20,
              20,
              20,
              20 + MediaQuery.of(context).padding.bottom,
            ),
            child: Column(
              children: [
                if (vm.temChavePix)
                  PicoMenuCard(
                    title: context.textos.pico.subDoacaoPix,
                    subtitle: context.textos.pico.subDoacaoPixSubtitulo(
                      chave: widget.pico.chavePixManutencao,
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
                          content: Text(t.pico.subPixCopiadoToast),
                          backgroundColor: context.colors.mossRock,
                        ),
                      );
                    },
                  ),
                if (vm.temPatrocinadores)
                  PicoMenuCard(
                    title: context.textos.pico.subPatrocinador,
                    subtitle: context.textos.pico.subPatrocinadorSubtitulo,
                    icon: Icons.star_border,
                    iconColor: context.colors.dryMoss,
                    backgroundColor: context.colors.caveShadow,
                    titleColor: context.colors.chalkWhite,
                    subtitleColor:
                        context.colors.chalkWhite.withValues(alpha: 0.7),
                    onTap: vm.abrirContatoPatrocinio,
                  ),
                PicoMenuCard(
                  title: context.textos.pico.subEnviarInfo,
                  subtitle: context.textos.pico.subEnviarInfoSubtitulo,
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
