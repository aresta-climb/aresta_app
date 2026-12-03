// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';

import '../../data/modelos/modelos_contribuicoes_time.dart';
import '../../idioma/tradutor_app.dart';
import '../../theme/cores_app.dart';

/// Seção de reconhecimento às pessoas conquistadoras, autoras e associações locais
/// registradas nos arquivos `croqui.yaml` do `aresta_db`.
///
/// Exibe inicialmente até [limiteInicialVisivel] croquis e anima suavemente a
/// expansão/recolhimento da lista completa com [AnimatedSize] e rotação do chevron.
class SecaoCreditosMantenedoresCroqui extends StatefulWidget {
  /// Guia oficial no GitHub explicando como autores originais reivindicam revisão via CODEOWNERS.
  static const String urlGuiaAutoresArestaDb =
      'https://github.com/aresta-climb/aresta_db/blob/main/AUTORES.md';

  /// Quantidade de croquis visíveis antes de expandir a lista completa.
  static const int limiteInicialVisivel = 6;

  final List<CreditoCroqui> creditos;
  final void Function(String url, String servico) aoAbrirLink;

  const SecaoCreditosMantenedoresCroqui({
    super.key,
    required this.creditos,
    required this.aoAbrirLink,
  });

  @override
  State<SecaoCreditosMantenedoresCroqui> createState() =>
      _SecaoCreditosMantenedoresCroquiState();
}

class _SecaoCreditosMantenedoresCroquiState
    extends State<SecaoCreditosMantenedoresCroqui> {
  bool _expandido = false;
  bool _reivindicarPressionado = false;

  @override
  Widget build(BuildContext context) {
    if (widget.creditos.isEmpty) return const SizedBox.shrink();
    context.idiomaApp;
    final cores = context.colors;
    final temMais =
        widget.creditos.length > SecaoCreditosMantenedoresCroqui.limiteInicialVisivel;
    final visiveis = (_expandido || !temMais)
        ? widget.creditos
        : widget.creditos
            .take(SecaoCreditosMantenedoresCroqui.limiteInicialVisivel)
            .toList();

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
          AnimatedSize(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOutCubic,
            alignment: Alignment.topCenter,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < visiveis.length; i++) ...[
                  if (i > 0)
                    Divider(
                      height: 16,
                      thickness: 0.6,
                      color: cores.graniteEdge.withValues(alpha: 0.65),
                    ),
                  _LinhaCreditoCroqui(credito: visiveis[i]),
                ],
              ],
            ),
          ),
          if (temMais) ...[
            const SizedBox(height: 12),
            InkWell(
              key: const Key('botao_alternar_expansao_mantenedores'),
              borderRadius: BorderRadius.circular(12),
              onTap: () => setState(() => _expandido = !_expandido),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        _expandido
                            ? tr(ChaveTexto.timeMantenedoresMostrarMenos)
                            : tr(
                                ChaveTexto.timeMantenedoresVerTodos,
                                {'n': '${widget.creditos.length}'},
                              ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: cores.dryMoss,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    AnimatedRotation(
                      turns: _expandido ? 0.5 : 0.0,
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOutCubic,
                      child: Icon(
                        Icons.expand_more_rounded,
                        size: 18,
                        color: cores.dryMoss,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          AnimatedScale(
            scale: _reivindicarPressionado ? 0.96 : 1.0,
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOutBack,
            child: InkWell(
              key: const Key('botao_reivindicar_autoria_croqui'),
              borderRadius: BorderRadius.circular(14),
              onHighlightChanged: (ativo) =>
                  setState(() => _reivindicarPressionado = ativo),
              onTap: () => widget.aoAbrirLink(
                SecaoCreditosMantenedoresCroqui.urlGuiaAutoresArestaDb,
                'Autores Aresta',
              ),
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
