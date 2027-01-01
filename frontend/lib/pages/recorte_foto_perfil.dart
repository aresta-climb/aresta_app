// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../aresta_api/openapi/generated/dart/identidade_perfil.dart';
import '../data/modelos/origem_foto_perfil.dart';
import '../idioma/controlador_idioma_app.dart';
import '../theme/cores_app.dart';
import '../view/function_library/biblioteca_funcoes_comuns.dart';
import '../widgets/perfil/seletor_origem_foto_perfil.dart';

/// Escala máxima de zoom permitida durante o enquadramento circular da foto de perfil.
const double escalaMaximaZoomRecorteFoto = 4.0;

/// Calcula o diâmetro do círculo guia de recorte proporcional à área útil [tamanhoViewport].
double calcularDiametroCirculoRecorte(Size tamanhoViewport) {
  final menorLado = math.min(tamanhoViewport.width, tamanhoViewport.height);
  return math.max(120.0, menorLado * 0.82);
}

/// Calcula a escala inicial para que o menor lado da imagem preencha integralmente o círculo guia.
double calcularEscalaBaseRecorte({
  required Size tamanhoImagem,
  required double diametroCirculo,
}) {
  final menorLadoImagem = math.min(tamanhoImagem.width, tamanhoImagem.height);
  return diametroCirculo / menorLadoImagem;
}

/// Constrói a matriz de transformação inicial centralizando a foto sobre o círculo guia.
Matrix4 criarMatrizInicialRecorte({
  required Size tamanhoViewport,
  required Size tamanhoImagem,
}) {
  final diametro = calcularDiametroCirculoRecorte(tamanhoViewport);
  final escalaBase = calcularEscalaBaseRecorte(
    tamanhoImagem: tamanhoImagem,
    diametroCirculo: diametro,
  );
  final larguraFilho = tamanhoImagem.width * escalaBase;
  final alturaFilho = tamanhoImagem.height * escalaBase;
  final tx = (tamanhoViewport.width - larguraFilho) / 2.0;
  final ty = (tamanhoViewport.height - alturaFilho) / 2.0;
  return Matrix4.translationValues(tx, ty, 0.0);
}

/// Limita a escala e a translação de [matriz] para garantir que a foto cubra 100% do
/// círculo guia em qualquer nível de zoom, impedindo faixas pretas dentro do avatar.
Matrix4 limitarMatrizRecorte(
  Matrix4 matriz, {
  required Size tamanhoViewport,
  required Size tamanhoImagem,
}) {
  final diametro = calcularDiametroCirculoRecorte(tamanhoViewport);
  final circEsq = (tamanhoViewport.width - diametro) / 2.0;
  final circTopo = (tamanhoViewport.height - diametro) / 2.0;
  final circDir = circEsq + diametro;
  final circInf = circTopo + diametro;

  final escalaBase = calcularEscalaBaseRecorte(
    tamanhoImagem: tamanhoImagem,
    diametroCirculo: diametro,
  );
  final escalaZoom = matriz
      .getMaxScaleOnAxis()
      .clamp(1.0, escalaMaximaZoomRecorteFoto)
      .toDouble();
  final larguraEscalada = tamanhoImagem.width * escalaBase * escalaZoom;
  final alturaEscalada = tamanhoImagem.height * escalaBase * escalaZoom;

  final tx = matriz.storage[12]
      .clamp(circDir - larguraEscalada, circEsq)
      .toDouble();
  final ty = matriz.storage[13]
      .clamp(circInf - alturaEscalada, circTopo)
      .toDouble();

  return Matrix4.identity()
    ..storage[0] = escalaZoom
    ..storage[5] = escalaZoom
    ..storage[12] = tx
    ..storage[13] = ty;
}

