// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../theme/cores_app.dart';

/// Callback para encaminhamento de erros de carregamento de assets gráficos ao ViewModel/Sentry.
typedef CallbackErroAssetMarcador = void Function(
  String mensagem,
  Object erro,
  StackTrace stackTrace,
);

/// Converte um [ByteData] gerado a partir de um canvas em um [BitmapDescriptor] com fallback seguro
/// e suporte a especificações de densidade de pixels (Retina / High-DPI).
///
/// Em dispositivos sob pressão de memória gráfica, `toByteData()` pode retornar `null`.
/// Esta função retorna [BitmapDescriptor.defaultMarker] sem disparar `Null check operator`.
BitmapDescriptor converterByteDataEmBitmap(
  ByteData? byteData, {
  double? imagePixelRatio,
  double? width,
  double? height,
}) {
  if (byteData == null) {
    return BitmapDescriptor.defaultMarker;
  }
  return BitmapDescriptor.bytes(
    byteData.buffer.asUint8List(),
    imagePixelRatio: imagePixelRatio,
    width: width,
    height: height,
  );
}

/// Gera um [BitmapDescriptor] em formato de pino (gota) contendo o logo do aplicativo,
/// com renderização vetorial em alta definição controlada por [pixelRatio].
Future<BitmapDescriptor> criarBitmapMarcadorPino(
  String caminhoImagem, {
  int tamanho = 85,
  double pixelRatio = 3.0,
  AssetBundle? bundle,
  CallbackErroAssetMarcador? aoFalharAsset,
}) async {
  final double tamanhoRaster = tamanho * pixelRatio;
  final ui.PictureRecorder gravador = ui.PictureRecorder();
  final Canvas canvas = Canvas(gravador);

  canvas.scale(pixelRatio);

  final double centroX = tamanho / 2;
  final double raioCirculo = tamanho * 0.35;
  final double centroCirculoY = tamanho * 0.4;

  final Path caminhoPino = Path()
    ..moveTo(centroX, tamanho.toDouble() - 5.0)
    ..quadraticBezierTo(
      centroX + raioCirculo,
      tamanho.toDouble() - raioCirculo,
      centroX + raioCirculo,
      centroCirculoY,
    )
    ..arcToPoint(
      Offset(centroX - raioCirculo, centroCirculoY),
      radius: Radius.circular(raioCirculo),
      clockwise: false,
    )
    ..quadraticBezierTo(
      centroX - raioCirculo,
      tamanho.toDouble() - raioCirculo,
      centroX,
      tamanho.toDouble() - 5.0,
    )
    ..close();

  canvas.drawPath(
    caminhoPino.shift(const Offset(0, 4)),
    Paint()
      ..color = Colors.black.withValues(alpha: 0.3)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0),
  );

  canvas.drawPath(
    caminhoPino,
    Paint()
      ..color = AppColors.brandColor
      ..style = PaintingStyle.fill,
  );

  final double espessuraBorda = (tamanho * 0.025).clamp(1.5, 3.0);
  canvas.drawPath(
    caminhoPino,
    Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = espessuraBorda,
  );

  final double raioInterno = raioCirculo * 0.8;
  canvas.drawCircle(
    Offset(centroX, centroCirculoY),
    raioInterno,
    Paint()..color = Colors.white,
  );

  if (caminhoImagem.isNotEmpty) {
    try {
      final bundleEfetivo = bundle ?? rootBundle;
      final ByteData dados = await bundleEfetivo.load(caminhoImagem);
      final int alvoPixels =
          (raioInterno * 2 * pixelRatio).toInt().clamp(1, 4096);
      final ui.Codec codec = await ui.instantiateImageCodec(
        dados.buffer.asUint8List(),
        targetWidth: alvoPixels,
        targetHeight: alvoPixels,
      );
      final ui.FrameInfo quadro = await codec.getNextFrame();
      final ui.Image imagem = quadro.image;

      canvas.save();
      canvas.clipPath(
        Path()
          ..addOval(
            Rect.fromCircle(
              center: Offset(centroX, centroCirculoY),
              radius: raioInterno,
            ),
          ),
      );
      canvas.drawImageRect(
        imagem,
        Rect.fromLTWH(0, 0, imagem.width.toDouble(), imagem.height.toDouble()),
        Rect.fromCircle(
          center: Offset(centroX, centroCirculoY),
          radius: raioInterno,
        ),
        Paint()..filterQuality = FilterQuality.high,
      );
      canvas.restore();
    } catch (erro, stackTrace) {
      aoFalharAsset?.call(
        'Falha ao renderizar asset no marcador do Mapa Global ($caminhoImagem)',
        erro,
        stackTrace,
      );
    }
  }

  canvas.drawCircle(
    Offset(centroX, centroCirculoY),
    raioInterno,
    Paint()
      ..color = Colors.black.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0,
  );

  final ui.Image imagemFinal = await gravador.endRecording().toImage(
        tamanhoRaster.toInt(),
        tamanhoRaster.toInt(),
      );
  final ByteData? byteData = await imagemFinal.toByteData(
    format: ui.ImageByteFormat.png,
  );

  return converterByteDataEmBitmap(
    byteData,
    imagePixelRatio: pixelRatio,
    width: tamanho.toDouble(),
    height: tamanho.toDouble(),
  );
}

