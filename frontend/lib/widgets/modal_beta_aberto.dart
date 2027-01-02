// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:feedback/feedback.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../application_managers/feedback/orquestrador_feedback.dart';
import '../i18n/generated/strings.g.dart';
import '../idioma/controlador_idioma_app.dart';
import '../theme/cores_app.dart';
import 'bottom_sheets/cabecalho_modal_aresta.dart';
import 'feedback/construtor_feedback_usuario.dart';
import '../view/function_library/biblioteca_funcoes_comuns.dart';
import '../view/view_models/telemetria_ui_view_model.dart';

/// Exibe o modal explicativo da fase de Beta Aberto como um Bottom Sheet personalizado.
///
/// Permite injetar [onFeedbackSolicitado], [onAbrirWhatsapp] e [onAbrirInstagram] para fins de teste ou customização de fluxo.
/// Caso [onFeedbackSolicitado] seja nulo, o fluxo padrão do [BetterFeedback] é acionado.
Future<void> exibirModalBetaAberto(
  BuildContext context, {
  VoidCallback? onFeedbackSolicitado,
  VoidCallback? onAbrirWhatsapp,
  VoidCallback? onAbrirInstagram,
  VoidCallback? onAvaliarLoja,
  String origem = 'home_header',
}) {
  TelemetriaUiViewModel.registrarAcaoBetaAberto('abrir_modal_beta', origem: origem);
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: context.colors.deepBasalt,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (modalContext) {
      return ModalBetaAberto(
        onFeedbackSolicitado: onFeedbackSolicitado,
        onAbrirWhatsapp: onAbrirWhatsapp,
        onAbrirInstagram: onAbrirInstagram,
        onAvaliarLoja: onAvaliarLoja,
      );
    },
  );
}

/// Widget modular que renderiza o conteúdo explicativo sobre o estágio de Beta Aberto do Aresta Climb.
///
/// Explica os objetivos do momento atual do aplicativo, estabelece expectativas claras quanto
/// à adição gradual de setores e funcionalidades e oferece canais diretos para envio de feedback,
/// participação na comunidade do WhatsApp, acompanhamento no Instagram e avaliação na loja.
class ModalBetaAberto extends StatelessWidget {
  /// Callback opcional executado após o fechamento do modal ao acionar o botão de feedback.
  final VoidCallback? onFeedbackSolicitado;

  /// Callback opcional executado ao acionar o botão de acesso à comunidade no WhatsApp.
  final VoidCallback? onAbrirWhatsapp;

  /// Callback opcional executado ao acionar o botão de acesso ao Instagram oficial.
  final VoidCallback? onAbrirInstagram;

  /// Callback opcional executado ao acionar o botão de avaliação na loja oficial.
  final VoidCallback? onAvaliarLoja;

  const ModalBetaAberto({
    super.key,
    this.onFeedbackSolicitado,
    this.onAbrirWhatsapp,
    this.onAbrirInstagram,
    this.onAvaliarLoja,
  });

  Future<void> _acionarWhatsapp(BuildContext context) async {
    TelemetriaUiViewModel.registrarAcaoBetaAberto(
      'clique_whatsapp',
      canal: 'whatsapp',
    );
    if (onAbrirWhatsapp != null) {
      onAbrirWhatsapp!();
      return;
    }
    await TelemetriaUiViewModel.abrirWhatsappBetaAberto();
  }

  Future<void> _acionarInstagram(BuildContext context) async {
    TelemetriaUiViewModel.registrarAcaoBetaAberto(
      'clique_instagram',
      canal: 'instagram',
    );
    if (onAbrirInstagram != null) {
      onAbrirInstagram!();
      return;
    }
    await TelemetriaUiViewModel.abrirInstagramBetaAberto();
  }

