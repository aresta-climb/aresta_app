// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/foundation.dart';
import '../../idioma/tradutor_app.dart';
import '../../services/firebase/app_logger.dart';
import '../../utils/validador_confirmacao_exclusao_conta.dart';

/// Modelo de apresentação (MVVM) da tela dedicada de exclusão definitiva de conta.
///
/// Controla a trava dupla obrigatória (checkbox de ciência da irreversibilidade e
/// digitação tolerante do nome público ou palavra-chave de fallback), o estado
/// bloqueante de execução remota e a exibição inline de erros sem perda de contexto.
class ExcluirContaViewModel extends ChangeNotifier {
  /// Alvo de confirmação exibido e validado para o escalador atual.
  final AlvoConfirmacaoExclusao alvo;

  /// Ação assíncrona de exclusão remota; retorna `null` em sucesso ou a mensagem amigável de erro.
  final Future<String?> Function() _aoExecutarExclusao;

  bool _cienciaConfirmada = false;
  String _textoDigitado = '';
  bool _excluindo = false;
  String? _mensagemErro;
  bool _descartado = false;

  /// Cria uma instância de [ExcluirContaViewModel] resolvendo o [alvo] de confirmação.
  ExcluirContaViewModel({
    required String nomePublico,
    required String palavraChaveFallback,
    required Future<String?> Function() aoExecutarExclusao,
  }) : alvo = resolverAlvoConfirmacaoExclusao(
         nomePublico: nomePublico,
         palavraChaveFallback: palavraChaveFallback,
       ),
       _aoExecutarExclusao = aoExecutarExclusao;

  /// Indica se o escalador marcou a caixa de ciência da irreversibilidade.
  bool get cienciaConfirmada => _cienciaConfirmada;

  /// Texto atualmente digitado no campo de confirmação.
  String get textoDigitado => _textoDigitado;

  /// Indica se [textoDigitado] corresponde ao [alvo] conforme as regras tolerantes.
  bool get textoCorresponde => confirmacaoExclusaoCorresponde(
    textoDigitado: _textoDigitado,
    alvo: alvo,
  );

  /// Indica se a exclusão definitiva está em andamento (bloqueando saída e edições).
  bool get excluindo => _excluindo;

  /// Mensagem descritiva amigável da última falha de exclusão, quando houver.
  String? get mensagemErro => _mensagemErro;

  /// Indica se o botão destrutivo final pode ser acionado.
  bool get podeConfirmarExclusao =>
      !_excluindo && _cienciaConfirmada && textoCorresponde;

  /// Atualiza o estado do checkbox de ciência enquanto não houver exclusão em andamento.
  void definirCienciaConfirmada(bool valor) {
    if (_excluindo || _cienciaConfirmada == valor) return;
    _cienciaConfirmada = valor;
    _mensagemErro = null;
    _notificarSeguro();
  }

  /// Atualiza o texto digitado no campo de confirmação enquanto não houver exclusão em andamento.
  void definirTextoDigitado(String valor) {
    if (_excluindo || _textoDigitado == valor) return;
    _textoDigitado = valor;
    _mensagemErro = null;
    _notificarSeguro();
  }

  /// Executa a exclusão definitiva da conta quando ambas as travas estiverem satisfeitas.
  ///
  /// Retorna `true` somente quando a remoção remota e local concluir sem erros.
  Future<bool> confirmarExclusao() async {
    if (!podeConfirmarExclusao) return false;

    _excluindo = true;
    _mensagemErro = null;
    _notificarSeguro();

    try {
      final erro = await _aoExecutarExclusao();
      if (erro == null || erro.isEmpty) {
        return true;
      }
      _excluindo = false;
      _mensagemErro = erro;
      _notificarSeguro();
      return false;
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        'Falha inesperada ao executar exclusão na tela de confirmação reforçada',
        error: e,
        stackTrace: stackTrace,
      );
      _excluindo = false;
      _mensagemErro = tr(ChaveTexto.perfilErroExcluirConta);
      _notificarSeguro();
      return false;
    }
  }

  void _notificarSeguro() {
    if (!_descartado) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _descartado = true;
    super.dispose();
  }
}
