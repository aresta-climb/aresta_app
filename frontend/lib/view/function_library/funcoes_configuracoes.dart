// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../theme/cores_app.dart';
import '../../theme/gerenciador_tema.dart';
import '../../widgets/modal_beta_aberto.dart';
import '../view_models/conexao_servidor_view_model.dart';

export '../../widgets/configuracoes/cartao_modo_editor_configuracoes.dart'
    show buildEditorCard;
export '../../widgets/configuracoes/dialogo_conexao_editor.dart'
    show
        DialogoConexaoEditor,
        conectarEditor,
        mostrarDialogConexao,
        navegarAposConexaoExperimental,
        normalizeEditorUrl;

/// Constrói o cartão declarativo de seleção de aparência (tema do sistema vs escuro manual).
Widget buildThemeSelectionCard(BuildContext context) {
  return Card(
    elevation: 0,
    color: context.colors.caveShadow,
    margin: const EdgeInsets.only(bottom: 16),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: context.colors.graniteEdge,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.palette,
                  color: context.colors.ashGrey,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.textos.configuracoes.aparenciaTitulo,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      context.textos.configuracoes.aparenciaSub,
                      style: TextStyle(
                        color: context.colors.ashGrey,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ValueListenableBuilder<ThemeMode>(
            valueListenable: ThemeController().themeMode,
            builder: (context, currentMode, _) {
              final isManual = currentMode != ThemeMode.system;
              return Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          context.textos.configuracoes.escolherTemaManual,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Switch(
                        value: isManual,
                        onChanged: (value) {
                          if (value) {
                            ThemeController().setThemeMode(ThemeMode.dark);
                          } else {
                            ThemeController().setThemeMode(ThemeMode.system);
                          }
                        },
                        activeThumbColor: Colors.white,
                        activeTrackColor: Colors.white.withValues(alpha: 0.5),
                        inactiveThumbColor: context.colors.ashGrey,
                        inactiveTrackColor: context.colors.graniteEdge,
                      ),
                    ],
                  ),
                  if (isManual) ...[
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: buildThemeOption(
                            context: context,
                            title: context.textos.configuracoes.temaEscuro,
                            icon: Icons.dark_mode,
                            isSelected: currentMode == ThemeMode.dark,
                            onTap: () {
                              registrarAcaoConfiguracoesUi('tema_escuro');
                              ThemeController().setThemeMode(ThemeMode.dark);
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    ),
  );
}

/// Constrói um botão selecionável de variante de tema.
Widget buildThemeOption({
  required BuildContext context,
  required String title,
  required IconData icon,
  required bool isSelected,
  required VoidCallback onTap,
}) {
  return GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: isSelected
            ? Colors.white.withValues(alpha: 0.1)
            : Colors.transparent,
        border: Border.all(
          color: isSelected ? Colors.white : context.colors.graniteEdge,
          width: 1.5,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: isSelected ? Colors.white : context.colors.ashGrey,
            size: 24,
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: TextStyle(
              color: isSelected ? Colors.white : context.colors.ashGrey,
              fontWeight: FontWeight.w900,
              fontSize: 12,
            ),
          ),
        ],
      ),
    ),
  );
}

/// Constrói o rodapé informativo de versão com o rótulo de Beta Aberto na tela de Configurações.
Widget buildVersaoBetaFooter(BuildContext context) {
  return const _RodapeVersaoBeta();
}

class _RodapeVersaoBeta extends StatefulWidget {
  const _RodapeVersaoBeta();

  @override
  State<_RodapeVersaoBeta> createState() => _RodapeVersaoBetaState();
}

class _RodapeVersaoBetaState extends State<_RodapeVersaoBeta> {
  late final Future<PackageInfo> _infoPacoteFuture;

  @override
  void initState() {
    super.initState();
    _infoPacoteFuture = PackageInfo.fromPlatform();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PackageInfo>(
      future: _infoPacoteFuture,
      builder: (context, snapshot) {
        final versao = snapshot.data?.version ?? '0.2.8';
        return Center(
          child: InkWell(
            onTap: () => exibirModalBetaAberto(context),
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Text(
                context.textos.sistema.rodapeVersaoBeta(versao: versao),
                style: TextStyle(
                  color: context.colors.ashGrey,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
