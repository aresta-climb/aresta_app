// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/modelos_relevo_topografico.dart';
import 'package:frontend/widgets/explorar/controlador_camera_globo.dart';
import 'package:frontend/widgets/explorar/malha_relevo_lod.dart';
import 'package:frontend/widgets/explorar/pintor_curvas_nivel_globo.dart';
import 'package:frontend/widgets/explorar/pintor_terreno_vetores_globo.dart';

Future<Uint8List> _renderizarTerrenoComCurvas({
  required ControladorCameraGlobo ctrl,
  required List<PicoRelevoReferencia> picos,
  required MalhaGeograficaGlobo malha,
  double fatorMonocromatico = 1.0,
}) async {
  const size = ui.Size(280, 280);
  final gravador = ui.PictureRecorder();
  final canvas = ui.Canvas(gravador);
  PintorTerrenoVetoresGlobo.desenharTerrenoDetalhadoContinuo(
    canvas: canvas,
    size: size,
    controlador: ctrl,
    dadosMalha: malha,
    picosReferencia: picos,
    opacidadeBase: 1.0,
    fatorMonocromatico: fatorMonocromatico,
  );
  final pic = gravador.endRecording();
  final img = await pic.toImage(280, 280);
  final bytes = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
  pic.dispose();
  img.dispose();
  return bytes!.buffer.asUint8List();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const malhaTerra = MalhaGeograficaGlobo(
    continentes: [
      PoligonoGeografico(
        id: 'america_sul',
        verticesLonLat: [
          ui.Offset(-48.0, -24.0),
          ui.Offset(-40.0, -24.0),
          ui.Offset(-40.0, -16.0),
          ui.Offset(-48.0, -16.0),
        ],
      ),
    ],
    brasil: [
      ui.Offset(-48.0, -24.0),
      ui.Offset(-40.0, -24.0),
      ui.Offset(-40.0, -16.0),
      ui.Offset(-48.0, -16.0),
    ],
    estados: [],
  );

  const picosSemDem = <PicoRelevoReferencia>[
    PicoRelevoReferencia(
      id: 'sem_dem',
      latitude: -20.07,
      longitude: -44.32,
      altitudeBaseMetros: 960,
      altitudePicoMetros: 1460,
    ),
  ];

  const picos = <PicoRelevoReferencia>[
    PicoRelevoReferencia(
      id: 'igarape',
      latitude: -20.07,
      longitude: -44.32,
      altitudeBaseMetros: 360,
      altitudePicoMetros: 1460,
      dimensaoGradeDem: 4,
      raioGradeDemGraus: 0.045,
      gradeDemMetros: [
        360, 480, 560, 420,
        520, 920, 1180, 640,
        580, 1240, 1460, 720,
        390, 610, 690, 440,
      ],
    ),
    PicoRelevoReferencia(
      id: 'distante',
      latitude: -16.50,
      longitude: -41.20,
      altitudeBaseMetros: 600,
      altitudePicoMetros: 1050,
    ),
  ];

  group('PintorCurvasNivelGlobo', () {
    test('renderiza terreno terrestre plano e sem curvas sintéticas quando !temGradeDemReal e desenha 3 gerações reais quando há grade DEM', () async {
      final ctrl = ControladorCameraGlobo(
        latitudeInicial: -20.07,
        longitudeInicial: -44.32,
        lodInicial: 3.40,
      );
      addTearDown(ctrl.dispose);

      // Sem grade DEM real: terreno terrestre permanece plano (luminância uniforme, zero curvas sintéticas "400 m"/"600 m")
      final qPlanoSemDem = await _renderizarTerrenoComCurvas(
        ctrl: ctrl,
        picos: picosSemDem,
        malha: malhaTerra,
      );
      var minPlano = 255;
      var maxPlano = 0;
      for (var i = 0; i < qPlanoSemDem.length; i += 4) {
        if (qPlanoSemDem[i + 3] < 200) continue;
        final lum = (qPlanoSemDem[i] + qPlanoSemDem[i + 1] + qPlanoSemDem[i + 2]) ~/ 3;
        if (lum < minPlano) minPlano = lum;
        if (lum > maxPlano) maxPlano = lum;
      }
      expect(maxPlano - minPlano, lessThanOrEqualTo(6));

      ctrl.definirLod(1.40);

      // Em LOD < 1.92 não desenha isolinhas
      final gravadorVazio = ui.PictureRecorder();
      PintorCurvasNivelGlobo.desenharCurvasETopografiaProxima(
        canvas: ui.Canvas(gravadorVazio),
        size: const ui.Size(200, 200),
        controlador: ctrl,
        picosReferencia: picos,
        opacidadeTerreno: 1.0,
        fatorMonocromatico: 1.0,
      );
      gravadorVazio.endRecording().dispose();

      // Exercita as 3 faixas aditivas de curvas sólidas (400 m em LOD 2.95, +200 m em LOD 3.40 e +100 m em LOD 4.20)
      ctrl.definirLod(2.95);
      final qMedio = await _renderizarTerrenoComCurvas(
        ctrl: ctrl,
        picos: picos,
        malha: malhaTerra,
      );

      ctrl.definirLod(3.40);
      final qProximo = await _renderizarTerrenoComCurvas(
        ctrl: ctrl,
        picos: picos,
        malha: malhaTerra,
      );

      ctrl.definirLod(4.20);
      ctrl.definirElevacaoReferenciaCamera(960.0);
      final qMaximo = await _renderizarTerrenoComCurvas(
        ctrl: ctrl,
        picos: picos,
        malha: malhaTerra,
      );

      expect(qMedio.any((b) => b > 0), isTrue);
      expect(qProximo, isNot(equals(qMedio)));
      expect(qMaximo, isNot(equals(qProximo)));

      // No zoom máximo (LOD 4.20), verifica que não há vazio preto uniforme (há contraste real de curvas/relevo)
      var minLum = 255;
      var maxLum = 0;
      for (var i = 0; i < qMaximo.length; i += 4) {
        if (qMaximo[i + 3] < 200) continue;
        final lum = (qMaximo[i] + qMaximo[i + 1] + qMaximo[i + 2]) ~/ 3;
        if (lum < minLum) minLum = lum;
        if (lum > maxLum) maxLum = lum;
      }
      expect(maxLum - minLum, greaterThan(35));
    });

    test('desenha segmentos retos de 2 vértices e etiquetas de cota mestra (comum e escarpa) em tela móvel', () async {
      final ctrl = ControladorCameraGlobo(
        latitudeInicial: -20.07,
        longitudeInicial: -44.32,
        lodInicial: 3.80,
      );
      addTearDown(ctrl.dispose);

      const size = ui.Size(412, 820);
      final curvasSinteticas = ConjuntoCurvasNivelMundo(
        chaveBloco: 1,
        nivelDetalhe: 2,
        versaoDadosElevacao: 1,
        curvas: const [
          CurvaNivelMundo(
            cotaMetros: 800,
            ehMestra: true,
            geracaoDetalhe: 0,
            ehEscarpaPico: false,
            verticesLonLat: [
              ui.Offset(-44.34, -20.07),
              ui.Offset(-44.30, -20.07),
            ],
            ancoraRotuloLonLat: ui.Offset(-44.32, -20.07),
          ),
          CurvaNivelMundo(
            cotaMetros: 1200,
            ehMestra: true,
            geracaoDetalhe: 0,
            ehEscarpaPico: true,
            verticesLonLat: [
              ui.Offset(-44.34, -20.02),
              ui.Offset(-44.32, -20.015),
              ui.Offset(-44.30, -20.02),
            ],
            ancoraRotuloLonLat: ui.Offset(-44.32, -20.015),
          ),
          CurvaNivelMundo(
            cotaMetros: 1000,
            ehMestra: false,
            geracaoDetalhe: 1,
            ehEscarpaPico: false,
            verticesLonLat: [
              ui.Offset(-44.34, -20.12),
              ui.Offset(-44.30, -20.12),
            ],
            ancoraRotuloLonLat: ui.Offset(-44.32, -20.12),
          ),
        ],
      );

      final gravador = ui.PictureRecorder();
      PintorCurvasNivelGlobo.desenharCurvasETopografiaProxima(
        canvas: ui.Canvas(gravador),
        size: size,
        controlador: ctrl,
        picosReferencia: picos,
        opacidadeTerreno: 1.0,
        fatorMonocromatico: 1.0,
        curvasMundo: curvasSinteticas,
      );
      final pic = gravador.endRecording();
      final img = await pic.toImage(size.width.toInt(), size.height.toInt());
      final bytes = (await img.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      ))!.buffer.asUint8List();
      pic.dispose();
      img.dispose();

      // Verifica que curvas e etiquetas de cota pintaram pixels visíveis sobre o canvas
      var pixelsOpacos = 0;
      for (var i = 3; i < bytes.length; i += 4) {
        if (bytes[i] > 40) pixelsOpacos++;
      }
      expect(pixelsOpacos, greaterThan(200));
    });
  });
}
