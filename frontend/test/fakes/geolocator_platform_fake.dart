// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:math' as math;
import 'package:geolocator/geolocator.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

/// Biblioteca Fake determinística de [GeolocatorPlatform] para simular GPS, permissões e cálculo geodésico.
class GeolocatorPlatformFake extends GeolocatorPlatform
    with MockPlatformInterfaceMixin {
  bool isLocationServiceEnabledResult = true;
  Object? erroServicoLocalizacao;
  LocationPermission checkPermissionResult = LocationPermission.always;
  LocationPermission requestPermissionResult = LocationPermission.always;
  Position? currentPositionResult;
  Position? lastKnownPositionResult;
  Exception? currentPositionException;
  bool openAppSettingsCalled = false;
  Stream<Position>? positionStreamOverride;

  LocationSettings? lastCurrentPositionSettings;
  LocationSettings? lastStreamSettings;

  @override
  Stream<Position> getPositionStream({LocationSettings? locationSettings}) {
    lastStreamSettings = locationSettings;
    if (positionStreamOverride != null) {
      return positionStreamOverride!;
    }
    if (currentPositionException != null) {
      return Stream.error(currentPositionException!);
    }
    if (currentPositionResult != null) {
      return Stream.value(currentPositionResult!);
    }
    return Stream.value(
      Position(
        latitude: -20.0,
        longitude: -44.0,
        timestamp: DateTime.utc(2026, 1, 1),
        accuracy: 5.0,
        altitude: 1000.0,
        heading: 0.0,
        speed: 0.0,
        speedAccuracy: 0.0,
        altitudeAccuracy: 0.0,
        headingAccuracy: 0.0,
      ),
    );
  }

  @override
  Future<bool> openAppSettings() async {
    openAppSettingsCalled = true;
    return true;
  }

  @override
  Future<bool> isLocationServiceEnabled() async {
    if (erroServicoLocalizacao != null) {
      throw erroServicoLocalizacao!;
    }
    return isLocationServiceEnabledResult;
  }

  @override
  Future<LocationPermission> checkPermission() async => checkPermissionResult;

  @override
  Future<LocationPermission> requestPermission() async =>
      requestPermissionResult;

  @override
  Future<Position?> getLastKnownPosition({
    bool forceLocationManager = false,
  }) async => lastKnownPositionResult;

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async {
    lastCurrentPositionSettings = locationSettings;
    if (currentPositionException != null) {
      throw currentPositionException!;
    }
    if (currentPositionResult != null) {
      return currentPositionResult!;
    }
    return Position(
      latitude: -20.0,
      longitude: -44.0,
      timestamp: DateTime.utc(2026, 1, 1),
      accuracy: 5.0,
      altitude: 1000.0,
      heading: 0.0,
      speed: 0.0,
      speedAccuracy: 0.0,
      altitudeAccuracy: 0.0,
      headingAccuracy: 0.0,
    );
  }

  @override
  double distanceBetween(
    double startLatitude,
    double startLongitude,
    double endLatitude,
    double endLongitude,
  ) {
    const double earthRadius = 6378137.0;
    final double dLat = _toRadians(endLatitude - startLatitude);
    final double dLon = _toRadians(endLongitude - startLongitude);

    final double a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_toRadians(startLatitude)) *
            math.cos(_toRadians(endLatitude)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final double c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));

    return earthRadius * c;
  }

  double _toRadians(double degree) => degree * math.pi / 180.0;
}
