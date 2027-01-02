// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../data/modelos/perfil_escalador.dart';
import '../../services/autenticacao/servico_autenticacao.dart';
import '../../services/firebase/app_logger.dart';

/// Modelo de apresentação (MVVM) do portão raiz que bloqueia a árvore de navegação
/// durante a carência reversível de 7 dias para exclusão definitiva da conta.
///
/// Encapsula a observação de [ServicoAutenticacao], o rate-limit de reconciliação ao retomar
/// o aplicativo e a classificação de erros offline vs definitivos no [AppLogger].
class PortaoContaExclusaoAgendadaViewModel extends ChangeNotifier {
  ServicoAutenticacao _servico;
  Duration intervaloMinimoReconciliacaoResume;
  DateTime Function()? relogio;
  bool reconciliarAutomaticamente;
  final VoidCallback? aoEntrarEmCarencia;

  bool _estavaEmCarencia = false;
  DateTime? _ultimaReconciliacaoEm;
  bool _descartado = false;

  /// Cria uma instância de [PortaoContaExclusaoAgendadaViewModel].
  PortaoContaExclusaoAgendadaViewModel({
    Object? servicoAutenticacao,
    this.intervaloMinimoReconciliacaoResume = const Duration(seconds: 15),
    this.relogio,
    this.reconciliarAutomaticamente = true,
    this.aoEntrarEmCarencia,
  }) : _servico =
           (servicoAutenticacao as ServicoAutenticacao?) ??
           ServicoAutenticacaoLocal.instancia {
    _estavaEmCarencia = _servico.obterPerfil().estaEmCarenciaExclusao;
    _servico.perfilListenable.addListener(_aoMudarPerfil);
    if (_estavaEmCarencia) {
      aoEntrarEmCarencia?.call();
    }
    if (reconciliarAutomaticamente && _servico.estaAutenticado) {
      unawaited(reconciliarSilenciosamente());
    }
  }

  /// Fonte opaca do serviço de autenticação para encaminhamento à página de carência.
  Object get fonteServicoAutenticacao => _servico;

  /// Escuta reativa do perfil autenticado atual.
  ValueListenable<PerfilEscalador> get perfilListenable =>
      _servico.perfilListenable;

  /// Indica se o perfil atual encontra-se em período de carência de exclusão.
  bool get estaEmCarencia => _servico.obterPerfil().estaEmCarenciaExclusao;

  DateTime _agora() => (relogio ?? DateTime.now)();

  /// Atualiza os parâmetros reativos quando o widget hospedeiro sofre `didUpdateWidget`.
  void atualizarConfiguracao({
    Object? servicoAutenticacao,
    required Duration novoIntervaloMinimo,
    required DateTime Function()? novoRelogio,
    required bool novaReconciliacaoAutomatica,
  }) {
    intervaloMinimoReconciliacaoResume = novoIntervaloMinimo;
    relogio = novoRelogio;
    reconciliarAutomaticamente = novaReconciliacaoAutomatica;

    final novoServico =
        (servicoAutenticacao as ServicoAutenticacao?) ??
        ServicoAutenticacaoLocal.instancia;
    if (!identical(novoServico, _servico)) {
      _servico.perfilListenable.removeListener(_aoMudarPerfil);
      _servico = novoServico;
      _estavaEmCarencia = _servico.obterPerfil().estaEmCarenciaExclusao;
      _servico.perfilListenable.addListener(_aoMudarPerfil);
      if (!_descartado) {
        notifyListeners();
      }
    }
  }

  /// Processa o retorno do aplicativo ao primeiro plano (`AppLifecycleState.resumed`) respeitando o rate-limit.
  void aoRetomarAplicativo() {
    if (!reconciliarAutomaticamente || !_servico.estaAutenticado) {
      return;
    }
    final agora = _agora();
    if (_ultimaReconciliacaoEm != null &&
        agora.difference(_ultimaReconciliacaoEm!) <
            intervaloMinimoReconciliacaoResume) {
      return;
    }
    unawaited(reconciliarSilenciosamente());
  }

  /// Reconcilia silenciosamente a sessão e o perfil com o servidor, rebaixando falhas offline para aviso.
  Future<void> reconciliarSilenciosamente() async {
    _ultimaReconciliacaoEm = _agora();
    try {
      await _servico.garantirSessaoEPerfilSincronizados();
    } catch (e, stackTrace) {
      if (AppLogger.isFalhaConexaoOuTimeout(e)) {
        AppLogger.instance.logAviso(
          'Reconciliação de sessão adiada sem conexão no portão de exclusão: $e',
          origem: 'exclusao_conta',
          acao: 'reconciliacao_adiada_offline',
        );
      } else {
        AppLogger.instance.logError(
          'Falha ao reconciliar sessão no portão de carência de exclusão',
          error: e,
          stackTrace: stackTrace,
        );
      }
    }
  }

  void _aoMudarPerfil() {
    final agoraEmCarencia = _servico.obterPerfil().estaEmCarenciaExclusao;
    if (!_estavaEmCarencia && agoraEmCarencia) {
      aoEntrarEmCarencia?.call();
    }
    _estavaEmCarencia = agoraEmCarencia;
    if (!_descartado) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _descartado = true;
    _servico.perfilListenable.removeListener(_aoMudarPerfil);
    super.dispose();
  }
}
