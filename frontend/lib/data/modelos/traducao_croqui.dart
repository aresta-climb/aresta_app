// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:isolate';
import 'dart:typed_data';
import '../../aresta_api/proto/generated/croqui.pb.dart';
import '../../aresta_api/proto/generated/traducao_croqui.pb.dart';
import '../../idioma/catalogo_idiomas_app.dart';

/// Chaves canônicas tipadas dos campos traduzíveis de entidades de croqui (PEA-0023 §2.2).
///
/// Centraliza todas as chaves consumidas pelos ViewModels, páginas e modais,
/// eliminando strings mágicas espalhadas pelo código de UI.
abstract final class CamposTraducaoCroqui {
  static const String resumo = 'resumo';
  static const String descricao = 'descricao';
  static const String titulo = 'titulo';
  static const String subtitulo = 'subtitulo';
  static const String conteudo = 'conteudo';
  static const String tipoAncoragem = 'tipo_ancoragem';
  static const String protecoesMoveis = 'protecoes_moveis';
  static const String equipamentoRecomendado = 'equipamento_recomendado';
  static const String descricaoAcesso = 'descricao_acesso';
  static const String descricaoAncoragem = 'descricao_ancoragem';
  static const String textoVisivel = 'texto_visivel';
  static const String nome = 'nome';
  static const String mensagem = 'mensagem';
  static const String paginasRegrasConteudo = 'paginas.regras.conteudo';
  static const String paginasExplorarConteudo = 'paginas.explorar.conteudo';
  static const String paginasComunidadeConteudo = 'paginas.comunidade.conteudo';
}

/// Estado visual de transparência editorial exibido no topo de uma seção de croqui.
enum StatusTransparenciaTraducao {
  /// Texto já está no idioma original ou pacote 100% revisado por humanos e atualizado.
  nenhum,

  /// Usuário acionou o toggle local para visualizar temporariamente o texto original.
  exibindoOriginal,

  /// Pacote traduzido sinaliza que ao menos um campo pode estar desatualizado frente ao original.
  desatualizada,

  /// Pacote traduzido foi produzido total ou parcialmente por IA e está atualizado.
  ia,

  /// Idioma ativo difere do `idioma_original`, porém não há tradução disponível para o conteúdo exibido.
  originalFallback,
}

/// Resultado de consulta `O(1)` de um campo traduzível de uma entidade do croqui.
class TextoResolvidoCroqui {
  /// Texto pronto para exibição (traduzido ou fallback para o texto original).
  final String texto;

  /// Verdadeiro quando o texto exibido provém do pacote de tradução no idioma alvo.
  final bool traduzido;

  /// Origem editorial agregada do pacote de tradução (ou [OrigemTraducaoPacote_Enum.INDEFINIDO] em fallback).
  final OrigemTraducaoPacote_Enum origemGeral;

  /// Verdadeiro quando o pacote de tradução sinaliza conteúdo potencialmente desatualizado.
  final bool desatualizada;

  /// Verdadeiro quando o idioma ativo difere do original e o campo recorreu ao texto original.
  final bool usouFallbackOriginal;

  const TextoResolvidoCroqui({
    required this.texto,
    required this.traduzido,
    required this.origemGeral,
    required this.desatualizada,
    required this.usouFallbackOriginal,
  });
}

/// Referência imutável de um campo textual exibido em uma tela ou modal de croqui.
class CampoTraduzivelReferencia {
  /// UID NanoID 14c da entidade dona do campo (ex.: `croqui.uid`, `setor.uid`, `escalada.uid`).
  final String uid;

  /// Chave canônica do campo conforme Matriz §2.2 da PEA-0023 (ex.: `'resumo'`, `'descricao'`).
  final String campo;

  /// Texto original embutido no Protobuf [Croqui].
  final String textoOriginal;

  const CampoTraduzivelReferencia({
    required this.uid,
    required this.campo,
    required this.textoOriginal,
  });
}

/// Índice imutável em memória para resolução `O(1)` de traduções de um croqui.
///
/// Construído fora do UI Isolate via [deBytesEmIsolate] ou diretamente de um
/// [PacoteTraducaoCroqui], armazenando um mapa plano `"$uid::$campo" -> texto`
/// e os metadados pré-computados do pacote (`origemGeral`, `contemTraducaoDesatualizada`).
class ResolvedorTraducaoCroqui {
  /// Tag IETF BCP 47 do idioma em que o croqui original foi redigido (padrão `'pt-BR'`).
  final String idiomaOriginal;

