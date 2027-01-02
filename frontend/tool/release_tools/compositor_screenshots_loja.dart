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
    '${dirFontesApp.path}/Montserrat-Medium.ttf',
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

ui.Paragraph _construirParagrafoTitulo({
  required String texto,
  required String familia,
  required ui.TextDirection direcao,
  required double tamanhoFonte,
  required double larguraMaxima,
}) {
  final builder = ui.ParagraphBuilder(
    ui.ParagraphStyle(
      textAlign: ui.TextAlign.center,
      textDirection: direcao,
      maxLines: 2,
      fontFamily: familia,
      fontSize: tamanhoFonte,
      fontWeight: ui.FontWeight.w500,
    ),
  )
    ..pushStyle(
      ui.TextStyle(
        color: const ui.Color(0xFF111315),
        fontFamily: familia,
        fontFamilyFallback: const <String>[
          'Montserrat',
          'NotoSansArabic',
          'NotoSansJP',
        ],
        fontSize: tamanhoFonte,
        fontWeight: ui.FontWeight.w500,
        height: direcao == ui.TextDirection.rtl ? 1.32 : 1.16,
      ),
    )
    ..addText(texto);
  return builder.build()..layout(ui.ParagraphConstraints(width: larguraMaxima));
}

void _desenharBotaoLateral({
  required ui.Canvas canvas,
  required ui.Rect retangulo,
  required double raio,
}) {
  final rrect = ui.RRect.fromRectAndCorners(
    retangulo,
    topRight: ui.Radius.circular(raio),
    bottomRight: ui.Radius.circular(raio),
  );
  final paint = ui.Paint()
    ..shader = ui.Gradient.linear(
      retangulo.topCenter,
      retangulo.bottomCenter,
      const <ui.Color>[
        ui.Color(0xFF62666C),
        ui.Color(0xFF2A2D32),
        ui.Color(0xFF4C5056),
        ui.Color(0xFF1F2226),
      ],
      const <double>[0.0, 0.35, 0.72, 1.0],
    );
  canvas.drawRRect(rrect, paint);
  canvas.drawRRect(
    rrect,
    ui.Paint()
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = const ui.Color(0x44000000),
  );
}

void _desenharCameraFrontal({
  required ui.Canvas canvas,
  required ui.Offset centro,
  required double raio,
}) {
  // Aro escuro da perfuração na tela.
  canvas.drawCircle(centro, raio, ui.Paint()..color = const ui.Color(0xFF0A0C0F));
  // Anel metálico interno discreto.
  canvas.drawCircle(
    centro,
    raio * 0.78,
    ui.Paint()
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = raio * 0.14
      ..color = const ui.Color(0xFF20252C),
  );
  // Núcleo óptico da lente.
  canvas.drawCircle(
    centro,
    raio * 0.56,
    ui.Paint()..color = const ui.Color(0xFF06090D),
  );
  // Reflexo azulado antirreflexo da lente.
  canvas.drawCircle(
    centro,
    raio * 0.52,
    ui.Paint()
      ..shader = ui.Gradient.radial(
        centro.translate(-raio * 0.16, -raio * 0.16),
        raio * 0.55,
        const <ui.Color>[
          ui.Color(0x66498BB3),
          ui.Color(0x22234C6B),
          ui.Color(0x00000000),
        ],
        const <double>[0.0, 0.55, 1.0],
      ),
  );
  // Ponto especular suave no vidro.
  canvas.drawCircle(
    centro.translate(-raio * 0.18, -raio * 0.18),
    raio * 0.13,
    ui.Paint()..color = const ui.Color(0x77CBE7FF),
  );
}

