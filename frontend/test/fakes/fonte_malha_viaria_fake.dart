// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:frontend/data/modelos/modelos_rede_viaria_aresta.dart';
import 'package:frontend/services/clima/servico_malha_viaria_offline.dart';

/// Biblioteca `test-only` de Fake determinístico em memória para [FonteRemotaMalhaViaria].
///
/// Substitui requisições remotas da malha viária (`OpenStreetMap`) em testes de
/// sincronização e cena do globo sem reimplementar stubs ad-hoc inline.
class FonteMalhaViariaFake implements FonteRemotaMalhaViaria {
  /// Versão hash remota retornada em [consultarVersaoRemota].
  String? versaoRemota;

  /// Snapshot de rodovias retornado em [buscarSnapshotRemoto].
  SnapshotMalhaViariaOffline snapshotRemoto;

  /// Exceção determinística opcional lançada por [consultarVersaoRemota].
  Object? erroAoConsultarVersao;

  /// Exceção determinística opcional lançada por [buscarSnapshotRemoto].
  Object? erroAoBuscarSnapshot;

  /// Quantidade de consultas realizadas a [consultarVersaoRemota].
  int chamadasConsultarVersao = 0;

  /// Quantidade de downloads realizados via [buscarSnapshotRemoto].
  int chamadasBuscarSnapshot = 0;

  /// Cria um [FonteMalhaViariaFake] configurável.
  FonteMalhaViariaFake({
    this.versaoRemota = 'v-fake-1',
    SnapshotMalhaViariaOffline? snapshotInicial,
    this.erroAoConsultarVersao,
    this.erroAoBuscarSnapshot,
  }) : snapshotRemoto =
           snapshotInicial ??
           SnapshotMalhaViariaOffline(
             versaoHash: versaoRemota ?? 'v-fake-1',
             geradoEm: DateTime.utc(2026, 11, 25),
             rodovias: const [],
           );

  @override
  Future<String?> consultarVersaoRemota() async {
    chamadasConsultarVersao++;
    final erro = erroAoConsultarVersao;
    if (erro != null) {
      throw erro;
    }
    return versaoRemota;
  }

  @override
  Future<SnapshotMalhaViariaOffline> buscarSnapshotRemoto() async {
    chamadasBuscarSnapshot++;
    final erro = erroAoBuscarSnapshot;
    if (erro != null) {
      throw erro;
    }
    return snapshotRemoto;
  }
}
