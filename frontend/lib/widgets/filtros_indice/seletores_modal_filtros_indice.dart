// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../../i18n/generated/strings.g.dart';
import '../../theme/cores_app.dart';
import '../../utils/extrator_detalhes_tecnicos_via.dart';
import '../../utils/filtro_grau_escalada.dart';
import 'regua_grau_filtros_indice.dart';

/// Seletor de chips de modalidades ativas no modo superset (`Setores`).
class SeletorModalidadesAtivasIndice extends StatelessWidget {
  final EstadoFiltrosUnificado estadoUnificado;
  final List<String> modalidadesDisponiveis;
  final void Function({
    Set<String>? modalidadesAtivas,
    bool clearModalidadesAtivas,
    Map<String, int>? minGrauPorModalidade,
    Map<String, int>? maxGrauPorModalidade,
  })
  aoAtualizarModalidades;
  final void Function(String acao, {String? detalhe}) aoRegistrarTelemetria;

  const SeletorModalidadesAtivasIndice({
    super.key,
    required this.estadoUnificado,
    required this.modalidadesDisponiveis,
    required this.aoAtualizarModalidades,
    required this.aoRegistrarTelemetria,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final u = estadoUnificado;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: modalidadesDisponiveis.map((mod) {
        final isSelected = u.isModalidadeAtivaNosSetores(mod);
        return FilterChip(
          selected: isSelected,
          showCheckmark: true,
          checkmarkColor: colors.rustIron,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          label: Text(
            ExtratorDetalhesTecnicosVia.traduzirRotuloModalidade(mod),
            style: TextStyle(
              color: isSelected ? colors.chalkWhite : colors.ashGrey,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              fontSize: 12,
            ),
          ),
          selectedColor: colors.rustIron.withValues(alpha: 0.18),
          backgroundColor: colors.deepBasalt,
          side: BorderSide(
            color: isSelected
                ? colors.rustIron
                : colors.graniteEdge.withValues(alpha: 0.6),
            width: isSelected ? 1.4 : 1.0,
          ),
          onSelected: (selected) {
            aoRegistrarTelemetria(
              'filtrar_modalidade',
              detalhe: '$mod:${selected ? 'ativo' : 'inativo'}',
            );
            final novas = modalidadesDisponiveis
                .where((m) => u.isModalidadeAtivaNosSetores(m))
                .toSet();
            if (selected) {
              novas.add(mod);
            } else if (novas.length > 1) {
              novas.remove(mod);
            }

            final categoriasRestantes = novas
                .map(EstadoFiltrosUnificado.obterCategoriaGrau)
                .toSet();
            final novosMins = Map<String, int>.from(u.minGrauPorModalidade)
              ..removeWhere(
                (k, _) => !categoriasRestantes.contains(
                  EstadoFiltrosUnificado.obterCategoriaGrau(k),
                ),
              );
            final novosMaxs = Map<String, int>.from(u.maxGrauPorModalidade)
              ..removeWhere(
                (k, _) => !categoriasRestantes.contains(
                  EstadoFiltrosUnificado.obterCategoriaGrau(k),
                ),
              );

            final padraoDerivado = obterModalidadesDerivadasDeGrauIndice(
              modalidadesDisponiveis: modalidadesDisponiveis,
              mins: novosMins,
              maxs: novosMaxs,
            );
            final coincideComPadrao =
                novas.length == padraoDerivado.length &&
                novas.containsAll(padraoDerivado);

            if (coincideComPadrao) {
              aoAtualizarModalidades(
                clearModalidadesAtivas: true,
                minGrauPorModalidade: novosMins,
                maxGrauPorModalidade: novosMaxs,
              );
            } else {
              aoAtualizarModalidades(
                modalidadesAtivas: novas,
                minGrauPorModalidade: novosMins,
                maxGrauPorModalidade: novosMaxs,
              );
            }
          },
        );
      }).toList(),
    );
  }
}

/// Seletor dropdown de grupos e setores com chips removíveis abaixo do menu.
class SeletorLocalizacaoIndice extends StatelessWidget {
  final EstadoFiltrosUnificado estadoUnificado;
  final List<String> setoresDisponiveis;
  final List<String> gruposDisponiveis;
  final void Function({Set<String>? setores, Set<String>? grupos})
  aoAtualizarLocalizacao;
  final void Function(String acao, {String? detalhe}) aoRegistrarTelemetria;

