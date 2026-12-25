// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:flutter/material.dart';
import '../data/modelos/perfil_escalador.dart';
import '../pages/conta_exclusao_agendada.dart';
import '../services/autenticacao/servico_autenticacao.dart';
import '../services/firebase/app_logger.dart';

class _EscopoBloqueioPortaoExclusao extends InheritedWidget {
  final bool bloqueado;

  const _EscopoBloqueioPortaoExclusao({
    required this.bloqueado,
    required super.child,
  });

  @override
  bool updateShouldNotify(covariant _EscopoBloqueioPortaoExclusao oldWidget) =>
      bloqueado != oldWidget.bloqueado;
}

/// Envoltório reativo montado na rota raiz `'/'` que bloqueia toda a interação com a árvore
/// de navegação enquanto o perfil autenticado estiver em carência de 7 dias para exclusão.
///
/// Mantém [child] vivo sob [Offstage] + [TickerMode] + [ExcludeFocus] + [ExcludeSemantics] +
/// [AbsorbPointer] para não descartar `TreeNavigationController` nem reprocessar links iniciais
/// de *cold start*, fecha modais raiz com `popUntil(isFirst)` ao entrar em carência e permite
/// que o diálogo de atualização obrigatória (`AppVersionChecker`) permaneça acima do portão.
class PortaoContaExclusaoAgendada extends StatefulWidget {
  /// Árvore principal do aplicativo protegida pelo portão.
  final Widget child;

  /// Serviço de autenticação observado (padrão: [ServicoAutenticacaoLocal.instancia]).
  final ServicoAutenticacao? servicoAutenticacao;

  /// Chave do `Navigator` raiz usada para descartar modais abertos ao entrar em carência.
  final GlobalKey<NavigatorState>? navigatorKey;

  /// Intervalo mínimo entre reconciliações automáticas acionadas em `AppLifecycleState.resumed`.
  final Duration intervaloMinimoReconciliacaoResume;

  /// Relógio injetável para testes determinísticos do rate-limit de reconciliação.
  final DateTime Function()? relogio;

  /// Permite desabilitar reconciliação automática em contextos controlados.
  final bool reconciliarAutomaticamente;

  /// Cria uma instância de [PortaoContaExclusaoAgendada].
  const PortaoContaExclusaoAgendada({
    super.key,
    required this.child,
    this.servicoAutenticacao,
    this.navigatorKey,
    this.intervaloMinimoReconciliacaoResume = const Duration(seconds: 15),
    this.relogio,
    this.reconciliarAutomaticamente = true,
  });

  /// Consulta sem registrar dependência de rebuild se o portão está bloqueando a tela atual.
  ///
  /// Seguro para invocação dentro de callbacks imperativos como `PopScope.onPopInvokedWithResult`.
  static bool estaBloqueado(BuildContext context) {
    final escopo = context
        .getInheritedWidgetOfExactType<_EscopoBloqueioPortaoExclusao>();
    return escopo?.bloqueado ?? false;
  }

  @override
  State<PortaoContaExclusaoAgendada> createState() =>
      _PortaoContaExclusaoAgendadaState();
}

class _PortaoContaExclusaoAgendadaState
    extends State<PortaoContaExclusaoAgendada>
    with WidgetsBindingObserver {
  late ServicoAutenticacao _servico;
  bool _estavaEmCarencia = false;
  DateTime? _ultimaReconciliacaoEm;

  DateTime _agora() => (widget.relogio ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _servico = widget.servicoAutenticacao ?? ServicoAutenticacaoLocal.instancia;
    _estavaEmCarencia = _servico.obterPerfil().estaEmCarenciaExclusao;
    _servico.perfilListenable.addListener(_aoMudarPerfil);

    if (_estavaEmCarencia) {
      _agendarFechamentoModaisRaiz();
    }
    if (widget.reconciliarAutomaticamente && _servico.estaAutenticado) {
      unawaited(_reconciliarSilenciosamente());
    }
  }

  @override
  void didUpdateWidget(covariant PortaoContaExclusaoAgendada oldWidget) {
    super.didUpdateWidget(oldWidget);
    final novoServico =
        widget.servicoAutenticacao ?? ServicoAutenticacaoLocal.instancia;
    if (!identical(novoServico, _servico)) {
      _servico.perfilListenable.removeListener(_aoMudarPerfil);
      _servico = novoServico;
      _estavaEmCarencia = _servico.obterPerfil().estaEmCarenciaExclusao;
      _servico.perfilListenable.addListener(_aoMudarPerfil);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _servico.perfilListenable.removeListener(_aoMudarPerfil);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state != AppLifecycleState.resumed ||
        !widget.reconciliarAutomaticamente ||
        !_servico.estaAutenticado) {
      return;
    }
    final agora = _agora();
    if (_ultimaReconciliacaoEm != null &&
        agora.difference(_ultimaReconciliacaoEm!) <
            widget.intervaloMinimoReconciliacaoResume) {
      return;
    }
    unawaited(_reconciliarSilenciosamente());
  }

  Future<void> _reconciliarSilenciosamente() async {
    _ultimaReconciliacaoEm = _agora();
    try {
      await _servico.garantirSessaoEPerfilSincronizados();
    } catch (e, stackTrace) {
      if (AppLogger.isFalhaConexaoOuTimeout(e)) {
        AppLogger.instance.logAviso(
          'Reconciliação de sessão adiada sem conexão no portão de exclusão: $e',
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
      _agendarFechamentoModaisRaiz();
    }
    _estavaEmCarencia = agoraEmCarencia;
  }

  void _agendarFechamentoModaisRaiz() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_servico.obterPerfil().estaEmCarenciaExclusao) return;
      widget.navigatorKey?.currentState?.popUntil((route) => route.isFirst);
    });
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<PerfilEscalador>(
      valueListenable: _servico.perfilListenable,
      builder: (context, perfil, _) {
        final bloqueado = perfil.estaEmCarenciaExclusao;
        return _EscopoBloqueioPortaoExclusao(
          bloqueado: bloqueado,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Offstage(
                offstage: bloqueado,
                child: TickerMode(
                  enabled: !bloqueado,
                  child: ExcludeFocus(
                    excluding: bloqueado,
                    child: ExcludeSemantics(
                      excluding: bloqueado,
                      child: AbsorbPointer(
                        absorbing: bloqueado,
                        child: widget.child,
                      ),
                    ),
                  ),
                ),
              ),
              if (bloqueado)
                Positioned.fill(
                  child: PopScope(
                    canPop: false,
                    child: PaginaContaExclusaoAgendada(
                      servicoAutenticacao: _servico,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
