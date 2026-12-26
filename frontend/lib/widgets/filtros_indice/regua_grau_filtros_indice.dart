// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../../i18n/generated/strings.g.dart';
import '../../theme/cores_app.dart';
import '../../utils/filtro_grau_escalada.dart';

/// Determina as categorias de régua de dificuldade (`'Via'` e/ou `'Boulder'`) aplicáveis às modalidades do croqui.
List<String> obterCategoriasParaSlidersIndice(
  List<String> modalidadesDisponiveis,
) {
  final temVias =
      modalidadesDisponiveis.isEmpty ||
      modalidadesDisponiveis.any(
        (m) => EstadoFiltrosUnificado.obterCategoriaGrau(m) == 'Via',
      );
  final temBoulders = modalidadesDisponiveis.any(
    (m) => EstadoFiltrosUnificado.obterCategoriaGrau(m) == 'Boulder',
  );

  final categorias = <String>[];
  if (temVias) categorias.add('Via');
  if (temBoulders) categorias.add('Boulder');
  return categorias.isEmpty ? ['Via'] : categorias;
}

/// Deriva o subconjunto de modalidades naturalmente implicadas pelos filtros de grau ativos.
Set<String> obterModalidadesDerivadasDeGrauIndice({
  required List<String> modalidadesDisponiveis,
  required Map<String, int> mins,
  required Map<String, int> maxs,
}) {
  final categoriasComGrau = <String>{
    ...mins.keys.map(EstadoFiltrosUnificado.obterCategoriaGrau),
    ...maxs.keys.map(EstadoFiltrosUnificado.obterCategoriaGrau),
  };
  if (categoriasComGrau.isEmpty) {
    return modalidadesDisponiveis.toSet();
  }
  return modalidadesDisponiveis
      .where(
        (m) => categoriasComGrau.contains(
          EstadoFiltrosUnificado.obterCategoriaGrau(m),
        ),
      )
      .toSet();
}

/// Régua interativa (Dumb UI) de faixa de dificuldade (`RangeSlider`) por categoria (`'Via'` ou `'Boulder'`).
class ReguaGrauFiltrosIndice extends StatelessWidget {
  final String categoria;
  final bool isModoSetores;
  final bool temAmbasCategorias;
  final EstadoFiltrosUnificado estadoUnificado;
  final List<String> modalidadesDisponiveis;
  final FaixaGrauDisponivel? faixaDisponivel;
  final void Function({
    Set<String>? modalidadesAtivas,
    bool clearModalidadesAtivas,
    Map<String, int>? minGrauPorModalidade,
    Map<String, int>? maxGrauPorModalidade,
  })
  aoAtualizarGrau;
  final void Function(String acao, {String? detalhe}) aoRegistrarTelemetria;