  /// Tag IETF BCP 47 do idioma ativo selecionado pelo usuário.
  final String idiomaAtivo;

  /// Classificação editorial pré-computada do pacote compilado.
  final OrigemTraducaoPacote_Enum origemGeral;

  /// Verdadeiro quando o pacote compilado contém ao menos um campo desatualizado.
  final bool contemTraducaoDesatualizada;

  /// Índice plano `O(1)` mapeando `"$uid::$campo"` diretamente para o texto traduzido.
  final Map<String, String> _indiceCampos;

  const ResolvedorTraducaoCroqui._({
    required this.idiomaOriginal,
    required this.idiomaAtivo,
    required this.origemGeral,
    required this.contemTraducaoDesatualizada,
    required Map<String, String> indiceCampos,
  }) : _indiceCampos = indiceCampos;

  /// Cria um resolvedor sem pacote de tradução (ex.: mesmo idioma ou fallback de erro/indisponibilidade).
  factory ResolvedorTraducaoCroqui.semTraducao({
    required String idiomaOriginal,
    required String idiomaAtivo,
  }) {
    return ResolvedorTraducaoCroqui._(
      idiomaOriginal: normalizarCodigoIdioma(idiomaOriginal),
      idiomaAtivo: normalizarCodigoIdioma(idiomaAtivo),
      origemGeral: OrigemTraducaoPacote_Enum.INDEFINIDO,
      contemTraducaoDesatualizada: false,
      indiceCampos: const {},
    );
  }

  /// Cria um resolvedor imutável `O(1)` a partir de um [PacoteTraducaoCroqui] já decodificado.
  factory ResolvedorTraducaoCroqui.dePacote(
    PacoteTraducaoCroqui pacote, {
    String? idiomaOriginalFallback,
    String? idiomaAtivoFallback,
  }) {
    final mapa = <String, String>{};
    for (final entradaEntidade in pacote.entidades.entries) {
      final uid = entradaEntidade.key;
      for (final entradaCampo in entradaEntidade.value.campos.entries) {
        final texto = entradaCampo.value;
        if (texto.trim().isEmpty) continue;
        mapa['$uid::${entradaCampo.key}'] = texto;
      }
    }
    final orig = pacote.idiomaOriginal.trim().isNotEmpty
        ? pacote.idiomaOriginal
        : (idiomaOriginalFallback ?? 'pt-BR');
    final ativo = pacote.idioma.trim().isNotEmpty
        ? pacote.idioma
        : (idiomaAtivoFallback ?? orig);
    final pre = pacote.precomputados;
    return ResolvedorTraducaoCroqui._(
      idiomaOriginal: normalizarCodigoIdioma(orig),
      idiomaAtivo: normalizarCodigoIdioma(ativo),
      origemGeral: pre.origemGeral,
      contemTraducaoDesatualizada: pre.contemTraducaoDesatualizada,
      indiceCampos: Map.unmodifiable(mapa),
    );
  }

  /// Decodifica [bytes] de um `PacoteTraducaoCroqui` em background via [Isolate.run],
  /// preservando o orçamento de meio frame (`< 4–8 ms`) do UI Isolate.
  static Future<ResolvedorTraducaoCroqui> deBytesEmIsolate(
    Uint8List bytes, {
    required String idiomaOriginalFallback,
    required String idiomaAtivoFallback,
  }) async {
    final pacote = await Isolate.run<PacoteTraducaoCroqui>(() {
      return PacoteTraducaoCroqui.fromBuffer(bytes);
    });
    return ResolvedorTraducaoCroqui.dePacote(
      pacote,
      idiomaOriginalFallback: idiomaOriginalFallback,
      idiomaAtivoFallback: idiomaAtivoFallback,
    );
  }

