// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../theme/cores_app.dart';
import '../../view/view_models/card_croqui_view_model.dart';

/// Seção condicional exibida na [HomePage] com acesso rápido em 1 toque aos croquis
/// salvos offline e atalho `"VER TODOS ->"` para [MeusCroquisPage] (Dumb UI).
///
/// Omite-se integralmente (`SizedBox.shrink`) quando [croquisSalvos] está vazia,
/// garantindo zero ruído visual ou dados simulados em instalações sem downloads locais.
class SecaoCroquisSalvosHome extends StatelessWidget {
  /// Lista reativa de croquis baixados localmente já projetados como [CardCroquiViewModel].
  final List<CardCroquiViewModel> croquisSalvos;

  /// Callback acionado ao tocar em um cartão individual de croqui salvo (recebe o `id`).
  final ValueChanged<String> aoAbrirCroqui;

  /// Callback acionado ao tocar no botão `"VER TODOS ->"`.
  final VoidCallback aoVerTodos;

  /// Cria uma instância de [SecaoCroquisSalvosHome].
  const SecaoCroquisSalvosHome({
    super.key,
    required this.croquisSalvos,
    required this.aoAbrirCroqui,
    required this.aoVerTodos,
  });

  @override
  Widget build(BuildContext context) {
    if (croquisSalvos.isEmpty) {
      return const SizedBox.shrink();
    }

    final cores = context.colors;
    return Padding(
      key: const Key('secao_croquis_salvos_home'),
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(24, 0, 16, 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.download_done_rounded,
                        size: 16,
                        color: cores.fernGreen,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          context.textos.home.salvosOfflineTitulo(n: '${croquisSalvos.length}'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: cores.dryMoss,
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  key: const Key('btn_home_ver_todos_croquis_salvos'),
                  onPressed: aoVerTodos,
                  style: TextButton.styleFrom(
                    foregroundColor: cores.beastHide,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        context.textos.home.verTodosCroquis,
                        style: TextStyle(
                          color: cores.beastHide,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.arrow_forward_rounded,
                        size: 14,
                        color: cores.beastHide,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 82,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              scrollDirection: Axis.horizontal,
              itemCount: croquisSalvos.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final item = croquisSalvos[index];
                final subtitulo = item.textoEstatisticas.isNotEmpty
                    ? item.textoEstatisticas
                    : item.localizacao;
                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    key: Key('card_home_croqui_salvo_${item.id}'),
                    onTap: () => aoAbrirCroqui(item.id),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      width: 220,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: cores.caveShadow,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: cores.graniteEdge),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: cores.darkPine,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.bookmark_rounded,
                              size: 18,
                              color: cores.fernGreen,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.titulo.toUpperCase(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: cores.chalkWhite,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                if (subtitulo.isNotEmpty) ...[
                                  const SizedBox(height: 3),
                                  Text(
                                    subtitulo,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: cores.ashGrey,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: cores.ashGrey,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
