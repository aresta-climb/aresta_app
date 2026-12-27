// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/indice.pb.dart';
import 'package:frontend/data/modelos/modelos_clima_pico.dart';
import 'package:frontend/services/dataset/modelos/metadados_indice.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/view/function_library/funcoes_explorar.dart';
import 'package:frontend/view/view_models/card_croqui_view_model.dart';
import 'package:frontend/services/midia/imagem_arquivo_aresta.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import '../../fakes/path_provider_platform_fake.dart';
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('CragCard exibe estatísticas resumidas por padrão e detalhadas quando solicitado', (
    WidgetTester tester,
  ) async {
    final crag = MetadadosIndice(
      id: 'crag1',
      nome: 'Pico Teste',
      precomputados: PrecomputadosResumoCroqui(
        totalSetores: 3,
        totalEscaladas: 15,
        totalBoulders: 10,
        totalEsportivas: 5,
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CragCard.deMetadados(
            metadados: crag,
            isDownloaded: false,
            downloadingCrags: ValueNotifier({}),
            onDownload: () {},
          ),
        ),
      ),
    );

    expect(find.text('3 setores • 15 escaladas'), findsOneWidget);
    expect(find.textContaining('boulders'), findsNothing);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CragCard.deMetadados(
            metadados: crag,
            isDownloaded: false,
            downloadingCrags: ValueNotifier({}),
            showDetailedStats: true,
            onDownload: () {},
          ),
        ),
      ),
    );

    expect(
      find.text('3 setores • 15 escaladas (10 boulders, 5 esportivas)'),
      findsOneWidget,
    );
  });

  testWidgets(
    'buildCragListItem aceita CardCroquiViewModel e Map sincronizando estado salvoOffline',
    (WidgetTester tester) async {
      var abriu = false;
      const card = CardCroquiViewModel.deValores(
        id: 'c1',
        titulo: 'PICO CARD',
        textoEstatisticas: '1 setor • 5 vias',
        caminhoMiniatura: '',
        salvoOffline: false,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: buildCragListItem(
              card,
              ValueNotifier<Map<String, double>>({}),
              () {},
              onOpen: () => abriu = true,
              isDownloaded: true,
            ),
          ),
        ),
      );

      expect(find.text('SALVO OFFLINE'), findsOneWidget);
      await tester.tap(find.text('PICO CARD'));
      expect(abriu, isTrue);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: buildCragListItem(
              const {'id': 'm1', 'nome': 'PICO MAPA'},
              ValueNotifier<Map<String, double>>({}),
              () {},
            ),
          ),
        ),
      );
      expect(find.text('PICO MAPA'), findsOneWidget);
    },
  );

  group('Fundo de Croqui - Redução de Resolução (Downsampling)', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('thumb_test_');
      PathProviderPlatform.instance = PathProviderPlatformFake(tempDir.path);
      EditorDeCroqui();
    });

    tearDown(() async {
      excluirDiretorioTemporarioSeguro(tempDir);
    });

    final bytesPng1 = <int>[
      137, 80, 78, 71, 13, 10, 26, 10, 0, 0, 0, 13, 73, 72, 68, 82,
      0, 0, 0, 1, 0, 0, 0, 1, 8, 6, 0, 0, 0, 31, 21, 196, 137, 0, 0,
      0, 13, 73, 68, 65, 84, 120, 156, 99, 100, 248, 207, 80, 15, 0, 3,
      134, 1, 128, 90, 52, 125, 107, 0, 0, 0, 0, 73, 69, 78, 68, 174,
      66, 96, 130
    ];

    testWidgets('buildCragBackground aplica cacheWidth na imagem remota e resolve miniatura local', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: buildCragBackground('https://cdn.arestaclimb.com/thumb.webp'),
          ),
        ),
      );
      await tester.pump();
      await tester.pumpAndSettle();

      final Image remoteImg = tester.widget(find.byType(Image));
      expect((remoteImg.image as ResizeImage).width, equals(450));

      final thumbDir = Directory('${tempDir.path}/downloads/thumbnails')
        ..createSync(recursive: true);
      File('${thumbDir.path}/crag_local.webp').writeAsBytesSync(bytesPng1);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: buildCragBackground(
              'https://serving.arestaclimb.com/v4/thumbnails/crag_local.webp',
              cragId: 'crag_local',
            ),
          ),
        ),
      );
      for (var i = 0; i < 4; i++) {
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 25)),
        );
      }
      await tester.pumpAndSettle();

      final Image localImg = tester.widget(find.byType(Image));
      final resize = localImg.image as ResizeImage;
      expect(resize.width, equals(450));
      expect(resize.imageProvider, isA<ImagemArquivoAresta>());
    });
  });

  test(
    'extrairSiglaUfPico prioriza estado oficial do índice, faz fallback para slug br_<uf>_ e nunca inventa UF por coordenadas',
    () {
      expect(
        extrairSiglaUfPico(
          id: 'pico_sc_serra',
          caminhoRelativo: '',
          estado: 'sc',
        ),
        equals('SC'),
      );
      expect(
        extrairSiglaUfPico(
          id: 'pico_norte',
          caminhoRelativo: '',
          estado: 'PA',
        ),
        equals('PA'),
      );
      expect(
        extrairSiglaUfPico(
          id: 'br_mg_serra_cipo',
          caminhoRelativo: '',
          estado: '   ',
        ),
        equals('MG'),
      );
      expect(
        extrairSiglaUfPico(
          id: 'custom_1',
          caminhoRelativo: 'croquis/br_rj_urca/compilado.binarypb',
        ),
        equals('RJ'),
      );
      expect(
        extrairSiglaUfPico(
          id: 'pico_sem_uf',
          caminhoRelativo: 'experimental/pico.binarypb',
          estado: '',
        ),
        equals(''),
      );
    },
  );

  test(
    'construirMarcadorGloboPico omite altitude sintética quando cota é nula e preserva cota real medida',
    () {
      final marcadorPadrao = construirMarcadorGloboPico(
        id: 'br_mg_cipo',
        nome: '',
        caminhoRelativo: '',
        estado: 'MG',
        latitude: -19.3,
        longitude: -43.6,
        cota: null,
        umidade: const EstadoUmidadePico.seco(),
      );
      expect(marcadorPadrao.uf, equals('MG'));
      expect(marcadorPadrao.nome, isNotEmpty);
      expect(marcadorPadrao.altitudePicoMetros, isNull);
      expect(marcadorPadrao.altitudeBaseMetros, isNull);

      final marcadorComCota = construirMarcadorGloboPico(
        id: 'br_mg_igarape',
        nome: 'Pedra Grande',
        caminhoRelativo: '',
        latitude: -20.07,
        longitude: -44.30,
        cota: const CotaAltimetricaPico(
          altitudeBaseMetros: 960,
          altitudePicoMetros: 1430,
          dimensaoGradeDem: 2,
          raioGradeDemGraus: 0.02,
          gradeDemMetros: [960, 1100, 1250, 1430],
        ),
        umidade: const EstadoUmidadePico.seco(),
      );
      expect(marcadorComCota.altitudeBaseMetros, equals(960));
      expect(marcadorComCota.dimensaoGradeDem, equals(2));

      expect(
        resolverAlvoDownloadExplorar(
          const CardCroquiViewModel.deValores(
            id: 'card_id',
            titulo: 'Serra do Cipó',
            textoEstatisticas: '',
            caminhoMiniatura: '',
            salvoOffline: false,
          ),
        ),
        equals((id: 'card_id', nome: 'Serra do Cipó')),
      );
      expect(
        resolverAlvoDownloadExplorar({'id': 'map_id', 'nome': 'Pico Mapa'}),
        equals((id: 'map_id', nome: 'Pico Mapa')),
      );
      expect(resolverAlvoDownloadExplorar('str_id').id, equals('str_id'));

      expect(
        calcularOpacidadeFundoBarraTopo(
          alturaGavetaPx: 300.0,
          alturaTelaPx: 800.0,
        ),
        equals(0.0),
      );
      expect(
        calcularOpacidadeFundoBarraTopo(
          alturaGavetaPx: 640.0,
          alturaTelaPx: 800.0,
        ),
        closeTo(0.50, 1e-4),
      );
      expect(
        calcularOpacidadeFundoBarraTopo(
          alturaGavetaPx: 760.0,
          alturaTelaPx: 800.0,
        ),
        equals(1.0),
      );

      expect(calcularLodFocoLocalizacaoUsuario(0.40), closeTo(1.58, 1e-4));
      expect(calcularLodFocoLocalizacaoUsuario(2.40), closeTo(2.40, 1e-4));

      final enqCurto = calcularEnquadramentoRotaUsuarioPico(
        usuarioLat: -19.92,
        usuarioLon: -43.94,
        picoLat: -20.07,
        picoLon: -44.32,
      );
      expect(enqCurto.destinoLat, closeTo(-19.995, 1e-3));
      expect(enqCurto.destinoLod, inInclusiveRange(1.74, 2.52));

      final enqLongo = calcularEnquadramentoRotaUsuarioPico(
        usuarioLat: -19.92,
        usuarioLon: -43.94,
        picoLat: -15.47,
        picoLon: -44.44,
      );
      expect(enqLongo.destinoLod, equals(1.74));
    },
  );

  group('Cartão de Pico na Lista (buildCragListItem)', () {
    final Map<String, dynamic> sampleCrag = {
      'nome': 'Pedra do Baú',
      'local': 'São Bento do Sapucaí, SP',
      'dataUpdate': DateTime.now()
          .subtract(const Duration(days: 2))
          .toIso8601String(),
      'isDownloaded': false,
      'thumbnailUrl': '',
    };

    testWidgets('Deve renderizar os dados do pico no card', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: buildCragListItem(
              sampleCrag,
              ValueNotifier<Map<String, double>>({}),
              () {},
            ),
          ),
        ),
      );

      expect(find.text('PEDRA DO BAÚ'), findsOneWidget);
    });

    testWidgets(
      'Deve acionar onDownload ao clicar no card se onOpen nao fornecido',
      (WidgetTester tester) async {
        var downloadChamado = false;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: buildCragListItem(
                sampleCrag,
                ValueNotifier<Map<String, double>>({}),
                () {
                  downloadChamado = true;
                },
              ),
            ),
          ),
        );

        await tester.tap(find.text('PEDRA DO BAÚ'));
        await tester.pump();

        expect(downloadChamado, isTrue);
      },
    );

    testWidgets('Deve chamar onOpen ao clicar no card se ja baixado', (
      WidgetTester tester,
    ) async {
      final downloadedCrag = Map<String, dynamic>.from(sampleCrag);
      downloadedCrag['isDownloaded'] = true;

      var openChamado = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: buildCragListItem(
              downloadedCrag,
              ValueNotifier<Map<String, double>>({}),
              () {},
              onOpen: () {
                openChamado = true;
              },
            ),
          ),
        ),
      );

      await tester.tap(find.text('PEDRA DO BAÚ'));
      await tester.pumpAndSettle();

      expect(openChamado, isTrue);
    });
  });

  group('Ícone e Miniatura do Pico (buildCragListItem)', () {
    testWidgets(
      'Deve usar FutureBuilder<ImageProvider?> (tenta carregar via ProvedorImagemAresta) se cragId existir',
      (WidgetTester tester) async {
        final Map<String, dynamic> crag = {
          'id': 'pico_offline',
          'nome': 'Pico Local',
          'thumbnailUrl':
              'https://serving.arestaclimb.com/v3/thumbnails/pico_offline.webp',
        };

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: buildCragListItem(
                crag,
                ValueNotifier<Map<String, double>>({}),
                () {},
              ),
            ),
          ),
        );

        expect(find.byType(FutureBuilder<ImageProvider?>), findsOneWidget);
      },
    );

    testWidgets(
      'Deve usar logo padrão do app se thumbnailUrl for vazia (sem imagens de rede)',
      (WidgetTester tester) async {
        final Map<String, dynamic> crag = {
          'nome': 'Pico Sem ID',
          'thumbnailUrl': '',
        };

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: buildCragListItem(
                crag,
                ValueNotifier<Map<String, double>>({}),
                () {},
              ),
            ),
          ),
        );

        expect(find.byType(FutureBuilder<ImageProvider?>), findsNothing);
        expect(find.byIcon(Icons.terrain), findsNothing);

        final imageFinder = find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName == 'assets/logo_in_app.jpg',
        );
        expect(imageFinder, findsOneWidget);
      },
    );
  });
}
