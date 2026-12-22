// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../idioma/controlador_idioma_app.dart';
import '../view/function_library/biblioteca_funcoes_comuns.dart';
import '../view/function_library/funcoes_configuracoes.dart';
import '../view/view_models/configuracoes_view_model.dart';
import '../widgets/configuracoes/cartao_exploracao_clima_beta.dart';
import '../widgets/configuracoes/cartao_preferencia_idioma.dart';

/// Página de Configurações do aplicativo (Dumb UI).
///
/// Apresenta opções de idioma, tema, modo experimental e conexões com servidor
/// delegadas ao [SettingsViewModel], gerenciando seu descarte quando criado localmente.
class SettingsPage extends StatefulWidget {
  /// ViewModel de configurações e ambiente injetado externamente (ciclo de vida do chamador).
  final SettingsViewModel? viewModel;

  /// Construtor preguiçoso opcional do ViewModel (criado em `initState` e descartado em `dispose`).
  final SettingsViewModel Function()? construtorViewModel;

  const SettingsPage({
    super.key,
    this.viewModel,
    this.construtorViewModel,
  }) : assert(
         viewModel != null || construtorViewModel != null,
         'Informe viewModel ou construtorViewModel em SettingsPage.',
       );

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late SettingsViewModel _viewModel;
  bool _gerenciaCicloVida = false;

  @override
  void initState() {
    super.initState();
    if (widget.viewModel != null) {
      _viewModel = widget.viewModel!;
    } else {
      _viewModel = widget.construtorViewModel!();
      _gerenciaCicloVida = true;
    }
  }

  @override
  void dispose() {
    if (_gerenciaCicloVida) {
      _viewModel.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        final recuoInferior = MediaQuery.paddingOf(context).bottom;
        return Scaffold(
          backgroundColor: Colors.transparent,
          body: Column(
            children: [
              buildCommonAppBar(context, context.textos.configuracoes.titulo),
              Expanded(
                child: ListView(
                  padding: EdgeInsetsDirectional.fromSTEB(16, 16, 16, 16 + recuoInferior),
                  children: [
                    const CartaoPreferenciaIdioma(),
                    const SizedBox(height: 16),
                    buildThemeSelectionCard(context),
                    CartaoExploracaoClimaBeta(
                      ativo: _viewModel.exploracaoClimaBetaAtiva,
                      aoAlterar: (ativo) =>
                          _viewModel.alterarExploracaoClimaBeta(ativo),
                    ),
                    const SizedBox(height: 16),
                    buildEditorCard(
                      context: context,
                      datasetRepo: _viewModel.datasetRepo,
                    ),
                    const SizedBox(height: 24),
                    buildVersaoBetaFooter(context),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
