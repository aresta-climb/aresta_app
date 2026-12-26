// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/modelos_clima_pico.dart';
import 'package:frontend/services/clima/armazenamento_clima_local.dart';
import 'package:frontend/services/clima/servico_clima_altimetria.dart';
import 'package:frontend/services/clima/servico_elevacao_offline.dart';
import 'package:frontend/view/view_models/cena_globo_explorar_view_model.dart';
import 'package:frontend/widgets/explorar/controlador_camera_globo.dart';
import 'package:frontend/services/clima/carregador_ativos_globo.dart';
import 'package:frontend/widgets/explorar/superficie_globo_explorar.dart';

import '../../fakes/cliente_clima_altimetria_fake.dart';

void main() {
  final picosTeste = <MarcadorPicoGlobo>[
    MarcadorPicoGlobo(
      id: 'igarape',
      nome: 'Pedra Grande',
      uf: 'MG',
      setorPrincipal: 'Parede Principal',
      latitude: -20.07,
      longitude: -44.32,
      altitudeBaseMetros: 980,
      altitudePicoMetros: 1430,
      dimensaoGradeDem: 3,
      raioGradeDemGraus: 0.024,
      gradeDemMetros: const [
        980, 1020, 1060,
        1120, 1280, 1390,
        1180, 1340, 1430,
      ],
      umidade: EstadoUmidadePico(
        nivel: NivelUmidadePico.possivelmenteUmido,
        diasParaSecar: 4,
        diasDesdeChuva: 0,
        dataUltimaChuva: DateTime.utc(2026, 11, 25),
        milimetrosEvento: 22.0,
        bolhaIdAssociada: 'bolha_mg',
      ),
    ),
    MarcadorPicoGlobo(
      id: 'ouro_preto',
      nome: 'Parque das Andorinhas',
      uf: 'MG',
      setorPrincipal: 'Cachoeira',
      latitude: -20.35,
      longitude: -43.50,
      altitudeBaseMetros: 1120,
      altitudePicoMetros: 1580,
      umidade: EstadoUmidadePico(
        nivel: NivelUmidadePico.possivelmenteUmido,
        diasParaSecar: 3,
        diasDesdeChuva: 1,
        dataUltimaChuva: DateTime.utc(2026, 11, 24),
        milimetrosEvento: 10.0,
        bolhaIdAssociada: 'bolha_op',
      ),
    ),
    MarcadorPicoGlobo(
      id: 'cipo',
      nome: 'Serra do Cipó',
      uf: 'MG',
      setorPrincipal: 'Grupo 1',
      latitude: -19.34,
      longitude: -43.62,
      altitudeBaseMetros: 820,
      altitudePicoMetros: 1290,
      umidade: EstadoUmidadePico(
        nivel: NivelUmidadePico.possivelmenteUmido,
        diasParaSecar: 4,
        diasDesdeChuva: 0,
        dataUltimaChuva: DateTime.utc(2026, 11, 25),
        milimetrosEvento: 3.0,
        bolhaIdAssociada: 'bolha_cipo',
      ),
    ),
    const MarcadorPicoGlobo(
      id: 'urca',
      nome: 'Pão de Açúcar',
      uf: 'RJ',
      setorPrincipal: 'Costão',
      latitude: -22.95,
      longitude: -43.16,
      altitudeBaseMetros: 12,
      altitudePicoMetros: 396,
      umidade: EstadoUmidadePico.seco(),
    ),
  ];

  final bolhasTeste = <BolhaAtivaRenderizavel>[
    const BolhaAtivaRenderizavel(
      bolha: BolhaChuvaRegional(
        id: 'bolha_mg',
        latitude: -20.05,
        longitude: -43.95,
        intensidadeMmHora: 6.2,
        deslocamentoRumoGraus: 48.0,
        deslocamentoKmh: 26.0,
        deslocamentoMedido: true,
        contornoExterno: [
          PontoContornoGeo(longitude: -45.2, latitude: -21.2),
          PontoContornoGeo(longitude: -42.8, latitude: -20.9),
          PontoContornoGeo(longitude: -43.1, latitude: -18.8),
          PontoContornoGeo(longitude: -45.0, latitude: -19.0),
        ],
        nucleosIntensos: [
          [
            PontoContornoGeo(longitude: -44.6, latitude: -20.5),
            PontoContornoGeo(longitude: -43.4, latitude: -20.4),
            PontoContornoGeo(longitude: -43.8, latitude: -19.5),
          ],
        ],
      ),
      nivelIntensidade: NivelIntensidadeChuva.forte,
    ),
  ];

  Future<void> aguardarElementoDeIsolate(
    WidgetTester tester,
    Finder finder,
  ) async {
    for (var i = 0; i < 60 && finder.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
  }

  group('SuperficieGloboExplorar', () {
    testWidgets(
      'carrega malha assincronamente quando cache frio e renderiza clusters separados por UF no LOD 0',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(400, 760));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final ctrl = ControladorCameraGlobo(
          latitudeInicial: -20.5,
          longitudeInicial: -43.8,
          lodInicial: 0.25,
        );
        addTearDown(ctrl.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SuperficieGloboExplorar(
                controlador: ctrl,
                picos: picosTeste,
                bolhasAtivas: bolhasTeste,
                picoSelecionadoId: null,
                aoSelecionarPicoNoMapa: (_) {},
              ),
            ),
          ),
        );
        // Desbloqueia Isolate.run e os dois passos nativos do codec da textura NASA
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 150)),
        );
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 150)),
        );
        await tester.pump();

        expect(CarregadorAtivosGlobo.cacheMalhaMemoria, isNotNull);
        expect(CarregadorAtivosGlobo.cacheTexturaMemoria, isNotNull);
        expect(find.text('MG 3'), findsOneWidget);
        expect(find.text('RJ 1'), findsOneWidget);
      },
    );

    testWidgets(
      'transiciona pelos 4 LODs ao tocar clusters e pinos, suporta pinch/duplo-toque, alterna 3D/2D e reage a troca de controlador',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(420, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final ctrl = ControladorCameraGlobo(
          latitudeInicial: -20.5,
          longitudeInicial: -43.8,
          lodInicial: 0.25,
        );
        addTearDown(ctrl.dispose);

        final alturaGaveta = ValueNotifier<double>(180);
        addTearDown(alturaGaveta.dispose);
        String? selecionadoNoMapa;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SuperficieGloboExplorar(
                controlador: ctrl,
                picos: picosTeste,
                bolhasAtivas: bolhasTeste,
                picoSelecionadoId: 'igarape',
                alturaGavetaNotificador: alturaGaveta,
                localizacaoUsuario: (latitude: -19.92, longitude: -43.94),
                aoCentralizarNoUsuario: () {},
                aoSelecionarPicoNoMapa: (id) => selecionadoNoMapa = id,
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 120)),
        );
        await tester.pump();
        expect(
          find.byKey(const Key('marcador_localizacao_usuario')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('botao_minha_localizacao')),
          findsOneWidget,
        );

        // Toque no cluster MG 3 aproxima para LOD 1 sem colidir com RJ 1
        await tester.tap(find.byKey(const Key('cluster_uf_MG')));
        for (var i = 0; i < 18; i++) {
          await tester.pump(const Duration(milliseconds: 40));
        }
        expect(selecionadoNoMapa, equals('igarape'));
        expect(ctrl.indiceLod, equals(1));

        // Em LOD 1 baixo (~1.05), pinos nao selecionados sao pontos compactos clicaveis
        ctrl.definirLod(1.05);
        await tester.pump();
        final pontoCipo = tester
            .widgetList<GestureDetector>(find.byType(GestureDetector))
            .toList();
        expect(pontoCipo.length, greaterThanOrEqualTo(3));

        // Toca no pino rotulado do pico selecionado para voar ate o LOD 3
        await tester.tap(find.text('Pedra Grande'));
        for (var i = 0; i < 18; i++) {
          await tester.pump(const Duration(milliseconds: 40));
        }

        // Verifica LOD 2 intermediario com curvas 250m e rotulo autoexplicativo de altitude acima do nivel do mar
        ctrl.definirLod(2.05);
        await tester.pump(const Duration(milliseconds: 40));
        expect(find.text('Pedra Grande'), findsOneWidget);
        expect(find.text('1430 m acima do mar'), findsOneWidget);

        // Verifica LOD 3 no objeto proximo: terreno continuo detalhado com cidades reais e SEM trilha ficticia!
        ctrl.iniciarVooParabolico(
          destinoLat: -20.07,
          destinoLon: -44.32,
          destinoLod: 3.45,
        );
        for (var i = 0; i < 32; i++) {
          await tester.pump(const Duration(milliseconds: 45));
        }
        await aguardarElementoDeIsolate(tester, find.text('Igarapé'));
        expect(find.text('Base / Trilha'), findsNothing);
        expect(find.text('Igarapé'), findsOneWidget);

        // Ao dar zoom alto (2.9) no meio do Oceano Atlantico (longe de qualquer pico),
        // NAO exibe Base / Trilha e pinta azul oceanico puro (sem grama falsa!)
        ctrl.iniciarVooParabolico(
          destinoLat: -20.0,
          destinoLon: -35.0,
          destinoLod: 2.9,
        );
        for (var i = 0; i < 32; i++) {
          await tester.pump(const Duration(milliseconds: 45));
        }
        expect(find.text('Base / Trilha'), findsNothing);
        final boundaryMar = tester.renderObject<RenderRepaintBoundary>(
          find.descendant(
            of: find.byType(SuperficieGloboExplorar),
            matching: find.byType(RepaintBoundary),
          ).first,
        );
        late ui.Image imgMar;
        await tester.runAsync(() async {
          imgMar = await boundaryMar.toImage(pixelRatio: 0.5);
        });
        final bytesMar = (await tester.runAsync(
          () => imgMar.toByteData(format: ui.ImageByteFormat.rawRgba),
        ))!;
        final wMar = imgMar.width;
        final hMar = imgMar.height;
        imgMar.dispose();
        final cxMar = wMar ~/ 2;
        final cyMar = hMar ~/ 2;
        final idxMar = (cyMar * wMar + cxMar) * 4;
        final rMar = bytesMar.getUint8(idxMar);
        final gMar = bytesMar.getUint8(idxMar + 1);
        final bMar = bytesMar.getUint8(idxMar + 2);
        expect(bMar, greaterThan(gMar + 15));
        expect(bMar, greaterThan(rMar + 20));

        // Muda altura da gaveta e valida notificacao ao controlador
        alturaGaveta.value = 320;
        await tester.pump();
        expect(ctrl.alturaGavetaPx, equals(320));

        // Gesto de pinch com 2 ponteiros e duplo toque na superficie
        final centro = tester.getCenter(find.byType(SuperficieGloboExplorar));
        final g1 = await tester.startGesture(centro + const Offset(-30, 0));
        final g2 = await tester.startGesture(centro + const Offset(30, 0));
        await g1.moveBy(const Offset(-25, 0));
        await g2.moveBy(const Offset(25, 0));
        await tester.pump();
        await g1.up();
        await g2.up();
        await tester.pump();

        // Volta para LOD 1 e testa duplo-toque + arrasto 1 dedo
        ctrl.definirLod(1.0);
        await tester.pump();
        await tester.tapAt(centro);
        await tester.pump(const Duration(milliseconds: 60));
        await tester.tapAt(centro);
        for (var i = 0; i < 15; i++) {
          await tester.pump(const Duration(milliseconds: 40));
        }

        // Toque em um pino compacto nao-selecionado no LOD 1
        ctrl.definirLod(1.02);
        await tester.pump();
        final ptOuroPreto = ctrl.projetarCoordenada(
          latitude: -20.35,
          longitude: -43.50,
          elevacaoMetros: 0,
          tamanhoTela: const Size(420, 800),
        );
        await tester.tapAt(Offset(ptOuroPreto.x, ptOuroPreto.y));
        await tester.pump(const Duration(milliseconds: 80));
        expect(selecionadoNoMapa, equals('ouro_preto'));

        // Exercita faixa costeira/oceanica (<0m e <650m) na regiao da Urca (RJ)
        ctrl.iniciarVooParabolico(
          destinoLat: -22.98,
          destinoLon: -43.16,
          destinoLod: 1.85,
        );
        for (var i = 0; i < 18; i++) {
          await tester.pump(const Duration(milliseconds: 45));
        }

        // Alterna para 2D, renderiza relevo plano, arrasta ate os cantos/antimeridiano e verifica ausencia de falha
        ctrl.definirLod(1.9);
        await tester.tap(find.byKey(const Key('botao_alternar_3d_2d')));
        await tester.pump();
        expect(ctrl.modo3D, isFalse);
        expect(find.text('2D'), findsOneWidget);

        // Exercita canto extremo 2D no antimeridiano (zoom 0) e visao polar 3D (Polo Norte)
        ctrl.definirLod(0.0);
        ctrl.aplicarArrasto(dxPx: -900, dyPx: 900);
        await tester.pump();

        await tester.tap(find.byKey(const Key('botao_alternar_3d_2d')));
        await tester.pump();
        expect(ctrl.modo3D, isTrue);
        ctrl.aplicarArrasto(dxPx: 400, dyPx: 500);
        await tester.pump();

        await tester.tap(find.byKey(const Key('botao_resetar_globo')));
        for (var i = 0; i < 18; i++) {
          await tester.pump(const Duration(milliseconds: 45));
        }

        // Arrasto manual e troca de controlador/notificador em didUpdateWidget
        await tester.drag(
          find.byType(SuperficieGloboExplorar),
          const Offset(36, -18),
        );
        await tester.pump(const Duration(milliseconds: 80));

        final ctrl2 = ControladorCameraGlobo(lodInicial: 2.95);
        addTearDown(ctrl2.dispose);
        final alturaGaveta2 = ValueNotifier<double>(210);
        addTearDown(alturaGaveta2.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SuperficieGloboExplorar(
                controlador: ctrl2,
                picos: const [],
                bolhasAtivas: bolhasTeste,
                picoSelecionadoId: null,
                alturaGavetaNotificador: alturaGaveta2,
                buscandoLocalizacaoUsuario: true,
                aoCentralizarNoUsuario: () {},
                aoSelecionarPicoNoMapa: (_) {},
              ),
            ),
          ),
        );
        await tester.pump();

        // Respeita preferencia de acessibilidade disableAnimations pausando o ticker continuo
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: const MediaQueryData(disableAnimations: true),
              child: Scaffold(
                body: SuperficieGloboExplorar(
                  controlador: ctrl2,
                  picos: const [],
                  bolhasAtivas: bolhasTeste,
                  picoSelecionadoId: null,
                  alturaGavetaNotificador: alturaGaveta2,
                  aoSelecionarPicoNoMapa: (_) {},
                ),
              ),
            ),
          ),
        );
        await tester.pump();
      },
    );

    testWidgets(
      'exibe bolhas compactas com icone Aresta em qualquer zoom e expande descricao exclusivamente ao clicar na bolha',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(420, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        // Cluster denso com dois picos proximos (~3.8 km) em zoom alto (LOD 3.2):
        // sem selecao, NENHUM texto ou Base / Trilha deve aparecer sobreposto!
        final clusterDenso = <MarcadorPicoGlobo>[
          ...picosTeste,
          const MarcadorPicoGlobo(
            id: 'vizinho_colado',
            nome: 'Santuário Vizinho',
            uf: 'MG',
            latitude: -20.095,
            longitude: -44.295,
            altitudeBaseMetros: 960,
            altitudePicoMetros: 1380,
          ),
        ];

        final ctrl = ControladorCameraGlobo(
          latitudeInicial: -20.07,
          longitudeInicial: -44.32,
          lodInicial: 3.20,
        );
        addTearDown(ctrl.dispose);

        String? selecionadoId;
        await tester.pumpWidget(
          MaterialApp(
            home: StatefulBuilder(
              builder: (context, setState) {
                return Scaffold(
                  body: SuperficieGloboExplorar(
                    controlador: ctrl,
                    picos: clusterDenso,
                    bolhasAtivas: const [],
                    incendiosAtivos: const [
                      BolhaIncendioAtivaRenderizavel(
                        incendio: BolhaIncendioRegional(
                          id: 'incendio_vizinho',
                          latitude: -20.06,
                          longitude: -44.31,
                          potenciaFrpMw: 45.0,
                          totalFocos: 3,
                          contornoExterno: [
                            PontoContornoGeo(longitude: -44.34, latitude: -20.08),
                            PontoContornoGeo(longitude: -44.28, latitude: -20.08),
                            PontoContornoGeo(longitude: -44.31, latitude: -20.04),
                          ],
                        ),
                      ),
                    ],
                    picoSelecionadoId: selecionadoId,
                    aoSelecionarPicoNoMapa: (id) =>
                        setState(() => selecionadoId = id),
                  ),
                );
              },
            ),
          ),
        );
        await tester.pump();

        // Mesmo com a camera bem em cima do cluster em LOD 3.2, sem clique nenhum texto nem Base/Trilha polui a tela!
        expect(find.textContaining('Pedra Grande'), findsNothing);
        expect(find.textContaining('Santuário Vizinho'), findsNothing);
        expect(find.text('Base / Trilha'), findsNothing);
        expect(find.byKey(const Key('ponto_aresta_igarape')), findsOneWidget);
        expect(
          find.byKey(const Key('ponto_aresta_vizinho_colado')),
          findsOneWidget,
        );
        expect(find.byType(IconeMarcaAresta), findsWidgets);

        // Ao clicar em Pedra Grande, SOMENTE a bolha clicada expande (com icone Aresta) e exibe Base / Trilha;
        // o pico vizinho colado continua compacto sem sobrepor texto!
        await tester.tap(find.byKey(const Key('ponto_aresta_igarape')));
        for (var i = 0; i < 24; i++) {
          await tester.pump(const Duration(milliseconds: 40));
        }
        expect(selecionadoId, equals('igarape'));
        expect(find.byKey(const Key('pilula_lupa_igarape')), findsOneWidget);
        expect(find.textContaining('Pedra Grande'), findsOneWidget);
        expect(find.textContaining('Santuário Vizinho'), findsNothing);
        // Trilha ficticia removida (nunca exibe Base / Trilha sem dados reais)
        expect(find.text('Base / Trilha'), findsNothing);
        expect(
          find.descendant(
            of: find.byKey(const Key('pilula_lupa_igarape')),
            matching: find.byType(IconeMarcaAresta),
          ),
          findsOneWidget,
        );

        // Tocar em espaco vazio do mapa recolhe a descricao expandida (aguarda janela kDoubleTapTimeout)
        await tester.tapAt(const Offset(30, 140));
        await tester.pump(const Duration(milliseconds: 350));
        expect(selecionadoId, isNull);
        expect(find.textContaining('Pedra Grande'), findsNothing);

        // Scroll de mouse/trackpad permite dar zoom profundo ate LOD > 4.0
        final centro = tester.getCenter(find.byType(SuperficieGloboExplorar));
        final ponteiroMouse = TestPointer(1, PointerDeviceKind.mouse);
        await tester.sendEventToBinding(ponteiroMouse.hover(centro));
        for (var i = 0; i < 8; i++) {
          await tester.sendEventToBinding(
            ponteiroMouse.scroll(const Offset(0, -240)),
          );
        }
        await tester.pump(const Duration(milliseconds: 50));
        expect(ctrl.lod, greaterThan(4.0));
      },
    );

    testWidgets(
      'anima estrelas de fundo de forma muito leve e lenta no espaco 3D, pausa em 2D ou disableAnimations e nao trava pumpAndSettle',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(420, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        // 1. Contrato comportamental do calculo estelar: deslocamento presente, porem muito leve e lento
        const tamanho = Size(420, 800);
        const centro = Offset(210, 400);
        final estrelasT0 = PintorCampoEstrelasGlobo.calcularEstrelasVisiveis(
          tamanho: tamanho,
          centroGlobo: centro,
          raioGloboPx: 190.0,
          tempoSegundos: 0.0,
        );
        final estrelasT8 = PintorCampoEstrelasGlobo.calcularEstrelasVisiveis(
          tamanho: tamanho,
          centroGlobo: centro,
          raioGloboPx: 190.0,
          tempoSegundos: 8.0,
        );
        expect(estrelasT0, isNotEmpty);
        final comumId = estrelasT0.first.indice;
        final pos0 = estrelasT0.firstWhere((e) => e.indice == comumId).posicao;
        final pos8 = estrelasT8.firstWhere((e) => e.indice == comumId).posicao;
        final deslocamento8s = (pos8 - pos0).distance;
        expect(deslocamento8s, greaterThan(0.4));
        expect(deslocamento8s, lessThan(10.0));

        // Quando o globo preenche a tela (raio >= 750 px), estrelas desaparecem
        expect(
          PintorCampoEstrelasGlobo.calcularEstrelasVisiveis(
            tamanho: tamanho,
            centroGlobo: centro,
            raioGloboPx: 750.0,
            tempoSegundos: 2.0,
          ),
          isEmpty,
        );

        // 2. Comportamento real renderizado em tela (pixels da camada de estrelas mudam suavemente com o tempo)
        final ctrl = ControladorCameraGlobo(lodInicial: 0.22);
        addTearDown(ctrl.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SuperficieGloboExplorar(
                controlador: ctrl,
                picos: picosTeste,
                bolhasAtivas: const [],
                picoSelecionadoId: null,
                aoSelecionarPicoNoMapa: (_) {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(const Key('camada_estrelas_globo')),
        );
        final bytesAntes = await tester.runAsync(() async {
          final img = await boundary.toImage(pixelRatio: 1.0);
          final data = await img.toByteData();
          img.dispose();
          return data!.buffer.asUint8List();
        });

        await tester.pump(const Duration(seconds: 6));

        final bytesDepois = await tester.runAsync(() async {
          final img = await boundary.toImage(pixelRatio: 1.0);
          final data = await img.toByteData();
          img.dispose();
          return data!.buffer.asUint8List();
        });
        expect(bytesDepois, isNot(equals(bytesAntes)));

        // Alternar para 2D pausa o timer ambiente sem travar pumpAndSettle
        await tester.tap(find.byKey(const Key('botao_alternar_3d_2d')));
        await tester.pumpAndSettle();
        expect(ctrl.modo3D, isFalse);

        // Respeita acessibilidade (disableAnimations: true mantem quadro estatico)
        ctrl.definirModo3D(true);
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: const MediaQueryData(disableAnimations: true),
              child: Scaffold(
                body: SuperficieGloboExplorar(
                  controlador: ctrl,
                  picos: picosTeste,
                  bolhasAtivas: const [],
                  picoSelecionadoId: null,
                  aoSelecionarPicoNoMapa: (_) {},
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        final boundarySemAnim = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(const Key('camada_estrelas_globo')),
        );
        final estaticoT0 = await tester.runAsync(() async {
          final img = await boundarySemAnim.toImage(pixelRatio: 1.0);
          final data = await img.toByteData();
          img.dispose();
          return data!.buffer.asUint8List();
        });
        await tester.pump(const Duration(seconds: 6));
        final estaticoT6 = await tester.runAsync(() async {
          final img = await boundarySemAnim.toImage(pixelRatio: 1.0);
          final data = await img.toByteData();
          img.dispose();
          return data!.buffer.asUint8List();
        });
        expect(estaticoT6, equals(estaticoT0));
      },
    );

    testWidgets(
      'navegacao no mapa 2D rastreia arrasto 1:1 sem deslizar com dedo parado, suporta pinch+pan simultaneo, retomada com 1 dedo e duplo-toque no ponto clicado',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(420, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final ctrl = ControladorCameraGlobo(
          latitudeInicial: -20.07,
          longitudeInicial: -44.32,
          lodInicial: 1.25,
          modo3DInicial: false,
        );
        addTearDown(ctrl.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SuperficieGloboExplorar(
                controlador: ctrl,
                picos: picosTeste,
                bolhasAtivas: const [],
                picoSelecionadoId: null,
                aoSelecionarPicoNoMapa: (_) {},
              ),
            ),
          ),
        );
        await tester.pump();

        // 1. Arrasto com 1 dedo e pausa com dedo encostado: o pino move 1:1 e NAO continua escorregando sozinho
        final posInicialPino =
            tester.getCenter(find.byKey(const Key('ponto_aresta_igarape')));
        final dedo1 = await tester.startGesture(const Offset(210, 380));
        await dedo1.moveBy(const Offset(60, -40));
        await tester.pump(const Duration(milliseconds: 16));
        final posAposMover =
            tester.getCenter(find.byKey(const Key('ponto_aresta_igarape')));
        expect(posAposMover.dx - posInicialPino.dx, closeTo(60.0, 2.0));
        expect(posAposMover.dy - posInicialPino.dy, closeTo(-40.0, 2.0));

        // Mantem o dedo parado por 250ms: posicao deve permanecer identica (sem ticker parasita!)
        for (var i = 0; i < 5; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
        final posComDedoParado =
            tester.getCenter(find.byKey(const Key('ponto_aresta_igarape')));
        expect(posComDedoParado.dx, closeTo(posAposMover.dx, 0.05));
        expect(posComDedoParado.dy, closeTo(posAposMover.dy, 0.05));

        // 2. Entra segundo dedo (pinch multi-quadro) -> escala aumenta de forma proporcional (~2x, nao 16x!),
        // levanta o 2o dedo e continua pan imediatamente com o 1o dedo sem soltar tudo!
        final escAntesPinch = ctrl.calcularEscala2D(const Size(420, 800));
        final dedo2 = await tester.startGesture(const Offset(330, 340));
        for (var s = 0; s < 5; s++) {
          await dedo1.moveBy(const Offset(-12, 2));
          await dedo2.moveBy(const Offset(12, 2));
          await tester.pump(const Duration(milliseconds: 16));
        }
        final escDepoisPinch = ctrl.calcularEscala2D(const Size(420, 800));
        expect(escDepoisPinch, greaterThan(escAntesPinch * 1.25));
        expect(escDepoisPinch, lessThan(escAntesPinch * 3.2));

        // Levanta apenas o dedo2 e continua arrastando com o dedo1 sem soltar tudo!
        await dedo2.up();
        await tester.pump(const Duration(milliseconds: 16));
        final lonAntesContinuar = ctrl.longitudeCentral;
        for (var s = 0; s < 4; s++) {
          await dedo1.moveBy(const Offset(18, 8));
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(ctrl.longitudeCentral, lessThan(lonAntesContinuar));
        await dedo1.up();
        await tester.pump(const Duration(milliseconds: 50));

        // 3. Duplo-toque fora do centro em 2D voa em direcao a coordenada clicada
        const pontoDuploToque = Offset(90, 210);
        final alvoEsperado = ctrl.converterTelaParaCoordenada2D(
          pontoTela: pontoDuploToque,
          tamanhoTela: const Size(420, 800),
        );
        await tester.tapAt(pontoDuploToque);
        await tester.pump(const Duration(milliseconds: 60));
        await tester.tapAt(pontoDuploToque);
        for (var i = 0; i < 32; i++) {
          await tester.pump(const Duration(milliseconds: 40));
        }
        expect(ctrl.longitudeCentral, closeTo(alvoEsperado.longitude, 0.5));
        expect(ctrl.latitudeCentral, closeTo(alvoEsperado.latitude, 0.5));

        // 4. Duplo-toque em 3D sobre oceano aberto (sem pico focado proximo) aproxima mantendo o centro atual
        ctrl.definirModo3D(true);
        ctrl.iniciarVooParabolico(
          destinoLat: -20.0,
          destinoLon: -10.0,
          destinoLod: 0.8,
        );
        for (var i = 0; i < 32; i++) {
          await tester.pump(const Duration(milliseconds: 40));
        }
        await tester.tapAt(const Offset(210, 360));
        await tester.pump(const Duration(milliseconds: 60));
        await tester.tapAt(const Offset(210, 360));
        for (var i = 0; i < 32; i++) {
          await tester.pump(const Duration(milliseconds: 40));
        }
        expect(ctrl.lod, greaterThan(1.5));
        expect(ctrl.longitudeCentral, closeTo(-10.0, 0.5));
      },
    );

    testWidgets(
      'posiciona ícones Aresta abaixo da camada de chuva/incêndio e recolhe a animação das rodovias das pontas até BH ao dar zoom-out',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(420, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final ctrl = ControladorCameraGlobo(
          latitudeInicial: -19.92,
          longitudeInicial: -43.94,
          lodInicial: 0.80,
          modo3DInicial: false,
        );
        addTearDown(ctrl.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SuperficieGloboExplorar(
                controlador: ctrl,
                picos: picosTeste,
                bolhasAtivas: bolhasTeste,
                picoSelecionadoId: null,
                aoSelecionarPicoNoMapa: (_) {},
              ),
            ),
          ),
        );
        await tester.pump();

        // Verifica hierarquia de árvore: camada_atmosfera_clima_globo fica DEPOIS (acima) dos ícones ponto_aresta_* no Stack!
        ctrl.definirLod(1.95);
        await tester.pump();
        final stackInterno = tester.widget<Stack>(
          find
              .ancestor(
                of: find.byKey(const Key('camada_atmosfera_clima_globo')),
                matching: find.byType(Stack),
              )
              .first,
        );
        final idxIconeAresta = stackInterno.children.indexWhere(
          (w) => w is BolhaCompactaPicoGlobo,
        );
        final idxAtmosferaClima = stackInterno.children.indexWhere(
          (w) =>
              w is Positioned &&
              w.child is IgnorePointer &&
              (w.child as IgnorePointer).key ==
                  const Key('camada_atmosfera_clima_globo'),
        );
        expect(idxIconeAresta, greaterThan(0));
        expect(idxAtmosferaClima, greaterThan(idxIconeAresta));

        // Sem fenômenos ao vivo, testa ciclo completo de ida (BH -> pontas) e volta reversa (pontas -> BH) até parar o Ticker
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SuperficieGloboExplorar(
                controlador: ctrl,
                picos: picosTeste,
                bolhasAtivas: const [],
                picoSelecionadoId: null,
                aoSelecionarPicoNoMapa: (_) {},
              ),
            ),
          ),
        );
        await tester.pump();
        await aguardarElementoDeIsolate(
          tester,
          find.byKey(const Key('cidade_aresta_Belo Horizonte')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('cidade_aresta_Belo Horizonte')),
          findsOneWidget,
        );

        // Zoom-out parcial para LOD 1.70 ainda abaixo do limiar? Não; desce para 1.10 -> recolhe das extremidades até BH!
        ctrl.definirLod(1.10);
        await tester.pump(const Duration(milliseconds: 500));
        // Após 1,35s totais, a retração termina no centro de BH e o Ticker estabiliza
        await tester.pumpAndSettle();
        expect(ctrl.fatorModoViario, equals(0.0));

        // Valida injeção e substituição de CenaGloboExplorarViewModel via didUpdateWidget na mesma árvore
        final cenaExterna = CenaGloboExplorarViewModel(
          lodInicialCamera: ctrl.lod,
        );
        addTearDown(cenaExterna.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SuperficieGloboExplorar(
                controlador: ctrl,
                cenaViewModel: cenaExterna,
                picos: picosTeste,
                bolhasAtivas: const [],
                picoSelecionadoId: null,
                aoSelecionarPicoNoMapa: (_) {},
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 120)),
        );
        await tester.pump();

        // Valida também o ramo sem animações (acessibilidade disableAnimations) na ida e na volta
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: const MediaQueryData(disableAnimations: true),
              child: Scaffold(
                body: SuperficieGloboExplorar(
                  controlador: ctrl,
                  cenaViewModel: cenaExterna,
                  picos: picosTeste,
                  bolhasAtivas: const [],
                  picoSelecionadoId: null,
                  aoSelecionarPicoNoMapa: (_) {},
                ),
              ),
            ),
          ),
        );
        ctrl.definirLod(1.90);
        await tester.pump();
        await aguardarElementoDeIsolate(
          tester,
          find.byKey(const Key('cidade_aresta_Belo Horizonte')),
        );
        expect(
          find.byKey(const Key('cidade_aresta_Belo Horizonte')),
          findsOneWidget,
        );
        ctrl.definirLod(0.90);
        await tester.pump();
        expect(ctrl.fatorModoViario, equals(0.0));
      },
    );

    testWidgets(
      'nao lanca FlutterError de setState durante build no LayoutBuilder quando malha DEM 30m ja esta em memoria (Issue #42)',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(400, 760));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final dirTemp = await tester.runAsync(
          () => Directory.systemTemp.createTemp('globo_42_'),
        );
        addTearDown(() => dirTemp!.deleteSync(recursive: true));

        final servicoClima = ServicoClimaAltimetria(
          armazenamento: ArmazenamentoClimaLocal(
            provedorDiretorioBase: () async => dirTemp!.path,
          ),
          fonteRemota: ClienteClimaAltimetriaFake(
            snapshotInicial: SnapshotClimaAltimetria(
              geradoEm: DateTime.utc(2026, 12, 1, 12, 37),
              bolhasChuva: const [],
              altimetriaPorPico: {
                'igarape': CotaAltimetricaPico(
                  altitudeBaseMetros: 980,
                  altitudePicoMetros: 1430,
                  altitudePontoMetros: 1410,
                  dimensaoGradeDem: 3,
                  raioGradeDemGraus: 0.024,
                  gradeDemMetros: List<int>.filled(9, 1410),
                ),
                'ouro_preto': CotaAltimetricaPico(
                  altitudeBaseMetros: 1120,
                  altitudePicoMetros: 1580,
                  altitudePontoMetros: 1560,
                  dimensaoGradeDem: 3,
                  raioGradeDemGraus: 0.024,
                  gradeDemMetros: List<int>.filled(9, 1560),
                ),
              },
            ),
          ),
        );
        addTearDown(servicoClima.dispose);
        await tester.runAsync(
          () => servicoClima.sincronizarSeNecessario(
            forcar: true,
            idsPicosCatalogo: const ['igarape', 'ouro_preto'],
          ),
        );

        final servicoElevacao = ServicoElevacaoOffline(
          servicoClima: servicoClima,
        );
        addTearDown(servicoElevacao.dispose);
        await tester.runAsync(servicoElevacao.inicializar);

        final ctrl = ControladorCameraGlobo(
          latitudeInicial: -20.07,
          longitudeInicial: -44.32,
          lodInicial: 0.50,
        );
        addTearDown(ctrl.dispose);

        final cena = CenaGloboExplorarViewModel(
          lodInicialCamera: ctrl.lod,
          servicoElevacao: servicoElevacao,
        );
        addTearDown(cena.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SuperficieGloboExplorar(
                controlador: ctrl,
                cenaViewModel: cena,
                picos: [picosTeste.first],
                bolhasAtivas: const [],
                picoSelecionadoId: 'igarape',
                aoSelecionarPicoNoMapa: (_) {},
              ),
            ),
          ),
        );
        // Aguarda hidratação de malha e textura NASA finalizar (_hidratandoAssets = false)
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 150)),
        );
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 150)),
        );
        await tester.pump();

        // Aproxima câmera para LOD >= 2.70 (ativa curvas de nível no LayoutBuilder durante flushLayout!)
        ctrl.definirLod(3.15);
        await tester.pump();
        expect(tester.takeException(), isNull);

        // Entrada de novo pico em didUpdateWidget com cota DEM já presente em memória
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SuperficieGloboExplorar(
                controlador: ctrl,
                cenaViewModel: cena,
                picos: picosTeste.take(2).toList(),
                bolhasAtivas: const [],
                picoSelecionadoId: 'igarape',
                aoSelecionarPicoNoMapa: (_) {},
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'iniciar gesto de arrasto no globo des-seleciona campo de texto focado',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(400, 760));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final ctrl = ControladorCameraGlobo(
          latitudeInicial: -20.5,
          longitudeInicial: -43.8,
          lodInicial: 0.25,
        );
        final focoExterno = FocusNode();
        addTearDown(() {
          ctrl.dispose();
          focoExterno.dispose();
        });

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Column(
                children: [
                  TextField(focusNode: focoExterno),
                  Expanded(
                    child: SuperficieGloboExplorar(
                      controlador: ctrl,
                      picos: picosTeste,
                      bolhasAtivas: const [],
                      picoSelecionadoId: null,
                      aoSelecionarPicoNoMapa: (_) {},
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pump();

        focoExterno.requestFocus();
        await tester.pump();
        expect(focoExterno.hasFocus, isTrue);

        final gestoGlobo = await tester.startGesture(
          tester.getCenter(find.byType(SuperficieGloboExplorar)),
        );
        await gestoGlobo.moveBy(const Offset(45, 20));
        await tester.pump();

        expect(focoExterno.hasFocus, isFalse);

        await gestoGlobo.up();
        await tester.pump(const Duration(milliseconds: 100));
      },
    );

    testWidgets(
      'ignora ScaleUpdateDetails com scale <= 0 ou NaN sem corromper _escalaAnteriorPinch ou LOD',
      (WidgetTester tester) async {
        final ctrl = ControladorCameraGlobo(
          latitudeInicial: -20.0,
          longitudeInicial: -44.0,
          lodInicial: 1.5,
        );
        addTearDown(ctrl.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SuperficieGloboExplorar(
                controlador: ctrl,
                picos: picosTeste,
                bolhasAtivas: const [],
                picoSelecionadoId: null,
                aoSelecionarPicoNoMapa: (_) {},
              ),
            ),
          ),
        );
        await tester.pump();

        final detectorEscala = tester
            .widgetList<GestureDetector>(find.byType(GestureDetector))
            .firstWhere((g) => g.onScaleUpdate != null);

        detectorEscala.onScaleStart!(ScaleStartDetails());
        detectorEscala.onScaleUpdate!(
          ScaleUpdateDetails(
            scale: 0.0,
            localFocalPoint: const Offset(200, 300),
            focalPoint: const Offset(200, 300),
            pointerCount: 2,
          ),
        );
        detectorEscala.onScaleUpdate!(
          ScaleUpdateDetails(
            scale: double.infinity,
            localFocalPoint: const Offset(200, 300),
            focalPoint: const Offset(200, 300),
            pointerCount: 2,
          ),
        );
        detectorEscala.onScaleUpdate!(
          ScaleUpdateDetails(
            scale: 1.2,
            localFocalPoint: const Offset(200, 300),
            focalPoint: const Offset(200, 300),
            pointerCount: 2,
          ),
        );

        expect(ctrl.lod.isFinite, isTrue);
        expect(ctrl.latitudeCentral.isFinite, isTrue);
        expect(ctrl.longitudeCentral.isFinite, isTrue);
        expect(ctrl.lod, greaterThan(1.5));
      },
    );
  });
}
