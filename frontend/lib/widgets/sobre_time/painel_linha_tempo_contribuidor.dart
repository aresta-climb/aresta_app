// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';

import '../../data/modelos/modelos_contribuicoes_time.dart';
import '../../i18n/generated/strings.g.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../theme/cores_app.dart';
import 'barra_periodo_contribuidor.dart';

/// Painel inferior animado exibindo o período no projeto e o resumo geral de uma pessoa.
///
/// Sem contadores de commits nem destaque hierárquico: apresenta o nome, as áreas,
/// os links de perfil, a barra de tempo no projeto e um único parágrafo descritivo.
class PainelLinhaTempoContribuidor extends StatelessWidget {
  final MembroContribuidor membro;
  final Animation<double> animacaoEntrada;
  final VoidCallback aoFechar;
  final void Function(String url, String rede) aoAbrirLink;
  final GestureDragUpdateCallback? aoArrastarVertical;
  final GestureDragEndCallback? aoSoltarArrastoVertical;

  const PainelLinhaTempoContribuidor({
    super.key,
    required this.membro,
    this.animacaoEntrada = kAlwaysCompleteAnimation,
    required this.aoFechar,
    required this.aoAbrirLink,
    this.aoArrastarVertical,
    this.aoSoltarArrastoVertical,
  });

  static Animation<double> _intervalo(
    Animation<double> base,
    double inicio,
    double fim,
  ) =>
      base.drive(CurveTween(curve: Interval(inicio, fim)));

  @override
  Widget build(BuildContext context) {
    final idioma = context.idiomaApp;
    final cores = context.colors;
    final animacaoBarra = _intervalo(animacaoEntrada, 0.08, 0.72);
    final animacaoResumo = _intervalo(animacaoEntrada, 0.22, 0.92);

    return Container(
      key: const Key('painel_linha_tempo_contribuidor'),
      decoration: BoxDecoration(
        color: cores.deepBasalt.withValues(alpha: 0.97),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: cores.graniteEdge),
        boxShadow: const [
          BoxShadow(
            color: Color(0xBD000000),
            blurRadius: 28,
            offset: Offset(0, -8),
          ),
        ],
      ),
      child: Column(
        children: [
          GestureDetector(
            key: const Key('alca_arrasto_linha_tempo'),
            behavior: HitTestBehavior.translucent,
            onVerticalDragUpdate: aoArrastarVertical,
            onVerticalDragEnd: aoSoltarArrastoVertical,
            child: _Cabecalho(
              membro: membro,
              animacaoEntrada: animacaoEntrada,
              aoFechar: aoFechar,
              aoAbrirLink: aoAbrirLink,
            ),
          ),
          Divider(height: 1, color: cores.graniteEdge),
          Expanded(
            child: ListView(
              key: const Key('lista_linha_tempo_contribuidor'),
              padding: const EdgeInsetsDirectional.fromSTEB(20, 18, 20, 32),
              children: [
                _EntradaCascata(
                  progresso: animacaoBarra,
                  child: BarraPeriodoContribuidor(
                    membro: membro,
                    idioma: idioma,
                    progressoEntrada: animacaoBarra,
                  ),
                ),
                const SizedBox(height: 16),
                _EntradaCascata(
                  progresso: animacaoResumo,
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: cores.deepBasalt,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: cores.graniteEdge),
                    ),
                    child: Text(
                      membro.resumoLocalizado(context.textos),
                      style: TextStyle(
                        color: cores.chalkWhite.withValues(alpha: 0.92),
                        fontSize: 14,
                        height: 1.55,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EntradaCascata extends StatelessWidget {
  final Animation<double> progresso;
  final Widget child;

  const _EntradaCascata({
    required this.progresso,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: progresso,
      child: child,
      builder: (context, filho) {
        final t = Curves.easeOutCubic.transform(progresso.value.clamp(0.0, 1.0));
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, (1.0 - t) * 18.0),
            child: filho,
          ),
        );
      },
    );
  }
}

class _Cabecalho extends StatelessWidget {
  final MembroContribuidor membro;
  final Animation<double> animacaoEntrada;
  final VoidCallback aoFechar;
  final void Function(String url, String rede) aoAbrirLink;

  const _Cabecalho({
    required this.membro,
    required this.animacaoEntrada,
    required this.aoFechar,
    required this.aoAbrirLink,
  });

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;
    final temRedes = membro.linkedin.isNotEmpty || membro.github.isNotEmpty;

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 16, 8, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 38,
              height: 4,
              margin: const EdgeInsetsDirectional.only(end: 12, bottom: 14),
              decoration: BoxDecoration(
                color: cores.graniteEdge,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AnimatedBuilder(
                animation: animacaoEntrada,
                builder: (context, filho) {
                  final t = Curves.easeOutBack.transform(
                    animacaoEntrada.value.clamp(0.0, 1.0),
                  );
                  return Transform.scale(
                    scale: 0.76 + 0.24 * t,
                    child: filho,
                  );
                },
                child: Container(
                  padding: const EdgeInsets.all(2.5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: cores.dryMoss.withValues(alpha: 0.65),
                      width: 1.6,
                    ),
                  ),
                  child: CircleAvatar(
                    radius: 30,
                    backgroundColor: cores.slateBlue,
                    backgroundImage: AssetImage(membro.foto),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      membro.nome,
                      style: TextStyle(
                        color: cores.chalkWhite,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final area in membro.areas)
                          EtiquetaContribuicao(
                            texto: area.rotulo,
                            cor: corAreaContribuicao(area),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                key: const Key('botao_fechar_linha_tempo'),
                tooltip: t.comunidade.timeFecharLinhaTempo,
                onPressed: aoFechar,
                icon: Icon(Icons.close_rounded, color: cores.ashGrey),
              ),
            ],
          ),
          if (temRedes) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                if (membro.linkedin.isNotEmpty)
                  BotaoRedeSocialDestacado(
                    chave: const Key('botao_perfil_linkedin'),
                    rotulo: 'LinkedIn',
                    icone: Icons.work_outline_rounded,
                    corFundo: const Color(0xFF0A66C2),
                    corTexto: Colors.white,
                    corBorda: const Color(0xFF3B82F6),
                    aoTocar: () => aoAbrirLink(membro.linkedin, 'LinkedIn'),
                  ),
                if (membro.github.isNotEmpty)
                  BotaoRedeSocialDestacado(
                    chave: const Key('botao_perfil_github'),
                    rotulo: 'GitHub',
                    icone: Icons.code_rounded,
                    corFundo: const Color(0xFFF1F5F9),
                    corTexto: const Color(0xFF0F172A),
                    corBorda: Colors.white,
                    aoTocar: () => aoAbrirLink(membro.github, 'GitHub'),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
