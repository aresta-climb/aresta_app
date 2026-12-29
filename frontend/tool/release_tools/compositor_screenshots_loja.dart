// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:frontend/aresta_api/openapi/generated/dart/idiomas_oficiais.dart';

import 'validador_lojas_e_release_notes.dart';

/// Dimensões extraídas diretamente do cabeçalho IHDR de um arquivo PNG válido.
class DimensoesPng {
  final int largura;
  final int altura;

  const DimensoesPng({required this.largura, required this.altura});
}

/// Lê as dimensões (largura x altura) diretamente do cabeçalho IHDR de [bytesPng].
DimensoesPng lerDimensoesPng(Uint8List bytesPng) {
  const assinatura = <int>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
  if (bytesPng.length < 24) {
    throw const FormatException('Bytes insuficientes para cabeçalho PNG.');
  }
  for (var i = 0; i < assinatura.length; i++) {
    if (bytesPng[i] != assinatura[i]) {
      throw const FormatException('Assinatura PNG inválida.');
    }
  }
  final view = ByteData.sublistView(bytesPng, 16, 24);
  return DimensoesPng(
    largura: view.getUint32(0, Endian.big),
    altura: view.getUint32(4, Endian.big),
  );
}

/// Seleciona a família tipográfica principal para o compositor de acordo com o idioma oficial.
String selecionarFamiliaFontePorIdioma(MetadadosIdiomaAresta idioma) {
  if (idioma.codigoBase == 'ar') return 'NotoSansArabic';
  if (idioma.codigoBase == 'ja') return 'NotoSansJP';
  return 'Montserrat';
}

Future<void> _carregarArquivoFonte(String caminho, String familia) async {
  final arquivo = File(caminho);
  if (!arquivo.existsSync()) {
    throw StateError('Arquivo de fonte obrigatório ausente: $caminho');
  }
  final bytes = await arquivo.readAsBytes();
  await ui.loadFontFromList(bytes, fontFamily: familia);
}

/// Carrega explicitamente via `ui.loadFontFromList` as fontes reais `.ttf` necessárias
/// para renderização de Latim (`Montserrat`), Árabe RTL (`NotoSansArabic`) e opcionalmente
/// Japonês (`NotoSansJP`, baixada fora do binário de produção no CI em [dirFontesCjk]).
Future<List<String>> carregarFontesCompositor({
  required Directory dirFontesApp,
  Directory? dirFontesCjk,
}) async {
  final familias = <String>[];

  await _carregarArquivoFonte(
    '${dirFontesApp.path}/Montserrat-Regular.ttf',
    'Montserrat',
  );
  await _carregarArquivoFonte(
    '${dirFontesApp.path}/Montserrat-Bold.ttf',
    'Montserrat',
  );
  familias.add('Montserrat');

  await _carregarArquivoFonte(
    '${dirFontesApp.path}/NotoSansArabic-Regular.ttf',
    'NotoSansArabic',
  );
  await _carregarArquivoFonte(
    '${dirFontesApp.path}/NotoSansArabic-Bold.ttf',
    'NotoSansArabic',
  );
  familias.add('NotoSansArabic');

  if (dirFontesCjk != null) {
    await _carregarArquivoFonte(
      '${dirFontesCjk.path}/NotoSansJP-Regular.ttf',
      'NotoSansJP',
    );
    await _carregarArquivoFonte(
      '${dirFontesCjk.path}/NotoSansJP-Bold.ttf',
      'NotoSansJP',
    );
    familias.add('NotoSansJP');
  }

  return familias;
}

