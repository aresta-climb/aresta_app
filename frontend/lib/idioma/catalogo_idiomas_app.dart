// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:ui';
import '../i18n/generated/strings.g.dart';

/// Catálogo oficial e imutável dos 9 idiomas suportados pelo Aresta Climb (PEA-0023).
///
/// Padronizado em tags IETF BCP 47 (`pt-BR`, `en`, `es`, `fr`, `de`, `it`, `nl`, `ja`, `ar`),
/// compartilhado entre a UI (`slang`), documentos legais (`arestaclimb.com`) e pacotes de
/// tradução de croquis (`aresta_db`), com negociação hierárquica BCP 47 (ex.: `pt-PT` → `pt-BR`).
enum IdiomaApp {
  portugues(
    codigoBcp47: 'pt-BR',
    codigoIso: 'pt',
    regiaoIso: 'BR',
    nomeAutonimo: 'Português',
    appLocale: AppLocale.ptBr,
  ),
  ingles(
    codigoBcp47: 'en',
    codigoIso: 'en',
    regiaoIso: 'US',
    nomeAutonimo: 'English',
    appLocale: AppLocale.en,
  ),
  espanhol(
    codigoBcp47: 'es',
    codigoIso: 'es',
    regiaoIso: 'ES',
    nomeAutonimo: 'Español',
    appLocale: AppLocale.es,
  ),
  frances(
    codigoBcp47: 'fr',
    codigoIso: 'fr',
    regiaoIso: 'FR',
    nomeAutonimo: 'Français',
    appLocale: AppLocale.fr,
  ),
  alemao(
    codigoBcp47: 'de',
    codigoIso: 'de',
    regiaoIso: 'DE',
    nomeAutonimo: 'Deutsch',
    appLocale: AppLocale.de,
  ),
  italiano(
    codigoBcp47: 'it',
    codigoIso: 'it',
    regiaoIso: 'IT',
    nomeAutonimo: 'Italiano',
    appLocale: AppLocale.it,
  ),
  holandes(
    codigoBcp47: 'nl',
    codigoIso: 'nl',
    regiaoIso: 'NL',
    nomeAutonimo: 'Nederlands',
    appLocale: AppLocale.nl,
  ),
  japones(
    codigoBcp47: 'ja',
    codigoIso: 'ja',
    regiaoIso: 'JP',
    nomeAutonimo: '日本語',
    appLocale: AppLocale.ja,
  ),
  arabe(
    codigoBcp47: 'ar',
    codigoIso: 'ar',
    regiaoIso: 'SA',
    nomeAutonimo: 'العربية',
    appLocale: AppLocale.ar,
  );

  /// Tag IETF BCP 47 canônica deste idioma (`pt-BR`, `en`, `es`, `fr`, `de`, `it`, `nl`, `ja`, `ar`).
  final String codigoBcp47;

  /// Subtag de idioma base ISO 639-1 em minúsculas (`pt`, `en`, `es`, `fr`, `de`, `it`, `nl`, `ja`, `ar`).
  final String codigoIso;

  /// Código regional ISO 3166-1 usado na construção do [Locale] Flutter.
  final String regiaoIso;

  /// Nome autônimo exibido nos seletores de idioma sem bandeiras nacionais.
  final String nomeAutonimo;

  /// Locale correspondente gerado pelo `slang`.
  final AppLocale appLocale;

  const IdiomaApp({
    required this.codigoBcp47,
    required this.codigoIso,
    required this.regiaoIso,
    required this.nomeAutonimo,
    required this.appLocale,
  });

  /// Sigla ISO em caixa alta exibida no seletor compacto (`PT`, `EN`, `JA`, `AR`).
  String get siglaIso => codigoIso.toUpperCase();

  /// Rótulo canônico sem bandeira (`PT · Português`, `JA · 日本語`, `AR · العربية`).
  String get rotuloSeletor => '$siglaIso · $nomeAutonimo';

