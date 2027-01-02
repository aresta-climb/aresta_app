// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../../data/modelos/filtro_caderneta.dart';
import '../../data/modelos/tipo_ascensao.dart';
import '../../data/modelos/tipo_escalada.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../theme/cores_app.dart';

enum _SecaoFiltroCaderneta { pico, estilo, modalidade, ano }

/// Barra declarativa (Dumb UI) de busca textual sem diacríticos, filtros
/// combináveis inline (Pico, Estilo, Modalidade e Ano) e banner de filtro ativo
/// da tela `CadernetaPage` (PMA-0062).
class BarraFiltrosBuscaCaderneta extends StatefulWidget {
  /// Cria a barra de busca e filtros da caderneta.
  const BarraFiltrosBuscaCaderneta({
    super.key,
    required this.filtro,
    required this.picosDisponiveis,
    required this.anosDisponiveis,
    required this.textoBannerFiltroAtivo,
    required this.aoAlterarBusca,
    required this.aoAlternarPico,
    required this.aoAlternarEstilo,
    required this.aoAlternarModalidade,
    required this.aoAlternarAno,
    required this.aoLimparFiltros,
  });

  final FiltroCaderneta filtro;
  final List<OpcaoPicoFiltroCaderneta> picosDisponiveis;
  final List<int> anosDisponiveis;
  final String textoBannerFiltroAtivo;
  final ValueChanged<String> aoAlterarBusca;
  final ValueChanged<String?> aoAlternarPico;
  final ValueChanged<TipoAscensao> aoAlternarEstilo;
  final ValueChanged<TipoEscalada> aoAlternarModalidade;
  final ValueChanged<int?> aoAlternarAno;
  final VoidCallback aoLimparFiltros;

  @override
  State<BarraFiltrosBuscaCaderneta> createState() =>
      _BarraFiltrosBuscaCadernetaState();
}

class _BarraFiltrosBuscaCadernetaState
    extends State<BarraFiltrosBuscaCaderneta> {
  late final TextEditingController _controladorBusca;
  _SecaoFiltroCaderneta? _secaoExpandida;

  @override
  void initState() {
    super.initState();
    _controladorBusca = TextEditingController(text: widget.filtro.termoBusca);
  }

  @override
  void didUpdateWidget(covariant BarraFiltrosBuscaCaderneta oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.filtro.termoBusca != _controladorBusca.text) {
      _controladorBusca.text = widget.filtro.termoBusca;
    }
  }

  @override
  void dispose() {
    _controladorBusca.dispose();
    super.dispose();
  }

  void _alternarSecao(_SecaoFiltroCaderneta secao) {
    setState(() {
      _secaoExpandida = _secaoExpandida == secao ? null : secao;
    });
  }

  String _rotuloBotaoPico(String rotuloBasePico) {
    final selecionado = widget.filtro.croquiUidSelecionado;
    if (selecionado == null) return rotuloBasePico;
    for (final opcao in widget.picosDisponiveis) {
      if (opcao.croquiUid == selecionado) {
        return '$rotuloBasePico: ${opcao.nomePico}';
      }
    }
    return rotuloBasePico;
  }

  String _rotuloComContagem(String base, int quantidade) =>
      quantidade > 0 ? '$base ($quantidade)' : base;

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;
    final textos = context.textos.caderneta;
    final filtro = widget.filtro;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const Key('campo_busca_caderneta'),
          controller: _controladorBusca,
          onChanged: widget.aoAlterarBusca,
          onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
          style: TextStyle(color: cores.chalkWhite, fontSize: 13),
          decoration: InputDecoration(
            hintText: textos.buscaHint,
            hintStyle: TextStyle(color: cores.ashGrey, fontSize: 13),
            prefixIcon: Icon(Icons.search, color: cores.ashGrey, size: 19),
            suffixIcon: filtro.termoBusca.isNotEmpty
                ? IconButton(
                    key: const Key('btn_limpar_busca_caderneta'),
                    tooltip: textos.limparBuscaTooltip,
                    icon: Icon(Icons.close, color: cores.ashGrey, size: 18),
                    onPressed: () => widget.aoAlterarBusca(''),
                  )
                : null,
            filled: true,
            fillColor: cores.caveShadow,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: cores.graniteEdge),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: cores.rustIron),
            ),
          ),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              if (widget.picosDisponiveis.isNotEmpty) ...[
                _PilulaCategoriaFiltro(
                  chave: const Key('btn_secao_filtro_pico'),
                  rotulo: _rotuloBotaoPico(textos.filtroPicoLabel),
                  ativo: filtro.croquiUidSelecionado != null,
                  expandido: _secaoExpandida == _SecaoFiltroCaderneta.pico,
                  aoTocar: () => _alternarSecao(_SecaoFiltroCaderneta.pico),
                ),
                const SizedBox(width: 8),
              ],
              _PilulaCategoriaFiltro(
                chave: const Key('btn_secao_filtro_estilo'),
                rotulo: _rotuloComContagem(
                  textos.filtroEstiloLabel,
                  filtro.estilosSelecionados.length,
                ),
                ativo: filtro.estilosSelecionados.isNotEmpty,
                expandido: _secaoExpandida == _SecaoFiltroCaderneta.estilo,
                aoTocar: () => _alternarSecao(_SecaoFiltroCaderneta.estilo),
              ),
              const SizedBox(width: 8),
              _PilulaCategoriaFiltro(
                chave: const Key('btn_secao_filtro_modalidade'),
                rotulo: _rotuloComContagem(
                  textos.filtroModalidadeLabel,
                  filtro.modalidadesSelecionadas.length,
                ),
                ativo: filtro.modalidadesSelecionadas.isNotEmpty,
                expandido: _secaoExpandida == _SecaoFiltroCaderneta.modalidade,
                aoTocar: () => _alternarSecao(_SecaoFiltroCaderneta.modalidade),
              ),
              if (widget.anosDisponiveis.isNotEmpty) ...[
                const SizedBox(width: 8),
                _PilulaCategoriaFiltro(
                  chave: const Key('btn_secao_filtro_ano'),
                  rotulo: filtro.anoSelecionado != null
                      ? '${textos.filtroAnoLabel}: ${filtro.anoSelecionado}'
                      : textos.filtroAnoLabel,
                  ativo: filtro.anoSelecionado != null,
                  expandido: _secaoExpandida == _SecaoFiltroCaderneta.ano,
                  aoTocar: () => _alternarSecao(_SecaoFiltroCaderneta.ano),
                ),
              ],
            ],
          ),
        ),
        if (_secaoExpandida != null) ...[
          const SizedBox(height: 8),
          _construirOpcoesSecaoExpandida(cores, filtro),
        ],
        if (filtro.possuiFiltroAtivo) ...[
          const SizedBox(height: 10),
          Container(
            key: const Key('banner_filtro_ativo_caderneta'),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: cores.caveShadow,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: cores.rustIron.withValues(alpha: 0.45)),
            ),
            child: Wrap(
              spacing: 8,
              runSpacing: 2,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  widget.textoBannerFiltroAtivo,
                  style: TextStyle(
                    color: cores.chalkWhite,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                TextButton(
                  key: const Key('btn_limpar_filtros_caderneta'),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: widget.aoLimparFiltros,
                  child: Text(
                    textos.limparFiltrosBtn,
                    style: TextStyle(
                      color: cores.rustIron,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _construirOpcoesSecaoExpandida(
    AppColors cores,
    FiltroCaderneta filtro,
  ) {
    final opcoes = switch (_secaoExpandida!) {
      _SecaoFiltroCaderneta.pico => <Widget>[
        for (final pico in widget.picosDisponiveis)
          _ChipOpcaoFiltro(
            chave: Key('chip_filtro_pico_${pico.croquiUid}'),
            rotulo: pico.nomePico,
            selecionado: filtro.croquiUidSelecionado == pico.croquiUid,
            cores: cores,
            aoSelecionar: () => widget.aoAlternarPico(pico.croquiUid),
          ),
      ],
      _SecaoFiltroCaderneta.estilo => <Widget>[
        for (final estilo in TipoAscensao.values)
          _ChipOpcaoFiltro(
            chave: Key('chip_filtro_estilo_${estilo.codigo}'),
            rotulo: estilo.rotulo,
            selecionado: filtro.estilosSelecionados.contains(estilo),
            cores: cores,
            aoSelecionar: () => widget.aoAlternarEstilo(estilo),
          ),
      ],
      _SecaoFiltroCaderneta.modalidade => <Widget>[
        for (final mod in TipoEscalada.values)
          _ChipOpcaoFiltro(
            chave: Key('chip_filtro_modalidade_${mod.name}'),
            rotulo: mod.rotulo,
            selecionado: filtro.modalidadesSelecionadas.contains(mod),
            cores: cores,
            aoSelecionar: () => widget.aoAlternarModalidade(mod),
          ),
      ],
      _SecaoFiltroCaderneta.ano => <Widget>[
        for (final ano in widget.anosDisponiveis)
          _ChipOpcaoFiltro(
            chave: Key('chip_filtro_ano_$ano'),
            rotulo: '$ano',
            selecionado: filtro.anoSelecionado == ano,
            cores: cores,
            aoSelecionar: () => widget.aoAlternarAno(ano),
          ),
      ],
    };

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < opcoes.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            opcoes[i],
          ],
        ],
      ),
    );
  }
}

