// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../theme/cores_app.dart';

/// Cabeçalho declarativo compartilhado (Dumb UI) para painéis modais deslizantes do Aresta.
///
/// Deve ser posicionado fora da área interna de rolagem (`SingleChildScrollView` / `ListView`)
/// para garantir que a alça superior, o título e o botão explícito de voltar ou fechar (`>= 48x48 dp`)
/// permaneçam sempre visíveis e acessíveis com uma só mão — especialmente em dispositivos iOS
/// onde não existe botão físico universal de retorno e o teclado virtual pode ocupar metade da tela.
class CabecalhoModalAresta extends StatelessWidget {
  /// Título principal do painel modal.
  final String titulo;

  /// Subtítulo contextual opcional exibido abaixo do [titulo].
  final String? subtitulo;

  /// Elemento visual opcional exibido antes do bloco textual (ex.: ícone ou emblema).
  final Widget? leading;

  /// Ações opcionais exibidas antes do botão de fechamento (ex.: `"Limpar"`, `buildFeedbackButton`).
  final List<Widget> acoes;

  /// Chave semântica opcional atribuída ao `IconButton` de voltar/fechar para testes e automação.
  final Key? chaveBotaoFechar;

  /// Callback executado ao tocar no botão de voltar/fechar (padrão: `Navigator.of(context).maybePop()`).
  final VoidCallback? aoFechar;

  /// Quando `true`, posiciona `Icons.arrow_back_rounded` no início da linha com dica `Voltar`;
  /// quando `false` (padrão), posiciona `Icons.close_rounded` no final da linha com dica `Fechar`.
  final bool usarIconeVoltar;

  /// Indica se a alça visual superior (`36x4 dp`) deve ser exibida acima da linha de título.
  final bool exibirAlcaArraste;

  /// Espaçamento direcional externo aplicado ao cabeçalho.
  final EdgeInsetsGeometry padding;

  /// Estilo tipográfico opcional para o [titulo].
  final TextStyle? estiloTitulo;

  /// Número máximo de linhas do [titulo] antes de truncar com reticências.
  final int maxLinhasTitulo;

  /// Cria uma instância imutável de [CabecalhoModalAresta].
  const CabecalhoModalAresta({
    super.key,
    required this.titulo,
    this.subtitulo,
    this.leading,
    this.acoes = const [],
    this.chaveBotaoFechar,
    this.aoFechar,
    this.usarIconeVoltar = false,
    this.exibirAlcaArraste = true,
    this.padding = const EdgeInsetsDirectional.fromSTEB(20, 12, 12, 8),
    this.estiloTitulo,
    this.maxLinhasTitulo = 1,
  });

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;
    final botaoSaida = IconButton(
      key: chaveBotaoFechar,
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      icon: Icon(
        usarIconeVoltar ? Icons.arrow_back_rounded : Icons.close_rounded,
        color: cores.ashGrey,
        size: 22,
      ),
      tooltip: usarIconeVoltar
          ? context.textos.comum.voltar
          : context.textos.comum.fechar,
      onPressed: aoFechar ?? () => Navigator.of(context).maybePop(),
    );

    final subtituloLimpo = subtitulo;
    final temSubtitulo = subtituloLimpo != null && subtituloLimpo.isNotEmpty;

    return Padding(
      padding: padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (exibirAlcaArraste)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Center(
                child: Container(
                  key: const Key('alca_arraste_cabecalho_modal'),
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: cores.ashGrey.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
          Row(
            children: [
              if (usarIconeVoltar) ...[
                botaoSaida,
                const SizedBox(width: 4),
              ],
              if (leading != null) ...[
                leading!,
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titulo,
                      maxLines: maxLinhasTitulo,
                      overflow: TextOverflow.ellipsis,
                      style:
                          estiloTitulo ??
                          TextStyle(
                            color: cores.chalkWhite,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    if (temSubtitulo) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtituloLimpo,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: cores.ashGrey,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              ...acoes,
              if (!usarIconeVoltar) botaoSaida,
            ],
          ),
        ],
      ),
    );
  }
}
