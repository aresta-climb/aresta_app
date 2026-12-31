// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/foundation.dart';
import '../aresta_api/proto/generated/croqui.pb.dart';
import '../data/modelos/interacao_via.dart';
import '../i18n/generated/strings.g.dart';
import '../navigation/arvore_navegacao.dart';
import 'calculadora_delta_grau.dart';
import 'consulta_dataset.dart';
import 'extrator_rotulos_referencia.dart';
import 'formatador_escalada.dart';

/// Identificadores semânticos de ícones técnicos desacoplados de `Icons` concretos no ViewModel.
enum TipoIconeAtributoVia {
  extensao,
  protecoes,
  parede,
  exposicao,
  enfiadas,
  duracao,
  modalidade,
  distancia,
}

/// Par rótulo/valor exibido nos chips compactos de especificações técnicas da escalada.
@immutable
class AtributoTecnicoVia {
  /// Categoria visual do ícone associado ao atributo.
  final TipoIconeAtributoVia icone;

  /// Rótulo curto em caixa alta (ex.: `'EXTENSÃO'`, `'PROTEÇÕES'`).
  final String rotulo;

  /// Valor formatado pronto para exibição (ex.: `'28m'`, `'11+2'`).
  final String valor;

  /// Cria uma instância imutável de [AtributoTecnicoVia].
  const AtributoTecnicoVia({
    required this.icone,
    required this.rotulo,
    required this.valor,
  });
}

/// Bloco textual estruturado da escalada (descrição oficial em Markdown, rack móvel, acesso, etc.).
@immutable
class SecaoTextoVia {
  /// Título da seção exibido acima do conteúdo.
  final String titulo;

  /// Conteúdo textual bruto ou em sintaxe Markdown.
  final String conteudo;

  /// Indica se o conteúdo deve ser renderizado via `OfflineMarkdown`.
  final bool ehMarkdown;

  /// Cria uma instância imutável de [SecaoTextoVia].
  const SecaoTextoVia({
    required this.titulo,
    required this.conteudo,
    required this.ehMarkdown,
  });
}

/// Resumo limpo e estruturado de uma enfiada individual em uma `ViaMultiplasEnfiadas`.
@immutable
class ResumoEnfiadaVia {
  /// Índice sequencial da enfiada (iniciando em 1).
  final int numero;

  /// Título combinando o número e o nome opcional da enfiada.
  final String titulo;

  /// Grau formatado da enfiada, quando definido.
  final String? grau;

  /// Extensão formatada em metros, quando definida.
  final String? extensao;

  /// Proteções fixas no formato `X+Y`, quando presentes.
  final String? protecoes;

  /// Recomendação de peças móveis da enfiada, quando presente.
  final String? equipamentoMovel;

  /// Descrição específica da enfiada, quando presente.
  final String? descricao;

  /// Cria uma instância imutável de [ResumoEnfiadaVia].
  const ResumoEnfiadaVia({
    required this.numero,
    required this.titulo,
    this.grau,
    this.extensao,
    this.protecoes,
    this.equipamentoMovel,
    this.descricao,
  });
}

/// Item clicável de mídia externa ou vídeo demonstrativo de beta da via.
@immutable
class ItemMidiaBetaVia {
  /// Título descritivo do vídeo, postagem ou artigo.
  final String titulo;

  /// URL de destino validada.
  final String url;

  /// Rótulo amigável da plataforma de origem (`'YouTube'`, `'Instagram'`, `'Blog'`, `'Vídeo'`).
  final String origemRotulo;

  /// Cria uma instância imutável de [ItemMidiaBetaVia].
  const ItemMidiaBetaVia({
    required this.titulo,
    required this.url,
    required this.origemRotulo,
  });
}

/// Modelo imutável de apresentação de um beta público da comunidade pronto para Dumb UI.
@immutable
class NotaComunidadeApresentacao {
  /// Identificador único do comentário (`id`) para operações de edição/exclusão pelo autor.
  final String uid;

  /// Cabeçalho pré-formatado contendo autor e data (`'Mariana • 19/11/2026'`).
  final String cabecalhoAutorData;

  /// Iniciais em caixa alta do autor usadas como fallback do avatar circular (`'MS'`, `'C'`).
  final String iniciaisAutor;

  /// URL pública (`http`/`https`) ou Data URI (`data:image/...`) da foto de perfil do autor.
  final String? autorAvatarUrl;

  /// Rótulo opcional do estilo esportivo (`'FLASH ★'`, `'À VISTA ★'`, etc.).
  final String? rotuloEstilo;

  /// Corpo textual do beta público.
  final String texto;

