// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../idioma/tradutor_app.dart';
import '../../main.dart';
import '../../navigation/arvore_navegacao.dart';
import '../../theme/cores_app.dart';
import '../../services/firebase/app_logger.dart';
import '../../services/firebase/telemetria.dart';
import 'biblioteca_funcoes_comuns.dart';

/// Navega para a tela Sobre o Time utilizando o controlador da árvore de navegação ativa.
///
/// Permite injeção de [controller] opcional para facilitar testes unitários isolados.
void navegarParaSobreTime([TreeNavigationController? controller]) {
  TelemetryService.instance.logEvento(
    'navegar_sobre_time',
    parametros: {
      'acao': 'navegar_sobre_time',
      'origem': 'comunidade',
    },
  );
  final treeNav = controller ?? TreeNavigationWrapper.currentTreeController;
  if (treeNav != null) {
    treeNav.navigateTo(SobreTimeNode(treeNav.currentNode));
  }
}

/// Constrói um card de ação interativo para a página de Comunidade no tema escuro.
///
/// Utiliza a superfície [caveShadow] com bordas sutis [graniteEdge] para evitar ofuscamento,
/// tipografia em [chalkWhite] para legibilidade ideal e ícone com fundo em destaque.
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
                    letterSpacing: 0.5,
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
///
/// Abre o modal [showTermsBottomSheet] ao ser tocado pelo usuário.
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
              color: Color(0xFFC05244), // Red outline matching mockup
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr(ChaveTexto.comunidadeTermosTitulo),
                  style: TextStyle(
                    color: context.colors.chalkWhite,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  context.tr(ChaveTexto.comunidadeTermosSub),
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
      String version = '1.0.0'; // Fallback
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
              context.tr(ChaveTexto.comunidadeRodapeVersao, {
                'versao': version,
              }),
              style: TextStyle(
                color: context.colors.dryMoss,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              context.tr(ChaveTexto.comunidadeIniciativaLivre),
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

Future<void> launchURL(BuildContext context, String url) async {
  final uri = Uri.parse(url);
  try {
    // Tenta abrir direto. O url_launcher mais novo prefere essa abordagem.
    final launched = await launchUrl(uri, mode: LaunchMode.platformDefault);
    if (!launched && context.mounted) {
      // Fallback para external
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  } catch (e, stackTrace) {
    AppLogger.instance.logError(
      'Falha ao abrir link externo ($url)',
      error: e,
      stackTrace: stackTrace,
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr(ChaveTexto.comumErroAbrirLink))),
      );
    }
  }
}

/// Exibe os Termos de Uso e Privacidade em um bottom sheet customizado
void showTermsBottomSheet(BuildContext context) {
  TelemetryService.instance.logEvento(
    'abrir_termos_uso',
    parametros: {
      'acao': 'abrir_termos_uso',
      'origem': 'comunidade',
    },
  );
  showModalBottomSheet(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: context.colors.deepBasalt,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) {
      return const _TermsBottomSheetContent();
    },
  );
}

class _TermsBottomSheetContent extends StatefulWidget {
  const _TermsBottomSheetContent();

  @override
  State<_TermsBottomSheetContent> createState() =>
      _TermsBottomSheetContentState();
}

