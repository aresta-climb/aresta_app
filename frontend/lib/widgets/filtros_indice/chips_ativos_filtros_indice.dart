// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../../i18n/generated/strings.g.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../theme/cores_app.dart';
import '../../utils/extrator_detalhes_tecnicos_via.dart';
import '../../utils/filtro_grau_escalada.dart';

/// Callback de atualização parcial de critérios de filtragem a partir dos chips de resumo.
typedef CallbackAtualizarChipsFiltrosIndice =
    void Function({
      Set<String>? modalidadesAtivas,
      bool clearModalidadesAtivas,
      Map<String, int>? minGrauPorModalidade,
      Map<String, int>? maxGrauPorModalidade,
      Set<String>? setores,
      Set<String>? grupos,
      Set<String>? conquistadores,
      bool? apenasClassicas,
      TipoOrdenacaoExploracao? tipoOrdenacao,
      bool? direcaoCrescente,
    });

/// Conta quantos critérios de filtragem e ordenação estão ativos no contexto da aba atual.
int contarFiltrosAtivosIndice({
  required EstadoFiltrosUnificado estadoUnificado,
  required bool isModoSetores,
  required String abaEfetiva,
  required List<String> modalidadesDisponiveis,
}) {
  final u = estadoUnificado;
  var total = 0;
  if (u.tipoOrdenacao != TipoOrdenacaoExploracao.padrao ||
      !u.direcaoCrescente) {
    total++;
  }
  if (isModoSetores) {
    final temFiltroModalidade =
        u.modalidadesAtivas.isNotEmpty &&
        (modalidadesDisponiveis.isEmpty ||
            u.modalidadesAtivas.length < modalidadesDisponiveis.length);
    if (temFiltroModalidade) total++;
    final categoriasComFiltroGrau = {
      ...u.minGrauPorModalidade.keys.map(
        EstadoFiltrosUnificado.obterCategoriaGrau,
      ),
      ...u.maxGrauPorModalidade.keys.map(
        EstadoFiltrosUnificado.obterCategoriaGrau,
      ),
    };
    total += categoriasComFiltroGrau.length;
  } else {
    final catAba = EstadoFiltrosUnificado.obterCategoriaGrau(abaEfetiva);
    final temFiltroGrauCategoria =
        u.minGrauPorModalidade.keys.any(
          (k) => EstadoFiltrosUnificado.obterCategoriaGrau(k) == catAba,
        ) ||
        u.maxGrauPorModalidade.keys.any(
          (k) => EstadoFiltrosUnificado.obterCategoriaGrau(k) == catAba,
        );
    if (temFiltroGrauCategoria) total++;
  }
  total += u.setores.length;
  total += u.grupos.length;
  total += u.conquistadores.length;
  if (u.apenasClassicas) total++;
  if (u.termoBusca.trim().isNotEmpty) total++;
  return total;
}

/// Formata o rótulo compacto exibido no chip de ordenação ativa (`Padrão ▼`, `Grau ▲`, `A-Z ▲`, `Z-A ▼`).
String obterRotuloChipOrdenacaoIndice(EstadoFiltrosUnificado u) {
  final seta = u.direcaoCrescente ? '▲' : '▼';
  switch (u.tipoOrdenacao) {
    case TipoOrdenacaoExploracao.padrao:
      return '${t.pico.filtroPadraoMisto} $seta';
    case TipoOrdenacaoExploracao.grau:
      return '${t.pico.filtroGrauMisto} $seta';
    case TipoOrdenacaoExploracao.alfabetico:
      return u.direcaoCrescente ? 'A-Z ▲' : 'Z-A ▼';
  }
}

