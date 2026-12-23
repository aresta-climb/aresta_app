// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/idioma/catalogo_idiomas_app.dart';

void main() {
  group('IdiomaApp (Catálogo Oficial dos 9 Idiomas - PEA-0023)', () {
    test('expõe exatamente os 9 idiomas oficiais com tag BCP 47, sigla ISO, nome autônimo e flag RTL', () {
      expect(
        IdiomaApp.values.map((e) => e.codigoBcp47).toList(),
        ['pt-BR', 'en', 'es', 'fr', 'de', 'it', 'nl', 'ja', 'ar'],
      );
      expect(
        IdiomaApp.values.map((e) => e.codigoIso).toList(),
        ['pt', 'en', 'es', 'fr', 'de', 'it', 'nl', 'ja', 'ar'],
      );
      expect(IdiomaApp.portugues.rotuloSeletor, 'PT · Português');
      expect(IdiomaApp.japones.rotuloSeletor, 'JA · 日本語');
      expect(IdiomaApp.arabe.rotuloSeletor, 'AR · العربية');
      expect(IdiomaApp.arabe.ehRtl, isTrue);
      expect(IdiomaApp.portugues.ehRtl, isFalse);
      expect(IdiomaApp.japones.locale, const Locale('ja', 'JP'));
    });

    test('localeFeedbackCompativel mapeia os 7 idiomas suportados nativamente e faz fallback para en em it/nl', () {
      for (final suportado in const [
        IdiomaApp.portugues,
        IdiomaApp.ingles,
        IdiomaApp.espanhol,
        IdiomaApp.frances,
        IdiomaApp.alemao,
        IdiomaApp.japones,
        IdiomaApp.arabe,
      ]) {
        expect(
          suportado.localeFeedbackCompativel,
          Locale(suportado.codigoIso),
        );
      }
      expect(IdiomaApp.italiano.localeFeedbackCompativel, const Locale('en'));
      expect(IdiomaApp.holandes.localeFeedbackCompativel, const Locale('en'));
    });

    test('normalizarTagBcp47 e tentarDeCodigoIso aplicam negociação hierárquica BCP 47', () {
      expect(IdiomaApp.normalizarTagBcp47('pt_br'), 'pt-BR');
      expect(IdiomaApp.normalizarTagBcp47('zh_HANS_cn_xprivate'), 'zh-Hans-CN-xprivate');
      expect(IdiomaApp.normalizarTagBcp47('es-419'), 'es-419');
      expect(IdiomaApp.normalizarTagBcp47('---'), '');
      expect(IdiomaApp.normalizarTagBcp47(null), '');

      expect(IdiomaApp.tentarDeCodigoIso('pt-BR'), IdiomaApp.portugues);
      expect(IdiomaApp.tentarDeCodigoIso('pt_BR'), IdiomaApp.portugues);
      expect(IdiomaApp.tentarDeCodigoIso('pt-PT'), IdiomaApp.portugues);
      expect(IdiomaApp.tentarDeCodigoIso('pt'), IdiomaApp.portugues);
      expect(IdiomaApp.tentarDeCodigoIso('en-GB'), IdiomaApp.ingles);
      expect(IdiomaApp.tentarDeCodigoIso('JA-jp'), IdiomaApp.japones);
      expect(IdiomaApp.tentarDeCodigoIso('ar'), IdiomaApp.arabe);
      expect(IdiomaApp.tentarDeCodigoIso('zh-Hans-CN'), isNull);
      expect(IdiomaApp.tentarDeCodigoIso('ko'), isNull);
      expect(IdiomaApp.tentarDeCodigoIso('   '), isNull);
      expect(IdiomaApp.tentarDeCodigoIso(null), isNull);
    });

    test('resolverParaColdStart prioriza preferência salva -> lista ordenada do SO -> fallback global en', () {
      expect(
        IdiomaApp.resolverParaColdStart(
          codigoPersistido: 'fr',
          localesSistema: const [Locale('ja', 'JP')],
        ),
        IdiomaApp.frances,
      );
      expect(
        IdiomaApp.resolverParaColdStart(
          codigoPersistido: 'pt',
          localesSistema: const [Locale('en', 'US')],
        ),
        IdiomaApp.portugues,
      );
      expect(
        IdiomaApp.resolverParaColdStart(
          codigoPersistido: null,
          localesSistema: const [Locale('ko', 'KR'), Locale('pt', 'PT')],
        ),
        IdiomaApp.portugues,
      );
      expect(
        IdiomaApp.resolverParaColdStart(
          codigoPersistido: null,
          localesSistema: const [Locale('zh', 'TW'), Locale('ja', 'JP')],
        ),
        IdiomaApp.japones,
      );
      expect(
        IdiomaApp.resolverParaColdStart(
          codigoPersistido: 'invalido',
          localesSistema: const [Locale('ko', 'KR'), Locale('ru', 'RU')],
        ),
        IdiomaApp.ingles,
      );
    });
  });
}
