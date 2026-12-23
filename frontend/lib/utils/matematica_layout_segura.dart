// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

/// Limita [valor] ao intervalo `[minimo, maximo]` de forma determinística e segura para layout,
/// impedindo `ArgumentError` quando [maximo] < [minimo] e evitando propagação de `NaN` ou `±Infinity`.
///
/// Regras de borda:
/// - Se [minimo] não for finito, retorna [padraoNaoFinito] (`0.0` por padrão).
/// - Se [valor] for `NaN`, retorna [padraoNaoFinito] quando especificado ou [minimo].
/// - Se [valor] for `-Infinity` ou `< minimo`, retorna [minimo].
/// - Se [maximo] não for finito: retorna [minimo] quando `maximo == -Infinity`,
///   ou mantém `valor >= minimo` limitado inferiormente quando `maximo` é `NaN`/`+Infinity`.
/// - Se `maximo < minimo`, retorna [minimo] sem lançar `ArgumentError`.
double clampSeguro(
  double valor,
  double minimo,
  double maximo, {
  double? padraoNaoFinito,
}) {
  if (!minimo.isFinite) {
    return padraoNaoFinito ?? 0.0;
  }
  if (valor.isNaN) {
    return padraoNaoFinito ?? minimo;
  }
  if (valor == double.negativeInfinity) {
    return minimo;
  }
  if (maximo == double.negativeInfinity) {
    return minimo;
  }
  if (!maximo.isFinite) {
    if (!valor.isFinite) {
      return padraoNaoFinito ?? minimo;
    }
    return valor < minimo ? minimo : valor;
  }
  if (maximo < minimo) {
    return minimo;
  }
  if (valor == double.infinity) {
    return maximo;
  }
  return valor.clamp(minimo, maximo);
}

/// Limita um inteiro [valor] ao intervalo `[minimo, maximo]` sem lançar `ArgumentError`
/// quando [maximo] < [minimo] (ex.: coleções vazias onde `ultimoIndice == -1`).
int clampInteiroSeguro(int valor, int minimo, int maximo) {
  if (maximo < minimo) {
    return minimo;
  }
  return valor.clamp(minimo, maximo);
}

/// Extensão ergonômica sobre [double] para substituição direta de `.clamp(...)` em cálculos de UI.
extension ClampDoubleSeguro on double {
  /// Limita este número ao intervalo `[minimo, maximo]` sem falhar em limites invertidos ou `NaN`.
  double clampSeguro(
    double minimo,
    double maximo, {
    double? padraoNaoFinito,
  }) =>
      _delegarClampDouble(
        this,
        minimo,
        maximo,
        padraoNaoFinito: padraoNaoFinito,
      );
}

double _delegarClampDouble(
  double valor,
  double minimo,
  double maximo, {
  double? padraoNaoFinito,
}) =>
    clampSeguro(
      valor,
      minimo,
      maximo,
      padraoNaoFinito: padraoNaoFinito,
    );

/// Extensão ergonômica sobre [int] para substituição direta de `.clamp(...)` em índices de listas.
extension ClampIntSeguro on int {
  /// Limita este inteiro ao intervalo `[minimo, maximo]`, retornando [minimo] quando `maximo < minimo`.
  int clampInteiroSeguro(int minimo, int maximo) =>
      _delegarClampInteiro(this, minimo, maximo);
}

int _delegarClampInteiro(int valor, int minimo, int maximo) =>
    clampInteiroSeguro(valor, minimo, maximo);

/// Dispara [futuro] sem bloquear o chamador e encaminha qualquer falha assíncrona
/// não tratada para [aoCapturarErro], impedindo exceções órfãs na zona raiz.
void dispararSemAguardar(
  Future<Object?> futuro, {
  required void Function(Object erro, StackTrace stackTrace) aoCapturarErro,
}) {
  futuro.then<void>(
    (_) {},
    onError: (Object erro, StackTrace stackTrace) {
      aoCapturarErro(erro, stackTrace);
    },
  );
}
