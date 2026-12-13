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

/// Indica se o [croqui] possui capa textual em `Croqui.paginas.capa` com conteúdo não vazio.
bool temCapaCroqui(Croqui croqui) {
  return croqui.hasPaginas() &&
      croqui.paginas.hasCapa() &&
      croqui.paginas.capa.conteudo.trim().isNotEmpty;
}

/// Retorna as páginas de regras declaradas em `Croqui.paginas.regras` na ordem do Protobuf.
List<PaginaTexto> obterPaginasRegras(Croqui croqui) {
  if (!croqui.hasPaginas()) return const [];
  return croqui.paginas.regras;
}

/// Retorna as páginas de exploração declaradas em `Croqui.paginas.explorar` na ordem do Protobuf.
List<PaginaTexto> obterPaginasExplorar(Croqui croqui) {
  if (!croqui.hasPaginas()) return const [];
  return croqui.paginas.explorar;
}

/// Retorna as páginas de comunidade declaradas em `Croqui.paginas.comunidade` na ordem do Protobuf.
List<PaginaTexto> obterPaginasComunidade(Croqui croqui) {
  if (!croqui.hasPaginas()) return const [];
  return croqui.paginas.comunidade;
}

/// Itera todas as instâncias de [PaginaTexto] presentes em `Croqui.paginas` (`regras`, `explorar` e `comunidade`).
Iterable<PaginaTexto> listarTodasPaginasTexto(Croqui croqui) sync* {
  if (!croqui.hasPaginas()) return;
  yield* croqui.paginas.regras;
  yield* croqui.paginas.explorar;
  yield* croqui.paginas.comunidade;
}

/// Indica se a seção `Regras e recomendações` possui ao menos uma página para exibição no Hub.
bool temConteudoRegras(Croqui croqui) => obterPaginasRegras(croqui).isNotEmpty;

/// Indica se o [pico] possui dados estruturados completos de associação local (nome e URL).
bool temAssociacaoLocal(Pico pico) {
  return pico.nomeAssociacao.trim().isNotEmpty &&
      pico.urlFiliacaoAssociacao.trim().isNotEmpty;
}

/// Indica se a seção `Explorar Local` possui ao menos um elemento para exibição no Hub.
bool temConteudoExplorarLocal(Croqui croqui, Pico pico) {
  return temCapaCroqui(croqui) ||
      obterPaginasExplorar(croqui).isNotEmpty ||
      pico.descricao.trim().isNotEmpty ||
      resolverUrlGoogleMapsPico(pico) != null;
}

/// Indica se a seção `Comunidade` possui ao menos uma página ou associação local configurada.
bool temConteudoComunidade(Croqui croqui, Pico pico) {
  return obterPaginasComunidade(croqui).isNotEmpty || temAssociacaoLocal(pico);
}
