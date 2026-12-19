// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import '../aresta_api/proto/generated/croqui.pb.dart';

/// Resolve o link de navegação para o Google Maps a partir dos dados estruturados do [pico].
///
/// Prioriza [Pico.urlGoogleMaps] quando preenchido e não vazio. Caso contrário,
/// converte as coordenadas geográficas no padrão E7 de [Pico.localizacao] para
/// graus decimais na URL universal de busca do Google Maps. Retorna `null` quando
/// não há link nem coordenadas válidas.
String? resolverUrlGoogleMapsPico(Pico pico) {
  if (pico.urlGoogleMaps.trim().isNotEmpty) {
    return pico.urlGoogleMaps.trim();
  }

  if (pico.hasLocalizacao()) {
    final latE7 = pico.localizacao.latitude;
    final lonE7 = pico.localizacao.longitude;
    if (latE7 != 0 || lonE7 != 0) {
      final lat = latE7 / 10000000.0;
      final lon = lonE7 / 10000000.0;
      return 'https://www.google.com/maps/search/?api=1&query=$lat,$lon';
    }
  }

  return null;
}

String _extrairConteudoBase(SecaoPaginas secao) {
  if (!secao.hasConteudo()) return '';
  final texto = secao.conteudo.conteudo;
  return texto.trim().isNotEmpty ? texto : '';
}

/// Retorna o texto Markdown base de `Croqui.paginas.regras.conteudo`, ou vazio quando ausente.
String obterConteudoBaseRegras(Croqui croqui) {
  if (!croqui.hasPaginas() || !croqui.paginas.hasRegras()) return '';
  return _extrairConteudoBase(croqui.paginas.regras);
}

/// Retorna o texto Markdown base de `Croqui.paginas.explorar.conteudo`, ou vazio quando ausente.
String obterConteudoBaseExplorar(Croqui croqui) {
  if (!croqui.hasPaginas() || !croqui.paginas.hasExplorar()) return '';
  return _extrairConteudoBase(croqui.paginas.explorar);
}

/// Retorna o texto Markdown base de `Croqui.paginas.comunidade.conteudo`, ou vazio quando ausente.
String obterConteudoBaseComunidade(Croqui croqui) {
  if (!croqui.hasPaginas() || !croqui.paginas.hasComunidade()) return '';
  return _extrairConteudoBase(croqui.paginas.comunidade);
}

/// Indica se `Croqui.paginas.regras.conteudo` possui Markdown não vazio.
bool temConteudoBaseRegras(Croqui croqui) =>
    obterConteudoBaseRegras(croqui).isNotEmpty;

/// Indica se `Croqui.paginas.explorar.conteudo` possui Markdown não vazio.
bool temConteudoBaseExplorar(Croqui croqui) =>
    obterConteudoBaseExplorar(croqui).isNotEmpty;

/// Indica se `Croqui.paginas.comunidade.conteudo` possui Markdown não vazio.
bool temConteudoBaseComunidade(Croqui croqui) =>
    obterConteudoBaseComunidade(croqui).isNotEmpty;

/// Retorna as subpáginas de regras declaradas em `Croqui.paginas.regras.subpaginas` na ordem do Protobuf.
List<PaginaTexto> obterPaginasRegras(Croqui croqui) {
  if (!croqui.hasPaginas() || !croqui.paginas.hasRegras()) return const [];
  return croqui.paginas.regras.subpaginas;
}

/// Retorna as subpáginas de exploração declaradas em `Croqui.paginas.explorar.subpaginas` na ordem do Protobuf.
List<PaginaTexto> obterPaginasExplorar(Croqui croqui) {
  if (!croqui.hasPaginas() || !croqui.paginas.hasExplorar()) return const [];
  return croqui.paginas.explorar.subpaginas;
}

/// Retorna as subpáginas de comunidade declaradas em `Croqui.paginas.comunidade.subpaginas` na ordem do Protobuf.
List<PaginaTexto> obterPaginasComunidade(Croqui croqui) {
  if (!croqui.hasPaginas() || !croqui.paginas.hasComunidade()) return const [];
  return croqui.paginas.comunidade.subpaginas;
}

/// Itera todas as instâncias de [PaginaTexto] presentes nas `subpaginas` de `Croqui.paginas`.
Iterable<PaginaTexto> listarTodasPaginasTexto(Croqui croqui) sync* {
  if (!croqui.hasPaginas()) return;
  if (croqui.paginas.hasRegras()) yield* croqui.paginas.regras.subpaginas;
  if (croqui.paginas.hasExplorar()) yield* croqui.paginas.explorar.subpaginas;
  if (croqui.paginas.hasComunidade()) {
    yield* croqui.paginas.comunidade.subpaginas;
  }
}

/// Indica se a seção `Regras e recomendações` possui conteúdo base ou subpáginas para exibição no Hub.
bool temConteudoRegras(Croqui croqui) {
  return temConteudoBaseRegras(croqui) || obterPaginasRegras(croqui).isNotEmpty;
}

/// Indica se o [pico] possui dados estruturados completos de associação local (nome e URL).
bool temAssociacaoLocal(Pico pico) {
  return pico.nomeAssociacao.trim().isNotEmpty &&
      pico.urlFiliacaoAssociacao.trim().isNotEmpty;
}

/// Indica se a seção `Explorar Local` possui ao menos um elemento para exibição no Hub.
bool temConteudoExplorarLocal(Croqui croqui, Pico pico) {
  return temConteudoBaseExplorar(croqui) ||
      obterPaginasExplorar(croqui).isNotEmpty ||
      pico.descricao.trim().isNotEmpty ||
      resolverUrlGoogleMapsPico(pico) != null;
}

/// Indica se a seção `Comunidade` possui conteúdo base, subpágina ou associação local configurada.
bool temConteudoComunidade(Croqui croqui, Pico pico) {
  return temConteudoBaseComunidade(croqui) ||
      obterPaginasComunidade(croqui).isNotEmpty ||
      temAssociacaoLocal(pico);
}