  /// [Locale] completo correspondente ao idioma selecionado.
  Locale get locale => Locale(codigoIso, regiaoIso);

  /// Indica se a escrita deste idioma opera da direita para a esquerda (`RTL`).
  bool get ehRtl => this == IdiomaApp.arabe;

  /// [Locale] compatível com `feedback: ^3.2.0` (`GlobalFeedbackLocalizationsDelegate`),
  /// que suporta nativamente `pt`, `en`, `es`, `fr`, `de`, `ja` e `ar` (sem `countryCode`),
  /// recorrendo a `en` para `it` e `nl` sem emitir alertas em console.
  Locale get localeFeedbackCompativel {
    switch (this) {
      case IdiomaApp.portugues:
      case IdiomaApp.ingles:
      case IdiomaApp.espanhol:
      case IdiomaApp.frances:
      case IdiomaApp.alemao:
      case IdiomaApp.japones:
      case IdiomaApp.arabe:
        return Locale(codigoIso);
      case IdiomaApp.italiano:
      case IdiomaApp.holandes:
        return const Locale('en');
    }
  }

  /// Normaliza uma tag BCP 47 para o formato canônico (`lang[-Script][-REGION]`).
  static String normalizarTagBcp47(String? tag) {
    if (tag == null || tag.trim().isEmpty) return '';
    final partes = tag.trim().split(RegExp(r'[-_]')).where((p) => p.isNotEmpty).toList();
    if (partes.isEmpty) return '';
    final out = <String>[partes.first.toLowerCase()];
    for (var i = 1; i < partes.length; i++) {
      final p = partes[i];
      if (p.length == 4) {
        out.add('${p[0].toUpperCase()}${p.substring(1).toLowerCase()}');
      } else if (p.length == 2 || (p.length == 3 && int.tryParse(p) != null)) {
        out.add(p.toUpperCase());
      } else {
        out.add(p.toLowerCase());
      }
    }
    return out.join('-');
  }

  /// Tenta resolver um [IdiomaApp] via negociação hierárquica BCP 47,
  /// removendo subtags da direita para a esquerda até o idioma-base ISO 639-1
  /// (ex.: `pt-BR` → `pt-BR`, `pt-PT` ou `pt` → `pt-BR`, `en-GB` → `en`).
  static IdiomaApp? tentarDeCodigoIso(String? codigo) {
    final norm = normalizarTagBcp47(codigo);
    if (norm.isEmpty) return null;
    final partes = norm.toLowerCase().split('-');
    for (var len = partes.length; len >= 1; len--) {
      final candidato = partes.sublist(0, len).join('-');
      for (final item in IdiomaApp.values) {
        if (item.codigoBcp47.toLowerCase() == candidato ||
            (len == 1 && item.codigoIso == candidato)) {
          return item;
        }
      }
    }
    return null;
  }

  /// Resolve um [Locale] Flutter via negociação hierárquica BCP 47.
  static IdiomaApp? tentarDeLocale(Locale locale) =>
      tentarDeCodigoIso(locale.toLanguageTag());

  /// Resolve o idioma inicial no Cold Start segundo a ordem canônica da PEA-0023 (§3.2):
  /// 1. Preferência persistida em [codigoPersistido] (BCP 47 ou código legado);
  /// 2. Primeiro idioma suportado na lista ordenada [localesSistema] do SO (Android/iOS);
  /// 3. Fallback global [IdiomaApp.ingles] (`en`).
  static IdiomaApp resolverParaColdStart({
    String? codigoPersistido,
    List<Locale> localesSistema = const <Locale>[],
  }) {
    final persistido = tentarDeCodigoIso(codigoPersistido);
    if (persistido != null) return persistido;

    for (final loc in localesSistema) {
      final resolvido = tentarDeLocale(loc);
      if (resolvido != null) return resolvido;
    }

    return IdiomaApp.ingles;
  }
}
