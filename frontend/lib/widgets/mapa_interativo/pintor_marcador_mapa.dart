// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../aresta_api/proto/generated/croqui.pb.dart';
import '../../utils/construtor_caminho_trajeto.dart';
import '../../utils/pincel_destaque_mapa.dart';
import '../../view/function_library/biblioteca_funcoes_comuns.dart';

/// Pintor customizado (`CustomPainter`) responsável por desenhar marcadores e traçados vetoriais do mapa,
/// além de realizar detecção ergonômica adaptativa de toques (`hitTest`).
class MarkerPainter extends CustomPainter {
  final List<Offset> polygon;
  final double minX;
  final double minY;
  final double mapWidth;
  final double mapHeight;
  final BoxConstraints constraints;
  final bool isSelected;
  final double _highlightIntensityFixo;
  final Animation<double>? highlightAnimation;
  final double padding;
  final bool isLinha;
  final LinhaTrajeto? linha;
  final String? corHex;
  final String? chaveCache;
  final double zoomAtual;
  final TransformationController? transformationController;

  MarkerPainter({
    required this.polygon,
    required this.minX,
    required this.minY,
    required this.mapWidth,
    required this.mapHeight,
    required this.constraints,
    required this.isSelected,
    double highlightIntensity = 0.0,
    this.highlightAnimation,
    required this.padding,
    this.isLinha = false,
    this.linha,
    this.corHex,
    this.chaveCache,
    this.zoomAtual = 1.0,
    this.transformationController,
  }) : _highlightIntensityFixo = highlightIntensity,
       super(
         repaint:
             (highlightAnimation != null && transformationController != null)
             ? Listenable.merge([
                 highlightAnimation,
                 transformationController,
               ])
             : (highlightAnimation ?? transformationController),
       );

  /// Intensidade atual do pulso de destaque (`0.0` a `1.0`).
  double get highlightIntensity =>
      highlightAnimation?.value ?? _highlightIntensityFixo;

  double get _intensidadePulsoEfetiva => highlightIntensity;

  double get _zoomEfetivo {
    if (transformationController != null) {
      final scale = transformationController!.value.getMaxScaleOnAxis();
      if (scale > 0) return scale;
    }
    return zoomAtual > 0 ? zoomAtual : 1.0;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (isLinha) {
      _paintLinha(canvas, size);
      return;
    }
    _paintAreaFechada(canvas, size);
  }

  void _paintLinha(Canvas canvas, Size size) {
    if (polygon.isEmpty) return;

    final scaleX = constraints.maxWidth / mapWidth;
    final scaleY = constraints.maxHeight / mapHeight;

    Path localPath;
    if (linha != null &&
        linha!.hasCompilado() &&
        linha!.compilado.caminhoSvg.isNotEmpty) {
      final baseContinuous = ConstrutorCaminhoTrajeto.obterCaminho(
        chaveCache: '${chaveCache ?? "linha"}_base_continuo',
        caminhoSvg: linha!.compilado.caminhoSvg,
        estilo: LinhaTrajeto_EstiloTraco.SOLIDO,
      );

      final matrix = Matrix4.identity()
        ..translateByDouble(padding, padding, 0.0, 1.0)
        ..scaleByDouble(scaleX, scaleY, 1.0, 1.0)
        ..translateByDouble(-minX, -minY, 0.0, 1.0);

      final transformedPath = baseContinuous.transform(matrix.storage);
      final cacheKeyViewport =
          '${chaveCache ?? "linha"}_${constraints.maxWidth.toInt()}x${constraints.maxHeight.toInt()}';
      localPath = ConstrutorCaminhoTrajeto.aplicarEstiloNoViewport(
        transformedPath,
        linha!.estilo,
        chaveCache: cacheKeyViewport,
      );
    } else {
      final basePolyPath = Path();
      for (var i = 0; i < polygon.length; i++) {
        final p = polygon[i];
        final lx = ((p.dx - minX) * scaleX) + padding;
        final ly = ((p.dy - minY) * scaleY) + padding;
        if (i == 0) {
          basePolyPath.moveTo(lx, ly);
        } else {
          basePolyPath.lineTo(lx, ly);
        }
      }
      final estilo = linha != null
          ? linha!.estilo
          : LinhaTrajeto_EstiloTraco.SOLIDO;
      localPath = ConstrutorCaminhoTrajeto.aplicarEstiloNoViewport(
        basePolyPath,
        estilo,
      );
    }

    final espessuraNominal =
        (linha?.hasEspessura() == true && linha!.espessura > 0)
        ? linha!.espessura.toDouble()
        : 3.0;
    final espessuraVisual = espessuraNominal * scaleX;
    final corBase = ConstrutorCaminhoTrajeto.converterCorHex(
      corHex,
      fallback: ConstrutorCaminhoTrajeto.corPadraoAmarelo,
    );
    final corLinha = isSelected
        ? PincelDestaqueMapa.obterCorDestaque(corBase)
        : corBase;

    if (isSelected) {
      final haloPaint = Paint()
        ..color = corLinha.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = espessuraVisual + 2.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5);
      canvas.drawPath(localPath, haloPaint);
    }

