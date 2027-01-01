// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../theme/cores_app.dart';
import '../../utils/extrator_detalhes_tecnicos_via.dart';
import 'grafico_consenso_grau_via.dart';

/// Cartão declarativo estático (Dumb UI) destacando o Grau Oficial, as Proteções
/// fixas (quando cadastradas) e o Consenso da Comunidade em formato compacto.
class CartaoGrauVia extends StatelessWidget {
  /// Rótulo superior da coluna oficial (`'GRAU OFICIAL'` ou `'GRAU MÁXIMO'`).
  final String rotuloGrauOficial;

  /// Valor textual do grau oficial, ou `null` quando indefinido.
  final String? grauOficial;

  /// Subtítulo contextual do grau oficial.
  final String complementoGrauOficial;

  /// Atributo de proteções fixas (`X+Y`) exibido em destaque ao lado do grau oficial.
  final AtributoTecnicoVia? atributoProtecoes;

  /// Apresentação pré-calculada do consenso comunitário (quando habilitado).
  final ApresentacaoConsensoGrauVia? apresentacaoConsenso;

  /// Cria uma instância de [CartaoGrauVia].
  const CartaoGrauVia({
    super.key,
    required this.rotuloGrauOficial,
    required this.grauOficial,
    required this.complementoGrauOficial,
    this.atributoProtecoes,
    this.apresentacaoConsenso,
  });

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;
    final consenso = apresentacaoConsenso;
    final protecoes = atributoProtecoes;

    final blocoOficial = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 16,
          alignment: AlignmentDirectional.centerStart,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              rotuloGrauOficial,
              maxLines: 1,
              style: TextStyle(
                color: cores.ashGrey,
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Container(
          height: 34,
          alignment: AlignmentDirectional.centerStart,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Text(
              grauOficial ?? '—',
              style: TextStyle(
                color: cores.chalkWhite,
                fontSize: 26,
                fontWeight: FontWeight.w900,
                height: 1.1,
              ),
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          complementoGrauOficial,
          style: TextStyle(color: cores.ashGrey, fontSize: 11, height: 1.25),
        ),
      ],
    );

    final Widget topoPrincipal = protecoes == null
        ? blocoOficial
        : LayoutBuilder(
            builder: (context, restricoes) {
              final blocoProtecoes = _BlocoProtecoesTopo(atributo: protecoes);
              if (restricoes.maxWidth < 260) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    blocoOficial,
                    Divider(color: cores.graniteEdge, height: 16),
                    blocoProtecoes,
                  ],
                );
              }
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 3, child: blocoOficial),
                    VerticalDivider(
                      color: cores.graniteEdge,
                      width: 24,
                      thickness: 1,
                    ),
                    Expanded(flex: 2, child: blocoProtecoes),
                  ],
                ),
              );
            },
          );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cores.deepBasalt.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cores.graniteEdge),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          topoPrincipal,
          if (consenso != null) ...[
            Divider(color: cores.graniteEdge, height: 18),
            if (consenso.possuiVotos)
              _BlocoConsensoAtivoCompacto(apresentacao: consenso)
            else
              _FaixaConsensoCompacta(apresentacao: consenso),
          ],
        ],
      ),
    );
  }
}

class _BlocoProtecoesTopo extends StatelessWidget {
  final AtributoTecnicoVia atributo;

  const _BlocoProtecoesTopo({required this.atributo});

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;
    return Column(
      key: const Key('bloco_protecoes_destaque_via'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 16,
          alignment: AlignmentDirectional.centerStart,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.shield_outlined,
                  size: 13,
                  color: AppColors.brandColor,
                ),
                const SizedBox(width: 4),
                Text(
                  atributo.rotulo,
                  maxLines: 1,
                  style: TextStyle(
                    color: cores.ashGrey,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 4),
        Container(
          height: 34,
          alignment: AlignmentDirectional.centerStart,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Text(
                atributo.valor,
                style: TextStyle(
                  color: cores.chalkWhite,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  height: 1.1,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FaixaConsensoCompacta extends StatelessWidget {
  final ApresentacaoConsensoGrauVia apresentacao;

  const _FaixaConsensoCompacta({required this.apresentacao});

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;
    return Column(
      key: const Key('faixa_consenso_compacta_via'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              context.textos.via.consensoComunidade,
              style: TextStyle(
                color: cores.rustIron,
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              '•',
              style: TextStyle(
                color: cores.ashGrey,
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              apresentacao.rotuloEstadoSemConsenso,
              style: TextStyle(
                color: cores.chalkWhite.withValues(alpha: 0.85),
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          apresentacao.subtituloTendencia,
          style: TextStyle(color: cores.ashGrey, fontSize: 11, height: 1.2),
        ),
      ],
    );
  }
}

class _BlocoConsensoAtivoCompacto extends StatelessWidget {
  final ApresentacaoConsensoGrauVia apresentacao;

  const _BlocoConsensoAtivoCompacto({required this.apresentacao});

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;
    return Column(
      key: const Key('bloco_consenso_ativo_via'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          context.textos.via.consensoComunidade,
          style: TextStyle(
            color: cores.rustIron,
            fontSize: 10,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnelConsensoGrauVia(
                  apresentacao: apresentacao,
                  tamanho: 22,
                ),
                const SizedBox(width: 6),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    apresentacao.grauSugerido!,
                    style: TextStyle(
                      color: cores.chalkWhite,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      height: 1.1,
                    ),
                  ),
                ),
              ],
            ),
            Text(
              apresentacao.subtituloTendencia,
              style: TextStyle(
                color: cores.ashGrey,
                fontSize: 11,
                height: 1.25,
              ),
            ),
          ],
        ),
        if (apresentacao.faixasDistribuicao.isNotEmpty) ...[
          const SizedBox(height: 10),
          BarrasDistribuicaoGrauVia(apresentacao: apresentacao),
        ],
      ],
    );
  }
}
