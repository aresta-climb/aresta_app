// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';

import '../../data/modelos/modelos_contribuicoes_time.dart';
import '../../idioma/tradutor_app.dart';
import '../../theme/cores_app.dart';
import '../../utils/formatador_data_contribuicao.dart';
import 'item_no_linha_tempo_contribuidor.dart';

/// Painel com a linha do tempo vertical de todas as contribuições de uma pessoa.
///
/// Exibe o período real de atividade (primeira a última contribuição datada) em vez de
/// rótulos como "ex-membro", identifica a fonte de cada item (`git` ou registro da equipe),
/// permite arrasto vertical pelo cabeçalho e anima em cascata foto, nós e eixo vertical.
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

  static Animation<double> _intervaloNo(Animation<double> base, int indice) {
    final atraso = (indice * 0.08).clamp(0.0, 0.52);
    final fim = (atraso + 0.48).clamp(0.0, 1.0);
    return base.drive(CurveTween(curve: Interval(atraso, fim)));
  }

  @override
  Widget build(BuildContext context) {
    final idioma = context.idiomaApp;
    final cores = context.colors;
    final nos = _agruparNosDatados(membro.contribuicoesDatadas);
    final semData = membro.contribuicoesSemData;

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
              idioma: idioma,
              animacaoEntrada: animacaoEntrada,
              aoFechar: aoFechar,
              aoAbrirLink: aoAbrirLink,
            ),
          ),
          Divider(height: 1, color: cores.graniteEdge),
          Expanded(
            child: ListView(
              key: const Key('lista_linha_tempo_contribuidor'),
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              children: [
                for (var i = 0; i < nos.length; i++)
                  _EntradaCascata(
                    progresso: _intervaloNo(animacaoEntrada, i),
                    child: NoLinhaTempoContribuidor(
                      rotuloData: formatarDataContribuicao(nos[i].first, idioma),
                      contribuicoes: nos[i],
                      idioma: idioma,
                      progressoEntrada: _intervaloNo(animacaoEntrada, i),
                      ultimo: i == nos.length - 1 && semData.isEmpty,
                    ),
                  ),
                if (semData.isNotEmpty)
                  _EntradaCascata(
                    progresso: _intervaloNo(animacaoEntrada, nos.length),
                    child: NoLinhaTempoContribuidor(
                      rotuloData: tr(ChaveTexto.timeAoLongoDoProjeto),
                      contribuicoes: semData,
                      idioma: idioma,
                      progressoEntrada:
                          _intervaloNo(animacaoEntrada, nos.length),
                      ultimo: true,
                      pontoVazado: true,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Agrupa contribuições adjacentes com a mesma chave temporal (mesmo mês `git` ou mesmo intervalo curado).
  static List<List<ContribuicaoTime>> _agruparNosDatados(
    List<ContribuicaoTime> datadas,
  ) {
    final nos = <List<ContribuicaoTime>>[];
    for (final c in datadas) {
      final anterior = nos.isEmpty ? null : nos.last.last;
      final mesmaJanela = anterior != null &&
          anterior.runtimeType == c.runtimeType &&
          anterior.data == c.data &&
          anterior.precisao == c.precisao &&
          anterior.dataFim == c.dataFim &&
          anterior.precisaoFim == c.precisaoFim;
      if (mesmaJanela) {
        nos.last.add(c);
      } else {
        nos.add([c]);
      }
    }
    return nos;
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
  final IdiomaApp idioma;
  final Animation<double> animacaoEntrada;
  final VoidCallback aoFechar;
  final void Function(String url, String rede) aoAbrirLink;

  const _Cabecalho({
    required this.membro,
    required this.idioma,
    required this.animacaoEntrada,
    required this.aoFechar,
    required this.aoAbrirLink,
  });

  String? _rotuloPeriodo() {
    final inicio = membro.inicioAtividade;
    final fim = membro.fimAtividade;
    if (inicio == null || fim == null) return null;
    final txtIni = formatarMarcoTemporalContribuicao(
      inicio.data,
      inicio.precisao,
      idioma,
    );
    final txtFim = formatarMarcoTemporalContribuicao(
      fim.data,
      fim.precisao,
      idioma,
    );
    return txtIni == txtFim
        ? tr(ChaveTexto.timePeriodoAtividadeUnico, {'periodo': txtIni})
        : tr(
            ChaveTexto.timePeriodoAtividade,
            {'inicio': txtIni, 'fim': txtFim},
          );
  }

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;
    final periodo = _rotuloPeriodo();
    final temRedes = membro.linkedin.isNotEmpty || membro.github.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 8, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 38,
              height: 4,
              margin: const EdgeInsets.only(right: 12, bottom: 14),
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
                    if (periodo != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        periodo,
                        style: TextStyle(color: cores.ashGrey, fontSize: 12),
                      ),
                    ],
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
                tooltip: tr(ChaveTexto.timeFecharLinhaTempo),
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
