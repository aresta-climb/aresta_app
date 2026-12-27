// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/view/view_models/banner_modo_experimental_view_model.dart';

void main() {
  test('BannerModoExperimentalViewModel expõe modoExperimentalAtivo e gatilhoRecarregamento do EditorDeCroqui', () {
    final editor = EditorDeCroqui();
    final vm = BannerModoExperimentalViewModel.deFonte(editor);

    expect(vm.modoExperimentalAtivo, same(editor.isExperimentalMode));
    expect(vm.gatilhoRecarregamento, same(editor.notificadorGatilhoRecarregamento));

    editor.isExperimentalMode.value = true;
    expect(vm.modoExperimentalAtivo.value, isTrue);
  });
}