  /// Localiza o pacote de tradução disponível para [idiomaAlvo] consultando primeiro
  /// `croqui.precomputados.idiomasTraducaoDisponiveis` (com negociação hierárquica BCP 47)
  /// e retornando o correspondente [ArquivoExterno] em `Croqui.arquivosExternos`.
  static ({String idiomaResolvido, ArquivoExterno entrada})?
      localizarPacoteDisponivel(
    Croqui croqui,
    String idiomaAlvo,
  ) {
    final disponiveis = croqui.precomputados.idiomasTraducaoDisponiveis;
    String? tagResolvida;
    for (final candidato in disponiveis) {
      if (idiomasEquivalentes(idiomaAlvo, candidato)) {
        tagResolvida = candidato;
        break;
      }
    }
    if (tagResolvida == null) return null;

    final caminhoEsperado = 'traducoes/$tagResolvida.binarypb';
    for (final ext in croqui.arquivosExternos) {
      if (ext.caminho.replaceFirst(RegExp(r'^/'), '') == caminhoEsperado) {
        return (idiomaResolvido: tagResolvida, entrada: ext);
      }
    }
    return null;
  }

  /// Normaliza uma tag IETF BCP 47 (`pt-BR`, `en`, `zh-Hans`, etc.),
  /// promovendo valores vazios ou o código legado `'pt'` para `'pt-BR'`.
  static String normalizarCodigoIdioma(String codigo) {
    final norm = IdiomaApp.normalizarTagBcp47(codigo);
    if (norm.isEmpty || norm == 'pt') return 'pt-BR';
    return norm;
  }

  /// Verifica se duas tags BCP 47 representam o mesmo idioma via negociação hierárquica
  /// (ex.: `pt-BR` ↔ `pt-PT`, `en-US` ↔ `en`, ou igualdade exata para idiomas fora dos 9).
  static bool idiomasEquivalentes(String idiomaA, String idiomaB) {
    final normA = normalizarCodigoIdioma(idiomaA);
    final normB = normalizarCodigoIdioma(idiomaB);
    if (normA.toLowerCase() == normB.toLowerCase()) return true;
    final appA = IdiomaApp.tentarDeCodigoIso(normA);
    final appB = IdiomaApp.tentarDeCodigoIso(normB);
    return appA != null && appA == appB;
  }

  /// Verdadeiro quando o idioma ativo do aplicativo coincide com o idioma original do croqui.
  bool get mesmoIdiomaOriginal =>
      idiomasEquivalentes(idiomaAtivo, idiomaOriginal);

  /// Verdadeiro quando existe ao menos um campo traduzido indexado neste pacote.
  bool get possuiTraducoes => _indiceCampos.isNotEmpty;

  /// Sigla ISO em caixa alta do idioma original (ex.: `'PT'`, `'FR'`, `'JA'`).
  String get siglaIdiomaOriginal =>
      idiomaOriginal.split('-').first.toUpperCase();

  /// Resolve um único campo textual em `O(1)`.
  ///
  /// Quando [exibirOriginal] for `true` ou [mesmoIdiomaOriginal] for `true`, retorna
  /// imediatamente [textoOriginal] sem alocar ou acessar disco/rede.
  TextoResolvidoCroqui resolver(
    String uid,
    String campo,
    String textoOriginal, {
    bool exibirOriginal = false,
  }) {
    if (textoOriginal.trim().isEmpty || mesmoIdiomaOriginal) {
      return TextoResolvidoCroqui(
        texto: textoOriginal,
        traduzido: false,
        origemGeral: OrigemTraducaoPacote_Enum.INDEFINIDO,
        desatualizada: false,
        usouFallbackOriginal: false,
      );
    }

    final chave = '$uid::$campo';
    final textoTraduzido = _indiceCampos[chave];
    if (textoTraduzido == null) {
      return TextoResolvidoCroqui(
        texto: textoOriginal,
        traduzido: false,
        origemGeral: OrigemTraducaoPacote_Enum.INDEFINIDO,
        desatualizada: false,
        usouFallbackOriginal: true,
      );
    }

    if (exibirOriginal) {
      return TextoResolvidoCroqui(
        texto: textoOriginal,
        traduzido: false,
        origemGeral: origemGeral,
        desatualizada: contemTraducaoDesatualizada,
        usouFallbackOriginal: false,
      );
    }

    return TextoResolvidoCroqui(
      texto: textoTraduzido,
      traduzido: true,
      origemGeral: origemGeral,
      desatualizada: contemTraducaoDesatualizada,
      usouFallbackOriginal: false,
    );
  }

