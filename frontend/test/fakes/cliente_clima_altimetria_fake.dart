// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:frontend/data/modelos/modelos_clima_pico.dart';
import 'package:frontend/services/clima/armazenamento_clima_local.dart';
import 'package:frontend/services/clima/cliente_clima_altimetria_supabase.dart';

/// Biblioteca `test-only` de Fake determinístico em memória para a fronteira remota
/// de clima regional observado (PEA-0015) e altimetria externa.
class ClienteClimaAltimetriaFake implements FonteRemotaClimaAltimetria {
  SnapshotClimaAltimetria snapshotAtual;
  List<RegistroHistoricoChuvaPico> historicoChuvaAtual;
  Object? erroSimulado;
  Object? erroHistoricoSimulado;
  int totalChamadas = 0;
  int totalChamadasComAltimetria = 0;
  int totalChamadasHistorico = 0;

  ClienteClimaAltimetriaFake({
    SnapshotClimaAltimetria? snapshotInicial,
    List<RegistroHistoricoChuvaPico> historicoInicial = const [],
    this.erroSimulado,
    this.erroHistoricoSimulado,
  })  : snapshotAtual = snapshotInicial ??
            SnapshotClimaAltimetria(
              geradoEm: DateTime.utc(2026, 11, 25),
              bolhasChuva: const [],
              altimetriaPorPico: const {},
            ),
        historicoChuvaAtual = List<RegistroHistoricoChuvaPico>.of(historicoInicial);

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
        chuva24hPorPico: snapshotAtual.chuva24hPorPico,
        picosSobRadar: snapshotAtual.picosSobRadar,
        altimetriaPorPico: const {},
        saudeFontes: snapshotAtual.saudeFontes,
      );
    }
    return snapshotAtual;
  }

  @override
  Future<List<RegistroHistoricoChuvaPico>> buscarHistoricoChuva({
    required DateTime dataMinima,
  }) async {
    totalChamadasHistorico++;
    final erro = erroHistoricoSimulado ?? erroSimulado;
    if (erro != null) {
      throw erro;
    }
    final piso = DateTime.utc(dataMinima.year, dataMinima.month, dataMinima.day);
    return historicoChuvaAtual
        .where((r) => !r.data.isBefore(piso))
        .toList(growable: false);
  }
}

/// Biblioteca `test-only` de armazenamento de clima em memória compatível com `FakeAsync`
/// (`testWidgets` e campanhas do Robô Caótico), evitando bloqueio de handles de arquivo no SO.
class ArmazenamentoClimaMemoriaFake extends ArmazenamentoClimaLocal {
  SnapshotClimaAltimetria? _atual;
  SnapshotClimaAltimetria? _seguranca;
  HistoricoChuvaSincronizado? _historico;

  /// Cria uma instância em memória de [ArmazenamentoClimaMemoriaFake].
  ArmazenamentoClimaMemoriaFake({
    SnapshotClimaAltimetria? snapshotInicial,
    HistoricoChuvaSincronizado? historicoInicial,
  })  : _atual = snapshotInicial,
        _seguranca = snapshotInicial,
        _historico = historicoInicial,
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

  @override
  Future<void> salvarHistoricoChuva(HistoricoChuvaSincronizado historico) async {
    _historico = historico;
  }

  @override
  Future<HistoricoChuvaSincronizado?> lerHistoricoChuva() async => _historico;
}
