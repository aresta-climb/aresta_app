// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';

import '../../data/modelos/modelos_contribuicoes_time.dart';
import '../../theme/cores_app.dart';

/// Lista sóbria e compacta das pessoas atualmente ativas no Aresta, em ordem alfabética,
/// sem hierarquia de cargos nem efeitos chamativos.
class GradeContribuidores extends StatelessWidget {
  final List<MembroContribuidor> membros;
  final String? membroSelecionadoId;
  final ValueChanged<String> aoTocarMembro;

  const GradeContribuidores({
    super.key,
    required this.membros,
    this.membroSelecionadoId,
    required this.aoTocarMembro,
  });

  @override
  Widget build(BuildContext context) {
    if (membros.isEmpty) return const SizedBox.shrink();
    final cores = context.colors;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: cores.caveShadow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cores.graniteEdge),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(
          children: [
            for (var i = 0; i < membros.length; i++) ...[
              if (i > 0)
                Divider(
                  height: 1,
                  thickness: 0.6,
                  indent: 18,
                  endIndent: 18,
                  color: cores.graniteEdge.withValues(alpha: 0.65),
                ),
              _LinhaContribuidorAtivo(
                membro: membros[i],
                selecionado: membros[i].id == membroSelecionadoId,
                aoTocar: () => aoTocarMembro(membros[i].id),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LinhaContribuidorAtivo extends StatelessWidget {
  final MembroContribuidor membro;
  final bool selecionado;
  final VoidCallback aoTocar;

  const _LinhaContribuidorAtivo({
    required this.membro,
    required this.selecionado,
    required this.aoTocar,
  });

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;
    final areas = membro.areas.map((a) => a.rotulo).join(' • ');

    return Semantics(
      button: true,
      label: membro.nome,
      excludeSemantics: true,
      child: InkWell(
        key: Key('avatar_contribuidor_${membro.id}'),
        onTap: aoTocar,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 14, 12),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: cores.slateBlue,
                backgroundImage: AssetImage(membro.foto),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      membro.nome,
                      style: TextStyle(
                        color: selecionado ? cores.dryMoss : cores.chalkWhite,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      areas,
                      style: TextStyle(
                        color: cores.ashGrey,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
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
  }
}
