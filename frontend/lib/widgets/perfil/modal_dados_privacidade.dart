// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../theme/cores_app.dart';
import '../bottom_sheets/cabecalho_modal_aresta.dart';

/// Exibe o modal inferior com detalhes de soberania de dados, identificador NanoID 14c,
/// privacidade e (quando autenticado) acesso resguardado à tela de exclusão definitiva de conta.
Future<void> exibirModalDadosPrivacidade(
  BuildContext context, {
  required String autorIdPublico,
  required VoidCallback aoCopiarId,
  VoidCallback? aoSolicitarExclusaoConta,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: context.colors.deepBasalt,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => ModalDadosPrivacidade(
      autorIdPublico: autorIdPublico,
      aoCopiarId: aoCopiarId,
      aoSolicitarExclusaoConta: aoSolicitarExclusaoConta,
    ),
  );
}

/// Conteúdo declarativo (Dumb UI) do modal de Dados e Privacidade do atleta.
class ModalDadosPrivacidade extends StatelessWidget {
  /// Identificador NanoID público de 14 caracteres do escalador.
  final String autorIdPublico;

  /// Callback acionado quando o usuário toca no botão de cópia do ID público.
  final VoidCallback aoCopiarId;

  /// Callback opcional exibido apenas para contas autenticadas para abrir a tela de exclusão.
  final VoidCallback? aoSolicitarExclusaoConta;

  /// Cria uma instância de [ModalDadosPrivacidade].
  const ModalDadosPrivacidade({
    super.key,
    required this.autorIdPublico,
    required this.aoCopiarId,
    this.aoSolicitarExclusaoConta,
  });

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CabecalhoModalAresta(
            titulo: context.textos.perfil.privacidadeTitulo,
            chaveBotaoFechar: const Key('btn_fechar_modal_dados_privacidade'),
            padding: const EdgeInsetsDirectional.fromSTEB(24, 12, 16, 8),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsetsDirectional.fromSTEB(24, 4, 24, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    context.textos.perfil.privacidadeCorpo,
                    style: TextStyle(
                      color: cores.chalkWhite.withValues(alpha: 0.88),
                      fontSize: 15,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: cores.caveShadow,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: cores.graniteEdge),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.textos.perfil.idPublicoLabel,
                                style: const TextStyle(
                                  color: Color(0xFF94A3B8),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                autorIdPublico,
                                style: TextStyle(
                                  color: cores.chalkWhite,
                                  fontFamily: 'monospace',
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          key: const Key('btn_copiar_id_privacidade'),
                          icon: const Icon(
                            Icons.copy_rounded,
                            color: Color(0xFFE05A47),
                          ),
                          tooltip: context.textos.perfil.copiarIdTooltip,
                          onPressed: () {
                            aoCopiarId();
                            Navigator.of(context).pop();
                          },
                        ),
                      ],
                    ),
                  ),
                  if (aoSolicitarExclusaoConta != null) ...[
                    const SizedBox(height: 20),
                    Divider(color: cores.graniteEdge, height: 1),
                    const SizedBox(height: 12),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton.icon(
                        key: const Key('btn_abrir_exclusao_conta'),
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFFF87171),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 12,
                          ),
                          minimumSize: const Size(0, 48),
                        ),
                        onPressed: () {
                          aoSolicitarExclusaoConta!();
                          Navigator.of(context).pop();
                        },
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 20,
                        ),
                        label: Text(
                          context.textos.perfil.excluirConta,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
