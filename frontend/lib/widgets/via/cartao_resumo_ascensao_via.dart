// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../theme/cores_app.dart';

/// Cartão declarativo (Dumb UI) exibido no cabeçalho da `ViaPage` quando o escalador
/// já possui uma cadena ou tentativa registrada na caderneta pessoal para a via ativa.
class CartaoResumoAscensaoVia extends StatelessWidget {
  final String resumoAscensao;
  final String? citacaoNotas;
  final bool isCadena;
  final bool possuiUidCompartilhavel;
  final VoidCallback aoEditarRegistro;
  final VoidCallback aoCompartilharSelo;
  final VoidCallback aoAbrirCaderneta;

  const CartaoResumoAscensaoVia({
    super.key,
    required this.resumoAscensao,
    required this.citacaoNotas,
    required this.isCadena,
    required this.possuiUidCompartilhavel,
    required this.aoEditarRegistro,
    required this.aoCompartilharSelo,
    required this.aoAbrirCaderneta,
  });

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;
    return InkWell(
      onTap: aoEditarRegistro,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isCadena
              ? cores.darkPine.withValues(alpha: 0.7)
              : cores.deepBasalt,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isCadena
                ? cores.fernGreen.withValues(alpha: 0.7)
                : cores.graniteEdge,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isCadena ? Icons.check_circle_rounded : Icons.refresh_rounded,
                  size: 18,
                  color: isCadena ? cores.fernGreen : cores.rustIron,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    resumoAscensao,
                    style: TextStyle(
                      color: cores.chalkWhite,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                ),
                if (possuiUidCompartilhavel)
                  IconButton(
                    key: const Key('btn_compartilhar_selo_ascensao'),
                    icon: Icon(
                      Icons.ios_share_rounded,
                      size: 17,
                      color: cores.chalkWhite.withValues(alpha: 0.85),
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                    visualDensity: VisualDensity.compact,
                    tooltip: context.textos.compartilhamento.seloAscensaoTooltip,
                    onPressed: aoCompartilharSelo,
                  ),
              ],
            ),
            if (citacaoNotas != null) ...[
              const SizedBox(height: 4),
              Text(
                citacaoNotas!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: cores.ashGrey,
                  fontStyle: FontStyle.italic,
                  fontSize: 12,
                ),
              ),
            ],
            const SizedBox(height: 6),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: InkWell(
                key: const Key('btn_ver_caderneta_via'),
                borderRadius: BorderRadius.circular(8),
                onTap: aoAbrirCaderneta,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 2,
                    horizontal: 4,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        context.textos.caderneta.verNaCaderneta,
                        style: TextStyle(
                          color: isCadena ? cores.fernGreen : cores.beastHide,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 16,
                        color: isCadena ? cores.fernGreen : cores.beastHide,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
