// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/view/view_models/controlador_sessao_modais_view_model.dart';

void main() {
  test(
    'ControladorSessaoModaisViewModel gerencia travas de prévia, sessão encerrada e virada de dia do Guardião de Saída',
    () {
      final ctrl = ControladorSessaoModaisViewModel();
      final nav = Object();

      expect(ctrl.tentarIniciarConfirmacaoPrevia(nav), isTrue);
      expect(ctrl.tentarIniciarConfirmacaoPrevia(nav), isFalse);
      ctrl.resetarConfirmacaoPreviaParaTestes();
      expect(ctrl.tentarIniciarConfirmacaoPrevia(nav), isTrue);
      ctrl.encerrarConfirmacaoPrevia(nav);
      expect(ctrl.tentarIniciarConfirmacaoPrevia(nav), isTrue);
      ctrl.encerrarConfirmacaoPrevia(nav);

      expect(ctrl.tentarIniciarModalSessaoExperimentalEncerrada(), isTrue);
      expect(ctrl.tentarIniciarModalSessaoExperimentalEncerrada(), isFalse);
      ctrl.encerrarModalSessaoExperimentalEncerrada();
      expect(ctrl.tentarIniciarModalSessaoExperimentalEncerrada(), isTrue);
      ctrl.resetarModalSessaoExperimentalEncerradaParaTestes();
      expect(ctrl.tentarIniciarModalSessaoExperimentalEncerrada(), isTrue);

      var agora = DateTime(2026, 12, 25, 22, 0);
      ctrl.resetarGuardiaoSaidaParaTestes(relogio: () => agora);
      expect(ctrl.exibiuGuardiaoSaidaNoDiaAtual, isFalse);
      expect(ctrl.tentarRegistrarExibicaoGuardiaoSaida(), isTrue);
      expect(ctrl.exibiuGuardiaoSaidaNoDiaAtual, isTrue);
      expect(ctrl.tentarRegistrarExibicaoGuardiaoSaida(), isFalse);
      expect(
        ctrl.tentarRegistrarExibicaoGuardiaoSaida(forcarExibicao: true),
        isTrue,
      );

      agora = DateTime(2026, 12, 26, 0, 5);
      expect(ctrl.exibiuGuardiaoSaidaNoDiaAtual, isFalse);
      expect(ctrl.tentarRegistrarExibicaoGuardiaoSaida(), isTrue);
    },
  );
}