  /// Indica se esta nota pertence ao escalador atualmente autenticado (habilitando Editar/Excluir).
  final bool pertenceAoUsuarioAtual;

  /// Cria uma instância constante de [NotaComunidadeApresentacao].
  const NotaComunidadeApresentacao({
    this.uid = '',
    required this.cabecalhoAutorData,
    this.iniciaisAutor = 'EA',
    this.autorAvatarUrl,
    this.rotuloEstilo,
    required this.texto,
    this.pertenceAoUsuarioAtual = false,
  });

  /// Extrai até duas iniciais em caixa alta a partir do nome público do escalador.
  static String extrairIniciais(String nomeBruto) {
    final partes = nomeBruto
        .split('•')
        .first
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList(growable: false);
    if (partes.isEmpty) return '?';
    final primeira = String.fromCharCode(partes.first.runes.first);
    if (partes.length == 1) {
      return primeira.toUpperCase();
    }
    final ultima = String.fromCharCode(partes.last.runes.first);
    return '$primeira$ultima'.toUpperCase();
  }
}

/// Modelo imutável de uma faixa individual (`-2` a `+2`) do gráfico de consenso para Dumb UI.
@immutable
class FaixaDistribuicaoGrauApresentacao {
  /// Deslocamento em relação ao grau oficial (`-2` a `+2`).
  final int delta;

  /// Rótulo resolvido pronto para exibição (ex.: `'7b (+1)'` ou `'Justo (0)'`).
  final String rotulo;

  /// Quantidade absoluta de votos registrados nesta faixa.
  final int contagem;

  /// Fração de preenchimento horizontal normalizada (`0.0` a `1.0`).
  final double fatorLargura;

  /// Indica se esta faixa empatou ou venceu como moda estatística dos votos.
  final bool ehModa;

  /// Cria uma instância constante de [FaixaDistribuicaoGrauApresentacao].
  const FaixaDistribuicaoGrauApresentacao({
    required this.delta,
    required this.rotulo,
    required this.contagem,
    required this.fatorLargura,
    required this.ehModa,
  });
}

/// Estado visual estático pré-calculado do bloco e gráfico de Consenso da Comunidade na `ViaPage`.
@immutable
class ApresentacaoConsensoGrauVia {
  static const List<int> _deltasOrdenados = [-2, -1, 0, 1, 2];

  /// Indica se a escalada já atingiu o quórum mínimo (`>= 3` votos) para revelar o grau comunitário.
  final bool possuiVotos;

  /// Grau sugerido consolidado (quando [possuiVotos] for `true`).
  final String? grauSugerido;

  /// Título exibido na coluna de consenso quando [possuiVotos] for `false` (`'Sem votos'` ou `'Em formação'`).
  final String rotuloEstadoSemConsenso;

  /// Subtítulo contextual de tendência, progresso rumo ao mínimo de 3 votos ou convite inicial.
  final String subtituloTendencia;

  /// Título pré-formatado do gráfico de barras (`'DISTRIBUIÇÃO DE VOTOS (10)'`).
  final String tituloDistribuicao;

  /// Total de votos mais suaves (`delta < 0`) para o anel vetorial.
  final int votosSuaves;

  /// Total de votos justos (`delta == 0`) para o anel vetorial.
  final int votosJustos;

  /// Total de votos mais duros (`delta > 0`) para o anel vetorial.
  final int votosDuros;

  /// Faixas ordenadas (`-2` a `+2`) prontas para renderização do gráfico estático.
  final List<FaixaDistribuicaoGrauApresentacao> faixasDistribuicao;

  /// Cria uma instância constante de [ApresentacaoConsensoGrauVia].
  const ApresentacaoConsensoGrauVia({
    required this.possuiVotos,
    required this.grauSugerido,
    this.rotuloEstadoSemConsenso = '',
    required this.subtituloTendencia,
    required this.tituloDistribuicao,
    required this.votosSuaves,
    required this.votosJustos,
    required this.votosDuros,
    required this.faixasDistribuicao,
  });

  /// Cria o estado inicial sem votos localizado para vias ainda não avaliadas.
  factory ApresentacaoConsensoGrauVia.semVotos() => ApresentacaoConsensoGrauVia(
    possuiVotos: false,
    grauSugerido: null,
    rotuloEstadoSemConsenso: t.via.semVotos,
    subtituloTendencia: t.via.registreParaAvaliar,
    tituloDistribuicao: '',
    votosSuaves: 0,
    votosJustos: 0,
    votosDuros: 0,
    faixasDistribuicao: const [],
  );