/// Gera um [BitmapDescriptor] contendo exclusivamente o balão de texto compacto com
/// truncamento por reticências (`...`), projetado como rótulo flutuante desacoplado
/// acima do pino no zoom local sem criar áreas laterais transparentes de hit-test.
Future<BitmapDescriptor> criarBitmapRotuloMarcador(
  String texto, {
  double larguraMaximaTexto = 200.0,
  double pixelRatio = 3.0,
}) async {
  const double tamanhoFonte = 13.6;

  final textPainter = TextPainter(
    text: TextSpan(
      text: texto,
      style: const TextStyle(
        color: Colors.white,
        fontSize: tamanhoFonte,
        fontWeight: FontWeight.bold,
      ),
    ),
    textDirection: TextDirection.ltr,
    textAlign: TextAlign.center,
    maxLines: 1,
    ellipsis: '...',
  )..layout(maxWidth: larguraMaximaTexto);

  const double recuoHorizontal = 12.0;
  const double recuoVertical = 6.0;
  final double larguraBalao = textPainter.width + recuoHorizontal * 2;
  final double alturaBalao = textPainter.height + recuoVertical * 2;

  const double margemSombra = 4.0;
  final double larguraCanvas = larguraBalao + margemSombra * 2;
  final double alturaCanvas = alturaBalao + margemSombra * 2;

  final ui.PictureRecorder gravador = ui.PictureRecorder();
  final Canvas canvas = Canvas(gravador);
  canvas.scale(pixelRatio);

  final retanguloBalao = Rect.fromLTWH(
    margemSombra,
    margemSombra,
    larguraBalao,
    alturaBalao,
  );

  canvas.drawRRect(
    RRect.fromRectAndRadius(
      retanguloBalao.shift(const Offset(0, 2)),
      const Radius.circular(8),
    ),
    Paint()
      ..color = Colors.black.withValues(alpha: 0.3)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.0),
  );

  canvas.drawRRect(
    RRect.fromRectAndRadius(retanguloBalao, const Radius.circular(8)),
    Paint()..color = Colors.black.withValues(alpha: 0.8),
  );

  textPainter.paint(
    canvas,
    const Offset(margemSombra + recuoHorizontal, margemSombra + recuoVertical),
  );

  final ui.Image imagemRotulo = await gravador.endRecording().toImage(
        (larguraCanvas * pixelRatio).toInt(),
        (alturaCanvas * pixelRatio).toInt(),
      );
  final ByteData? byteData = await imagemRotulo.toByteData(
    format: ui.ImageByteFormat.png,
  );

  return converterByteDataEmBitmap(
    byteData,
    imagePixelRatio: pixelRatio,
    width: larguraCanvas,
    height: alturaCanvas,
  );
}
