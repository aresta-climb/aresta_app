// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../i18n/generated/strings.g.dart';
import '../../view/view_models/alertas_mapa_interativo_view_model.dart';
import 'bolha_alerta_seguranca_via.dart';
import 'snackbar_flutuante_seguro.dart';

/// Coordenada normalizada da ponta da cauda em `_PintorBolhaChatVermelha` (`x = 0.24`, `y = 1.0`).
const Alignment _alinhamentoPontaCauda = Alignment(-0.52, 1.0);

/// Deslocamento em pixels lógicos de tela para apoiar a ponta da cauda na borda superior-direita do nó.
const double _deslocamentoTelaCaudaX = 5.0;
const double _deslocamentoTelaCaudaY = -10.0;

/// Caixa de toque acessível em pixels lógicos de tela (`56x48 dp`), preservando a ponta
/// da cauda exatamente em `(0.24 * largura, altura - margemInferior)` em qualquer nível de zoom.
const double _larguraAlvoToqueTela = 56.0;
const double _alturaAlvoToqueTela = 48.0;
const double _margemInferiorToqueTela = 8.0;
const double _ancoraHorizontalPontaTela = _larguraAlvoToqueTela * 0.24;
const double _ancoraVerticalPontaTela =
    _alturaAlvoToqueTela - _margemInferiorToqueTela;

/// Escala visual base da bolha no mapa (`~20x20 dp` em zoom `1.0`), mais legível que na `ViaPage`.
const double _escalaBaseBolhaMapa = 1.45;

/// Limite máximo de crescimento aparente da bolha ao aproximar o zoom do croqui.
const double _escalaMaximaFlexivelZoom = 1.75;

/// Camada reativa (Dumb UI) que renderiza bolhas de alerta estilo Waze sobre o `MapaInterativoPage`,
/// mantendo área de toque acessível (`>= 48x44 dp`) e crescimento flexível ao dar zoom no croqui.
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

        return Stack(
          clipBehavior: Clip.none,
          children: bolhas.map((item) {
            final ancX = item.relX * larguraCanvas;
            final ancY = item.relY * alturaCanvas;
            final pontaX = ancX + _deslocamentoTelaCaudaX * escalaInversa;
            final pontaY = ancY + _deslocamentoTelaCaudaY * escalaInversa;
            final codigoCategoria = item.alerta.categoria.codigoBanco;
            return Positioned(
              left: pontaX - _ancoraHorizontalPontaTela * escalaInversa,
              top: pontaY - _ancoraVerticalPontaTela * escalaInversa,
              width: _larguraAlvoToqueTela * escalaInversa,
              height: _alturaAlvoToqueTela * escalaInversa,
              child: FittedBox(
                fit: BoxFit.fill,
                child: SizedBox(
                  width: _larguraAlvoToqueTela,
                  height: _alturaAlvoToqueTela,
                  child: GestureDetector(
                    key: Key(
                      'alvo_toque_bolha_mapa_${item.escaladaUid}_$codigoCategoria',
                    ),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _abrirConfirmacao(context, item),
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(
                        bottom: _margemInferiorToqueTela,
                      ),
                      child: Align(
                        alignment: _alinhamentoPontaCauda,
                        child: Transform.scale(
                          scale: fatorZoomFlexivel,
                          alignment: _alinhamentoPontaCauda,
                          child: BolhaEmojiAlertaVia(
                            key: Key(
                              'bolha_mapa_${item.escaladaUid}_$codigoCategoria',
                            ),
                            alerta: item.alerta,
                            escala: _escalaBaseBolhaMapa,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(growable: false),
        );
      },
    );
  }
}
