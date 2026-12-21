// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:ui';
import '../i18n/generated/strings.g.dart';

/// Catálogo oficial e imutável dos 9 idiomas suportados pelo Aresta Climb (PEA-0023).
///
/// Compartilhado entre a UI (`slang`), documentos legais (`arestaclimb.com`) e
/// pacotes de tradução de croquis (`aresta_db`).
enum IdiomaApp {
  portugues(
    codigoIso: 'pt',
    regiaoIso: 'BR',
    nomeAutonimo: 'Português',
    appLocale: AppLocale.pt,
  ),
  ingles(
    codigoIso: 'en',
    regiaoIso: 'US',
    nomeAutonimo: 'English',
    appLocale: AppLocale.en,
  ),
  espanhol(
    codigoIso: 'es',
    regiaoIso: 'ES',
    nomeAutonimo: 'Español',
    appLocale: AppLocale.es,
  ),
  frances(
    codigoIso: 'fr',
    regiaoIso: 'FR',
    nomeAutonimo: 'Français',
    appLocale: AppLocale.fr,
  ),
  alemao(
    codigoIso: 'de',
    regiaoIso: 'DE',
    nomeAutonimo: 'Deutsch',
    appLocale: AppLocale.de,
  ),
  italiano(
    codigoIso: 'it',
    regiaoIso: 'IT',
    nomeAutonimo: 'Italiano',
    appLocale: AppLocale.it,
  ),
  holandes(
    codigoIso: 'nl',
    regiaoIso: 'NL',
    nomeAutonimo: 'Nederlands',
    appLocale: AppLocale.nl,
  ),
  japones(
    codigoIso: 'ja',
    regiaoIso: 'JP',
    nomeAutonimo: '日本語',
    appLocale: AppLocale.ja,
  ),
  arabe(
    codigoIso: 'ar',
    regiaoIso: 'SA',
    nomeAutonimo: 'العربية',
    appLocale: AppLocale.ar,
  );

  /// Código ISO 639-1 em minúsculas (`pt`, `en`, `es`, `fr`, `de`, `it`, `nl`, `ja`, `ar`).
  final String codigoIso;

  /// Código regional ISO 3166-1 usado na construção do [Locale] Flutter.
  final String regiaoIso;

  /// Nome autônimo exibido nos seletores de idioma sem bandeiras nacionais.
  final String nomeAutonimo;

  /// Locale correspondente gerado pelo `slang`.
  final AppLocale appLocale;

  const IdiomaApp({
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

  /// Tenta resolver um [IdiomaApp] a partir de [codigo] ISO 639-1 (ou tag BCP-47 como `pt_BR`/`ja-JP`).
  ///
  /// Retorna `null` quando [codigo] é nulo, vazio ou não pertence aos 9 idiomas oficiais.
  static IdiomaApp? tentarDeCodigoIso(String? codigo) {
    if (codigo == null || codigo.trim().isEmpty) return null;
    final limpo = codigo.trim().toLowerCase();
    final separador = limpo.indexOf(RegExp(r'[-_]'));
    final base = separador > 0 ? limpo.substring(0, separador) : limpo;
    for (final item in IdiomaApp.values) {
      if (item.codigoIso == base) return item;
    }
    return null;
  }

  /// Resolve o idioma inicial no Cold Start segundo a ordem canônica da PEA-0023 (§3.2):
  /// 1. Preferência persistida em [codigoPersistido] se pertencer aos 9 suportados;
  /// 2. [localeSistema] (`languageCode`) se pertencer aos 9 suportados;
  /// 3. Fallback global [IdiomaApp.ingles] (`en`).
  static IdiomaApp resolverParaColdStart({
    String? codigoPersistido,
    Locale? localeSistema,
  }) {
    final persistido = tentarDeCodigoIso(codigoPersistido);
    if (persistido != null) return persistido;

    final doSistema = tentarDeCodigoIso(localeSistema?.languageCode);
    if (doSistema != null) return doSistema;

    return IdiomaApp.ingles;
  }
}