/// Constrói a lista declarativa de [Chip]s removíveis exibidos no resumo externo de `PainelFiltrosIndice`.
List<Widget> construirListaChipsFiltrosIndice({
  required BuildContext context,
  required EstadoFiltrosUnificado estadoUnificado,
  required bool isModoSetores,
  required String abaEfetiva,
  required List<String> modalidadesDisponiveis,
  required CallbackAtualizarChipsFiltrosIndice aoAtualizarFiltros,
  required void Function(TipoOrdenacaoExploracao tipo, bool crescente)
  aoRegistrarOrdenacao,
  required void Function(String acao, {String? detalhe}) aoRegistrarTelemetria,
}) {
  final colors = context.colors;
  final chips = <Widget>[];
  final u = estadoUnificado;

  if (u.tipoOrdenacao != TipoOrdenacaoExploracao.padrao ||
      !u.direcaoCrescente) {
    chips.add(
      Chip(
        label: Text(
          obterRotuloChipOrdenacaoIndice(u),
          style: TextStyle(color: colors.chalkWhite, fontSize: 12),
        ),
        backgroundColor: colors.rustIron.withValues(alpha: 0.3),
        side: BorderSide(color: colors.rustIron),
        deleteIcon: Icon(Icons.close, size: 16, color: colors.chalkWhite),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
        onDeleted: () {
          aoRegistrarOrdenacao(TipoOrdenacaoExploracao.padrao, true);
          aoAtualizarFiltros(
            tipoOrdenacao: TipoOrdenacaoExploracao.padrao,
            direcaoCrescente: true,
          );
        },
      ),
    );
  }

  if (isModoSetores &&
      u.modalidadesAtivas.isNotEmpty &&
      (modalidadesDisponiveis.isEmpty ||
          u.modalidadesAtivas.length < modalidadesDisponiveis.length)) {
    for (final mod in modalidadesDisponiveis.where(
      (m) => u.modalidadesAtivas.contains(m),
    )) {
      chips.add(
        Chip(
          label: Text(
            ExtratorDetalhesTecnicosVia.traduzirRotuloModalidade(mod),
            style: TextStyle(color: colors.chalkWhite, fontSize: 12),
          ),
          backgroundColor: colors.rustIron.withValues(alpha: 0.3),
          side: BorderSide(color: colors.rustIron),
          deleteIcon: Icon(Icons.close, size: 16, color: colors.chalkWhite),
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
          onDeleted: () {
            aoRegistrarTelemetria('filtrar_modalidade', detalhe: '$mod:inativo');
            final novas = Set<String>.from(u.modalidadesAtivas)..remove(mod);
            if (novas.isEmpty || novas.length >= modalidadesDisponiveis.length) {
              aoAtualizarFiltros(clearModalidadesAtivas: true);
            } else {
              aoAtualizarFiltros(modalidadesAtivas: novas);
            }
          },
        ),
      );
    }
  }

  var categoriasGrau = {
    ...u.minGrauPorModalidade.keys.map(
      EstadoFiltrosUnificado.obterCategoriaGrau,
    ),
    ...u.maxGrauPorModalidade.keys.map(
      EstadoFiltrosUnificado.obterCategoriaGrau,
    ),
  };
  if (!isModoSetores) {
    final catAba = EstadoFiltrosUnificado.obterCategoriaGrau(abaEfetiva);
    categoriasGrau = categoriasGrau.where((c) => c == catAba).toSet();
  }
  final temMultiplasCategorias =
      modalidadesDisponiveis
          .map(EstadoFiltrosUnificado.obterCategoriaGrau)
          .toSet()
          .length >
      1;

  for (final cat in categoriasGrau) {
    final minVal =
        u.minGrauPorModalidade[cat] ??
        (cat == 'Via' ? u.minGrauPorModalidade['Esportiva'] : null);
    final maxVal =
        u.maxGrauPorModalidade[cat] ??
        (cat == 'Via' ? u.maxGrauPorModalidade['Esportiva'] : null);
    final opcoes = OpcoesGrau.opcoesParaModalidade(cat);
    final maxIndex = opcoes.length - 1;
    var startIdx = 0;
    if (minVal != null) {
      final sIdx = opcoes.indexWhere((o) => o.valor >= minVal);
      if (sIdx != -1) startIdx = sIdx;
    }
    var endIdx = maxIndex;
    if (maxVal != null) {
      final eIdx = opcoes.lastIndexWhere((o) => o.valor <= maxVal);
      if (eIdx != -1) endIdx = eIdx;
    }
    if (startIdx > endIdx) startIdx = endIdx;
    final rotulo = startIdx == endIdx
        ? opcoes[startIdx].rotulo
        : '${opcoes[startIdx].rotulo} ${t.pico.filtroConectorA} ${opcoes[endIdx].rotulo}';
    final textoRotulo = (isModoSetores && temMultiplasCategorias)
        ? (cat == 'Via'
              ? '${t.modalidades.vias}: $rotulo'
              : '${t.modalidades.boulders}: $rotulo')
        : rotulo;

    chips.add(
      Chip(
        label: Text(
          textoRotulo,
          style: TextStyle(color: colors.chalkWhite, fontSize: 12),
        ),
        backgroundColor: colors.rustIron.withValues(alpha: 0.3),
        side: BorderSide(color: colors.rustIron),
        deleteIcon: Icon(Icons.close, size: 16, color: colors.chalkWhite),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
        onDeleted: () {
          aoRegistrarTelemetria('filtrar_grau', detalhe: 'Todos os graus');
          final mins = Map<String, int>.from(u.minGrauPorModalidade)
            ..remove(cat)
            ..removeWhere(
              (k, _) => EstadoFiltrosUnificado.obterCategoriaGrau(k) == cat,
            );
          final maxs = Map<String, int>.from(u.maxGrauPorModalidade)
            ..remove(cat)
            ..removeWhere(
              (k, _) => EstadoFiltrosUnificado.obterCategoriaGrau(k) == cat,
            );
          aoAtualizarFiltros(
            minGrauPorModalidade: mins,
            maxGrauPorModalidade: maxs,
          );
        },
      ),
    );
  }

  for (final s in u.setores) {
    chips.add(
      Chip(
        label: Text(
          s,
          style: TextStyle(color: colors.chalkWhite, fontSize: 12),
        ),
        backgroundColor: colors.rustIron.withValues(alpha: 0.3),
        side: BorderSide(color: colors.rustIron),
        deleteIcon: Icon(Icons.close, size: 16, color: colors.chalkWhite),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
        onDeleted: () {
          final novos = Set<String>.from(u.setores)..remove(s);
          aoAtualizarFiltros(setores: novos);
        },
      ),
    );
  }

  for (final g in u.grupos) {
    chips.add(
      Chip(
        label: Text(
          g,
          style: TextStyle(color: colors.chalkWhite, fontSize: 12),
        ),
        backgroundColor: colors.rustIron.withValues(alpha: 0.3),
        side: BorderSide(color: colors.rustIron),
        deleteIcon: Icon(Icons.close, size: 16, color: colors.chalkWhite),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
        onDeleted: () {
          final novos = Set<String>.from(u.grupos)..remove(g);
          aoAtualizarFiltros(grupos: novos);
        },
      ),
    );
  }

  for (final c in u.conquistadores) {
    chips.add(
      Chip(
        label: Text(
          c,
          style: TextStyle(color: colors.chalkWhite, fontSize: 12),
        ),
        backgroundColor: colors.rustIron.withValues(alpha: 0.3),
        side: BorderSide(color: colors.rustIron),
        deleteIcon: Icon(Icons.close, size: 16, color: colors.chalkWhite),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
        onDeleted: () {
          final novos = Set<String>.from(u.conquistadores)..remove(c);
          aoAtualizarFiltros(conquistadores: novos);
        },
      ),
    );
  }

  if (u.apenasClassicas) {
    chips.add(
      Chip(
        label: Text(
          t.pico.filtroClassicas,
          style: const TextStyle(
            color: Colors.amber,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.amber.withValues(alpha: 0.15),
        side: const BorderSide(color: Colors.amber),
        deleteIcon: const Icon(Icons.close, size: 16, color: Colors.amber),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
        onDeleted: () => aoAtualizarFiltros(apenasClassicas: false),
      ),
    );
  }

  return chips;
}

/// Barra externa compacta do `PainelFiltrosIndice` que exibe o contador de filtros ativos e os chips removíveis.
class BarraResumoFiltrosIndice extends StatelessWidget {
  final int totalAtivos;
  final List<Widget> chips;
  final VoidCallback aoAbrirModal;

  const BarraResumoFiltrosIndice({
    super.key,
    required this.totalAtivos,
    required this.chips,
    required this.aoAbrirModal,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: colors.caveShadow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: totalAtivos > 0
              ? colors.rustIron.withValues(alpha: 0.5)
              : colors.graniteEdge,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: aoAbrirModal,
              borderRadius: chips.isEmpty
                  ? BorderRadius.circular(16)
                  : const BorderRadius.vertical(top: Radius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.tune_rounded,
                      size: 20,
                      color: totalAtivos > 0
                          ? colors.rustIron
                          : colors.chalkWhite,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              context.textos.explorar.filtrosOrdenacao,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: colors.chalkWhite,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          if (totalAtivos > 0) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: colors.rustIron.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: colors.rustIron.withValues(alpha: 0.4),
                                ),
                              ),
                              child: Text(
                                '$totalAtivos',
                                style: TextStyle(
                                  color: colors.rustIron,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 20,
                      color: colors.ashGrey,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (chips.isNotEmpty)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(14, 2, 14, 12),
              child: Wrap(spacing: 8, runSpacing: 8, children: chips),
            ),
        ],
      ),
    );
  }
}
