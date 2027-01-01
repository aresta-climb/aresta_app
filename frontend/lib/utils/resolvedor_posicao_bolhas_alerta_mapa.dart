// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/foundation.dart';

/// Orientação da cauda do balão de alerta indicando em qual quadrante o corpo
/// da bolha se projeta em relação à âncora no mapa.
enum OrientacaoCaudaBolhaAlerta {
  /// Corpo acima e à direita da âncora (NE); ponta da cauda embaixo à esquerda.
  inferiorEsquerda,

  /// Corpo acima e à esquerda da âncora (NW); ponta da cauda embaixo à direita.
  inferiorDireita,

  /// Corpo abaixo e à direita da âncora (SE); ponta da cauda em cima à esquerda.
  superiorEsquerda,

  /// Corpo abaixo e à esquerda da âncora (SW); ponta da cauda em cima à direita.
  superiorDireita;

  /// Indica se a cauda fica do lado esquerdo da bolha (corpo projetado para a direita).
  bool get caudaNaEsquerda =>
      this == OrientacaoCaudaBolhaAlerta.inferiorEsquerda ||
      this == OrientacaoCaudaBolhaAlerta.superiorEsquerda;

  /// Indica se a cauda fica na base inferior da bolha (corpo projetado para cima).
  bool get caudaEmBaixo =>
      this == OrientacaoCaudaBolhaAlerta.inferiorEsquerda ||
      this == OrientacaoCaudaBolhaAlerta.inferiorDireita;
}

/// Obstáculo retangular em coordenadas do canvas representando outro ponto de interesse,
/// marcador ou nó de traçado no mapa que a bolha de alerta deve evitar sobrepor.
@immutable
class ObstaculoMapaCanvas {
  /// Identificador do ponto de interesse associado (usado para ignorar o polígono pai da própria âncora).
  final String id;

  /// Caixa delimitadora do obstáculo em pixels lógicos do canvas.
  final Rect retangulo;

  /// Cria uma instância constante de [ObstaculoMapaCanvas].
  const ObstaculoMapaCanvas({required this.id, required this.retangulo});
}

/// Entrada geométrica de uma bolha de alerta a ser posicionada no canvas do mapa.
@immutable
class EntradaBolhaAlertaMapa {
  /// Identificador estável da bolha.
  final String id;

  /// Coordenada horizontal da âncora no canvas.
  final double ancoraX;

  /// Coordenada vertical da âncora no canvas.
  final double ancoraY;

  /// Largura visual estimada da bolha no espaço do canvas.
  final double larguraBolha;

  /// Altura visual estimada da bolha no espaço do canvas.
  final double alturaBolha;

  /// Largura desejada da área clicável no espaço do canvas.
  final double larguraToque;

  /// Altura desejada da área clicável no espaço do canvas.
  final double alturaToque;

  /// Deslocamento horizontal base entre o centro da âncora e a ponta da cauda no canvas.
  final double deslocamentoBaseX;

  /// Deslocamento vertical base entre o centro da âncora e a ponta da cauda no canvas.
  final double deslocamentoBaseY;

  /// UID opcional do ponto de interesse dono desta bolha para evitar penalizar sua própria região ampla.
  final String? obstaculoProprioId;

  /// Cria uma instância constante de [EntradaBolhaAlertaMapa].
  const EntradaBolhaAlertaMapa({
    required this.id,
    required this.ancoraX,
    required this.ancoraY,
    required this.larguraBolha,
    required this.alturaBolha,
    required this.larguraToque,
    required this.alturaToque,
    required this.deslocamentoBaseX,
    required this.deslocamentoBaseY,
    this.obstaculoProprioId,
  });
}

/// Resultado determinístico de posicionamento de uma bolha de alerta no canvas do mapa.
@immutable
class PosicionamentoBolhaAlertaMapa {
  /// Identificador correspondente à [EntradaBolhaAlertaMapa].
  final String id;

  /// Orientação da cauda selecionada para minimizar colisões.
  final OrientacaoCaudaBolhaAlerta orientacaoCauda;

  /// Coordenada exata da ponta da cauda no espaço do canvas.
  final Offset pontaCauda;

  /// Retângulo visual da bolha no espaço do canvas.
  final Rect retanguloBolha;

  /// Retângulo clicável direcional no espaço do canvas, expandido para fora da âncora
  /// sem roubar toques de pontos de interesse vizinhos.
  final Rect retanguloToque;

  /// Cria uma instância constante de [PosicionamentoBolhaAlertaMapa].
  const PosicionamentoBolhaAlertaMapa({
    required this.id,
    required this.orientacaoCauda,
    required this.pontaCauda,
    required this.retanguloBolha,
    required this.retanguloToque,
  });
}

