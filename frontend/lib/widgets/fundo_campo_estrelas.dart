// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'explorar/pintor_campo_estrelas_globo.dart';

/// Fundo animado com o mesmo campo de estrelas do globo da aba `Explorar`, em deriva bem lenta,
/// paralaxe vertical de profundidade ao rolar a página e estrela cadente periódica sutil.
///
/// O `Ticker` só atualiza um [ValueNotifier] observado pelo pintor dentro de um
/// `RepaintBoundary`, sem reconstruir a árvore de widgets (Princípio IX do `AGENTS.md`).
/// Quando o sistema pede movimento reduzido (`MediaQuery.disableAnimations`), as estrelas
/// ficam paradas.
class FundoCampoEstrelas extends StatefulWidget {
  /// Multiplicador temporal reduzido (`~0,09 px/s`) para deriva serena e quase imperceptível.
  static const double fatorVelocidadePadrao = 0.18;

  final double fatorVelocidade;

  /// Deslocamento vertical opcional de rolagem para paralaxe em duas camadas de profundidade.
  final ValueListenable<double>? deslocamentoScrollPx;

  const FundoCampoEstrelas({
    super.key,
    this.fatorVelocidade = fatorVelocidadePadrao,
    this.deslocamentoScrollPx,
  });

  @override
  State<FundoCampoEstrelas> createState() => _FundoCampoEstrelasState();
}

class _FundoCampoEstrelasState extends State<FundoCampoEstrelas>
    with SingleTickerProviderStateMixin {
  final ValueNotifier<double> _tempoSegundos = ValueNotifier<double>(0.0);
  late final Ticker _ticker = createTicker(
    (decorrido) => _tempoSegundos.value =
        (decorrido.inMicroseconds / 1e6) * widget.fatorVelocidade,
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
          painter: PintorFundoCampoEstrelas(
            tempoSegundos: _tempoSegundos,
            deslocamentoScrollPx: widget.deslocamentoScrollPx,
          ),
          size: Size.infinite,
        ),
      ),
    );
  }
}

/// Pintor de página inteira que reaproveita o campo estelar do globo com paralaxe e estrela cadente.
class PintorFundoCampoEstrelas extends CustomPainter {
  final ValueListenable<double> tempoSegundos;
  final ValueListenable<double>? deslocamentoScrollPx;

  PintorFundoCampoEstrelas({
    required this.tempoSegundos,
    this.deslocamentoScrollPx,
  }) : super(repaint: Listenable.merge([tempoSegundos, deslocamentoScrollPx]));

  @override
  void paint(Canvas canvas, Size size) {
    final tempo = tempoSegundos.value;
    final scrollPx = deslocamentoScrollPx?.value ?? 0.0;

    PintorCampoEstrelasGlobo.desenharEstrelas(
      canvas,
      PintorCampoEstrelasGlobo.calcularEstrelasVisiveis(
        tamanho: size,
        centroGlobo: Offset.zero,
        raioGloboPx: 0.0,
        tempoSegundos: tempo,
        latitudeCameraGraus: -scrollPx * 0.75,
        fracaoAlturaCampo: 1.0,
      ),
    );
    _desenharEstrelaCadentePeriodica(canvas, size, tempo);
  }

  /// Desenha um rastro luminoso diagonal discreto em janelas periódicas do ciclo estelar.
  void _desenharEstrelaCadentePeriodica(
    Canvas canvas,
    Size size,
    double tempo,
  ) {
    const periodoCiclo = 4.8;
    const inicioJanela = 2.0;
    const duracaoJanela = 0.7;

    final fase = tempo % periodoCiclo;
    if (fase < inicioJanela || fase > inicioJanela + duracaoJanela) return;

    final progresso = (fase - inicioJanela) / duracaoJanela;
    final envelope = math.sin(progresso * math.pi);
    final indiceCiclo = (tempo / periodoCiclo).floor();

    final xInicial = size.width * (0.16 + ((indiceCiclo * 37) % 48) / 100.0);
    final yInicial = size.height * (0.08 + ((indiceCiclo * 23) % 24) / 100.0);
    final deslocamento = Offset(size.width * 0.34, size.height * 0.18);
    final cabeca = Offset(xInicial, yInicial) + deslocamento * progresso;
    final cauda = cabeca - deslocamento * 0.22;

    final pinturaRastro = Paint()
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..shader = ui.Gradient.linear(
        cauda,
        cabeca,
        [
          const Color.fromRGBO(226, 238, 255, 0.0),
          Color.fromRGBO(254, 243, 199, 0.76 * envelope),
        ],
      );
    canvas.drawLine(cauda, cabeca, pinturaRastro);
    canvas.drawCircle(
      cabeca,
      1.7,
      Paint()..color = Color.fromRGBO(255, 251, 235, 0.88 * envelope),
    );
  }

  @override
  bool shouldRepaint(covariant PintorFundoCampoEstrelas oldDelegate) =>
      oldDelegate.tempoSegundos != tempoSegundos ||
      oldDelegate.deslocamentoScrollPx != deslocamentoScrollPx;
}
