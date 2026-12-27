// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../data/modelos/perfil_escalador.dart';
import '../pages/conta_exclusao_agendada.dart';
import '../view/view_models/portao_conta_exclusao_agendada_view_model.dart';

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

  /// Fonte opcional do serviço de autenticação encaminhada ao [PortaoContaExclusaoAgendadaViewModel].
  final Object? servicoAutenticacao;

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
  late final PortaoContaExclusaoAgendadaViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _viewModel = PortaoContaExclusaoAgendadaViewModel(
      servicoAutenticacao: widget.servicoAutenticacao,
      intervaloMinimoReconciliacaoResume:
          widget.intervaloMinimoReconciliacaoResume,
      relogio: widget.relogio,
      reconciliarAutomaticamente: widget.reconciliarAutomaticamente,
      aoEntrarEmCarencia: _agendarFechamentoModaisRaiz,
    );
  }

  @override
  void didUpdateWidget(covariant PortaoContaExclusaoAgendada oldWidget) {
    super.didUpdateWidget(oldWidget);
    _viewModel.atualizarConfiguracao(
      servicoAutenticacao: widget.servicoAutenticacao,
      novoIntervaloMinimo: widget.intervaloMinimoReconciliacaoResume,
      novoRelogio: widget.relogio,
      novaReconciliacaoAutomatica: widget.reconciliarAutomaticamente,
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _viewModel.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      _viewModel.aoRetomarAplicativo();
    }
  }

  void _agendarFechamentoModaisRaiz() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_viewModel.estaEmCarencia) return;
      widget.navigatorKey?.currentState?.popUntil((route) => route.isFirst);
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        return ValueListenableBuilder<PerfilEscalador>(
          valueListenable: _viewModel.perfilListenable,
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
                          servicoAutenticacao:
                              _viewModel.fonteServicoAutenticacao,
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
