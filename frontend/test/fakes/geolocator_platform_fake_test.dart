// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'geolocator_platform_fake.dart';

void main() {
  group('GeolocatorPlatformFake', () {
    test('retorna permissões, posições configuradas, falhas determinísticas e distância Haversine', () async {
      final fake = GeolocatorPlatformFake();

      expect(await fake.isLocationServiceEnabled(), isTrue);
      expect(await fake.checkPermission(), LocationPermission.always);
      expect(await fake.requestPermission(), LocationPermission.always);
      expect(await fake.getLastKnownPosition(), isNull);

      final posPadrao = await fake.getCurrentPosition();
      expect(posPadrao.latitude, -20.0);
      expect((await fake.getPositionStream().first).longitude, -44.0);

      final posCustom = Position(
        latitude: -19.5,
        longitude: -43.5,
        timestamp: DateTime.utc(2026, 5, 1),
        accuracy: 3.0,
        altitude: 900.0,
        heading: 0.0,
        speed: 0.0,
        speedAccuracy: 0.0,
        altitudeAccuracy: 0.0,
        headingAccuracy: 0.0,
      );
      fake.currentPositionResult = posCustom;
      fake.lastKnownPositionResult = posCustom;
      expect(await fake.getCurrentPosition(), posCustom);
      expect(await fake.getLastKnownPosition(), posCustom);
      expect(await fake.getPositionStream().first, posCustom);

      expect(await fake.openAppSettings(), isTrue);
      expect(fake.openAppSettingsCalled, isTrue);

      final metros = fake.distanceBetween(-20.0, -44.0, -20.0, -44.01);
      expect(metros, greaterThan(900));
      expect(metros, lessThan(1200));

      fake.currentPositionException = Exception('sem sinal');
      await expectLater(fake.getCurrentPosition(), throwsException);
      await expectLater(fake.getPositionStream().first, throwsException);

      fake.erroServicoLocalizacao = StateError('gps indisponivel');
      await expectLater(fake.isLocationServiceEnabled(), throwsStateError);
    });
  });
}