/// Compõe um screenshot final de loja com fundo escuro em gradiente, moldura arredondada
/// e legenda localizada (respeitando `TextDirection.rtl` em árabe e zero espaçamento entre letras).
Future<Uint8List> comporScreenshotLoja({
  required Uint8List bytesCapturaBruta,
  required LegendaScreenshotIdioma legenda,
  required MetadadosIdiomaAresta idioma,
  required int larguraAlvo,
  required int alturaAlvo,
}) async {
  final codec = await ui.instantiateImageCodec(bytesCapturaBruta);
  final frame = await codec.getNextFrame();
  final imagemBruta = frame.image;

  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(
    recorder,
    ui.Rect.fromLTWH(0, 0, larguraAlvo.toDouble(), alturaAlvo.toDouble()),
  );

  final w = larguraAlvo.toDouble();
  final h = alturaAlvo.toDouble();

  // Fundo escuro com gradiente sutil e destaque laranja Aresta.
  final fundoPaint = ui.Paint()
    ..shader = ui.Gradient.linear(
      ui.Offset.zero,
      ui.Offset(0, h),
      const <ui.Color>[
        ui.Color(0xFF0E141B),
        ui.Color(0xFF16222E),
        ui.Color(0xFF0B1016),
      ],
      const <double>[0.0, 0.55, 1.0],
    );
  canvas.drawRect(ui.Rect.fromLTWH(0, 0, w, h), fundoPaint);

  final barraAcento = ui.RRect.fromRectAndRadius(
    ui.Rect.fromCenter(
      center: ui.Offset(w / 2, h * 0.045),
      width: w * 0.14,
      height: h * 0.005,
    ),
    const ui.Radius.circular(8),
  );
  canvas.drawRRect(
    barraAcento,
    ui.Paint()..color = const ui.Color(0xFFFF6B35),
  );

  // Legenda localizada sem espaçamento extra entre caracteres para preservar ligaduras árabes.
  final familia = selecionarFamiliaFontePorIdioma(idioma);
  final direcao = idioma.ehRtl ? ui.TextDirection.rtl : ui.TextDirection.ltr;
  final margemHorizontal = w * 0.08;
  final larguraTexto = w - (margemHorizontal * 2);

  final builderTitulo = ui.ParagraphBuilder(
    ui.ParagraphStyle(
      textAlign: ui.TextAlign.center,
      textDirection: direcao,
      maxLines: 2,
      fontFamily: familia,
      fontSize: w * 0.056,
      fontWeight: ui.FontWeight.w700,
    ),
  )
    ..pushStyle(
      ui.TextStyle(
        color: const ui.Color(0xFFF6F8FA),
        fontFamily: familia,
        fontFamilyFallback: const <String>[
          'Montserrat',
          'NotoSansArabic',
          'NotoSansJP',
        ],
        fontSize: w * 0.056,
        fontWeight: ui.FontWeight.w700,
        height: 1.2,
      ),
    )
    ..addText(legenda.titulo);
  final paragrafoTitulo = builderTitulo.build()
    ..layout(ui.ParagraphConstraints(width: larguraTexto));

  final topoTitulo = h * 0.075;
  canvas.drawParagraph(paragrafoTitulo, ui.Offset(margemHorizontal, topoTitulo));

  final builderSubtitulo = ui.ParagraphBuilder(
    ui.ParagraphStyle(
      textAlign: ui.TextAlign.center,
      textDirection: direcao,
      maxLines: 3,
      fontFamily: familia,
      fontSize: w * 0.033,
      fontWeight: ui.FontWeight.w400,
    ),
  )
    ..pushStyle(
      ui.TextStyle(
        color: const ui.Color(0xFFB8C4D0),
        fontFamily: familia,
        fontFamilyFallback: const <String>[
          'Montserrat',
          'NotoSansArabic',
          'NotoSansJP',
        ],
        fontSize: w * 0.033,
        fontWeight: ui.FontWeight.w400,
        height: 1.35,
      ),
    )
    ..addText(legenda.subtitulo);
  final paragrafoSubtitulo = builderSubtitulo.build()
    ..layout(ui.ParagraphConstraints(width: larguraTexto));

  final topoSubtitulo = topoTitulo + paragrafoTitulo.height + (h * 0.015);
  canvas.drawParagraph(
    paragrafoSubtitulo,
    ui.Offset(margemHorizontal, topoSubtitulo),
  );

  // Moldura do dispositivo contendo a captura real do emulador.
  final topoMoldura = topoSubtitulo + paragrafoSubtitulo.height + (h * 0.035);
  final margemInferior = h * 0.045;
  final alturaDisponivel = (h - topoMoldura - margemInferior).clamp(100.0, h);
  final larguraMoldura = w * 0.80;
  final retanguloExterno = ui.Rect.fromLTWH(
    (w - larguraMoldura) / 2,
    topoMoldura,
    larguraMoldura,
    alturaDisponivel,
  );
  final raioExterno = ui.Radius.circular(w * 0.055);
  final rrectExterno = ui.RRect.fromRectAndRadius(retanguloExterno, raioExterno);

  canvas.drawRRect(
    rrectExterno,
    ui.Paint()..color = const ui.Color(0xFF05080B),
  );
  canvas.drawRRect(
    rrectExterno,
    ui.Paint()
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = w * 0.008
      ..color = const ui.Color(0xFF334150),
  );

  final espessuraBorda = w * 0.014;
  final retanguloTela = retanguloExterno.deflate(espessuraBorda);
  final rrectTela = ui.RRect.fromRectAndRadius(
    retanguloTela,
    ui.Radius.circular(w * 0.042),
  );

  canvas.save();
  canvas.clipRRect(rrectTela);
  final srcRect = ui.Rect.fromLTWH(
    0,
    0,
    imagemBruta.width.toDouble(),
    imagemBruta.height.toDouble(),
  );
  canvas.drawImageRect(
    imagemBruta,
    srcRect,
    retanguloTela,
    ui.Paint()..filterQuality = ui.FilterQuality.high,
  );
  canvas.restore();

  final picture = recorder.endRecording();
  final imagemFinal = await picture.toImage(larguraAlvo, alturaAlvo);
  final byteData = await imagemFinal.toByteData(format: ui.ImageByteFormat.png);

  imagemBruta.dispose();
  imagemFinal.dispose();
  picture.dispose();

  if (byteData == null) {
    throw StateError('Falha ao codificar imagem composta em PNG.');
  }
  return byteData.buffer.asUint8List();
}

