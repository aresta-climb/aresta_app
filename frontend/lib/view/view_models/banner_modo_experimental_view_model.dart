// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/foundation.dart';
import '../../services/editor_croqui.dart';

/// Adaptador de apresentação puro (sem `material.dart` nem `BuildContext`) que expõe os
/// notificadores de estado e recarregamento quente do modo experimental para o banner superior.
class BannerModoExperimentalViewModel {
  final EditorDeCroqui _editor;

  /// Cria uma instância a partir de uma fonte de configuração [editorDeCroqui].
  BannerModoExperimentalViewModel.deFonte(Object editorDeCroqui)
      : _editor = editorDeCroqui as EditorDeCroqui;

  /// Notificador reativo indicando se o aplicativo opera atualmente em modo experimental.
  ValueListenable<bool> get modoExperimentalAtivo => _editor.isExperimentalMode;

  /// Gatilho reativo disparado a cada atualização quente (*Hot Reload*) recebida do Editor.
  Listenable get gatilhoRecarregamento =>
      _editor.notificadorGatilhoRecarregamento;
}