    final pulso = _intensidadePulsoEfetiva;
    if (!isSelected && pulso > 0.0) {
      final pulsePaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.8 * pulso)
        ..style = PaintingStyle.stroke
        ..strokeWidth = espessuraVisual + (4.0 * pulso)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 2.0);
      canvas.drawPath(localPath, pulsePaint);
    }

    final casingPaint = Paint()
      ..color = Colors.black.withValues(alpha: isSelected ? 0.6 : 0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = espessuraVisual + 1.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(localPath, casingPaint);

    final corePaint = Paint()
      ..color = isSelected ? corLinha : corLinha.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = espessuraVisual
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(localPath, corePaint);

    if (linha != null &&
        linha!.hasCompilado() &&
        linha!.compilado.marcadores.isNotEmpty) {
      _paintMarcadores(canvas, scaleX, scaleY, corLinha);
    }
  }

  void _paintMarcadores(
    Canvas canvas,
    double scaleX,
    double scaleY,
    Color corLinha,
  ) {
    for (final m in linha!.compilado.marcadores) {
      final lx = ((m.x - minX) * scaleX) + padding;
      final ly = ((m.y - minY) * scaleY) + padding;
      final center = Offset(lx, ly);

      switch (m.tipo) {
        case NoTrajeto_TipoNo.CIRCULO_IDENTIFICADOR:
        case NoTrajeto_TipoNo.INICIO_AGACHADO:
        case NoTrajeto_TipoNo.FIM_TOP:
          final baseR = m.hasRaio() && m.raio > 0 ? m.raio.toDouble() : 19.0;
          final r = baseR * scaleX;
          final fillPaint = Paint()
            ..color = const Color(0xFF1A1A1A)
            ..style = PaintingStyle.fill;
          canvas.drawCircle(center, r, fillPaint);

          if (isSelected) {
            final borderPaint = PincelDestaqueMapa.obterPincelBordaDestaque(
              corLinha,
            );
            canvas.drawCircle(center, r, borderPaint);
          } else {
            final borderCirclePaint = Paint()
              ..color = Colors.black.withValues(alpha: 0.85)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.2;
            canvas.drawCircle(center, r, borderCirclePaint);

            final pulso = _intensidadePulsoEfetiva;
            if (pulso > 0.0) {
              final pulseBorder = PincelDestaqueMapa.obterPincelBordaPulso(
                pulso,
                espessuraBase: math.max(2.0, 2.5 * scaleX),
              );
              canvas.drawCircle(center, r, pulseBorder);
            }
          }

          if (m.rotulo.isNotEmpty) {
            final fallbackFonte = m.rotulo.length <= 1
                ? baseR * 1.50
                : (m.rotulo.length == 2 ? baseR * 1.30 : baseR * 1.15);
            final baseFonte = m.hasTamanhoFonte() && m.tamanhoFonte > 0
                ? m.tamanhoFonte.toDouble()
                : math.max(9.0, fallbackFonte);
            final fontSize = baseFonte * scaleX;

            final tp = ConstrutorCaminhoTrajeto.obterTextPainterMarcador(
              rotulo: m.rotulo,
              tamanhoFonte: fontSize,
            );
            tp.paint(canvas, Offset(lx - tp.width / 2.0, ly - tp.height / 2.0));
          }

        case NoTrajeto_TipoNo.SETA_DIRECIONAL:
          final baseR = m.hasRaio() && m.raio > 0 ? m.raio.toDouble() : 12.0;
          final r = baseR * scaleX;
          final angRad = (m.anguloGrausX100 / 100.0) * (math.pi / 180.0);

          canvas.save();
          canvas.translate(lx, ly);
          canvas.rotate(angRad);

          final factor = r / 12.0;
          final setaPath = Path()
            ..moveTo(8.0 * factor, 0.0)
            ..lineTo(-6.0 * factor, -6.0 * factor)
            ..lineTo(-3.0 * factor, 0.0)
            ..lineTo(-6.0 * factor, 6.0 * factor)
            ..close();

          canvas.drawPath(
            setaPath,
            Paint()
              ..color = corLinha
              ..style = PaintingStyle.fill,
          );
          canvas.drawPath(
            setaPath,
            Paint()
              ..color = Colors.black.withValues(alpha: 0.85)
              ..style = PaintingStyle.stroke
              ..strokeWidth = math.max(1.0, 1.8 * factor)
              ..strokeCap = StrokeCap.round
              ..strokeJoin = StrokeJoin.round,
          );

          final pulsoSeta = _intensidadePulsoEfetiva;
          if (!isSelected && pulsoSeta > 0.0) {
            canvas.drawPath(
              setaPath,
              PincelDestaqueMapa.obterPincelBordaPulso(
                pulsoSeta,
                espessuraBase: math.max(1.5, 2.0 * factor),
              ),
            );
          }
          canvas.restore();

        case NoTrajeto_TipoNo.PROTECAO_FIXA:
          final paintX = Paint()
            ..color = isSelected ? corLinha : Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0
            ..strokeCap = StrokeCap.round;
          const d = 4.0;
          canvas.drawLine(Offset(lx - d, ly - d), Offset(lx + d, ly + d), paintX);
          canvas.drawLine(Offset(lx - d, ly + d), Offset(lx + d, ly - d), paintX);

        case NoTrajeto_TipoNo.PARADA_INTERMEDIARIA:
        case NoTrajeto_TipoNo.TOP_PARADA:
          final paintXX = Paint()
            ..color = isSelected ? corLinha : Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0
            ..strokeCap = StrokeCap.round;
          const d = 3.5;
          canvas.drawLine(
            Offset(lx - 5 - d, ly - d),
            Offset(lx - 5 + d, ly + d),
            paintXX,
          );
          canvas.drawLine(
            Offset(lx - 5 - d, ly + d),
            Offset(lx - 5 + d, ly - d),
            paintXX,
          );
          canvas.drawLine(
            Offset(lx + 5 - d, ly - d),
            Offset(lx + 5 + d, ly + d),
            paintXX,
          );
          canvas.drawLine(
            Offset(lx + 5 - d, ly + d),
            Offset(lx + 5 + d, ly - d),
            paintXX,
          );

        case NoTrajeto_TipoNo.CRUX:
          const cd = 5.0;
          final cruxPath = Path()
            ..moveTo(lx, ly - cd)
            ..lineTo(lx + cd, ly)
            ..lineTo(lx, ly + cd)
            ..lineTo(lx - cd, ly)
            ..close();
          canvas.drawPath(
            cruxPath,
            Paint()
              ..color = const Color(0xFFFF1744)
              ..style = PaintingStyle.fill,
          );

        default:
          break;
      }
    }
  }

  void _paintAreaFechada(Canvas canvas, Size size) {
    final path = Path();
    for (var i = 0; i < polygon.length; i++) {
      final p = polygon[i];
      final localX = ((p.dx - minX) / mapWidth * constraints.maxWidth) + padding;
      final localY =
          ((p.dy - minY) / mapHeight * constraints.maxHeight) + padding;
      if (i == 0) {
        path.moveTo(localX, localY);
      } else {
        path.lineTo(localX, localY);
      }
    }
    path.close();

    final corBase = ConstrutorCaminhoTrajeto.converterCorHex(
      corHex,
      fallback: rustIron,
    );

    if (isSelected) {
      canvas.drawPath(
        path,
        PincelDestaqueMapa.obterPincelPreenchimentoDestaque(corBase),
      );
      canvas.drawPath(
        path,
        PincelDestaqueMapa.obterPincelBordaDestaque(corBase),
      );
    } else {
      final pulso = _intensidadePulsoEfetiva;
      canvas.drawPath(
        path,
        PincelDestaqueMapa.obterPincelPreenchimentoPulso(pulso),
      );
      if (pulso > 0.0) {
        canvas.drawPath(
          path,
          PincelDestaqueMapa.obterPincelBordaPulso(pulso),
        );
      }
    }
  }

  @override
  bool? hitTest(Offset position) {
    final zoom = _zoomEfetivo;

    if (isLinha) {
      final scaleX = constraints.maxWidth / mapWidth;
      final scaleY = constraints.maxHeight / mapHeight;

      if (linha != null &&
          linha!.hasCompilado() &&
          linha!.compilado.marcadores.isNotEmpty) {
        for (final m in linha!.compilado.marcadores) {
          final lx = ((m.x - minX) * scaleX) + padding;
          final ly = ((m.y - minY) * scaleY) + padding;
          final markerPos = Offset(lx, ly);

          final baseR = m.hasRaio() && m.raio > 0 ? m.raio.toDouble() : 12.0;
          final rVisualLocal = baseR * scaleX;
          final rVisualTela = rVisualLocal * zoom;
          const raioMinimoTela = 22.0;
          final tolExtraTela = math.max(0.0, raioMinimoTela - rVisualTela);
          final distanciaMaxima = rVisualLocal + (tolExtraTela / zoom);

          if ((position - markerPos).distance <= distanciaMaxima) {
            return true;
          }
        }
      }

      if (polygon.isEmpty) return false;

      final localPolygon = <Offset>[];
      for (var i = 0; i < polygon.length; i++) {
        final p = polygon[i];
        localPolygon.add(
          Offset(
            ((p.dx - minX) / mapWidth * constraints.maxWidth) + padding,
            ((p.dy - minY) / mapHeight * constraints.maxHeight) + padding,
          ),
        );
      }

      final espessuraNominal =
          (linha?.hasEspessura() == true && linha!.espessura > 0)
          ? linha!.espessura.toDouble()
          : 3.0;
      final raioVisualLocal = (espessuraNominal * scaleX) / 2.0;
      const raioMinimoLinhaTela = 16.0;
      final tolExtraTela = math.max(
        0.0,
        raioMinimoLinhaTela - (raioVisualLocal * zoom),
      );
      final distanciaMaxima = raioVisualLocal + (tolExtraTela / zoom);

      return ConstrutorCaminhoTrajeto.calcularDistanciaAoCaminho(
            position,
            localPolygon,
          ) <=
          distanciaMaxima;
    }

    final path = Path();
    final localPolygon = <Offset>[];
    for (var i = 0; i < polygon.length; i++) {
      final p = polygon[i];
      final localX = ((p.dx - minX) / mapWidth * constraints.maxWidth) + padding;
      final localY =
          ((p.dy - minY) / mapHeight * constraints.maxHeight) + padding;
      final localOffset = Offset(localX, localY);
      localPolygon.add(localOffset);
      if (i == 0) {
        path.moveTo(localX, localY);
      } else {
        path.lineTo(localX, localY);
      }
    }
    path.close();

    if (path.contains(position)) return true;

    final toleranciaLocal = 10.0 / zoom;
    final toleranceSq = toleranciaLocal * toleranciaLocal;

    for (var i = 0; i < localPolygon.length; i++) {
      final p1 = localPolygon[i];
      final p2 = localPolygon[(i + 1) % localPolygon.length];
      final l2 =
          (p1.dx - p2.dx) * (p1.dx - p2.dx) + (p1.dy - p2.dy) * (p1.dy - p2.dy);
      double distSq;
      if (l2 == 0) {
        distSq =
            (position.dx - p1.dx) * (position.dx - p1.dx) +
            (position.dy - p1.dy) * (position.dy - p1.dy);
      } else {
        var t =
            ((position.dx - p1.dx) * (p2.dx - p1.dx) +
                (position.dy - p1.dy) * (p2.dy - p1.dy)) /
            l2;
        t = t < 0 ? 0 : (t > 1 ? 1 : t);
        final proj = Offset(
          p1.dx + t * (p2.dx - p1.dx),
          p1.dy + t * (p2.dy - p1.dy),
        );
        distSq =
            (position.dx - proj.dx) * (position.dx - proj.dx) +
            (position.dy - proj.dy) * (position.dy - proj.dy);
      }
      if (distSq <= toleranceSq) return true;
    }

    return false;
  }

  @override
  bool shouldRepaint(covariant MarkerPainter oldDelegate) {
    return oldDelegate.isSelected != isSelected ||
        oldDelegate.highlightIntensity != highlightIntensity ||
        oldDelegate.highlightAnimation != highlightAnimation ||
        oldDelegate.constraints != constraints ||
        oldDelegate.corHex != corHex ||
        oldDelegate.isLinha != isLinha ||
        oldDelegate.linha != linha ||
        oldDelegate.zoomAtual != zoomAtual ||
        oldDelegate.transformationController != transformationController;
  }
}