  /// Avalia qual selo de transparência editorial deve ser exibido para o conjunto de [campos].
  ///
  /// Segue estritamente a prioridade da PEA-0023 (§4.4) utilizando os metadados pré-computados
  /// do pacote:
  /// 1. Mesmo idioma original → [StatusTransparenciaTraducao.nenhum];
  /// 2. Toggle `exibirOriginal` ativo com traduções disponíveis → [StatusTransparenciaTraducao.exibindoOriginal];
  /// 3. Pacote sinalizando `contemTraducaoDesatualizada` → [StatusTransparenciaTraducao.desatualizada];
  /// 4. Pacote `TOTALMENTE_IA` ou `MISTA_IA_E_HUMANA` → [StatusTransparenciaTraducao.ia];
  /// 5. Algum campo sem tradução no pacote ativo → [StatusTransparenciaTraducao.originalFallback];
  /// 6. Pacote `TOTALMENTE_HUMANA` e atualizado → [StatusTransparenciaTraducao.nenhum].
  StatusTransparenciaTraducao avaliarStatusSecao(
    Iterable<CampoTraduzivelReferencia> campos, {
    bool exibirOriginal = false,
  }) {
    if (mesmoIdiomaOriginal) return StatusTransparenciaTraducao.nenhum;

    var temCampoNaoVazio = false;
    var temAlgumaTraducao = false;
    var temFallback = false;

    for (final item in campos) {
      if (item.textoOriginal.trim().isEmpty) continue;
      temCampoNaoVazio = true;
      if (_indiceCampos.containsKey('${item.uid}::${item.campo}')) {
        temAlgumaTraducao = true;
      } else {
        temFallback = true;
      }
    }

    if (!temCampoNaoVazio) return StatusTransparenciaTraducao.nenhum;
    if (exibirOriginal && temAlgumaTraducao) {
      return StatusTransparenciaTraducao.exibindoOriginal;
    }
    if (temAlgumaTraducao) {
      if (contemTraducaoDesatualizada) {
        return StatusTransparenciaTraducao.desatualizada;
      }
      if (origemGeral == OrigemTraducaoPacote_Enum.TOTALMENTE_IA ||
          origemGeral == OrigemTraducaoPacote_Enum.MISTA_IA_E_HUMANA) {
        return StatusTransparenciaTraducao.ia;
      }
    }
    if (temFallback) return StatusTransparenciaTraducao.originalFallback;
    return StatusTransparenciaTraducao.nenhum;
  }
}

/// Estado reativo imutável da tradução ativa de um croqui em sessão.
class EstadoTraducaoCroqui {
  /// Resolvedor `O(1)` ativo para o croqui.
  final ResolvedorTraducaoCroqui resolvedor;

  /// Flag de sessão que alterna instantaneamente entre tradução e texto original.
  final bool exibirOriginal;

  /// Verdadeiro enquanto um pacote remoto ou local está sendo carregado/decodificado.
  final bool carregando;

  const EstadoTraducaoCroqui({
    required this.resolvedor,
    this.exibirOriginal = false,
    this.carregando = false,
  });

  /// Estado inicial neutro quando o croqui ainda não possui tradução carregada.
  factory EstadoTraducaoCroqui.inicial({
    required String idiomaOriginal,
    required String idiomaAtivo,
  }) {
    return EstadoTraducaoCroqui(
      resolvedor: ResolvedorTraducaoCroqui.semTraducao(
        idiomaOriginal: idiomaOriginal,
        idiomaAtivo: idiomaAtivo,
      ),
    );
  }

  /// Atalho direto para resolver um campo aplicando [exibirOriginal].
  TextoResolvidoCroqui resolver(
    String uid,
    String campo,
    String textoOriginal,
  ) {
    return resolvedor.resolver(
      uid,
      campo,
      textoOriginal,
      exibirOriginal: exibirOriginal,
    );
  }

  /// Atalho direto para avaliar o status de transparência editorial de uma seção.
  StatusTransparenciaTraducao avaliarStatusSecao(
    Iterable<CampoTraduzivelReferencia> campos,
  ) {
    return resolvedor.avaliarStatusSecao(
      campos,
      exibirOriginal: exibirOriginal,
    );
  }

  /// Retorna uma cópia atualizada com os campos modificados.
  EstadoTraducaoCroqui copiarCom({
    ResolvedorTraducaoCroqui? resolvedor,
    bool? exibirOriginal,
    bool? carregando,
  }) {
    return EstadoTraducaoCroqui(
      resolvedor: resolvedor ?? this.resolvedor,
      exibirOriginal: exibirOriginal ?? this.exibirOriginal,
      carregando: carregando ?? this.carregando,
    );
  }
}