/// Converte a transformação atual do [InteractiveViewer] ([matrizTransformacao]) no retângulo
/// quadrado exato (em pixels da imagem original) que está enquadrado dentro do círculo guia.
Rect calcularRetanguloRecorteImagem({
  required Size tamanhoViewport,
  required Size tamanhoImagem,
  required Matrix4 matrizTransformacao,
}) {
  final diametro = calcularDiametroCirculoRecorte(tamanhoViewport);
  final circEsq = (tamanhoViewport.width - diametro) / 2.0;
  final circTopo = (tamanhoViewport.height - diametro) / 2.0;
  final escalaBase = calcularEscalaBaseRecorte(
    tamanhoImagem: tamanhoImagem,
    diametroCirculo: diametro,
  );
  final escalaZoom = matrizTransformacao
      .getMaxScaleOnAxis()
      .clamp(1.0, escalaMaximaZoomRecorteFoto)
      .toDouble();
  final menorLadoImagem = math.min(tamanhoImagem.width, tamanhoImagem.height);
  final ladoRecorte = (diametro / (escalaZoom * escalaBase))
      .clamp(1.0, menorLadoImagem)
      .toDouble();

  final tx = matrizTransformacao.storage[12];
  final ty = matrizTransformacao.storage[13];
  final esqBruta = ((circEsq - tx) / escalaZoom) / escalaBase;
  final topoBruto = ((circTopo - ty) / escalaZoom) / escalaBase;

  final esq = esqBruta.clamp(0.0, tamanhoImagem.width - ladoRecorte).toDouble();
  final topo = topoBruto
      .clamp(0.0, tamanhoImagem.height - ladoRecorte)
      .toDouble();

  return Rect.fromLTWH(esq, topo, ladoRecorte, ladoRecorte);
}

/// Recorta [retanguloOrigem] da [imagem] decodificada para um PNG quadrado de [tamanhoSaidaPx].
Future<Uint8List?> recortarImagemParaPngQuadrado({
  required ui.Image imagem,
  required Rect retanguloOrigem,
  int tamanhoSaidaPx = tamanhoAvatarPx,
}) async {
  final gravador = ui.PictureRecorder();
  final canvas = Canvas(gravador);
  final destino = Rect.fromLTWH(
    0,
    0,
    tamanhoSaidaPx.toDouble(),
    tamanhoSaidaPx.toDouble(),
  );
  canvas.drawImageRect(
    imagem,
    retanguloOrigem,
    destino,
    Paint()..filterQuality = FilterQuality.high,
  );
  final imagemRecortada = await gravador.endRecording().toImage(
    tamanhoSaidaPx,
    tamanhoSaidaPx,
  );
  try {
    final dados = await imagemRecortada.toByteData(
      format: ui.ImageByteFormat.png,
    );
    return dados?.buffer.asUint8List();
  } finally {
    imagemRecortada.dispose();
  }
}

/// Abre a tela cheia de recorte circular em Pure Flutter sobre o navegador raiz,
/// retornando os bytes PNG `512x512` recortados ou `null` quando cancelado.
Future<Uint8List?> abrirRecorteFotoPerfil(
  BuildContext context, {
  required Uint8List bytesImagem,
}) {
  return Navigator.of(context, rootNavigator: true).push<Uint8List>(
    MaterialPageRoute<Uint8List>(
      fullscreenDialog: true,
      builder: (_) => PaginaRecorteFotoPerfil(bytesImagem: bytesImagem),
    ),
  );
}

/// Orquestra o fluxo completo de alteração de foto de perfil: seleção de origem
/// (Câmera ou Galeria, salvo quando [origemDireta] já foi escolhida), captura nativa,
/// recorte circular interativo em tela cheia e conversão para Data URI WebP `512x512`.
Future<String?> selecionarERecortarFotoPerfil(
  BuildContext context, {
  required Future<Uint8List?> Function(OrigemFotoPerfil origem) capturarImagem,
  required Future<String> Function(Uint8List bytesRecortados)
  converterParaDataUri,
  OrigemFotoPerfil? origemDireta,
}) async {
  final navegador = Navigator.of(context, rootNavigator: true);
  final OrigemFotoPerfil origem;
  if (origemDireta != null) {
    origem = origemDireta;
  } else {
    final acao = await exibirFolhaOrigemFotoPerfil(context);
    final origemEscolhida = acao?.origemCaptura;
    if (origemEscolhida == null) {
      return null;
    }
    origem = origemEscolhida;
  }

  final bytesBrutos = await capturarImagem(origem);
  if (bytesBrutos == null || bytesBrutos.isEmpty || !navegador.mounted) {
    return null;
  }

  final bytesRecortados = await navegador.push<Uint8List>(
    MaterialPageRoute<Uint8List>(
      fullscreenDialog: true,
      builder: (_) => PaginaRecorteFotoPerfil(bytesImagem: bytesBrutos),
    ),
  );
  if (bytesRecortados == null || bytesRecortados.isEmpty) {
    return null;
  }
  return converterParaDataUri(bytesRecortados);
}

