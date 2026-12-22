// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../i18n/generated/strings.g.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../theme/cores_app.dart';

/// Cartão declarativo na tela de Configurações para alternância direta entre os 9 idiomas do app.
class CartaoPreferenciaIdioma extends StatelessWidget {
  final ControladorIdiomaApp? controlador;

  const CartaoPreferenciaIdioma({
    super.key,
    this.controlador,
  });

  ControladorIdiomaApp get _ctrl =>
      controlador ?? ControladorIdiomaApp.instancia;

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;
    return ValueListenableBuilder<IdiomaApp>(
      valueListenable: _ctrl.notificadorIdioma,
      builder: (context, idiomaAtual, _) {
        final textos = AppLocaleUtils.parse(idiomaAtual.codigoIso).translations;
        final titulo = textos.configuracoes.idiomaTitulo;
        final subtitulo = textos.configuracoes.idiomaSubtitulo;

        return Container(
          key: const Key('cartao_preferencia_idioma'),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: cores.caveShadow,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: cores.graniteEdge),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.language_rounded,
                    color: cores.rustIron,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    titulo,
                    style: TextStyle(
                      color: cores.chalkWhite,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                subtitulo,
                style: TextStyle(
                  color: cores.ashGrey,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final opcao in IdiomaApp.values)
                    _BolhaIdiomaConfig(
                      idioma: opcao,
                      selecionado: opcao == idiomaAtual,
                      aoTocar: () {
                        HapticFeedback.selectionClick();
                        _ctrl.definirIdioma(opcao);
                      },
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BolhaIdiomaConfig extends StatelessWidget {
  final IdiomaApp idioma;
  final bool selecionado;
  final VoidCallback aoTocar;

  const _BolhaIdiomaConfig({
    required this.idioma,
    required this.selecionado,
    required this.aoTocar,
  });

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;
    return InkWell(
      key: Key('chip_config_idioma_${idioma.codigoIso}'),
      borderRadius: BorderRadius.circular(999),
      onTap: aoTocar,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selecionado
              ? cores.rustIron.withValues(alpha: 0.18)
              : cores.deepBasalt,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selecionado ? cores.rustIron : cores.graniteEdge,
            width: selecionado ? 1.4 : 1.0,
          ),
        ),
        child: Text(
          idioma.rotuloSeletor,
          style: TextStyle(
            color: cores.chalkWhite,
            fontSize: 12.5,
            fontWeight: selecionado ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
