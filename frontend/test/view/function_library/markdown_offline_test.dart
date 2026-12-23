// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:frontend/view/function_library/markdown_offline.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:url_launcher_platform_interface/link.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

class _UrlLauncherEspiao extends Fake
    with MockPlatformInterfaceMixin
    implements UrlLauncherPlatform {
  final List<String> urlsAbertas = [];
  bool falharNoLaunch = false;

  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    if (falharNoLaunch) {
      throw Exception('Falha simulada ao abrir navegador externo');
    }
    urlsAbertas.add(url);
    return true;
  }
}

class MockPathProviderPlatform extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  final String tempPath;
  MockPathProviderPlatform(this.tempPath);

  @override
  Future<String?> getApplicationDocumentsPath() async => tempPath;
  @override
  Future<String?> getApplicationSupportPath() async => tempPath;
  @override
  Future<String?> getLibraryPath() async => tempPath;
  @override
  Future<String?> getTemporaryPath() async => tempPath;
  @override
  Future<String?> getExternalStoragePath() async => tempPath;
  @override
  Future<List<String>?> getExternalCachePaths() async => [];
  @override
  Future<List<String>?> getExternalStoragePaths({
    StorageDirectory? type,
  }) async => [];
  @override
  Future<String?> getDownloadsPath() async => tempPath;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('offline_md_test_');
    PathProviderPlatform.instance = MockPathProviderPlatform(tempDir.path);
    EditorDeCroqui(); // Inicializa o singleton
  });

  tearDownAll(() async {
    try {
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    } catch (_) {}
  });

  // Bytes válidos de PNG de 1x1 pixel transparente
  final bytesPng1 = <int>[
    137, 80, 78, 71, 13, 10, 26, 10, 0, 0, 0, 13, 73, 72, 68, 82,
    0, 0, 0, 1, 0, 0, 0, 1, 8, 6, 0, 0, 0, 31, 21, 196, 137, 0, 0,
    0, 13, 73, 68, 65, 84, 120, 156, 99, 100, 248, 207, 80, 15, 0, 3,
    134, 1, 128, 90, 52, 125, 107, 0, 0, 0, 0, 73, 69, 78, 68, 174,
    66, 96, 130
  ];

  Future<void> bombearResolucaoMarkdown(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
    }
    await tester.pumpAndSettle();
  }

  group('OfflineMarkdown Tests', () {
    testWidgets('didUpdateWidget não expurga cache quando data e cragId forem idênticos', (
      WidgetTester tester,
    ) async {
      PaintingBinding.instance.imageCache.clear();
      PaintingBinding.instance.imageCache.clearLiveImages();

      final downloadsDir = Directory('${tempDir.path}/downloads/test_crag')
        ..createSync(recursive: true);
      final imgFile = File('${downloadsDir.path}/imagem.png');
      imgFile.writeAsBytesSync(bytesPng1);

      // Renderiza pela primeira vez
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OfflineMarkdown(
              key: const ValueKey('md_widget'),
              data: '![Imagem](imagem.png)',
              cragId: 'test_crag',
            ),
          ),
        ),
      );
      await bombearResolucaoMarkdown(tester);

      expect(PaintingBinding.instance.imageCache.liveImageCount, greaterThan(0));

      // Re-renderiza com os mesmos dados (simulando rebuild do widget pai)
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OfflineMarkdown(
              key: const ValueKey('md_widget'),
              data: '![Imagem](imagem.png)',
              cragId: 'test_crag',
            ),
          ),
        ),
      );
      await tester.pump();

      // Como data e cragId não mudaram, a imagem NÃO deve ter sido expurgada da memória
      expect(PaintingBinding.instance.imageCache.liveImageCount, greaterThan(0));

      // Agora re-renderiza com data alterada
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OfflineMarkdown(
              key: const ValueKey('md_widget'),
              data: 'Texto sem imagem',
              cragId: 'test_crag',
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      // Com a alteração de dados, as imagens anteriores devem ter sido expurgadas do cache
      expect(PaintingBinding.instance.imageCache.liveImageCount, equals(0));
    });
    testWidgets('Tocar em imagem deve abrir um modal com o botão de feedback', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OfflineMarkdown(
              data:
                  '![Imagem de teste](https://aresta-climb.github.io/aresta_serving/fake_image.png)',
              cragId: 'test_crag',
            ),
          ),
        ),
      );

      await bombearResolucaoMarkdown(tester);

      // Encontra a imagem que foi renderizada pelo markdown
      final imageFinder = find.byType(Image);
      expect(imageFinder, findsOneWidget);

      // Toca na imagem
      await tester.tap(imageFinder);
      await tester.pumpAndSettle();

      // Verifica se o dialog abriu contendo um InteractiveViewer
      expect(find.byType(InteractiveViewer), findsOneWidget);

      // Verifica se o botão de close e o de feedback estão presentes na sobreposição da imagem
      expect(find.byIcon(Icons.close), findsOneWidget);
      expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);

      // Fecha o dialog
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      expect(find.byType(InteractiveViewer), findsNothing);
    });

    testWidgets('deve renderizar tag <small> com escala reduzida e sem tags literais', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: OfflineMarkdown(
              data: 'Setor Principal <small>(grau sugerido: V4)</small>',
              cragId: 'test_crag',
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Não deve exibir as tags HTML como texto literal
      expect(find.textContaining('<small>'), findsNothing);
      expect(find.textContaining('</small>'), findsNothing);

      // Deve renderizar o texto reduzido
      expect(find.textContaining('(grau sugerido: V4)'), findsOneWidget);

      final textWidget = tester.widget<Text>(find.byType(Text));
      final spanPrincipal = textWidget.textSpan! as TextSpan;

      bool encontrouTextoReduzido = false;
      spanPrincipal.visitChildren((span) {
        if (span is TextSpan && span.text == '(grau sugerido: V4)') {
          encontrouTextoReduzido = true;
          // No OfflineMarkdown p tem fontSize: 16. Logo 80% é 12.8
          expect(span.style?.fontSize, closeTo(12.8, 0.01));
        }
        return true;
      });

      expect(encontrouTextoReduzido, isTrue);
    });

    testWidgets('bloqueia imagens Markdown com path traversal (../../) e restringe onTapLink estritamente a http/https', (
      WidgetTester tester,
    ) async {
      final launcherOriginal = UrlLauncherPlatform.instance;
      final launcherEspiao = _UrlLauncherEspiao();
      UrlLauncherPlatform.instance = launcherEspiao;
      addTearDown(() => UrlLauncherPlatform.instance = launcherOriginal);

      final segredoFora = File('${tempDir.path}/segredo.png')
        ..writeAsBytesSync(bytesPng1);
      expect(segredoFora.existsSync(), isTrue);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: OfflineMarkdown(
              data:
                  '![Escape](../../segredo.png)\n\n'
                  '[IntentMalicioso](intent://scan/#Intent;scheme=zxing;end)\n\n'
                  '[Telefone](tel:+5531999999999)\n\n'
                  '[SiteSeguro](https://arestaclimb.com/contribuir)',
              cragId: 'test_crag',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Imagem com ../../ deve ser recusada exibindo ícone broken_image
      expect(find.byIcon(Icons.broken_image), findsOneWidget);

      await tester.tap(find.text('IntentMalicioso'));
      await tester.pump();
      await tester.tap(find.text('Telefone'));
      await tester.pump();
      expect(launcherEspiao.urlsAbertas, isEmpty);

      await tester.tap(find.text('SiteSeguro'));
      await tester.pump();
      expect(
        launcherEspiao.urlsAbertas,
        equals(['https://arestaclimb.com/contribuir']),
      );

      // Falha ao lançar URL externa registra logError sem derrubar UI, e cragId inválido exibe broken_image
      launcherEspiao.falharNoLaunch = true;
      await tester.tap(find.text('SiteSeguro'));
      await tester.pump();

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: OfflineMarkdown(
              data: '![Img](imagem.png)',
              cragId: '../crag_invalido',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.broken_image), findsOneWidget);
    });

    testWidgets(
      'memoriza Future de imagem entre rebuilds do pai sem piscar CircularProgressIndicator e expurga cache no dispose',
      (WidgetTester tester) async {
        PaintingBinding.instance.imageCache.clear();
        PaintingBinding.instance.imageCache.clearLiveImages();

        final downloadsDir = Directory('${tempDir.path}/downloads/crag_pureza')
          ..createSync(recursive: true);
        File('${downloadsDir.path}/parede.png').writeAsBytesSync(bytesPng1);

        final gatilhoPai = ValueNotifier<int>(0);
        addTearDown(gatilhoPai.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ValueListenableBuilder<int>(
                valueListenable: gatilhoPai,
                builder: (context, contador, _) => Column(
                  children: [
                    Text('Rebuild $contador'),
                    const OfflineMarkdown(
                      data: '![Parede](parede.png)',
                      cragId: 'crag_pureza',
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await bombearResolucaoMarkdown(tester);
        expect(find.byType(Image), findsOneWidget);
        expect(
          PaintingBinding.instance.imageCache.liveImageCount,
          greaterThan(0),
        );

        // Rebuild do pai com mesmo data e cragId: FutureBuilder mantém snapshot resolvido sem voltar para waiting
        gatilhoPai.value++;
        await tester.pump();
        expect(find.text('Rebuild 1'), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(find.byType(Image), findsOneWidget);

        // Desmontar OfflineMarkdown deve expurgar os ImageProviders registrados em dispose()
        await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
        await tester.pump();
        expect(PaintingBinding.instance.imageCache.liveImageCount, equals(0));
      },
    );
  });
}