class _TermsBottomSheetContentState extends State<_TermsBottomSheetContent> {
  final ScrollController _scrollController = ScrollController();
  bool _isAtBottom = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_scrollListener);

    // Verifica se já está no final caso o texto caiba na tela sem scroll
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkIfAtBottom();
    });
  }

  void _checkIfAtBottom() {
    if (!_scrollController.hasClients) return;

    // Se o maxScrollExtent for pequeno ou 0, significa que não precisa de scroll
    // ou se já rolou até o fim
    if (_scrollController.position.maxScrollExtent <= 0 ||
        _scrollController.offset >=
            _scrollController.position.maxScrollExtent - 10) {
      if (!_isAtBottom) {
        setState(() {
          _isAtBottom = true;
        });
      }
    }
  }

  void _scrollListener() {
    _checkIfAtBottom();
  }

  @override
  void dispose() {
    _scrollController.removeListener(_scrollListener);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: context.colors.graniteEdge,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 24),
          // Header
          Row(
            children: [
              Icon(
                Icons.gpp_maybe_outlined,
                color: context.colors.rustIron,
                size: 24,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  context.tr(ChaveTexto.comunidadeTermosModalHeader),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              buildFeedbackButton(context, color: context.colors.ashGrey),
            ],
          ),
          const SizedBox(height: 24),
          // Scrollable Content
          Flexible(
            child: FutureBuilder<String>(
              future: DefaultAssetBundle.of(
                context,
              ).loadString('legal/repo/public/docs/termos-de-uso.md'),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                // Dispara a verificação após o conteúdo ser carregado
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  _checkIfAtBottom();
                });

                return SingleChildScrollView(
                  controller: _scrollController,
                  physics: const BouncingScrollPhysics(),
                  child: MarkdownBody(
                    data: snapshot.data!,
                    onTapLink: (text, href, title) {
                      if (href != null) {
                        if (href.toUpperCase().contains('PRIVACIDADE')) {
                          showPrivacyPolicyBottomSheet(context);
                        } else {
                          launchURL(context, href);
                        }
                      }
                    },
                    styleSheet: MarkdownStyleSheet(
                      p: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 16,
                        height: 1.6,
                      ),
                      h1: TextStyle(
                        color: context.colors.rustIron,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
                      ),
                      h2: TextStyle(
                        color: context.colors.rustIron,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
                      ),
                      h3: TextStyle(
                        color: context.colors.rustIron,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
                      ),
                      strong: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                      blockSpacing: 16.0,
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          // Footer
          if (_isAtBottom) ...[
            Container(
              width: double.infinity,
              height: 1,
              color: context.colors.graniteEdge,
            ),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFF232323),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Text(
                  context.tr(ChaveTexto.comumFecharCaixaAlta),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
          ] else ...[
            Center(
              child: GestureDetector(
                onTap: () {
                  if (_scrollController.hasClients) {
                    _scrollController.animateTo(
                      _scrollController.position.maxScrollExtent,
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOut,
                    );
                  }
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Icon(
                    Icons.keyboard_arrow_down,
                    color: context.colors.rustIron.withValues(alpha: 0.5),
                    size: 32,
                  ),
                ),
              ),
            ),
          ],
          SizedBox(height: MediaQuery.of(context).padding.bottom),
        ],
      ),
    );
  }
}

