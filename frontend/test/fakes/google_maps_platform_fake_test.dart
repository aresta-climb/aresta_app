// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:google_maps_flutter_platform_interface/google_maps_flutter_platform_interface.dart';

import 'google_maps_platform_fake.dart';

void main() {
  late GoogleMapsFlutterPlatform plataformaOriginal;
  late GoogleMapsPlatformFake plataformaFake;

  setUp(() {
    plataformaOriginal = GoogleMapsFlutterPlatform.instance;
    plataformaFake = GoogleMapsPlatformFake();
    GoogleMapsFlutterPlatform.instance = plataformaFake;
  });

  tearDown(() {
    GoogleMapsFlutterPlatform.instance = plataformaOriginal;
  });

  testWidgets('GoogleMapsPlatformFake cria controlador, registra animateCamera e dispose', (
    tester,
  ) async {
    GoogleMapController? controladorCriado;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GoogleMap(
            initialCameraPosition: const CameraPosition(
              target: LatLng(-20.0, -44.0),
              zoom: 5.0,
            ),
            onMapCreated: (c) => controladorCriado = c,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(controladorCriado, isNotNull);

    await controladorCriado!.animateCamera(
      CameraUpdate.newLatLngZoom(const LatLng(-22.95, -43.15), 7.0),
    );
    expect(plataformaFake.atualizacoesCameraAnimadas, hasLength(1));

    await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
    await tester.pumpAndSettle();

    expect(plataformaFake.mapasDescartados, isNotEmpty);
  });

  test('GoogleMapsPlatformFake propaga erroAnimateCamera determinístico quando configurado', () async {
    plataformaFake.erroAnimateCamera = StateError('falha câmera nativa');
    await expectLater(
      plataformaFake.animateCamera(
        CameraUpdate.newLatLngZoom(const LatLng(-22.95, -43.15), 7.0),
        mapId: 1,
      ),
      throwsStateError,
    );
  });
}
