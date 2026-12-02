// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';

import '../../data/modelos/modelos_estatisticas_clima.dart';
import '../../idioma/tradutor_app.dart';
import '../../theme/cores_app.dart';

/// Cartão de seção padronizado na identidade basalto/ferrugem para a página de estatísticas climáticas.
class CartaoSecaoEstatisticaClima extends StatelessWidget {
  final IconData icone;
  final String titulo;
  final Widget filho;

  const CartaoSecaoEstatisticaClima({
    super.key,
    required this.icone,
    required this.titulo,
    required this.filho,
  });

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cores.caveShadow,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cores.graniteEdge),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(icone, size: 16, color: cores.rustIron),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  titulo,
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    color: cores.chalkWhite,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.7,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          filho,
        ],
      ),
    );
  }
}

/// Cartão de fonte oficial meteorológica ou missão pública da NASA exibido na página de fontes do clima.
class CartaoFonteDadosClima extends StatelessWidget {
  final FonteDadosClimaMapa fonte;

  const CartaoFonteDadosClima({super.key, required this.fonte});

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cores.deepBasalt,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cores.graniteEdge),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            fonte.nome,
            style: TextStyle(
              color: cores.chalkWhite,
              fontSize: 13,
              fontWeight: FontWeight.w800,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 5),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: cores.caveShadow,
              borderRadius: BorderRadius.circular(7),
              border: Border.all(color: cores.graniteEdge),
            ),
            child: Text(
              fonte.resolucaoEspacial,
              style: TextStyle(
                fontFamily: 'monospace',
                color: cores.rustIron,
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 7),
          Text(
            context.tr(fonte.chaveDescricao),
            style: TextStyle(
              color: cores.ashGrey,
              fontSize: 12,
              height: 1.42,
            ),
          ),
        ],
      ),
    );
  }
}
