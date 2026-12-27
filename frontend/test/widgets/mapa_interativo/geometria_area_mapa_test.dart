// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/utils/consulta_dataset.dart';
import 'package:frontend/widgets/mapa_interativo/geometria_area_mapa.dart';

void main() {
  test(
    'AreaHelper.getAreaInfo projeta círculo, quadrado, retângulo rotacionado, polígono e linhas SVG/nós',
    () {
      final circulo = AreaHelper.getAreaInfo(
        Mapa_PontoDeInteresse(
          uid: 'c1',
          circulo: BoundingCirculo(x: 100, y: 100, raio: 20),
        ),
        chaveCache: 'c1',
      );
      expect(circulo, isNotNull);
      expect(circulo!.bounds, const Rect.fromLTRB(80, 80, 120, 120));

      final quadrado = AreaHelper.getAreaInfo(
        Mapa_PontoDeInteresse(
          uid: 'q1',
          quadrado: BoundingQuadrado(x: 50, y: 50, lado: 20),
        ),
        chaveCache: 'q1',
      );
      expect(quadrado!.bounds, const Rect.fromLTRB(40, 40, 60, 60));

      final ret = AreaHelper.getAreaInfo(
        Mapa_PontoDeInteresse(
          uid: 'r1',
          retangulo: BoundingRetangulo(
            x: 100,
            y: 100,
            comprimento: 40,
            largura: 20,
            anguloGrausX100: 9000,
          ),
        ),
        chaveCache: 'r1',
      );
      expect(ret!.polygon, hasLength(4));

      final poligono = AreaHelper.getAreaInfo(
        Mapa_PontoDeInteresse(
          uid: 'p1',
          poligono: BoundingPoligono(coordenadas: [10, 20, 30, 50, 60, 25]),
        ),
        chaveCache: 'p1',
      );
      expect(poligono!.bounds, const Rect.fromLTRB(10, 20, 60, 50));

      expect(
        AreaHelper.getAreaInfo(
          Mapa_PontoDeInteresse(
            uid: 'p_vazio',
            poligono: BoundingPoligono(),
          ),
          chaveCache: 'pv',
        ),
        isNull,
      );

      final linhaSvg = AreaHelper.getAreaInfo(
        Mapa_PontoDeInteresse(
          uid: 'l_svg',
          linha: LinhaTrajeto(
            compilado: DadosCompiladosLinha(
              caminhoSvg: 'M 10 10 L 90 90',
              caixaDelimitadora: BoundingRetangulo(
                x: 50,
                y: 50,
                comprimento: 100,
                largura: 100,
              ),
            ),
          ),
        ),
        chaveCache: 'l_svg',
      );
      expect(linhaSvg!.bounds.left, equals(0));

      final linhaNos = AreaHelper.getAreaInfo(
        Mapa_PontoDeInteresse(
          uid: 'l_nos',
          linha: LinhaTrajeto(
            conteudo: DadosConteudoLinha(
              nos: [NoTrajeto(x: 5, y: 10), NoTrajeto(x: 25, y: 40)],
            ),
          ),
        ),
        chaveCache: 'l_nos',
      );
      expect(linhaNos!.bounds, const Rect.fromLTRB(5, 10, 25, 40));

      expect(
        AreaHelper.getAreaInfo(
          Mapa_PontoDeInteresse(uid: 'l_vazia', linha: LinhaTrajeto()),
          chaveCache: 'lv',
        ),
        isNull,
      );
      expect(
        AreaHelper.getAreaInfo(
          Mapa_PontoDeInteresse(uid: 'sem_tipo'),
          chaveCache: 'st',
        ),
        isNull,
      );
    },
  );

  test(
    'CalculadoraCameraMapaInterativo calcula foco monotônico, múltiplos pontos, âncoras verticais e duplo toque',
    () {
      final pInicio = Mapa_PontoDeInteresse(
        uid: 'p1',
        circulo: BoundingCirculo(x: 500, y: 500, raio: 10),
      );
      final pFim = Mapa_PontoDeInteresse(
        uid: 'p2',
        circulo: BoundingCirculo(x: 500, y: 200, raio: 10),
      );
      final mapa = Mapa(
        caminhoImagemMapa: 'm.webp',
        larguraMapa: 1000,
        alturaMapa: 1000,
        pontosDeInteresse: [pInicio, pFim],
      );

      expect(
        CalculadoraCameraMapaInterativo.calcularMatrizFocoPontos(
          mapa: mapa,
          pontos: const [],
          childSize: const Size(400, 400),
          viewportSize: const Size(400, 800),
          escalaAtual: 1.0,
          usuarioAjustouZoomManualmente: false,
        ),
        isNull,
      );

      final refFim = Mapa_Referencia(pontosUids: ['', '', 'p2']);
      final resolvidoVia = ResolvedDataset(
        tipo: TipoEntidadeResolved.escalada,
        escalada: Escalada(viaEsportiva: ViaEsportiva(nome: 'Via 1')),
      );
      final mUnico = CalculadoraCameraMapaInterativo.calcularMatrizFocoPontos(
        mapa: mapa,
        pontos: [pFim],
        childSize: const Size(400, 400),
        viewportSize: const Size(400, 800),
        escalaAtual: 1.0,
        usuarioAjustouZoomManualmente: false,
        ref: refFim,
        referenciaResolvida: resolvidoVia,
      );
      expect(mUnico!.getMaxScaleOnAxis(), greaterThanOrEqualTo(2.5));

      final mMulti = CalculadoraCameraMapaInterativo.calcularMatrizFocoPontos(
        mapa: mapa,
        pontos: [pInicio, pFim],
        childSize: const Size(400, 400),
        viewportSize: const Size(400, 800),
        escalaAtual: 1.0,
        usuarioAjustouZoomManualmente: false,
      );
      expect(mMulti!.getMaxScaleOnAxis(), inInclusiveRange(1.0, 2.5));

      final linhaVertical = Mapa_PontoDeInteresse(
        uid: 'lv',
        linha: LinhaTrajeto(
          conteudo: DadosConteudoLinha(
            nos: [NoTrajeto(x: 50, y: 10), NoTrajeto(x: 50, y: 100)],
          ),
        ),
      );
      final mVertical =
          CalculadoraCameraMapaInterativo.calcularMatrizFocoPontos(
            mapa: mapa,
            pontos: [linhaVertical],
            childSize: const Size(400, 400),
            viewportSize: const Size(400, 800),
            escalaAtual: 1.0,
            usuarioAjustouZoomManualmente: false,
          );
      expect(mVertical!.getMaxScaleOnAxis(), greaterThanOrEqualTo(2.5));

      final refMeio = Mapa_Referencia(pontosUids: ['', 'p1']);
      final mMeio = CalculadoraCameraMapaInterativo.calcularMatrizFocoPontos(
        mapa: mapa,
        pontos: [pInicio],
        childSize: const Size(400, 400),
        viewportSize: const Size(400, 800),
        escalaAtual: 1.0,
        usuarioAjustouZoomManualmente: false,
        ref: refMeio,
        referenciaResolvida: resolvidoVia,
      );
      expect(mMeio, isNotNull);

      final zoomIn = CalculadoraCameraMapaInterativo.calcularDuploToque(
        matrizAtual: Matrix4.identity(),
        posicaoLocal: const Offset(200, 400),
        viewportSize: const Size(400, 800),
      );
      expect(zoomIn.ajustouManualmente, isTrue);
      expect(zoomIn.matrizAlvo.getMaxScaleOnAxis(), closeTo(3.5, 0.001));

      final zoomOut = CalculadoraCameraMapaInterativo.calcularDuploToque(
        matrizAtual: zoomIn.matrizAlvo,
        posicaoLocal: const Offset(200, 400),
        viewportSize: const Size(400, 800),
      );
      expect(zoomOut.ajustouManualmente, isFalse);
      expect(zoomOut.matrizAlvo.getMaxScaleOnAxis(), closeTo(1.0, 0.001));
    },
  );
}
