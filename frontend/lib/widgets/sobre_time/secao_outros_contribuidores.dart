// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';

import '../../data/modelos/modelos_contribuicoes_time.dart';
import '../../i18n/generated/strings.g.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../theme/cores_app.dart';

/// Seção discreta de reconhecimento às pessoas que contribuíram em fases anteriores
/// do Aresta, apresentada ao final da página com o mesmo peso visual dos créditos de
/// mantenedores e autores de croquis.
class SecaoOutrosContribuidores extends StatelessWidget {
  final List<MembroContribuidor> membros;
  final ValueChanged<String> aoTocarMembro;

  const SecaoOutrosContribuidores({
    super.key,
    required this.membros,
    required this.aoTocarMembro,
  });

  @override
  Widget build(BuildContext context) {
    if (membros.isEmpty) return const SizedBox.shrink();
    context.idiomaApp;
    final cores = context.colors;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsetsDirectional.fromSTEB(18, 18, 18, 14),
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
                Icons.people_outline_rounded,
                size: 18,
                color: cores.dryMoss,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  t.comunidade.timeOutrosContribuidoresTitulo,
                  style: TextStyle(
                    color: cores.dryMoss,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            t.comunidade.timeOutrosContribuidoresSubtitulo,
            style: TextStyle(
              color: cores.ashGrey,
              fontSize: 12,
              height: 1.38,
            ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < membros.length; i++) ...[
            if (i > 0)
              Divider(
                height: 14,
                thickness: 0.6,
                color: cores.graniteEdge.withValues(alpha: 0.65),
              ),
            _LinhaOutroContribuidor(
              membro: membros[i],
              aoTocar: () => aoTocarMembro(membros[i].id),
            ),
          ],
        ],
      ),
    );
  }
}

class _LinhaOutroContribuidor extends StatelessWidget {
  final MembroContribuidor membro;
  final VoidCallback aoTocar;

  const _LinhaOutroContribuidor({
    required this.membro,
    required this.aoTocar,
  });

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;
    final areas = membro.areas.map((a) => a.rotulo).join(' • ');

    return InkWell(
      key: Key('avatar_contribuidor_${membro.id}'),
      borderRadius: BorderRadius.circular(10),
      onTap: aoTocar,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    membro.nome,
                    style: TextStyle(
                      color: cores.chalkWhite,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    areas,
                    style: TextStyle(
                      color: cores.ashGrey,
                      fontSize: 11.5,
                      height: 1.32,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 16,
              color: cores.ashGrey,
            ),
          ],
        ),
      ),
    );
  }
}
