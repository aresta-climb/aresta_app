// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../theme/cores_app.dart';
import '../../view/view_models/card_croqui_view_model.dart';
import '../card_pico.dart';

final ValueListenable<Map<String, double>> _downloadsSalvosVazios =
    ValueNotifier<Map<String, double>>(const <String, double>{});

/// Seção condicional exibida na [HomePage] com acesso rápido em 1 toque aos croquis
/// salvos offline usando o mesmo cartão [CragCard] do carrossel "Mais próximos de você"
/// e atalho `"VER TODOS ->"` para [MeusCroquisPage] (Dumb UI).
///
/// Omite-se integralmente (`SizedBox.shrink`) quando [croquisSalvos] está vazia,
/// garantindo zero ruído visual ou dados simulados em instalações sem downloads locais.
class SecaoCroquisSalvosHome extends StatelessWidget {
  /// Lista reativa de croquis baixados localmente já projetados como [CardCroquiViewModel].
  final List<CardCroquiViewModel> croquisSalvos;

  /// Monitoramento reativo opcional de progresso de downloads ativos.
  final ValueListenable<Map<String, double>>? downloadingCrags;

  /// Callback acionado ao tocar em um cartão individual de croqui salvo (recebe o `id`).
  final ValueChanged<String> aoAbrirCroqui;

  /// Callback acionado ao tocar no botão `"VER TODOS ->"`.
  final VoidCallback aoVerTodos;

  /// Cria uma instância de [SecaoCroquisSalvosHome].
  const SecaoCroquisSalvosHome({
    super.key,
    required this.croquisSalvos,
    this.downloadingCrags,
    required this.aoAbrirCroqui,
    required this.aoVerTodos,
  });

  @override
  Widget build(BuildContext context) {
    if (croquisSalvos.isEmpty) {
      return const SizedBox.shrink();
    }

    final cores = context.colors;
    final listenableDownloads = downloadingCrags ?? _downloadsSalvosVazios;
    return Padding(
      key: const Key('secao_croquis_salvos_home'),
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(24, 0, 16, 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          context.textos.home.salvosOfflineTitulo(
                            n: '${croquisSalvos.length}',
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: cores.chalkWhite,
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        Icons.download_done_rounded,
                        size: 16,
                        color: cores.fernGreen,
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
            height: 280,
            child: ListView.separated(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsetsDirectional.only(start: 24, end: 24),
              scrollDirection: Axis.horizontal,
              itemCount: croquisSalvos.length,
              separatorBuilder: (_, _) => const SizedBox(width: 16),
              itemBuilder: (context, index) {
                final item = croquisSalvos[index];
                return SizedBox(
                  width: 340,
                  child: CragCard(
                    key: Key('card_home_croqui_salvo_${item.id}'),
                    dados: item,
                    downloadingCrags: listenableDownloads,
                    onOpen: () => aoAbrirCroqui(item.id),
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
