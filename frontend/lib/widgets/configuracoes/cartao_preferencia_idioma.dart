// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../i18n/generated/strings.g.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../theme/cores_app.dart';

/// Cartão declarativo na tela de Configurações para alternância via dropdown entre os 9 idiomas do app.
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
              PopupMenuButton<IdiomaApp>(
                key: const Key('seletor_config_idioma'),
                tooltip: textos.legal.selecionarIdiomaTooltip,
                initialValue: idiomaAtual,
                color: cores.deepBasalt,
                elevation: 6,
                constraints: const BoxConstraints(maxHeight: 280),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: cores.graniteEdge),
                ),
                onSelected: (novoIdioma) {
                  HapticFeedback.selectionClick();
                  _ctrl.definirIdioma(novoIdioma);
                },
                itemBuilder: (context) => [
                  for (final opcao in IdiomaApp.values)
                    PopupMenuItem<IdiomaApp>(
                      key: Key('chip_config_idioma_${opcao.codigoIso}'),
                      value: opcao,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (opcao == idiomaAtual)
                            Icon(
                              Icons.check_rounded,
                              size: 16,
                              color: cores.rustIron,
                            )
                          else
                            const SizedBox(width: 16),
                          const SizedBox(width: 8),
                          Text(
                            opcao.rotuloSeletor,
                            style: TextStyle(
                              color: cores.chalkWhite,
                              fontSize: 13.5,
                              fontWeight: opcao == idiomaAtual
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: cores.deepBasalt,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: cores.graniteEdge),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          idiomaAtual.rotuloSeletor,
                          style: TextStyle(
                            color: cores.chalkWhite,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: cores.ashGrey,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