void showLinkOverlay(
  BuildContext context, {
  required String title,
  required String link,
  required IconData iconData,
  required Color iconColor,
}) {
  showModalBottomSheet(
    context: context,
    useRootNavigator: true,
    backgroundColor: context.colors.deepBasalt,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: context.colors.graniteEdge,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 24),
            // Header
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
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            // Link container
            GestureDetector(
              onTap: () async {
                if (link.isNotEmpty) {
                  final Uri uri = Uri.parse(link);
                  try {
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                    if (context.mounted) {
                      Navigator.pop(context);
                    }
                  } catch (e, stackTrace) {
                    AppLogger.instance.logError(
                      'Erro ao abrir link externo em comunidade_functions',
                      error: e,
                      stackTrace: stackTrace,
                    );
                  }
                }
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
                decoration: BoxDecoration(
                  color: context.colors.dryMoss,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      context.tr(ChaveTexto.comumAcessar),
                      style: TextStyle(
                        color: context.colors.deepBasalt,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(Icons.open_in_new, color: context.colors.deepBasalt, size: 16),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            // Actions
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
                        context.tr(ChaveTexto.comumFecharCaixaAlta),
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
                        final Uri uri = Uri.parse(link);
                        if (await canLaunchUrl(uri)) {
                          await launchUrl(
                            uri,
                            mode: LaunchMode.externalApplication,
                          );
                        } else {
                          await Clipboard.setData(ClipboardData(text: link));
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(tr(ChaveTexto.comumLinkCopiado)),
                              ),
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
                        context.tr(ChaveTexto.comumAbrirLink),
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

/// Exibe a Política de Privacidade em um bottom sheet customizado
void showPrivacyPolicyBottomSheet(BuildContext context) {
  TelemetryService.instance.logEvento(
    'abrir_politica_privacidade',
    parametros: {
      'acao': 'abrir_politica_privacidade',
      'origem': 'comunidade',
    },
  );
  showModalBottomSheet(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: context.colors.deepBasalt,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) {
      return const _PrivacyBottomSheetContent();
    },
  );
}

class _PrivacyBottomSheetContent extends StatefulWidget {
  const _PrivacyBottomSheetContent();

  @override
  State<_PrivacyBottomSheetContent> createState() =>
      _PrivacyBottomSheetContentState();
}

class _PrivacyBottomSheetContentState
    extends State<_PrivacyBottomSheetContent> {
  final ScrollController _scrollController = ScrollController();
  bool _isAtBottom = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_scrollListener);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkIfAtBottom();
    });
  }

  void _checkIfAtBottom() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.maxScrollExtent <= 0 ||
        _scrollController.offset >=
            _scrollController.position.maxScrollExtent - 10) {
      if (!_isAtBottom) {
        setState(() {
          _isAtBottom = true;
        });
      }
    }
  }

  void _scrollListener() {
    _checkIfAtBottom();
  }

  @override
  void dispose() {
    _scrollController.removeListener(_scrollListener);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: context.colors.graniteEdge,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 24),
          // Header
          Row(
            children: [
              Icon(
                Icons.privacy_tip_outlined,
                color: context.colors.rustIron,
                size: 24,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  context.tr(ChaveTexto.comunidadePoliticaModalHeader),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              buildFeedbackButton(context, color: context.colors.ashGrey),
            ],
          ),
          const SizedBox(height: 24),
          // Scrollable Content
          Flexible(
            child: FutureBuilder<String>(
              future: DefaultAssetBundle.of(context).loadString(
                'legal/repo/public/docs/politica-de-privacidade.md',
              ),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  _checkIfAtBottom();
                });

                return SingleChildScrollView(
                  controller: _scrollController,
                  physics: const BouncingScrollPhysics(),
                  child: MarkdownBody(
                    data: snapshot.data!,
                    onTapLink: (text, href, title) {
                      if (href != null) launchURL(context, href);
                    },
                    styleSheet: MarkdownStyleSheet(
                      p: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 16,
                        height: 1.6,
                      ),
                      h1: TextStyle(
                        color: context.colors.rustIron,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
                      ),
                      h2: TextStyle(
                        color: context.colors.rustIron,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
                      ),
                      h3: TextStyle(
                        color: context.colors.rustIron,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
                      ),
                      strong: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                      blockSpacing: 16.0,
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          // Footer
          if (_isAtBottom) ...[
            Container(
              width: double.infinity,
              height: 1,
              color: context.colors.graniteEdge,
            ),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFF232323),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Text(
                  context.tr(ChaveTexto.comumFecharCaixaAlta),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
          ] else ...[
            Center(
              child: GestureDetector(
                onTap: () {
                  if (_scrollController.hasClients) {
                    _scrollController.animateTo(
                      _scrollController.position.maxScrollExtent,
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOut,
                    );
                  }
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Icon(
                    Icons.keyboard_arrow_down,
                    color: context.colors.rustIron.withValues(alpha: 0.5),
                    size: 32,
                  ),
                ),
              ),
            ),
          ],
          SizedBox(height: MediaQuery.of(context).padding.bottom),
        ],
      ),
    );
  }
}

/// Abre uma URL externa utilizando o modo padrão da plataforma ([LaunchMode.platformDefault]),
/// registrando telemetria de engajamento (`link_externo`) com a [origem] real do acionamento,
/// rebaixando recusas silenciosas do sistema operacional (`launched == false`) para
/// [AppLogger.logAviso] e reservando [AppLogger.logError] apenas para exceções inesperadas.
Future<bool> abrirLinkExterno(
  String url,
  String nomeServico, {
  required String origem,
}) async {
  TelemetryService.instance.logLinkExterno(
    url,
    origem,
    detalhe: url,
  );
  try {
    final launched = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.platformDefault,
    );
    if (!launched) {
      AppLogger.instance.logAviso(
        'Falha ao abrir link do $nomeServico ($url): recusado pelo sistema operacional.',
      );
      return false;
    }
    return true;
  } catch (e, stackTrace) {
    AppLogger.instance.logError(
      'Erro ao abrir link do $nomeServico ($url)',
      error: e,
      stackTrace: stackTrace,
    );
    return false;
  }
}

/// Aciona a abertura de um link externo da Comunidade e exibe um [SnackBar] informativo
/// contendo o endereço de destino caso o sistema operacional recuse ou falhe ao abri-lo.
Future<void> acionarLinkComunidade(
  BuildContext context, {
  required String url,
  required String nomeServico,
}) async {
  final abriu = await abrirLinkExterno(
    url,
    nomeServico,
    origem: 'comunidade',
  );
  if (!abriu && context.mounted) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text('${context.tr(ChaveTexto.comumErroAbrirLink)} ($url)'),
        ),
      );
  }
}