  Future<void> _acionarAvaliarLoja(BuildContext context) async {
    TelemetriaUiViewModel.registrarAcaoBetaAberto(
      'clique_avaliar_loja',
      canal: 'loja',
    );
    if (onAvaliarLoja != null) {
      onAvaliarLoja!();
      return;
    }
    final abriu = await TelemetriaUiViewModel.abrirAvaliacaoLojaModalBeta();
    if (!abriu && context.mounted) {
      ScaffoldMessenger.maybeOf(context)
        ?..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text(context.textos.comum.erroAbrirLink)),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CabecalhoModalAresta(
            titulo: context.textos.sistema.faseBetaTitulo,
            chaveBotaoFechar: const Key('btn_fechar_modal_beta_aberto'),
            padding: const EdgeInsetsDirectional.fromSTEB(24, 16, 12, 8),
            estiloTitulo: TextStyle(
              color: context.colors.chalkWhite,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsetsDirectional.fromSTEB(24, 8, 24, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.textos.sistema.faseBetaIntro,
                style: TextStyle(
                  color: context.colors.chalkWhite,
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 16),
              _construirTopico(
                context,
                icone: Icons.explore_outlined,
                titulo: context.textos.sistema.faseBetaItem1Titulo,
                descricao: context.textos.sistema.faseBetaItem1Corpo,
              ),
              const SizedBox(height: 12),
              _construirTopico(
                context,
                icone: Icons.construction_outlined,
                titulo: context.textos.sistema.faseBetaItem2Titulo,
                descricao: context.textos.sistema.faseBetaItem2Corpo,
              ),
              const SizedBox(height: 12),
              _construirTopico(
                context,
                icone: Icons.volunteer_activism_outlined,
                titulo: context.textos.sistema.faseBetaItem3Titulo,
                descricao: context.textos.sistema.faseBetaItem3Corpo,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: context.colors.graniteEdge.withValues(alpha: 0.2),
                    foregroundColor: context.colors.chalkWhite,
                    side: BorderSide(color: context.colors.graniteEdge.withValues(alpha: 0.5)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.camera_alt_outlined, color: Color(0xFFE1306C), size: 20),
                  label: Text(
                    context.textos.sistema.instagramOficial,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                  onPressed: () => _acionarInstagram(context),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: context.colors.graniteEdge.withValues(alpha: 0.2),
                    foregroundColor: context.colors.chalkWhite,
                    side: BorderSide(color: context.colors.graniteEdge.withValues(alpha: 0.5)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.chat_bubble_outline, color: Color(0xFF25D366), size: 20),
                  label: Text(
                    context.textos.sistema.comunidadeWhatsapp,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                  onPressed: () => _acionarWhatsapp(context),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: context.colors.graniteEdge.withValues(alpha: 0.2),
                    foregroundColor: context.colors.chalkWhite,
                    side: BorderSide(color: context.colors.graniteEdge.withValues(alpha: 0.5)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: Icon(Icons.feedback_outlined, color: context.colors.beastHide, size: 20),
                  label: Text(
                    context.textos.sistema.enviarSugestao,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                  onPressed: () {
                    TelemetriaUiViewModel.registrarAcaoBetaAberto(
                      'clique_feedback',
                      canal: 'feedback',
                    );
                    GerenciadorFeedbackSheet.modoNeutroForcado.value = false;
                    final temCroqui = temCroquiAtivoNaArvore(context);
                    final cragId = obterCragIdAtivoNaArvore();
                    TelemetriaUiViewModel.registrarAberturaFeedback(
                      origem: 'modal_beta',
                      temCroqui: temCroqui,
                      idCroqui: cragId,
                    );
                    final navigator = Navigator.of(context);
                    final contextoAtivo = navigator.context;
                    final messenger = ScaffoldMessenger.maybeOf(contextoAtivo);
                    final feedbackController =
                        (onFeedbackSolicitado == null && FeedbackOrchestrator.isConfigured)
                        ? BetterFeedback.of(contextoAtivo)
                        : null;
                    if (feedbackController != null) {
                      GerenciadorFeedbackSheet.sincronizarDimensoes(contextoAtivo);
                    }
                    navigator.pop();
                    if (onFeedbackSolicitado != null) {
                      onFeedbackSolicitado!();
                    } else if (!FeedbackOrchestrator.isConfigured) {
                      messenger?.showSnackBar(
                        SnackBar(
                          content: Text(
                            t.comum.feedbackIndisponivelDev,
                          ),
                          backgroundColor: Colors.red.shade800,
                        ),
                      );
                    } else {
                      feedbackController?.show((UserFeedback feedback) async {
                        await processFeedbackSubmission(contextoAtivo, feedback);
                      });
                    }
                  },
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  key: const Key('btn_avaliar_loja_modal_beta'),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: context.colors.graniteEdge.withValues(alpha: 0.2),
                    foregroundColor: context.colors.chalkWhite,
                    side: BorderSide(color: context.colors.graniteEdge.withValues(alpha: 0.5)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(
                    Icons.star_outline_rounded,
                    color: AppColors.brandColor,
                    size: 20,
                  ),
                  label: Text(
                    context.textos.sistema.avaliarNaLoja,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                  onPressed: () => _acionarAvaliarLoja(context),
                ),
              ),
              const SizedBox(height: 16),
              Center(
                child: FutureBuilder<PackageInfo>(
                  future: PackageInfo.fromPlatform(),
                  builder: (context, snapshot) {
                    final versao = snapshot.data?.version ?? '0.2.8';
                    return Text(
                      context.textos.sistema.rodapeVersaoBeta(versao: versao),
                      style: TextStyle(
                        color: context.colors.ashGrey.withValues(alpha: 0.7),
                        fontSize: 11,
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
          ),
        ],
      ),
    );
  }

  Widget _construirTopico(
    BuildContext context, {
    required IconData icone,
    required String titulo,
    required String descricao,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icone, color: context.colors.dryMoss, size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                titulo,
                style: TextStyle(
                  color: context.colors.chalkWhite,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                descricao,
                style: TextStyle(
                  color: context.colors.ashGrey,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
