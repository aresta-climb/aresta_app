// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../../aresta_api/proto/generated/croqui.pb.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../theme/cores_app.dart';
import '../view_models/card_croqui_view_model.dart';
import '../view_models/meus_croquis_view_model.dart';
import '../view_models/resolvedor_midia_view_model.dart';

/// Card interativo para exibição de um croqui baixado na tela *Meus Croquis*
/// a partir de [CardCroquiViewModel] (Dumb UI / PMA-0063).
///
/// Suporta selo de tamanho pré-computado (omitido quando `null`), modo de seleção
/// múltipla com entrada por *long-press* e bloqueio integral durante downloads ativos.
class OfflineCragCard extends StatelessWidget {
  final CardCroquiViewModel dados;
  final VoidCallback onAbrir;
  final VoidCallback onExcluir;
  final bool modoSelecao;
  final bool selecionado;
  final bool emDownloadAtivo;
  final VoidCallback? onAlternarSelecao;
  final VoidCallback? onLongPressSelecionar;

  const OfflineCragCard({
    super.key,
    required this.dados,
    required this.onAbrir,
    required this.onExcluir,
    this.modoSelecao = false,
    this.selecionado = false,
    this.emDownloadAtivo = false,
    this.onAlternarSelecao,
    this.onLongPressSelecionar,
  });

  /// Construtor de conveniência que recebe diretamente a entidade [Croqui] e mapeia para [CardCroquiViewModel].
  factory OfflineCragCard.deCroqui({
    Key? key,
    required Croqui crag,
    required VoidCallback onAbrir,
    required VoidCallback onExcluir,
  }) {
    return OfflineCragCard(
      key: key,
      dados: mapearCroquiParaCard(crag),
      onAbrir: onAbrir,
      onExcluir: onExcluir,
    );
  }

  Widget _construirCapaPadraoAresta() {
    return Container(
      width: 60,
      height: 60,
      color: Colors.black,
      child: Image.asset(
        'assets/logo_in_app.jpg',
        fit: BoxFit.contain,
        width: 60,
        height: 60,
      ),
    );
  }

