// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../../data/modelos/traducao_croqui.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../theme/cores_app.dart';

/// Selo editorial discreto exibido no topo de seções e modais de croqui (PEA-0023 §4.4).
///
/// Componente estritamente declarativo (Dumb UI, sem acesso a serviços) que comunica ao
/// escalador quando o conteúdo foi traduzido por IA, quando a tradução pode estar
/// desatualizada ou quando está sendo exibido no idioma original por fallback ou toggle.
class SeloTransparenciaTraducao extends StatelessWidget {
  /// Estado de transparência avaliado para a seção exibida.
  final StatusTransparenciaTraducao status;

  /// Sigla ISO em caixa alta do idioma original do croqui (ex.: `'PT'`, `'FR'`).
  final String siglaIdiomaOriginal;

  /// Ação acionada ao tocar no selo quando a alternância original/tradução está disponível.
  final VoidCallback? aoAlternarOriginal;

  const SeloTransparenciaTraducao({
    super.key,
    required this.status,
    required this.siglaIdiomaOriginal,
    this.aoAlternarOriginal,
  });

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;
    final textos = context.textos.traducao_croqui;

    final config = switch (status) {
      StatusTransparenciaTraducao.desatualizada => (
          Icons.update_rounded,
          textos.seloDesatualizadaComAcao,
          cores.dryMoss,
          aoAlternarOriginal != null,
        ),
      StatusTransparenciaTraducao.ia => (
          Icons.auto_awesome_rounded,
          textos.seloIaComAcao,
          cores.rustIron,
          aoAlternarOriginal != null,
        ),
      StatusTransparenciaTraducao.exibindoOriginal => (
          Icons.translate_rounded,
          textos.seloExibindoOriginalComAcao(idioma: siglaIdiomaOriginal),
          cores.mossRock,
          aoAlternarOriginal != null,
        ),
      StatusTransparenciaTraducao.originalFallback => (
          Icons.language_rounded,
          textos.originalEm(idioma: siglaIdiomaOriginal),
          cores.ashGrey,
          false,
        ),
      StatusTransparenciaTraducao.nenhum => null,
    };
    if (config == null) return const SizedBox.shrink();
    final (icone, rotulo, corDestaque, interativo) = config;

    final conteudo = Container(
      padding: const EdgeInsetsDirectional.fromSTEB(10, 6, 12, 6),
      decoration: BoxDecoration(
        color: corDestaque.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: corDestaque.withValues(alpha: 0.40)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icone, size: 14, color: corDestaque),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              rotulo,
              style: TextStyle(
                color: cores.chalkWhite.withValues(alpha: 0.92),
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );

    if (!interativo) {
      return Semantics(
        label: rotulo,
        child: conteudo,
      );
    }

    return Semantics(
      button: true,
      label: rotulo,
      child: InkWell(
        key: const Key('selo_transparencia_traducao_acao'),
        borderRadius: BorderRadius.circular(999),
        onTap: aoAlternarOriginal,
        child: conteudo,
      ),
    );
  }
}
