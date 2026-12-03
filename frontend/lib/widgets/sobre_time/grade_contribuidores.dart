// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';

import '../../data/modelos/modelos_contribuicoes_time.dart';
import '../../theme/cores_app.dart';

/// Grade de fotos do mesmo tamanho, em ordem alfabética, sem cargos nem destaque individual.
///
/// Mostra apenas o primeiro nome para manter o foco no coletivo; o nome completo,
/// as áreas e a linha do tempo aparecem ao tocar na foto, com resposta elástica ao toque.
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
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 22,
      runSpacing: 22,
      children: [
        for (final membro in membros)
          _ItemAvatarContribuidor(
            membro: membro,
            selecionado: membro.id == membroSelecionadoId,
            aoTocar: () => aoTocarMembro(membro.id),
          ),
      ],
    );
  }
}

class _ItemAvatarContribuidor extends StatefulWidget {
  final MembroContribuidor membro;
  final bool selecionado;
  final VoidCallback aoTocar;

  const _ItemAvatarContribuidor({
    required this.membro,
    required this.selecionado,
    required this.aoTocar,
  });

  @override
  State<_ItemAvatarContribuidor> createState() =>
      _ItemAvatarContribuidorState();
}

class _ItemAvatarContribuidorState extends State<_ItemAvatarContribuidor> {
  bool _pressionado = false;

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;
    final escala = _pressionado
        ? 0.90
        : (widget.selecionado ? 1.07 : 1.0);

    return Semantics(
      button: true,
      label: widget.membro.nome,
      excludeSemantics: true,
      child: GestureDetector(
        key: Key('avatar_contribuidor_${widget.membro.id}'),
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressionado = true),
        onTapCancel: () => setState(() => _pressionado = false),
        onTapUp: (_) {
          setState(() => _pressionado = false);
          widget.aoTocar();
        },
        child: AnimatedScale(
          scale: escala,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutBack,
          child: SizedBox(
            width: 92,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.all(3.0),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: widget.selecionado
                          ? cores.dryMoss
                          : cores.chalkWhite.withValues(alpha: 0.24),
                      width: widget.selecionado ? 2.0 : 1.2,
                    ),
                    boxShadow: widget.selecionado
                        ? [
                            BoxShadow(
                              color: cores.dryMoss.withValues(alpha: 0.35),
                              blurRadius: 14,
                              spreadRadius: 1,
                            ),
                          ]
                        : const [],
                  ),
                  child: CircleAvatar(
                    radius: 34,
                    backgroundColor: cores.slateBlue,
                    backgroundImage: AssetImage(widget.membro.foto),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  widget.membro.nome.split(' ').first,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: widget.selecionado
                        ? cores.dryMoss
                        : cores.chalkWhite,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