  Widget _construirImagemIndisponivel(BuildContext context) {
    return Container(
      width: 60,
      height: 60,
      color: context.colors.graniteEdge,
      child: const Center(
        child: Icon(Icons.broken_image, color: Colors.grey, size: 24),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;
    final String id = dados.id;
    final String nome = dados.titulo;
    final String local = dados.localizacao;
    final String statsText = dados.textoEstatisticas;
    final String? tamanho = dados.tamanhoFormatado;
    final bool podeInteragirSelecao = !emDownloadAtivo;

    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 16),
      child: Material(
        color: cores.caveShadow,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          key: Key('card_meus_croquis_$id'),
          borderRadius: BorderRadius.circular(16),
          onTap: modoSelecao && podeInteragirSelecao ? onAlternarSelecao : null,
          onLongPress: !modoSelecao && podeInteragirSelecao
              ? onLongPressSelecionar
              : null,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: modoSelecao && selecionado
                    ? const Color(0xFFC04F34)
                    : Colors.transparent,
                width: 1.5,
              ),
            ),
            padding: const EdgeInsetsDirectional.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (modoSelecao) ...[
                      Padding(
                        padding: const EdgeInsetsDirectional.only(
                          end: 10,
                          top: 8,
                        ),
                        child: SizedBox(
                          width: 24,
                          height: 24,
                          child: Checkbox(
                            key: Key('checkbox_selecao_croqui_$id'),
                            value: selecionado,
                            activeColor: const Color(0xFFC04F34),
                            onChanged: podeInteragirSelecao
                                ? (_) => onAlternarSelecao?.call()
                                : null,
                          ),
                        ),
                      ),
                    ],
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        width: 60,
                        height: 60,
                        color: cores.graniteEdge,
                        child: dados.caminhoMiniatura.trim().isEmpty
                            ? _construirCapaPadraoAresta()
                            : FutureBuilder<ImageProvider?>(
                                future: ResolvedorMidiaViewModel.resolver(
                                  picoId: id,
                                  caminho: dados.caminhoMiniatura,
                                  checksumSha256: dados.checksumSha256,
                                  larguraAlvo: 300,
                                ),
                                builder: (context, snapshot) {
                                  if (snapshot.connectionState ==
                                      ConnectionState.waiting) {
                                    return Container(
                                      width: 60,
                                      height: 60,
                                      color: cores.graniteEdge,
                                    );
                                  }
                                  if (snapshot.hasData &&
                                      snapshot.data != null) {
                                    return Image(
                                      image: snapshot.data!,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) =>
                                          _construirImagemIndisponivel(context),
                                    );
                                  }
                                  return _construirImagemIndisponivel(context);
                                },
                              ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            nome,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            local,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: cores.dryMoss,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            statsText,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: cores.ashGrey,
                              fontSize: 12,
                            ),
                          ),
                          if (tamanho != null || emDownloadAtivo) ...[
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                if (tamanho != null)
                                  Container(
                                    key: Key('selo_tamanho_croqui_$id'),
                                    padding:
                                        const EdgeInsetsDirectional.fromSTEB(
                                          8,
                                          3,
                                          8,
                                          3,
                                        ),
                                    decoration: BoxDecoration(
                                      color: cores.deepBasalt,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: cores.graniteEdge,
                                      ),
                                    ),
                                    child: Text(
                                      tamanho,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: cores.chalkWhite,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                if (emDownloadAtivo)
                                  Container(
                                    key: Key('selo_download_ativo_croqui_$id'),
                                    padding:
                                        const EdgeInsetsDirectional.fromSTEB(
                                          8,
                                          3,
                                          8,
                                          3,
                                        ),
                                    decoration: BoxDecoration(
                                      color: cores.deepBasalt,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: cores.dryMoss),
                                    ),
                                    child: Text(
                                      context
                                          .textos
                                          .meus_croquis
                                          .croquiEmDownloadBloqueado,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: cores.dryMoss,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                if (!modoSelecao) ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: onAbrir,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFC04F34),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsetsDirectional.fromSTEB(
                              12,
                              14,
                              12,
                              14,
                            ),
                            elevation: 0,
                          ),
                          child: Text(
                            context.textos.meus_croquis.croquisAbrirOffline,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      _buildIconButton(
                        context,
                        buttonKey: Key('btn_excluir_individual_croqui_$id'),
                        icon: Icons.delete_outline,
                        onPressed: emDownloadAtivo ? null : onExcluir,
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIconButton(
    BuildContext context, {
    required Key buttonKey,
    required IconData icon,
    required VoidCallback? onPressed,
  }) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: Colors.transparent,
        border: Border.all(color: context.colors.graniteEdge),
        borderRadius: BorderRadius.circular(12),
      ),
      child: IconButton(
        key: buttonKey,
        icon: Icon(
          icon,
          color: onPressed == null
              ? context.colors.graniteEdge
              : context.colors.ashGrey,
          size: 20,
        ),
        onPressed: onPressed,
      ),
    );
  }
}

/// Exibe o diálogo de confirmação de exclusão individual do guia offline [nome]
/// sobre o navegador raiz (`useRootNavigator: true`).
Future<bool> exibirDialogoConfirmarExclusaoCroqui(
  BuildContext context,
  String nome,
) async {
  final cores = context.colors;
  final confirmou = await showDialog<bool>(
    context: context,
    useRootNavigator: true,
    builder: (ctx) => AlertDialog(
      backgroundColor: cores.caveShadow,
      title: Text(
        ctx.textos.meus_croquis.croquisExcluirTitulo,
        style: const TextStyle(color: Colors.white),
      ),
      content: Text(
        ctx.textos.meus_croquis.croquisExcluirPergunta(nome: nome),
        style: TextStyle(color: cores.ashGrey),
      ),
      actions: [
        TextButton(
          key: const Key('btn_cancelar_exclusao_croqui'),
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(
            ctx.textos.comum.cancelarCaixaAlta,
            style: TextStyle(color: cores.ashGrey),
          ),
        ),
        TextButton(
          key: const Key('btn_confirmar_exclusao_croqui'),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(
            ctx.textos.comum.excluirCaixaAlta,
            style: const TextStyle(color: Colors.red),
          ),
        ),
      ],
    ),
  );
  return confirmou == true;
}

