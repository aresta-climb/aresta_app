// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';

import '../../data/modelos/modelos_contribuicoes_time.dart';
import '../../idioma/tradutor_app.dart';
import '../../theme/cores_app.dart';
import '../../utils/formatador_data_contribuicao.dart';

/// Painel com a linha do tempo vertical de todas as contribuições de uma pessoa.
///
/// Exibe o período real de atividade (primeira a última contribuição datada) em vez de
/// rótulos como "ex-membro", identifica a fonte de cada item (`git` ou registro da equipe)
/// e anima em cascata a entrada da foto, cabeçalho e marcos temporais.
class PainelLinhaTempoContribuidor extends StatelessWidget {
  final MembroContribuidor membro;
  final Animation<double> animacaoEntrada;
  final VoidCallback aoFechar;
  final void Function(String url, String rede) aoAbrirLink;

  const PainelLinhaTempoContribuidor({
    super.key,
    required this.membro,
    this.animacaoEntrada = kAlwaysCompleteAnimation,
    required this.aoFechar,
    required this.aoAbrirLink,
  });

  @override
  Widget build(BuildContext context) {
    final idioma = context.idiomaApp;
    final cores = context.colors;
    final nos = _agruparNosDatados(membro.contribuicoesDatadas);
    final semData = membro.contribuicoesSemData;
    final totalBlocos = nos.length + (semData.isNotEmpty ? 1 : 0);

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
          _Cabecalho(
            membro: membro,
            idioma: idioma,
            animacaoEntrada: animacaoEntrada,
            aoFechar: aoFechar,
            aoAbrirLink: aoAbrirLink,
          ),
          Divider(height: 1, color: cores.graniteEdge),
          Expanded(
            child: ListView(
              key: const Key('lista_linha_tempo_contribuidor'),
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              children: [
                for (var i = 0; i < nos.length; i++)
                  _EntradaCascata(
                    animacao: animacaoEntrada,
                    indice: i,
                    total: totalBlocos,
                    child: _NoLinhaTempo(
                      rotuloData: formatarDataContribuicao(nos[i].first, idioma),
                      contribuicoes: nos[i],
                      idioma: idioma,
                      ultimo: i == nos.length - 1 && semData.isEmpty,
                    ),
                  ),
                if (semData.isNotEmpty)
                  _EntradaCascata(
                    animacao: animacaoEntrada,
                    indice: nos.length,
                    total: totalBlocos,
                    child: _NoLinhaTempo(
                      rotuloData: tr(ChaveTexto.timeAoLongoDoProjeto),
                      contribuicoes: semData,
                      idioma: idioma,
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
  final Animation<double> animacao;
  final int indice;
  final int total;
  final Widget child;

  const _EntradaCascata({
    required this.animacao,
    required this.indice,
    required this.total,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final atraso = (indice * 0.08).clamp(0.0, 0.52);
    final fim = (atraso + 0.48).clamp(0.0, 1.0);
    return AnimatedBuilder(
      animation: animacao,
      child: child,
      builder: (context, filho) {
        final t = Interval(
          atraso,
          fim,
          curve: Curves.easeOutCubic,
        ).transform(animacao.value.clamp(0.0, 1.0));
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
                          _Etiqueta(texto: area.rotulo, cor: _corArea(area)),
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
                  _BotaoRedeSocialDestacado(
                    chave: const Key('botao_perfil_linkedin'),
                    rotulo: 'LinkedIn',
                    icone: Icons.work_outline_rounded,
                    corFundo: const Color(0xFF0A66C2),
                    corTexto: Colors.white,
                    corBorda: const Color(0xFF3B82F6),
                    aoTocar: () => aoAbrirLink(membro.linkedin, 'LinkedIn'),
                  ),
                if (membro.github.isNotEmpty)
                  _BotaoRedeSocialDestacado(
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

class _NoLinhaTempo extends StatelessWidget {
  final String rotuloData;
  final List<ContribuicaoTime> contribuicoes;
  final IdiomaApp idioma;
  final bool ultimo;
  final bool pontoVazado;

  const _NoLinhaTempo({
    required this.rotuloData,
    required this.contribuicoes,
    required this.idioma,
    required this.ultimo,
    this.pontoVazado = false,
  });

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;
    final corPonto = _corArea(contribuicoes.first.area);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 22,
            child: Column(
              children: [
                const SizedBox(height: 3),
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: pontoVazado ? Colors.transparent : corPonto,
                    border: Border.all(color: corPonto, width: 2),
                  ),
                ),
                if (!ultimo)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: cores.graniteEdge,
                    ),
                  ),
              ],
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
            _Etiqueta(
              texto: tr(ChaveTexto.timeFonteGit),
              cor: cores.ashGrey,
              icone: Icons.commit,
            ),
            for (final escopo in contribuicao.escopos)
              _Etiqueta(texto: escopo, cor: cores.slateBlue),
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
            _Etiqueta(
              texto: tr(ChaveTexto.timeFonteRegistroEquipe),
              cor: cores.ashGrey,
              icone: Icons.groups_rounded,
            ),
            _Etiqueta(
              texto: contribuicao.area.rotulo,
              cor: _corArea(contribuicao.area),
            ),
          ],
        ),
      ],
    );
  }
}

class _Etiqueta extends StatelessWidget {
  final String texto;
  final Color cor;
  final IconData? icone;

  const _Etiqueta({required this.texto, required this.cor, this.icone});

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

class _BotaoRedeSocialDestacado extends StatelessWidget {
  final Key chave;
  final String rotulo;
  final IconData icone;
  final Color corFundo;
  final Color corTexto;
  final Color corBorda;
  final VoidCallback aoTocar;

  const _BotaoRedeSocialDestacado({
    required this.chave,
    required this.rotulo,
    required this.icone,
    required this.corFundo,
    required this.corTexto,
    required this.corBorda,
    required this.aoTocar,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: corFundo,
      borderRadius: BorderRadius.circular(14),
      elevation: 3,
      shadowColor: Colors.black54,
      child: InkWell(
        key: chave,
        onTap: aoTocar,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8.5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: corBorda.withValues(alpha: 0.55)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icone, size: 16, color: corTexto),
              const SizedBox(width: 7),
              Text(
                rotulo,
                style: TextStyle(
                  color: corTexto,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.2,
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.open_in_new_rounded,
                size: 13,
                color: corTexto.withValues(alpha: 0.80),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Color _corArea(AreaContribuicao area) => switch (area) {
      AreaContribuicao.codigo => const Color(0xFF60A5FA),
      AreaContribuicao.design => const Color(0xFFF472B6),
      AreaContribuicao.marketing => const Color(0xFFF59E0B),
      AreaContribuicao.growth => const Color(0xFF34D399),
    };