  const ReguaGrauFiltrosIndice({
    super.key,
    required this.categoria,
    required this.isModoSetores,
    required this.temAmbasCategorias,
    required this.estadoUnificado,
    required this.modalidadesDisponiveis,
    required this.faixaDisponivel,
    required this.aoAtualizarGrau,
    required this.aoRegistrarTelemetria,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final u = estadoUnificado;
    final opcoesCompletas = OpcoesGrau.opcoesParaModalidade(categoria);
    var opcoes = opcoesCompletas;

    final faixa = faixaDisponivel;
    if (faixa != null) {
      var startSub = opcoesCompletas.indexWhere(
        (o) => o.valor >= faixa.minValor,
      );
      var endSub = opcoesCompletas.lastIndexWhere(
        (o) => o.valor <= faixa.maxValor,
      );

      if (startSub == -1) startSub = 0;
      if (endSub == -1) endSub = opcoesCompletas.length - 1;

      if (startSub == endSub) {
        if (startSub > 0) startSub--;
        if (endSub < opcoesCompletas.length - 1) endSub++;
      }

      if (startSub < endSub) {
        opcoes = opcoesCompletas.sublist(startSub, endSub + 1);
      }
    }

    final maxIndex = opcoes.length - 1;
    final minGrauAtual =
        u.minGrauPorModalidade[categoria] ??
        (categoria == 'Via' ? u.minGrauPorModalidade['Esportiva'] : null);
    final maxGrauAtual =
        u.maxGrauPorModalidade[categoria] ??
        (categoria == 'Via' ? u.maxGrauPorModalidade['Esportiva'] : null);

    var startIdx = 0;
    if (minGrauAtual != null) {
      final idx = opcoes.indexWhere((o) => o.valor >= minGrauAtual);
      if (idx != -1) {
        startIdx = idx;
      } else if (minGrauAtual > opcoes.last.valor) {
        startIdx = maxIndex;
      }
    }

    var endIdx = maxIndex;
    if (maxGrauAtual != null) {
      final idx = opcoes.lastIndexWhere((o) => o.valor <= maxGrauAtual);
      if (idx != -1) {
        endIdx = idx;
      } else if (maxGrauAtual < opcoes.first.valor) {
        endIdx = 0;
      }
    }

    if (startIdx > endIdx) startIdx = endIdx;

    final categoriaAtiva =
        !isModoSetores ||
        u.isCategoriaAtivaNosSetores(categoria, modalidadesDisponiveis);

    final cobreTudo = startIdx == 0 && endIdx == maxIndex;
    final String textoRotulo;
    if (!categoriaAtiva) {
      textoRotulo = t.pico.filtroModalidadeInativa;
    } else if (cobreTudo) {
      textoRotulo = faixa != null
          ? t.pico.filtroTodosGrausFaixa(
              min: opcoes.first.rotulo,
              max: opcoes.last.rotulo,
            )
          : t.pico.filtroTodosGraus;
    } else if (startIdx == endIdx) {
      textoRotulo = t.pico.filtroGrauUnico(grau: opcoes[startIdx].rotulo);
    } else {
      textoRotulo = t.pico.filtroGrauFaixa(
        min: opcoes[startIdx].rotulo,
        max: opcoes[endIdx].rotulo,
      );
    }

    final String tituloSecao;
    if (isModoSetores && temAmbasCategorias) {
      tituloSecao = categoria == 'Via'
          ? t.pico.filtroFaixaGrauVias
          : t.pico.filtroFaixaGrauBoulders;
    } else {
      tituloSecao = t.pico.filtroFaixaGrau;
    }

    final destacarAtivo = categoriaAtiva && !cobreTudo;

    return Opacity(
      opacity: categoriaAtiva ? 1.0 : 0.45,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  tituloSecao,
                  style: TextStyle(
                    color: colors.ashGrey,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: !destacarAtivo
                      ? colors.graniteEdge.withValues(alpha: 0.5)
                      : colors.rustIron.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: !destacarAtivo
                        ? colors.graniteEdge
                        : colors.rustIron,
                  ),
                ),
                child: Text(
                  textoRotulo,
                  style: TextStyle(
                    color: !destacarAtivo ? colors.ashGrey : colors.rustIron,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Column(
              children: [
                RangeSlider(
                  values: RangeValues(startIdx.toDouble(), endIdx.toDouble()),
                  min: 0,
                  max: maxIndex.toDouble(),
                  divisions: maxIndex > 0 ? maxIndex : 1,
                  activeColor: colors.rustIron,
                  inactiveColor: colors.graniteEdge,
                  labels: RangeLabels(
                    opcoes[startIdx].rotulo,
                    opcoes[endIdx].rotulo,
                  ),
                  onChanged: (values) {
                    final s = values.start.round();
                    final e = values.end.round();
                    final minVal = s == 0 ? null : opcoes[s].valor;
                    final maxVal = e == maxIndex ? null : opcoes[e].valor;

                    final mins = Map<String, int>.from(u.minGrauPorModalidade);
                    final maxs = Map<String, int>.from(u.maxGrauPorModalidade);
                    if (s == 0 && e == maxIndex) {
                      mins.removeWhere(
                        (k, _) =>
                            EstadoFiltrosUnificado.obterCategoriaGrau(k) ==
                            categoria,
                      );
                      maxs.removeWhere(
                        (k, _) =>
                            EstadoFiltrosUnificado.obterCategoriaGrau(k) ==
                            categoria,
                      );
                      aoAtualizarGrau(
                        minGrauPorModalidade: mins,
                        maxGrauPorModalidade: maxs,
                      );
                    } else {
                      if (minVal != null) {
                        mins[categoria] = minVal;
                      } else {
                        mins.remove(categoria);
                      }
                      if (maxVal != null) {
                        maxs[categoria] = maxVal;
                      } else {
                        maxs.remove(categoria);
                      }

                      if (!categoriaAtiva) {
                        final ativasAntes = modalidadesDisponiveis
                            .where((m) => u.isModalidadeAtivaNosSetores(m))
                            .toSet();
                        final novas = <String>{
                          ...ativasAntes,
                          ...modalidadesDisponiveis.where(
                            (m) =>
                                EstadoFiltrosUnificado.obterCategoriaGrau(m) ==
                                categoria,
                          ),
                        };
                        final padraoDerivado =
                            obterModalidadesDerivadasDeGrauIndice(
                              modalidadesDisponiveis: modalidadesDisponiveis,
                              mins: mins,
                              maxs: maxs,
                            );
                        final coincideComPadrao =
                            novas.length == padraoDerivado.length &&
                            novas.containsAll(padraoDerivado);
                        if (coincideComPadrao) {
                          aoAtualizarGrau(
                            clearModalidadesAtivas: true,
                            minGrauPorModalidade: mins,
                            maxGrauPorModalidade: maxs,
                          );
                        } else {
                          aoAtualizarGrau(
                            modalidadesAtivas: novas,
                            minGrauPorModalidade: mins,
                            maxGrauPorModalidade: maxs,
                          );
                        }
                      } else {
                        aoAtualizarGrau(
                          minGrauPorModalidade: mins,
                          maxGrauPorModalidade: maxs,
                        );
                      }
                    }
                  },
                  onChangeEnd: (values) {
                    final s = values.start.round();
                    final e = values.end.round();
                    aoRegistrarTelemetria(
                      'filtrar_grau',
                      detalhe: '${opcoes[s].rotulo}_a_${opcoes[e].rotulo}',
                    );
                  },
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        opcoes.first.rotulo,
                        style: TextStyle(
                          color: colors.ashGrey,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        opcoes.last.rotulo,
                        style: TextStyle(
                          color: colors.ashGrey,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