/// Exibe o diálogo modal de confirmação da exclusão em lote de [quantidade] guias
/// sobre o navegador raiz (`useRootNavigator: true`).
Future<bool> exibirDialogoConfirmarExclusaoLoteCroquis(
  BuildContext context, {
  required int quantidade,
  String? tamanhoFormatado,
}) async {
  final cores = context.colors;
  final confirmou = await showDialog<bool>(
    context: context,
    useRootNavigator: true,
    builder: (ctx) {
      final textos = ctx.textos.meus_croquis;
      final pergunta = tamanhoFormatado != null
          ? textos.excluirLoteDialogoPerguntaComTamanho(
              qtd: quantidade,
              tamanho: tamanhoFormatado,
            )
          : textos.excluirLoteDialogoPerguntaSemTamanho(qtd: quantidade);
      return AlertDialog(
        backgroundColor: cores.caveShadow,
        title: Text(
          textos.excluirLoteDialogoTitulo,
          style: const TextStyle(color: Colors.white),
        ),
        content: Text(pergunta, style: TextStyle(color: cores.ashGrey)),
        actions: [
          TextButton(
            key: const Key('btn_cancelar_exclusao_lote_croquis'),
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              ctx.textos.comum.cancelarCaixaAlta,
              style: TextStyle(color: cores.ashGrey),
            ),
          ),
          TextButton(
            key: const Key('btn_confirmar_exclusao_lote_croquis'),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              ctx.textos.comum.excluirCaixaAlta,
              style: const TextStyle(color: Colors.red),
            ),
          ),
        ],
      );
    },
  );
  return confirmou == true;
}

/// Exibe o resultado da exclusão local individual de um guia offline em um [SnackBar].
void exibirResultadoExclusaoCroqui(
  BuildContext context, {
  required bool sucesso,
}) {
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        content: Text(
          sucesso
              ? context.textos.meus_croquis.croquisExcluidoToast
              : context.textos.meus_croquis.croquisErroExcluirToast,
        ),
        backgroundColor: sucesso
            ? context.colors.dryMoss
            : Theme.of(context).colorScheme.error,
      ),
    );
}

/// Exibe o feedback consolidado de uma exclusão em lote a partir de [ResultadoLimpezaLoteViewModel].
void exibirResultadoExclusaoLoteCroquis(
  BuildContext context,
  ResultadoLimpezaLoteViewModel resultado,
) {
  final textos = context.textos.meus_croquis;
  final erroCor = Theme.of(context).colorScheme.error;
  final sucessoCor = context.colors.dryMoss;

  final String mensagem;
  final Color corFundo;

  if (resultado.quantidadeFalhas > 0) {
    corFundo = erroCor;
    mensagem = resultado.quantidadeExcluida == 0
        ? textos.croquisErroExcluirToast
        : textos.excluirLoteFalhaParcialToast(
            falhas: resultado.quantidadeFalhas,
          );
  } else {
    corFundo = sucessoCor;
    final tamanho = resultado.bytesEfetivamenteLiberadosFormatado;
    mensagem = tamanho != null
        ? textos.excluirLoteSucessoComTamanhoToast(
            qtd: resultado.quantidadeExcluida,
            tamanho: tamanho,
          )
        : textos.excluirLoteSucessoSemTamanhoToast(
            qtd: resultado.quantidadeExcluida,
          );
  }

  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(content: Text(mensagem), backgroundColor: corFundo),
    );
}
