// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import '../../aresta_api/proto/generated/croqui.pb.dart';
import '../../data/modelos/dados_cartao_compartilhamento.dart';
import '../../i18n/generated/strings.g.dart';
import '../../utils/extrator_detalhes_tecnicos_via.dart';
import '../../utils/formatador_escalada.dart';
import '../repositorio_dataset.dart';
import 'servico_compartilhamento.dart';

/// Construtor de domínio/serviço responsável por montar instâncias imutáveis de
/// [DadosCartaoCompartilhamento] resolvendo metadados do catálogo, sessão online e cascata de imagens.
///
/// Mantém o acoplamento com [ServicoCompartilhamento] e [DatasetRepository] na camada `services/`,
/// preservando [DadosCartaoCompartilhamento] como DTO puro em `data/modelos/`.
abstract final class ConstrutorCartaoCompartilhamento {
  /// Constrói os dados de compartilhamento para um **Pico/Croqui**.
  static DadosCartaoCompartilhamento dePico({
    required String idCroqui,
    required Croqui croqui,
    required Pico pico,
  }) {
    final nomePico = ServicoCompartilhamento.resolverNomeCroqui(
      idCroqui,
      nomePreferencial: pico.nome,
    );
    var totalSetores = 0;
    final todasEscaladas = <Escalada>[];
    for (final sg in pico.setoresOuGrupos) {
      if (sg.whichTipo() == SetorOuGrupo_Tipo.setor &&
          sg.setor.hasConteudo()) {
        totalSetores++;
        todasEscaladas.addAll(sg.setor.conteudo.escaladas);
      } else if (sg.whichTipo() == SetorOuGrupo_Tipo.grupo &&
          sg.grupo.hasConteudo()) {
        for (final sec in sg.grupo.conteudo.setores) {
          if (sec.hasConteudo()) {
            totalSetores++;
            todasEscaladas.addAll(sec.conteudo.escaladas);
          }
        }
      }
    }

    final chips = <String>[
      if (totalSetores > 0) _formatarContagemSetores(totalSetores),
      if (todasEscaladas.isNotEmpty)
        _formatarContagemEscaladas(todasEscaladas.length),
      ..._resumirModalidades(todasEscaladas),
    ];

    final thumbCroqui = croqui.caminhoThumbnail.trim();
    final imagemMapaGeral = pico.hasMapasGerais() &&
            pico.mapasGerais.hasConteudo()
        ? _primeiroCaminhoMapaValido(pico.mapasGerais.conteudo.mapas)
        : null;

    final cidade = croqui.cidade.trim().isNotEmpty
        ? croqui.cidade.trim()
        : pico.cidade.trim();
    final estado = croqui.estado.trim().isNotEmpty
        ? croqui.estado.trim()
        : pico.estado.trim();
    final localizacaoFormatada = cidade.isNotEmpty && estado.isNotEmpty
        ? '$cidade, ${estado.toUpperCase()}'
        : (cidade.isNotEmpty ? cidade : estado);

    return DadosCartaoCompartilhamento(
      tipoEntidade: TipoEntidadeCompartilhavel.pico,
      idCroqui: idCroqui,
      uid: croqui.uid,
      titulo: nomePico,
      subtituloLocalizacao: localizacaoFormatada,
      etiquetaCategoria: t.compartilhamento.cardTipoPico,
      nomePico: nomePico,
      localizacaoPico:
          localizacaoFormatada.isNotEmpty ? localizacaoFormatada : null,
      chipsResumo: List.unmodifiable(chips.take(4)),
      caminhoImagemHeroi: thumbCroqui.isNotEmpty ? thumbCroqui : imagemMapaGeral,
    );
  }

  /// Constrói os dados de compartilhamento para um **Grupo** de setores.
  static DadosCartaoCompartilhamento deGrupo({
    required String idCroqui,
    required Grupo grupo,
    Croqui? croqui,
    String? nomePicoPreferencial,
  }) {
    final nomePico = ServicoCompartilhamento.resolverNomeCroqui(
      idCroqui,
      nomePreferencial: nomePicoPreferencial ??
          (croqui != null && croqui.picos.isNotEmpty
              ? croqui.picos.first.nome
              : null),
    );
    final setores = grupo.setores
        .where((s) => s.hasConteudo())
        .map((s) => s.conteudo)
        .toList(growable: false);
    final todasEscaladas = setores
        .expand((s) => s.escaladas)
        .toList(growable: false);

    final chips = <String>[
      if (setores.isNotEmpty) _formatarContagemSetores(setores.length),
      if (todasEscaladas.isNotEmpty)
        _formatarContagemEscaladas(todasEscaladas.length),
      ..._resumirModalidades(todasEscaladas),
    ];

    final imagemGrupo = _resolverImagemGrupo(grupo) ??
        _resolverImagemSetores(setores) ??
        _resolverThumbnailCroqui(idCroqui, croqui: croqui);

    return DadosCartaoCompartilhamento(
      tipoEntidade: TipoEntidadeCompartilhavel.grupo,
      idCroqui: idCroqui,
      uid: grupo.uid,
      titulo: grupo.nome.trim(),
      subtituloLocalizacao: nomePico,
      etiquetaCategoria: t.compartilhamento.cardTipoGrupo,
      nomePico: nomePico,
      nomeGrupo: grupo.nome.trim(),
      chipsResumo: List.unmodifiable(chips.take(4)),
      caminhoImagemHeroi: imagemGrupo,
    );
  }

