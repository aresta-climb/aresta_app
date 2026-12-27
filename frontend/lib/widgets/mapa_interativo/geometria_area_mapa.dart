// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../aresta_api/proto/generated/croqui.pb.dart';
import '../../utils/construtor_caminho_trajeto.dart';
import '../../utils/consulta_dataset.dart';

/// Geometria poligonal projetada e caixa delimitadora alinhada aos eixos (AABB) de um POI do croqui.
class AreaInfo {
  final List<Offset> polygon;
  final Rect bounds;

  AreaInfo({required this.polygon, required this.bounds});
}

/// Converte limites geométricos Protobuf (`Mapa_PontoDeInteresse`) em vértices poligonais e sua AABB
/// envolvente para posicionamento espacial (`Positioned`) e teste de colisão preciso (`MarkerPainter`).
class AreaHelper {
  /// Calcula os vértices e a AABB de [ponto], retornando `null` caso a geometria seja inválida ou vazia.
  static AreaInfo? getAreaInfo(
    Mapa_PontoDeInteresse ponto, {
    required String chaveCache,
  }) {
    var polygon = <Offset>[];
    double minX;
    double minY;
    double maxX;
    double maxY;

    switch (ponto.whichTipoArea()) {
      case Mapa_PontoDeInteresse_TipoArea.circulo:
        final c = ponto.circulo;
        const points = 32;
        for (var i = 0; i < points; i++) {
          final theta = 2.0 * math.pi * i / points;
          polygon.add(
            Offset(
              c.x + c.raio * math.cos(theta),
              c.y + c.raio * math.sin(theta),
            ),
          );
        }
        minX = (c.x - c.raio).toDouble();
        maxX = (c.x + c.raio).toDouble();
        minY = (c.y - c.raio).toDouble();
        maxY = (c.y + c.raio).toDouble();

      case Mapa_PontoDeInteresse_TipoArea.quadrado:
        final q = ponto.quadrado;
        final l2 = q.lado / 2.0;
        final corners = <Offset>[
          Offset(-l2, -l2),
          Offset(l2, -l2),
          Offset(l2, l2),
          Offset(-l2, l2),
        ];
        for (final corner in corners) {
          polygon.add(Offset(q.x + corner.dx, q.y + corner.dy));
        }
        minX = polygon.map((p) => p.dx).reduce(math.min);
        maxX = polygon.map((p) => p.dx).reduce(math.max);
        minY = polygon.map((p) => p.dy).reduce(math.min);
        maxY = polygon.map((p) => p.dy).reduce(math.max);

      case Mapa_PontoDeInteresse_TipoArea.retangulo:
        final b = ponto.retangulo;
        final w2 = b.comprimento / 2.0;
        final h2 = b.largura / 2.0;
        final angle = (b.anguloGrausX100 / 100.0) * math.pi / 180.0;
        final corners = <Offset>[
          Offset(-w2, -h2),
          Offset(w2, -h2),
          Offset(w2, h2),
          Offset(-w2, h2),
        ];
        for (final corner in corners) {
          final rotatedX =
              b.x + corner.dx * math.cos(angle) - corner.dy * math.sin(angle);
          final rotatedY =
              b.y + corner.dx * math.sin(angle) + corner.dy * math.cos(angle);
          polygon.add(Offset(rotatedX, rotatedY));
        }
        minX = polygon.map((p) => p.dx).reduce(math.min);
        maxX = polygon.map((p) => p.dx).reduce(math.max);
        minY = polygon.map((p) => p.dy).reduce(math.min);
        maxY = polygon.map((p) => p.dy).reduce(math.max);

      case Mapa_PontoDeInteresse_TipoArea.poligono:
        final al = ponto.poligono;
        if (al.coordenadas.length < 2) return null;
        for (var i = 0; i < al.coordenadas.length; i += 2) {
          polygon.add(
            Offset(
              al.coordenadas[i].toDouble(),
              al.coordenadas[i + 1].toDouble(),
            ),
          );
        }
        minX = polygon.map((p) => p.dx).reduce(math.min);
        maxX = polygon.map((p) => p.dx).reduce(math.max);
        minY = polygon.map((p) => p.dy).reduce(math.min);
        maxY = polygon.map((p) => p.dy).reduce(math.max);

      case Mapa_PontoDeInteresse_TipoArea.linha:
        final linha = ponto.linha;
        if (linha.hasCompilado() && linha.compilado.caminhoSvg.isNotEmpty) {
          final comp = linha.compilado;
          final caminho = ConstrutorCaminhoTrajeto.obterCaminho(
            chaveCache: chaveCache,
            caminhoSvg: comp.caminhoSvg,
            estilo: linha.estilo,
          );
          polygon = ConstrutorCaminhoTrajeto.amostrarSegmentos(caminho);
          final pathBounds = caminho.getBounds();
          var calcMinX = pathBounds.left;
          var calcMaxX = pathBounds.right;
          var calcMinY = pathBounds.top;
          var calcMaxY = pathBounds.bottom;

          if (comp.hasCaixaDelimitadora()) {
            final caixa = comp.caixaDelimitadora;
            final w2 = caixa.comprimento / 2.0;
            final h2 = caixa.largura / 2.0;
            calcMinX = math.min(calcMinX, caixa.x - w2);
            calcMaxX = math.max(calcMaxX, caixa.x + w2);
            calcMinY = math.min(calcMinY, caixa.y - h2);
            calcMaxY = math.max(calcMaxY, caixa.y + h2);
          }
          minX = calcMinX;
          maxX = calcMaxX;
          minY = calcMinY;
          maxY = calcMaxY;
        } else if (linha.hasConteudo() && linha.conteudo.nos.isNotEmpty) {
          for (final no in linha.conteudo.nos) {
            polygon.add(Offset(no.x.toDouble(), no.y.toDouble()));
          }
          minX = polygon.map((p) => p.dx).reduce(math.min);
          maxX = polygon.map((p) => p.dx).reduce(math.max);
          minY = polygon.map((p) => p.dy).reduce(math.min);
          maxY = polygon.map((p) => p.dy).reduce(math.max);
        } else {
          return null;
        }

      default:
        return null;
    }

    return AreaInfo(
      polygon: polygon,
      bounds: Rect.fromLTRB(minX, minY, maxX, maxY),
    );
  }
}

