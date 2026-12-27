// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/widgets/mapa_interativo/pintor_marcador_mapa.dart';

void main() {
  test('MarkerPainter desenha áreas fechadas, linhas vetoriais com marcadores compilados e avalia hitTest adaptativo', () {
    final linha = LinhaTrajeto(
      espessura: 4,
      compilado: DadosCompiladosLinha(
        caminhoSvg: 'M 10 10 L 90 90',
        marcadores: [
          MarcadorCompilado(
            x: 10,
            y: 10,
            raio: 15,
            rotulo: '1',
            tipo: NoTrajeto_TipoNo.CIRCULO_IDENTIFICADOR,
          ),
          MarcadorCompilado(
            x: 30,
            y: 30,
            anguloGrausX100: 4500,
            tipo: NoTrajeto_TipoNo.SETA_DIRECIONAL,
          ),
          MarcadorCompilado(
            x: 50,
            y: 50,
            tipo: NoTrajeto_TipoNo.PROTECAO_FIXA,
          ),
          MarcadorCompilado(
            x: 70,
            y: 70,
            tipo: NoTrajeto_TipoNo.TOP_PARADA,
          ),
          MarcadorCompilado(
            x: 80,
            y: 80,
            tipo: NoTrajeto_TipoNo.CRUX,
          ),
        ],
      ),
    );
    final poligonoLinha = const <Offset>[Offset(10, 10), Offset(90, 90)];
    const constraints = BoxConstraints(maxWidth: 100, maxHeight: 100);

    final pintorLinhaSel = MarkerPainter(
      polygon: poligonoLinha,
      minX: 0,
      minY: 0,
      mapWidth: 100,
      mapHeight: 100,
      constraints: constraints,
      isSelected: true,
      padding: 4,
      isLinha: true,
      linha: linha,
      corHex: '#FFD600',
    );
    final pintorLinhaPulso = MarkerPainter(
      polygon: poligonoLinha,
      minX: 0,
      minY: 0,
      mapWidth: 100,
      mapHeight: 100,
      constraints: constraints,
      isSelected: false,
      highlightIntensity: 0.7,
      padding: 4,
      isLinha: true,
      linha: linha,
    );

    final gravador = PictureRecorder();
    final canvas = Canvas(gravador);
    pintorLinhaSel.paint(canvas, const Size(108, 108));
    pintorLinhaPulso.paint(canvas, const Size(108, 108));

    expect(pintorLinhaSel.hitTest(const Offset(14, 14)), isTrue);
    expect(pintorLinhaSel.hitTest(const Offset(54, 54)), isTrue);
    expect(pintorLinhaSel.hitTest(const Offset(5, 95)), isFalse);
    expect(pintorLinhaSel.shouldRepaint(pintorLinhaPulso), isTrue);

    final poligonoArea = const <Offset>[
      Offset(20, 20),
      Offset(60, 20),
      Offset(60, 60),
      Offset(20, 60),
    ];
    final pintorAreaSel = MarkerPainter(
      polygon: poligonoArea,
      minX: 20,
      minY: 20,
      mapWidth: 100,
      mapHeight: 100,
      constraints: constraints,
      isSelected: true,
      padding: 4,
    );
    final pintorAreaPulso = MarkerPainter(
      polygon: poligonoArea,
      minX: 20,
      minY: 20,
      mapWidth: 100,
      mapHeight: 100,
      constraints: constraints,
      isSelected: false,
      highlightIntensity: 0.5,
      padding: 4,
    );
    pintorAreaSel.paint(canvas, const Size(48, 48));
    pintorAreaPulso.paint(canvas, const Size(48, 48));
    gravador.endRecording();

    expect(pintorAreaSel.hitTest(const Offset(24, 24)), isTrue);
    expect(pintorAreaSel.hitTest(const Offset(1, 24)), isTrue);
    expect(pintorAreaSel.hitTest(const Offset(95, 95)), isFalse);
  });
}
