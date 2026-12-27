// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

/// Modelo de apresentação puro (MVVM, sem `material.dart`, `widgets.dart` nem `BuildContext`)
/// que coordena as travas de reentrância e a janela diária local dos modais globais do aplicativo.
///
/// Mantém o estado mutável de sessão fora da camada Dumb UI (`lib/widgets/`), respeitando
/// a sobrevivência da `FlutterEngine` em segundo plano (`moveTaskToBack`) por ancorar o
/// Guardião de Saída na data calendário local com relógio injetável.
class ControladorSessaoModaisViewModel {
  /// Instância compartilhada da sessão em memória.
  static final ControladorSessaoModaisViewModel instancia =
      ControladorSessaoModaisViewModel();

  final Expando<bool> _exibindoPreviaPorNavegador = Expando<bool>(
    'ModalConfirmacaoPreviaPorNavigator',
  );
  bool _forcarResetPreviaTestes = false;
  bool _exibindoSessaoExperimentalEncerrada = false;
  DateTime? _ultimaExibicaoGuardiaoSaidaLocal;
  DateTime Function() _relogio = DateTime.now;

  /// Tenta adquirir a trava exclusiva de exibição da prévia experimental para [navegador].
  bool tentarIniciarConfirmacaoPrevia(Object navegador) {
    if (_forcarResetPreviaTestes) {
      _exibindoPreviaPorNavegador[navegador] = false;
      _forcarResetPreviaTestes = false;
    }
    if (_exibindoPreviaPorNavegador[navegador] == true) {
      return false;
    }
    _exibindoPreviaPorNavegador[navegador] = true;
    return true;
  }

  /// Libera a trava de confirmação de prévia experimental para [navegador].
  void encerrarConfirmacaoPrevia(Object navegador) {
    _exibindoPreviaPorNavegador[navegador] = false;
  }

  /// Marca o reinício da trava de prévia experimental para isolamento entre testes.
  void resetarConfirmacaoPreviaParaTestes() {
    _forcarResetPreviaTestes = true;
  }

  /// Indica se o Guardião de Saída já foi exibido no dia local atual dentro desta sessão.
  bool get exibiuGuardiaoSaidaNoDiaAtual {
    final ultima = _ultimaExibicaoGuardiaoSaidaLocal;
    if (ultima == null) return false;
    final agora = _relogio();
    return ultima.year == agora.year &&
        ultima.month == agora.month &&
        ultima.day == agora.day;
  }

  /// Verifica se o Guardião de Saída deve ser aberto agora e registra o carimbo do dia local.
  bool tentarRegistrarExibicaoGuardiaoSaida({bool forcarExibicao = false}) {
    if (exibiuGuardiaoSaidaNoDiaAtual && !forcarExibicao) {
      return false;
    }
    _ultimaExibicaoGuardiaoSaidaLocal = _relogio();
    return true;
  }

  /// Reseta o estado do Guardião de Saída e opcionalmente injeta um [relogio] determinístico.
  void resetarGuardiaoSaidaParaTestes({DateTime Function()? relogio}) {
    _ultimaExibicaoGuardiaoSaidaLocal = null;
    _relogio = relogio ?? DateTime.now;
  }

  /// Tenta adquirir a trava única do modal de sessão experimental encerrada.
  bool tentarIniciarModalSessaoExperimentalEncerrada() {
    if (_exibindoSessaoExperimentalEncerrada) return false;
    _exibindoSessaoExperimentalEncerrada = true;
    return true;
  }

  /// Libera a trava do modal de sessão experimental encerrada.
  void encerrarModalSessaoExperimentalEncerrada() {
    _exibindoSessaoExperimentalEncerrada = false;
  }

  /// Reinicia a trava do modal de sessão experimental encerrada em testes.
  void resetarModalSessaoExperimentalEncerradaParaTestes() {
    _exibindoSessaoExperimentalEncerrada = false;
  }
}
