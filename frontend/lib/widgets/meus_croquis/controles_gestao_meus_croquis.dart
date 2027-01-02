// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../../data/modelos/ordenacao_meus_croquis.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../theme/cores_app.dart';

/// Painel superior Dumb UI da tela *Meus Croquis* com resumo de armazenamento,
/// ações de seleção múltipla e pílulas de ordenação em memória (PMA-0063).
class BarraControleMeusCroquis extends StatelessWidget {
  /// Quantidade total de croquis salvos no aparelho.
  final int totalCroquis;

  /// Espaço total ocupado formatado (`KB`, `MB` ou `GB`), ou `null` quando desconhecido.
  final String? totalBytesFormatado;

  /// Modo de ordenação atualmente ativo.
  final OrdenacaoMeusCroquis ordenacaoAtual;

  /// Indica se o modo de seleção múltipla está ativo.
  final bool modoSelecaoAtivo;

  /// Indica se há ao menos um croqui elegível (fora de download ativo) para seleção.
  final bool possuiElegiveisSelecao;

  /// Quantidade de croquis atualmente marcados.
  final int quantidadeSelecionada;

  /// Indica se todos os croquis elegíveis já estão marcados.
  final bool todosElegiveisSelecionados;

  /// Callback disparado ao tocar em uma pílula de ordenação.
  final ValueChanged<OrdenacaoMeusCroquis> aoSelecionarOrdenacao;

  /// Callback disparado ao tocar em *"Selecionar"*.
  final VoidCallback aoEntrarModoSelecao;

  /// Callback disparado ao tocar em *"Selecionar todos"* / *"Desmarcar todos"*.
  final VoidCallback aoAlternarSelecionarTodos;

  /// Callback disparado ao tocar em *"Cancelar"*.
  final VoidCallback aoCancelarModoSelecao;

