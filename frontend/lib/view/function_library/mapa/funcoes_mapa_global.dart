// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../idioma/controlador_idioma_app.dart';
import '../../../widgets/card_pico.dart';
import '../../view_models/mapa_pico_view_model.dart';

/// Faixas discretas de zoom do Mapa Global clássico para escalonamento de marcadores.
enum FaixaZoomMapa {
  /// Visão macro (zoom < 6.0): pinos compactos (40px) sem rótulo textual.
  macro,

  /// Visão regional (6.0 <= zoom < 9.0): pinos médios (65px) sem rótulo textual.
  regional,

  /// Visão local (zoom >= 9.0): pinos completos (85px) com balão de texto desacoplado.
  local,
}

/// Classifica o nível de zoom atual da câmera na respectiva [FaixaZoomMapa].
FaixaZoomMapa obterFaixaZoom(double zoom) {
  if (zoom < 6.0) {
    return FaixaZoomMapa.macro;
  }
  if (zoom < 9.0) {
    return FaixaZoomMapa.regional;
  }
  return FaixaZoomMapa.local;
}

/// Exibe um modal inferior (`BottomSheet`) contendo o [CragCard] do pico selecionado no mapa.
void exibirModalPicoMapa({
  required BuildContext context,
  required MapaPicoViewModel pico,
  required ValueListenable<Map<String, double>> picosEmDownload,
  required VoidCallback aoBaixar,
  VoidCallback? aoAbrir,
}) {
  final cardDados = pico.paraCardCroquiViewModel();

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    builder: (modalContext) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                decoration: BoxDecoration(
                  color: Theme.of(modalContext).cardColor,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Stack(
                  children: [
                    CragCard(
                      dados: cardDados,
                      downloadingCrags: picosEmDownload,
                      onDownload: () {
                        aoBaixar();
                        Navigator.of(modalContext).pop();
                      },
                      onOpen: aoAbrir != null
                          ? () {
                              Navigator.of(modalContext).pop();
                              aoAbrir();
                            }
                          : null,
                    ),
                    PositionedDirectional(
                      top: 4,
                      end: 4,
                      child: Material(
                        color: Colors.black.withValues(alpha: 0.55),
                        shape: const CircleBorder(),
                        child: IconButton(
                          key: const Key('btn_fechar_modal_pico_mapa'),
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          tooltip: modalContext.textos.comum.fechar,
                          icon: const Icon(
                            Icons.close_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                          onPressed: () => Navigator.of(modalContext).pop(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// Constrói o conjunto de marcadores do Google Maps para os [picos] na faixa de zoom ativa.
///
/// Na faixa [FaixaZoomMapa.local], desacopla o pino interativo (prioridade `zIndexInt: 2`)
/// do balão de texto flutuante (`zIndexInt: 1`, `consumeTapEvents: false`) e resolve o ícone
/// com verificação segura de nulidade para prevenir exceções de `null check`.
Set<Marker> construirMarcadoresMapaGlobal({
  required BuildContext context,
  required Iterable<MapaPicoViewModel> picos,
  required ValueListenable<Map<String, double>> picosEmDownload,
  required ValueChanged<MapaPicoViewModel> aoBaixar,
  ValueChanged<MapaPicoViewModel>? aoAbrir,
  BitmapDescriptor? iconeMacro,
  BitmapDescriptor? iconeRegional,
  BitmapDescriptor? iconeLocal,
  Map<String, BitmapDescriptor?>? iconesRotulo,
  double zoomAtual = 4.0,
  FaixaZoomMapa? faixaZoom,
}) {
  final marcadores = <Marker>{};
  final faixa = faixaZoom ?? obterFaixaZoom(zoomAtual);

  final BitmapDescriptor iconePino = switch (faixa) {
    FaixaZoomMapa.macro =>
      iconeMacro ?? iconeLocal ?? BitmapDescriptor.defaultMarker,
    FaixaZoomMapa.regional =>
      iconeRegional ?? iconeLocal ?? BitmapDescriptor.defaultMarker,
    FaixaZoomMapa.local =>
      iconeLocal ?? iconeRegional ?? BitmapDescriptor.defaultMarker,
  };

  for (final pico in picos) {
    final lat = pico.latitude;
    final lng = pico.longitude;
    if (lat == null || lng == null) continue;

    marcadores.add(
      Marker(
        markerId: MarkerId(pico.id),
        position: LatLng(lat, lng),
        icon: iconePino,
        anchor: const Offset(0.5, 0.94),
        zIndexInt: 2,
        onTap: () {
          exibirModalPicoMapa(
            context: context,
            pico: pico,
            picosEmDownload: picosEmDownload,
            aoBaixar: () => aoBaixar(pico),
            aoAbrir: aoAbrir != null ? () => aoAbrir(pico) : null,
          );
        },
      ),
    );

    final iconeRotulo = iconesRotulo?[pico.id];
    if (faixa == FaixaZoomMapa.local && iconeRotulo != null) {
      marcadores.add(
        Marker(
          markerId: MarkerId('${pico.id}_rotulo'),
          position: LatLng(lat, lng),
          icon: iconeRotulo,
          anchor: const Offset(0.5, 2.8),
          zIndexInt: 1,
          consumeTapEvents: false,
        ),
      );
    }
  }

  return marcadores;
}
