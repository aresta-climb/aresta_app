// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Gerenciador reativo offline-first da preferência experimental que habilita
/// simultaneamente o novo `Explorar` (Globo 3D/2D + Clima e Fogo) e o indicador de
/// umidade na tela do pico (`PicoDetailsPage`).
///
/// Inicia sempre desligado (`false`) em instalações limpas e persiste localmente a
/// escolha do usuário em [SharedPreferences] para as próximas aberturas do aplicativo.
class ControladorExploracaoClimaBeta {
  /// Chave persistida localmente em [SharedPreferences].
  static const String chavePreferencia = 'exploracao_globo_clima_beta_ativo';

  static final ControladorExploracaoClimaBeta instancia =
      ControladorExploracaoClimaBeta._interno();

  ControladorExploracaoClimaBeta._interno()
      : notificadorAtivo = ValueNotifier<bool>(false);

  /// Construtor isolado para testes determinísticos de persistência e reatividade.
  @visibleForTesting
  ControladorExploracaoClimaBeta.criarIsolado({bool ativoInicial = false})
      : notificadorAtivo = ValueNotifier<bool>(ativoInicial);

  /// Notificador observado pelos ViewModels (`SettingsViewModel`, `ExplorarViewModel`, `PicoViewModel`).
  final ValueNotifier<bool> notificadorAtivo;

  /// Verdadeiro quando o usuário ativou o Globo 3D + Clima e Indicador de Umidade nas Configurações.
  bool get ativo => notificadorAtivo.value;

  /// Carrega do armazenamento local a opção escolhida anteriormente pelo usuário (`false` por padrão).
  Future<void> carregarDoDisco({SharedPreferences? prefsInjetado}) async {
    final prefs = prefsInjetado ?? await SharedPreferences.getInstance();
    final salvo = prefs.getBool(chavePreferencia) ?? false;
    if (notificadorAtivo.value != salvo) {
      notificadorAtivo.value = salvo;
    }
  }

  /// Atualiza imediatamente a preferência em memória e grava em disco para as próximas sessões.
  Future<void> definirAtivo(
    bool novoEstado, {
    SharedPreferences? prefsInjetado,
  }) async {
    if (notificadorAtivo.value != novoEstado) {
      notificadorAtivo.value = novoEstado;
    }
    final prefs = prefsInjetado ?? await SharedPreferences.getInstance();
    await prefs.setBool(chavePreferencia, novoEstado);
  }

  /// Restaura sincronamente o estado padrão (`false`) em memória durante `tearDown` de testes.
  void restaurarPadraoEmMemoria() {
    if (notificadorAtivo.value) {
      notificadorAtivo.value = false;
    }
  }
}
