// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../idioma/controlador_idioma_app.dart';
import 'servico_autenticacao.dart';

/// Serviço dedicado fora da camada de widgets que escuta alterações de idioma
/// e sincroniza `idioma_preferido` em `public.perfis` com debounce e *last-write-wins*.
class SincronizadorIdiomaPerfil {
  final ValueListenable<IdiomaApp> _notificadorIdioma;
  final ServicoAutenticacao _servicoAutenticacao;
  final Duration _debounce;

  Timer? _timerDebounce;
  int _geracao = 0;
  bool _descartado = false;

  /// Cria e inicia o observador reativo de idioma.
  SincronizadorIdiomaPerfil({
    required ValueListenable<IdiomaApp> notificadorIdioma,
    required ServicoAutenticacao servicoAutenticacao,
    Duration debounce = const Duration(milliseconds: 300),
  }) : _notificadorIdioma = notificadorIdioma,
       _servicoAutenticacao = servicoAutenticacao,
       _debounce = debounce {
    _notificadorIdioma.addListener(_aoAlterarIdioma);
  }

  void _aoAlterarIdioma() {
    if (_descartado) return;
    _timerDebounce?.cancel();
    final geracaoAtual = ++_geracao;
    final codigo = _notificadorIdioma.value.codigoBcp47;
    _timerDebounce = Timer(_debounce, () {
      if (_descartado || geracaoAtual != _geracao) return;
      unawaited(_servicoAutenticacao.sincronizarIdiomaPreferido(codigo));
    });
  }

  /// Cancela timers pendentes e remove o listener do notificador de idioma.
  void dispose() {
    _descartado = true;
    _timerDebounce?.cancel();
    _timerDebounce = null;
    _notificadorIdioma.removeListener(_aoAlterarIdioma);
  }
}
