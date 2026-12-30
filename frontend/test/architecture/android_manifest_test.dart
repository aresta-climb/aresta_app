// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Android Manifest Configuration', () {
    test('predictive back should be disabled globally to fix BetterFeedback', () {
      // Get the path to the AndroidManifest.xml
      final manifestFile = File('android/app/src/main/AndroidManifest.xml');
      
      // Ensure the file exists
      expect(manifestFile.existsSync(), isTrue, reason: 'AndroidManifest.xml not found');
      
      final manifestContent = manifestFile.readAsStringSync();
      
      // Ensure the fix is present
      expect(
        manifestContent.contains('android:enableOnBackInvokedCallback="false"'),
        isTrue,
        reason: 'The android:enableOnBackInvokedCallback="false" flag is missing from AndroidManifest.xml. '
                'This flag is crucial to prevent the BetterFeedback package from forcefully closing the app '
                'during the drawing phase on Android 14+ devices.',
      );
    });

    test('deve registrar App Links da vitrine /croquis/ em arestaclimb.com e www.arestaclimb.com', () {
      final manifestFile = File('android/app/src/main/AndroidManifest.xml');
      final manifestContent = manifestFile.readAsStringSync();

      expect(manifestContent, contains('android:host="arestaclimb.com"'));
      expect(manifestContent, contains('android:host="www.arestaclimb.com"'));
      expect(manifestContent, contains('android:pathPrefix="/croquis/"'));
    });

    test('deve registrar a meta-data da API Key do Google Maps para o Mapa Global clássico', () {
      final manifestFile = File('android/app/src/main/AndroidManifest.xml');
      final manifestContent = manifestFile.readAsStringSync();

      expect(
        manifestContent,
        contains('android:name="com.google.android.geo.API_KEY"'),
      );
      expect(
        manifestContent,
        contains('android:value="AIzaSyCjd3zB7EP0VR5G5RXb3s6u0GKRXlTs9i8"'),
      );
    });

    test('deve habilitar suporte nativo a RTL (android:supportsRtl="true")', () {
      final manifestFile = File('android/app/src/main/AndroidManifest.xml');
      final manifestContent = manifestFile.readAsStringSync();

      expect(manifestContent, contains('android:supportsRtl="true"'));
    });

    test('deve declarar configChanges completos para evitar recriação da MainActivity em mudanças de operadora/cor/fonte', () {
      final manifestFile = File('android/app/src/main/AndroidManifest.xml');
      final manifestContent = manifestFile.readAsStringSync();

      for (final flag in const <String>[
        'mcc',
        'mnc',
        'touchscreen',
        'navigation',
        'colorMode',
        'fontWeightAdjustment',
      ]) {
        expect(
          manifestContent,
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
