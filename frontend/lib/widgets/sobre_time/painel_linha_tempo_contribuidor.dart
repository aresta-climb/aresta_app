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
/// rótulos como "ex-membro", e identifica a fonte de cada item (`git` ou registro da equipe).
class PainelLinhaTempoContribuidor extends StatelessWidget {
  final MembroContribuidor membro;
  final VoidCallback aoFechar;
  final void Function(String url, String rede) aoAbrirLink;

  const PainelLinhaTempoContribuidor({
    super.key,
    required this.membro,
    required this.aoFechar,
    required this.aoAbrirLink,
  });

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
      ),
      child: Column(
        children: [
          _Cabecalho(
            membro: membro,
            idioma: idioma,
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
                  _NoLinhaTempo(
                    rotuloData: formatarDataContribuicao(nos[i].first, idioma),
                    contribuicoes: nos[i],
                    idioma: idioma,
                    ultimo: i == nos.length - 1 && semData.isEmpty,
                  ),
                if (semData.isNotEmpty)
                  _NoLinhaTempo(
                    rotuloData: tr(ChaveTexto.timeAoLongoDoProjeto),
                    contribuicoes: semData,
                    idioma: idioma,
                    ultimo: true,
                    pontoVazado: true,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Junta os repositórios do mesmo mês em um único nó; registros da equipe ficam em nós próprios.
  static List<List<ContribuicaoTime>> _agruparNosDatados(
    List<ContribuicaoTime> datadas,
  ) {
    final nos = <List<ContribuicaoTime>>[];
    for (final c in datadas) {
      final anterior = nos.isEmpty ? null : nos.last;
      if (c is ContribuicaoGit &&
          anterior != null &&
          anterior.last is ContribuicaoGit &&
          anterior.last.data == c.data) {
        anterior.add(c);
      } else {
        nos.add([c]);
      }
    }
    return nos;
  }
}

class _Cabecalho extends StatelessWidget {
  final MembroContribuidor membro;
  final IdiomaApp idioma;
  final VoidCallback aoFechar;
  final void Function(String url, String rede) aoAbrirLink;

  const _Cabecalho({
    required this.membro,
    required this.idioma,
    required this.aoFechar,
    required this.aoAbrirLink,
  });

  String? _rotuloPeriodo() {
    final primeira = membro.primeiraContribuicaoDatada;
    final ultima = membro.ultimaContribuicaoDatada;
    if (primeira == null || ultima == null) return null;
    final inicio = formatarDataContribuicao(primeira, idioma);
    final fim = formatarDataContribuicao(ultima, idioma);
    return inicio == fim
        ? tr(ChaveTexto.timePeriodoAtividadeUnico, {'periodo': inicio})
        : tr(ChaveTexto.timePeriodoAtividade, {'inicio': inicio, 'fim': fim});
  }

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;
    final periodo = _rotuloPeriodo();
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 8, 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: cores.slateBlue,
            backgroundImage: AssetImage(membro.foto),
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
                    if (membro.linkedin.isNotEmpty)
                      _BotaoLink(
                        rotulo: 'LinkedIn',
                        icone: Icons.work_outline,
                        aoTocar: () => aoAbrirLink(membro.linkedin, 'LinkedIn'),
                      ),
                    if (membro.github.isNotEmpty)
                      _BotaoLink(
                        rotulo: 'GitHub',
                        icone: Icons.code,
                        aoTocar: () => aoAbrirLink(membro.github, 'GitHub'),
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
          style: TextStyle(color: cores.chalkWhite, fontSize: 13.5, height: 1.35),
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

class _BotaoLink extends StatelessWidget {
  final String rotulo;
  final IconData icone;
  final VoidCallback aoTocar;

  const _BotaoLink({
    required this.rotulo,
    required this.icone,
    required this.aoTocar,
  });

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;
    return InkWell(
      onTap: aoTocar,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: cores.chalkWhite.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icone, size: 12, color: cores.chalkWhite),
            const SizedBox(width: 4),
            Text(
              rotulo,
              style: TextStyle(color: cores.chalkWhite, fontSize: 11),
            ),
          ],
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