  /// Constrói a apresentação estática a partir de [ConsensoGrauVia], exigindo ao menos
  /// [ConsensoGrauVia.minimoVotosParaExibicao] votos antes de exibir o grau sugerido.
  factory ApresentacaoConsensoGrauVia.deConsenso(
    ConsensoGrauVia consenso, {
    required int? codigoGrauOficial,
    required bool ehBoulder,
  }) {
    if (!consenso.possuiVotos) {
      return ApresentacaoConsensoGrauVia.semVotos();
    }

    if (!consenso.possuiConsensoMinimo) {
      return ApresentacaoConsensoGrauVia(
        possuiVotos: false,
        grauSugerido: null,
        rotuloEstadoSemConsenso: t.via.consensoEmFormacao,
        subtituloTendencia: t.via.minimoVotosConsenso(atual: '${consenso.totalVotos}', minimo: '${ConsensoGrauVia.minimoVotosParaExibicao}'),
        tituloDistribuicao: '',
        votosSuaves: 0,
        votosJustos: 0,
        votosDuros: 0,
        faixasDistribuicao: const [],
      );
    }

    var votosSuaves = 0;
    var votosJustos = 0;
    var votosDuros = 0;
    consenso.distribuicaoDeltas.forEach((delta, contagem) {
      if (delta < 0) {
        votosSuaves += contagem;
      } else if (delta == 0) {
        votosJustos += contagem;
      } else {
        votosDuros += contagem;
      }
    });

    final faixas = <FaixaDistribuicaoGrauApresentacao>[];
    if (consenso.distribuicaoDeltas.isNotEmpty) {
      var maiorContagem = 1;
      for (final delta in _deltasOrdenados) {
        final qtd = consenso.distribuicaoDeltas[delta] ?? 0;
        if (qtd > maiorContagem) maiorContagem = qtd;
      }

      for (final delta in _deltasOrdenados) {
        final contagem = consenso.distribuicaoDeltas[delta] ?? 0;
        faixas.add(
          FaixaDistribuicaoGrauApresentacao(
            delta: delta,
            rotulo: _formatarRotuloFaixa(
              delta,
              codigoGrauOficial: codigoGrauOficial,
              ehBoulder: ehBoulder,
            ),
            contagem: contagem,
            fatorLargura: contagem / maiorContagem,
            ehModa: contagem == maiorContagem && contagem > 0,
          ),
        );
      }
    }

    return ApresentacaoConsensoGrauVia(
      possuiVotos: true,
      grauSugerido: consenso.grauSugerido,
      subtituloTendencia:
          consenso.resumoTendencia ??
          t.via.nAvaliacoes(n: '${consenso.totalVotos}'),
      tituloDistribuicao: t.via.distribuicaoVotos(n: '${consenso.totalVotos}'),
      votosSuaves: votosSuaves,
      votosJustos: votosJustos,
      votosDuros: votosDuros,
      faixasDistribuicao: List.unmodifiable(faixas),
    );
  }

  static String _formatarRotuloFaixa(
    int delta, {
    required int? codigoGrauOficial,
    required bool ehBoulder,
  }) {
    final textoDelta = delta > 0 ? '+$delta' : '$delta';
    final codigo = deslocarCodigoGrau(
      codigoGrauOficial,
      delta,
      ehBoulder: ehBoulder,
    );
    final grau = formatarGrauPorCodigo(codigo, ehBoulder: ehBoulder);
    if (grau != null) return '$grau ($textoDelta)';
    return delta == 0 ? '${t.via.grauJustoCurto} (0)' : textoDelta;
  }
}

/// Estado imutável resolvido para a seção de miniatura e croqui interativo da `ViaPage`.
@immutable
class EstadoCroquiVia {
  /// Mapas válidos (próprios da via ou herdados do setor) para `MapaThumbnail` e cartão de compartilhamento.
  final List<Mapa> mapasMiniatura;

  /// Indica se [mapasMiniatura] contém foto exclusiva cadastrada diretamente na escalada
  /// (em vez de um mapa herdado do setor pai).
  final bool possuiMapaExclusivoEscalada;

  /// Proporção largura/altura do primeiro mapa de miniatura.
  final double aspectRatioMiniatura;

  /// Itens de carrossel pré-resolvidos para `MapaThumbnail`.
  final List<CarrosselItemData> itensCarrosselMiniatura;

  /// Itens de carrossel referenciados para abrir o croqui interativo.
  final List<CarrosselItemData> itensNavegacaoCroqui;

  /// Rótulo identificador da linha no mapa do setor (ex.: `'4'` ou `'M1 • 7'`), quando presente.
  final String? rotuloLinhaNoMapa;

