// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/view/function_library/mapa/funcoes_mapa_global.dart';
import 'package:frontend/view/view_models/mapa_pico_view_model.dart';
import 'package:frontend/widgets/card_pico.dart';

void main() {
  group('obterFaixaZoom', () {
    test('classifica corretamente macro (< 6.0), regional (6.0..9.0) e local (>= 9.0)', () {
      expect(obterFaixaZoom(3.5), FaixaZoomMapa.macro);
      expect(obterFaixaZoom(5.99), FaixaZoomMapa.macro);
      expect(obterFaixaZoom(6.0), FaixaZoomMapa.regional);
      expect(obterFaixaZoom(8.99), FaixaZoomMapa.regional);
      expect(obterFaixaZoom(9.0), FaixaZoomMapa.local);
      expect(obterFaixaZoom(14.0), FaixaZoomMapa.local);
    });
  });

  group('construirMarcadoresMapaGlobal e exibirModalPicoMapa', () {
    const picos = [
      MapaPicoViewModel.deValores(
        id: 'bau',
        nome: 'Pedra do Baú',
        latitude: -22.688,
        longitude: -45.660,
        totalSetores: 4,
        totalEscaladas: 30,
      ),
      MapaPicoViewModel.deValores(
        id: 'sem_coord',
        nome: 'Sem Coordenada',
      ),
    ];

    testWidgets('gera apenas pinos nas faixas macro/regional e acopla rótulo desacoplado sem consumo de toque na faixa local', (
      tester,
    ) async {
      final downloads = ValueNotifier<Map<String, double>>(const {});
      addTearDown(downloads.dispose);

      late Set<Marker> marcadoresMacro;
      late Set<Marker> marcadoresRegional;
      late Set<Marker> marcadoresLocal;
      late Set<Marker> marcadoresLocalSemRotulo;

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: Builder(
            builder: (context) {
              marcadoresMacro = construirMarcadoresMapaGlobal(
                context: context,
                picos: picos,
                picosEmDownload: downloads,
                aoBaixar: (_) {},
                aoAbrir: (_) {},
                iconeMacro: BitmapDescriptor.defaultMarkerWithHue(
                  BitmapDescriptor.hueRed,
                ),
                iconeRegional: BitmapDescriptor.defaultMarkerWithHue(
                  BitmapDescriptor.hueOrange,
                ),
                iconeLocal: BitmapDescriptor.defaultMarkerWithHue(
                  BitmapDescriptor.hueYellow,
                ),
                iconesRotulo: {
                  'bau': BitmapDescriptor.defaultMarkerWithHue(
                    BitmapDescriptor.hueAzure,
                  ),
                },
                zoomAtual: 4.0,
              );

              marcadoresRegional = construirMarcadoresMapaGlobal(
                context: context,
                picos: picos,
                picosEmDownload: downloads,
                aoBaixar: (_) {},
                zoomAtual: 7.5,
              );

              marcadoresLocal = construirMarcadoresMapaGlobal(
                context: context,
                picos: picos,
                picosEmDownload: downloads,
                aoBaixar: (_) {},
                iconesRotulo: {
                  'bau': BitmapDescriptor.defaultMarkerWithHue(
                    BitmapDescriptor.hueAzure,
                  ),
                },
                faixaZoom: FaixaZoomMapa.local,
              );

              marcadoresLocalSemRotulo = construirMarcadoresMapaGlobal(
                context: context,
                picos: picos,
                picosEmDownload: downloads,
                aoBaixar: (_) {},
                iconesRotulo: const {},
                faixaZoom: FaixaZoomMapa.local,
              );

              return const SizedBox.shrink();
            },
          ),
        ),
      );

      expect(marcadoresMacro, hasLength(1));
      expect(marcadoresMacro.first.markerId.value, 'bau');
      expect(marcadoresMacro.first.zIndexInt, 2);
      expect(marcadoresMacro.first.anchor, const Offset(0.5, 0.94));

      expect(marcadoresRegional, hasLength(1));
      expect(marcadoresRegional.first.markerId.value, 'bau');

      expect(marcadoresLocal, hasLength(2));
      final pino = marcadoresLocal.firstWhere((m) => m.markerId.value == 'bau');
      final rotulo =
          marcadoresLocal.firstWhere((m) => m.markerId.value == 'bau_rotulo');
      expect(pino.zIndexInt, 2);
      expect(rotulo.zIndexInt, 1);
      expect(rotulo.consumeTapEvents, isFalse);
      expect(rotulo.anchor, const Offset(0.5, 2.8));

      // Sem ícone em cache para o setor/pico, mantém apenas o pino sem null check
      expect(marcadoresLocalSemRotulo, hasLength(1));
    });

    testWidgets('toque no marcador abre BottomSheet com CragCard e aciona callbacks de download e abertura', (
      tester,
    ) async {
      final downloads = ValueNotifier<Map<String, double>>(const {});
      addTearDown(downloads.dispose);

      MapaPicoViewModel? picoBaixado;
      MapaPicoViewModel? picoAberto;
      late Set<Marker> marcadores;

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: Scaffold(
            body: Builder(
              builder: (context) {
                marcadores = construirMarcadoresMapaGlobal(
                  context: context,
                  picos: const [
                    MapaPicoViewModel.deValores(
                      id: 'bau',
                      nome: 'Pedra do Baú',
                      latitude: -22.688,
                      longitude: -45.660,
                      estaBaixado: false,
                      totalSetores: 4,
                      totalEscaladas: 30,
                    ),
                  ],
                  picosEmDownload: downloads,
                  aoBaixar: (pico) => picoBaixado = pico,
                  aoAbrir: (pico) => picoAberto = pico,
                );
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );

      // Abre modal tocando no pino e aciona download
      marcadores.first.onTap?.call();
      await tester.pumpAndSettle();

      expect(find.byType(CragCard), findsOneWidget);
      final cardDownload = tester.widget<CragCard>(find.byType(CragCard));
      cardDownload.onDownload();
      await tester.pumpAndSettle();

      expect(picoBaixado?.id, 'bau');
      expect(find.byType(CragCard), findsNothing);

      // Abre modal novamente, valida botão fechar explícito >= 48x48 e reabre para abertura do pico
      marcadores.first.onTap?.call();
      await tester.pumpAndSettle();
      final btnFecharPico = find.byKey(const Key('btn_fechar_modal_pico_mapa'));
      expect(btnFecharPico, findsOneWidget);
      final tamFechar = tester.getSize(btnFecharPico);
      expect(tamFechar.width, greaterThanOrEqualTo(48.0));
      expect(tamFechar.height, greaterThanOrEqualTo(48.0));
      await tester.tap(btnFecharPico);
      await tester.pumpAndSettle();
      expect(find.byType(CragCard), findsNothing);

      marcadores.first.onTap?.call();
      await tester.pumpAndSettle();
      final cardAbrir = tester.widget<CragCard>(find.byType(CragCard));
      cardAbrir.onOpen?.call();
      await tester.pumpAndSettle();

      expect(picoAberto?.id, 'bau');
      expect(find.byType(CragCard), findsNothing);
    });
  });
}
