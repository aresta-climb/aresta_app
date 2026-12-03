// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';

import '../../data/modelos/modelos_contribuicoes_time.dart';
import '../../idioma/tradutor_app.dart';
import '../../theme/cores_app.dart';

/// Nó individual da linha do tempo vertical de contribuições.
///
/// Anima o surgimento elástico do marcador circular com halo luminoso e o
/// crescimento progressivo de cima para baixo do segmento conector vertical.
class NoLinhaTempoContribuidor extends StatelessWidget {
  final String rotuloData;
  final List<ContribuicaoTime> contribuicoes;
  final IdiomaApp idioma;
  final Animation<double> progressoEntrada;
  final bool ultimo;
  final bool pontoVazado;

  const NoLinhaTempoContribuidor({
    super.key,
    required this.rotuloData,
    required this.contribuicoes,
    required this.idioma,
    this.progressoEntrada = kAlwaysCompleteAnimation,
    required this.ultimo,
    this.pontoVazado = false,
  });

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;
    final corPonto = corAreaContribuicao(contribuicoes.first.area);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 22,
            child: AnimatedBuilder(
              animation: progressoEntrada,
              builder: (context, _) {
                final v = progressoEntrada.value.clamp(0.0, 1.0);
                final escalaPonto = Curves.easeOutBack.transform(
                  (v * 1.35).clamp(0.0, 1.0),
                );
                final fatorLinha = Curves.easeOutCubic.transform(
                  ((v - 0.14) / 0.86).clamp(0.0, 1.0),
                );
                return Column(
                  children: [
                    const SizedBox(height: 3),
                    Transform.scale(
                      scale: escalaPonto,
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: pontoVazado ? Colors.transparent : corPonto,
                          border: Border.all(color: corPonto, width: 2),
                          boxShadow: pontoVazado
                              ? const []
                              : [
                                  BoxShadow(
                                    color: corPonto.withValues(alpha: 0.42 * v),
                                    blurRadius: 8,
                                    spreadRadius: 1,
                                  ),
                                ],
                        ),
                      ),
                    ),
                    if (!ultimo)
                      Expanded(
                        child: Transform.scale(
                          scaleY: fatorLinha,
                          alignment: Alignment.topCenter,
                          child: Container(
                            width: 2,
                            color: cores.graniteEdge,
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    rotuloData,
                    style: TextStyle(
                      color: cores.dryMoss,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 6),
                  for (final c in contribuicoes)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: switch (c) {
                        ContribuicaoGit() => _ConteudoGit(contribuicao: c),
                        ContribuicaoRegistroEquipe() => _ConteudoRegistro(
                            contribuicao: c,
                            idioma: idioma,
                          ),
                      },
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
                    letterSpacing: 0.2,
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

/// Etiqueta compacta reutilizada para áreas de atuação, fonte (`git`/equipe) e escopos.
class EtiquetaContribuicao extends StatelessWidget {
  final String texto;
  final Color cor;
  final IconData? icone;

  const EtiquetaContribuicao({
    super.key,
    required this.texto,
    required this.cor,
    this.icone,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: cor.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icone != null) ...[
            Icon(icone, size: 11, color: cor),
            const SizedBox(width: 3),
          ],
          Flexible(
            child: Text(
              texto,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: context.colors.chalkWhite.withValues(alpha: 0.86),
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Cor semântica associada a cada área de contribuição na linha do tempo.
Color corAreaContribuicao(AreaContribuicao area) => switch (area) {
      AreaContribuicao.codigo => const Color(0xFF60A5FA),
      AreaContribuicao.design => const Color(0xFFF472B6),
      AreaContribuicao.marketing => const Color(0xFFF59E0B),
      AreaContribuicao.growth => const Color(0xFF34D399),
    };

class _ConteudoGit extends StatelessWidget {
  final ContribuicaoGit contribuicao;

  const _ConteudoGit({required this.contribuicao});

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;
    final total = contribuicao.totalCommits;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          total == 1
              ? tr(
                  ChaveTexto.timeContribuicaoGitRepoUma,
                  {'repo': contribuicao.repositorio},
                )
              : tr(
                  ChaveTexto.timeContribuicoesGitRepo,
                  {'n': '$total', 'repo': contribuicao.repositorio},
                ),
          style: TextStyle(color: cores.chalkWhite, fontSize: 13.5),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 5,
          runSpacing: 5,
          children: [
            EtiquetaContribuicao(
              texto: tr(ChaveTexto.timeFonteGit),
              cor: cores.ashGrey,
              icone: Icons.commit,
            ),
            for (final escopo in contribuicao.escopos)
              EtiquetaContribuicao(texto: escopo, cor: cores.slateBlue),
          ],
        ),
      ],
    );
  }
}

class _ConteudoRegistro extends StatelessWidget {
  final ContribuicaoRegistroEquipe contribuicao;
  final IdiomaApp idioma;

  const _ConteudoRegistro({required this.contribuicao, required this.idioma});

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          contribuicao.textoNoIdioma(idioma),
          style: TextStyle(
            color: cores.chalkWhite,
            fontSize: 13.5,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 5,
          children: [
            EtiquetaContribuicao(
              texto: tr(ChaveTexto.timeFonteRegistroEquipe),
              cor: cores.ashGrey,
              icone: Icons.groups_rounded,
            ),
            EtiquetaContribuicao(
              texto: contribuicao.area.rotulo,
              cor: corAreaContribuicao(contribuicao.area),
            ),
          ],
        ),
      ],
    );
  }
}
