// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:frontend/data/modelos/modelos_clima_pico.dart';
import 'package:frontend/services/clima/armazenamento_clima_local.dart';
import 'package:frontend/services/clima/cliente_clima_altimetria_supabase.dart';

/// Biblioteca `test-only` de Fake determinístico em memória para a fronteira remota
/// de clima regional (RainTracker) e altimetria externa.
class ClienteClimaAltimetriaFake implements FonteRemotaClimaAltimetria {
  SnapshotClimaAltimetria snapshotAtual;
  Object? erroSimulado;
  int totalChamadas = 0;
  int totalChamadasComAltimetria = 0;

  ClienteClimaAltimetriaFake({
    SnapshotClimaAltimetria? snapshotInicial,
    this.erroSimulado,
  }) : snapshotAtual = snapshotInicial ??
            SnapshotClimaAltimetria(
              geradoEm: DateTime.utc(2026, 11, 25),
              bolhasChuva: const [],
              chuvaPorPico: const {},
              altimetriaPorPico: const {},
            );

  @override
  Future<SnapshotClimaAltimetria> buscarSnapshotRemoto({
    bool incluirAltimetria = false,
  }) async {
    totalChamadas++;
    if (incluirAltimetria) {
      totalChamadasComAltimetria++;
    }
    final erro = erroSimulado;
    if (erro != null) {
      throw erro;
    }
    if (!incluirAltimetria) {
      return SnapshotClimaAltimetria(
        geradoEm: snapshotAtual.geradoEm,
        bolhasChuva: snapshotAtual.bolhasChuva,
        bolhasIncendio: snapshotAtual.bolhasIncendio,
        chuvaPorPico: snapshotAtual.chuvaPorPico,
        altimetriaPorPico: const {},
      );
    }
    return snapshotAtual;
  }
}

/// Biblioteca `test-only` de armazenamento de clima em memória compatível com `FakeAsync`
/// (`testWidgets` e campanhas do Robô Caótico), evitando bloqueio de handles de arquivo no SO.
class ArmazenamentoClimaMemoriaFake extends ArmazenamentoClimaLocal {
  SnapshotClimaAltimetria? _atual;
  SnapshotClimaAltimetria? _seguranca;

  /// Cria uma instância em memória de [ArmazenamentoClimaMemoriaFake].
  ArmazenamentoClimaMemoriaFake({SnapshotClimaAltimetria? snapshotInicial})
    : _atual = snapshotInicial,
      _seguranca = snapshotInicial,
      super(provedorDiretorioBase: () async => '');

  @override
  Future<void> salvarSnapshot(SnapshotClimaAltimetria snapshot) async {
    _seguranca = _atual ?? snapshot;
    _atual = snapshot;
  }

  @override
  Future<SnapshotClimaAltimetria?> lerSnapshot() async => _atual ?? _seguranca;

  @override
  Future<SnapshotClimaAltimetria?> lerCopiaSeguranca() async => _seguranca;
}
