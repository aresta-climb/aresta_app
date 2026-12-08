// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/preferencias/controlador_exploracao_clima_beta.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    ControladorExploracaoClimaBeta.instancia.restaurarPadraoEmMemoria();
  });

  test(
    'ControladorExploracaoClimaBeta inicia desligado (false), persiste escolha em SharedPreferences e restaura para proximas aberturas do app',
    () async {
      SharedPreferences.setMockInitialValues({});
      final ctrl = ControladorExploracaoClimaBeta.criarIsolado();

      expect(ctrl.ativo, isFalse);
      await ctrl.carregarDoDisco();
      expect(ctrl.ativo, isFalse);

      var notificacoes = 0;
      ctrl.notificadorAtivo.addListener(() => notificacoes++);

      await ctrl.definirAtivo(true);
      expect(ctrl.ativo, isTrue);
      expect(notificacoes, equals(1));

      // Idempotencia: mesmo valor nao dispara notificacao redundante
      await ctrl.definirAtivo(true);
      expect(notificacoes, equals(1));

      // Simula nova inicializacao (Cold Start) lendo do disco local
      final ctrlNovoBoot = ControladorExploracaoClimaBeta.criarIsolado();
      expect(ctrlNovoBoot.ativo, isFalse);
      await ctrlNovoBoot.carregarDoDisco();
      expect(ctrlNovoBoot.ativo, isTrue);

      // Desativa e confirma persistencia de false
      await ctrlNovoBoot.definirAtivo(false);
      final ctrlTerceiroBoot = ControladorExploracaoClimaBeta.criarIsolado();
      await ctrlTerceiroBoot.carregarDoDisco();
      expect(ctrlTerceiroBoot.ativo, isFalse);

      // Exercita instancia global e restaurarPadraoEmMemoria
      await ControladorExploracaoClimaBeta.instancia.definirAtivo(true);
      expect(ControladorExploracaoClimaBeta.instancia.ativo, isTrue);
      ControladorExploracaoClimaBeta.instancia.restaurarPadraoEmMemoria();
      expect(ControladorExploracaoClimaBeta.instancia.ativo, isFalse);
      // Segunda chamada quando ja false
      ControladorExploracaoClimaBeta.instancia.restaurarPadraoEmMemoria();
      expect(ControladorExploracaoClimaBeta.instancia.ativo, isFalse);
    },
  );
}
