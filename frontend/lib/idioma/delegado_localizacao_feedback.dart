// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:feedback/feedback.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import '../i18n/generated/strings.g.dart';
import 'catalogo_idiomas_app.dart';

/// Traduções do overlay `BetterFeedback` alimentadas diretamente pelo catálogo
/// compilado `slang` para todos os 9 idiomas oficiais (incluindo Italiano e Holandês).
class LocalizacoesFeedbackAresta extends FeedbackLocalizations {
  final Translations _traducoes;

  /// Cria uma instância de [LocalizacoesFeedbackAresta] associada à árvore [_traducoes].
  const LocalizacoesFeedbackAresta(this._traducoes);

  @override
  String get submitButtonText => _traducoes.feedback.enviarBtn;

  @override
  String get feedbackDescriptionText => _traducoes.feedback.perguntaTipo;

  @override
  String get navigate => _traducoes.feedback.navegar;

  @override
  String get draw => _traducoes.feedback.desenhar;
}

/// Delegado [LocalizationsDelegate] próprio para o pacote `feedback` que garante
/// suporte nativo em `O(1)` aos 9 idiomas oficiais de `aresta_api` sem fallback
/// para inglês em Italiano (`it`) ou Holandês (`nl`).
class DelegadoLocalizacaoFeedback
    extends LocalizationsDelegate<FeedbackLocalizations> {
  /// Instância imutável compartilhada nas montagens raiz de `BetterFeedback`.
  static const DelegadoLocalizacaoFeedback instancia =
      DelegadoLocalizacaoFeedback._();

  const DelegadoLocalizacaoFeedback._();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<FeedbackLocalizations> load(Locale locale) {
    final idioma = IdiomaApp.tentarDeLocale(locale) ?? IdiomaApp.ingles;
    return SynchronousFuture<FeedbackLocalizations>(
      LocalizacoesFeedbackAresta(idioma.appLocale.translations),
    );
  }

  @override
  bool shouldReload(covariant LocalizationsDelegate<FeedbackLocalizations> old) =>
      false;
}