  /// Constrói os dados de compartilhamento para um **Setor**.
  static DadosCartaoCompartilhamento deSetor({
    required String idCroqui,
    required Setor setor,
    Grupo? grupoContext,
    Croqui? croqui,
    String? nomePicoPreferencial,
  }) {
    final nomePico = ServicoCompartilhamento.resolverNomeCroqui(
      idCroqui,
      nomePreferencial: nomePicoPreferencial,
    );
    final nomeGrupoLimpo = grupoContext?.nome.trim() ?? '';
    final subtitulo = nomeGrupoLimpo.isNotEmpty
        ? '$nomePico • $nomeGrupoLimpo'
        : nomePico;

    final faixaGraus = _calcularFaixaGraus(setor.escaladas);
    final chips = <String>[
      if (setor.escaladas.isNotEmpty)
        _formatarContagemEscaladas(setor.escaladas.length),
      if (faixaGraus != null)
        t.compartilhamento.cardFaixaGraus(faixa: faixaGraus),
      ..._resumirModalidades(setor.escaladas),
    ];

    final imagemSetor = _resolverImagemSetor(setor) ??
        (grupoContext != null ? _resolverImagemGrupo(grupoContext) : null) ??
        _resolverThumbnailCroqui(idCroqui, croqui: croqui);

    return DadosCartaoCompartilhamento(
      tipoEntidade: TipoEntidadeCompartilhavel.setor,
      idCroqui: idCroqui,
      uid: setor.uid,
      titulo: setor.nome.trim(),
      subtituloLocalizacao: subtitulo,
      etiquetaCategoria: t.compartilhamento.cardTipoSetor,
      nomePico: nomePico,
      nomeGrupo: nomeGrupoLimpo.isNotEmpty ? nomeGrupoLimpo : null,
      nomeSetor: setor.nome.trim(),
      chipsResumo: List.unmodifiable(chips.take(4)),
      caminhoImagemHeroi: imagemSetor,
    );
  }

  /// Constrói os dados de compartilhamento para uma **Escalada** (Via, Boulder ou Highline).
  static DadosCartaoCompartilhamento deEscalada({
    required String idCroqui,
    required Escalada escalada,
    Pico? pico,
    Setor? setor,
    Grupo? grupo,
    Croqui? croqui,
    EstadoCroquiVia? estadoCroqui,
    SeloPessoalCompartilhamento? seloPessoal,
  }) {
    final nomePico = ServicoCompartilhamento.resolverNomeCroqui(
      idCroqui,
      nomePreferencial: pico?.nome,
    );
    final nomeSetorBruto = (setor?.nome ?? grupo?.nome ?? 'Geral').trim();
    final temSetorEspecifico =
        nomeSetorBruto.isNotEmpty && nomeSetorBruto.toLowerCase() != 'geral';
    final subtitulo = temSetorEspecifico
        ? '$nomePico • $nomeSetorBruto'
        : nomePico;

    final modalidade = ExtratorDetalhesTecnicosVia.extrairModalidade(escalada);
    final categoria = modalidade.isNotEmpty
        ? modalidade.toUpperCase()
        : t.navegacao.explorar.toUpperCase();

    final chips = <String>[];
    for (final atributo in ExtratorDetalhesTecnicosVia.extrairAtributosTecnicos(escalada)) {
      if (chips.length >= 3) break;
      chips.add(atributo.valor);
    }
    final ancoragem = ExtratorDetalhesTecnicosVia.extrairTipoAncoragem(escalada);
    if (ancoragem != null && chips.length < 4) {
      chips.add(ancoragem);
    }

    final caminhoMapaHeroi = estadoCroqui != null
        ? _primeiroCaminhoMapaValido(estadoCroqui.mapasMiniatura)
        : _primeiroCaminhoMapaValido(escalada.mapas);

    final caminhoImagem = caminhoMapaHeroi ??
        (setor != null ? _resolverImagemSetor(setor) : null) ??
        (grupo != null ? _resolverImagemGrupo(grupo) : null) ??
        _resolverThumbnailCroqui(idCroqui, croqui: croqui);

    return DadosCartaoCompartilhamento(
      tipoEntidade: TipoEntidadeCompartilhavel.via,
      idCroqui: idCroqui,
      uid: escalada.uid,
      titulo: obterNomeEscalada(escalada),
      subtituloLocalizacao: subtitulo,
      etiquetaCategoria: categoria,
      grauDestaque:
          ExtratorDetalhesTecnicosVia.extrairGrauOficialExibicao(escalada),
      ehClassica: ExtratorDetalhesTecnicosVia.extrairDestaque(escalada),
      chipsResumo: List.unmodifiable(chips),
      seloPessoal: seloPessoal,
      caminhoImagemHeroi: caminhoImagem,
      rotuloLinhaNoMapa: estadoCroqui?.rotuloLinhaNoMapa,
      nomePico: nomePico,
      nomeGrupo: grupo?.nome,
      nomeSetor: nomeSetorBruto.isNotEmpty ? nomeSetorBruto : 'Geral',
    );
  }

