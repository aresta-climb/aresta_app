// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'explorar/pintor_campo_estrelas_globo.dart';

/// Fundo animado com o mesmo campo de estrelas em deriva lenta do globo da aba `Explorar`.
///
/// O `Ticker` só atualiza um [ValueNotifier] observado pelo pintor dentro de um
/// `RepaintBoundary`, sem reconstruir a árvore de widgets (Princípio IX do `AGENTS.md`).
/// Quando o sistema pede movimento reduzido (`MediaQuery.disableAnimations`), as estrelas
/// ficam paradas.
class FundoCampoEstrelas extends StatefulWidget {
  const FundoCampoEstrelas({super.key});

  @override
  State<FundoCampoEstrelas> createState() => _FundoCampoEstrelasState();
}

class _FundoCampoEstrelasState extends State<FundoCampoEstrelas>
    with SingleTickerProviderStateMixin {
  final ValueNotifier<double> _tempoSegundos = ValueNotifier<double>(0.0);
  late final Ticker _ticker = createTicker(
    (decorrido) => _tempoSegundos.value = decorrido.inMicroseconds / 1e6,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final movimentoReduzido = MediaQuery.disableAnimationsOf(context);
    if (movimentoReduzido && _ticker.isActive) {
      _ticker.stop();
    } else if (!movimentoReduzido && !_ticker.isActive) {
      _ticker.start();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _tempoSegundos.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          key: const Key('fundo_campo_estrelas'),
          painter: PintorFundoCampoEstrelas(tempoSegundos: _tempoSegundos),
          size: Size.infinite,
        ),
      ),
    );
  }
}

/// Pintor de página inteira que reaproveita o cálculo e o desenho das estrelas do globo.
class PintorFundoCampoEstrelas extends CustomPainter {
  final ValueListenable<double> tempoSegundos;

  PintorFundoCampoEstrelas({required this.tempoSegundos})
      : super(repaint: tempoSegundos);

  @override
  void paint(Canvas canvas, Size size) {
    PintorCampoEstrelasGlobo.desenharEstrelas(
      canvas,
      PintorCampoEstrelasGlobo.calcularEstrelasVisiveis(
        tamanho: size,
        centroGlobo: Offset.zero,
        raioGloboPx: 0.0,
        tempoSegundos: tempoSegundos.value,
        fracaoAlturaCampo: 1.0,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant PintorFundoCampoEstrelas oldDelegate) =>
      oldDelegate.tempoSegundos != tempoSegundos;
}
