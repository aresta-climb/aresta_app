// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../aresta_api/proto/generated/croqui.pb.dart';
import '../../services/firebase/app_logger.dart';
import '../../services/firebase/telemetria.dart';
import '../../utils/paginas_croqui.dart' as paginas_croqui;
import '../function_library/comunidade_functions.dart';

/// Assinatura para abertura de links externos com nome amigável do serviço.
typedef AbridorLinkExternoSubpagina = Future<void> Function(
  String url,
  String nomeServico,
);

/// Assinatura para disparo de URIs nativas (ex.: `mailto:`) pelo sistema operacional.
typedef AbridorUriNativaSubpagina = Future<bool> Function(Uri uri);

/// ViewModel (MVVM) compartilhado pelas subpáginas informativas do Hub do Pico
/// ([ExplorarLocalPage], [ComunidadePicoPage], [ApoiePicoPage] e [RegrasPicoPage]).
///
/// Centraliza projeções de domínio sobre `Croqui.paginas` e [Pico], abertura de links
/// externos, cópia de chave PIX para a área de transferência, telemetria e composição de URIs
/// de contato para manter os widgets das subpáginas puramente declarativos (Dumb UI).
class SubpaginasPicoViewModel {
  /// Dados estruturados do pico.
  final Pico pico;

  /// Identificador único do croqui/pico.
  final String cragId;

  /// Objeto completo do croqui, quando aplicável à subpágina.
  final Croqui croqui;

  final AbridorLinkExternoSubpagina _abrirLinkExterno;
  final AbridorUriNativaSubpagina _abrirUri;

  /// Cria uma instância de [SubpaginasPicoViewModel].
  SubpaginasPicoViewModel({
    required this.pico,
    required this.cragId,
    Croqui? croqui,
    AbridorLinkExternoSubpagina? aoAbrirLinkExterno,
    AbridorUriNativaSubpagina? aoAbrirUri,
  })  : croqui = croqui ?? Croqui(),
        _abrirLinkExterno = aoAbrirLinkExterno ?? abrirLinkExterno,
        _abrirUri = aoAbrirUri ?? launchUrl;

  /// Indica se `Croqui.paginas.regras.conteudo` possui Markdown não vazio para exibição inline.
  bool get exibirConteudoBaseRegras =>
      paginas_croqui.temConteudoBaseRegras(croqui);

  /// Conteúdo Markdown base de Regras, ou string vazia quando ausente.
  String get conteudoBaseRegras =>
      paginas_croqui.obterConteudoBaseRegras(croqui);

  /// Indica se `Croqui.paginas.explorar.conteudo` possui Markdown não vazio para exibição inline.
  bool get exibirConteudoBaseExplorar =>
      paginas_croqui.temConteudoBaseExplorar(croqui);

  /// Conteúdo Markdown base de Explorar, ou string vazia quando ausente.
  String get conteudoBaseExplorar =>
      paginas_croqui.obterConteudoBaseExplorar(croqui);

  /// Indica se `Croqui.paginas.comunidade.conteudo` possui Markdown não vazio para exibição inline.
  bool get exibirConteudoBaseComunidade =>
      paginas_croqui.temConteudoBaseComunidade(croqui);

  /// Conteúdo Markdown base de Comunidade, ou string vazia quando ausente.
  String get conteudoBaseComunidade =>
      paginas_croqui.obterConteudoBaseComunidade(croqui);

  /// URL resolvida do Google Maps (link explícito ou fallback por coordenadas E7).
  String? get urlGoogleMaps => paginas_croqui.resolverUrlGoogleMapsPico(pico);

  /// Lista de subpáginas de regras declaradas em `Croqui.paginas.regras.subpaginas` na ordem do Protobuf.
  List<PaginaTexto> get paginasRegras =>
      paginas_croqui.obterPaginasRegras(croqui);

  /// Lista de subpáginas de exploração declaradas em `Croqui.paginas.explorar.subpaginas` na ordem do Protobuf.
  List<PaginaTexto> get paginasExplorar =>
      paginas_croqui.obterPaginasExplorar(croqui);

  /// Lista de subpáginas de comunidade declaradas em `Croqui.paginas.comunidade.subpaginas` na ordem do Protobuf.
  List<PaginaTexto> get paginasComunidade =>
      paginas_croqui.obterPaginasComunidade(croqui);

  /// Indica se [Pico.descricao] possui texto estruturado para o card "Sobre o local".
  bool get temDescricaoLocal => pico.descricao.trim().isNotEmpty;

  /// Indica se [pico] possui dados completos de associação local (nome e URL de filiação).
  bool get exibirAssociacaoLocal => paginas_croqui.temAssociacaoLocal(pico);

  /// Indica se há chave PIX de manutenção configurada para o pico.
  bool get temChavePix => pico.chavePixManutencao.isNotEmpty;

  /// Indica se há patrocinadores cadastrados para o pico.
  bool get temPatrocinadores => pico.patrocinadores.isNotEmpty;

  /// Abre a rota/localização do pico no Google Maps quando disponível.
  Future<void> abrirGoogleMaps() async {
    final url = urlGoogleMaps;
    if (url == null) return;
    await _abrirLinkExterno(url, 'Google Maps');
  }

  /// Abre a página externa de filiação da associação local do pico quando configurada.
  Future<void> abrirAssociacaoLocal() async {
    if (!exibirAssociacaoLocal) return;
    await _abrirLinkExterno(
      pico.urlFiliacaoAssociacao.trim(),
      pico.nomeAssociacao,
    );
  }

  /// Copia a chave PIX de manutenção do pico para a área de transferência e registra telemetria.
  void copiarChavePix() {
    AppLogger.instance.supervisionar(
      Clipboard.setData(ClipboardData(text: pico.chavePixManutencao)),
      '[SubpaginasPicoViewModel] Falha ao copiar chave PIX para a área de transferência',
    );
    TelemetryService.instance.logApoioPix(cragId);
  }

  static Uri _montarUriEmailContato(String assunto) {
    return Uri(
      scheme: 'mailto',
      path: 'contato@aresta.app',
    ).replace(
      queryParameters: {'subject': assunto},
    );
  }

  /// Abre o cliente de e-mail padrão para contato sobre patrocínio do pico.
  Future<void> abrirContatoPatrocinio() async {
    await _abrirUri(_montarUriEmailContato('Patrocinio ${pico.nome}'));
  }

  /// Abre o cliente de e-mail padrão para envio de sugestão ou correção sobre o pico.
  Future<void> abrirEnvioSugestao() async {
    await _abrirUri(_montarUriEmailContato('Sugestão/Correção ${pico.nome}'));
  }
}