  /// Cria a barra superior de gestão de *Meus Croquis*.
  const BarraControleMeusCroquis({
    super.key,
    required this.totalCroquis,
    required this.totalBytesFormatado,
    required this.ordenacaoAtual,
    required this.modoSelecaoAtivo,
    required this.possuiElegiveisSelecao,
    required this.quantidadeSelecionada,
    required this.todosElegiveisSelecionados,
    required this.aoSelecionarOrdenacao,
    required this.aoEntrarModoSelecao,
    required this.aoAlternarSelecionarTodos,
    required this.aoCancelarModoSelecao,
  });

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;
    final textos = context.textos.meus_croquis;
    final tamanhoTotal = totalBytesFormatado;
    final textoResumo = tamanhoTotal != null
        ? textos.resumoArmazenamentoComTamanho(
            qtd: totalCroquis,
            tamanho: tamanhoTotal,
          )
        : textos.resumoArmazenamentoSemTamanho(qtd: totalCroquis);

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(24, 0, 24, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(Icons.storage_rounded, size: 15, color: cores.dryMoss),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  textoResumo,
                  key: const Key('resumo_armazenamento_meus_croquis'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: cores.chalkWhite,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (!modoSelecaoAtivo) ...[
                const SizedBox(width: 8),
                TextButton.icon(
                  key: const Key('btn_selecionar_meus_croquis'),
                  onPressed: possuiElegiveisSelecao
                      ? aoEntrarModoSelecao
                      : null,
                  style: TextButton.styleFrom(
                    foregroundColor: cores.chalkWhite,
                    padding: const EdgeInsetsDirectional.fromSTEB(10, 6, 10, 6),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: const Icon(Icons.checklist_rounded, size: 16),
                  label: Text(
                    textos.selecionarBtn,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (modoSelecaoAtivo) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  textos.selecionadosContagem(qtd: quantidadeSelecionada),
                  style: TextStyle(
                    color: cores.ashGrey,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                TextButton(
                  key: const Key('btn_selecionar_todos_meus_croquis'),
                  onPressed: possuiElegiveisSelecao
                      ? aoAlternarSelecionarTodos
                      : null,
                  style: TextButton.styleFrom(
                    foregroundColor: cores.dryMoss,
                    padding: const EdgeInsetsDirectional.fromSTEB(8, 4, 8, 4),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    todosElegiveisSelecionados
                        ? textos.desmarcarTodosBtn
                        : textos.selecionarTodosBtn,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton(
                  key: const Key('btn_cancelar_selecao_meus_croquis'),
                  onPressed: aoCancelarModoSelecao,
                  style: TextButton.styleFrom(
                    foregroundColor: cores.ashGrey,
                    padding: const EdgeInsetsDirectional.fromSTEB(8, 4, 8, 4),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    textos.cancelarSelecaoBtn,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _PilulaOrdenacaoMeusCroquis(
                  key: const Key('chip_ordenacao_meus_croquis_recentes'),
                  rotulo: textos.ordenarRecentes,
                  icone: Icons.schedule_rounded,
                  selecionada: ordenacaoAtual == OrdenacaoMeusCroquis.recentes,
                  aoTocar: () =>
                      aoSelecionarOrdenacao(OrdenacaoMeusCroquis.recentes),
                ),
                const SizedBox(width: 8),
                _PilulaOrdenacaoMeusCroquis(
                  key: const Key('chip_ordenacao_meus_croquis_maiorTamanho'),
                  rotulo: textos.ordenarMaiorTamanho,
                  icone: Icons.sd_storage_outlined,
                  selecionada:
                      ordenacaoAtual == OrdenacaoMeusCroquis.maiorTamanho,
                  aoTocar: () =>
                      aoSelecionarOrdenacao(OrdenacaoMeusCroquis.maiorTamanho),
                ),
                const SizedBox(width: 8),
                _PilulaOrdenacaoMeusCroquis(
                  key: const Key('chip_ordenacao_meus_croquis_alfabetica'),
                  rotulo: textos.ordenarAlfabetica,
                  icone: Icons.sort_by_alpha_rounded,
                  selecionada:
                      ordenacaoAtual == OrdenacaoMeusCroquis.alfabetica,
                  aoTocar: () =>
                      aoSelecionarOrdenacao(OrdenacaoMeusCroquis.alfabetica),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PilulaOrdenacaoMeusCroquis extends StatelessWidget {
  final String rotulo;
  final IconData icone;
  final bool selecionada;
  final VoidCallback aoTocar;

  const _PilulaOrdenacaoMeusCroquis({
    super.key,
    required this.rotulo,
    required this.icone,
    required this.selecionada,
    required this.aoTocar,
  });

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;
    return Material(
      color: selecionada ? const Color(0xFFC04F34) : cores.caveShadow,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: aoTocar,
        child: Container(
          padding: const EdgeInsetsDirectional.fromSTEB(12, 7, 12, 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selecionada ? const Color(0xFFC04F34) : cores.graniteEdge,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icone,
                size: 14,
                color: selecionada ? Colors.white : cores.ashGrey,
              ),
              const SizedBox(width: 6),
              Text(
                rotulo,
                style: TextStyle(
                  color: selecionada ? Colors.white : cores.ashGrey,
                  fontSize: 12,
                  fontWeight: selecionada ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Barra inferior fixa Dumb UI exibida durante o modo de seleção múltipla em
/// *Meus Croquis*, somando ao vivo a quantidade e os bytes a liberar (PMA-0063).
class BarraInferiorExclusaoLoteMeusCroquis extends StatelessWidget {
  /// Quantidade de croquis selecionados para remoção.
  final int quantidadeSelecionada;

  /// Total formatado de bytes que serão liberados, ou `null` quando desconhecido.
  final String? bytesSelecionadosFormatado;

  /// Indica se a operação de exclusão em lote está sendo executada.
  final bool excluindoEmLote;

  /// Callback acionado ao tocar no botão de exclusão em lote.
  final VoidCallback aoAcionarExclusao;

  /// Cria a barra inferior de exclusão em lote.
  const BarraInferiorExclusaoLoteMeusCroquis({
    super.key,
    required this.quantidadeSelecionada,
    required this.bytesSelecionadosFormatado,
    required this.excluindoEmLote,
    required this.aoAcionarExclusao,
  });

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;
    final textos = context.textos.meus_croquis;
    final habilitado = quantidadeSelecionada > 0 && !excluindoEmLote;
    final tamanho = bytesSelecionadosFormatado;

    final String rotuloBotao;
    if (quantidadeSelecionada == 0) {
      rotuloBotao = textos.selecionadosContagem(qtd: 0);
    } else if (tamanho != null) {
      rotuloBotao = textos.excluirLoteComTamanhoBtn(
        qtd: quantidadeSelecionada,
        tamanho: tamanho,
      );
    } else {
      rotuloBotao = textos.excluirLoteSemTamanhoBtn(
        qtd: quantidadeSelecionada,
      );
    }

    return Container(
      key: const Key('barra_exclusao_lote_meus_croquis'),
      padding: const EdgeInsetsDirectional.fromSTEB(24, 12, 24, 16),
      decoration: BoxDecoration(
        color: cores.caveShadow,
        border: Border(top: BorderSide(color: cores.graniteEdge)),
      ),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          key: const Key('btn_excluir_lote_meus_croquis'),
          onPressed: habilitado ? aoAcionarExclusao : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red.shade700,
            disabledBackgroundColor: cores.graniteEdge,
            foregroundColor: Colors.white,
            disabledForegroundColor: cores.ashGrey,
            padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 16, 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 0,
          ),
          icon: const Icon(Icons.delete_sweep_outlined, size: 18),
          label: Text(
            rotuloBotao,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}
