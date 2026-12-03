// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/view/view_models/sobre_time_view_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'carrega contribuidores e créditos de croqui do asset real, abre e fecha a linha do tempo notificando a UI',
    () async {
      final vm = SobreTimeViewModel();
      addTearDown(vm.dispose);
      var notificacoes = 0;
      vm.addListener(() => notificacoes++);

      expect(vm.carregando, isTrue);
      expect(vm.membros, isEmpty);
      expect(vm.creditosCroquis, isEmpty);
      expect(vm.membroSelecionado, isNull);
      expect(vm.fecharLinhaTempo(), isFalse);

      await vm.carregar();
      expect(vm.carregando, isFalse);
      expect(vm.membros, hasLength(4));
      expect(vm.creditosCroquis, isNotEmpty);

      vm.selecionarMembro('lorena');
      expect(vm.membroSelecionado!.nome, 'Lorena Carla');

      expect(vm.fecharLinhaTempo(), isTrue);
      expect(vm.membroSelecionado, isNull);
      expect(notificacoes, 3);
    },
  );

  test('não notifica após descartado quando o carregamento termina depois', () async {
    final vm = SobreTimeViewModel();
    final carregamento = vm.carregar();
    vm.dispose();
    await carregamento;
    expect(vm.carregando, isTrue);
  });
}
