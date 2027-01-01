// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/openapi/generated/dart/idiomas_oficiais.dart';

import '../../../tool/release_tools/compositor_screenshots_loja.dart';
import '../../../tool/release_tools/validador_lojas_e_release_notes.dart';

/// PNG 1x1 válido usado como captura bruta mínima nos testes de composição.
final Uint8List _pngBrutoMinimo = Uint8List.fromList(const <int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

Future<int> _lerPixelRgba(Uint8List bytesPng, int x, int y) async {
  final codec = await ui.instantiateImageCodec(bytesPng);
  final frame = await codec.getNextFrame();
  final imagem = frame.image;
  final dados = await imagem.toByteData(format: ui.ImageByteFormat.rawRgba);
  final largura = imagem.width;
  imagem.dispose();
  final offset = (y * largura + x) * 4;
  final r = dados!.getUint8(offset);
  final g = dados.getUint8(offset + 1);
  final b = dados.getUint8(offset + 2);
  final a = dados.getUint8(offset + 3);
  return (a << 24) | (r << 16) | (g << 8) | b;
}

Future<Uint8List> _gerarPngRetangularSolido(
  int largura,
  int altura,
  ui.Color cor,
) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(
    recorder,
    ui.Rect.fromLTWH(0, 0, largura.toDouble(), altura.toDouble()),
  );
  canvas.drawRect(
    ui.Rect.fromLTWH(0, 0, largura.toDouble(), altura.toDouble()),
    ui.Paint()..color = cor,
  );
  final picture = recorder.endRecording();
  final img = await picture.toImage(largura, altura);
  final data = await img.toByteData(format: ui.ImageByteFormat.png);
  img.dispose();
  picture.dispose();
  return data!.buffer.asUint8List();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory dirTemp;

  setUp(() {
    dirTemp = Directory.systemTemp.createTempSync('compositor_loja_test_');
  });

  tearDown(() {
    if (dirTemp.existsSync()) {
      dirTemp.deleteSync(recursive: true);
    }
  });

  group('Compositor de Screenshots das Lojas (dart:ui + Fontes Reais)', () {
    test(
      'carrega Montserrat, NotoSansArabic e NotoSansJP (via dirFontesCjk) com ui.loadFontFromList, rejeita fonte ausente e seleciona família por idioma',
      () async {
        final dirFontesApp = Directory('fonts');
        final dirCjkSimulado = Directory('${dirTemp.path}/fonts_cjk')
          ..createSync(recursive: true);
        // Usa cópias reais de .ttf válidos no diretório temporário CJK para exercitar 100% o ramo dirFontesCjk.
        File('fonts/Montserrat-Regular.ttf')
            .copySync('${dirCjkSimulado.path}/NotoSansJP-Regular.ttf');
        File('fonts/Montserrat-Bold.ttf')
            .copySync('${dirCjkSimulado.path}/NotoSansJP-Bold.ttf');

        final carregadas = await carregarFontesCompositor(
          dirFontesApp: dirFontesApp,
          dirFontesCjk: dirCjkSimulado,
        );
        expect(
          carregadas,
          containsAll(<String>['Montserrat', 'NotoSansArabic', 'NotoSansJP']),
        );

        await expectLater(
          () => carregarFontesCompositor(
            dirFontesApp: Directory('${dirTemp.path}/pasta_sem_fontes'),
          ),
          throwsA(isA<StateError>()),
        );
        expect(() => lerDimensoesPng(Uint8List(8)), throwsA(isA<FormatException>()));
        expect(() => lerDimensoesPng(Uint8List(32)), throwsA(isA<FormatException>()));

        final pt = catalogoIdiomasOficiaisAresta.firstWhere(
          (i) => i.codigoBcp47 == 'pt-BR',
        );
        final ar = catalogoIdiomasOficiaisAresta.firstWhere(
          (i) => i.codigoBcp47 == 'ar',
        );
        final ja = catalogoIdiomasOficiaisAresta.firstWhere(
          (i) => i.codigoBcp47 == 'ja',
        );

        expect(selecionarFamiliaFontePorIdioma(pt), equals('Montserrat'));
        expect(selecionarFamiliaFontePorIdioma(ar), equals('NotoSansArabic'));
        expect(selecionarFamiliaFontePorIdioma(ja), equals('NotoSansJP'));
      },
    );

    test(
      'compõe PNGs estilo referência (fundo branco, título grande, moldura realista sangrando na base) em 1080x1920 e 1320x2868 para Latim, Árabe RTL e Japonês sem letterSpacing',
      () async {
        await carregarFontesCompositor(dirFontesApp: Directory('fonts'));
        final capturaVertical = await _gerarPngRetangularSolido(
          108,
          240,
          const ui.Color(0xFF14181C),
        );

        final casos = <({MetadadosIdiomaAresta idioma, LegendaScreenshotIdioma legenda})>[
          (
            idioma: catalogoIdiomasOficiaisAresta.firstWhere((i) => i.codigoBcp47 == 'pt-BR'),
            legenda: const LegendaScreenshotIdioma(titulo: 'Acesso 100% offline'),
          ),
          (
            idioma: catalogoIdiomasOficiaisAresta.firstWhere((i) => i.codigoBcp47 == 'de'),
            legenda: const LegendaScreenshotIdioma(
              titulo: 'Detaillierte Kletterrouten offline entdecken',
            ),
          ),
          (
            idioma: catalogoIdiomasOficiaisAresta.firstWhere((i) => i.codigoBcp47 == 'ar'),
            legenda: const LegendaScreenshotIdioma(titulo: 'وصول كامل دون إنترنت'),
          ),
          (
            idioma: catalogoIdiomasOficiaisAresta.firstWhere((i) => i.codigoBcp47 == 'ja'),
            legenda: const LegendaScreenshotIdioma(titulo: '完全オフライン対応'),
          ),
        ];

        for (final caso in casos) {
          final pngPlay = await comporScreenshotLoja(
            bytesCapturaBruta: capturaVertical,
            legenda: caso.legenda,
            idioma: caso.idioma,
            larguraAlvo: larguraGooglePlayOficial,
            alturaAlvo: alturaGooglePlayOficial,
          );
          final dimPlay = lerDimensoesPng(pngPlay);
          expect(dimPlay.largura, equals(1080));
          expect(dimPlay.altura, equals(1920));
          // Topo esquerdo deve ser branco puro (#FFFFFFFF) como nas referências.
          expect(await _lerPixelRgba(pngPlay, 8, 8), equals(0xFFFFFFFF));
          // Base central deve conter a tela escura do smartphone sangrando até o rodapé.
          expect(await _lerPixelRgba(pngPlay, 540, 1915), isNot(equals(0xFFFFFFFF)));

          final pngIos = await comporScreenshotLoja(
            bytesCapturaBruta: _pngBrutoMinimo,
            legenda: caso.legenda,
            idioma: caso.idioma,
            larguraAlvo: larguraAppStore69Oficial,
            alturaAlvo: alturaAppStore69Oficial,
          );
          final dimIos = lerDimensoesPng(pngIos);
          expect(dimIos.largura, equals(1320));
          expect(dimIos.altura, equals(2868));
          expect(await _lerPixelRgba(pngIos, 8, 8), equals(0xFFFFFFFF));
          expect(await _lerPixelRgba(pngIos, 660, 2860), isNot(equals(0xFFFFFFFF)));
        }

        // Garante estaticamente ausência de letterSpacing no compositor (Princípio X).
        final fonteCompositor = File(
          'tool/release_tools/compositor_screenshots_loja.dart',
        ).readAsStringSync();
        expect(fonteCompositor.contains('letterSpacing'), isFalse);
      },
    );

    test(
      'comporLoteScreenshotsLojas gera estrutura final para os 9 idiomas (Google Play e App Store) e falha se faltar captura bruta',
      () async {
        final dirMetadados = Directory('../lojas/metadados');
        final validacao = validarFichasLojas(dirMetadados);
        expect(validacao.valido, isTrue, reason: validacao.erros.join('\n'));

        final dirBrutos = Directory('${dirTemp.path}/brutos');
        final dirSaida = Directory('${dirTemp.path}/saida');

        // Falha quando captura bruta está ausente (Fail-Fast).
        await expectLater(
          () => comporLoteScreenshotsLojas(
            dirMetadados: dirMetadados,
            dirBrutos: dirBrutos,
            dirSaida: dirSaida,
            dirFontesApp: Directory('fonts'),
            escalasReduzidasTeste: true,
          ),
          throwsA(isA<StateError>()),
        );

        // Preenche as 45 capturas brutas e gera o lote completo (90 PNGs finais).
        for (final idioma in catalogoIdiomasOficiaisAresta) {
          final dirIdioma = Directory('${dirBrutos.path}/${idioma.codigoBcp47}')
            ..createSync(recursive: true);
          for (final tela in validacao.roteiro!.telas) {
            File('${dirIdioma.path}/${tela.id}.png')
                .writeAsBytesSync(_pngBrutoMinimo);
          }
        }

        final total = await comporLoteScreenshotsLojas(
          dirMetadados: dirMetadados,
          dirBrutos: dirBrutos,
          dirSaida: dirSaida,
          dirFontesApp: Directory('fonts'),
          escalasReduzidasTeste: true,
        );
        expect(total, equals(90));

        for (final idioma in catalogoIdiomasOficiaisAresta) {
          final dirPlay = Directory(
            '${dirSaida.path}/google_play/screenshots/${idioma.localeGooglePlay}',
          );
          final dirIos = Directory(
            '${dirSaida.path}/app_store/screenshots/${idioma.localeAppStore}',
          );
          expect(dirPlay.listSync().whereType<File>().length, equals(5));
          expect(dirIos.listSync().whereType<File>().length, equals(5));
        }
      },
    );
  });
}
