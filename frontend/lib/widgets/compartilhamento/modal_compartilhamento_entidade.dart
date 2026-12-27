// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../../data/modelos/dados_cartao_compartilhamento.dart';
import '../../i18n/generated/strings.g.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../theme/cores_app.dart';
import '../../view/view_models/compartilhamento_entidade_view_model.dart';
import '../bottom_sheets/cabecalho_modal_aresta.dart';
import '../via/snackbar_flutuante_seguro.dart';
import 'cartao_compartilhamento_aresta.dart';

/// Abre o BottomSheet unificado de compartilhamento com pré-visualização ao vivo do cartão
/// editorial e escolha explícita entre **Imagem (Stories)** e **Link Rápido (WhatsApp)**.
Future<void> exibirModalCompartilhamentoEntidade(
  BuildContext context, {
  required DadosCartaoCompartilhamento dados,
  Object? servicoCompartilhamento,
  FuncaoCapturaCartaoPng? capturadorCartao,
  ImageProvider? imageProviderOverride,
  double recuoExtraSnackBar = 0.0,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => ModalCompartilhamentoEntidade(
      dados: dados,
      servicoCompartilhamento: servicoCompartilhamento,
      capturadorCartao: capturadorCartao,
      imageProviderOverride: imageProviderOverride,
      recuoExtraSnackBar: recuoExtraSnackBar,
    ),
  );
}

/// Folha modal (BottomSheet) declarativa com pré-visualização do [CartaoCompartilhamentoAresta]
/// e botões de ação para exportação PNG (`image/png`) ou link clicável (`text/plain`).
class ModalCompartilhamentoEntidade extends StatefulWidget {
  /// Metadados unificados da entidade compartilhada.
  final DadosCartaoCompartilhamento dados;

  /// Instância opcional do serviço de compartilhamento para injeção em testes.
  final Object? servicoCompartilhamento;

  /// Capturador opcional de bytes PNG para injeção em testes.
  final FuncaoCapturaCartaoPng? capturadorCartao;

  /// Provedor de imagem opcional encaminhado ao cartão de pré-visualização.
  final ImageProvider? imageProviderOverride;

  /// Folga extra inferior preservada ao exibir o toast de link copiado sobre docks fixos.
  final double recuoExtraSnackBar;

  /// Cria uma instância de [ModalCompartilhamentoEntidade].
  const ModalCompartilhamentoEntidade({
    super.key,
    required this.dados,
    this.servicoCompartilhamento,
    this.capturadorCartao,
    this.imageProviderOverride,
    this.recuoExtraSnackBar = 0.0,
  });

  @override
  State<ModalCompartilhamentoEntidade> createState() =>
      _ModalCompartilhamentoEntidadeState();
}

class _ModalCompartilhamentoEntidadeState
    extends State<ModalCompartilhamentoEntidade> {
  final GlobalKey _chaveRepaint = GlobalKey();
  late final CompartilhamentoEntidadeViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = CompartilhamentoEntidadeViewModel(
      dados: widget.dados,
      servicoCompartilhamento: widget.servicoCompartilhamento,
      capturadorCartao: widget.capturadorCartao,
    );
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _compartilharImagemStories(BuildContext context) async {
    final navegador = Navigator.of(context);
    final despachanteSnack = capturarDespachanteSnackBarSeguro(
      context,
      recuoExtraInferior: widget.recuoExtraSnackBar,
    );
    final bytesPng = await _viewModel.capturarBytesParaStories(_chaveRepaint);
    if (bytesPng == null) return;
    if (mounted) {
      navegador.pop();
    }
    await _viewModel.concluirEnvioImagemStories(bytesPng);
    despachanteSnack.exibir(
      texto: t.compartilhamento.linkCopiadoParaStoriesToast,
      duracao: const Duration(seconds: 4),
    );
  }

  Future<void> _compartilharLinkRapido(BuildContext context) async {
    if (_viewModel.processando) return;
    Navigator.of(context).pop();
    await _viewModel.compartilharLinkRapido();
  }

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;

    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        final processando = _viewModel.processando;
        return Container(
          decoration: BoxDecoration(
            color: cores.deepBasalt,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border.all(color: cores.graniteEdge),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CabecalhoModalAresta(
                  titulo: context.textos.compartilhamento.modalTitulo,
                  subtitulo: context.textos.compartilhamento.modalSubtitulo,
                  chaveBotaoFechar:
                      const Key('btn_fechar_modal_compartilhamento'),
                  padding:
                      const EdgeInsetsDirectional.fromSTEB(20, 14, 12, 6),
                  estiloTitulo: TextStyle(
                    color: cores.chalkWhite,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Flexible(
                  child: SingleChildScrollView(
                    padding:
                        const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.sizeOf(context).height * 0.46,
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: RepaintBoundary(
                          key: _chaveRepaint,
                          child: CartaoCompartilhamentoAresta(
                            dados: widget.dados,
                            imageProviderOverride: widget.imageProviderOverride,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  ElevatedButton.icon(
                    key: const Key('btn_compartilhar_imagem_stories'),
                    onPressed: processando
                        ? null
                        : () => _compartilharImagemStories(context),
                    icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                    label: Text(
                      context.textos.compartilhamento.btnImagemStories,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.brandColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        vertical: 14,
                        horizontal: 16,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    key: const Key('btn_compartilhar_link_rapido'),
                    onPressed: processando
                        ? null
                        : () => _compartilharLinkRapido(context),
                    icon: Icon(
                      Icons.link_rounded,
                      size: 18,
                      color: cores.chalkWhite,
                    ),
                    label: Text(
                      context.textos.compartilhamento.btnLinkRapido,
                      style: TextStyle(
                        color: cores.chalkWhite,
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: cores.graniteEdge),
                      padding: const EdgeInsets.symmetric(
                        vertical: 13,
                        horizontal: 16,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ],
              ),
            ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
