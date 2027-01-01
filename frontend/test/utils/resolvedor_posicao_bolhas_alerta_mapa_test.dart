// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/utils/resolvedor_posicao_bolhas_alerta_mapa.dart';

void main() {
  group('ResolvedorPosicaoBolhasAlertaMapa', () {
    EntradaBolhaAlertaMapa criarEntrada({
      required String id,
      required double x,
      required double y,
      String? obstaculoProprioId,
    }) {
      return EntradaBolhaAlertaMapa(
        id: id,
        ancoraX: x,
        ancoraY: y,
        larguraBolha: 22.0,
        alturaBolha: 22.0,
        larguraToque: 44.0,
        alturaToque: 40.0,
        deslocamentoBaseX: 5.0,
        deslocamentoBaseY: 10.0,
        obstaculoProprioId: obstaculoProprioId,
      );
    }

    test(
      'posiciona no quadrante superior-direito (cauda inferior-esquerda) quando o mapa está livre',
      () {
        final resultados = ResolvedorPosicaoBolhasAlertaMapa.resolver(
          entradas: [criarEntrada(id: 'via1', x: 200, y: 200)],
          tamanhoCanvas: const Size(400, 400),
          obstaculos: const [],
        );

        expect(resultados, hasLength(1));
        final pos = resultados.single;
        expect(pos.orientacaoCauda, OrientacaoCaudaBolhaAlerta.inferiorEsquerda);
        expect(pos.pontaCauda.dx, closeTo(205.0, 0.01));
        expect(pos.pontaCauda.dy, closeTo(190.0, 0.01));
        expect(pos.retanguloToque.width, greaterThanOrEqualTo(44.0));
        expect(pos.retanguloToque.height, greaterThanOrEqualTo(40.0));
        expect(pos.retanguloToque.contains(pos.retanguloBolha.center), isTrue);
      },
    );

    test(
      'desvia automaticamente de um ponto vizinho no quadrante NE sem sobrepor o vizinho',
      () {
        final obstaculoVizinho = ObstaculoMapaCanvas(
          id: 'poi_vizinho',
          retangulo: Rect.fromCenter(
            center: const Offset(216, 178),
            width: 22,
            height: 22,
          ),
        );

        final resultados = ResolvedorPosicaoBolhasAlertaMapa.resolver(
          entradas: [
            criarEntrada(
              id: 'via1',
              x: 200,
              y: 200,
              obstaculoProprioId: 'poi_via1',
            ),
          ],
          tamanhoCanvas: const Size(400, 400),
          obstaculos: [
            ObstaculoMapaCanvas(
              id: 'poi_via1',
              retangulo: Rect.fromCenter(
                center: const Offset(200, 200),
                width: 20,
                height: 20,
              ),
            ),
            obstaculoVizinho,
          ],
        );

        final pos = resultados.single;
        expect(
          pos.orientacaoCauda,
          isNot(OrientacaoCaudaBolhaAlerta.inferiorEsquerda),
        );
        expect(pos.retanguloBolha.overlaps(obstaculoVizinho.retangulo), isFalse);
        expect(
          pos.retanguloToque.contains(obstaculoVizinho.retangulo.center),
          isFalse,
        );
      },
    );

    test(
      'inverte quadrante perto das bordas superior e direita para manter a bolha dentro do canvas',
      () {
        final resultados = ResolvedorPosicaoBolhasAlertaMapa.resolver(
          entradas: [criarEntrada(id: 'canto_sup_dir', x: 390, y: 12)],
          tamanhoCanvas: const Size(400, 400),
          obstaculos: const [],
        );

        final pos = resultados.single;
        expect(pos.orientacaoCauda, OrientacaoCaudaBolhaAlerta.superiorDireita);
        expect(pos.retanguloBolha.right, lessThanOrEqualTo(400.0));
        expect(pos.retanguloBolha.top, greaterThanOrEqualTo(0.0));
        expect(pos.retanguloToque.right, lessThanOrEqualTo(400.0));
        expect(pos.retanguloToque.top, greaterThanOrEqualTo(0.0));
      },
    );

    test(
      'separa duas bolhas de vias adjacentes para que nem os desenhos nem os centros se sobreponham',
      () {
        final resultados = ResolvedorPosicaoBolhasAlertaMapa.resolver(
          entradas: [
            criarEntrada(id: 'via_esq', x: 196, y: 200),
            criarEntrada(id: 'via_dir', x: 208, y: 200),
          ],
          tamanhoCanvas: const Size(400, 400),
          obstaculos: const [],
        );

        expect(resultados, hasLength(2));
        expect(
          resultados[0].retanguloBolha.overlaps(resultados[1].retanguloBolha),
          isFalse,
        );
        expect(
          resultados[0].orientacaoCauda,
          isNot(equals(resultados[1].orientacaoCauda)),
        );
      },
    );

    test(
      'utiliza anel radial externo quando os 4 quadrantes imediatos estão cercados por obstáculos',
      () {
        final obstaculosProximos = [
          ObstaculoMapaCanvas(
            id: 'ne',
            retangulo: Rect.fromCenter(center: const Offset(214, 180), width: 18, height: 18),
          ),
          ObstaculoMapaCanvas(
            id: 'nw',
            retangulo: Rect.fromCenter(center: const Offset(186, 180), width: 18, height: 18),
          ),
          ObstaculoMapaCanvas(
            id: 'se',
            retangulo: Rect.fromCenter(center: const Offset(214, 220), width: 18, height: 18),
          ),
          ObstaculoMapaCanvas(
            id: 'sw',
            retangulo: Rect.fromCenter(center: const Offset(186, 220), width: 18, height: 18),
          ),
        ];

        final resultados = ResolvedorPosicaoBolhasAlertaMapa.resolver(
          entradas: [criarEntrada(id: 'cercada', x: 200, y: 200)],
          tamanhoCanvas: const Size(400, 400),
          obstaculos: obstaculosProximos,
        );

        final pos = resultados.single;
        final distanciaPonta = (pos.pontaCauda - const Offset(200, 200)).distance;
        expect(distanciaPonta, greaterThan(15.0));
        for (final obs in obstaculosProximos) {
          expect(pos.retanguloBolha.overlaps(obs.retangulo), isFalse);
        }
      },
    );

    test(
      'recorta o excedente do alvo de toque quando obstáculos cercam o halo externo sem reduzir o corpo visual',
      () {
        // Bolha em NE teria rectBolha ~ [199.7..221.7] x [168..190] e halo até [195.3..239.3] x [153.6..193.6]
        final obstaculosNoHalo = [
          ObstaculoMapaCanvas(
            id: 'dir',
            retangulo: Rect.fromCenter(center: const Offset(232, 179), width: 10, height: 10),
          ),
          ObstaculoMapaCanvas(
            id: 'esq',
            retangulo: Rect.fromCenter(center: const Offset(197, 179), width: 4, height: 4),
          ),
          ObstaculoMapaCanvas(
            id: 'topo',
            retangulo: Rect.fromCenter(center: const Offset(210, 158), width: 8, height: 8),
          ),
          ObstaculoMapaCanvas(
            id: 'base',
            retangulo: Rect.fromCenter(center: const Offset(210, 192), width: 4, height: 4),
          ),
        ];

        final resultados = ResolvedorPosicaoBolhasAlertaMapa.resolver(
          entradas: [criarEntrada(id: 'halo', x: 200, y: 200)],
          tamanhoCanvas: const Size(400, 400),
          obstaculos: obstaculosNoHalo,
        );

        final pos = resultados.single;
        expect(pos.retanguloToque.width, greaterThanOrEqualTo(pos.retanguloBolha.width));
        expect(pos.retanguloToque.height, greaterThanOrEqualTo(pos.retanguloBolha.height));
        for (final obs in obstaculosNoHalo) {
          expect(pos.retanguloToque.contains(obs.retangulo.center), isFalse);
        }
      },
    );

    test('retorna lista vazia quando entradas está vazia ou canvas é inválido', () {
      expect(
        ResolvedorPosicaoBolhasAlertaMapa.resolver(
          entradas: const [],
          tamanhoCanvas: const Size(400, 400),
          obstaculos: const [],
        ),
        isEmpty,
      );
      expect(
        ResolvedorPosicaoBolhasAlertaMapa.resolver(
          entradas: [criarEntrada(id: 'via1', x: 100, y: 100)],
          tamanhoCanvas: Size.zero,
          obstaculos: const [],
        ),
        isEmpty,
      );
    });
  });
}
