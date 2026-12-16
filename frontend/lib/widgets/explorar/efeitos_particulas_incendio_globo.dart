// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

import '../../data/modelos/modelos_clima_pico.dart';
import '../../utils/geometria_clipping_mapa.dart';
import 'controlador_camera_globo.dart';
import 'malha_relevo_lod.dart';

/// Paleta termal graduada em 4 faixas de severidade orbital (`baixo`, `moderado`, `alto`, `extremo`).
typedef PaletaIncendioGlobo = ({
  Color haloTermal,
  Color preenchimento,
  Color nucleoBrasa,
  Color fumacaDensa,
  Color fumacaDifusa,
  Color fagulha,
  Color bordaViva,
});

/// Efeitos visuais de fumaça convectiva, ondas de calor radiante, chamas orgânicas, fagulhas
/// em espiral e emblema vetorial graduados nos 4 níveis de [NivelSeveridadeIncendio].
abstract final class EfeitosParticulasIncendioGlobo {
  /// Retorna a paleta termal calibrada para os 4 níveis de [severidade] escalonada por [multiplicadorOpacidade].
  static PaletaIncendioGlobo paletaPorSeveridade(
    NivelSeveridadeIncendio severidade,
    double multiplicadorOpacidade,
  ) {
    final mult = multiplicadorOpacidade.clamp(0.15, 1.40);
    Color c(int r, int g, int b, double a) =>
        Color.fromRGBO(r, g, b, (a * mult).clamp(0.0, 1.0));

    switch (severidade) {
      case NivelSeveridadeIncendio.baixo:
        return (
          haloTermal: c(217, 119, 6, 0.16),
          preenchimento: c(146, 64, 14, 0.15),
          nucleoBrasa: c(251, 191, 36, 0.36),
          fumacaDensa: c(100, 116, 139, 0.20),
          fumacaDifusa: c(148, 163, 184, 0.10),
          fagulha: c(254, 243, 199, 0.58),
          bordaViva: c(245, 158, 11, 0.56),
        );
      case NivelSeveridadeIncendio.moderado:
        return (
          haloTermal: c(249, 115, 22, 0.28),
          preenchimento: c(194, 65, 12, 0.25),
          nucleoBrasa: c(251, 191, 36, 0.52),
          fumacaDensa: c(71, 85, 105, 0.34),
          fumacaDifusa: c(148, 163, 184, 0.18),
          fagulha: c(253, 224, 71, 0.78),
          bordaViva: c(251, 146, 60, 0.78),
        );
      case NivelSeveridadeIncendio.alto:
        return (
          haloTermal: c(239, 68, 68, 0.42),
          preenchimento: c(185, 28, 28, 0.35),
          nucleoBrasa: c(251, 146, 60, 0.68),
          fumacaDensa: c(51, 65, 85, 0.46),
          fumacaDifusa: c(148, 163, 184, 0.25),
          fagulha: c(254, 240, 138, 0.88),
          bordaViva: c(248, 113, 113, 0.88),
        );
      case NivelSeveridadeIncendio.extremo:
        return (
          haloTermal: c(239, 68, 68, 0.58),
          preenchimento: c(153, 27, 27, 0.44),
          nucleoBrasa: c(253, 224, 71, 0.84),
          fumacaDensa: c(15, 23, 42, 0.62),
          fumacaDifusa: c(100, 116, 139, 0.34),
          fagulha: c(254, 249, 195, 0.98),
          bordaViva: c(254, 240, 138, 0.96),
        );
    }
  }

  /// Amplitude lateral máxima do balanço decorativo da fumaça (fração do vetor unitário de tela).
  static const double amplitudeBalancoFumaca = 0.32;

  /// Período (segundos) de uma oscilação completa do balanço da fumaça.
  static const double periodoBalancoFumacaSegundos = 9.0;

  /// Vetor de tela do balanço suave e simétrico da pluma (PEA-0015): sem vento observado, a
  /// fumaça sobe na vertical oscilando lateralmente com média nula em cada período, para que a
  /// animação nunca sugira uma direção de vento. A fase deriva de [idIncendio] para que focos
  /// vizinhos não balancem em sincronia.
  static Offset balancoSuaveFumaca({
    required double faseSegundos,
    required String idIncendio,
  }) {
    final hashId = idIncendio.codeUnits.fold<int>(
      17,
      (acumulado, unidade) => ((acumulado * 31) + unidade) & 0x7fffffff,
    );
    final fase = (hashId % 628) / 100.0;
    final angulo =
        faseSegundos * (2 * math.pi / periodoBalancoFumacaSegundos) + fase;
    return Offset(math.sin(angulo) * amplitudeBalancoFumaca, 0);
  }

