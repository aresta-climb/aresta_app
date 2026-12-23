// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import '../idioma/controlador_idioma_app.dart';
import '../i18n/generated/strings.g.dart';
import '../theme/cores_app.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/view/function_library/biblioteca_funcoes_comuns.dart';
import 'package:frontend/constants/legal_version.g.dart';
import 'package:frontend/widgets/navegacao/botao_voltar_com_retorno_inicio.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Formata a data ISO (`YYYY-MM-DD`) por extenso no idioma ativo do aplicativo.
String formatLegalDate(String isoDate) =>
    ControladorIdiomaApp.formatarDataExtensoLegal(isoDate);

class TermsOfUsePage extends StatefulWidget {
  final VoidCallback onAccepted;
  final bool isUpdatingTerms;
  final AssetBundle? assetBundle;
  final bool showAcceptButton;

  const TermsOfUsePage({
    super.key,
    required this.onAccepted,
    this.isUpdatingTerms = false,
    this.assetBundle,
    this.showAcceptButton = true,
  });

  @override
  State<TermsOfUsePage> createState() => _TermsOfUsePageState();
}

class _TermsOfUsePageState extends State<TermsOfUsePage> {
  bool _isChecked = false;
  bool _loadFailed = false;
  String? _termsMarkdown;
  final ValueNotifier<String?> _privacyNotifier = ValueNotifier<String?>(null);
  String? _acceptedTimestamp;
  int _geracaoCarga = 0;

  @override
  void initState() {
    super.initState();
    ControladorIdiomaApp.instancia.notificadorIdioma.addListener(
      _aoMudarIdioma,
    );
    _loadDocuments();
  }

  @override
  void dispose() {
    ControladorIdiomaApp.instancia.notificadorIdioma.removeListener(
      _aoMudarIdioma,
    );
    _privacyNotifier.dispose();
    super.dispose();
  }

  void _aoMudarIdioma() {
    _loadDocuments();
  }