/// Calculadora geométrica pura das matrizes de câmera (`Matrix4`) para enquadramento
/// monotônico/adaptativo de POIs e alternância de zoom via duplo toque no `MapaInterativoPage`.
abstract final class CalculadoraCameraMapaInterativo {
  /// Calcula a matriz alvo para enquadrar [pontos] na área útil da tela acima do cartão flutuante.
  static Matrix4? calcularMatrizFocoPontos({
    required Mapa mapa,
    required List<Mapa_PontoDeInteresse> pontos,
    required Size childSize,
    required Size viewportSize,
    required double escalaAtual,
    required bool usuarioAjustouZoomManualmente,
    Mapa_Referencia? ref,
    ResolvedDataset? referenciaResolvida,
  }) {
    if (pontos.isEmpty || mapa.larguraMapa == 0 || mapa.alturaMapa == 0) {
      return null;
    }

    var minX = double.infinity;
    var minY = double.infinity;
    var maxX = double.negativeInfinity;
    var maxY = double.negativeInfinity;

    for (final p in pontos) {
      final chaveCanonica = '${mapa.caminhoImagemMapa}#${p.uid}';
      final areaInfo = AreaHelper.getAreaInfo(p, chaveCache: chaveCanonica);
      if (areaInfo != null) {
        if (areaInfo.bounds.left < minX) minX = areaInfo.bounds.left;
        if (areaInfo.bounds.top < minY) minY = areaInfo.bounds.top;
        if (areaInfo.bounds.right > maxX) maxX = areaInfo.bounds.right;
        if (areaInfo.bounds.bottom > maxY) maxY = areaInfo.bounds.bottom;
      }
    }

    if (minX == double.infinity) return null;

    final relMinX = minX / mapa.larguraMapa;
    final relMinY = minY / mapa.alturaMapa;
    final relMaxX = maxX / mapa.larguraMapa;
    final relMaxY = maxY / mapa.alturaMapa;
    final relCenterX = relMinX + (relMaxX - relMinX) / 2;
    final relCenterY = relMinY + (relMaxY - relMinY) / 2;
    final boxWidthRel = relMaxX - relMinX;
    final boxHeightRel = relMaxY - relMinY;

    final maiorDimensaoMarcadorDp = math.max(
      boxWidthRel * childSize.width,
      boxHeightRel * childSize.height,
    );
    const tamanhoConfortavelAlvoDp = 20.0;
    var escalaAlvoPadrao = maiorDimensaoMarcadorDp > 0
        ? (tamanhoConfortavelAlvoDp / maiorDimensaoMarcadorDp).clamp(2.5, 10.0)
        : 2.5;

    final hasMultiplePoints = pontos.length > 1;
    final hasLinha = pontos.any(
      (p) => p.whichTipoArea() == Mapa_PontoDeInteresse_TipoArea.linha,
    );
    double targetScale;

    if (ref != null && ref.hasAjusteDeCamera() && ref.ajusteDeCamera.hasZoom()) {
      escalaAlvoPadrao = ref.ajusteDeCamera.zoom;
      targetScale = math.max(escalaAtual, escalaAlvoPadrao);
    } else if ((hasMultiplePoints || hasLinha) &&
        (boxWidthRel > 0 || boxHeightRel > 0)) {
      final scaleX = (viewportSize.width * 0.85) / (boxWidthRel * childSize.width);
      final scaleY = (viewportSize.height * 0.55) / (boxHeightRel * childSize.height);
      if (scaleX.isFinite && scaleY.isFinite) {
        final calculatedScale = math.min(scaleX, scaleY);
        targetScale = math.min(math.max(calculatedScale, 1.0), 2.5);
      } else {
        targetScale = math.max(escalaAtual, escalaAlvoPadrao);
      }
    } else if (usuarioAjustouZoomManualmente) {
      targetScale = escalaAtual;
    } else {
      targetScale = math.max(escalaAtual, escalaAlvoPadrao);
    }

    final actualMarkerX =
        (relCenterX * childSize.width) +
        (viewportSize.width - childSize.width) / 2;
    final actualMarkerY =
        (relCenterY * childSize.height) +
        (viewportSize.height - childSize.height) / 2;

    var visualCenterY = viewportSize.height * 0.35;
    if (pontos.length == 1 &&
        !hasLinha &&
        ref != null &&
        referenciaResolvida?.escalada != null) {
      final pontosUids = ref.pontosUids;
      final hasInicio = pontosUids.isNotEmpty && pontosUids[0].isNotEmpty;
      final hasMeio = pontosUids.length > 1 && pontosUids[1].isNotEmpty;
      final hasFim = pontosUids.length > 2 && pontosUids[2].isNotEmpty;

      if (hasInicio && !hasMeio && !hasFim) {
        visualCenterY = viewportSize.height * 0.60;
      } else if (!hasInicio && hasMeio && !hasFim) {
        visualCenterY = viewportSize.height * 0.35;
      } else if (!hasInicio && !hasMeio && hasFim) {
        visualCenterY = viewportSize.height * 0.15;
      }
    }

    final targetX = (viewportSize.width / 2) - (actualMarkerX * targetScale);
    final targetY = visualCenterY - (actualMarkerY * targetScale);

    return Matrix4.identity()
      ..translateByDouble(targetX, targetY, 0.0, 1.0)
      ..scaleByDouble(targetScale, targetScale, 1.0, 1.0);
  }

  /// Calcula a matriz alvo e o novo estado de ajuste manual ao executar duplo toque em [posicaoLocal].
  static ({Matrix4 matrizAlvo, bool ajustouManualmente})
  calcularDuploToque({
    required Matrix4 matrizAtual,
    required Offset posicaoLocal,
    required Size viewportSize,
  }) {
    final escalaAtual = matrizAtual.getMaxScaleOnAxis();
    if (escalaAtual > 1.8) {
      return (matrizAlvo: Matrix4.identity(), ajustouManualmente: false);
    }

    const escalaAlvo = 3.5;
    final pontoNoConteudo = MatrixUtils.transformPoint(
      Matrix4.inverted(matrizAtual),
      posicaoLocal,
    );
    final targetX = (viewportSize.width / 2) - (pontoNoConteudo.dx * escalaAlvo);
    final targetY = (viewportSize.height / 2) - (pontoNoConteudo.dy * escalaAlvo);
    final matriz = Matrix4.identity()
      ..translateByDouble(targetX, targetY, 0.0, 1.0)
      ..scaleByDouble(escalaAlvo, escalaAlvo, 1.0, 1.0);
    return (matrizAlvo: matriz, ajustouManualmente: true);
  }
}