/// Solucionador geométrico puro e determinístico para posicionamento de bolhas de alerta
/// em mapas interativos sem sobrepor vias vizinhas, bordas do croqui ou outras bolhas.
abstract final class ResolvedorPosicaoBolhasAlertaMapa {
  static const List<OrientacaoCaudaBolhaAlerta> _ordemQuadrantes = [
    OrientacaoCaudaBolhaAlerta.inferiorEsquerda,
    OrientacaoCaudaBolhaAlerta.inferiorDireita,
    OrientacaoCaudaBolhaAlerta.superiorEsquerda,
    OrientacaoCaudaBolhaAlerta.superiorDireita,
  ];

  static const List<double> _fatoresAneis = [1.0, 3.0];

  /// Resolve sequencialmente a melhor orientação e caixa de toque para cada entrada em [entradas],
  /// avaliando 8 candidatos radiais (4 quadrantes próximos + 4 afastados) contra os limites de
  /// [tamanhoCanvas], todos os [obstaculos] vizinhos e as bolhas já posicionadas.
  static List<PosicionamentoBolhaAlertaMapa> resolver({
    required List<EntradaBolhaAlertaMapa> entradas,
    required Size tamanhoCanvas,
    required List<ObstaculoMapaCanvas> obstaculos,
  }) {
    if (entradas.isEmpty ||
        tamanhoCanvas.width <= 0 ||
        tamanhoCanvas.height <= 0) {
      return const [];
    }

    final limitesCanvas = Offset.zero & tamanhoCanvas;
    final posicionadas = <PosicionamentoBolhaAlertaMapa>[];

    for (final entrada in entradas) {
      final obstaculosVizinhos = <Rect>[
        for (final obs in obstaculos)
          if (entrada.obstaculoProprioId == null ||
              obs.id != entrada.obstaculoProprioId)
            obs.retangulo,
      ];

      PosicionamentoBolhaAlertaMapa? melhorCandidato;
      var melhorCusto = double.infinity;

      for (var indiceAnel = 0; indiceAnel < _fatoresAneis.length; indiceAnel++) {
        final fatorAnel = _fatoresAneis[indiceAnel];
        for (
          var indiceQuad = 0;
          indiceQuad < _ordemQuadrantes.length;
          indiceQuad++
        ) {
          final orientacao = _ordemQuadrantes[indiceQuad];
          final candidato = _construirCandidato(
            entrada: entrada,
            orientacao: orientacao,
            fatorAnel: fatorAnel,
            limitesCanvas: limitesCanvas,
            obstaculosVizinhos: obstaculosVizinhos,
          );
          final custo = _calcularCusto(
            candidato: candidato,
            limitesCanvas: limitesCanvas,
            obstaculosVizinhos: obstaculosVizinhos,
            bolhasJaPosicionadas: posicionadas,
            penalidadeBase: indiceAnel * 40.0 + indiceQuad.toDouble(),
          );
          if (custo < melhorCusto) {
            melhorCusto = custo;
            melhorCandidato = candidato;
          }
        }
      }

      posicionadas.add(melhorCandidato!);
    }

    return List.unmodifiable(posicionadas);
  }