  /// Desenha a coluna volumétrica de fumaça escalonada do filete leve (`baixo`) até a coluna densa turbulenta (`extremo`).
  static void desenharColunaFumacaExterna({
    required Canvas canvas,
    required Offset origemFogo,
    required double menorLadoPx,
    required Offset dirVentoTela,
    required double fatorVel,
    required double faseSegundos,
    required NivelSeveridadeIncendio severidade,
    required PaletaIncendioGlobo paleta,
  }) {
    final empuxo = Offset(
      dirVentoTela.dx * 0.78,
      dirVentoTela.dy * 0.55 - (0.42 + 0.08 * severidade.peso),
    );
    final norm = math.max(1e-4, empuxo.distance);
    final dirPluma = empuxo / norm;
    final perp = Offset(-dirPluma.dy, dirPluma.dx);

    final escalaAlcance = 0.46 + 0.16 * severidade.peso + 0.26 * fatorVel;
    final alcancePlumaPx = (menorLadoPx * escalaAlcance).clamp(9.0, 68.0);
    final raioBasePx =
        (menorLadoPx * (0.11 + 0.025 * severidade.peso)).clamp(2.6, 13.0);
    final totalNuvens = 1 + severidade.peso * 2; // 3, 5, 7 ou 9 nuvens

    for (var i = 0; i < totalNuvens; i++) {
      final progresso =
          ((faseSegundos * 0.26 * fatorVel + i / totalNuvens) % 1.0 + 1.0) %
              1.0;
      final distancia = progresso * alcancePlumaPx;
      final serpenteio =
          math.sin(faseSegundos * 1.9 + i * 1.7 + progresso * 4.2) *
              (1.6 + progresso * (2.5 + severidade.peso * 1.1));
      final pos = origemFogo + dirPluma * distancia + perp * serpenteio;
      final raioNuvem =
          raioBasePx * (0.55 + (0.95 + 0.18 * severidade.peso) * progresso);
      final envelopeAlfa = math.sin(progresso * math.pi).clamp(0.0, 1.0) *
          (1.0 - progresso * 0.28);

      final cor =
          Color.lerp(paleta.fumacaDensa, paleta.fumacaDifusa, progresso)!;
      canvas.drawCircle(
        pos,
        raioNuvem,
        Paint()
          ..color = cor.withValues(alpha: (cor.a * envelopeAlfa).clamp(0.0, 1.0))
          ..maskFilter = MaskFilter.blur(
            BlurStyle.normal,
            (raioNuvem * 0.55).clamp(2.0, 9.5),
          ),
      );

      if (severidade == NivelSeveridadeIncendio.extremo && i.isOdd) {
        final posSecundaria =
            pos - perp * (serpenteio * 0.85) + dirPluma * (raioNuvem * 0.35);
        canvas.drawCircle(
          posSecundaria,
          raioNuvem * 0.78,
          Paint()
            ..color = paleta.fumacaDensa.withValues(
              alpha: (paleta.fumacaDensa.a * envelopeAlfa * 0.65)
                  .clamp(0.0, 1.0),
            )
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5.5),
        );
      }
    }
  }

  /// Desenha ondas concêntricas de reverberação térmica ao redor de incêndios de severidade `alto` e `extremo`.
  static void desenharOndaCalorRadiante({
    required Canvas canvas,
    required Offset centro,
    required double menorLadoPx,
    required double faseSegundos,
    required NivelSeveridadeIncendio severidade,
    required PaletaIncendioGlobo paleta,
  }) {
    if (severidade.peso < 3 || menorLadoPx < 16.0) return;
    final ondas = severidade == NivelSeveridadeIncendio.extremo ? 2 : 1;
    final raioBase = (menorLadoPx * 0.46).clamp(8.0, 44.0);

    for (var k = 0; k < ondas; k++) {
      final t = ((faseSegundos * 0.48 + k * 0.5) % 1.0 + 1.0) % 1.0;
      final raio = raioBase * (0.85 + 0.55 * t);
      final alfa = (1.0 - t) *
          (severidade == NivelSeveridadeIncendio.extremo ? 0.42 : 0.24);
      canvas.drawCircle(
        centro,
        raio,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth =
              severidade == NivelSeveridadeIncendio.extremo ? 1.35 : 0.95
          ..color = paleta.bordaViva.withValues(
            alpha: (paleta.bordaViva.a * alfa).clamp(0.0, 1.0),
          ),
      );
    }
  }

  /// Desenha lobos pulsantes de combustão interna e fagulhas ascendentes ancorados em coordenadas geográficas reais.
  static void desenharChamasEFagulhasAscendentes({
    required Canvas canvas,
    required BolhaIncendioRegional incendio,
    required double pxPorGrau,
    required double menorLadoMundoPx,
    required Offset dirVentoTela,
    required double faseSegundos,
    required double fatorVel,
    required Size tamanhoTela,
    required ControladorCameraGlobo controlador,
    required List<PicoRelevoReferencia> picosReferencia,
    required bool sobreRelevo,
    required NivelSeveridadeIncendio severidade,
    required PaletaIncendioGlobo paleta,
  }) {
    final spanLon = math.max(0.03, incendio.maxLon - incendio.minLon);
    final spanLat = math.max(0.03, incendio.maxLat - incendio.minLat);

    Offset? projetarPontoFogo(double lon, double lat) {
      final elev = sobreRelevo
          ? math.max(
              0.0,
              GeradorRelevoLod.amostrarTerrenoRegionalContinuo(
                    latitude: lat,
                    longitude: lon,
                    picosReferencia: picosReferencia,
                  ) +
                  24.0,
            )
          : 0.0;
      final pt = controlador.projetarCoordenada(
        latitude: lat,
        longitude: lon,
        elevacaoMetros: elev,
        tamanhoTela: tamanhoTela,
      );
      if (!pt.visivel) return null;
      return Offset(pt.x, pt.y);
    }

    // 1. Lobos de combustão fixos nas coordenadas geográficas internas da cicatriz
    final qtdLobos = 2 * severidade.peso;
    for (var i = 0; i < qtdLobos; i++) {
      final fx = 0.18 + 0.64 * (((i * 61 + 17) % 89) / 89.0);
      final fy = 0.20 + 0.62 * (((i * 43 + 31) % 83) / 83.0);
      final posBase = projetarPontoFogo(
        incendio.minLon + fx * spanLon,
        incendio.minLat + fy * spanLat,
      );
      if (posBase == null) continue;

      final tremular = 0.72 +
          0.28 *
              math.sin(faseSegundos * (4.2 + 0.5 * severidade.peso) + i * 2.1) *
              math.cos(faseSegundos * 3.3 - i * 1.3);
      final danzarX = math.sin(faseSegundos * 3.8 + i * 1.7) * 2.4 +
          dirVentoTela.dx * 1.8;
      final danzarY = -math.cos(faseSegundos * 4.5 + i * 1.1).abs() * 3.2;
      final centroLobo = posBase.translate(danzarX, danzarY);
      final raioLobo =
          (menorLadoMundoPx * (0.20 + 0.03 * severidade.peso) * tremular)
              .clamp(3.0, 24.0);
      final shader = ui.Gradient.radial(
        centroLobo,
        raioLobo,
        <Color>[
          paleta.fagulha.withValues(
            alpha: (paleta.fagulha.a * 0.80 * tremular).clamp(0.0, 1.0),
          ),
          paleta.nucleoBrasa.withValues(
            alpha: (paleta.nucleoBrasa.a * 0.64 * tremular).clamp(0.0, 1.0),
          ),
          Colors.transparent,
        ],
        const <double>[0.0, 0.48, 1.0],
      );
      canvas.drawCircle(centroLobo, raioLobo, Paint()..shader = shader);
    }

    // 2. Fagulhas ascendentes ancoradas em grade geográfica mundial potência-de-2
    final espacamentoFagulhaPx = 38.0 - 4.5 * severidade.peso;
    final passoIdealGraus = espacamentoFagulhaPx / math.max(1.0, pxPorGrau);
    final octavaBase =
        (math.log(2.0 / passoIdealGraus) / math.ln2).clamp(0.0, 14.0).floor();
    final passoGraus = 2.0 / (1 << octavaBase);

    final janela = GeometriaClippingMapa.calcularJanelaVisivelCamera(
      modo3D: controlador.modo3D,
      latitudeCentral: controlador.latitudeCentral,
      longitudeCentral: controlador.longitudeCentral,
      lod: controlador.lod,
      raioAparentePx: controlador.raioAparentePx,
      escala2D: controlador.modo3D
          ? 1.0
          : controlador.calcularEscala2D(tamanhoTela),
      tamanhoTela: tamanhoTela,
      fatorMargem: 1.08,
    );
    final lonIni = math.max(incendio.minLon, janela.minLon);
    final lonFim = math.min(incendio.maxLon, janela.maxLon);
    final latIni = math.max(incendio.minLat, janela.minLat);
    final latFim = math.min(incendio.maxLat, janela.maxLat);
    if (lonFim < lonIni || latFim < latIni) return;

    const maxRaioFagulhas = 28;
    final ixCentro =
        (controlador.longitudeCentral.clamp(lonIni, lonFim) / passoGraus).round();
    final iyCentro =
        (controlador.latitudeCentral.clamp(latIni, latFim) / passoGraus).round();
    final ixIni = math.max((lonIni / passoGraus).floor(), ixCentro - maxRaioFagulhas);
    final iyIni = math.max((latIni / passoGraus).floor(), iyCentro - maxRaioFagulhas);
    final ixFim = math.min((lonFim / passoGraus).ceil(), ixCentro + maxRaioFagulhas);
    final iyFim = math.min((latFim / passoGraus).ceil(), iyCentro + maxRaioFagulhas);
    final semente = incendio.id.codeUnits.fold<int>(23, (a, b) => a * 31 + b);

    final pincelBrasa = Paint()..style = PaintingStyle.fill;
    for (var iy = iyIni; iy <= iyFim; iy++) {
      for (var ix = ixIni; ix <= ixFim; ix++) {
        var h = (ix * 73856093) ^ (iy * 19349663) ^ (semente * 83492791);
        h = (((h >> 16) ^ h) * 0x45d9f3b) & 0x7fffffff;
        final lon = (ix + 0.16 + 0.68 * ((h & 0x3ff) / 1023.0)) * passoGraus;
        final lat =
            (iy + 0.16 + 0.68 * (((h >> 10) & 0x3ff) / 1023.0)) * passoGraus;
        if (lon < incendio.minLon ||
            lon > incendio.maxLon ||
            lat < incendio.minLat ||
            lat > incendio.maxLat) {
          continue;
        }
        final posSolo = projetarPontoFogo(lon, lat);
        if (posSolo == null ||
            posSolo.dx < -18.0 ||
            posSolo.dx > tamanhoTela.width + 18.0 ||
            posSolo.dy < -18.0 ||
            posSolo.dy > tamanhoTela.height + 18.0) {
          continue;
        }

        final desvio = ((h >> 8) & 0xff) / 255.0;
        final ciclo = ((faseSegundos *
                        (0.38 + 0.08 * severidade.peso) *
                        fatorVel +
                    desvio) %
                1.0 +
            1.0) %
            1.0;
        final espiralX = math.sin(ciclo * math.pi * 3.0 + (h & 15)) * 3.2 +
            dirVentoTela.dx * ciclo * 8.0;
        final subidaY = -ciclo * math.min(22.0, menorLadoMundoPx * 0.45);
        final alfaViva = math.sin(ciclo * math.pi).clamp(0.0, 1.0);
        final raioBrasa = (menorLadoMundoPx < 24.0 ? 0.95 : 1.35) *
            (0.85 + 0.12 * severidade.peso) *
            (1.15 - 0.45 * ciclo);

        pincelBrasa.color = paleta.fagulha.withValues(
          alpha: (paleta.fagulha.a * alfaViva).clamp(0.0, 1.0),
        );
        canvas.drawCircle(
          posSolo.translate(espiralX, subidaY),
          raioBrasa,
          pincelBrasa,
        );
      }
    }
  }

  /// Desenha o emblema de chama viva com 1 língua (`baixo`), 2 línguas (`moderado`),
  /// 3 línguas (`alto`) ou coroa tríplice incandescente com fagulhas (`extremo`).
  static void desenharEmblemaChamaViva({
    required Canvas canvas,
    required Offset centro,
    required double escalaPx,
    required double faseSegundos,
    required double inclinacaoVentoX,
    required NivelSeveridadeIncendio severidade,
    required double opacidade,
  }) {
    final op = opacidade.clamp(0.0, 1.0);
    canvas.drawCircle(
      centro,
      escalaPx * (0.98 + 0.05 * severidade.peso),
      Paint()
        ..color = Color.fromRGBO(15, 23, 42, (0.44 * op).clamp(0.0, 1.0))
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5),
    );

    final balanco = math.sin(faseSegundos * 5.2) * escalaPx * 0.13 +
        inclinacaoVentoX * escalaPx;
    final alongamento = 1.0 + 0.08 * math.sin(faseSegundos * 6.8 + 0.7);
    final h = escalaPx * alongamento;
    final w = escalaPx * 0.70;

    final corExterna = switch (severidade) {
      NivelSeveridadeIncendio.baixo =>
        Color.fromRGBO(245, 158, 11, (0.90 * op).clamp(0.0, 1.0)),
      NivelSeveridadeIncendio.moderado =>
        Color.fromRGBO(249, 115, 22, (0.92 * op).clamp(0.0, 1.0)),
      NivelSeveridadeIncendio.alto =>
        Color.fromRGBO(239, 68, 68, (0.94 * op).clamp(0.0, 1.0)),
      NivelSeveridadeIncendio.extremo =>
        Color.fromRGBO(220, 38, 38, (0.96 * op).clamp(0.0, 1.0)),
    };

    if (severidade.peso >= 2) {
      _desenharLinguaChama(
        canvas: canvas,
        base: centro.translate(w * 0.42, h * 0.14),
        altura: h * 0.62,
        largura: w * 0.46,
        inclinacaoTopo: balanco * 0.8 + w * 0.18,
        cor: corExterna,
      );
    }
    if (severidade.peso >= 3) {
      _desenharLinguaChama(
        canvas: canvas,
        base: centro.translate(-w * 0.42, h * 0.16),
        altura: h * 0.58,
        largura: w * 0.44,
        inclinacaoTopo: balanco * 0.8 - w * 0.18,
        cor: corExterna,
      );
    }

    _desenharLinguaChama(
      canvas: canvas,
      base: centro,
      altura: h,
      largura: w,
      inclinacaoTopo: balanco,
      cor: corExterna,
    );

    _desenharLinguaChama(
      canvas: canvas,
      base: centro.translate(0, h * 0.10),
      altura: h * 0.56,
      largura: w * 0.48,
      inclinacaoTopo: balanco * 0.6,
      cor: severidade == NivelSeveridadeIncendio.extremo
          ? Color.fromRGBO(255, 238, 118, (0.98 * op).clamp(0.0, 1.0))
          : Color.fromRGBO(254, 230, 110, (0.94 * op).clamp(0.0, 1.0)),
    );

    if (severidade == NivelSeveridadeIncendio.extremo) {
      final pincelCoroa = Paint()
        ..color = Color.fromRGBO(254, 240, 138, (0.92 * op).clamp(0.0, 1.0));
      for (var s = -1; s <= 1; s++) {
        final flutuacao =
            ((faseSegundos * 2.4 + (s + 1) * 0.33) % 1.0) * escalaPx * 0.36;
        canvas.drawCircle(
          Offset(
            centro.dx + balanco + s * w * 0.42,
            centro.dy - h * 1.05 - flutuacao,
          ),
          1.25,
          pincelCoroa,
        );
      }
    }
  }

  static void _desenharLinguaChama({
    required Canvas canvas,
    required Offset base,
    required double altura,
    required double largura,
    required double inclinacaoTopo,
    required Color cor,
  }) {
    final caminho = Path()
      ..moveTo(base.dx + inclinacaoTopo, base.dy - altura)
      ..cubicTo(
        base.dx + largura * 0.95,
        base.dy - altura * 0.35,
        base.dx + largura * 0.90,
        base.dy + altura * 0.55,
        base.dx,
        base.dy + altura * 0.72,
      )
      ..cubicTo(
        base.dx - largura * 0.90,
        base.dy + altura * 0.55,
        base.dx - largura * 0.95,
        base.dy - altura * 0.35,
        base.dx + inclinacaoTopo,
        base.dy - altura,
      )
      ..close();
    canvas.drawPath(caminho, Paint()..color = cor);
  }
}
