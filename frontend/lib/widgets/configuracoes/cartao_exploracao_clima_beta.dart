// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../idioma/tradutor_app.dart';
import '../../theme/cores_app.dart';

/// Cartão declarativo (Dumb UI) na tela de Configurações para ligar ou desligar o
/// novo modo `Explorar` (Globo 3D/2D + Clima e Fogo) e o indicador de umidade na página do pico.
class CartaoExploracaoClimaBeta extends StatelessWidget {
  final bool ativo;
  final ValueChanged<bool> aoAlterar;

  const CartaoExploracaoClimaBeta({
    super.key,
    required this.ativo,
    required this.aoAlterar,
  });

  void _alternar() {
    HapticFeedback.selectionClick();
    aoAlterar(!ativo);
  }

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;
    return Card(
      elevation: 0,
      color: cores.caveShadow,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const Key('cartao_exploracao_clima_beta'),
        onTap: _alternar,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: cores.graniteEdge,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.public_rounded,
                      color: cores.ashGrey,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr(ChaveTexto.configExploracaoClimaBetaTitulo),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          context.tr(ChaveTexto.configExploracaoClimaBetaSub),
                          style: TextStyle(
                            color: cores.ashGrey,
                            fontSize: 12,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      context.tr(ChaveTexto.configExploracaoClimaBetaSwitch),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Switch(
                    key: const Key('switch_exploracao_clima_beta'),
                    value: ativo,
                    onChanged: (novo) {
                      HapticFeedback.selectionClick();
                      aoAlterar(novo);
                    },
                    activeThumbColor: Colors.white,
                    activeTrackColor: Colors.white.withValues(alpha: 0.5),
                    inactiveThumbColor: cores.ashGrey,
                    inactiveTrackColor: cores.graniteEdge,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
