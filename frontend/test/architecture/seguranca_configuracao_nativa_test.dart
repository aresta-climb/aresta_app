// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Endurecimento Nativo Android e iOS (PEA-0018 Onda 1)', () {
    test('AndroidManifest.xml desabilita backup irrestrito em nuvem (allowBackup=false e fullBackupContent=false)', () {
      final manifesto = File(
        'android/app/src/main/AndroidManifest.xml',
      ).readAsStringSync();

      expect(manifesto, contains('android:allowBackup="false"'));
      expect(manifesto, contains('android:fullBackupContent="false"'));
      expect(manifesto, isNot(contains('android:allowBackup="true"')));
    });

    test('build.gradle.kts define namespace oficial app.escalada.croquis, realoca classes Kotlin e falha em release sem assinatura oficial', () {
      final gradle = File('android/app/build.gradle.kts').readAsStringSync();

      expect(gradle, contains('namespace = "app.escalada.croquis"'));
      expect(gradle, isNot(contains('com.example.frontend')));
      expect(gradle, contains('GradleException'));
      expect(gradle, contains('allowDebugSignForCiSmoke'));

      final mainActivity = File(
        'android/app/src/main/kotlin/app/escalada/croquis/MainActivity.kt',
      );
      final receiver = File(
        'android/app/src/main/kotlin/app/escalada/croquis/PackageReplacedReceiver.kt',
      );
      expect(mainActivity.existsSync(), isTrue);
      expect(receiver.existsSync(), isTrue);
      expect(
        mainActivity.readAsStringSync(),
        contains('package app.escalada.croquis'),
      );
      expect(
        receiver.readAsStringSync(),
        contains('package app.escalada.croquis'),
      );
      expect(
        Directory(
          'android/app/src/main/kotlin/com/example/frontend',
        ).existsSync(),
        isFalse,
      );
      final smokePacote = File(
        'tool/release_tools/smoke_test_pacote.dart',
      ).readAsStringSync();
      expect(smokePacote, isNot(contains('com.example.frontend')));
    });

    test(
      'Info.plist do iOS proíbe microfone, chave legada NSLocationAlwaysUsageDescription e modo background location, mantendo purpose strings exigidas pelo App Store Connect (ITMS-90683)',
      () {
        final infoPlist = File('ios/Runner/Info.plist').readAsStringSync();

        expect(infoPlist, isNot(contains('NSMicrophoneUsageDescription')));
        expect(infoPlist, isNot(contains('NSLocationAlwaysUsageDescription')));
        expect(infoPlist, isNot(contains('<string>location</string>')));
        expect(infoPlist, contains('NSCameraUsageDescription'));
        expect(infoPlist, contains('NSPhotoLibraryUsageDescription'));
        expect(infoPlist, contains('NSLocationWhenInUseUsageDescription'));
        // Exigido pela validação estática ITMS-90683 do App Store Connect porque
        // o plugin geolocator_apple referencia CLLocationManager.requestAlwaysAuthorization,
        // embora o aplicativo só utilize localização enquanto aberto.
        expect(
          infoPlist,
          contains('NSLocationAlwaysAndWhenInUseUsageDescription'),
        );
      },
    );
  });
}
