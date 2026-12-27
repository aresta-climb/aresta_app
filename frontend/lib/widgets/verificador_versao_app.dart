// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../idioma/controlador_idioma_app.dart';
import '../view/view_models/verificador_versao_app_view_model.dart';

/// Widget declarativo (Dumb UI / MVVM) de controle mestre e não-bloqueante de versão do aplicativo.
///
/// Renderiza `child` imediatamente no primeiro quadro (*offline-first*) e observa
/// [VerificadorVersaoAppViewModel] para aplicar bloqueio crítico (`hard_min_version`),
/// banner permanente laranja (`soft_min_version`) ou banner azul descartável (`recommended_version`).
class AppVersionChecker extends StatefulWidget {
  final Widget child;
  final Object? remoteConfigService;

  const AppVersionChecker({
    super.key,
    required this.child,
    this.remoteConfigService,
  });

  @override
  State<AppVersionChecker> createState() => _AppVersionCheckerState();

  @visibleForTesting
  static String getStoreUrl(
    Object? remoteConfig, {
    required bool isIOS,
  }) =>
      VerificadorVersaoAppViewModel.obterUrlLojaDeFonte(
        remoteConfig,
        isIOS: isIOS,
      );
}

class _AppVersionCheckerState extends State<AppVersionChecker> {
  late final VerificadorVersaoAppViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = VerificadorVersaoAppViewModel(
      remoteConfigService: widget.remoteConfigService,
    );
  }

  @override
  void didUpdateWidget(covariant AppVersionChecker oldWidget) {
    super.didUpdateWidget(oldWidget);
    _viewModel.atualizarFonteRemota(widget.remoteConfigService);
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        final temUrlLoja = _viewModel.temUrlLoja;

        if (_viewModel.exigeBloqueioDuro) {
          return AppVersionHardBlockScreen(
            onUpdatePressed: temUrlLoja ? _viewModel.abrirLoja : null,
          );
        }

        final showSoftBanner = _viewModel.exibirBannerSuave;
        final showRecBanner = _viewModel.exibirBannerRecomendado;

        Widget content = widget.child;

        if (showSoftBanner || showRecBanner) {
          content = Column(
            children: [
              Material(
                color: showSoftBanner
                    ? Colors.orange.shade800
                    : Colors.blue.shade800,
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16.0,
                      vertical: 8.0,
                    ),
                    child: Row(
                      children: [
                        if (showSoftBanner)
                          const Icon(
                            Icons.warning_amber_rounded,
                            color: Colors.white,
                            size: 20,
                          )
                        else
                          GestureDetector(
                            onTap: _viewModel.fecharBannerRecomendado,
                            child: const Icon(
                              Icons.close,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            showSoftBanner
                                ? context.textos.sistema.atualizeParaBaixar
                                : context.textos.sistema.atualizacaoRecomendada,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        if (temUrlLoja)
                          TextButton(
                            onPressed: _viewModel.abrirLoja,
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.white,
                              visualDensity: VisualDensity.compact,
                            ),
                            child: Text(context.textos.sistema.atualizar),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(child: content),
            ],
          );
        }

        return content;
      },
    );
  }
}

/// Widget standalone da tela de bloqueio duro, extraído para permitir testes manuais e modularidade.
class AppVersionHardBlockScreen extends StatelessWidget {
  final VoidCallback? onUpdatePressed;

  const AppVersionHardBlockScreen({super.key, this.onUpdatePressed});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.red.shade900,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.system_update_rounded,
                    size: 80,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 32),
                Text(
                  context.textos.sistema.atualizacaoNecessaria,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    height: 1.2,
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Text(
                  context.textos.sistema.versaoAntigaCorpo,
                  style: TextStyle(
                    fontSize: 16,
                    height: 1.5,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                  textAlign: TextAlign.center,
                ),
                if (onUpdatePressed != null) ...[
                  const SizedBox(height: 48),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: FilledButton(
                      onPressed: onUpdatePressed,
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.red.shade900,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                      ),
                      child: Text(
                        context.textos.sistema.atualizarAgora,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