/// Compõe um screenshot final de loja no estilo estúdio limpo de referência:
/// fundo branco puro (`#FFFFFF`), título centralizado grande e nítido em 1–2 linhas
/// (respeitando `TextDirection.rtl` em árabe sem espaçamento extra entre glifos) e
/// mockup realista de smartphone escuro metálico sangrando suavemente na borda inferior.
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

  // 1. Fundo branco puro de estúdio.
  canvas.drawRect(
    ui.Rect.fromLTWH(0, 0, w, h),
    ui.Paint()..color = const ui.Color(0xFFFFFFFF),
  );

  // 2. Proporção vertical da faixa do título adaptada à razão de aspecto da loja.
  final proporcaoTelaAlta = (h / w) > 2.0;
  final topoMoldura = h * (proporcaoTelaAlta ? 0.195 : 0.215);

  // 3. Título centralizado em até 2 linhas, com ajuste automático para idiomas longos.
  final familia = selecionarFamiliaFontePorIdioma(idioma);
  final direcao = idioma.ehRtl ? ui.TextDirection.rtl : ui.TextDirection.ltr;
  final margemHorizontal = w * 0.085;
  final larguraTexto = w - (margemHorizontal * 2);

  final tamanhoInicial = idioma.codigoBase == 'ja' ? w * 0.074 : w * 0.092;
  var tamanhoFonte = tamanhoInicial;
  final tamanhoMinimo = w * 0.052;
  var paragrafoTitulo = _construirParagrafoTitulo(
    texto: legenda.titulo,
    familia: familia,
    direcao: direcao,
    tamanhoFonte: tamanhoFonte,
    larguraMaxima: larguraTexto,
  );
  while (paragrafoTitulo.didExceedMaxLines && tamanhoFonte > tamanhoMinimo) {
    tamanhoFonte =
        (tamanhoFonte - w * 0.005).clamp(tamanhoMinimo, tamanhoInicial);
    paragrafoTitulo = _construirParagrafoTitulo(
      texto: legenda.titulo,
      familia: familia,
      direcao: direcao,
      tamanhoFonte: tamanhoFonte,
      larguraMaxima: larguraTexto,
    );
  }

  final topoTexto = ((topoMoldura - paragrafoTitulo.height) / 2)
      .clamp(h * 0.025, topoMoldura - paragrafoTitulo.height);
  canvas.drawParagraph(paragrafoTitulo, ui.Offset(margemHorizontal, topoTexto));

  // 4. Geometria do smartphone realista sangrando além da borda inferior do canvas.
  final larguraMoldura = w * 0.885;
  final esquerdaMoldura = (w - larguraMoldura) / 2;
  final sangriaInferior = w * 0.15;
  final retExterno = ui.Rect.fromLTWH(
    esquerdaMoldura,
    topoMoldura,
    larguraMoldura,
    (h - topoMoldura) + sangriaInferior,
  );
  final raioExterno = w * 0.084;
  final rrectExterno = ui.RRect.fromRectAndRadius(
    retExterno,
    ui.Radius.circular(raioExterno),
  );

  // Sombra ambiente suave sob o chassi do aparelho.
  canvas.drawRRect(
    rrectExterno.shift(ui.Offset(0, w * 0.012)),
    ui.Paint()
      ..color = const ui.Color(0x24000000)
      ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, w * 0.022),
  );

  // Botões físicos laterais direitos (volume e liga/desliga).
  final larguraBotao = w * 0.010;
  final xBotao = retExterno.right - w * 0.002;
  _desenharBotaoLateral(
    canvas: canvas,
    retangulo: ui.Rect.fromLTWH(
      xBotao,
      topoMoldura + h * 0.135,
      larguraBotao,
      h * 0.095,
    ),
    raio: w * 0.004,
  );
  _desenharBotaoLateral(
    canvas: canvas,
    retangulo: ui.Rect.fromLTWH(
      xBotao,
      topoMoldura + h * 0.258,
      larguraBotao,
      h * 0.052,
    ),
    raio: w * 0.004,
  );

  // Camada externa escura + anel metálico titânio escovado + chanfro interno.
  canvas.drawRRect(
    rrectExterno,
    ui.Paint()..color = const ui.Color(0xFF1A1C20),
  );

  final rrectMetal = ui.RRect.fromRectAndRadius(
    retExterno.deflate(w * 0.003),
    ui.Radius.circular(raioExterno - w * 0.003),
  );
  canvas.drawRRect(
    rrectMetal,
    ui.Paint()
      ..shader = ui.Gradient.linear(
        retExterno.topLeft,
        retExterno.topRight,
        const <ui.Color>[
          ui.Color(0xFF3E4248),
          ui.Color(0xFF6B7077),
          ui.Color(0xFF2B2E33),
          ui.Color(0xFF1F2227),
          ui.Color(0xFF5D6269),
          ui.Color(0xFF2E3137),
        ],
        const <double>[0.0, 0.14, 0.32, 0.68, 0.86, 1.0],
      ),
  );

  final rrectChanfro = ui.RRect.fromRectAndRadius(
    retExterno.deflate(w * 0.011),
    ui.Radius.circular(raioExterno - w * 0.011),
  );
  canvas.drawRRect(
    rrectChanfro,
    ui.Paint()..color = const ui.Color(0xFF0E1013),
  );
  canvas.drawRRect(
    rrectChanfro,
    ui.Paint()
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = w * 0.0022
      ..color = const ui.Color(0x38FFFFFF),
  );

  // Moldura de vidro preto ao redor do display.
  final retVidro = retExterno.deflate(w * 0.015);
  final rrectVidro = ui.RRect.fromRectAndRadius(
    retVidro,
    ui.Radius.circular(raioExterno - w * 0.015),
  );
  canvas.drawRRect(
    rrectVidro,
    ui.Paint()..color = const ui.Color(0xFF08090B),
  );

  // Área útil da tela com recorte arredondado e escala proporcional sem distorção.
  final retTela = retExterno.deflate(w * 0.026);
  final rrectTela = ui.RRect.fromRectAndRadius(
    retTela,
    ui.Radius.circular(w * 0.056),
  );

  canvas.save();
  canvas.clipRRect(rrectTela);
  canvas.drawRect(retTela, ui.Paint()..color = const ui.Color(0xFF0F1114));

  final imgW = imagemBruta.width.toDouble();
  final imgH = imagemBruta.height.toDouble();
  final srcRect = ui.Rect.fromLTWH(0, 0, imgW, imgH);
  final alturaVisivelTela = h - retTela.top;
  final alturaAjustadaLargura = imgH * (retTela.width / imgW);

  final ui.Rect dstRect;
  if (alturaAjustadaLargura >= alturaVisivelTela) {
    // Captura vertical de smartphone: preserva 100% da largura ancorada no topo sem distorcer.
    dstRect = ui.Rect.fromLTWH(
      retTela.left,
      retTela.top,
      retTela.width,
      alturaAjustadaLargura,
    );
  } else {
    // Fallback BoxFit.cover para capturas curtas/quadradas, evitando faixas vazias no rodapé.
    final larguraAjustadaAltura = imgW * (alturaVisivelTela / imgH);
    dstRect = ui.Rect.fromLTWH(
      retTela.left + (retTela.width - larguraAjustadaAltura) / 2,
      retTela.top,
      larguraAjustadaAltura,
      alturaVisivelTela,
    );
  }

  canvas.drawImageRect(
    imagemBruta,
    srcRect,
    dstRect,
    ui.Paint()..filterQuality = ui.FilterQuality.high,
  );

  // Câmera frontal centralizada (punch-hole) integrada ao topo da tela.
  _desenharCameraFrontal(
    canvas: canvas,
    centro: ui.Offset(w / 2, retTela.top + w * 0.036),
    raio: w * 0.019,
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