/// Tela cheia em Pure Flutter para enquadramento circular interativo (zoom e arrasto)
/// da foto de perfil antes da compressão WebP e envio ao Cloudflare R2.
class PaginaRecorteFotoPerfil extends StatefulWidget {
  /// Bytes da imagem capturada pela câmera ou escolhida na galeria nativa.
  final Uint8List bytesImagem;

  /// Cria uma instância de [PaginaRecorteFotoPerfil].
  const PaginaRecorteFotoPerfil({super.key, required this.bytesImagem});

  @override
  State<PaginaRecorteFotoPerfil> createState() =>
      _PaginaRecorteFotoPerfilState();
}

class _PaginaRecorteFotoPerfilState extends State<PaginaRecorteFotoPerfil> {
  final TransformationController _controladorTransformacao =
      TransformationController();

  ui.Image? _imagemDecodificada;
  Size? _tamanhoViewportAtual;
  bool _exportando = false;

  @override
  void initState() {
    super.initState();
    _decodificarImagem();
  }

  Future<void> _decodificarImagem() async {
    try {
      final codec = await ui.instantiateImageCodec(widget.bytesImagem);
      final quadro = await codec.getNextFrame();
      codec.dispose();
      if (!mounted) {
        quadro.image.dispose();
        return;
      }
      setState(() {
        _imagemDecodificada = quadro.image;
      });
    } catch (_) {
      if (mounted) {
        Navigator.of(context).pop();
      }
    }
  }

  void _garantirTransformacaoInicial(Size tamanhoViewport, ui.Image imagem) {
    if (_tamanhoViewportAtual == tamanhoViewport) {
      return;
    }
    _tamanhoViewportAtual = tamanhoViewport;
    _controladorTransformacao.value = criarMatrizInicialRecorte(
      tamanhoViewport: tamanhoViewport,
      tamanhoImagem: Size(imagem.width.toDouble(), imagem.height.toDouble()),
    );
  }

  void _limitarTransformacaoAtual() {
    final imagem = _imagemDecodificada;
    final viewport = _tamanhoViewportAtual;
    if (imagem == null || viewport == null) {
      return;
    }
    final limitada = limitarMatrizRecorte(
      _controladorTransformacao.value,
      tamanhoViewport: viewport,
      tamanhoImagem: Size(imagem.width.toDouble(), imagem.height.toDouble()),
    );
    _controladorTransformacao.value = limitada;
  }

  Future<void> _confirmarRecorte() async {
    final imagem = _imagemDecodificada;
    final viewport = _tamanhoViewportAtual;
    if (_exportando || imagem == null || viewport == null) {
      return;
    }
    setState(() => _exportando = true);
    final tamanhoImagem = Size(
      imagem.width.toDouble(),
      imagem.height.toDouble(),
    );
    final matrizSegura = limitarMatrizRecorte(
      _controladorTransformacao.value,
      tamanhoViewport: viewport,
      tamanhoImagem: tamanhoImagem,
    );
    final retanguloOrigem = calcularRetanguloRecorteImagem(
      tamanhoViewport: viewport,
      tamanhoImagem: tamanhoImagem,
      matrizTransformacao: matrizSegura,
    );
    final bytesRecortados = await recortarImagemParaPngQuadrado(
      imagem: imagem,
      retanguloOrigem: retanguloOrigem,
    );
    if (!mounted) {
      return;
    }
    Navigator.of(context).pop(bytesRecortados);
  }

