// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:url_launcher/url_launcher.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import '../../utils/validador_caminho_confinado.dart';
import '../../widgets/provedor_imagem_aresta.dart';
import 'biblioteca_funcoes_comuns.dart';
import 'construtor_elemento_small.dart';
import 'sintaxe_tag_small.dart';

/// Um widget que renderiza conteúdo Markdown com suporte a imagens offline locais.
///
/// Ele resolve automaticamente caminhos de imagem relativos com o diretório
/// 'downloads' local do aplicativo.
class OfflineMarkdown extends StatefulWidget {
  /// A string markdown original a ser renderizada.
  final String data;
  final String cragId;

  const OfflineMarkdown({super.key, required this.data, required this.cragId});

  @override
  State<OfflineMarkdown> createState() => _OfflineMarkdownState();
}

class _OfflineMarkdownState extends State<OfflineMarkdown> {
  final Set<ImageProvider> _imageProviders = <ImageProvider>{};
  final Map<String, Future<ImageProvider?>> _futurosPorCaminho =
      <String, Future<ImageProvider?>>{};

  void _expurgarImagensEmMemoria() {
    for (final provider in _imageProviders) {
      provider.evict();
    }
    _imageProviders.clear();
    _futurosPorCaminho.clear();
  }

  @override
  void didUpdateWidget(OfflineMarkdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Condiciona o expurgo de imagens em memória à alteração real do conteúdo markdown
    // ou do identificador do pico, prevenindo invalidação desnecessária e repinturas
    // durante reconstruções de tela ou preservação de rolagem.
    if (widget.data != oldWidget.data || widget.cragId != oldWidget.cragId) {
      _expurgarImagensEmMemoria();
    }
  }

  @override
  void dispose() {
    _expurgarImagensEmMemoria();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    String markdownData = widget.data;

    return MarkdownBody(
          data: markdownData,
          extensionSet: md.ExtensionSet.gitHubFlavored,
          inlineSyntaxes: [SintaxeTagSmall()],
          builders: {'small': ConstrutorElementoSmall()},
          onTapLink: (text, href, title) async {
            if (href != null) {
              final uri = Uri.tryParse(href.trim());
              final esquema = uri?.scheme.toLowerCase();
              if (uri == null ||
                  !uri.hasAuthority ||
                  (esquema != 'https' && esquema != 'http')) {
                AppLogger.instance.logAviso(
                  '[OfflineMarkdown] Esquema de link externo bloqueado: $href',
                );
                return;
              }
              TelemetryService.instance.logLinkExterno(
                href,
                'markdown_offline',
              );
              try {
                await launchUrl(
                  uri,
                  mode: LaunchMode.externalApplication,
                );
              } catch (e, stackTrace) {
                AppLogger.instance.logError(
                  'abrir_link_markdown',
                  error: e,
                  stackTrace: stackTrace,
                );
              }
            }
          },
          imageBuilder: (Uri uri, String? title, String? alt) {
            final String path = Uri.decodeFull(uri.toString());
            final bool ehUrlHttp =
                path.startsWith('http://') || path.startsWith('https://');
            if (!ValidadorCaminhoConfinado.ehSlugPicoValido(widget.cragId)) {
              return const Icon(Icons.broken_image, color: Colors.grey);
            }
            if (!ehUrlHttp) {
              try {
                ValidadorCaminhoConfinado.normalizarCaminhoMidiaRelativo(path);
              } on ExcecaoCaminhoNaoConfinado {
                return const Icon(Icons.broken_image, color: Colors.grey);
              }
            }

            Widget buildZoomableImage(ImageProvider provider) {
              _imageProviders.add(provider);
              final imageWidget = Image(
                image: provider,
                errorBuilder: (context, error, stackTrace) => const Icon(
                  Icons.broken_image,
                  size: 50,
                  color: Colors.grey,
                ),
              );

              return GestureDetector(
                onTap: () {
                  showDialog(
                    context: context,
                    useSafeArea: false,
                    builder: (context) => Scaffold(
                      backgroundColor: Colors.black,
                      body: Stack(
                        children: [
                          Positioned.fill(
                            child: InteractiveViewer(
                              maxScale: 5.0,
                              child: Image(
                                image: imageWidget.image,
                                fit: BoxFit.contain,
                                errorBuilder: imageWidget.errorBuilder,
                              ),
                            ),
                          ),
                          Positioned(
                            top: MediaQuery.of(context).padding.top + 10,
                            right: 10,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                buildFeedbackButton(
                                  context,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 8),
                                IconButton(
                                  icon: const Icon(
                                    Icons.close,
                                    color: Colors.white,
                                    size: 30,
                                  ),
                                  onPressed: () => Navigator.of(context).pop(),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
                child: imageWidget,
              );
            }

            final chaveCache = '${widget.cragId}::$path';
            final futuroImagem = _futurosPorCaminho.putIfAbsent(
              chaveCache,
              () => ProvedorImagemAresta.resolver(
                picoId: widget.cragId,
                caminho: path,
              ),
            );

            return FutureBuilder<ImageProvider?>(
              future: futuroImagem,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const SizedBox(
                    height: 100,
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (snapshot.hasData && snapshot.data != null) {
                  return buildZoomableImage(snapshot.data!);
                }
                return const Icon(Icons.broken_image, color: Colors.grey);
              },
            );
          },
          styleSheet: MarkdownStyleSheet(
            p: TextStyle(color: fishBone.withValues(alpha: 0.8), fontSize: 16),
            h1: TextStyle(
              color: fishBone,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
            h2: TextStyle(
              color: fishBone,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
            h3: TextStyle(
              color: fishBone,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
            blockquoteDecoration: const BoxDecoration(),
            codeblockDecoration: const BoxDecoration(),
            horizontalRuleDecoration: const BoxDecoration(),
            tableBorder: TableBorder.all(color: Colors.transparent, width: 0),
          ),
        );
  }
}
