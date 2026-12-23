// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';

import '../../data/modelos/modelos_contribuicoes_time.dart';
import '../../i18n/generated/strings.g.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../theme/cores_app.dart';
import '../../utils/formatador_data_contribuicao.dart';

/// Cartão compacto com a frase e a linha horizontal animada do tempo de participação no projeto.
///
/// Todos os contribuidores ocupam a mesma largura de barra (sem comparação de tamanho),
/// conectando o marco inicial ao marco final (ou `presente` quando segue em atividade).
class BarraPeriodoContribuidor extends StatelessWidget {
  final MembroContribuidor membro;
  final IdiomaApp idioma;
  final Animation<double> progressoEntrada;

  const BarraPeriodoContribuidor({
    super.key,
    required this.membro,
    required this.idioma,
    this.progressoEntrada = kAlwaysCompleteAnimation,
  });

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;
    final corDestaque = corAreaContribuicao(membro.areas.first);
    final rotuloInicio = formatarMarcoTemporalContribuicao(
      membro.inicioProjeto.data,
      membro.inicioProjeto.precisao,
      idioma,
    );
    final fim = membro.fimProjeto;
    final rotuloFim = fim == null
        ? t.comunidade.timePresente
        : formatarMarcoTemporalContribuicao(fim.data, fim.precisao, idioma);

    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: cores.darkPine.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cores.graniteEdge),
      ),
      child: AnimatedBuilder(
        animation: progressoEntrada,
        builder: (context, _) {
          final v = progressoEntrada.value.clamp(0.0, 1.0);
          final escalaPonto = Curves.easeOutBack.transform(
            (v * 1.35).clamp(0.0, 1.0),
          );
          final fatorLinha = Curves.easeOutCubic.transform(
            ((v - 0.10) / 0.90).clamp(0.0, 1.0),
          );

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.schedule_rounded, size: 15, color: cores.dryMoss),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      formatarPeriodoNoProjeto(membro, idioma),
                      style: TextStyle(
                        color: cores.chalkWhite,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _PontoMarco(
                    cor: corDestaque,
                    preenchido: true,
                    escala: escalaPonto,
                    intensidadeBrilho: v,
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Stack(
                        alignment: AlignmentDirectional.centerStart,
                        children: [
                          Container(
                            height: 2,
                            color: cores.graniteEdge.withValues(alpha: 0.65),
                          ),
                          Transform.scale(
                            scaleX: fatorLinha,
                            alignment: AlignmentDirectional.centerStart,
                            child: Container(
                              height: 2.5,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(2),
                                gradient: LinearGradient(
                                  colors: [corDestaque, cores.dryMoss],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  _PontoMarco(
                    cor: membro.emAtividade ? cores.dryMoss : corDestaque,
                    preenchido: membro.emAtividade,
                    escala: escalaPonto,
                    intensidadeBrilho: v,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    rotuloInicio,
                    style: TextStyle(
                      color: cores.ashGrey,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    rotuloFim,
                    style: TextStyle(
                      color: membro.emAtividade ? cores.dryMoss : cores.ashGrey,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PontoMarco extends StatelessWidget {
  final Color cor;
  final bool preenchido;
  final double escala;
  final double intensidadeBrilho;

  const _PontoMarco({
    required this.cor,
    required this.preenchido,
    required this.escala,
    required this.intensidadeBrilho,
  });

  @override
  Widget build(BuildContext context) {
    return Transform.scale(
      scale: escala,
      child: Container(
        width: 11,
        height: 11,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: preenchido ? cor : Colors.transparent,
          border: Border.all(color: cor, width: 2),
          boxShadow: preenchido
              ? [
                  BoxShadow(
                    color: cor.withValues(alpha: 0.42 * intensidadeBrilho),
                    blurRadius: 8,
                    spreadRadius: 1,
                  ),
                ]
              : const [],
        ),
      ),
    );
  }
}

/// Botão destacado de perfil externo (LinkedIn / GitHub) com compressão elástica ao toque.
class BotaoRedeSocialDestacado extends StatefulWidget {
  final Key chave;
  final String rotulo;
  final IconData icone;
  final Color corFundo;
  final Color corTexto;
  final Color corBorda;
  final VoidCallback aoTocar;

  const BotaoRedeSocialDestacado({
    super.key,
    required this.chave,
    required this.rotulo,
    required this.icone,
    required this.corFundo,
    required this.corTexto,
    required this.corBorda,
    required this.aoTocar,
  });

  @override
  State<BotaoRedeSocialDestacado> createState() =>
      _BotaoRedeSocialDestacadoState();
}

class _BotaoRedeSocialDestacadoState extends State<BotaoRedeSocialDestacado> {
  bool _pressionado = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: _pressionado ? 0.92 : 1.0,
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOutBack,
      child: Material(
        color: widget.corFundo,
        borderRadius: BorderRadius.circular(14),
        elevation: 3,
        shadowColor: Colors.black54,
        child: InkWell(
          key: widget.chave,
          onTap: widget.aoTocar,
          onHighlightChanged: (ativo) => setState(() => _pressionado = ativo),
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8.5),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: widget.corBorda.withValues(alpha: 0.55),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(widget.icone, size: 16, color: widget.corTexto),
                const SizedBox(width: 7),
                Text(
                  widget.rotulo,
                  style: TextStyle(
                    color: widget.corTexto,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  Icons.open_in_new_rounded,
                  size: 13,
                  color: widget.corTexto.withValues(alpha: 0.80),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Etiqueta compacta utilizada para identificar as áreas de atuação da pessoa.
class EtiquetaContribuicao extends StatelessWidget {
  final String texto;
  final Color cor;

  const EtiquetaContribuicao({
    super.key,
    required this.texto,
    required this.cor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: cor.withValues(alpha: 0.45)),
      ),
      child: Text(
        texto,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: context.colors.chalkWhite.withValues(alpha: 0.88),
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Cor semântica associada a cada área de contribuição.
Color corAreaContribuicao(AreaContribuicao area) => switch (area) {
      AreaContribuicao.codigo => const Color(0xFF60A5FA),
      AreaContribuicao.design => const Color(0xFFF472B6),
      AreaContribuicao.marketing => const Color(0xFFF59E0B),
      AreaContribuicao.growth => const Color(0xFF34D399),
    };