  static String _formatarContagemSetores(int n) =>
      t.compartilhamento.cardContagemSetores(n: n);

  static String _formatarContagemEscaladas(int n) =>
      t.compartilhamento.cardContagemEscaladas(n: n);

  static List<String> _resumirModalidades(Iterable<Escalada> escaladas) {
    final chaves = <String>{};
    for (final escalada in escaladas) {
      final chave = ExtratorDetalhesTecnicosVia.extrairChaveModalidade(
        escalada,
      );
      if (chave.isNotEmpty) {
        chaves.add(chave);
      }
    }
    return chaves
        .take(2)
        .map(ExtratorDetalhesTecnicosVia.traduzirRotuloModalidade)
        .toList(growable: false);
  }

  static String? _calcularFaixaGraus(Iterable<Escalada> escaladas) {
    final candidatos = <({int peso, String texto})>[];
    for (final escalada in escaladas) {
      final texto = obterTextoGrauEscalada(escalada).trim();
      if (texto.isEmpty || texto.toLowerCase() == 'projeto') continue;
      final peso = obterValorOrdenacaoGrau(escalada);
      if (peso >= 9998) continue;
      candidatos.add((peso: peso, texto: texto));
    }
    if (candidatos.isEmpty) return null;
    candidatos.sort((a, b) => a.peso.compareTo(b.peso));
    final minimo = candidatos.first.texto;
    final maximo = candidatos.last.texto;
    return minimo == maximo ? minimo : '$minimo – $maximo';
  }

  static String? _primeiroCaminhoMapaValido(Iterable<Mapa> mapas) {
    for (final mapa in mapas) {
      final caminho = mapa.caminhoImagemMapa.trim();
      if (caminho.isNotEmpty && mapa.larguraMapa > 0 && mapa.alturaMapa > 0) {
        return caminho;
      }
    }
    return null;
  }

  static String? _resolverImagemSetor(Setor setor) {
    if (setor.caminhoImagemCapa.trim().isNotEmpty) {
      return setor.caminhoImagemCapa.trim();
    }
    return _primeiroCaminhoMapaValido(setor.mapas);
  }

  static String? _resolverImagemGrupo(Grupo grupo) {
    if (grupo.caminhoImagemCapa.trim().isNotEmpty) {
      return grupo.caminhoImagemCapa.trim();
    }
    return _primeiroCaminhoMapaValido(grupo.mapas);
  }

  static String? _resolverImagemSetores(Iterable<Setor> setores) {
    for (final setor in setores) {
      final imagem = _resolverImagemSetor(setor);
      if (imagem != null) return imagem;
    }
    return null;
  }

  static String? _resolverThumbnailCroqui(
    String idCroqui, {
    Croqui? croqui,
  }) {
    final thumbDireta = croqui?.caminhoThumbnail.trim() ?? '';
    if (thumbDireta.isNotEmpty) return thumbDireta;

    final repo = DatasetRepository.instance;
    if (repo == null) return null;

    final dataset = repo.activeDataset.value;
    if (dataset != null) {
      for (final c in dataset.croquisBaixados) {
        if (c.id == idCroqui && c.caminhoThumbnail.trim().isNotEmpty) {
          return c.caminhoThumbnail.trim();
        }
      }
    }
    final croquiOnline = repo.gerenciadorSessaoOnline.obterCroquiOnline(
      idCroqui,
    );
    if (croquiOnline != null &&
        croquiOnline.caminhoThumbnail.trim().isNotEmpty) {
      return croquiOnline.caminhoThumbnail.trim();
    }
    return null;
  }
}
