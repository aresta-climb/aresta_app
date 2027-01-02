// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/widgets/folha_estimativa_viagem_pico.dart';
import 'package:url_launcher/url_launcher.dart';

void main() {
  group('FolhaEstimativaViagemPico', () {
    testWidgets(
      'exibe título do pico, tempo médio em fluxo normal, distância por estrada e nota explicativa, oculta botão do Maps sem coordenadas e fecha ao tocar no botão',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(extensions: [AppColors.dark]),
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => FolhaEstimativaViagemPico.exibir(
                    context,
                    tituloPico: 'GRUTA DO BAÚ',
                    tempoMedio: '~1h',
                    distanciaEstradaKm: '54.1 km',
                  ),
                  child: const Text('Abrir'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Abrir'));
        await tester.pumpAndSettle();

        expect(find.text('Estimativa de viagem'), findsOneWidget);
        expect(find.text('GRUTA DO BAÚ'), findsOneWidget);
        expect(find.text('Tempo médio (fluxo normal)'), findsOneWidget);
        expect(find.text('~1h'), findsOneWidget);
        expect(find.text('Distância por estrada'), findsOneWidget);
        expect(find.text('54.1 km'), findsOneWidget);
        expect(find.textContaining('OpenStreetMap'), findsOneWidget);
        expect(
          find.byKey(const Key('botao_ver_transito_google_maps')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('btn_fechar_topo_folha_estimativa_viagem')),
          findsOneWidget,
        );

        await tester.tap(
          find.byKey(const Key('botao_fechar_folha_estimativa_viagem')),
        );
        await tester.pumpAndSettle();

        expect(find.text('Estimativa de viagem'), findsNothing);
      },
    );

    testWidgets(
      'exibe botão Ver trânsito no Google Maps com coordenadas válidas e abre a rota de direção externa ao tocar',
      (WidgetTester tester) async {
        Uri? uriAberta;
        LaunchMode? modoUsado;

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(extensions: [AppColors.dark]),
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => FolhaEstimativaViagemPico.exibir(
                    context,
                    tituloPico: 'GRUTA DO BAÚ',
                    tempoMedio: '~1h',
                    distanciaEstradaKm: '54.1 km',
                    latitudePico: -19.55345,
                    longitudePico: -43.98989,
                    aoAbrirUri:
                        (uri, {mode = LaunchMode.platformDefault}) async {
                          uriAberta = uri;
                          modoUsado = mode;
                          return true;
                        },
                  ),
                  child: const Text('Abrir'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Abrir'));
        await tester.pumpAndSettle();

        final botaoMaps = find.byKey(
          const Key('botao_ver_transito_google_maps'),
        );
        expect(botaoMaps, findsOneWidget);
        expect(find.text('Ver trânsito no Google Maps'), findsOneWidget);

        await tester.tap(botaoMaps);
        await tester.pumpAndSettle();

        expect(
          uriAberta.toString(),
          'https://www.google.com/maps/dir/?api=1&destination=-19.55345,-43.98989&travelmode=driving',
        );
        expect(modoUsado, LaunchMode.externalApplication);
      },
    );

    test(
      'construirUriTransitoGoogleMaps retorna null para coordenadas nulas ou (0, 0)',
      () {
        expect(
          FolhaEstimativaViagemPico.construirUriTransitoGoogleMaps(null, -43.9),
          isNull,
        );
        expect(
          FolhaEstimativaViagemPico.construirUriTransitoGoogleMaps(-19.5, null),
          isNull,
        );
        expect(
          FolhaEstimativaViagemPico.construirUriTransitoGoogleMaps(0.0, 0.0),
          isNull,
        );
      },
    );

    testWidgets(
      'exibe botão de feedback no cabeçalho e usa paleta neutra deepBasalt em vez de darkPine',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: const Scaffold(
              body: FolhaEstimativaViagemPico(
                tituloPico: 'MORRO DO CARRAPATO',
                tempoMedio: '~50 min',
                distanciaEstradaKm: '39.7 km',
                latitudePico: -19.77,
                longitudePico: -43.85,
              ),
            ),
          ),
        );

        expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);

        final botaoMaps = tester.widget<OutlinedButton>(
          find.byKey(const Key('botao_ver_transito_google_maps')),
        );
        expect(
          botaoMaps.style?.backgroundColor?.resolve({}),
          AppColors.dark.deepBasalt,
        );

        final cartoesMetrica = tester
            .widgetList<Container>(find.byType(Container))
            .where((c) {
              final deco = c.decoration;
              return deco is BoxDecoration &&
                  deco.borderRadius == BorderRadius.circular(14);
            })
            .toList();
        expect(cartoesMetrica, hasLength(2));
        for (final cartao in cartoesMetrica) {
          final deco = cartao.decoration! as BoxDecoration;
          expect(deco.color, AppColors.dark.deepBasalt);
          expect(deco.color, isNot(AppColors.dark.darkPine));
        }
      },
    );
  });
}