  const SeletorLocalizacaoIndice({
    super.key,
    required this.estadoUnificado,
    required this.setoresDisponiveis,
    required this.gruposDisponiveis,
    required this.aoAtualizarLocalizacao,
    required this.aoRegistrarTelemetria,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final setoresAtivos = estadoUnificado.setores;
    final gruposAtivos = estadoUnificado.grupos;

    final setoresDisp = setoresDisponiveis
        .where((s) => !setoresAtivos.contains(s))
        .toList();
    final gruposDisp = gruposDisponiveis
        .where((g) => !gruposAtivos.contains(g))
        .toList();

    final totalDisponivel = setoresDisp.length + gruposDisp.length;
    final totalAtivos = setoresAtivos.length + gruposAtivos.length;

    final String hintTexto;
    if (totalDisponivel > 0) {
      hintTexto = gruposDisponiveis.isNotEmpty
          ? t.pico.filtroAddSetorOuGrupo
          : t.pico.filtroAddSetor;
    } else if (totalAtivos > 0) {
      hintTexto = gruposDisponiveis.isNotEmpty
          ? t.pico.filtroTodosSetoresGruposAdd
          : t.pico.filtroTodosSetoresAdd;
    } else {
      hintTexto = t.pico.filtroNenhumSetorAtual;
    }

    final habilitado = totalDisponivel > 0;
    final rotuloGrupo = t.comum.grupo;

    final itens = <DropdownMenuItem<String>>[
      for (final g in gruposDisp)
        DropdownMenuItem<String>(
          value: 'grupo:$g',
          child: Text(
            '$g ($rotuloGrupo)',
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: colors.chalkWhite, fontSize: 13),
          ),
        ),
      for (final s in setoresDisp)
        DropdownMenuItem<String>(
          value: 'setor:$s',
          child: Text(
            s,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: colors.chalkWhite, fontSize: 13),
          ),
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: colors.deepBasalt,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: habilitado
                  ? colors.graniteEdge
                  : colors.graniteEdge.withValues(alpha: 0.5),
            ),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              menuMaxHeight: 280,
              value: null,
              hint: Text(
                hintTexto,
                style: TextStyle(
                  color: habilitado
                      ? colors.ashGrey
                      : colors.ashGrey.withValues(alpha: 0.6),
                  fontSize: 13,
                ),
              ),
              disabledHint: Text(
                hintTexto,
                style: TextStyle(
                  color: colors.ashGrey.withValues(alpha: 0.6),
                  fontSize: 13,
                ),
              ),
              dropdownColor: colors.deepBasalt,
              icon: Icon(
                Icons.arrow_drop_down,
                color: habilitado
                    ? colors.ashGrey
                    : colors.ashGrey.withValues(alpha: 0.4),
              ),
              style: TextStyle(color: colors.chalkWhite, fontSize: 13),
              items: habilitado ? itens : null,
              onChanged: habilitado
                  ? (valor) {
                      if (valor == null) return;
                      if (valor.startsWith('grupo:')) {
                        final nome = valor.substring('grupo:'.length);
                        aoRegistrarTelemetria('filtrar_grupo', detalhe: nome);
                        final novos = Set<String>.from(gruposAtivos)..add(nome);
                        aoAtualizarLocalizacao(grupos: novos);
                      } else if (valor.startsWith('setor:')) {
                        final nome = valor.substring('setor:'.length);
                        aoRegistrarTelemetria('filtrar_setor', detalhe: nome);
                        final novos = Set<String>.from(setoresAtivos)..add(nome);
                        aoAtualizarLocalizacao(setores: novos);
                      }
                    }
                  : null,
            ),
          ),
        ),
        if (totalAtivos > 0) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ...gruposAtivos.map((g) {
                return Chip(
                  label: Text(
                    '$g ($rotuloGrupo)',
                    style: TextStyle(color: colors.chalkWhite, fontSize: 12),
                  ),
                  backgroundColor: colors.rustIron.withValues(alpha: 0.3),
                  side: BorderSide(color: colors.rustIron),
                  deleteIcon: Icon(
                    Icons.close,
                    size: 16,
                    color: colors.chalkWhite,
                  ),
                  onDeleted: () {
                    aoRegistrarTelemetria('filtrar_grupo', detalhe: g);
                    final novos = Set<String>.from(gruposAtivos)..remove(g);
                    aoAtualizarLocalizacao(grupos: novos);
                  },
                );
              }),
              ...setoresAtivos.map((s) {
                return Chip(
                  label: Text(
                    s,
                    style: TextStyle(color: colors.chalkWhite, fontSize: 12),
                  ),
                  backgroundColor: colors.rustIron.withValues(alpha: 0.3),
                  side: BorderSide(color: colors.rustIron),
                  deleteIcon: Icon(
                    Icons.close,
                    size: 16,
                    color: colors.chalkWhite,
                  ),
                  onDeleted: () {
                    aoRegistrarTelemetria('filtrar_setor', detalhe: s);
                    final novos = Set<String>.from(setoresAtivos)..remove(s);
                    aoAtualizarLocalizacao(setores: novos);
                  },
                );
              }),
            ],
          ),
        ],
      ],
    );
  }
}

