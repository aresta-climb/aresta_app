// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../i18n/generated/strings.g.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../main.dart';
import '../../theme/cores_app.dart';
import '../../view/function_library/biblioteca_funcoes_comuns.dart';
import '../../view/view_models/conexao_servidor_view_model.dart';
import '../verificador_versao_app.dart';
import 'dialogo_conexao_editor.dart';

/// Constrói o cartão de alternância entre o Modo Oficial e o Modo Experimental (Editor Desktop / Prévia).
Widget buildEditorCard({
  required BuildContext context,
  required Object datasetRepo,
  int clickCount = 0,
  Function(int)? onSetClickCount,
}) {
  final controle = ControleCartaoEditorViewModel.deFonte(datasetRepo);

  return ValueListenableBuilder<bool>(
    valueListenable: controle.modoExperimental,
    builder: (context, isExperimental, _) {
      return ValueListenableBuilder<String?>(
        valueListenable: controle.urlAtiva,
        builder: (context, activeUrl, _) {
          final isEditor = isExperimental;
          final statusIcon = isEditor ? Icons.science : Icons.verified;
          final statusLabel = isEditor
              ? context.textos.configuracoes.modoExperimentalTitulo
              : context.textos.configuracoes.modoOficialTitulo;
          final description = isEditor
              ? context.textos.configuracoes.modoExperimentalSub
              : context.textos.configuracoes.modoOficialSub;
          final buttonText = isEditor
              ? context.textos.configuracoes.voltarModoOficialBtn
              : context.textos.configuracoes.conectarEditorPreviaBtn;

          return Card(
            elevation: 0,
            color: context.colors.caveShadow,
            margin: const EdgeInsets.only(bottom: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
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
                          color: isEditor
                              ? const Color(0xFFC04F34).withValues(alpha: 0.15)
                              : context.colors.graniteEdge,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          statusIcon,
                          color: isEditor
                              ? const Color(0xFFC04F34)
                              : context.colors.ashGrey,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              statusLabel,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              description,
                              style: TextStyle(
                                color: context.colors.ashGrey,
                                fontSize: 12,
                                height: 1.3,
                              ),
                            ),
                            if (!isEditor) ...[
                              const SizedBox(height: 6),
                              GestureDetector(
                                onTap: () async {
                                  final uri = Uri.parse(
                                    'https://arestaclimb.com/editor',
                                  );
                                  if (await canLaunchUrl(uri)) {
                                    await launchUrl(
                                      uri,
                                      mode: LaunchMode.externalApplication,
                                    );
                                  }
                                },
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.help_outline_rounded,
                                      size: 14,
                                      color: Color(0xFFC04F34),
                                    ),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        context.textos.configuracoes
                                            .comoFazerSaibaMais,
                                        style: const TextStyle(
                                          color: Color(0xFFC04F34),
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          decoration: TextDecoration.underline,
                                          decorationColor: Color(0xFFC04F34),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (isExperimental && activeUrl != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: context.colors.deepBasalt,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: context.colors.graniteEdge),
                      ),
                      child: Text(
                        activeUrl,
                        style: TextStyle(
                          color: context.colors.ashGrey,
                          fontFamily: 'monospace',
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  GestureDetector(
                    onTap: () async {
                      if (isEditor) {
                        final messenger = ScaffoldMessenger.maybeOf(context);
                        await controle.desconectar();
                        messenger?.showSnackBar(
                          SnackBar(
                            content: Text(
                              t.configuracoes.voltandoOficialToast,
                            ),
                          ),
                        );
                      } else {
                        mostrarDialogConexao(context, datasetRepo);
                      }
                    },
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFC04F34),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        buttonText,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                  if (!isEditor)
                    _BotaoReativarExperimental(
                      parentContext: context,
                      datasetRepo: datasetRepo,
                      controle: controle,
                    ),
                  if (isEditor) ...[
                    const SizedBox(height: 12),
                    _AcoesDiagnosticoExperimental(controle: controle),
                  ],
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

class _AcoesDiagnosticoExperimental extends StatelessWidget {
  final ControleCartaoEditorViewModel controle;

  const _AcoesDiagnosticoExperimental({required this.controle});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        GestureDetector(
          onTap: () async {
            final messenger = ScaffoldMessenger.maybeOf(context);
            final confirm = await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                backgroundColor: context.colors.caveShadow,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                title: Text(
                  context.textos.configuracoes.apagarTudoTitulo,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                content: Text(
                  context.textos.configuracoes.apagarTudoCorpo,
                  style: TextStyle(color: context.colors.ashGrey),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: Text(
                      context.textos.comum.cancelarCaixaAlta,
                      style: TextStyle(
                        color: context.colors.ashGrey,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: Text(
                      context.textos.configuracoes.apagarTudoBtn,
                      style: const TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            );

            if (confirm == true) {
              await controle.limparDadosExperimentais();
              messenger?.showSnackBar(
                SnackBar(
                  content: Text(t.configuracoes.ambienteExpLimpoToast),
                ),
              );
            }
          },
          child: _BotaoContornoExperimental(
            cor: Colors.red,
            icone: Icons.delete_forever,
            rotulo: context.textos.configuracoes.limparExpBtn,
          ),
        ),
        const SizedBox(height: 12),
        GestureDetector(
          onTap: () {
            ScaffoldMessenger.of(context).clearSnackBars();
            Future.microtask(() {
              if (context.mounted) {
                showDeprecatedAppVersionSnackBar(context);
              }
            });
          },
          child: _BotaoContornoExperimental(
            cor: Colors.orange,
            icone: Icons.warning_amber_rounded,
            rotulo: context.textos.configuracoes.testarObsolescenciaBtn,
          ),
        ),
        const SizedBox(height: 12),
        GestureDetector(
          onTap: () {
            Navigator.of(context, rootNavigator: true).push(
              MaterialPageRoute(
                builder: (rotaContext) => AppVersionHardBlockScreen(
                  onUpdatePressed: () => Navigator.of(rotaContext).pop(),
                ),
              ),
            );
          },
          child: _BotaoContornoExperimental(
            cor: Colors.red.shade900,
            icone: Icons.system_update_rounded,
            rotulo: context.textos.configuracoes.testarBloqueioBtn,
          ),
        ),
      ],
    );
  }
}

class _BotaoContornoExperimental extends StatelessWidget {
  final Color cor;
  final IconData icone;
  final String rotulo;

  const _BotaoContornoExperimental({
    required this.cor,
    required this.icone,
    required this.rotulo,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.transparent,
        border: Border.all(color: cor.withValues(alpha: 0.5)),
        borderRadius: BorderRadius.circular(12),
      ),
      alignment: Alignment.center,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icone, color: cor.withValues(alpha: 0.8), size: 18),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              rotulo,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: cor.withValues(alpha: 0.8),
                fontSize: 12,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BotaoReativarExperimental extends StatefulWidget {
  final BuildContext parentContext;
  final Object datasetRepo;
  final ControleCartaoEditorViewModel controle;

  const _BotaoReativarExperimental({
    required this.parentContext,
    required this.datasetRepo,
    required this.controle,
  });

  @override
  State<_BotaoReativarExperimental> createState() =>
      _BotaoReativarExperimentalState();
}

class _BotaoReativarExperimentalState
    extends State<_BotaoReativarExperimental> {
  late Future<bool> _temDadosExperimentaisFuture;

  @override
  void initState() {
    super.initState();
    _temDadosExperimentaisFuture = widget.controle.temDadosExperimentais();
  }

  @override
  void didUpdateWidget(covariant _BotaoReativarExperimental oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(
      oldWidget.controle.chaveConfiguracao,
      widget.controle.chaveConfiguracao,
    )) {
      _temDadosExperimentaisFuture = widget.controle.temDadosExperimentais();
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _temDadosExperimentaisFuture,
      builder: (context, snapshot) {
        if (snapshot.data != true) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: const EdgeInsets.only(top: 12.0),
          child: GestureDetector(
            onTap: () async {
              final contextoPai = widget.parentContext;
              final datasetRepo = widget.datasetRepo;
              await widget.controle.reativar();
              final navContext =
                  TreeNavigationWrapper.navKey.currentContext ??
                  (contextoPai.mounted ? contextoPai : null);
              if (navContext != null && navContext.mounted) {
                navegarAposConexaoExperimental(navContext, datasetRepo);
                ScaffoldMessenger.of(navContext).showSnackBar(
                  SnackBar(
                    content: Text(t.configuracoes.reativandoExpToast),
                  ),
                );
              }
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
              decoration: BoxDecoration(
                color: Colors.transparent,
                border: Border.all(color: context.colors.graniteEdge),
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.history_rounded,
                    color: context.colors.ashGrey,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      context.textos.configuracoes.reativarExpBtn,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: context.colors.ashGrey,
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
