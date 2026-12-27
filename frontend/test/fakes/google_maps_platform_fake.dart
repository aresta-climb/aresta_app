// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:google_maps_flutter_platform_interface/google_maps_flutter_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

/// Biblioteca `test-only` de Fake determinístico em memória para a fronteira nativa
/// do `google_maps_flutter` ([GoogleMapsFlutterPlatform]).
///
/// Aciona `onPlatformViewCreated` na montagem do widget, registra atualizações de câmera
/// (`animateCamera`), atualizações de marcadores e descartes (`dispose`), permitindo validar
/// integralmente [GoogleMapController] sem dependências nativas Android/iOS.
class GoogleMapsPlatformFake extends GoogleMapsFlutterPlatform
    with MockPlatformInterfaceMixin {
  /// Atualizações de câmera recebidas via [animateCamera].
  final List<CameraUpdate> atualizacoesCameraAnimadas = [];

  /// Identificadores de mapas descartados via [dispose].
  final List<int> mapasDescartados = [];

  /// Exceção determinística opcional lançada por [animateCamera].
  Object? erroAnimateCamera;

  @override
  Future<void> init(int mapId) async {}

  @override
  Future<void> updateMapConfiguration(
    MapConfiguration configuration, {
    required int mapId,
  }) async {}

  @override
  Future<void> updateMapOptions(
    Map<String, dynamic> optionsUpdate, {
    required int mapId,
  }) async {}

  @override
  Future<void> updateMarkers(
    MarkerUpdates markerUpdates, {
    required int mapId,
  }) async {}

  @override
  Future<void> updatePolygons(
    PolygonUpdates polygonUpdates, {
    required int mapId,
  }) async {}

  @override
  Future<void> updatePolylines(
    PolylineUpdates polylineUpdates, {
    required int mapId,
  }) async {}

  @override
  Future<void> updateCircles(
    CircleUpdates circleUpdates, {
    required int mapId,
  }) async {}

  @override
  Future<void> updateHeatmaps(
    HeatmapUpdates heatmapUpdates, {
    required int mapId,
  }) async {}

  @override
  Future<void> updateTileOverlays({
    required Set<TileOverlay> newTileOverlays,
    required int mapId,
  }) async {}

  @override
  Future<void> updateClusterManagers(
    ClusterManagerUpdates clusterManagerUpdates, {
    required int mapId,
  }) async {}

  @override
  Future<void> updateGroundOverlays(
    GroundOverlayUpdates groundOverlayUpdates, {
    required int mapId,
  }) async {}

  @override
  Future<void> animateCamera(
    CameraUpdate cameraUpdate, {
    required int mapId,
  }) async {
    final erro = erroAnimateCamera;
    if (erro != null) {
      throw erro;
    }
    atualizacoesCameraAnimadas.add(cameraUpdate);
  }

  @override
  Stream<CameraMoveStartedEvent> onCameraMoveStarted({required int mapId}) =>
      const Stream<CameraMoveStartedEvent>.empty();

  @override
  Stream<CameraMoveEvent> onCameraMove({required int mapId}) =>
      const Stream<CameraMoveEvent>.empty();

  @override
  Stream<CameraIdleEvent> onCameraIdle({required int mapId}) =>
      const Stream<CameraIdleEvent>.empty();

  @override
  Stream<MarkerTapEvent> onMarkerTap({required int mapId}) =>
      const Stream<MarkerTapEvent>.empty();

  @override
  Stream<InfoWindowTapEvent> onInfoWindowTap({required int mapId}) =>
      const Stream<InfoWindowTapEvent>.empty();

  @override
  Stream<MarkerDragStartEvent> onMarkerDragStart({required int mapId}) =>
      const Stream<MarkerDragStartEvent>.empty();

  @override
  Stream<MarkerDragEvent> onMarkerDrag({required int mapId}) =>
      const Stream<MarkerDragEvent>.empty();

  @override
  Stream<MarkerDragEndEvent> onMarkerDragEnd({required int mapId}) =>
      const Stream<MarkerDragEndEvent>.empty();

  @override
  Stream<PolylineTapEvent> onPolylineTap({required int mapId}) =>
      const Stream<PolylineTapEvent>.empty();

  @override
  Stream<PolygonTapEvent> onPolygonTap({required int mapId}) =>
      const Stream<PolygonTapEvent>.empty();

  @override
  Stream<CircleTapEvent> onCircleTap({required int mapId}) =>
      const Stream<CircleTapEvent>.empty();

  @override
  Stream<MapTapEvent> onTap({required int mapId}) =>
      const Stream<MapTapEvent>.empty();

  @override
  Stream<MapLongPressEvent> onLongPress({required int mapId}) =>
      const Stream<MapLongPressEvent>.empty();

  @override
  Stream<ClusterTapEvent> onClusterTap({required int mapId}) =>
      const Stream<ClusterTapEvent>.empty();

  @override
  Stream<GroundOverlayTapEvent> onGroundOverlayTap({required int mapId}) =>
      const Stream<GroundOverlayTapEvent>.empty();

  @override
  void dispose({required int mapId}) {
    mapasDescartados.add(mapId);
  }

  @override
  Widget buildViewWithConfiguration(
    int creationId,
    PlatformViewCreatedCallback onPlatformViewCreated, {
    required MapWidgetConfiguration widgetConfiguration,
    MapConfiguration mapConfiguration = const MapConfiguration(),
    MapObjects mapObjects = const MapObjects(),
  }) {
    return _SuperficieMapaFake(
      creationId: creationId,
      onPlatformViewCreated: onPlatformViewCreated,
    );
  }
}

class _SuperficieMapaFake extends StatefulWidget {
  final int creationId;
  final PlatformViewCreatedCallback onPlatformViewCreated;

  const _SuperficieMapaFake({
    required this.creationId,
    required this.onPlatformViewCreated,
  });

  @override
  State<_SuperficieMapaFake> createState() => _SuperficieMapaFakeState();
}

class _SuperficieMapaFakeState extends State<_SuperficieMapaFake> {
  @override
  void initState() {
    super.initState();
    scheduleMicrotask(() {
      if (mounted) {
        widget.onPlatformViewCreated(widget.creationId);
      }
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}