  /// Indica se existe croqui interativo disponível para navegação.
  bool get possuiCroqui =>
      mapasMiniatura.isNotEmpty || itensNavegacaoCroqui.isNotEmpty;

  /// Indica se a `ViaPage` deve renderizar o `MapaThumbnail` em destaque
  /// (somente quando a escalada possui foto exclusiva própria).
  bool get exibirMiniaturaDestaque =>
      possuiMapaExclusivoEscalada && mapasMiniatura.isNotEmpty;

  /// Cria uma instância constante de [EstadoCroquiVia].
  const EstadoCroquiVia({
    this.mapasMiniatura = const [],
    this.possuiMapaExclusivoEscalada = false,
    this.aspectRatioMiniatura = 1.0,
    this.itensCarrosselMiniatura = const [],
    this.itensNavegacaoCroqui = const [],
    this.rotuloLinhaNoMapa,
  });

  /// Resolve a miniatura (incluindo mapa do setor) e o rótulo da linha para a [escalada].
  factory EstadoCroquiVia.resolver({
    required Escalada escalada,
    Pico? pico,
    Setor? setor,
    Grupo? grupo,
    DatasetResolver? resolvedorExterno,
  }) {
    final nome = obterNomeEscalada(escalada);
    ResolvedDataset? resolved;
    if (pico != null) {
      final resolver = resolvedorExterno ?? DatasetResolver(pico: pico);
      resolved = escalada.uid.isNotEmpty
          ? resolver.obterPorUid(escalada.uid)
          : resolver.buscarPorNome(
              grupoNome: grupo?.nome,
              setorNome: setor?.nome,
              escaladaNome: nome,
            );
    }

    final referencias = resolved?.referencias ?? const [];
    String? rotuloLinha;
    if (referencias.isNotEmpty) {
      final primeira = referencias.first;
      final extraido = extrairRotuloReferencia(primeira.mapa, primeira.referencia);
      if (extraido.isNotEmpty) {
        rotuloLinha = extraido;
      }
    }

    final mapasValidos = escalada.mapas
        .where(
          (m) =>
              m.caminhoImagemMapa.isNotEmpty &&
              m.larguraMapa > 0 &&
              m.alturaMapa > 0,
        )
        .toList(growable: false);

    if (mapasValidos.isNotEmpty) {
      final itensMiniatura = resolved != null
          ? resolved.resolverCarrosselUnificado()
          : mapasValidos
                .map(
                  (m) => CarrosselItemData(
                    mapaCaminhoImagem: m.caminhoImagemMapa,
                    setorContextNome: setor?.nome,
                    grupoContextNome: grupo?.nome,
                    escaladaContextNome: nome,
                  ),
                )
                .toList(growable: false);

      return EstadoCroquiVia(
        mapasMiniatura: mapasValidos,
        possuiMapaExclusivoEscalada: true,
        aspectRatioMiniatura:
            mapasValidos.first.larguraMapa / mapasValidos.first.alturaMapa,
        itensCarrosselMiniatura: itensMiniatura,
        itensNavegacaoCroqui: itensMiniatura,
        rotuloLinhaNoMapa: rotuloLinha,
      );
    }

    if (referencias.isEmpty) return const EstadoCroquiVia();

    final itensNavegacao = referencias
        .map(
          (refNoMapa) => CarrosselItemData(
            mapaCaminhoImagem: refNoMapa.mapa.caminhoImagemMapa,
            setorContextNome: refNoMapa.setorContexto?.nome,
            grupoContextNome: refNoMapa.grupoContexto?.nome,
            escaladaContextNome: nome,
            initialSelectedId: refNoMapa.referencia.pontosUids.isNotEmpty
                ? refNoMapa.referencia.pontosUids.first
                : null,
          ),
        )
        .toList(growable: false);

    final mapasSetorValidos = referencias
        .map((r) => r.mapa)
        .where(
          (m) =>
              m.caminhoImagemMapa.isNotEmpty &&
              m.larguraMapa > 0 &&
              m.alturaMapa > 0,
        )
        .toList(growable: false);

    if (mapasSetorValidos.isNotEmpty) {
      return EstadoCroquiVia(
        mapasMiniatura: mapasSetorValidos,
        aspectRatioMiniatura:
            mapasSetorValidos.first.larguraMapa /
            mapasSetorValidos.first.alturaMapa,
        itensCarrosselMiniatura: itensNavegacao,
        itensNavegacaoCroqui: itensNavegacao,
        rotuloLinhaNoMapa: rotuloLinha,
      );
    }

    return EstadoCroquiVia(
      itensNavegacaoCroqui: itensNavegacao,
      rotuloLinhaNoMapa: rotuloLinha,
    );
  }
}
