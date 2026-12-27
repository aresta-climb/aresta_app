// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:shared_preferences_platform_interface/types.dart';

/// Biblioteca `test-only` de Fake determinístico em memória para
/// [SharedPreferencesStorePlatform], delegando armazenamento em memória ao
/// [InMemorySharedPreferencesStore] com ganchos determinísticos de falha de I/O.
class SharedPreferencesPlatformFake extends SharedPreferencesStorePlatform {
  final InMemorySharedPreferencesStore _store;

  /// Erro opcional lançado nas leituras (`getAll`, `getAllWithPrefix`, `getAllWithParameters`).
  Object? erroAoLer;

  /// Erro opcional lançado nas gravações (`setValue`).
  Object? erroAoGravar;

  /// Erro opcional lançado nas remoções (`remove`, `clear`, `clearWithParameters`).
  Object? erroAoRemover;

  /// Contadores determinísticos de operações na fronteira de persistência.
  int totalGravacoes = 0;
  int totalLeituras = 0;

  SharedPreferencesPlatformFake([Map<String, Object> dadosIniciais = const {}])
    : _store = InMemorySharedPreferencesStore.withData(
        dadosIniciais.map(
          (k, v) => MapEntry(k.startsWith('flutter.') ? k : 'flutter.$k', v),
        ),
      );

  @override
  Future<bool> clear() {
    if (erroAoRemover != null) return Future<bool>.error(erroAoRemover!);
    return _store.clear();
  }

  @override
  Future<bool> clearWithParameters(ClearParameters parameters) {
    if (erroAoRemover != null) return Future<bool>.error(erroAoRemover!);
    return _store.clearWithParameters(parameters);
  }

  @override
  Future<Map<String, Object>> getAll() {
    totalLeituras++;
    if (erroAoLer != null) {
      return Future<Map<String, Object>>.error(erroAoLer!);
    }
    return _store.getAll();
  }

  @override
  Future<Map<String, Object>> getAllWithParameters(
    GetAllParameters parameters,
  ) {
    totalLeituras++;
    if (erroAoLer != null) {
      return Future<Map<String, Object>>.error(erroAoLer!);
    }
    return _store.getAllWithParameters(parameters);
  }

  @override
  Future<bool> remove(String key) {
    if (erroAoRemover != null) return Future<bool>.error(erroAoRemover!);
    return _store.remove(key);
  }

  @override
  Future<bool> setValue(String valueType, String key, Object value) {
    totalGravacoes++;
    if (erroAoGravar != null) return Future<bool>.error(erroAoGravar!);
    return _store.setValue(valueType, key, value);
  }
}