/// Seletor dropdown de conquistadores com chips removíveis abaixo do menu.
class SeletorConquistadoresIndice extends StatelessWidget {
  final EstadoFiltrosUnificado estadoUnificado;
  final List<String> conquistadoresDisponiveis;
  final ValueChanged<Set<String>> aoAtualizarConquistadores;
  final void Function(String acao, {String? detalhe}) aoRegistrarTelemetria;

  const SeletorConquistadoresIndice({
    super.key,
    required this.estadoUnificado,
    required this.conquistadoresDisponiveis,
    required this.aoAtualizarConquistadores,
    required this.aoRegistrarTelemetria,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final conquistadoresAtivos = estadoUnificado.conquistadores;
    final disponiveis = conquistadoresDisponiveis
        .where((c) => !conquistadoresAtivos.contains(c))
        .toList();

    final String hintTexto;
    if (disponiveis.isNotEmpty) {
      hintTexto = t.pico.filtroAddConquistador;
    } else if (conquistadoresAtivos.isNotEmpty) {
      hintTexto = t.pico.filtroTodosConquistadoresAdd;
    } else {
      hintTexto = t.pico.filtroNenhumConquistadorAtual;
    }

    final habilitado = disponiveis.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: colors.deepBasalt,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: habilitado
                  ? colors.graniteEdge
                  : colors.graniteEdge.withValues(alpha: 0.5),
            ),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              menuMaxHeight: 280,
              value: null,
              hint: Text(
                hintTexto,
                style: TextStyle(
                  color: habilitado
                      ? colors.ashGrey
                      : colors.ashGrey.withValues(alpha: 0.6),
                  fontSize: 13,
                ),
              ),
              disabledHint: Text(
                hintTexto,
                style: TextStyle(
                  color: colors.ashGrey.withValues(alpha: 0.6),
                  fontSize: 13,
                ),
              ),
              dropdownColor: colors.deepBasalt,
              icon: Icon(
                Icons.arrow_drop_down,
                color: habilitado
                    ? colors.ashGrey
                    : colors.ashGrey.withValues(alpha: 0.4),
              ),
              style: TextStyle(color: colors.chalkWhite, fontSize: 13),
              items: habilitado
                  ? disponiveis
                        .map(
                          (c) => DropdownMenuItem<String>(
                            value: c,
                            child: Text(c, overflow: TextOverflow.ellipsis),
                          ),
                        )
                        .toList()
                  : null,
              onChanged: habilitado
                  ? (novo) {
                      if (novo != null) {
                        aoRegistrarTelemetria(
                          'filtrar_conquistador',
                          detalhe: novo,
                        );
                        final novos = Set<String>.from(conquistadoresAtivos)
                          ..add(novo);
                        aoAtualizarConquistadores(novos);
                      }
                    }
                  : null,
            ),
          ),
        ),
        if (conquistadoresAtivos.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: conquistadoresAtivos.map((c) {
              return Chip(
                label: Text(
                  c,
                  style: TextStyle(color: colors.chalkWhite, fontSize: 12),
                ),
                backgroundColor: colors.rustIron.withValues(alpha: 0.3),
                side: BorderSide(color: colors.rustIron),
                deleteIcon: Icon(
                  Icons.close,
                  size: 16,
                  color: colors.chalkWhite,
                ),
                onDeleted: () {
                  aoRegistrarTelemetria('filtrar_conquistador', detalhe: c);
                  final novos = Set<String>.from(conquistadoresAtivos)
                    ..remove(c);
                  aoAtualizarConquistadores(novos);
                },
              );
            }).toList(),
          ),
        ],
      ],
    );
  }
}