  static PosicionamentoBolhaAlertaMapa _construirCandidato({
    required EntradaBolhaAlertaMapa entrada,
    required OrientacaoCaudaBolhaAlerta orientacao,
    required double fatorAnel,
    required Rect limitesCanvas,
    required List<Rect> obstaculosVizinhos,
  }) {
    final sinalX = orientacao.caudaNaEsquerda ? 1.0 : -1.0;
    final sinalY = orientacao.caudaEmBaixo ? -1.0 : 1.0;
    final pontaX =
        entrada.ancoraX + sinalX * entrada.deslocamentoBaseX * fatorAnel;
    final pontaY =
        entrada.ancoraY + sinalY * entrada.deslocamentoBaseY * fatorAnel;

    final fracaoCaudaX = orientacao.caudaNaEsquerda ? 0.24 : 0.76;
    final esqBolha = pontaX - fracaoCaudaX * entrada.larguraBolha;
    final topoBolha = orientacao.caudaEmBaixo
        ? pontaY - entrada.alturaBolha
        : pontaY;
    final rectBolha = Rect.fromLTWH(
      esqBolha,
      topoBolha,
      entrada.larguraBolha,
      entrada.alturaBolha,
    );

    final extraLargura = math.max(
      0.0,
      entrada.larguraToque - entrada.larguraBolha,
    );
    final extraAltura = math.max(0.0, entrada.alturaToque - entrada.alturaBolha);

    // Expande a margem clicável majoritariamente para fora da âncora (80% para fora, 20% interno)
    var esqToque = orientacao.caudaNaEsquerda
        ? rectBolha.left - extraLargura * 0.20
        : rectBolha.left - extraLargura * 0.80;
    var dirToque = orientacao.caudaNaEsquerda
        ? rectBolha.right + extraLargura * 0.80
        : rectBolha.right + extraLargura * 0.20;
    var topoToque = orientacao.caudaEmBaixo
        ? rectBolha.top - extraAltura * 0.80
        : rectBolha.top - extraAltura * 0.20;
    var infToque = orientacao.caudaEmBaixo
        ? rectBolha.bottom + extraAltura * 0.20
        : rectBolha.bottom + extraAltura * 0.80;

    // Recorta apenas o excedente do alvo de toque caso invada o centro de um obstáculo vizinho,
    // preservando sempre o retângulo visual da bolha integralmente clicável.
    for (final obs in obstaculosVizinhos) {
      final centro = obs.center;
      if (centro.dx >= esqToque &&
          centro.dx <= dirToque &&
          centro.dy >= topoToque &&
          centro.dy <= infToque) {
        if (centro.dx > rectBolha.right) {
          dirToque = math.max(rectBolha.right, math.min(dirToque, obs.left));
        } else if (centro.dx < rectBolha.left) {
          esqToque = math.min(rectBolha.left, math.max(esqToque, obs.right));
        }
        if (centro.dy > rectBolha.bottom) {
          infToque = math.max(rectBolha.bottom, math.min(infToque, obs.top));
        } else if (centro.dy < rectBolha.top) {
          topoToque = math.min(rectBolha.top, math.max(topoToque, obs.bottom));
        }
      }
    }

    // Mantém o alvo de toque dentro dos limites visíveis do canvas sempre que a bolha couber nele.
    esqToque = math.min(rectBolha.left, math.max(limitesCanvas.left, esqToque));
    dirToque = math.max(
      rectBolha.right,
      math.min(limitesCanvas.right, dirToque),
    );
    topoToque = math.min(rectBolha.top, math.max(limitesCanvas.top, topoToque));
    infToque = math.max(
      rectBolha.bottom,
      math.min(limitesCanvas.bottom, infToque),
    );

    return PosicionamentoBolhaAlertaMapa(
      id: entrada.id,
      orientacaoCauda: orientacao,
      pontaCauda: Offset(pontaX, pontaY),
      retanguloBolha: rectBolha,
      retanguloToque: Rect.fromLTRB(esqToque, topoToque, dirToque, infToque),
    );
  }

  static double _calcularCusto({
    required PosicionamentoBolhaAlertaMapa candidato,
    required Rect limitesCanvas,
    required List<Rect> obstaculosVizinhos,
    required List<PosicionamentoBolhaAlertaMapa> bolhasJaPosicionadas,
    required double penalidadeBase,
  }) {
    var custo = penalidadeBase;
    final rectBolha = candidato.retanguloBolha;
    final rectToque = candidato.retanguloToque;

    final areaBolha = rectBolha.width * rectBolha.height;
    final areaDentroCanvas = _areaIntersecao(rectBolha, limitesCanvas);
    final areaForaCanvas = math.max(0.0, areaBolha - areaDentroCanvas);
    if (areaForaCanvas > 0.01) {
      custo += 10000.0 + areaForaCanvas * 200.0;
    }

    for (final colocada in bolhasJaPosicionadas) {
      final interVisual = _areaIntersecao(rectBolha, colocada.retanguloBolha);
      if (interVisual > 0.01) {
        custo += 5000.0 + interVisual * 120.0;
      }
      final interToque = _areaIntersecao(rectToque, colocada.retanguloToque);
      if (interToque > 0.01) {
        custo += 400.0 + interToque * 10.0;
      }
    }

    for (final obs in obstaculosVizinhos) {
      final interVisual = _areaIntersecao(rectBolha, obs);
      if (interVisual > 0.01) {
        custo += 1200.0 + interVisual * 40.0;
      }
      final interToque = _areaIntersecao(rectToque, obs);
      if (interToque > 0.01) {
        custo += 120.0 + interToque * 4.0;
      }
    }

    return custo;
  }

  static double _areaIntersecao(Rect a, Rect b) {
    final esq = math.max(a.left, b.left);
    final dir = math.min(a.right, b.right);
    if (dir <= esq) return 0.0;
    final topo = math.max(a.top, b.top);
    final inf = math.min(a.bottom, b.bottom);
    if (inf <= topo) return 0.0;
    return (dir - esq) * (inf - topo);
  }
}
