// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/openapi/generated/dart/idiomas_oficiais.dart';
import 'package:frontend/i18n/generated/strings.g.dart';
import 'package:frontend/idioma/catalogo_idiomas_app.dart';

void main() {
  group('IdiomaApp (Catálogo Oficial dos 9 Idiomas - PEA-0023)', () {
    test('mantém paridade exata 1:1 entre IdiomaApp, AppLocale (slang), pastas i18n e idiomasOficiaisAresta de aresta_api', () {
      expect(
        IdiomaApp.values.map((e) => e.codigoIso).toList(),
        idiomasOficiaisAresta,
      );
      expect(
        AppLocale.values.map((e) => e.languageCode).toSet(),
        idiomasOficiaisAresta.toSet(),
      );
      expect(AppLocale.values.length, idiomasOficiaisAresta.length);

      final dirI18n = Directory('lib/i18n').existsSync()
          ? Directory('lib/i18n')
          : Directory('frontend/lib/i18n');
      final pastasIdiomas = dirI18n
          .listSync()
          .whereType<Directory>()
          .map((d) => d.uri.pathSegments.where((s) => s.isNotEmpty).last)
          .where((nome) => nome != 'generated')
          .map((nome) => nome.split('-').first.toLowerCase())
          .toList()
        ..sort();
      final esperadosOrdenados = List<String>.from(idiomasOficiaisAresta)..sort();
      expect(pastasIdiomas, esperadosOrdenados);
    });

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

    test('mantém paridade integral de codigoBase, codigoBcp47, nomeAutonimo e ehRtl contra catalogoIdiomasOficiaisAresta', () {
      expect(IdiomaApp.values.length, catalogoIdiomasOficiaisAresta.length);
      for (var i = 0; i < catalogoIdiomasOficiaisAresta.length; i++) {
        final app = IdiomaApp.values[i];
        final canonico = catalogoIdiomasOficiaisAresta[i];
        expect(app.codigoIso, equals(canonico.codigoBase));
        expect(app.codigoBcp47, equals(canonico.codigoBcp47));
        expect(app.nomeAutonimo, equals(canonico.nomeAutonimo));
        expect(app.ehRtl, equals(canonico.ehRtl));
      }
    });

    test('normalizarTagBcp47 e tentarDeCodigoIso aplicam negociação hierárquica BCP 47', () {
      expect(IdiomaApp.normalizarTagBcp47('pt_br'), 'pt-BR');
      expect(IdiomaApp.normalizarTagBcp47('zh_HANS_cn_xprivate'), 'zh-Hans-CN-xprivate');
      expect(IdiomaApp.normalizarTagBcp47('es-419'), 'es-419');
      expect(IdiomaApp.normalizarTagBcp47('zh-YUE-hk'), 'zh-yue-HK');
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
