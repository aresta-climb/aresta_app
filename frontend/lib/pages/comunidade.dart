// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../idioma/controlador_idioma_app.dart';
import '../theme/cores_app.dart';
import '../view/function_library/biblioteca_funcoes_comuns.dart';
import '../view/function_library/comunidade_functions.dart';
import '../view/view_models/comunidade_view_model.dart';

/// Página de apresentação dos canais da comunidade e mídias do Aresta (Dumb UI).
///
/// Gerencia o ciclo de vida determinístico de [ComunidadeViewModel] em `initState`,
/// `didUpdateWidget` e `dispose`, evitando instanciações dentro de `build()`.
class ComunidadePage extends StatefulWidget {
  /// Modelo de apresentação da comunidade injetado externamente (ciclo de vida do chamador).
  final ComunidadeViewModel? viewModel;

  const ComunidadePage({
    super.key,
    this.viewModel,
  });

  @override
  State<ComunidadePage> createState() => _ComunidadePageState();
}

class _ComunidadePageState extends State<ComunidadePage> {
  late ComunidadeViewModel _viewModel;
  bool _gerenciaViewModel = false;

  @override
  void initState() {
    super.initState();
    _vincularViewModel();
  }

  @override
  void didUpdateWidget(covariant ComunidadePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.viewModel != oldWidget.viewModel) {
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
      _viewModel = ComunidadeViewModel.doServico();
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
    return ListenableBuilder(
      listenable: Listenable.merge([
        _viewModel,
        ControladorIdiomaApp.instancia.notificadorIdioma,
      ]),
      builder: (context, _) {
        final vm = _viewModel;

        return Scaffold(
          backgroundColor: context.colors.deepBasalt,
          body: SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          context.textos.comunidade.header,
                          style: TextStyle(
                            color: context.colors.dryMoss,
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      buildFeedbackButton(
                        context,
                        color: context.colors.ashGrey,
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  buildActionCard(
                    context,
                    title: context.textos.comunidade.sobreTimeTitulo,
                    subtitle: context.textos.comunidade.sobreTimeSub,
                    iconData: Icons.groups_outlined,
                    iconBgColor: context.colors.dryMoss,
                    onTap: navegarParaSobreTime,
                  ),
                  const SizedBox(height: 16),
                  buildActionCard(
                    context,
                    title: vm.whatsapp.titulo,
                    subtitle: vm.whatsapp.subtitulo,
                    iconData: Icons.chat_bubble_outline,
                    iconBgColor: const Color(0xFF128C7E),
                    onTap: () => acionarLinkComunidade(
                      context,
                      url: vm.whatsapp.url,
                      nomeServico: vm.whatsapp.rotulo,
                    ),
                  ),
                  const SizedBox(height: 16),
                  buildActionCard(
                    context,
                    title: vm.instagram.titulo,
                    subtitle: vm.instagram.subtitulo,
                    iconData: Icons.camera_alt_outlined,
                    iconBgColor: const Color(0xFFE1306C),
                    onTap: () => acionarLinkComunidade(
                      context,
                      url: vm.instagram.url,
                      nomeServico: vm.instagram.rotulo,
                    ),
                  ),
                  const SizedBox(height: 16),
                  buildActionCard(
                    context,
                    title: vm.linkedin.titulo,
                    subtitle: vm.linkedin.subtitulo,
                    iconData: Icons.work_outline,
                    iconBgColor: const Color(0xFF0A66C2),
                    onTap: () => acionarLinkComunidade(
                      context,
                      url: vm.linkedin.url,
                      nomeServico: vm.linkedin.rotulo,
                    ),
                  ),
                  const SizedBox(height: 16),
                  buildActionCard(
                    context,
                    title: vm.discord.titulo,
                    subtitle: vm.discord.subtitulo,
                    iconData: Icons.discord,
                    iconBgColor: const Color(0xFF5865F2),
                    onTap: () => acionarLinkComunidade(
                      context,
                      url: vm.discord.url,
                      nomeServico: vm.discord.rotulo,
                    ),
                  ),
                  const SizedBox(height: 16),
                  buildActionCard(
                    context,
                    title: vm.github.titulo,
                    subtitle: vm.github.subtitulo,
                    iconData: Icons.code,
                    iconBgColor: const Color(0xFF333333),
                    onTap: () => acionarLinkComunidade(
                      context,
                      url: vm.github.url,
                      nomeServico: vm.github.rotulo,
                    ),
                  ),
                  const SizedBox(height: 16),
                  buildTermsCard(context),
                  const SizedBox(height: 32),
                  buildFooter(context),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
