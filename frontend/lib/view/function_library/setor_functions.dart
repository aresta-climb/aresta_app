// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import '../../aresta_api/proto/generated/croqui.pb.dart';
import '../../utils/extrator_rotulos_referencia.dart';

/// Rótulos resolvidos para uma via de escalada em relação ao mapa do setor.
class RotulosVia {
  /// Indicador ordinal do mapa dentro do setor (ex.: `'M1'`, `'M2'` quando há múltiplos mapas).
  final String mapIndicator;

  /// Rótulo textual resolvido a partir dos pontos ou traçados referenciados no mapa.
  final String resolvedLabel;

  const RotulosVia({
    required this.mapIndicator,
    required this.resolvedLabel,
  });
}

/// Localiza a primeira referência associada ao UID da escalada no mapa.
Mapa_Referencia? _buscarReferenciaNoMapa(Mapa mapa, Escalada escalada) {
  for (final ref in mapa.referencias) {
    if (ref.alvoUid == escalada.uid) {
      return ref;
    }
  }
  return null;
}

/// Resolve o indicador do mapa e os rótulos concatenados para uma dada [Escalada] dentro do [setor].
RotulosVia resolveRouteLabels(Escalada escalada, Setor setor) {
  if (setor.mapas.isEmpty) {
    return const RotulosVia(mapIndicator: '', resolvedLabel: '');
  }

  for (int i = 0; i < setor.mapas.length; i++) {
    final mapa = setor.mapas[i];
    final referencia = _buscarReferenciaNoMapa(mapa, escalada);

    if (referencia != null && referencia.pontosUids.isNotEmpty) {
      final mapIndicator = setor.mapas.length > 1 ? 'M${i + 1}' : '';
      return RotulosVia(
        mapIndicator: mapIndicator,
        resolvedLabel: extrairRotuloReferencia(mapa, referencia),
      );
    }
  }

  return const RotulosVia(mapIndicator: '', resolvedLabel: '');
}
