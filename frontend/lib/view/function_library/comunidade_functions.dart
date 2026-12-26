// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../i18n/generated/strings.g.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../main.dart';
import '../../navigation/arvore_navegacao.dart';
import '../../theme/cores_app.dart';
import '../../widgets/comunidade/modais_documentos_legais.dart';
import '../view_models/telemetria_ui_view_model.dart';

export '../../widgets/comunidade/modais_documentos_legais.dart'
    show launchURL, showPrivacyPolicyBottomSheet, showTermsBottomSheet;

/// Navega para a tela Sobre o Time utilizando o controlador da árvore de navegação ativa.
///
/// Permite injeção de [controller] opcional para facilitar testes unitários isolados.
void navegarParaSobreTime([TreeNavigationController? controller]) {
  TelemetriaUiViewModel.registrarEventoComunidade(
    'navegar_sobre_time',
    acao: 'navegar_sobre_time',
  );
  final treeNav = controller ?? TreeNavigationWrapper.currentTreeController;
  if (treeNav != null) {
    treeNav.navigateTo(SobreTimeNode(treeNav.currentNode));
  }
}

/// Constrói um card de ação interativo para a página de Comunidade no tema escuro.
Widget buildActionCard(
  BuildContext context, {
  required String title,
  required String subtitle,
  required IconData iconData,
  required Color iconBgColor,
  required VoidCallback onTap,
}) {
  return GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.colors.caveShadow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: context.colors.graniteEdge.withValues(alpha: 0.8),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: iconBgColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.1),
                width: 1,
              ),
            ),
            child: Icon(iconData, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: context.colors.chalkWhite,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: context.colors.ashGrey,
                    fontSize: 12,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// Constrói o card de Termos de Uso e Privacidade no tema escuro nativo.
Widget buildTermsCard(BuildContext context) {
  return GestureDetector(
    onTap: () => showTermsBottomSheet(context),
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.colors.caveShadow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: context.colors.graniteEdge.withValues(alpha: 0.8),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFFC05244).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0xFFC05244).withValues(alpha: 0.5),
                width: 1.2,
              ),
            ),
            child: const Icon(
              Icons.shield_outlined,
              color: Color(0xFFC05244),
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.textos.comunidade.termosTitulo,
                  style: TextStyle(
                    color: context.colors.chalkWhite,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  context.textos.comunidade.termosSub,
                  style: TextStyle(
                    color: context.colors.ashGrey,
                    fontSize: 12,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.chevron_right,
            color: context.colors.ashGrey.withValues(alpha: 0.7),
          ),
        ],
      ),
    ),
  );
}

Widget buildFooter(BuildContext context) {
  return FutureBuilder<PackageInfo>(
    future: PackageInfo.fromPlatform(),
    builder: (context, snapshot) {
      var version = '1.0.0';
      if (snapshot.hasData) {
        version = snapshot.data!.version;
      }

      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: context.colors.darkPine,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: context.colors.graniteEdge),
        ),
        child: Column(
          children: [
            Text(
              context.textos.comunidade.rodapeVersao(versao: version),
              style: TextStyle(
                color: context.colors.dryMoss,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              context.textos.comunidade.iniciativaLivre,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: context.colors.ashGrey,
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ],
        ),
      );
    },
  );
}

void showLinkOverlay(
  BuildContext context, {
  required String title,
  required String link,
  required IconData iconData,
  required Color iconColor,
}) {
  showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    backgroundColor: context.colors.deepBasalt,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) {
      return Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(24, 16, 24, 0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: context.colors.graniteEdge,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Icon(iconData, color: iconColor, size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            GestureDetector(
              onTap: () async {
                if (link.isNotEmpty) {
                  final abriu =
                      await TelemetriaUiViewModel.abrirUrlComFallbackExterno(
                        link,
                        contextoErro:
                            'Erro ao abrir link externo em comunidade_functions',
                        tentarModoPadraoPrimeiro: false,
                      );
                  if (abriu && context.mounted) {
                    Navigator.pop(context);
                  }
                }
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  vertical: 16,
                  horizontal: 24,
                ),
                decoration: BoxDecoration(
                  color: context.colors.dryMoss,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      context.textos.comum.acessar,
                      style: TextStyle(
                        color: context.colors.deepBasalt,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      Icons.open_in_new,
                      color: context.colors.deepBasalt,
                      size: 16,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF232323),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        context.textos.comum.fecharCaixaAlta,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: GestureDetector(
                    onTap: () async {
                      if (link.isNotEmpty) {
                        final uri = Uri.parse(link);
                        if (await canLaunchUrl(uri)) {
                          await launchUrl(
                            uri,
                            mode: LaunchMode.externalApplication,
                          );
                        } else {
                          await Clipboard.setData(ClipboardData(text: link));
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(t.comum.linkCopiado)),
                            );
                          }
                        }
                        if (context.mounted) {
                          Navigator.pop(context);
                        }
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      decoration: BoxDecoration(
                        color: link.isNotEmpty
                            ? context.colors.slateBlue
                            : Colors.grey.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        context.textos.comum.abrirLink,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: MediaQuery.of(context).padding.bottom + 24),
          ],
        ),
      );
    },
  );
}

/// Abre uma URL externa utilizando o modo padrão da plataforma, delegando telemetria e logs
/// ao [TelemetriaUiViewModel].
Future<bool> abrirLinkExterno(
  String url,
  String nomeServico, {
  required String origem,
}) => TelemetriaUiViewModel.abrirLinkExternoAuditado(
  url,
  nomeServico,
  origem: origem,
);

/// Aciona a abertura de um link externo da Comunidade e exibe um [SnackBar] informativo
/// contendo o endereço de destino caso o sistema operacional recuse ou falhe ao abri-lo.
Future<void> acionarLinkComunidade(
  BuildContext context, {
  required String url,
  required String nomeServico,
}) async {
  final abriu = await abrirLinkExterno(url, nomeServico, origem: 'comunidade');
  if (!abriu && context.mounted) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text('${context.textos.comum.erroAbrirLink} ($url)'),
        ),
      );
  }
}
