// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:frontend/data/modelos/modelos_clima_pico.dart';
import 'package:frontend/services/clima/armazenamento_clima_local.dart';
import 'package:frontend/services/clima/cliente_clima_altimetria.dart';

/// Biblioteca `test-only` de Fake determinístico em memória para a fronteira remota
/// de clima dinâmico em borda (PEA-0017), histórico observado (PEA-0015) e altimetria externa.
class ClienteClimaAltimetriaFake implements FonteRemotaClimaAltimetria {
  SnapshotClimaAltimetria snapshotAtual;
  List<RegistroHistoricoChuvaPico> historicoChuvaAtual;
  String? etagAtual;
  bool omitirEtagEm304;
  bool forcarNaoModificado;
  Object? erroSimulado;
  Object? erroHistoricoSimulado;
  int totalChamadas = 0;
  int totalChamadasComAltimetria = 0;
  int totalChamadasHistorico = 0;
  int totalRespostasNaoModificadas = 0;
  String? ultimoEtagRecebido;
  void Function(int totalChamadas)? aoBuscarSnapshot;

  ClienteClimaAltimetriaFake({
    SnapshotClimaAltimetria? snapshotInicial,
    List<RegistroHistoricoChuvaPico> historicoInicial = const [],
    this.etagAtual,
    this.omitirEtagEm304 = false,
    this.forcarNaoModificado = false,
    this.erroSimulado,
    this.erroHistoricoSimulado,
    this.aoBuscarSnapshot,
  })  : snapshotAtual = snapshotInicial ??
            SnapshotClimaAltimetria(
              geradoEm: DateTime.utc(2026, 11, 25),
              bolhasChuva: const [],
              altimetriaPorPico: const {},
            ),
        historicoChuvaAtual =
            List<RegistroHistoricoChuvaPico>.of(historicoInicial);

  @override
  Future<ResultadoSnapshotRemoto> buscarSnapshotRemoto({
    bool incluirAltimetria = false,
    String? etagAnterior,
  }) async {
    totalChamadas++;
    if (incluirAltimetria) {
      totalChamadasComAltimetria++;
    }
    ultimoEtagRecebido = etagAnterior;
    aoBuscarSnapshot?.call(totalChamadas);

    final erro = erroSimulado;
    if (erro != null) {
      throw erro;
    }

    final etagEfetivo = etagAtual ?? snapshotAtual.etagIndiceDinamico;
    if (forcarNaoModificado ||
        (etagAnterior != null &&
            etagEfetivo != null &&
            etagAnterior.trim() == etagEfetivo.trim())) {
      totalRespostasNaoModificadas++;
      return ResultadoSnapshotRemoto.naoModificado(
        etag: omitirEtagEm304 ? null : etagEfetivo,
        altimetriaAtualizada:
            incluirAltimetria ? snapshotAtual.altimetriaPorPico : const {},
      );
    }

    final snap = SnapshotClimaAltimetria(
      geradoEm: snapshotAtual.geradoEm,
      bolhasChuva: snapshotAtual.bolhasChuva,
      bolhasIncendio: snapshotAtual.bolhasIncendio,
      chuva24hPorPico: snapshotAtual.chuva24hPorPico,
      picosSobRadar: snapshotAtual.picosSobRadar,
      altimetriaPorPico:
          incluirAltimetria ? snapshotAtual.altimetriaPorPico : const {},
      saudeFontes: snapshotAtual.saudeFontes,
      etagIndiceDinamico: etagEfetivo,
    );
    return ResultadoSnapshotRemoto.atualizado(
      snapshot: snap,
      etag: etagEfetivo,
    );
  }

  @override
  Future<Map<String, CotaAltimetricaPico>> buscarAltimetriaRemota() async {
    totalChamadasComAltimetria++;
    final erro = erroSimulado;
    if (erro != null) {
      throw erro;
    }
    return Map<String, CotaAltimetricaPico>.unmodifiable(
      snapshotAtual.altimetriaPorPico,
    );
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
  int totalSalvamentosSnapshot = 0;
  int totalSalvamentosHistorico = 0;
  int totalLeiturasSnapshot = 0;
  Object? erroAoLer;
  Object? erroAoSalvar;

  /// Cria uma instância em memória de [ArmazenamentoClimaMemoriaFake].
  ArmazenamentoClimaMemoriaFake({
    SnapshotClimaAltimetria? snapshotInicial,
    HistoricoChuvaSincronizado? historicoInicial,
    this.erroAoLer,
    this.erroAoSalvar,
  })  : _atual = snapshotInicial,
        _seguranca = snapshotInicial,
        _historico = historicoInicial,
        super(provedorDiretorioBase: () async => '');

  @override
  Future<void> salvarSnapshot(SnapshotClimaAltimetria snapshot) async {
    if (erroAoSalvar != null) {
      throw erroAoSalvar!;
    }
    totalSalvamentosSnapshot++;
    _seguranca = _atual ?? snapshot;
    _atual = snapshot;
  }

  @override
  Future<SnapshotClimaAltimetria?> lerSnapshot() async {
    totalLeiturasSnapshot++;
    if (erroAoLer != null) {
      throw erroAoLer!;
    }
    return _atual ?? _seguranca;
  }

  @override
  Future<SnapshotClimaAltimetria?> lerCopiaSeguranca() async {
    if (erroAoLer != null) {
      throw erroAoLer!;
    }
    return _seguranca;
  }

  @override
  Future<void> salvarHistoricoChuva(HistoricoChuvaSincronizado historico) async {
    if (erroAoSalvar != null) {
      throw erroAoSalvar!;
    }
    totalSalvamentosHistorico++;
    _historico = historico;
  }

  @override
  Future<HistoricoChuvaSincronizado?> lerHistoricoChuva() async {
    if (erroAoLer != null) {
      throw erroAoLer!;
    }
    return _historico;
  }
}
