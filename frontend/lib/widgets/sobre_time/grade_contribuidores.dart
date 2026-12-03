// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';

import '../../data/modelos/modelos_contribuicoes_time.dart';
import '../../theme/cores_app.dart';

/// Grade de fotos do mesmo tamanho, em ordem alfabética, sem cargos nem destaque individual.
///
/// Mostra apenas o primeiro nome para manter o foco no coletivo; o nome completo,
/// as áreas e a linha do tempo aparecem ao tocar na foto.
class GradeContribuidores extends StatelessWidget {
  final List<MembroContribuidor> membros;
  final ValueChanged<String> aoTocarMembro;

  const GradeContribuidores({
    super.key,
    required this.membros,
    required this.aoTocarMembro,
  });

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 22,
      runSpacing: 22,
      children: [
        for (final membro in membros)
          Semantics(
            button: true,
            label: membro.nome,
            excludeSemantics: true,
            child: InkWell(
              key: Key('avatar_contribuidor_${membro.id}'),
              customBorder: const CircleBorder(),
              onTap: () => aoTocarMembro(membro.id),
              child: SizedBox(
                width: 92,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(2.5),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: cores.chalkWhite.withValues(alpha: 0.22),
                        ),
                      ),
                      child: CircleAvatar(
                        radius: 34,
                        backgroundColor: cores.slateBlue,
                        backgroundImage: AssetImage(membro.foto),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      membro.nome.split(' ').first,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: cores.chalkWhite,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
