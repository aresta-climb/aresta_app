// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/widgets/fundo_campo_estrelas.dart';

Future<Uint8List> _renderizarQuadro(double tempo) async {
  const tamanho = Size(200, 300);
  final gravador = ui.PictureRecorder();
  PintorFundoCampoEstrelas(tempoSegundos: ValueNotifier<double>(tempo))
      .paint(Canvas(gravador), tamanho);
  final imagem = await gravador.endRecording().toImage(200, 300);
  final bytes = await imagem.toByteData(format: ui.ImageByteFormat.rawRgba);
  imagem.dispose();
  return bytes!.buffer.asUint8List();
}

void main() {
  testWidgets(
    'move as estrelas bem devagarzinho com o tempo e fica parado quando o sistema pede movimento reduzido',
    (tester) async {
      expect(FundoCampoEstrelas.fatorVelocidadePadrao, lessThanOrEqualTo(0.22));
      expect(FundoCampoEstrelas.fatorVelocidadePadrao, greaterThan(0.0));

      final q0 = await tester.runAsync(() => _renderizarQuadro(0.0));
      final q8 = await tester.runAsync(() => _renderizarQuadro(8.0));
      expect(q0!.any((b) => b > 0), isTrue);
      expect(q0, isNot(equals(q8)));

      Future<void> montar({required bool movimentoReduzido}) => tester.pumpWidget(
            MediaQuery(
              data: MediaQueryData(disableAnimations: movimentoReduzido),
              child: const Directionality(
                textDirection: TextDirection.ltr,
                child: FundoCampoEstrelas(),
              ),
            ),
          );

      // Movimento reduzido: nada é agendado, então pumpAndSettle termina
      await montar(movimentoReduzido: true);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('fundo_campo_estrelas')), findsOneWidget);

      // Movimento normal: o ticker roda continuamente em velocidade reduzida
      await montar(movimentoReduzido: false);
      await tester.pump(const Duration(seconds: 2));
      expect(tester.hasRunningAnimations, isTrue);

      // Voltar a reduzir movimento para o ticker
      await montar(movimentoReduzido: true);
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);

      await tester.pumpWidget(const SizedBox());
      final pintor = PintorFundoCampoEstrelas(tempoSegundos: ValueNotifier(0));
      expect(
        pintor.shouldRepaint(
          PintorFundoCampoEstrelas(tempoSegundos: ValueNotifier(0)),
        ),
        isTrue,
      );
    },
  );
}
