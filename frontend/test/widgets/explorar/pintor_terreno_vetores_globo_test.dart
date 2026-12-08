// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/widgets/explorar/controlador_camera_globo.dart';
import 'package:frontend/widgets/explorar/malha_relevo_lod.dart';
import 'package:frontend/widgets/explorar/pintor_terreno_vetores_globo.dart';

void main() {
  const malhaCompleta = MalhaGeograficaGlobo(
    continentes: [
      PoligonoGeografico(
        id: 'america_sul',
        verticesLonLat: [
          Offset(-48.0, -24.0),
          Offset(-40.0, -24.0),
          Offset(-40.0, -16.0),
          Offset(-48.0, -16.0),
        ],
      ),
    ],
    brasil: [
      Offset(-48.0, -24.0),
      Offset(-40.0, -24.0),
      Offset(-40.0, -16.0),
      Offset(-48.0, -16.0),
    ],
    estados: [],
    rodoviasProximas: [
      RodoviaRegionalMapa(
        ehPrincipal: true,
        codigo: 'BR-040',
        verticesLonLat: [
          Offset(-44.1, -20.2),
          Offset(-44.0, -20.0),
          Offset(-43.9, -19.8),
        ],
      ),
      RodoviaRegionalMapa(
        ehPrincipal: false,
        codigo: 'MG-secundaria',
        verticesLonLat: [
          Offset(-44.1, -20.1),
          Offset(-44.0, -20.0),
        ],
      ),
    ],
  );

  const picosVariados = <PicoRelevoReferencia>[
    PicoRelevoReferencia(
      id: 'baixo',
      latitude: -20.05,
      longitude: -44.05,
      altitudeBaseMetros: 200,
      altitudePicoMetros: 580,
    ),
    PicoRelevoReferencia(
      id: 'medio',
      latitude: -20.00,
      longitude: -44.00,
      altitudeBaseMetros: 700,
      altitudePicoMetros: 1200,
    ),
    PicoRelevoReferencia(
      id: 'alto',
      latitude: -19.96,
      longitude: -43.96,
      altitudeBaseMetros: 1250,
      altitudePicoMetros: 1850,
    ),
  ];

  group('PintorTerrenoVetoresGlobo', () {
    test('renderiza terreno contínuo hipsométrico em 3D e 2D e ignora lista vazia', () {
      final ctrl3D = ControladorCameraGlobo(
        latitudeInicial: -20.0,
        longitudeInicial: -44.0,
        lodInicial: 2.6,
      );
      final ctrl2D = ControladorCameraGlobo(
        latitudeInicial: -20.0,
        longitudeInicial: -44.0,
        lodInicial: 3.4,
        modo3DInicial: false,
      );
      addTearDown(() {
        ctrl3D.dispose();
        ctrl2D.dispose();
      });

      const tela = Size(400, 800);
      final gravador = PictureRecorder();
      final canvas = Canvas(gravador);

      PintorTerrenoVetoresGlobo.desenharTerrenoDetalhadoContinuo(
        canvas: canvas,
        size: tela,
        controlador: ctrl3D,
        dadosMalha: malhaCompleta,
        picosReferencia: const [],
        opacidadeBase: 1.0,
      );
      PintorTerrenoVetoresGlobo.desenharTerrenoDetalhadoContinuo(
        canvas: canvas,
        size: tela,
        controlador: ctrl3D,
        dadosMalha: malhaCompleta,
        picosReferencia: picosVariados,
        opacidadeBase: 0.95,
      );
      PintorTerrenoVetoresGlobo.desenharTerrenoDetalhadoContinuo(
        canvas: canvas,
        size: tela,
        controlador: ctrl2D,
        dadosMalha: malhaCompleta,
        picosReferencia: picosVariados,
        opacidadeBase: 1.0,
        fatorMonocromatico: 1.0,
      );

      final picture = gravador.endRecording();
      expect(picture, isNotNull);
      picture.dispose();
    });

    test('desenha grade esférica, micro-grade topográfica terrestre, polígonos e rodovias Bézier', () {
      final ctrlOrbital = ControladorCameraGlobo(lodInicial: 0.2);
      final ctrlLocal = ControladorCameraGlobo(
        latitudeInicial: -20.0,
        longitudeInicial: -44.0,
        lodInicial: 3.65,
      );
      addTearDown(() {
        ctrlOrbital.dispose();
        ctrlLocal.dispose();
      });

      const tela = Size(400, 800);
      final gravador = PictureRecorder();
      final canvas = Canvas(gravador);

      PintorTerrenoVetoresGlobo.desenharGradeEsferica(
        canvas: canvas,
        size: tela,
        controlador: ctrlOrbital,
        alfaGrade: 1.0,
      );
      PintorTerrenoVetoresGlobo.desenharPoligonoGeo(
        canvas: canvas,
        size: tela,
        controlador: ctrlOrbital,
        verticesLonLat: malhaCompleta.brasil,
        preenchimento: const Color(0xFF375540),
        borda: const Color(0x66BAE6FD),
      );
      PintorTerrenoVetoresGlobo.desenharMicroGradeTopograficaTerrestre(
        canvas: canvas,
        size: tela,
        controlador: ctrlLocal,
        dadosMalha: malhaCompleta,
        alfaBase: 0.8,
      );

      final picture = gravador.endRecording();
      expect(picture, isNotNull);
      picture.dispose();
    });

    test(
      'cobre 100% da tela sem truncar a metade norte (sem filtro azulado de oceano sobre MG/Bahia em zoom regional 3D)',
      () async {
        // Reproduz exatamente a câmera regional 3D sobre Minas Gerais (RJ -23° até Bahia -11°)
        const malhaBrasilInterior = MalhaGeograficaGlobo(
          continentes: [
            PoligonoGeografico(
              id: 'america_sul',
              verticesLonLat: [
                Offset(-60.0, -35.0),
                Offset(-35.0, -35.0),
                Offset(-35.0, -5.0),
                Offset(-60.0, -5.0),
              ],
            ),
          ],
          brasil: [
            Offset(-60.0, -35.0),
            Offset(-35.0, -35.0),
            Offset(-35.0, -5.0),
            Offset(-60.0, -5.0),
          ],
          estados: [],
        );

        final ctrlRegional3D = ControladorCameraGlobo(
          latitudeInicial: -18.8,
          longitudeInicial: -44.2,
          lodInicial: 1.68,
        )..atualizarAlturaGaveta(56.0);
        addTearDown(ctrlRegional3D.dispose);

        const tela = Size(400, 820);
        final gravador = PictureRecorder();
        final canvas = Canvas(gravador);

        // Fundo oceânico azul escuro idêntico ao PintorPlanetaGlobo._desenharOceanoBase
        canvas.drawRect(
          Offset.zero & tela,
          Paint()..color = const Color(0xFF122C4C),
        );

        PintorTerrenoVetoresGlobo.desenharTerrenoDetalhadoContinuo(
          canvas: canvas,
          size: tela,
          controlador: ctrlRegional3D,
          dadosMalha: malhaBrasilInterior,
          picosReferencia: const [
            PicoRelevoReferencia(
              id: 'diamantina',
              latitude: -18.24,
              longitude: -43.60,
              altitudeBaseMetros: 1100,
              altitudePicoMetros: 1450,
            ),
            PicoRelevoReferencia(
              id: 'januaria',
              latitude: -15.48,
              longitude: -44.36,
              altitudeBaseMetros: 520,
              altitudePicoMetros: 780,
            ),
          ],
          opacidadeBase: 1.0,
          fatorMonocromatico: 1.0,
        );

        final picture = gravador.endRecording();
        final img = await picture.toImage(400, 820);
        picture.dispose();
        final rgba =
            (await img.toByteData(format: ImageByteFormat.rawRgba))!;
        img.dispose();

        ({int r, int g, int b}) lerPixel(int x, int y) {
          final off = (y * 400 + x) * 4;
          return (
            r: rgba.getUint8(off),
            g: rgba.getUint8(off + 1),
            b: rgba.getUint8(off + 2),
          );
        }

        final pixelTopo = lerPixel(200, 60);
        final pixelMetadeNorte = lerPixel(200, 150);
        final pixelMetadeSul = lerPixel(200, 560);
        final pixelBase = lerPixel(200, 740);

        // Nenhuma faixa vertical da tela pode truncar a malha e vazar o azul oceânico (0x12, 0x2C, 0x4C -> b - r == 58)
        for (final amostra in [
          ('topo y=60', pixelTopo),
          ('metade norte y=150', pixelMetadeNorte),
          ('metade sul y=560', pixelMetadeSul),
          ('base y=740', pixelBase),
        ]) {
          expect(
            amostra.$2.b - amostra.$2.r,
            lessThan(14),
            reason:
                '${amostra.$1} não pode truncar a malha e vazar filtro azul oceânico: ${amostra.$2}',
          );
        }
      },
    );
  });
}
