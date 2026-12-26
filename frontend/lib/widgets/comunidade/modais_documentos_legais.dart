// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import '../../i18n/generated/strings.g.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../theme/cores_app.dart';
import '../../view/function_library/biblioteca_funcoes_comuns.dart';
import '../../view/view_models/telemetria_ui_view_model.dart';

/// Abre uma URL externa a partir dos documentos legais, exibindo [SnackBar] de erro caso o SO recuse.
Future<void> launchURL(BuildContext context, String url) async {
  final abriu = await TelemetriaUiViewModel.abrirUrlComFallbackExterno(url);
  if (!abriu && context.mounted) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(t.comum.erroAbrirLink)));
  }
}

/// Exibe os Termos de Uso e Privacidade em um bottom sheet modal no `Navigator` raiz.
void showTermsBottomSheet(BuildContext context) {
  TelemetriaUiViewModel.registrarEventoComunidade(
    'abrir_termos_uso',
    acao: 'abrir_termos_uso',
  );
  showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: context.colors.deepBasalt,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => const ModalDocumentoLegalMarkdown(
      caminhoAsset: 'legal/repo/public/docs/termos-de-uso.md',
      iconeCabecalho: Icons.gpp_maybe_outlined,
      ehTermosDeUso: true,
    ),
  );
}

/// Exibe a Política de Privacidade em um bottom sheet modal no `Navigator` raiz.
void showPrivacyPolicyBottomSheet(BuildContext context) {
  TelemetriaUiViewModel.registrarEventoComunidade(
    'abrir_politica_privacidade',
    acao: 'abrir_politica_privacidade',
  );
  showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: context.colors.deepBasalt,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => const ModalDocumentoLegalMarkdown(
      caminhoAsset: 'legal/repo/public/docs/politica-de-privacidade.md',
      iconeCabecalho: Icons.privacy_tip_outlined,
      ehTermosDeUso: false,
    ),
  );
}

/// Conteúdo rolável unificado (Dumb UI) dos modais de Termos de Uso e Política de Privacidade,
/// com seta de avanço rápido enquanto não atinge o rodapé e botão de fechamento ao final da leitura.
class ModalDocumentoLegalMarkdown extends StatefulWidget {
  final String caminhoAsset;
  final IconData iconeCabecalho;
  final bool ehTermosDeUso;

  const ModalDocumentoLegalMarkdown({
    super.key,
    required this.caminhoAsset,
    required this.iconeCabecalho,
    required this.ehTermosDeUso,
  });

  @override
  State<ModalDocumentoLegalMarkdown> createState() =>
      _ModalDocumentoLegalMarkdownState();
}

class _ModalDocumentoLegalMarkdownState
    extends State<ModalDocumentoLegalMarkdown> {
  final ScrollController _scrollController = ScrollController();
  bool _isAtBottom = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_checkIfAtBottom);
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkIfAtBottom());
  }

  void _checkIfAtBottom() {
    if (!mounted || !_scrollController.hasClients) return;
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

  @override
  void dispose() {
    _scrollController.removeListener(_checkIfAtBottom);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final titulo = widget.ehTermosDeUso
        ? context.textos.comunidade.termosModalHeader
        : context.textos.comunidade.politicaModalHeader;

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(24, 16, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
          Row(
            children: [
              Icon(
                widget.iconeCabecalho,
                color: context.colors.rustIron,
                size: 24,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  titulo,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              buildFeedbackButton(context, color: context.colors.ashGrey),
            ],
          ),
          const SizedBox(height: 24),
          Flexible(
            child: FutureBuilder<String>(
              future: DefaultAssetBundle.of(
                context,
              ).loadString(widget.caminhoAsset),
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
                      if (href == null) return;
                      if (widget.ehTermosDeUso &&
                          href.toUpperCase().contains('PRIVACIDADE')) {
                        showPrivacyPolicyBottomSheet(context);
                      } else {
                        launchURL(context, href);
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
                      ),
                      h2: TextStyle(
                        color: context.colors.rustIron,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                      h3: TextStyle(
                        color: context.colors.rustIron,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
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
                  context.textos.comum.fecharCaixaAlta,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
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
