// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';

import '../../data/modelos/modelos_contribuicoes_time.dart';
import '../../idioma/tradutor_app.dart';
import '../../theme/cores_app.dart';

/// Seção de reconhecimento às pessoas conquistadoras, autoras e associações locais
/// registradas nos arquivos `croqui.yaml` do `aresta_db`.
class SecaoCreditosMantenedoresCroqui extends StatelessWidget {
  /// Guia oficial no GitHub explicando como autores originais reivindicam revisão via CODEOWNERS.
  static const String urlGuiaAutoresArestaDb =
      'https://github.com/aresta-climb/aresta_db/blob/main/AUTORES.md';

  final List<CreditoCroqui> creditos;
  final void Function(String url, String servico) aoAbrirLink;

  const SecaoCreditosMantenedoresCroqui({
    super.key,
    required this.creditos,
    required this.aoAbrirLink,
  });

  @override
  Widget build(BuildContext context) {
    if (creditos.isEmpty) return const SizedBox.shrink();
    context.idiomaApp;
    final cores = context.colors;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        color: cores.deepBasalt.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: cores.graniteEdge),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.terrain_rounded, size: 18, color: cores.dryMoss),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  tr(ChaveTexto.timeMantenedoresTitulo),
                  style: TextStyle(
                    color: cores.dryMoss,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.1,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            tr(ChaveTexto.timeMantenedoresSubtitulo),
            style: TextStyle(
              color: cores.ashGrey,
              fontSize: 12,
              height: 1.38,
            ),
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < creditos.length; i++) ...[
            if (i > 0)
              Divider(
                height: 16,
                thickness: 0.6,
                color: cores.graniteEdge.withValues(alpha: 0.65),
              ),
            _LinhaCreditoCroqui(credito: creditos[i]),
          ],
          const SizedBox(height: 14),
          InkWell(
            key: const Key('botao_reivindicar_autoria_croqui'),
            borderRadius: BorderRadius.circular(14),
            onTap: () => aoAbrirLink(urlGuiaAutoresArestaDb, 'Autores Aresta'),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: cores.darkPine.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: cores.graniteEdge),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.verified_user_outlined,
                    size: 15,
                    color: cores.dryMoss,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      tr(ChaveTexto.timeMantenedoresReivindicar),
                      style: TextStyle(
                        color: cores.chalkWhite,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.open_in_new_rounded,
                    size: 14,
                    color: cores.ashGrey,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LinhaCreditoCroqui extends StatelessWidget {
  final CreditoCroqui credito;

  const _LinhaCreditoCroqui({required this.credito});

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          credito.nomeCroqui,
          style: TextStyle(
            color: cores.chalkWhite,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          credito.mantenedores.join(' • '),
          style: TextStyle(
            color: cores.ashGrey,
            fontSize: 11.5,
            height: 1.32,
          ),
        ),
      ],
    );
  }
}
