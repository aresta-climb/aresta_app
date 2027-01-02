// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../i18n/generated/strings.g.dart';
import '../../navigation/funcoes_navegacao.dart';
import '../../utils/resolvedor_posicao_bolhas_alerta_mapa.dart';
import '../../view/view_models/alertas_mapa_interativo_view_model.dart';
import 'bolha_alerta_seguranca_via.dart';
import 'snackbar_flutuante_seguro.dart';

/// Deslocamento base em pixels lógicos de tela para apoiar a ponta da cauda ao lado do nó.
const double _deslocamentoTelaCaudaX = 5.0;
const double _deslocamentoTelaCaudaY = 10.0;

/// Dimensões desejadas da caixa de toque direcional em pixels lógicos de tela.
const double _larguraAlvoToqueTela = 44.0;
const double _alturaAlvoToqueTela = 40.0;

/// Dimensões visuais estimadas da bolha em zoom `1.0` para o solucionador de colisões.
const double _larguraBaseBolhaSimplesTela = 21.0;
const double _larguraBaseBolhaContadorTela = 29.0;
const double _alturaBaseBolhaTela = 21.0;

/// Escala visual base da bolha no mapa (`~20x20 dp` em zoom `1.0`), mais legível que na `ViaPage`.
const double _escalaBaseBolhaMapa = 1.45;

/// Limite máximo de crescimento aparente da bolha ao aproximar o zoom do croqui.
const double _escalaMaximaFlexivelZoom = 1.75;

/// Camada reativa (Dumb UI) que renderiza bolhas de alerta estilo Waze sobre o `MapaInterativoPage`,
/// desviando dinamicamente de vias vizinhas, bordas do croqui e outras bolhas sem perder clicabilidade.
class CamadaBolhasAlertaMapa extends StatelessWidget {
  /// ViewModel das bolhas de alerta do mapa atual.
  final AlertasMapaInterativoViewModel viewModel;

  /// Controlador de transformação do `InteractiveViewer` para compensar a escala de zoom.
  final TransformationController transformationController;

  /// Largura atual renderizada da imagem do mapa no canvas.
  final double larguraCanvas;

  /// Altura atual renderizada da imagem do mapa no canvas.
  final double alturaCanvas;

  /// Cria uma instância de [CamadaBolhasAlertaMapa].
  const CamadaBolhasAlertaMapa({
    super.key,
    required this.viewModel,
    required this.transformationController,
    required this.larguraCanvas,
    required this.alturaCanvas,
  });

