// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter/painting.dart';
import '../../services/midia/provedor_imagem_aresta.dart';

/// Fachada de apresentação pura (sem `material.dart` nem `BuildContext`) para resolução
/// e pré-carregamento de imagens em cache de 4 camadas na camada de ViewModel.
///
/// Evita que widgets e componentes visuais (Dumb UI) importem diretamente a camada `services/midia/`,
/// mantendo a resolução de mídias centralizada em [ProvedorImagemAresta].
abstract final class ResolvedorMidiaViewModel {
  /// Resolve o [ImageProvider] correspondente a [caminho] dentro do croqui [picoId],
  /// aplicando redimensionamento opcional ([larguraAlvo] / [alturaAlvo]) e validação SHA-256.
  static Future<ImageProvider?> resolver({
    required String picoId,
    required String caminho,
    String? checksumSha256,
    int? larguraAlvo,
    int? alturaAlvo,
  }) {
    return ProvedorImagemAresta.resolver(
      picoId: picoId,
      caminho: caminho,
      checksumSha256: checksumSha256,
      larguraAlvo: larguraAlvo,
      alturaAlvo: alturaAlvo,
    );
  }

  /// Pré-carrega em segundo plano no armazenamento temporário em disco a mídia [caminho]
  /// pertencente ao croqui [picoId], retornando o [File] materializado quando disponível.
  static Future<File?> preCarregarNoDisco({
    required String picoId,
    required String caminho,
    String? checksumSha256,
  }) {
    return ProvedorImagemAresta.preCarregarNoDisco(
      picoId: picoId,
      caminho: caminho,
      checksumSha256: checksumSha256,
    );
  }
}
