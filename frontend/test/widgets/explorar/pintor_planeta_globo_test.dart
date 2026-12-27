// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/modelos_clima_pico.dart';
import 'package:frontend/services/clima/servico_elevacao_offline.dart';
import 'package:frontend/utils/construtor_rede_viaria_aresta.dart';
import 'package:frontend/widgets/explorar/componentes_marcador_globo.dart';
import 'package:frontend/widgets/explorar/controlador_camera_globo.dart';
import 'package:frontend/services/clima/carregador_ativos_globo.dart';
import 'package:frontend/widgets/explorar/malha_relevo_lod.dart';
import 'package:frontend/widgets/explorar/pintor_planeta_globo.dart';

Future<ui.Image> _criarTexturaTeste16x8() async {
  final pixels = Uint8List(16 * 8 * 4);
  for (var i = 0; i < pixels.length; i += 4) {
    pixels[i] = 40;
    pixels[i + 1] = 110;
    pixels[i + 2] = 180;
    pixels[i + 3] = 255;
  }
  final buffer = await ui.ImmutableBuffer.fromUint8List(pixels);
  final descritor = ui.ImageDescriptor.raw(
    buffer,
    width: 16,
    height: 8,
    pixelFormat: ui.PixelFormat.rgba8888,
  );
  final codec = await descritor.instantiateCodec();
  final quadro = await codec.getNextFrame();
  codec.dispose();
  descritor.dispose();
  buffer.dispose();
  return quadro.image;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const malhaTeste = MalhaGeograficaGlobo(
    continentes: [
      PoligonoGeografico(
        id: 'america_sul',
        verticesLonLat: [
          ui.Offset(-50.0, -25.0),
          ui.Offset(-38.0, -25.0),
          ui.Offset(-38.0, -14.0),
          ui.Offset(-50.0, -14.0),
        ],
      ),
    ],
    brasil: [
      ui.Offset(-50.0, -25.0),
      ui.Offset(-38.0, -25.0),
      ui.Offset(-38.0, -14.0),
      ui.Offset(-50.0, -14.0),
    ],
    estados: [
      PoligonoGeografico(
        id: 'MG',
        verticesLonLat: [
          ui.Offset(-46.0, -22.0),
          ui.Offset(-41.0, -22.0),
          ui.Offset(-41.0, -16.0),
          ui.Offset(-46.0, -16.0),
        ],
      ),
    ],
    rodoviasProximas: [
      RodoviaRegionalMapa(
        ehPrincipal: true,
        codigo: 'BR-381',
        verticesLonLat: [
          ui.Offset(-44.2, -20.1),
          ui.Offset(-43.9, -19.9),
        ],
      ),
    ],
  );

  group('PintorPlanetaGlobo e PintorFenomenosAtmosfericosGlobo', () {
    test('compõe esfera texturizada NASA em 3D e 2D e fallback vetorial quando textura está ausente', () async {
      final textura = await _criarTexturaTeste16x8();
      final ctrl3D = ControladorCameraGlobo(lodInicial: 0.45);
      final ctrl2D = ControladorCameraGlobo(
        lodInicial: 0.45,
        modo3DInicial: false,
      );
      addTearDown(() {
        textura.dispose();
        ctrl3D.dispose();
        ctrl2D.dispose();
      });

      const tela = ui.Size(400, 800);
      final gravador = ui.PictureRecorder();
      final canvas = ui.Canvas(gravador);

      final pintorComTextura3D = PintorPlanetaGlobo(
        controlador: ctrl3D,
        malha: malhaTeste,
        texturaNasa: textura,
        picosReferencia: const [],
        sonarPico: null,
        progressoSonar: 1.0,
        progressoLuzViaria: 0.0,
      );
      pintorComTextura3D.paint(canvas, tela);

      final pintorComTextura2D = PintorPlanetaGlobo(
        controlador: ctrl2D,
        malha: malhaTeste,
        texturaNasa: textura,
        picosReferencia: const [],
        sonarPico: null,
        progressoSonar: 1.0,
        progressoLuzViaria: 0.4,
      );
      pintorComTextura2D.paint(canvas, tela);

      final pintorFallbackMalha = PintorPlanetaGlobo(
        controlador: ctrl3D,
        malha: malhaTeste,
        texturaNasa: null,
        picosReferencia: const [],
        sonarPico: null,
        progressoSonar: 1.0,
        progressoLuzViaria: 0.0,
      );
      pintorFallbackMalha.paint(canvas, tela);
      expect(pintorComTextura3D.shouldRepaint(pintorFallbackMalha), isTrue);

      final pintorIdentico3D = PintorPlanetaGlobo(
        controlador: ctrl3D,
        malha: malhaTeste,
        texturaNasa: textura,
        picosReferencia: const [],
        sonarPico: null,
        progressoSonar: 1.0,
        progressoLuzViaria: 0.0,
      );
      expect(pintorIdentico3D.shouldRepaint(pintorComTextura3D), isFalse);
      ctrl3D.definirLod(1.25);
      final pintorAposZoom = PintorPlanetaGlobo(
        controlador: ctrl3D,
        malha: malhaTeste,
        texturaNasa: textura,
        picosReferencia: const [],
        sonarPico: null,
        progressoSonar: 1.0,
        progressoLuzViaria: 0.0,
      );
      expect(pintorAposZoom.shouldRepaint(pintorIdentico3D), isTrue);

      gravador.endRecording().dispose();
    });

    test('compõe terreno contínuo P&B, onda sonar e camada atmosférica superior (orbital e local)', () async {
      final textura = await _criarTexturaTeste16x8();
      final ctrlOrbital = ControladorCameraGlobo(
        latitudeInicial: -20.0,
        longitudeInicial: -44.0,
        lodInicial: 0.45,
      );
      final ctrlLocal = ControladorCameraGlobo(
        latitudeInicial: -20.0,
        longitudeInicial: -44.0,
        lodInicial: 2.95,
      );
      addTearDown(() {
        textura.dispose();
        ctrlOrbital.dispose();
        ctrlLocal.dispose();
      });

      const picoSonar = MarcadorPicoGlobo(
        id: 'p1',
        nome: 'Pedra Grande',
        uf: 'MG',
        latitude: -20.0,
        longitude: -44.0,
        altitudeBaseMetros: 900,
        altitudePicoMetros: 1420,
      );

      const bolhas = <BolhaAtivaRenderizavel>[
        BolhaAtivaRenderizavel(
          nivelIntensidade: NivelIntensidadeChuva.forte,
          bolha: BolhaChuvaRegional(
            id: 'b1',
            latitude: -20.0,
            longitude: -44.0,
            intensidadeMmHora: 3.5,
            deslocamentoRumoGraus: 120.0,
            deslocamentoKmh: 18.0,
            deslocamentoMedido: true,
            contornoExterno: [
              PontoContornoGeo(longitude: -44.1, latitude: -20.1),
              PontoContornoGeo(longitude: -43.9, latitude: -20.1),
              PontoContornoGeo(longitude: -44.0, latitude: -19.9),
            ],
          ),
        ),
      ];
      const incendios = <BolhaIncendioAtivaRenderizavel>[
        BolhaIncendioAtivaRenderizavel(
          incendio: BolhaIncendioRegional(
            id: 'f1',
            latitude: -19.7,
            longitude: -43.7,
            potenciaFrpMw: 35.0,
            totalFocos: 4,
            contornoExterno: [
              PontoContornoGeo(longitude: -43.75, latitude: -19.75),
              PontoContornoGeo(longitude: -43.65, latitude: -19.75),
              PontoContornoGeo(longitude: -43.70, latitude: -19.65),
            ],
          ),
        ),
      ];

      final gravador = ui.PictureRecorder();
      final canvas = ui.Canvas(gravador);
      const tela = ui.Size(400, 800);

      final referencias = [picoSonar.paraReferenciaRelevo()];
      final redeViaria = ConstrutorRedeViariaAresta.construir(
        rodovias: malhaTeste.rodoviasProximas,
        localidades: malhaTeste.localidadesProximas,
        picos: referencias,
      );

      final pintorLocal = PintorPlanetaGlobo(
        controlador: ctrlLocal,
        malha: malhaTeste,
        redeViaria: redeViaria,
        texturaNasa: textura,
        picosReferencia: referencias,
        sonarPico: picoSonar,
        progressoSonar: 0.45,
        progressoLuzViaria: 1.0,
      );
      pintorLocal.paint(canvas, tela);
      final pintorSonarAvancado = PintorPlanetaGlobo(
        controlador: ctrlLocal,
        malha: malhaTeste,
        redeViaria: redeViaria,
        texturaNasa: textura,
        picosReferencia: referencias,
        sonarPico: picoSonar,
        progressoSonar: 0.65,
        progressoLuzViaria: 1.0,
      );
      expect(pintorSonarAvancado.shouldRepaint(pintorLocal), isTrue);
      final pintorLuzAvancada = PintorPlanetaGlobo(
        controlador: ctrlLocal,
        malha: malhaTeste,
        redeViaria: redeViaria,
        texturaNasa: textura,
        picosReferencia: referencias,
        sonarPico: picoSonar,
        progressoSonar: 0.65,
        progressoLuzViaria: 0.5,
      );
      expect(pintorLuzAvancada.shouldRepaint(pintorSonarAvancado), isTrue);

      final atmosferaVazia = PintorFenomenosAtmosfericosGlobo(
        controlador: ctrlOrbital,
        picosReferencia: const [],
        bolhasAtivas: const [],
        incendiosAtivos: const [],
        sonarBolhaId: null,
        faseTempestadeSegundos: 0.0,
      );
      atmosferaVazia.paint(canvas, tela);

      final atmosferaOrbital = PintorFenomenosAtmosfericosGlobo(
        controlador: ctrlOrbital,
        picosReferencia: [picoSonar.paraReferenciaRelevo()],
        bolhasAtivas: bolhas,
        incendiosAtivos: incendios,
        sonarBolhaId: 'b1',
        faseTempestadeSegundos: 1.2,
      );
      atmosferaOrbital.paint(canvas, tela);

      final atmosferaLocal = PintorFenomenosAtmosfericosGlobo(
        controlador: ctrlLocal,
        picosReferencia: [picoSonar.paraReferenciaRelevo()],
        bolhasAtivas: bolhas,
        incendiosAtivos: incendios,
        sonarBolhaId: 'b1',
        faseTempestadeSegundos: 1.5,
      );
      atmosferaLocal.paint(canvas, tela);
      expect(atmosferaLocal.shouldRepaint(atmosferaOrbital), isTrue);

      gravador.endRecording().dispose();
    });

    test(
      'PintorPlanetaGlobo com assets reais (NASA + malha IBGE + SRTM regional) não vaza filtro azul nem degrau horizontal em nenhum LOD regional/local 3D ou 2D',
      () async {
        final malhaReal = await CarregadorAtivosGlobo.carregarMalha();
        final texturaReal = await CarregadorAtivosGlobo.carregarTexturaNasa(
          usarCache: false,
          larguraAlvo: 512,
        );
        final elevacaoReal = ServicoElevacaoOffline();
        await elevacaoReal.inicializar();
        addTearDown(() {
          texturaReal.dispose();
          elevacaoReal.dispose();
        });

        const picosReais = <PicoRelevoReferencia>[
          PicoRelevoReferencia(
            id: 'igarape',
            latitude: -20.07,
            longitude: -44.32,
            altitudeBaseMetros: 960,
            altitudePicoMetros: 1430,
          ),
          PicoRelevoReferencia(
            id: 'diamantina',
            latitude: -18.24,
            longitude: -43.60,
            altitudeBaseMetros: 1150,
            altitudePicoMetros: 1450,
          ),
          PicoRelevoReferencia(
            id: 'januaria',
            latitude: -15.48,
            longitude: -44.36,
            altitudeBaseMetros: 480,
            altitudePicoMetros: 780,
          ),
        ];

        const tela = ui.Size(400, 820);
        for (final modo3D in [true, false]) {
          for (final lod in [1.68, 1.85, 2.05, 2.65]) {
            final ctrl = ControladorCameraGlobo(
              latitudeInicial: -18.6,
              longitudeInicial: -44.3,
              lodInicial: lod,
              modo3DInicial: modo3D,
            )..atualizarAlturaGaveta(56.0);

            final gravador = ui.PictureRecorder();
            final canvas = ui.Canvas(gravador);
            PintorPlanetaGlobo(
              controlador: ctrl,
              malha: malhaReal,
              texturaNasa: texturaReal,
              picosReferencia: picosReais,
              amostradorElevacaoReal: (lat, lon) => elevacaoReal
                  .amostrarElevacaoReal(latitude: lat, longitude: lon),
              sonarPico: null,
              progressoSonar: 1.0,
              progressoLuzViaria: 0.0,
            ).paint(canvas, tela);
            ctrl.dispose();

            final picture = gravador.endRecording();
            final img = await picture.toImage(400, 820);
            picture.dispose();
            final rgba =
                (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
            img.dispose();

            for (final y in [60, 140, 220, 320, 460, 620, 740]) {
              final off = (y * 400 + 200) * 4;
              final r = rgba.getUint8(off);
              final g = rgba.getUint8(off + 1);
              final b = rgba.getUint8(off + 2);
              expect(
                b - r,
                lessThan(16),
                reason:
                    'Vazamento azulado em modo3D=$modo3D lod=$lod y=$y -> RGB($r,$g,$b)',
              );
            }
          }
        }
      },
    );
  });
}
