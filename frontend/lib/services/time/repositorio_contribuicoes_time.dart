// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'package:flutter/services.dart';

import '../../data/modelos/modelos_contribuicoes_time.dart';

/// Lê o histórico de contribuições do time embarcado no app.
///
/// O asset é gerado por `tool/gerar_contribuicoes_time.dart` a partir do `git` real e do
/// registro curado da equipe. Falhas de leitura ou formato são defeitos de build e
/// propagam explicitamente (Princípio VIII do `AGENTS.md`).
class RepositorioContribuicoesTime {
  static const String caminhoAsset = 'assets/dados/contribuicoes_time.json';

  final AssetBundle _bundle;

  RepositorioContribuicoesTime({AssetBundle? bundle})
      : _bundle = bundle ?? rootBundle;

  /// Carrega e valida o conjunto de contribuidores.
  ///
  /// Sem cache do `AssetBundle`: o arquivo é pequeno (~17 KB), lido só ao abrir a página,
  /// e assim cada abertura reflete exatamente o asset embarcado.
  Future<ConjuntoContribuicoesTime> carregar() async {
    final texto = await _bundle.loadString(caminhoAsset, cache: false);
    return ConjuntoContribuicoesTime.deMapa(
      jsonDecode(texto) as Map<String, dynamic>,
    );
  }
}
