// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/openapi/generated/dart/idiomas_oficiais.dart';

void main() {
  group('Configuração do AndroidManifest e Locales Nativos', () {
    test(
      'gesto predictive back deve permanecer desabilitado globalmente para preservar o BetterFeedback',
      () {
        final arquivoManifesto = File('android/app/src/main/AndroidManifest.xml');

        expect(
          arquivoManifesto.existsSync(),
          isTrue,
          reason: 'AndroidManifest.xml não encontrado.',
        );

        final conteudoManifesto = arquivoManifesto.readAsStringSync();

        expect(
          conteudoManifesto.contains('android:enableOnBackInvokedCallback="false"'),
          isTrue,
          reason:
              'A flag android:enableOnBackInvokedCallback="false" está ausente em AndroidManifest.xml. '
              'Ela é necessária para evitar que o BetterFeedback feche o aplicativo durante a fase de desenho no Android 14+.',
        );
      },
    );

    test('deve registrar App Links da vitrine /croquis/ em arestaclimb.com e www.arestaclimb.com', () {
      final arquivoManifesto = File('android/app/src/main/AndroidManifest.xml');
      final conteudoManifesto = arquivoManifesto.readAsStringSync();

      expect(conteudoManifesto, contains('android:host="arestaclimb.com"'));
      expect(conteudoManifesto, contains('android:host="www.arestaclimb.com"'));
      expect(conteudoManifesto, contains('android:pathPrefix="/croquis/"'));
    });

    test('deve registrar a meta-data da API Key do Google Maps para o Mapa Global clássico', () {
      final arquivoManifesto = File('android/app/src/main/AndroidManifest.xml');
      final conteudoManifesto = arquivoManifesto.readAsStringSync();

      expect(
        conteudoManifesto,
        contains('android:name="com.google.android.geo.API_KEY"'),
      );
      expect(
        conteudoManifesto,
        contains('android:value="AIzaSyCjd3zB7EP0VR5G5RXb3s6u0GKRXlTs9i8"'),
      );
    });

    test('deve habilitar suporte nativo a RTL (android:supportsRtl="true")', () {
      final arquivoManifesto = File('android/app/src/main/AndroidManifest.xml');
      final conteudoManifesto = arquivoManifesto.readAsStringSync();

      expect(conteudoManifesto, contains('android:supportsRtl="true"'));
    });

    test(
      'deve declarar android:localeConfig="@xml/locales_config" com paridade 1:1 contra catalogoIdiomasOficiaisAresta',
      () {
        final arquivoManifesto = File('android/app/src/main/AndroidManifest.xml');
        final conteudoManifesto = arquivoManifesto.readAsStringSync();

        expect(
          conteudoManifesto,
          contains('android:localeConfig="@xml/locales_config"'),
          reason:
              'AndroidManifest.xml deve declarar android:localeConfig="@xml/locales_config" no elemento <application> para Preferências de Idioma por Aplicativo (Android 13+).',
        );

        final arquivoLocales = File(
          'android/app/src/main/res/xml/locales_config.xml',
        );
        expect(
          arquivoLocales.existsSync(),
          isTrue,
          reason: 'res/xml/locales_config.xml obrigatório está ausente.',
        );

        final conteudoXml = arquivoLocales.readAsStringSync();
        expect(conteudoXml, contains('<locale-config'));
        expect(conteudoXml, contains('</locale-config>'));

        final declarados = RegExp(r'<locale\s+android:name="([^"]+)"\s*/?>')
            .allMatches(conteudoXml)
            .map((m) => m.group(1)!.trim())
            .toList();
        final esperados = catalogoIdiomasOficiaisAresta
            .map((meta) => meta.codigoBcp47)
            .toList();

        expect(
          declarados.toSet().length,
          equals(declarados.length),
          reason: 'res/xml/locales_config.xml contém locales duplicados.',
        );
        expect(
          declarados,
          equals(esperados),
          reason:
              'res/xml/locales_config.xml deve espelhar exatamente as 9 tags BCP 47 de catalogoIdiomasOficiaisAresta.',
        );
      },
    );

    test('deve declarar configChanges completos para evitar recriação da MainActivity em mudanças de operadora/cor/fonte', () {
      final arquivoManifesto = File('android/app/src/main/AndroidManifest.xml');
      final conteudoManifesto = arquivoManifesto.readAsStringSync();

      for (final flag in const <String>[
        'mcc',
        'mnc',
        'touchscreen',
        'navigation',
        'colorMode',
        'fontWeightAdjustment',
      ]) {
        expect(
          conteudoManifesto,
          contains(flag),
          reason:
              'android:configChanges deve incluir "$flag" para impedir recriação da MainActivity/FlutterEngine.',
        );
      }
    });

    test('deve registrar ArestaApplication no AndroidManifest.xml para instalar Happy Eyeballs antes dos ContentProviders do Firebase', () {
      final manifestFile = File('android/app/src/main/AndroidManifest.xml');
      final manifestContent = manifestFile.readAsStringSync();

      expect(
        manifestContent,
        contains('android:name=".ArestaApplication"'),
        reason:
            'AndroidManifest.xml deve declarar android:name=".ArestaApplication" para instalar a fábrica HTTPS com OkHttp 5 (fastFallback) em attachBaseContext antes do FirebaseInitProvider.',
      );
    });
  });
}
