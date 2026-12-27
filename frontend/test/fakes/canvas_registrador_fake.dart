// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';

/// Registro imutável de um círculo desenhado sobre [CanvasRegistradorFake].
class RegistroCirculoCanvas {
  /// Centro do círculo desenhado.
  final Offset centro;

  /// Raio do círculo desenhado.
  final double raio;

  /// Cópia dos atributos visuais principais do pincel usado.
  final Paint paint;

  /// Cria um [RegistroCirculoCanvas].
  RegistroCirculoCanvas(this.raio, this.paint, {this.centro = Offset.zero});
}

/// Registro imutável de um caminho vetorial desenhado sobre [CanvasRegistradorFake].
class RegistroCaminhoCanvas {
  /// Cópia dos atributos visuais principais do pincel usado.
  final Paint paint;

  /// Cria um [RegistroCaminhoCanvas].
  RegistroCaminhoCanvas(this.paint);
}

/// Biblioteca `test-only` de Fake determinístico de [Canvas] para inspecionar
/// comandos vetoriais emitidos por `CustomPainter`s em testes de renderização.
class CanvasRegistradorFake extends Fake implements Canvas {
  /// Histórico de círculos desenhados via [drawCircle].
  final List<RegistroCirculoCanvas> circulos = [];

  /// Histórico de caminhos vetoriais desenhados via [drawPath].
  final List<RegistroCaminhoCanvas> caminhos = [];

  /// Quantidade de retângulos arredondados desenhados via [drawRRect].
  int quantidadeRRects = 0;

  /// Quantidade de parágrafos de texto desenhados via [drawParagraph].
  int quantidadeParagrafos = 0;

  @override
  void drawCircle(Offset c, double radius, Paint paint) {
    circulos.add(
      RegistroCirculoCanvas(
        radius,
        Paint()
          ..color = paint.color
          ..style = paint.style
          ..strokeWidth = paint.strokeWidth
          ..maskFilter = paint.maskFilter,
        centro: c,
      ),
    );
  }

  @override
  void drawPath(Path path, Paint paint) {
    caminhos.add(
      RegistroCaminhoCanvas(
        Paint()
          ..color = paint.color
          ..style = paint.style
          ..strokeWidth = paint.strokeWidth
          ..maskFilter = paint.maskFilter,
      ),
    );
  }

  @override
  void drawRRect(RRect rrect, Paint paint) {
    quantidadeRRects++;
  }

  @override
  void drawParagraph(Paragraph paragraph, Offset offset) {
    quantidadeParagrafos++;
  }

  @override
  void drawLine(Offset p1, Offset p2, Paint paint) {}

  @override
  void save() {}

  @override
  void restore() {}

  @override
  void translate(double dx, double dy) {}

  @override
  void rotate(double radians) {}

  @override
  void scale(double sx, [double? sy]) {}

  @override
  void clipRect(
    Rect rect, {
    ClipOp clipOp = ClipOp.intersect,
    bool doAntiAlias = true,
  }) {}
}