  @override
  void dispose() {
    _imagemDecodificada?.dispose();
    _controladorTransformacao.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;
    final textosPerfil = context.textos.perfil;
    final imagem = _imagemDecodificada;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: cores.deepBasalt,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          key: const Key('btn_cancelar_recorte_foto'),
          icon: Icon(Icons.close_rounded, color: cores.chalkWhite),
          tooltip: context.textos.comum.cancelar,
          onPressed: _exportando ? null : () => Navigator.of(context).pop(),
        ),
        title: Text(
          textosPerfil.ajustarFotoTitulo,
          style: TextStyle(
            color: cores.chalkWhite,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          buildFeedbackButton(
            context,
            color: cores.chalkWhite,
            forcarModoNeutroApp: true,
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: imagem == null
                ? Center(
                    child: CircularProgressIndicator(color: cores.rustIron),
                  )
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final viewport = Size(
                        constraints.maxWidth,
                        constraints.maxHeight,
                      );
                      final diametro = calcularDiametroCirculoRecorte(viewport);
                      final tamanhoImagem = Size(
                        imagem.width.toDouble(),
                        imagem.height.toDouble(),
                      );
                      final escalaBase = calcularEscalaBaseRecorte(
                        tamanhoImagem: tamanhoImagem,
                        diametroCirculo: diametro,
                      );
                      _garantirTransformacaoInicial(viewport, imagem);

                      return ClipRect(
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            InteractiveViewer(
                              key: const Key('visor_recorte_foto_perfil'),
                              transformationController:
                                  _controladorTransformacao,
                              constrained: false,
                              minScale: 1.0,
                              maxScale: escalaMaximaZoomRecorteFoto,
                              boundaryMargin: const EdgeInsets.all(
                                double.infinity,
                              ),
                              onInteractionUpdate: (_) =>
                                  _limitarTransformacaoAtual(),
                              onInteractionEnd: (_) =>
                                  _limitarTransformacaoAtual(),
                              child: SizedBox(
                                width: tamanhoImagem.width * escalaBase,
                                height: tamanhoImagem.height * escalaBase,
                                child: RawImage(
                                  image: imagem,
                                  fit: BoxFit.fill,
                                ),
                              ),
                            ),
                            IgnorePointer(
                              child: CustomPaint(
                                painter: _PintorMascaraCircularRecorte(
                                  diametroCirculo: diametro,
                                  corBorda: cores.chalkWhite,
                                ),
                                size: Size.infinite,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          Container(
            color: cores.deepBasalt,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      textosPerfil.ajustarFotoDica,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: cores.ashGrey, fontSize: 13),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      key: const Key('btn_confirmar_recorte_foto'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFE05A47),
                        foregroundColor: cores.chalkWhite,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: (imagem == null || _exportando)
                          ? null
                          : _confirmarRecorte,
                      child: Text(
                        textosPerfil.confirmarFotoBtn,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pinta a máscara translúcida escura com recorte circular vazado (`PathFillType.evenOdd`)
/// e aro guia centralizado sobre a prévia interativa da foto de perfil.
class _PintorMascaraCircularRecorte extends CustomPainter {
  final double diametroCirculo;
  final Color corBorda;

  const _PintorMascaraCircularRecorte({
    required this.diametroCirculo,
    required this.corBorda,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final centro = Offset(size.width / 2.0, size.height / 2.0);
    final raio = diametroCirculo / 2.0;

    final caminhoMascara = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addOval(Rect.fromCircle(center: centro, radius: raio));

    canvas.drawPath(
      caminhoMascara,
      Paint()..color = Colors.black.withValues(alpha: 0.62),
    );
    canvas.drawCircle(
      centro,
      raio,
      Paint()
        ..color = corBorda.withValues(alpha: 0.88)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
  }

  @override
  bool shouldRepaint(covariant _PintorMascaraCircularRecorte oldDelegate) =>
      oldDelegate.diametroCirculo != diametroCirculo ||
      oldDelegate.corBorda != corBorda;
}
