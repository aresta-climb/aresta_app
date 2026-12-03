// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/widgets/fundo_campo_estrelas.dart';

Future<Uint8List> _renderizarQuadro({
  required double tempo,
  double scrollPx = 0.0,
}) async {
  const tamanho = Size(220, 320);
  final gravador = ui.PictureRecorder();
  PintorFundoCampoEstrelas(
    tempoSegundos: ValueNotifier<double>(tempo),
    deslocamentoScrollPx: ValueNotifier<double>(scrollPx),
  ).paint(Canvas(gravador), tamanho);
  final imagem = await gravador.endRecording().toImage(220, 320);
  final bytes = await imagem.toByteData(format: ui.ImageByteFormat.rawRgba);
  imagem.dispose();
  return bytes!.buffer.asUint8List();
}

void main() {
  testWidgets(
    'move as estrelas devagarzinho, aplica paralaxe ao rolar, desenha estrela cadente periódica e respeita movimento reduzido',
    (tester) async {
      expect(FundoCampoEstrelas.fatorVelocidadePadrao, lessThanOrEqualTo(0.22));
      expect(FundoCampoEstrelas.fatorVelocidadePadrao, greaterThan(0.0));

      final qBase = await tester.runAsync(() => _renderizarQuadro(tempo: 0.0));
      final qTempo = await tester.runAsync(() => _renderizarQuadro(tempo: 8.0));
      final qScroll = await tester.runAsync(
        () => _renderizarQuadro(tempo: 0.0, scrollPx: 180.0),
      );
      // Instante dentro da janela ativa de estrela cadente
      final qMeteoro = await tester.runAsync(
        () => _renderizarQuadro(tempo: 2.35),
      );

      expect(qBase!.any((b) => b > 0), isTrue);
      expect(qBase, isNot(equals(qTempo)));
      expect(qBase, isNot(equals(qScroll)));
      expect(qBase, isNot(equals(qMeteoro)));

      final scrollNotificador = ValueNotifier<double>(0.0);
      addTearDown(scrollNotificador.dispose);

      Future<void> montar({required bool movimentoReduzido}) => tester.pumpWidget(
            MediaQuery(
              data: MediaQueryData(disableAnimations: movimentoReduzido),
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: FundoCampoEstrelas(
                  deslocamentoScrollPx: scrollNotificador,
                ),
              ),
            ),
          );

      await montar(movimentoReduzido: true);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('fundo_campo_estrelas')), findsOneWidget);

      await montar(movimentoReduzido: false);
      await tester.pump(const Duration(seconds: 2));
      expect(tester.hasRunningAnimations, isTrue);

      await montar(movimentoReduzido: true);
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);

      await tester.pumpWidget(const SizedBox());
      final tA = ValueNotifier<double>(0);
      final sA = ValueNotifier<double>(0);
      addTearDown(tA.dispose);
      addTearDown(sA.dispose);
      final pintor = PintorFundoCampoEstrelas(
        tempoSegundos: tA,
        deslocamentoScrollPx: sA,
      );
      expect(pintor.shouldRepaint(pintor), isFalse);
      expect(
        pintor.shouldRepaint(
          PintorFundoCampoEstrelas(tempoSegundos: ValueNotifier(1)),
        ),
        isTrue,
      );
    },
  );
}
