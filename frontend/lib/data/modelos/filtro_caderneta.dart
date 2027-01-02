// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/foundation.dart';
import 'package:frontend/data/modelos/cadena.dart';
import 'package:frontend/data/modelos/tipo_ascensao.dart';
import 'package:frontend/data/modelos/tipo_escalada.dart';

const Map<int, int> _mapaDiacriticosLatinos = {
  0x00E0: 0x61,
  0x00E1: 0x61,
  0x00E2: 0x61,
  0x00E3: 0x61,
  0x00E4: 0x61,
  0x00E5: 0x61,
  0x00E8: 0x65,
  0x00E9: 0x65,
  0x00EA: 0x65,
  0x00EB: 0x65,
  0x00EC: 0x69,
  0x00ED: 0x69,
  0x00EE: 0x69,
  0x00EF: 0x69,
  0x00F2: 0x6F,
  0x00F3: 0x6F,
  0x00F4: 0x6F,
  0x00F5: 0x6F,
  0x00F6: 0x6F,
  0x00F9: 0x75,
  0x00FA: 0x75,
  0x00FB: 0x75,
  0x00FC: 0x75,
  0x00FD: 0x79,
  0x00FF: 0x79,
  0x00F1: 0x6E,
  0x00E7: 0x63,
};

final RegExp _espacosConsecutivosRegex = RegExp(r'\s+');

/// Normaliza [texto] para busca local insensível a maiúsculas, acentuação
/// latina e múltiplos espaços consecutivos.
String normalizarTextoBuscaCaderneta(String texto) {
  final limpo = texto.trim().toLowerCase();
  final semAcentos = String.fromCharCodes(
    limpo.runes.map((r) => _mapaDiacriticosLatinos[r] ?? r),
  );
  return semAcentos.replaceAll(_espacosConsecutivosRegex, ' ');
}

/// Escopo selecionado pelo escalador ao exportar a caderneta em planilha CSV.
enum EscopoExportacaoCsvCaderneta {
  /// Exporta 100% dos registros salvos na caderneta, ignorando filtros ativos.
  todaCaderneta,

  /// Exporta exclusivamente o subconjunto correspondente ao filtro ativo.
  apenasFiltroAtual,
}

/// Resultado observável da operação de exportação CSV da caderneta.
enum StatusExportacaoCsvCaderneta {
  /// Planilha gerada e entregue com sucesso ao menu de compartilhamento do SO.
  sucesso,

  /// Nenhum registro disponível no escopo selecionado para exportação.
  cadernetaVazia,

  /// Erro inesperado de I/O ou plataforma (já reportado ao Sentry via AppLogger).
  falha,
}

/// Metadados resolvidos localmente no catálogo offline para enriquecer busca,
/// filtros e exportação CSV de uma ascensão da caderneta.
@immutable
class MetadadosViaCaderneta {
  /// Cria um pacote imutável de metadados locais da via/bloco.
  const MetadadosViaCaderneta({
    this.nomeVia,
    this.grauOficial,
    this.nomeSetor,
    this.nomePico,
    this.croquiUid,
  });

  final String? nomeVia;
  final String? grauOficial;
  final String? nomeSetor;
  final String? nomePico;
  final String? croquiUid;
}

/// Opção de pico/croqui disponível para filtragem na caderneta, derivada
/// exclusivamente das ascensões reais do escalador.
@immutable
class OpcaoPicoFiltroCaderneta {
  /// Cria uma opção de pico identificada por [croquiUid] e rotulada por [nomePico].
  const OpcaoPicoFiltroCaderneta({
    required this.croquiUid,
    required this.nomePico,
  });

  final String croquiUid;
  final String nomePico;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OpcaoPicoFiltroCaderneta &&
          other.croquiUid == croquiUid &&
          other.nomePico == nomePico);

  @override
  int get hashCode => Object.hash(croquiUid, nomePico);
}

