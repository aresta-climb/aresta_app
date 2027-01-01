// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../data/modelos/interacao_via.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../theme/cores_app.dart';
import '../../utils/resolvedor_posicao_bolhas_alerta_mapa.dart';
import '../../view/view_models/formulario_alerta_via_view_model.dart';
import '../bottom_sheets/cabecalho_modal_aresta.dart';
import 'modais_edicao_interacao_via.dart';

export '../../utils/resolvedor_posicao_bolhas_alerta_mapa.dart'
    show OrientacaoCaudaBolhaAlerta;
export 'modais_edicao_interacao_via.dart';

/// Cor vermelha fosca usada nas bolhas compactas de alerta sobre rocha e cartões escuros.
const Color _corVermelhoAlerta = Color(0xFFC93628);

/// Conjunto compacto de bolhas vermelhas foscas em formato de balão de fala com emojis de risco (`🐝`, `🪨`, `🔩`, `⚠️`),
/// posicionado sobre o canto superior direito da área de croqui/grau da `ViaPage`.
class BolhasFlutuantesAlertaVia extends StatelessWidget {
  /// Lista de alertas ativos a exibir como bolhas clicáveis.
  final List<AlertaSegurancaVia> alertas;

  /// Callback acionado ao tocar em uma bolha para abrir o modal *"Ainda está lá?"*.
  final ValueChanged<AlertaSegurancaVia> aoSelecionarAlerta;

  /// Cria uma instância de [BolhasFlutuantesAlertaVia].
  const BolhasFlutuantesAlertaVia({
    super.key,
    required this.alertas,
    required this.aoSelecionarAlerta,
  });

  @override
  Widget build(BuildContext context) {
    if (alertas.isEmpty) {
      return const SizedBox.shrink();
    }
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      alignment: WrapAlignment.end,
      children: alertas
          .map(
            (alerta) => BolhaEmojiAlertaVia(
              key: Key('bolha_alerta_${alerta.categoria.codigoBanco}'),
              alerta: alerta,
              aoTocar: () => aoSelecionarAlerta(alerta),
            ),
          )
          .toList(),
    );
  }
}

/// Balão vermelho fosco compacto contendo o emoji da categoria de risco e contador de confirmações.
class BolhaEmojiAlertaVia extends StatelessWidget {
  /// Alerta de segurança associado a esta bolha.
  final AlertaSegurancaVia alerta;

  /// Callback opcional executado ao tocar diretamente na bolha.
  ///
  /// Pode ser omitido quando um contêiner pai já fornece área de toque ampliada
  /// (por exemplo, na camada de alertas sobre o mapa interativo).
  final VoidCallback? aoTocar;

  /// Fator proporcional de tamanho da bolha (`1.0` na `ViaPage`; ampliado no mapa interativo).
  final double escala;

  /// Orientação da cauda do balão de fala (`inferiorEsquerda` por padrão).
  final OrientacaoCaudaBolhaAlerta orientacaoCauda;

  /// Cria uma instância de [BolhaEmojiAlertaVia].
  const BolhaEmojiAlertaVia({
    super.key,
    required this.alerta,
    this.aoTocar,
    this.escala = 1.0,
    this.orientacaoCauda = OrientacaoCaudaBolhaAlerta.inferiorEsquerda,
  });