  Future<void> _loadDocuments() async {
    final geracao = ++_geracaoCarga;
    final idioma = ControladorIdiomaApp.instancia.idiomaAtual;
    try {
      final bundle = widget.assetBundle ?? DefaultAssetBundle.of(context);

      String? timestampAceite = _acceptedTimestamp;
      if (!widget.showAcceptButton && timestampAceite == null) {
        final prefs = await SharedPreferences.getInstance();
        timestampAceite = prefs.getString('accepted_legal_timestamp');
      }

      final prefixo = idioma == IdiomaApp.portugues
          ? 'legal/repo/public/docs'
          : 'legal/repo/public/docs/${idioma.codigoIso}';
      final terms = await bundle.loadString('$prefixo/termos-de-uso.md');
      final privacy = await bundle.loadString(
        '$prefixo/politica-de-privacidade.md',
      );
      if (!mounted || geracao != _geracaoCarga) return;
      setState(() {
        _acceptedTimestamp = timestampAceite;
        _loadFailed = false;
        _termsMarkdown = terms;
      });
      _privacyNotifier.value = privacy;
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        'carregar_documentos_legais',
        error: e,
        stackTrace: stackTrace,
      );
      if (!mounted || geracao != _geracaoCarga) return;
      setState(() {
        _loadFailed = true;
        _termsMarkdown = t.legal.erroTermos;
      });
      _privacyNotifier.value = t.legal.erroPolitica;
    }
  }

  Future<void> _onTapLink(String text, String? href, String title) async {
    if (href != null) {
      if (href == '#privacy-policy' ||
          href.toUpperCase().contains('PRIVACIDADE')) {
        _showPrivacyPolicy();
        return;
      }

      TelemetryService.instance.logLinkExterno(href, 'termos_uso');
      final url = Uri.parse(href);
      try {
        final launched = await launchUrl(url, mode: LaunchMode.platformDefault);
        if (!launched) {
          await launchUrl(url, mode: LaunchMode.externalApplication);
        }
      } catch (e, stackTrace) {
        AppLogger.instance.logError(
          'abrir_link_termos',
          error: e,
          stackTrace: stackTrace,
        );
      }
    }
  }

  MarkdownStyleSheet _getSharedMarkdownStyle() {
    return MarkdownStyleSheet(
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
      strong: const TextStyle(fontWeight: FontWeight.w700, color: Colors.white),
      blockSpacing: 16.0,
    );
  }

  void _showPrivacyPolicy() {
    TelemetryService.instance.logAcaoConfiguracoes(
      'abrir_politica_privacidade',
    );
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) {
        return ListenableBuilder(
          listenable: Listenable.merge([
            ControladorIdiomaApp.instancia.notificadorIdioma,
            _privacyNotifier,
          ]),
          builder: (context, _) {
            final privacyTexto = _loadFailed
                ? context.textos.legal.erroPolitica
                : _privacyNotifier.value;
            return Scaffold(
              appBar: AppBar(
                title: Text(
                  context.textos.legal.politicaTitulo,
                  style: const TextStyle(fontSize: 16),
                ),
                leading: IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
                actions: [buildFeedbackButton(context)],
              ),
              body: SingleChildScrollView(
                padding: EdgeInsetsDirectional.fromSTEB(
                  16.0,
                  16.0,
                  16.0,
                  MediaQuery.paddingOf(context).bottom > 0
                      ? MediaQuery.paddingOf(context).bottom + 16.0
                      : 32.0,
                ),
                child: privacyTexto != null
                    ? MarkdownBody(
                        data: privacyTexto,
                        onTapLink: _onTapLink,
                        styleSheet: _getSharedMarkdownStyle(),
                      )
                    : const Center(child: CircularProgressIndicator()),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildUpdateBanner(BuildContext context) {
    if (!widget.isUpdatingTerms) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16.0),
      padding: const EdgeInsets.all(12.0),
      decoration: BoxDecoration(
        color: context.colors.dryMoss,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            context.textos.legal.bannerAtualizacao,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: context.colors.chalkWhite,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            context.textos.legal.dataAtualizacao(data: formatLegalDate(kLegalLastUpdatedDate)),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: context.colors.chalkWhite.withValues(alpha: 0.8),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAcceptedBanner(BuildContext context) {
    if (widget.showAcceptButton || _acceptedTimestamp == null) {
      return const SizedBox.shrink();
    }

    final dateTime = DateTime.tryParse(_acceptedTimestamp!);
    if (dateTime == null) return const SizedBox.shrink();

    final dateStr = formatLegalDate(_acceptedTimestamp!.substring(0, 10));
    final timeStr =
        '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16.0),
      padding: const EdgeInsets.all(12.0),
      decoration: BoxDecoration(
        color: Theme.of(
          context,
        ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Row(
        children: [
          Icon(
            Icons.check_circle,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              context.textos.legal.aceitoEm(data: dateStr, hora: timeStr),
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSeletorIdiomaCompacto(
    BuildContext context,
    IdiomaApp idiomaAtual,
  ) {
    final cores = context.colors;
    return PopupMenuButton<IdiomaApp>(
      key: const Key('seletor_idioma_termos'),
      tooltip: context.textos.legal.selecionarIdiomaTooltip,
      initialValue: idiomaAtual,
      onSelected: (novoIdioma) {
        HapticFeedback.selectionClick();
        ControladorIdiomaApp.instancia.definirIdioma(novoIdioma);
      },
      itemBuilder: (context) => [
        for (final opcao in IdiomaApp.values)
          PopupMenuItem<IdiomaApp>(
            key: Key('item_idioma_termos_${opcao.codigoIso}'),
            value: opcao,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (opcao == idiomaAtual)
                  Icon(Icons.check_rounded, size: 16, color: cores.rustIron)
                else
                  const SizedBox(width: 16),
                const SizedBox(width: 8),
                Text(
                  opcao.rotuloSeletor,
                  style: TextStyle(
                    fontWeight: opcao == idiomaAtual
                        ? FontWeight.w700
                        : FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.language_rounded, size: 18),
            const SizedBox(width: 4),
            Text(
              idiomaAtual.siglaIso,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<IdiomaApp>(
      valueListenable: ControladorIdiomaApp.instancia.notificadorIdioma,
      builder: (context, idiomaAtual, _) {
        final termsTexto = _loadFailed
            ? context.textos.legal.erroTermos
            : _termsMarkdown;
        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: Text(
              context.textos.legal.termosTitulo,
              style: const TextStyle(fontSize: 16),
            ),
            leading: widget.showAcceptButton
                ? null
                : BotaoVoltarComRetornoInicio(
                    aoVoltar: () => Navigator.pop(context),
                  ),
            actions: [
              _buildSeletorIdiomaCompacto(context, idiomaAtual),
              if (!widget.showAcceptButton) buildFeedbackButton(context),
            ],
          ),
          body: SafeArea(
            child: termsTexto == null
                ? const Center(child: CircularProgressIndicator())
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildUpdateBanner(context),
                        _buildAcceptedBanner(context),
                        MarkdownBody(
                          data: termsTexto,
                          onTapLink: _onTapLink,
                          styleSheet: _getSharedMarkdownStyle(),
                        ),
                        const SizedBox(height: 16),
                        if (widget.showAcceptButton)
                          Column(
                            children: [
                              CheckboxListTile(
                                title: Text(
                                  context.textos.legal.concordoCheckbox,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.white,
                                  ),
                                ),
                                value: _isChecked,
                                onChanged: (bool? value) {
                                  setState(() {
                                    _isChecked = value ?? false;
                                  });
                                },
                                controlAffinity:
                                    ListTileControlAffinity.leading,
                                contentPadding: EdgeInsets.zero,
                                activeColor: AppColors.brandColor,
                                checkColor: Colors.white,
                              ),
                              const SizedBox(height: 16),
                              SizedBox(
                                width: double.infinity,
                                height: 50,
                                child: FilledButton(
                                  onPressed: _isChecked
                                      ? () {
                                          TelemetryService.instance
                                              .logAcaoConfiguracoes(
                                                'aceitar_termos_uso',
                                              );
                                          widget.onAccepted();
                                        }
                                      : null,
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppColors.brandColor,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  child: Text(
                                    context.textos.legal.aceitarContinuar,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ],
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