/// Compõe o lote completo dos 9 idiomas x 5 telas para Google Play (`1080x1920`)
/// e App Store Connect (`1320x2868`), retornando a quantidade total de PNGs gerados (90).
Future<int> comporLoteScreenshotsLojas({
  required Directory dirMetadados,
  required Directory dirBrutos,
  required Directory dirSaida,
  required Directory dirFontesApp,
  Directory? dirFontesCjk,
  bool escalasReduzidasTeste = false,
  ConfiguracaoUrlsProdutoLojas configUrls = const ConfiguracaoUrlsProdutoLojas(),
  bool exigirCroquiReferencia = true,
}) async {
  final validacao = validarFichasLojas(
    dirMetadados,
    configUrls: configUrls,
    exigirCroquiReferencia: exigirCroquiReferencia,
  );
  if (!validacao.valido || validacao.roteiro == null) {
    throw StateError(
      'Fichas/roteiro inválidos para composição:\n${validacao.erros.join('\n')}',
    );
  }

  await carregarFontesCompositor(
    dirFontesApp: dirFontesApp,
    dirFontesCjk: dirFontesCjk,
  );

  final roteiro = validacao.roteiro!;
  final larguraPlay = escalasReduzidasTeste ? 108 : roteiro.larguraGooglePlay;
  final alturaPlay = escalasReduzidasTeste ? 192 : roteiro.alturaGooglePlay;
  final larguraIos = escalasReduzidasTeste ? 132 : roteiro.larguraAppStore69;
  final alturaIos = escalasReduzidasTeste ? 286 : roteiro.alturaAppStore69;

  var totalGerados = 0;
  for (final idioma in catalogoIdiomasOficiaisAresta) {
    final dirPlayLocale = Directory(
      '${dirSaida.path}/google_play/screenshots/${idioma.localeGooglePlay}',
    )..createSync(recursive: true);
    final dirIosLocale = Directory(
      '${dirSaida.path}/app_store/screenshots/${idioma.localeAppStore}',
    )..createSync(recursive: true);

    for (var i = 0; i < roteiro.telas.length; i++) {
      final tela = roteiro.telas[i];
      final ordem = (i + 1).toString().padLeft(2, '0');
      final arquivoBruto = File(
        '${dirBrutos.path}/${idioma.codigoBcp47}/${tela.id}.png',
      );
      if (!arquivoBruto.existsSync()) {
        throw StateError(
          'Captura bruta obrigatória ausente: ${arquivoBruto.path}',
        );
      }
      final bytesBrutos = await arquivoBruto.readAsBytes();
      final legenda = tela.legendasPorBcp47[idioma.codigoBcp47]!;

      final pngPlay = await comporScreenshotLoja(
        bytesCapturaBruta: bytesBrutos,
        legenda: legenda,
        idioma: idioma,
        larguraAlvo: larguraPlay,
        alturaAlvo: alturaPlay,
      );
      await File('${dirPlayLocale.path}/${ordem}_${tela.id}.png')
          .writeAsBytes(pngPlay);
      totalGerados++;

      final pngIos = await comporScreenshotLoja(
        bytesCapturaBruta: bytesBrutos,
        legenda: legenda,
        idioma: idioma,
        larguraAlvo: larguraIos,
        alturaAlvo: alturaIos,
      );
      await File(
        '${dirIosLocale.path}/${ordem}_APP_IPHONE_67_${tela.id}.png',
      ).writeAsBytes(pngIos);
      totalGerados++;
    }
  }
  return totalGerados;
}
