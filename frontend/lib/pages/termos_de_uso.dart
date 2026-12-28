// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import '../constants/legal_version.g.dart';
import '../idioma/controlador_idioma_app.dart';
import '../theme/cores_app.dart';
import '../view/function_library/biblioteca_funcoes_comuns.dart';
import '../view/view_models/termos_de_uso_view_model.dart';
import '../widgets/navegacao/botao_voltar_com_retorno_inicio.dart';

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
  final TermosDeUsoViewModel _viewModel = TermosDeUsoViewModel();
  bool _carregamentoInicialDisparado = false;

  @override
  void initState() {
    super.initState();
    ControladorIdiomaApp.instancia.notificadorIdioma.addListener(
      _aoMudarIdioma,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_carregamentoInicialDisparado) {
      _carregamentoInicialDisparado = true;
      unawaited(_dispararCarregamentoDocumentos());
    }
  }

  @override
  void dispose() {
    ControladorIdiomaApp.instancia.notificadorIdioma.removeListener(
      _aoMudarIdioma,
    );
    _viewModel.dispose();
    super.dispose();
  }

  void _aoMudarIdioma() {
    if (!mounted) return;
    unawaited(_dispararCarregamentoDocumentos());
  }

  Future<void> _dispararCarregamentoDocumentos() {
    final bundle = widget.assetBundle ?? DefaultAssetBundle.of(context);
    return _viewModel.carregarDocumentos(
      bundle: bundle,
      exibirBotaoAceite: widget.showAcceptButton,
    );
  }

  Future<void> _onTapLink(String text, String? href, String title) async {
    final abrirPolitica = await _viewModel.processarToqueLink(href);
    if (abrirPolitica && mounted) {
      _showPrivacyPolicy();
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
    _viewModel.registrarAberturaPoliticaPrivacidade();
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (modalContext) {
        return ListenableBuilder(
          listenable: Listenable.merge([
            ControladorIdiomaApp.instancia.notificadorIdioma,
            _viewModel,
          ]),
          builder: (sheetContext, _) {
            final privacyTexto = _viewModel.politicaMarkdown;
            return Scaffold(
              appBar: AppBar(
                title: Text(
                  sheetContext.textos.legal.politicaTitulo,
                  style: const TextStyle(fontSize: 16),
                ),
                leading: IconButton(
                  key: const Key('btn_fechar_politica_termos'),
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  tooltip: sheetContext.textos.comum.fechar,
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(sheetContext),
                ),
                actions: [
                  buildFeedbackButton(
                    sheetContext,
                    forcarModoNeutroApp: true,
                  ),
                ],
              ),
              body: SingleChildScrollView(
                padding: EdgeInsetsDirectional.fromSTEB(
                  16.0,
                  16.0,
                  16.0,
                  MediaQuery.paddingOf(sheetContext).bottom > 0
                      ? MediaQuery.paddingOf(sheetContext).bottom + 16.0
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
            context.textos.legal.dataAtualizacao(
              data: formatLegalDate(kLegalLastUpdatedDate),
            ),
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
    final carimbo = _viewModel.carimboAceite;
    if (widget.showAcceptButton || carimbo == null) {
      return const SizedBox.shrink();
    }

    final dateTime = DateTime.tryParse(carimbo);
    if (dateTime == null) return const SizedBox.shrink();

    final dateStr = formatLegalDate(carimbo.substring(0, 10));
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
    return ListenableBuilder(
      listenable: Listenable.merge([
        ControladorIdiomaApp.instancia.notificadorIdioma,
        _viewModel,
      ]),
      builder: (context, _) {
        final idiomaAtual = ControladorIdiomaApp.instancia.idiomaAtual;
        final termsTexto = _viewModel.termosMarkdown;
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
                                key: const Key('checkbox_aceite_termos'),
                                title: Text(
                                  context.textos.legal.concordoCheckbox,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.white,
                                  ),
                                ),
                                value: _viewModel.aceitoMarcado,
                                onChanged: (bool? value) =>
                                    _viewModel.definirAceitoMarcado(
                                      value ?? false,
                                    ),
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
                                  key: const Key('btn_aceitar_termos'),
                                  onPressed: _viewModel.aceitoMarcado
                                      ? () {
                                          _viewModel.registrarAceiteTermos();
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
