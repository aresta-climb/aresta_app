// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/foundation.dart';
import '../../i18n/generated/strings.g.dart';
import '../../services/autenticacao/servico_autenticacao.dart';
import '../../services/firebase/app_logger.dart';

/// Modelo de apresentação (MVVM) da tela bloqueante exibida durante a carência de 7 dias
/// para exclusão definitiva da conta.
class ContaExclusaoAgendadaViewModel extends ChangeNotifier {
  final ServicoAutenticacao _servicoAutenticacao;
  bool _cancelando = false;
  bool _saindo = false;
  String? _mensagemErro;
  bool _descartado = false;

  /// Cria uma instância de [ContaExclusaoAgendadaViewModel].
  ContaExclusaoAgendadaViewModel({
    required ServicoAutenticacao servicoAutenticacao,
  }) : _servicoAutenticacao = servicoAutenticacao {
    _servicoAutenticacao.perfilListenable.addListener(_notificarSeguro);
    _servicoAutenticacao.contaJaExcluidaListenable.addListener(
      _notificarSeguro,
    );
  }

  /// Cria uma instância resolvendo a fonte de autenticação na camada de ViewModel
  /// sem exigir que a página Dumb UI importe `services/autenticacao/`.
  factory ContaExclusaoAgendadaViewModel.deFonte(Object? servicoAutenticacao) {
    return ContaExclusaoAgendadaViewModel(
      servicoAutenticacao:
          (servicoAutenticacao as ServicoAutenticacao?) ??
          ServicoAutenticacaoLocal.instancia,
    );
  }

  /// Timestamp UTC previsto para exclusão definitiva da conta, quando em carência.
  DateTime? get exclusaoAgendadaEm =>
      _servicoAutenticacao.obterPerfil().exclusaoAgendadaEm;

  /// Indica se a conta permanece em carência de exclusão.
  bool get estaEmCarencia =>
      _servicoAutenticacao.obterPerfil().estaEmCarenciaExclusao;

  /// Indica se o servidor já informou que a conta foi purgada definitivamente (`PT404` ou `GET []`).
  bool get contaJaExcluida =>
      _servicoAutenticacao.contaJaExcluidaListenable.value;

  /// Indica se há um cancelamento de exclusão em andamento.
  bool get cancelando => _cancelando;

  /// Indica se há encerramento local de sessão em andamento.
  bool get saindo => _saindo;

  /// Mensagem de erro inline da última tentativa de cancelamento, quando houver.
  String? get mensagemErro => _mensagemErro;

  /// Indica se o botão de cancelar exclusão pode ser acionado.
  bool get podeCancelarExclusao =>
      !_cancelando && !_saindo && !contaJaExcluida;

  /// Indica se o botão de sair da conta pode ser acionado (permanece disponível mesmo durante cancelamento lento).
  bool get podeSair => !_saindo;

  /// Aciona `POST /rest/v1/rpc/cancelar_exclusao_minha_conta` e restaura o acesso ao aplicativo.
  Future<bool> cancelarExclusao() async {
    if (!podeCancelarExclusao) return false;

    _cancelando = true;
    _mensagemErro = null;
    _notificarSeguro();

    try {
      await _servicoAutenticacao.cancelarExclusaoConta();
      _cancelando = false;
      _notificarSeguro();
      return true;
    } on ExcecaoAutenticacao catch (e) {
      _cancelando = false;
      _mensagemErro = e.mensagem;
      _notificarSeguro();
      return false;
    } catch (e, stackTrace) {
      if (AppLogger.isFalhaConexaoOuTimeout(e)) {
        AppLogger.instance.logAviso(
          'Cancelamento de exclusão bloqueado sem conexão: $e',
        );
        _mensagemErro = t.perfil.carenciaSemConexao;
      } else {
        AppLogger.instance.logError(
          'Falha inesperada ao cancelar exclusão de conta no portão bloqueante',
          error: e,
          stackTrace: stackTrace,
        );
        _mensagemErro = t.perfil.carenciaErroTecnico;
      }
      _cancelando = false;
      _notificarSeguro();
      return false;
    }
  }

  /// Encerra apenas as credenciais locais da sessão (preservando croquis offline) e libera o app sem conta.
  Future<void> sairDaConta() async {
    if (_saindo) return;
    _saindo = true;
    _mensagemErro = null;
    _notificarSeguro();
    try {
      await _servicoAutenticacao.encerrarSessao();
    } finally {
      _saindo = false;
      _notificarSeguro();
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
    _servicoAutenticacao.perfilListenable.removeListener(_notificarSeguro);
    _servicoAutenticacao.contaJaExcluidaListenable.removeListener(
      _notificarSeguro,
    );
    super.dispose();
  }
}