/// Critérios combináveis de busca textual e filtragem em memória da caderneta.
///
/// Mantido como estado efêmero da sessão da tela `CadernetaPage` (PMA-0062),
/// permitindo recalcular dinamicamente resumo, pirâmide de graus e histórico
/// sem alterar contadores vitalícios em outras superfícies do aplicativo.
@immutable
class FiltroCaderneta {
  /// Cria um estado imutável de filtro da caderneta (neutro por padrão).
  const FiltroCaderneta({
    this.termoBusca = '',
    this.croquiUidSelecionado,
    this.estilosSelecionados = const {},
    this.modalidadesSelecionadas = const {},
    this.anoSelecionado,
  });

  final String termoBusca;
  final String? croquiUidSelecionado;
  final Set<TipoAscensao> estilosSelecionados;
  final Set<TipoEscalada> modalidadesSelecionadas;
  final int? anoSelecionado;

  /// Indica se ao menos um critério de busca ou filtro está ativo.
  bool get possuiFiltroAtivo =>
      termoBusca.trim().isNotEmpty ||
      croquiUidSelecionado != null ||
      estilosSelecionados.isNotEmpty ||
      modalidadesSelecionadas.isNotEmpty ||
      anoSelecionado != null;

  /// Retorna um novo filtro completamente limpo (estado neutro).
  FiltroCaderneta limpar() => const FiltroCaderneta();

  /// Retorna uma cópia com os campos informados atualizados.
  FiltroCaderneta copyWith({
    String? termoBusca,
    String? Function()? croquiUidSelecionado,
    Set<TipoAscensao>? estilosSelecionados,
    Set<TipoEscalada>? modalidadesSelecionadas,
    int? Function()? anoSelecionado,
  }) {
    return FiltroCaderneta(
      termoBusca: termoBusca ?? this.termoBusca,
      croquiUidSelecionado: croquiUidSelecionado != null
          ? croquiUidSelecionado()
          : this.croquiUidSelecionado,
      estilosSelecionados: estilosSelecionados ?? this.estilosSelecionados,
      modalidadesSelecionadas:
          modalidadesSelecionadas ?? this.modalidadesSelecionadas,
      anoSelecionado:
          anoSelecionado != null ? anoSelecionado() : this.anoSelecionado,
    );
  }

  /// Avalia se [cadena] (enriquecida opcionalmente por [meta]) satisfaz todos
  /// os critérios ativos deste filtro (`AND` entre dimensões, `OR` interno em
  /// conjuntos multisseleção).
  bool corresponde(Cadena cadena, {MetadadosViaCaderneta? meta}) {
    final termoNormalizado = normalizarTextoBuscaCaderneta(termoBusca);
    final tokens = termoNormalizado.isEmpty
        ? const <String>[]
        : termoNormalizado.split(' ');
    return _correspondeComTokens(
      cadena,
      meta: meta,
      tokensBusca: tokens,
      textoMetadadosNormalizado: _normalizarMetadadosBusca(meta),
    );
  }

  bool _correspondeComTokens(
    Cadena cadena, {
    required MetadadosViaCaderneta? meta,
    required List<String> tokensBusca,
    required String textoMetadadosNormalizado,
  }) {
    if (croquiUidSelecionado != null &&
        meta?.croquiUid != croquiUidSelecionado) {
      return false;
    }
    if (anoSelecionado != null &&
        cadena.dataAscensao.year != anoSelecionado) {
      return false;
    }
    if (estilosSelecionados.isNotEmpty &&
        !estilosSelecionados.contains(cadena.tipoAscensao)) {
      return false;
    }
    if (modalidadesSelecionadas.isNotEmpty &&
        !modalidadesSelecionadas.contains(cadena.tipoEscalada)) {
      return false;
    }
    if (tokensBusca.isEmpty) {
      return true;
    }
    final notasNormalizadas =
        normalizarTextoBuscaCaderneta(cadena.notasPrivadas);
    final alvo = '$textoMetadadosNormalizado $notasNormalizadas';
    return tokensBusca.every(alvo.contains);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FiltroCaderneta &&
          other.termoBusca == termoBusca &&
          other.croquiUidSelecionado == croquiUidSelecionado &&
          other.anoSelecionado == anoSelecionado &&
          setEquals(other.estilosSelecionados, estilosSelecionados) &&
          setEquals(other.modalidadesSelecionadas, modalidadesSelecionadas));

