// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/pages/mapas_carrossel.dart';
import 'package:frontend/navigation/arvore_navegacao.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/pages/mapa_interativo.dart';

/// PNG válido 1x1 transparente para renderização determinística de imagens em testes de widget.
final Uint8List _kImagemTransparentePng = Uint8List.fromList([
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
  0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
  0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
  0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
  0x42, 0x60, 0x82,
]);

// Dummy widget to inject as MapasCarrosselPage's mapBuilder to avoid complex MapHelper dependencies in tests.
class DummyMapaInterativo extends StatelessWidget {
  final int index;
  const DummyMapaInterativo(this.index, {super.key});

  @override
  Widget build(BuildContext context) {
    return Text('MapaInterativo $index');
  }
}

void main() {
  group('MapasCarrosselPage - Carrossel de Mapas', () {
    testWidgets('Renders properly with multiple maps', (tester) async {
      final pico = Pico()..nome = 'Pico Teste';

      final mapas = [
        const CarrosselItemData(mapaCaminhoImagem: 'map1.png'),
        const CarrosselItemData(mapaCaminhoImagem: 'map2.png'),
        const CarrosselItemData(mapaCaminhoImagem: 'map3.png'),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: MapasCarrosselPage(
            pico: pico,
            cragId: '1',
            mapas: mapas,
            initialIndex: 0,
            mapBuilder: (context, index, item) => DummyMapaInterativo(index),
          ),
        ),
      );

      // Should render the first map
      expect(find.text('MapaInterativo 0'), findsOneWidget);
      expect(find.text('MapaInterativo 1'), findsNothing);

      // Should render the pagination text
      expect(find.text('01 de 03'), findsOneWidget);

      // Verify that the new AppBar is present instead of just a floating widget
      expect(find.byType(AppBar), findsOneWidget);
    });

    testWidgets('Toca no botão de voltar da AppBar e aciona retorno de navegação', (tester) async {
      final pico = Pico()..nome = 'Pico Teste';
      final mapas = [
        const CarrosselItemData(mapaCaminhoImagem: 'map1.png'),
        const CarrosselItemData(mapaCaminhoImagem: 'map2.png'),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MapasCarrosselPage(
              pico: pico,
              cragId: '1',
              mapas: mapas,
              initialIndex: 0,
              mapBuilder: (context, index, item) => DummyMapaInterativo(index),
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.arrow_back), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pump();
    });

    testWidgets('Navigation arrows work correctly', (tester) async {
      final pico = Pico()..nome = 'Pico Teste';
      final mapas = [
        const CarrosselItemData(mapaCaminhoImagem: 'map1.png'),
        const CarrosselItemData(mapaCaminhoImagem: 'map2.png'),
        const CarrosselItemData(mapaCaminhoImagem: 'map3.png'),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: MapasCarrosselPage(
            pico: pico,
            cragId: '1',
            mapas: mapas,
            initialIndex: 1, // Start in the middle
            mapBuilder: (context, index, item) => DummyMapaInterativo(index),
          ),
        ),
      );

      expect(find.text('02 de 03'), findsOneWidget);
      expect(find.text('MapaInterativo 1'), findsOneWidget);

      // Click Right
      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pumpAndSettle();

      expect(find.text('03 de 03'), findsOneWidget);
      expect(find.text('MapaInterativo 2'), findsOneWidget);

      // Click Right again (should do nothing because we are at the end)
      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pumpAndSettle();
      expect(find.text('03 de 03'), findsOneWidget);

      // Click Left x 2
      await tester.tap(find.byIcon(Icons.chevron_left));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.chevron_left));
      await tester.pumpAndSettle();

      expect(find.text('01 de 03'), findsOneWidget);
      expect(find.text('MapaInterativo 0'), findsOneWidget);

      // Click Left again (should do nothing because we are at the beginning)
      await tester.tap(find.byIcon(Icons.chevron_left));
      await tester.pumpAndSettle();
      await tester.pumpAndSettle();
      expect(find.text('01 de 03'), findsOneWidget);
    });

    testWidgets('Updates page when initialIndex changes in didUpdateWidget', (
      tester,
    ) async {
      final pico = Pico()..nome = 'Pico Teste';
      final mapas = [
        const CarrosselItemData(mapaCaminhoImagem: 'map1.png'),
        const CarrosselItemData(mapaCaminhoImagem: 'map2.png'),
        const CarrosselItemData(mapaCaminhoImagem: 'map3.png'),
      ];

      Widget buildCarousel(int initialIndex) {
        return MaterialApp(
          home: MapasCarrosselPage(
            pico: pico,
            cragId: '1',
            mapas: mapas,
            initialIndex: initialIndex,
            mapBuilder: (context, index, item) => DummyMapaInterativo(index),
          ),
        );
      }

      await tester.pumpWidget(buildCarousel(0));
      expect(find.text('01 de 03'), findsOneWidget);
      expect(find.text('MapaInterativo 0'), findsOneWidget);

      // Update widget with new initialIndex (simulating clicking "Ver mapas (N)" again)
      await tester.pumpWidget(buildCarousel(2));
      await tester.pumpAndSettle();

      expect(find.text('03 de 03'), findsOneWidget);
      expect(find.text('MapaInterativo 2'), findsOneWidget);
    });

    testWidgets(
      'Renders simple map properly without carousel UI when only 1 map is provided',
      (tester) async {
        final pico = Pico()..nome = 'Pico Teste';
        final mapas = [const CarrosselItemData(mapaCaminhoImagem: 'map1.png')];

        await tester.pumpWidget(
          MaterialApp(
            home: MapasCarrosselPage(
              pico: pico,
              cragId: '1',
              mapas: mapas,
              initialIndex: 0,
              mapBuilder: (context, index, item) => DummyMapaInterativo(index),
            ),
          ),
        );

        // Should render the first map
        expect(find.text('MapaInterativo 0'), findsOneWidget);

        // Should NOT render any pagination text
        expect(find.text('01 de 01'), findsNothing);
        expect(find.text('01 de 03'), findsNothing);

        // Should NOT render chevron buttons
        expect(find.byIcon(Icons.chevron_left), findsNothing);
        expect(find.byIcon(Icons.chevron_right), findsNothing);

        // Should NOT have a PageView (since we just return the builder)
        expect(find.byType(PageView), findsNothing);
      },
    );
    testWidgets(
      'Renders single map with hideAppBar=false when only 1 map is provided (using default builder)',
      (tester) async {
        final mapa = Mapa()..caminhoImagemMapa = 'map1.png';
        final pico = Pico()
          ..nome = 'Pico Teste'
          ..mapasGerais = (ArquivoMapas()
            ..conteudo = (ColecaoDeMapas()..mapas.add(mapa)));
        final mapas = [const CarrosselItemData(mapaCaminhoImagem: 'map1.png')];

        await tester.pumpWidget(
          MaterialApp(
            home: MapasCarrosselPage(
              pico: pico,
              cragId: '1',
              mapas: mapas,
              initialIndex: 0,
              // Not providing mapBuilder so it uses _defaultMapBuilder
              imageProviderOverride: MemoryImage(
                Uint8List(0),
              ), // Avoid real image loading
            ),
          ),
        );

        // Should render the first map using MapaInterativoPage
        expect(find.byType(MapaInterativoPage), findsOneWidget);

        final mapaPage = tester.widget<MapaInterativoPage>(
          find.byType(MapaInterativoPage),
        );

        // hideAppBar should be false because there is only 1 map and no carousel UI is wrapping it
        expect(mapaPage.hideAppBar, isFalse);
      },
    );

    testWidgets(
      'TDD 1.3: _defaultMapBuilder passes popOnActionIfOriginal: false to MapaInterativoPage',
      (tester) async {
        final mapa1 = Mapa()..caminhoImagemMapa = 'map1.png';
        final mapa2 = Mapa()..caminhoImagemMapa = 'map2.png';
        final pico = Pico()
          ..nome = 'Pico Teste'
          ..mapasGerais = (ArquivoMapas()
            ..conteudo = (ColecaoDeMapas()..mapas.addAll([mapa1, mapa2])));
        final mapas = [
          const CarrosselItemData(mapaCaminhoImagem: 'map1.png'),
          const CarrosselItemData(mapaCaminhoImagem: 'map2.png'),
        ];

        await tester.pumpWidget(
          MaterialApp(
            home: MapasCarrosselPage(
              pico: pico,
              cragId: '1',
              mapas: mapas,
              initialIndex: 0,
              imageProviderOverride: MemoryImage(Uint8List(0)),
            ),
          ),
        );

        // Should render the first map using MapaInterativoPage
        expect(find.byType(MapaInterativoPage), findsOneWidget);

        final mapaPage = tester.widget<MapaInterativoPage>(
          find.byType(MapaInterativoPage),
        );
        expect(mapaPage.popOnActionIfOriginal, isFalse);
      },
    );

    testWidgets(
      'TDD: didUpdateWidget deve reconstruir e propagar novos dados e provedores de imagem para MapaInterativoPage',
      (tester) async {
        final mapa1 = Mapa()..caminhoImagemMapa = 'map1.png';
        final mapa2 = Mapa()..caminhoImagemMapa = 'map2.png';
        final picoInicial = Pico()
          ..nome = 'Pico Teste'
          ..mapasGerais = (ArquivoMapas()
            ..conteudo = (ColecaoDeMapas()..mapas.addAll([mapa1, mapa2])));
        final mapas = [
          const CarrosselItemData(mapaCaminhoImagem: 'map1.png'),
          const CarrosselItemData(mapaCaminhoImagem: 'map2.png'),
        ];

        final provedorInicial = MemoryImage(Uint8List.fromList([1, 2, 3]));
        final provedorAtualizado = MemoryImage(Uint8List.fromList([4, 5, 6]));

        Widget construirCarrossel({
          required Pico pico,
          required ImageProvider imagemProvedor,
        }) {
          return MaterialApp(
            home: MapasCarrosselPage(
              pico: pico,
              cragId: '1',
              mapas: mapas,
              initialIndex: 0,
              imageProviderOverride: imagemProvedor,
            ),
          );
        }

        // 1. Renderiza inicialmente com o primeiro provedor
        await tester.pumpWidget(
          construirCarrossel(
            pico: picoInicial,
            imagemProvedor: provedorInicial,
          ),
        );
        await tester.pump();

        expect(find.byType(MapaInterativoPage), findsOneWidget);
        var paginaMapa = tester.widget<MapaInterativoPage>(
          find.byType(MapaInterativoPage),
        );
        expect(paginaMapa.imageProviderOverride, equals(provedorInicial));

        // 2. Simula a atualização do widget pai durante Live Reload com novo provedor
        final picoAtualizado = Pico()
          ..nome = 'Pico Teste Atualizado'
          ..mapasGerais = (ArquivoMapas()
            ..conteudo = (ColecaoDeMapas()..mapas.addAll([mapa1, mapa2])));

        await tester.pumpWidget(
          construirCarrossel(
            pico: picoAtualizado,
            imagemProvedor: provedorAtualizado,
          ),
        );
        await tester.pump();

        // 3. Deve ter reconstruído os filhos propagando o novo provedor
        paginaMapa = tester.widget<MapaInterativoPage>(
          find.byType(MapaInterativoPage),
        );
        expect(paginaMapa.imageProviderOverride, equals(provedorAtualizado));
      },
    );

    testWidgets(
      'TDD: Carrossel deve isolar traçados de mapas diferentes que compartilham o mesmo ponto.id',
      (tester) async {
        final pontoMapa1 = Mapa_PontoDeInteresse(
          id: 'linha_1',
          linha: LinhaTrajeto(
            estilo: LinhaTrajeto_EstiloTraco.SOLIDO,
            compilado: DadosCompiladosLinha(
              caminhoSvg: 'M 0 0 L 100 100',
              caixaDelimitadora: BoundingRetangulo(
                x: 50,
                y: 50,
                comprimento: 100,
                largura: 100,
              ),
            ),
          ),
        );

        final pontoMapa2 = Mapa_PontoDeInteresse(
          id: 'linha_1',
          linha: LinhaTrajeto(
            estilo: LinhaTrajeto_EstiloTraco.SOLIDO,
            compilado: DadosCompiladosLinha(
              caminhoSvg: 'M 500 500 L 900 900',
              caixaDelimitadora: BoundingRetangulo(
                x: 700,
                y: 700,
                comprimento: 400,
                largura: 400,
              ),
            ),
          ),
        );

        final mapa1 = Mapa()
          ..caminhoImagemMapa = 'imagens/mapa1.png'
          ..larguraMapa = 1000
          ..alturaMapa = 1000
          ..pontosDeInteresse.add(pontoMapa1);

        final mapa2 = Mapa()
          ..caminhoImagemMapa = 'imagens/mapa2.png'
          ..larguraMapa = 1000
          ..alturaMapa = 1000
          ..pontosDeInteresse.add(pontoMapa2);

        final pico = Pico()
          ..nome = 'Pico Teste'
          ..mapasGerais = (ArquivoMapas()
            ..conteudo = (ColecaoDeMapas()..mapas.addAll([mapa1, mapa2])));

        final mapas = [
          const CarrosselItemData(mapaCaminhoImagem: 'imagens/mapa1.png'),
          const CarrosselItemData(mapaCaminhoImagem: 'imagens/mapa2.png'),
        ];

        await tester.pumpWidget(
          MaterialApp(
            home: MapasCarrosselPage(
              pico: pico,
              cragId: '1',
              mapas: mapas,
              initialIndex: 0,
              imageProviderOverride: MemoryImage(Uint8List(0)),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Mapa 1 ativo inicialmente
        expect(find.text('01 de 02'), findsOneWidget);

        // Avança para o Mapa 2
        final botaoProximo = find.byIcon(Icons.chevron_right);
        expect(botaoProximo, findsOneWidget);
        await tester.tap(botaoProximo);
        await tester.pumpAndSettle();

        expect(find.text('02 de 02'), findsOneWidget);
        expect(find.byType(MapaInterativoPage), findsOneWidget);

        final customPaints = tester.widgetList<CustomPaint>(find.byType(CustomPaint));
        final markerPainter = customPaints
            .map((cp) => cp.painter)
            .whereType<MarkerPainter>()
            .firstWhere((p) => p.isLinha);

        expect(markerPainter.chaveCache, equals('imagens/mapa2.png#linha_1'));
      },
    );

    testWidgets(
      'dispara preCarregarNoDisco em segundo plano para todas as páginas ao carregar o carrossel',
      (tester) async {
        final pico = Pico()..nome = 'Pico Teste';
        final mapas = [
          const CarrosselItemData(mapaCaminhoImagem: 'mapa_c1.png'),
          const CarrosselItemData(mapaCaminhoImagem: 'mapa_c2.png'),
          const CarrosselItemData(mapaCaminhoImagem: 'mapa_c3.png'),
        ];

        final caminhosBaixados = <String>[];

        await tester.pumpWidget(
          MaterialApp(
            home: MapasCarrosselPage(
              pico: pico,
              cragId: 'crag_carrossel',
              mapas: mapas,
              initialIndex: 0,
              mapBuilder: (context, index, item) => DummyMapaInterativo(index),
              preCarregadorDisco: ({required String picoId, required String caminho}) async {
                caminhosBaixados.add(caminho);
                return null;
              },
            ),
          ),
        );

        await tester.pump();
        expect(caminhosBaixados, equals(['mapa_c1.png', 'mapa_c2.png', 'mapa_c3.png']));
      },
    );

    testWidgets(
      'permanece resiliente se o pré-carregamento falhar ou o widget for descartado rapidamente',
      (tester) async {
        final pico = Pico()..nome = 'Pico Teste';
        final mapas = [
          const CarrosselItemData(mapaCaminhoImagem: 'mapa_c1.png'),
          const CarrosselItemData(mapaCaminhoImagem: 'mapa_c2.png'),
        ];

        final completer = Completer<File?>();

        await tester.pumpWidget(
          MaterialApp(
            home: MapasCarrosselPage(
              pico: pico,
              cragId: 'crag_carrossel',
              mapas: mapas,
              initialIndex: 0,
              mapBuilder: (context, index, item) => DummyMapaInterativo(index),
              preCarregadorDisco: ({required String picoId, required String caminho}) {
                return completer.future;
              },
            ),
          ),
        );

        await tester.pump();
        expect(find.text('MapaInterativo 0'), findsOneWidget);

        // Descarta o widget antes da conclusão do Future
        await tester.pumpWidget(const SizedBox.shrink());
        completer.completeError(const SocketException('Sem internet'));
        await tester.pump();
        // Não deve lançar exceções não tratadas
      },
    );

    testWidgets(
      'TDD: Carrossel repassa escaladaContextNome para MapaInterativoPage focando na via correta quando POI é compartilhado',
      (tester) async {
        final pontoCompartilhado = Mapa_PontoDeInteresse(
          id: 'poi_compartilhado',
          retangulo: BoundingRetangulo(
            x: 100,
            y: 100,
            comprimento: 50,
            largura: 50,
          ),
        );

        final esc1 = Escalada(
          viaEsportiva: ViaEsportiva(
            nome: 'Via 1',
            dificuldade: GrauVia_GrauVia.BR_5,
          ),
        );
        final esc2 = Escalada(
          viaEsportiva: ViaEsportiva(
            nome: 'Via 2',
            dificuldade: GrauVia_GrauVia.BR_6,
          ),
        );

        final mapa = Mapa()
          ..caminhoImagemMapa = 'imagens/mapa_setor.png'
          ..larguraMapa = 1000
          ..alturaMapa = 800
          ..pontosDeInteresse.add(pontoCompartilhado)
          ..referencias.addAll([
            Mapa_Referencia(
              setor: 'Setor A',
              escalada: 'Via 1',
              ids: ['poi_compartilhado'],
            ),
            Mapa_Referencia(
              setor: 'Setor A',
              escalada: 'Via 2',
              ids: ['poi_compartilhado'],
            ),
          ]);

        final setor = Setor()
          ..nome = 'Setor A'
          ..escaladas.addAll([esc1, esc2]);

        final pico = Pico()
          ..nome = 'Pico Teste'
          ..setoresOuGrupos.add(
            SetorOuGrupo()..setor = (ArquivoSetor()..conteudo = setor),
          );

        // Adiciona o mapa ao setor no pico
        setor.mapas.add(mapa);

        final mapas = [
          const CarrosselItemData(
            mapaCaminhoImagem: 'imagens/mapa_setor.png',
            setorContextNome: 'Setor A',
            escaladaContextNome: 'Via 2',
            initialSelectedId: 'poi_compartilhado',
          ),
        ];

        await tester.pumpWidget(
          MaterialApp(
            home: MapasCarrosselPage(
              pico: pico,
              cragId: 'crag_teste',
              mapas: mapas,
              initialIndex: 0,
              imageProviderOverride: MemoryImage(Uint8List(0)),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // O card exibido deve ser o da 'Via 2', e NÃO da 'Via 1'
        expect(find.text('Via 2'), findsOneWidget);
        expect(find.text('Via 1'), findsNothing);
      },
    );
  });

  group('Swipe Horizontal e Transição Animada no MapasCarrosselPage', () {
    Pico criarPicoComMapasGerais(List<String> caminhos) {
      final colecao = ColecaoDeMapas();
      for (final caminho in caminhos) {
        colecao.mapas.add(
          Mapa()
            ..caminhoImagemMapa = caminho
            ..larguraMapa = 1000
            ..alturaMapa = 1000,
        );
      }
      return Pico()
        ..nome = 'Pico Swipe'
        ..mapasGerais = (ArquivoMapas()..conteudo = colecao);
    }

    testWidgets(
      'permite trocar de mapa arrastando para esquerda e direita em visao panoramica (1.0x) com MapaInterativoPage real',
      (tester) async {
        final caminhos = ['mapa_1.png', 'mapa_2.png', 'mapa_3.png'];
        final pico = criarPicoComMapasGerais(caminhos);
        final itens = caminhos
            .map((c) => CarrosselItemData(mapaCaminhoImagem: c))
            .toList();

        await tester.pumpWidget(
          MaterialApp(
            home: MapasCarrosselPage(
              pico: pico,
              cragId: 'crag_swipe',
              mapas: itens,
              initialIndex: 0,
              imageProviderOverride: MemoryImage(_kImagemTransparentePng),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('01 de 03'), findsOneWidget);

        // Arrasta mais de 50% para a esquerda -> avança para o mapa 02
        await tester.drag(find.byType(PageView), const Offset(-450, 0));
        await tester.pumpAndSettle();
        expect(find.text('02 de 03'), findsOneWidget);

        // Arrasta lentamente menos de 50% -> volta para a página atual (02 de 03)
        await tester.drag(find.byType(PageView), const Offset(-80, 0));
        await tester.pumpAndSettle();
        expect(find.text('02 de 03'), findsOneWidget);

        // Fling rápido para a esquerda (mesmo curto) -> avança para o mapa 03
        await tester.fling(find.byType(PageView), const Offset(-120, 0), 900);
        await tester.pumpAndSettle();
        expect(find.text('03 de 03'), findsOneWidget);

        // Fling rápido para a direita (mesmo curto) -> volta para o mapa 02
        await tester.fling(find.byType(PageView), const Offset(120, 0), 900);
        await tester.pumpAndSettle();
        expect(find.text('02 de 03'), findsOneWidget);

        // Arrasta mais de 50% para a direita -> volta para o mapa 01
        await tester.drag(find.byType(PageView), const Offset(450, 0));
        await tester.pumpAndSettle();
        expect(find.text('01 de 03'), findsOneWidget);
      },
    );

    testWidgets(
      'permite swipe nativo quando mapBuilder customizado nao usa InteractiveViewer',
      (tester) async {
        final pico = Pico()..nome = 'Pico Custom';
        final itens = const [
          CarrosselItemData(mapaCaminhoImagem: 'm1.png'),
          CarrosselItemData(mapaCaminhoImagem: 'm2.png'),
        ];

        await tester.pumpWidget(
          MaterialApp(
            home: MapasCarrosselPage(
              pico: pico,
              cragId: 'crag_custom',
              mapas: itens,
              initialIndex: 0,
              mapBuilder: (context, index, item) => DummyMapaInterativo(index),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('01 de 02'), findsOneWidget);
        expect(find.text('MapaInterativo 0'), findsOneWidget);

        await tester.drag(find.byType(PageView), const Offset(-450, 0));
        await tester.pumpAndSettle();

        expect(find.text('02 de 02'), findsOneWidget);
        expect(find.text('MapaInterativo 1'), findsOneWidget);
      },
    );

    testWidgets(
      'bloqueia swipe quando mapa ativo esta ampliado e reabilita apos recentralizar',
      (tester) async {
        final caminhos = ['mapa_1.png', 'mapa_2.png'];
        final pico = criarPicoComMapasGerais(caminhos);
        final itens = caminhos
            .map((c) => CarrosselItemData(mapaCaminhoImagem: c))
            .toList();

        await tester.pumpWidget(
          MaterialApp(
            home: MapasCarrosselPage(
              pico: pico,
              cragId: 'crag_zoom_lock',
              mapas: itens,
              initialIndex: 0,
              imageProviderOverride: MemoryImage(_kImagemTransparentePng),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Duplo toque amplia o Mapa 1 para 3.5x
        final centro = tester.getCenter(find.byType(InteractiveViewer).first);
        await tester.tapAt(centro);
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tapAt(centro);
        await tester.pumpAndSettle();

        // Arrasta horizontalmente enquanto ampliado -> deve fazer pan e NÃO trocar de mapa
        await tester.drag(find.byType(InteractiveViewer).first, const Offset(-450, 0));
        await tester.pumpAndSettle();
        expect(find.text('01 de 02'), findsOneWidget);

        // Toca no botão de recentralizar para voltar a 1.0x
        await tester.tap(find.byIcon(Icons.my_location));
        await tester.pumpAndSettle();

        // Agora o swipe deve trocar normalmente para o Mapa 2
        await tester.drag(find.byType(InteractiveViewer).first, const Offset(-450, 0));
        await tester.pumpAndSettle();
        expect(find.text('02 de 02'), findsOneWidget);
      },
    );

    testWidgets(
      'isola estado de zoom por pagina e permite trocar com transicao animada nas setas mesmo ampliado',
      (tester) async {
        final caminhos = ['mapa_1.png', 'mapa_2.png', 'mapa_3.png'];
        final pico = criarPicoComMapasGerais(caminhos);
        final itens = caminhos
            .map((c) => CarrosselItemData(mapaCaminhoImagem: c))
            .toList();

        await tester.pumpWidget(
          MaterialApp(
            home: MapasCarrosselPage(
              pico: pico,
              cragId: 'crag_isolamento',
              mapas: itens,
              initialIndex: 0,
              imageProviderOverride: MemoryImage(_kImagemTransparentePng),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Amplia o Mapa 1 via duplo toque
        final centro = tester.getCenter(find.byType(InteractiveViewer).first);
        await tester.tapAt(centro);
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tapAt(centro);
        await tester.pumpAndSettle();

        // Toca na seta '>' mesmo com Mapa 1 ampliado: inicia transição suave (não instantânea)
        await tester.tap(find.byIcon(Icons.chevron_right));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        // Durante a animação (~100ms de 280ms), a página está em transição intermediária
        final pageView = tester.widget<PageView>(find.byType(PageView));
        expect(pageView.controller!.page, greaterThan(0.0));
        expect(pageView.controller!.page, lessThan(1.0));

        await tester.pumpAndSettle();
        expect(find.text('02 de 03'), findsOneWidget);

        // No Mapa 2 (1.0x), o swipe funciona normalmente apesar de o Mapa 1 continuar ampliado
        await tester.drag(find.byType(InteractiveViewer).last, const Offset(-450, 0));
        await tester.pumpAndSettle();
        expect(find.text('03 de 03'), findsOneWidget);
      },
    );

    testWidgets(
      'cancela arrasto de pagina ao iniciar pinca com dois dedos em 1.0x e aplica zoom no mapa',
      (tester) async {
        final caminhos = ['mapa_1.png', 'mapa_2.png'];
        final pico = criarPicoComMapasGerais(caminhos);
        final itens = caminhos
            .map((c) => CarrosselItemData(mapaCaminhoImagem: c))
            .toList();

        await tester.pumpWidget(
          MaterialApp(
            home: MapasCarrosselPage(
              pico: pico,
              cragId: 'crag_pinca_carrossel',
              mapas: itens,
              initialIndex: 0,
              imageProviderOverride: MemoryImage(_kImagemTransparentePng),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final centro = tester.getCenter(find.byType(InteractiveViewer).first);
        final dedo1 = await tester.startGesture(centro - const Offset(30, 0));
        await tester.pump();
        await dedo1.moveBy(const Offset(-40, 0));
        await tester.pump();

        // Encosta segundo dedo e faz pinça para ampliar
        final dedo2 = await tester.startGesture(centro + const Offset(30, 0));
        await tester.pump();
        await dedo1.moveBy(const Offset(-80, 0));
        await dedo2.moveBy(const Offset(80, 0));
        await tester.pump();

        await dedo1.up();
        await dedo2.up();
        await tester.pumpAndSettle();

        // Deve permanecer no Mapa 1 e ter aplicado zoom > 1.01
        expect(find.text('01 de 02'), findsOneWidget);
        final viewer = tester.widget<InteractiveViewer>(
          find.byType(InteractiveViewer).first,
        );
        expect(
          viewer.transformationController!.value.getMaxScaleOnAxis(),
          greaterThan(1.01),
        );
      },
    );

    testWidgets(
      'arrastar horizontalmente no card flutuante de multiplas vias alterna apenas a via sem mover o carrossel',
      (tester) async {
        final ponto = Mapa_PontoDeInteresse(
          id: 'poi_multiplo',
          circulo: BoundingCirculo(x: 500, y: 500, raio: 60),
        );
        final viaA = Escalada(
          viaEsportiva: ViaEsportiva(
            nome: 'Via Alfa',
            dificuldade: GrauVia_GrauVia.BR_5,
          ),
        );
        final viaB = Escalada(
          viaEsportiva: ViaEsportiva(
            nome: 'Via Beta',
            dificuldade: GrauVia_GrauVia.BR_6,
          ),
        );

        final mapa1 = Mapa()
          ..caminhoImagemMapa = 'imagens/mapa_multi_1.png'
          ..larguraMapa = 1000
          ..alturaMapa = 1000
          ..pontosDeInteresse.add(ponto)
          ..referencias.addAll([
            Mapa_Referencia(
              setor: 'Setor Card',
              escalada: 'Via Alfa',
              ids: ['poi_multiplo'],
            ),
            Mapa_Referencia(
              setor: 'Setor Card',
              escalada: 'Via Beta',
              ids: ['poi_multiplo'],
            ),
          ]);
        final mapa2 = Mapa()
          ..caminhoImagemMapa = 'imagens/mapa_multi_2.png'
          ..larguraMapa = 1000
          ..alturaMapa = 1000;

        final setor = Setor()
          ..nome = 'Setor Card'
          ..escaladas.addAll([viaA, viaB])
          ..mapas.addAll([mapa1, mapa2]);
        final pico = Pico()
          ..nome = 'Pico Card'
          ..setoresOuGrupos.add(
            SetorOuGrupo()..setor = (ArquivoSetor()..conteudo = setor),
          );

        final itens = const [
          CarrosselItemData(
            mapaCaminhoImagem: 'imagens/mapa_multi_1.png',
            setorContextNome: 'Setor Card',
          ),
          CarrosselItemData(
            mapaCaminhoImagem: 'imagens/mapa_multi_2.png',
            setorContextNome: 'Setor Card',
          ),
        ];

        await tester.pumpWidget(
          MaterialApp(
            home: MapasCarrosselPage(
              pico: pico,
              cragId: 'crag_card_swipe',
              mapas: itens,
              initialIndex: 0,
              imageProviderOverride: MemoryImage(_kImagemTransparentePng),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Toca no marcador para abrir o card flutuante com Via Alfa e Via Beta
        await tester.tap(find.byKey(const Key('marker_poi_multiplo')));
        await tester.pumpAndSettle();

        expect(find.text('Via Alfa'), findsOneWidget);
        expect(find.text('01 de 02'), findsOneWidget);

        // Faz swipe horizontal sobre o card flutuante -> troca para Via Beta sem mudar de página
        await tester.fling(find.text('Via Alfa'), const Offset(-300, 0), 1000);
        await tester.pumpAndSettle();

        expect(find.text('Via Beta'), findsOneWidget);
        expect(find.text('01 de 02'), findsOneWidget);
      },
    );

    testWidgets(
      'dispara novo pre-carregamento quando a lista de mapas e atualizada em didUpdateWidget',
      (tester) async {
        final pico = Pico()..nome = 'Pico Update';
        final caminhosBaixados = <String>[];

        Widget construir(List<CarrosselItemData> itens) {
          return MaterialApp(
            home: MapasCarrosselPage(
              pico: pico,
              cragId: 'crag_update',
              mapas: itens,
              initialIndex: 0,
              mapBuilder: (context, index, item) => DummyMapaInterativo(index),
              preCarregadorDisco: ({
                required String picoId,
                required String caminho,
              }) async {
                caminhosBaixados.add(caminho);
                return null;
              },
            ),
          );
        }

        await tester.pumpWidget(
          construir(const [
            CarrosselItemData(mapaCaminhoImagem: 'm1.png'),
            CarrosselItemData(mapaCaminhoImagem: 'm2.png'),
          ]),
        );
        await tester.pump();
        expect(caminhosBaixados, equals(['m1.png', 'm2.png']));

        await tester.pumpWidget(
          construir(const [
            CarrosselItemData(mapaCaminhoImagem: 'm3.png'),
            CarrosselItemData(mapaCaminhoImagem: 'm4.png'),
          ]),
        );
        await tester.pump();
        expect(caminhosBaixados, equals(['m1.png', 'm2.png', 'm3.png', 'm4.png']));
      },
    );

    testWidgets(
      'resolve grupoContext e setorContext aninhados ao construir MapaInterativoPage no carrossel',
      (tester) async {
        final mapaSetor = Mapa()
          ..caminhoImagemMapa = 'imagens/mapa_grupo_setor.png'
          ..larguraMapa = 1000
          ..alturaMapa = 1000;
        final setor = Setor()
          ..nome = 'Setor Interno'
          ..mapas.add(mapaSetor);
        final grupo = Grupo()
          ..nome = 'Grupo Principal'
          ..setores.add(ArquivoSetor()..conteudo = setor);
        final pico = Pico()
          ..nome = 'Pico Grupo'
          ..setoresOuGrupos.add(
            SetorOuGrupo()..grupo = (ArquivoGrupo()..conteudo = grupo),
          );

        final itens = const [
          CarrosselItemData(
            mapaCaminhoImagem: 'imagens/mapa_grupo_setor.png',
            grupoContextNome: 'Grupo Principal',
            setorContextNome: 'Setor Interno',
          ),
        ];

        await tester.pumpWidget(
          MaterialApp(
            home: MapasCarrosselPage(
              pico: pico,
              cragId: 'crag_grupo',
              mapas: itens,
              initialIndex: 0,
              imageProviderOverride: MemoryImage(_kImagemTransparentePng),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final mapaPage = tester.widget<MapaInterativoPage>(
          find.byType(MapaInterativoPage),
        );
        expect(mapaPage.grupoContext?.nome, equals('Grupo Principal'));
        expect(mapaPage.setorContext?.nome, equals('Setor Interno'));
      },
    );

    testWidgets(
      'didUpdateWidget reposiciona para initialIndex quando usuário deslizou manualmente para outra página e pai reenvia o índice inicial',
      (tester) async {
        final pico = Pico()..nome = 'Pico Ressincronizar';
        const mapas = [
          CarrosselItemData(mapaCaminhoImagem: 'm1.png'),
          CarrosselItemData(mapaCaminhoImagem: 'm2.png'),
        ];

        await tester.pumpWidget(
          MaterialApp(
            home: MapasCarrosselPage(
              pico: pico,
              cragId: '1',
              mapas: mapas,
              initialIndex: 0,
              mapBuilder: (_, index, _) => DummyMapaInterativo(index),
            ),
          ),
        );
        expect(find.text('01 de 02'), findsOneWidget);

        // Usuário avança manualmente para a página 2 (initialIndex do widget ainda era 0)
        await tester.tap(find.byIcon(Icons.chevron_right));
        await tester.pumpAndSettle();
        expect(find.text('02 de 02'), findsOneWidget);

        // Atualização declarativa solicita novamente initialIndex: 0
        await tester.pumpWidget(
          MaterialApp(
            home: MapasCarrosselPage(
              pico: pico,
              cragId: '1',
              mapas: const [
                CarrosselItemData(mapaCaminhoImagem: 'm1.png'),
                CarrosselItemData(mapaCaminhoImagem: 'm2.png'),
              ],
              initialIndex: 0,
              mapBuilder: (_, index, _) => DummyMapaInterativo(index),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('01 de 02'), findsOneWidget);
        expect(find.text('MapaInterativo 0'), findsOneWidget);
      },
    );
  });
}

