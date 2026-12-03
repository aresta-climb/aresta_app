// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../data/modelos/modelos_contribuicoes_time.dart';
import '../../theme/cores_app.dart';

/// Grade de fotos do mesmo tamanho, em ordem alfabética, sem cargos nem destaque individual.
///
/// Anima a entrada escalonada de cada avatar, uma flutuação senoidal suave fora de fase
/// (sem reconstruir a árvore pai) e uma onda expansiva ao toque.
class GradeContribuidores extends StatelessWidget {
  final List<MembroContribuidor> membros;
  final String? membroSelecionadoId;
  final Animation<double> animacaoEntrada;
  final ValueListenable<double>? faseFlutuacao;
  final ValueChanged<String> aoTocarMembro;

  const GradeContribuidores({
    super.key,
    required this.membros,
    this.membroSelecionadoId,
    this.animacaoEntrada = kAlwaysCompleteAnimation,
    this.faseFlutuacao,
    required this.aoTocarMembro,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 22,
      runSpacing: 22,
      children: [
        for (var i = 0; i < membros.length; i++)
          _ItemAvatarContribuidor(
            indice: i,
            membro: membros[i],
            selecionado: membros[i].id == membroSelecionadoId,
            animacaoEntrada: animacaoEntrada,
            faseFlutuacao: faseFlutuacao,
            aoTocar: () => aoTocarMembro(membros[i].id),
          ),
      ],
    );
  }
}

class _ItemAvatarContribuidor extends StatefulWidget {
  final int indice;
  final MembroContribuidor membro;
  final bool selecionado;
  final Animation<double> animacaoEntrada;
  final ValueListenable<double>? faseFlutuacao;
  final VoidCallback aoTocar;

  const _ItemAvatarContribuidor({
    required this.indice,
    required this.membro,
    required this.selecionado,
    required this.animacaoEntrada,
    required this.faseFlutuacao,
    required this.aoTocar,
  });

  @override
  State<_ItemAvatarContribuidor> createState() =>
      _ItemAvatarContribuidorState();
}

class _ItemAvatarContribuidorState extends State<_ItemAvatarContribuidor>
    with SingleTickerProviderStateMixin {
  bool _pressionado = false;
  late final AnimationController _controladorOnda = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 440),
  );

  @override
  void dispose() {
    _controladorOnda.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;
    final escalaToque = _pressionado
        ? 0.90
        : (widget.selecionado ? 1.07 : 1.0);
    final escutaveis = Listenable.merge([
      widget.animacaoEntrada,
      widget.faseFlutuacao,
      _controladorOnda,
    ]);

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: escutaveis,
        builder: (context, _) {
          final vEntrada = widget.animacaoEntrada.value.clamp(0.0, 1.0);
          final ini = (0.06 + widget.indice * 0.10).clamp(0.0, 0.55);
          final fim = (ini + 0.44).clamp(0.0, 1.0);
          final tEscala = Interval(
            ini,
            fim,
            curve: Curves.easeOutBack,
          ).transform(vEntrada);
          final tOpacidade = Interval(
            ini,
            fim,
            curve: Curves.easeOut,
          ).transform(vEntrada);

          final fase = widget.faseFlutuacao?.value ?? 0.0;
          final dyFlutuacao = fase == 0.0
              ? 0.0
              : math.sin(fase * 1.35 + widget.indice * 1.65) * 2.8;
          final dyEntrada = (1.0 - tOpacidade) * 18.0;

          return Opacity(
            opacity: tOpacidade,
            child: Transform.translate(
              offset: Offset(0, dyEntrada + dyFlutuacao),
              child: Transform.scale(
                scale: 0.68 + 0.32 * tEscala,
                child: Semantics(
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
                      _controladorOnda.forward(from: 0.0);
                      widget.aoTocar();
                    },
                    child: AnimatedScale(
                      scale: escalaToque,
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutBack,
                      child: SizedBox(
                        width: 92,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CustomPaint(
                              foregroundPainter: _PintorOndaAvatar(
                                progresso: _controladorOnda.value,
                                cor: cores.dryMoss,
                              ),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 240),
                                curve: Curves.easeOutCubic,
                                padding: const EdgeInsets.all(3.0),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: widget.selecionado
                                        ? cores.dryMoss
                                        : cores.chalkWhite
                                            .withValues(alpha: 0.24),
                                    width: widget.selecionado ? 2.0 : 1.2,
                                  ),
                                  boxShadow: widget.selecionado
                                      ? [
                                          BoxShadow(
                                            color: cores.dryMoss
                                                .withValues(alpha: 0.35),
                                            blurRadius: 14,
                                            spreadRadius: 1,
                                          ),
                                        ]
                                      : const [],
                                ),
                                child: CircleAvatar(
                                  radius: 34,
                                  backgroundColor: cores.slateBlue,
                                  backgroundImage:
                                      AssetImage(widget.membro.foto),
                                ),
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
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PintorOndaAvatar extends CustomPainter {
  final double progresso;
  final Color cor;

  const _PintorOndaAvatar({required this.progresso, required this.cor});

  @override
  void paint(Canvas canvas, Size size) {
    if (progresso <= 0.0 || progresso >= 1.0) return;
    final t = Curves.easeOutCubic.transform(progresso);
    final centro = size.center(Offset.zero);
    final raioBase = size.shortestSide * 0.5;
    final pintura = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2 * (1.0 - t) + 0.6
      ..color = cor.withValues(alpha: (1.0 - t) * 0.65);
    canvas.drawCircle(centro, raioBase + 16.0 * t, pintura);
  }

  @override
  bool shouldRepaint(covariant _PintorOndaAvatar oldDelegate) =>
      oldDelegate.progresso != progresso;
}
