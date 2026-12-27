// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/foundation.dart';
import 'package:frontend/aresta_api/proto/generated/dinamico.pb.dart';
import 'package:frontend/services/http/sync_dinamico_service.dart';

/// Fake determinístico em memória de [LeitorComunidadeDinamica] para testes
/// de widget, integração leve e `FakeAsync` (sem `Isolate.run` nem I/O em disco).
class LeitorComunidadeDinamicaFake extends ChangeNotifier
    implements LeitorComunidadeDinamica {
  IndiceDinamico? _indiceAtual;
  final Map<String, ComunidadePico> _pacotesPorPico = {};
  final List<String> consultas = [];
  Object? erroSimulado;

  LeitorComunidadeDinamicaFake({
    IndiceDinamico? indiceInicial,
    Map<String, ComunidadePico>? pacotesIniciais,
  }) : _indiceAtual = indiceInicial {
    if (pacotesIniciais != null) {
      _pacotesPorPico.addAll(pacotesIniciais);
    }
  }

  @override
  IndiceDinamico? get indiceAtual => _indiceAtual;

  /// Consulta síncrona do pacote atualmente registrado em memória sem contabilizar em [consultas].
  ComunidadePico? comunidadeDoPicoEmMemoria(String picoId) =>
      _pacotesPorPico[picoId];

  /// Define o índice dinâmico simulado e notifica ouvintes quando [notificar] for `true`.
  void definirIndice(IndiceDinamico? indice, {bool notificar = true}) {
    _indiceAtual = indice;
    if (notificar) {
      notifyListeners();
    }
  }

  /// Registra ou remove o pacote comunitário de [picoId] em memória e notifica ouvintes.
  void definirComunidadePico(
    String picoId,
    ComunidadePico? comunidade, {
    bool notificar = true,
  }) {
    if (comunidade == null) {
      _pacotesPorPico.remove(picoId);
    } else {
      _pacotesPorPico[picoId] = comunidade;
    }
    if (notificar) {
      notifyListeners();
    }
  }

  @override
  Future<ComunidadePico?> obterComunidadePico(String picoId) async {
    consultas.add(picoId);
    if (erroSimulado != null) {
      throw erroSimulado!;
    }
    return _pacotesPorPico[picoId];
  }
}