  @override
  Widget build(BuildContext context) {
    final caudaEmBaixo = orientacaoCauda.caudaEmBaixo;
    return Semantics(
      button: true,
      label: context.textos.alerta.prefixoSemantics(rotulo: alerta.categoria.rotulo),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: aoTocar,
        child: CustomPaint(
          painter: _PintorBolhaChatVermelha(
            escalaBorda: escala,
            orientacaoCauda: orientacaoCauda,
          ),
          child: Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
              3.7 * escala,
              (caudaEmBaixo ? 2.3 : 4.7) * escala,
              3.7 * escala,
              (caudaEmBaixo ? 4.7 : 2.3) * escala,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  alerta.categoria.emoji,
                  style: TextStyle(fontSize: 6.0 * escala, height: 1.1),
                ),
                if (alerta.confirmacoesAtivas > 1) ...[
                  SizedBox(width: 1.5 * escala),
                  Text(
                    '${alerta.confirmacoesAtivas}',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 4.5 * escala,
                      height: 1.0,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Constrói a silhueta unificada de balão de fala (`PathOperation.union`) da bolha de alerta,
/// suportando as 4 orientações de cauda (`inferiorEsquerda`, `inferiorDireita`,
/// `superiorEsquerda` e `superiorDireita`).
Path construirCaminhoBolhaAlerta(
  Size size, {
  OrientacaoCaudaBolhaAlerta orientacao =
      OrientacaoCaudaBolhaAlerta.inferiorEsquerda,
}) {
  final alturaCauda = (size.height * 0.185).clamp(2.2, 7.5).toDouble();
  final alturaCorpo = math.max(4.0, size.height - alturaCauda);
  final raioCanto = math.min(alturaCorpo * 0.40, size.width * 0.30);

  final caminhoCorpo = Path()
    ..addRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, size.width, alturaCorpo),
        Radius.circular(raioCanto),
      ),
    );

  final pontaX = size.width * 0.24;
  final pontaY = size.height;
  final minEsq = math.min(raioCanto * 0.55, size.width * 0.18);
  final maxDir = math.max(
    minEsq + size.width * 0.22,
    size.width - raioCanto * 0.45,
  );
  final esqBaseX = (pontaX - size.width * 0.065)
      .clamp(minEsq, math.max(minEsq, maxDir - size.width * 0.18))
      .toDouble();
  final dirBaseX = (pontaX + size.width * 0.21)
      .clamp(esqBaseX + size.width * 0.16, maxDir)
      .toDouble();
  final topoInsercaoY = alturaCorpo * 0.68;

  final caminhoCauda = Path()
    ..moveTo(esqBaseX, topoInsercaoY)
    ..lineTo(esqBaseX, alturaCorpo - alturaCauda * 0.06)
    ..quadraticBezierTo(
      esqBaseX + size.width * 0.01,
      alturaCorpo + alturaCauda * 0.55,
      pontaX,
      pontaY,
    )
    ..quadraticBezierTo(
      pontaX + (dirBaseX - pontaX) * 0.45,
      alturaCorpo + alturaCauda * 0.42,
      dirBaseX,
      alturaCorpo - alturaCauda * 0.06,
    )
    ..lineTo(dirBaseX, topoInsercaoY)
    ..close();

  final caminhoBase = Path.combine(
    PathOperation.union,
    caminhoCorpo,
    caminhoCauda,
  );
  if (orientacao == OrientacaoCaudaBolhaAlerta.inferiorEsquerda) {
    return caminhoBase;
  }
  final sx = orientacao.caudaNaEsquerda ? 1.0 : -1.0;
  final sy = orientacao.caudaEmBaixo ? 1.0 : -1.0;
  final tx = orientacao.caudaNaEsquerda ? 0.0 : size.width;
  final ty = orientacao.caudaEmBaixo ? 0.0 : size.height;
  final matriz = Float64List.fromList([
    sx, 0, 0, 0,
    0, sy, 0, 0,
    0, 0, 1, 0,
    tx, ty, 0, 1,
  ]);
  return caminhoBase.transform(matriz);
}

class _PintorBolhaChatVermelha extends CustomPainter {
  final double escalaBorda;
  final OrientacaoCaudaBolhaAlerta orientacaoCauda;

  const _PintorBolhaChatVermelha({
    this.escalaBorda = 1.0,
    this.orientacaoCauda = OrientacaoCaudaBolhaAlerta.inferiorEsquerda,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final caminho = construirCaminhoBolhaAlerta(
      size,
      orientacao: orientacaoCauda,
    );

    canvas.drawShadow(
      caminho,
      Colors.black.withValues(alpha: 0.28),
      1.5 * escalaBorda,
      false,
    );

    final preenchimento = Paint()
      ..color = _corVermelhoAlerta
      ..style = PaintingStyle.fill;
    canvas.drawPath(caminho, preenchimento);

    final borda = Paint()
      ..color = Colors.white.withValues(alpha: 0.72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.65 * escalaBorda
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(caminho, borda);
  }

  @override
  bool shouldRepaint(covariant _PintorBolhaChatVermelha oldDelegate) =>
      oldDelegate.escalaBorda != escalaBorda ||
      oldDelegate.orientacaoCauda != orientacaoCauda;
}

/// Abre o modal estilo Waze perguntando *"Ainda está lá?"* quando o escalador toca na bolha vermelha,
/// oferecendo também ações de editar e excluir quando o alerta foi criado pelo próprio usuário.
Future<void> exibirModalConfirmacaoAlertaVia(
  BuildContext context, {
  required AlertaSegurancaVia alerta,
  EstadoInteracaoAlertaUsuario estadoUsuario =
      EstadoInteracaoAlertaUsuario.podeConfirmar,
  required Future<void> Function(bool aindaEstaLa) aoResponder,
  VoidCallback? aoSolicitarEdicao,
  VoidCallback? aoSolicitarExclusao,
  VoidCallback? aoSolicitarLogin,
}) {
  final cores = context.colors;
  final subtitulo = FormularioAlertaViaViewModel.formatarSubtituloConfirmacao(
    alerta,
  );
  final citacaoDetalhe = FormularioAlertaViaViewModel.formatarCitacaoDetalhe(
    alerta,
  );

  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    backgroundColor: cores.deepBasalt,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (modalCtx) {
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CabecalhoModalAresta(
              titulo: alerta.categoria.rotulo,
              subtitulo: subtitulo,
              chaveBotaoFechar: const Key('btn_fechar_modal_inspecao_alerta'),
              leading: Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _corVermelhoAlerta.withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                  border: Border.all(color: _corVermelhoAlerta, width: 1.5),
                ),
                child: Text(
                  alerta.categoria.emoji,
                  style: const TextStyle(fontSize: 24),
                ),
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsetsDirectional.fromSTEB(20, 6, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (citacaoDetalhe != null) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: cores.caveShadow,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: cores.graniteEdge),
                        ),
                        child: Text(
                          citacaoDetalhe,
                          style: TextStyle(
                            color: cores.chalkWhite,
                            fontStyle: FontStyle.italic,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ] else
                      const SizedBox(height: 6),
              if (estadoUsuario ==
                  EstadoInteracaoAlertaUsuario.requerAutenticacao) ...[
                Container(
                  key: const Key('aviso_login_alerta_via'),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: cores.caveShadow,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: cores.graniteEdge),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 18,
                        color: cores.rustIron,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          modalCtx.textos.alerta.entreParaConfirmar,
                          style: TextStyle(
                            color: cores.ashGrey,
                            fontSize: 12,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (aoSolicitarLogin != null) ...[
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    key: const Key('btn_entrar_alerta_via'),
                    onPressed: () {
                      Navigator.of(modalCtx).pop();
                      aoSolicitarLogin();
                    },
                    icon: const Icon(Icons.login_rounded, size: 18),
                    label: Text(
                      modalCtx.textos.perfil.entrarConta,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: cores.rustIron,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ] else ...[
                Text(
                  modalCtx.textos.alerta.aindaEstaLa,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: cores.chalkWhite,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        key: const Key('btn_confirmar_alerta_resolvido'),
                        onPressed: () async {
                          Navigator.of(modalCtx).pop();
                          await aoResponder(false);
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: cores.chalkWhite,
                          side: BorderSide(color: cores.graniteEdge),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          modalCtx.textos.alerta.naoJaResolveu,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        key: const Key('btn_confirmar_alerta_ativo'),
                        onPressed:
                            estadoUsuario ==
                                EstadoInteracaoAlertaUsuario.podeConfirmar
                            ? () async {
                                Navigator.of(modalCtx).pop();
                                await aoResponder(true);
                              }
                            : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _corVermelhoAlerta,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: cores.caveShadow,
                          disabledForegroundColor: cores.ashGrey,
                          padding: const EdgeInsets.symmetric(
                            vertical: 13,
                            horizontal: 8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          switch (estadoUsuario) {
                            EstadoInteracaoAlertaUsuario.criadoPorMim =>
                              modalCtx.textos.alerta.reportadoPorVoceCheck,
                            EstadoInteracaoAlertaUsuario.jaConfirmadoPorMim =>
                              modalCtx.textos.alerta.confirmadoPorVoceCheck,
                            _ => modalCtx.textos.alerta.simAindaEstaLa,
                          },
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
                if (estadoUsuario ==
                        EstadoInteracaoAlertaUsuario.criadoPorMim &&
                    (aoSolicitarEdicao != null ||
                        aoSolicitarExclusao != null)) ...[
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      if (aoSolicitarEdicao != null)
                        Expanded(
                          child: OutlinedButton.icon(
                            key: const Key('btn_editar_alerta_modal'),
                            onPressed: () {
                              Navigator.of(modalCtx).pop();
                              aoSolicitarEdicao();
                            },
                            icon: Icon(
                              Icons.edit_outlined,
                              size: 16,
                              color: cores.chalkWhite,
                            ),
                            label: Text(
                              modalCtx.textos.alerta.editarBtn,
                              style: TextStyle(
                                color: cores.chalkWhite,
                                fontSize: 12.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: cores.graniteEdge),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      if (aoSolicitarEdicao != null &&
                          aoSolicitarExclusao != null)
                        const SizedBox(width: 10),
                      if (aoSolicitarExclusao != null)
                        Expanded(
                          child: OutlinedButton.icon(
                            key: const Key('btn_excluir_alerta_modal'),
                            onPressed: () {
                              Navigator.of(modalCtx).pop();
                              aoSolicitarExclusao();
                            },
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              size: 16,
                              color: _corVermelhoAlerta,
                            ),
                            label: Text(
                              modalCtx.textos.alerta.excluirBtn,
                              style: const TextStyle(
                                color: _corVermelhoAlerta,
                                fontSize: 12.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(
                                color: _corVermelhoAlerta.withValues(alpha: 0.5),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ],
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

/// Abre o modal rápido estilo Waze para reportar um novo alerta de segurança na via.
Future<void> exibirModalReportarAlertaVia(
  BuildContext context, {
  AlertaSegurancaVia? alertaInicial,
  required Future<void> Function(
    CategoriaAlertaSeguranca categoria,
    String? detalhe,
  ) aoReportar,
}) {
  return exibirModalFormularioAlertaVia(
    context,
    alertaInicial: alertaInicial,
    aoSubmeter: aoReportar,
  );
}