  @override
  int get hashCode => Object.hash(
        termoBusca,
        croquiUidSelecionado,
        anoSelecionado,
        Object.hashAllUnordered(estilosSelecionados),
        Object.hashAllUnordered(modalidadesSelecionadas),
      );
}

String _normalizarMetadadosBusca(MetadadosViaCaderneta? meta) {
  if (meta == null) return '';
  return normalizarTextoBuscaCaderneta(
    '${meta.nomeVia ?? ''} ${meta.nomePico ?? ''} ${meta.nomeSetor ?? ''}',
  );
}

/// Filtra [cadenas] aplicando [filtro] em passagem única com pré-tokenização
/// do termo de busca e cache de metadados normalizados por `escaladaUid`.
List<Cadena> filtrarCadenasCaderneta(
  List<Cadena> cadenas,
  FiltroCaderneta filtro, {
  required MetadadosViaCaderneta? Function(String escaladaUid) obterMetadados,
}) {
  if (!filtro.possuiFiltroAtivo) {
    return List<Cadena>.unmodifiable(cadenas);
  }
  final termoNormalizado = normalizarTextoBuscaCaderneta(filtro.termoBusca);
  final tokens = termoNormalizado.isEmpty
      ? const <String>[]
      : termoNormalizado.split(' ');
  final cacheMeta = <String, MetadadosViaCaderneta?>{};
  final cacheTextoMeta = <String, String>{};
  final resultado = <Cadena>[];

  for (final cadena in cadenas) {
    final uid = cadena.escaladaUid;
    final meta = cacheMeta.containsKey(uid)
        ? cacheMeta[uid]
        : (cacheMeta[uid] = obterMetadados(uid));
    final textoMeta = tokens.isEmpty
        ? ''
        : (cacheTextoMeta[uid] ??= _normalizarMetadadosBusca(meta));
    if (filtro._correspondeComTokens(
      cadena,
      meta: meta,
      tokensBusca: tokens,
      textoMetadadosNormalizado: textoMeta,
    )) {
      resultado.add(cadena);
    }
  }
  return List<Cadena>.unmodifiable(resultado);
}

/// Extrai a lista de anos distintos presentes em [cadenas] em ordem decrescente.
List<int> extrairAnosDisponiveisCaderneta(Iterable<Cadena> cadenas) {
  final anos = <int>{
    for (final cadena in cadenas) cadena.dataAscensao.year,
  }.toList()
    ..sort((a, b) => b.compareTo(a));
  return List<int>.unmodifiable(anos);
}

/// Extrai a lista ordenada alfabeticamente de picos/croquis distintos com ao
/// menos uma ascensão registrada e metadados hidratados válidos.
List<OpcaoPicoFiltroCaderneta> extrairPicosDisponiveisCaderneta(
  Iterable<Cadena> cadenas, {
  required MetadadosViaCaderneta? Function(String escaladaUid) obterMetadados,
}) {
  final porCroquiUid = <String, OpcaoPicoFiltroCaderneta>{};
  for (final cadena in cadenas) {
    final meta = obterMetadados(cadena.escaladaUid);
    final croquiUid = meta?.croquiUid?.trim();
    final nomePico = meta?.nomePico?.trim();
    if (croquiUid == null ||
        croquiUid.isEmpty ||
        nomePico == null ||
        nomePico.isEmpty) {
      continue;
    }
    porCroquiUid.putIfAbsent(
      croquiUid,
      () => OpcaoPicoFiltroCaderneta(
        croquiUid: croquiUid,
        nomePico: nomePico,
      ),
    );
  }
  final opcoes = porCroquiUid.values.toList()
    ..sort(
      (a, b) => normalizarTextoBuscaCaderneta(a.nomePico).compareTo(
        normalizarTextoBuscaCaderneta(b.nomePico),
      ),
    );
  return List<OpcaoPicoFiltroCaderneta>.unmodifiable(opcoes);
}