class _PilulaCategoriaFiltro extends StatelessWidget {
  const _PilulaCategoriaFiltro({
    required this.chave,
    required this.rotulo,
    required this.ativo,
    required this.expandido,
    required this.aoTocar,
  });

  final Key chave;
  final String rotulo;
  final bool ativo;
  final bool expandido;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;
    final realcado = ativo || expandido;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: chave,
        onTap: aoTocar,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            color: realcado
                ? cores.rustIron.withValues(alpha: 0.2)
                : cores.caveShadow,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: realcado ? cores.rustIron : cores.graniteEdge,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 220),
                child: Text(
                  rotulo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: realcado ? cores.chalkWhite : cores.ashGrey,
                    fontSize: 12,
                    fontWeight: realcado ? FontWeight.bold : FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                expandido ? Icons.expand_less : Icons.expand_more,
                size: 15,
                color: realcado ? cores.rustIron : cores.ashGrey,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChipOpcaoFiltro extends StatelessWidget {
  const _ChipOpcaoFiltro({
    required this.chave,
    required this.rotulo,
    required this.selecionado,
    required this.cores,
    required this.aoSelecionar,
  });

  final Key chave;
  final String rotulo;
  final bool selecionado;
  final AppColors cores;
  final VoidCallback aoSelecionar;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      key: chave,
      selected: selecionado,
      onSelected: (_) => aoSelecionar(),
      backgroundColor: cores.deepBasalt,
      selectedColor: cores.rustIron.withValues(alpha: 0.25),
      checkmarkColor: cores.rustIron,
      side: BorderSide(
        color: selecionado ? cores.rustIron : cores.graniteEdge,
      ),
      visualDensity: VisualDensity.compact,
      label: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 220),
        child: Text(
          rotulo,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: selecionado ? cores.chalkWhite : cores.ashGrey,
            fontSize: 12,
            fontWeight: selecionado ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}
