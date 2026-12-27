// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';
import 'canvas_registrador_fake.dart';

void main() {
  group('CanvasRegistradorFake', () {
    test('registra círculos, caminhos, rrects e parágrafos sem falhar em transformações', () {
      final canvas = CanvasRegistradorFake();
      final paint = Paint()
        ..color = const Color(0xFFFF0000)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0;

      canvas.save();
      canvas.clipRect(const Rect.fromLTWH(0, 0, 100, 100));
      canvas.translate(10, 20);
      canvas.rotate(0.5);
      canvas.scale(2.0);
      canvas.drawCircle(const Offset(5, 6), 12.0, paint);
      canvas.drawPath(Path(), paint);
      canvas.drawLine(Offset.zero, const Offset(10, 10), paint);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(0, 0, 20, 10),
          const Radius.circular(4),
        ),
        paint,
      );
      final pb = ParagraphBuilder(ParagraphStyle())..addText('1000m');
      final p = pb.build()..layout(const ParagraphConstraints(width: 100));
      canvas.drawParagraph(p, Offset.zero);
      canvas.restore();

      expect(canvas.circulos, hasLength(1));
      expect(canvas.circulos.single.raio, 12.0);
      expect(canvas.circulos.single.centro, const Offset(5, 6));
      expect(canvas.circulos.single.paint.strokeWidth, 3.0);
      expect(canvas.caminhos, hasLength(1));
      expect(canvas.quantidadeRRects, 1);
      expect(canvas.quantidadeParagrafos, 1);
    });
  });
}