  Future<void> _abrirConfirmacao(
    BuildContext context,
    BolhaAlertaMapaApresentacao item,
  ) async {
    final despachanteSnack = capturarDespachanteSnackBarSeguro(context);
    await exibirModalConfirmacaoAlertaVia(
      context,
      alerta: item.alerta,
      estadoUsuario: viewModel.estadoInteracaoDoAlerta(item.alerta),
      aoResponder: (aindaEstaLa) async {
        if (aindaEstaLa) {
          await viewModel.confirmarAlerta(
            item.escaladaUid,
            item.alerta.uid,
            aindaEstaLa: true,
          );
          return;
        }

        viewModel.iniciarResolucaoAlertaComDesfazer(
          item.escaladaUid,
          item.alerta.uid,
        );
        despachanteSnack.exibir(
          texto: t.alerta.resolvidoNaViaToast(nome: item.nomeEscalada),
          duracao: const Duration(seconds: 4),
          rotuloAcao: t.comum.desfazer,
          aoAcionar: () => viewModel.desfazerResolucaoAlerta(item.alerta.uid),
        );
      },
      aoSolicitarEdicao: () {
        if (!context.mounted) return;
        exibirModalReportarAlertaVia(
          context,
          alertaInicial: item.alerta,
          aoReportar: (novaCategoria, detalhe) async {
            final ok = await viewModel.editarAlerta(
              item.escaladaUid,
              item.alerta.uid,
              novaCategoria,
              detalhe: detalhe,
            );
            despachanteSnack.exibir(
              texto: ok
                  ? t.alerta.atualizadoToast
                  : t.alerta.falhaAtualizarToast,
              duracao: const Duration(seconds: 2),
            );
          },
        );
      },
      aoSolicitarExclusao: () async {
        if (!context.mounted) return;
        final confirmado = await exibirDialogoConfirmarExclusaoInteracao(
          context,
          ehAlerta: true,
        );
        if (confirmado == true) {
          final ok = await viewModel.excluirAlerta(
            item.escaladaUid,
            item.alerta.uid,
          );
          if (ok) {
            despachanteSnack.exibir(
              texto: t.alerta.excluidoToast,
              duracao: const Duration(seconds: 2),
            );
          }
        }
      },
      aoSolicitarLogin: () => AppNav.toLogin(context),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (larguraCanvas <= 0 || alturaCanvas <= 0) {
      return const SizedBox.shrink();
    }

    return ListenableBuilder(
      listenable: Listenable.merge([viewModel, transformationController]),
      builder: (context, _) {
        final bolhas = viewModel.bolhasNoMapa;
        if (bolhas.isEmpty) {
          return const SizedBox.shrink();
        }

        final zoom = transformationController.value
            .getMaxScaleOnAxis()
            .clamp(1.0, 10.0);
        final escalaInversa = 1.0 / zoom;
        final fatorZoomFlexivel = math
            .pow(zoom, 0.35)
            .toDouble()
            .clamp(1.0, _escalaMaximaFlexivelZoom);

        final obstaculosCanvas = viewModel.obstaculosNoMapa
            .map(
              (obs) => ObstaculoMapaCanvas(
                id: obs.poiUid,
                retangulo: Rect.fromLTRB(
                  obs.retanguloNormalizado.left * larguraCanvas,
                  obs.retanguloNormalizado.top * alturaCanvas,
                  obs.retanguloNormalizado.right * larguraCanvas,
                  obs.retanguloNormalizado.bottom * alturaCanvas,
                ),
              ),
            )
            .toList(growable: false);

        final entradas = [
          for (var i = 0; i < bolhas.length; i++)
            EntradaBolhaAlertaMapa(
              id: '$i',
              ancoraX: bolhas[i].relX * larguraCanvas,
              ancoraY: bolhas[i].relY * alturaCanvas,
              larguraBolha:
                  (bolhas[i].alerta.confirmacoesAtivas > 1
                      ? _larguraBaseBolhaContadorTela
                      : _larguraBaseBolhaSimplesTela) *
                  fatorZoomFlexivel *
                  escalaInversa,
              alturaBolha:
                  _alturaBaseBolhaTela * fatorZoomFlexivel * escalaInversa,
              larguraToque: _larguraAlvoToqueTela * escalaInversa,
              alturaToque: _alturaAlvoToqueTela * escalaInversa,
              deslocamentoBaseX: _deslocamentoTelaCaudaX * escalaInversa,
              deslocamentoBaseY: _deslocamentoTelaCaudaY * escalaInversa,
              obstaculoProprioId: bolhas[i].poiUid,
            ),
        ];

        final posicionamentos = ResolvedorPosicaoBolhasAlertaMapa.resolver(
          entradas: entradas,
          tamanhoCanvas: Size(larguraCanvas, alturaCanvas),
          obstaculos: obstaculosCanvas,
        );

        return Stack(
          clipBehavior: Clip.none,
          children: [
            for (var i = 0; i < bolhas.length; i++)
              _construirBolhaPosicionada(
                context: context,
                item: bolhas[i],
                pos: posicionamentos[i],
                zoom: zoom,
                fatorZoomFlexivel: fatorZoomFlexivel,
              ),
          ],
        );
      },
    );
  }

  Widget _construirBolhaPosicionada({
    required BuildContext context,
    required BolhaAlertaMapaApresentacao item,
    required PosicionamentoBolhaAlertaMapa pos,
    required double zoom,
    required double fatorZoomFlexivel,
  }) {
    final codigoCategoria = item.alerta.categoria.codigoBanco;
    final retToque = pos.retanguloToque;
    final retBolha = pos.retanguloBolha;
    final larguraCaixaTela = retToque.width * zoom;
    final alturaCaixaTela = retToque.height * zoom;
    final esqLocalTela = (retBolha.left - retToque.left) * zoom;
    final dirLocalTela = (retToque.right - retBolha.right) * zoom;
    final topoLocalTela = (retBolha.top - retToque.top) * zoom;
    final infLocalTela = (retToque.bottom - retBolha.bottom) * zoom;

    return Positioned(
      left: retToque.left,
      top: retToque.top,
      width: retToque.width,
      height: retToque.height,
      child: FittedBox(
        fit: BoxFit.fill,
        child: SizedBox(
          width: larguraCaixaTela,
          height: alturaCaixaTela,
          child: GestureDetector(
            key: Key(
              'alvo_toque_bolha_mapa_${item.escaladaUid}_$codigoCategoria',
            ),
            behavior: HitTestBehavior.opaque,
            onTap: () => _abrirConfirmacao(context, item),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: pos.orientacaoCauda.caudaNaEsquerda
                      ? esqLocalTela
                      : null,
                  right: pos.orientacaoCauda.caudaNaEsquerda
                      ? null
                      : dirLocalTela,
                  bottom: pos.orientacaoCauda.caudaEmBaixo
                      ? infLocalTela
                      : null,
                  top: pos.orientacaoCauda.caudaEmBaixo ? null : topoLocalTela,
                  child: BolhaEmojiAlertaVia(
                    key: Key(
                      'bolha_mapa_${item.escaladaUid}_$codigoCategoria',
                    ),
                    alerta: item.alerta,
                    escala: _escalaBaseBolhaMapa * fatorZoomFlexivel,
                    orientacaoCauda: pos.orientacaoCauda,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
