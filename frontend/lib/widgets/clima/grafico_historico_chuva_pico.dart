// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';

import '../../view/view_models/historico_chuva_pico_view_model.dart';

/// Gráfico declarativo de 14 barras diárias de chuva observada por pluviômetro (Dumb UI / PEA-0015).
///
/// Consome exclusivamente [HistoricoChuvaPicoViewModel] sem importar serviços nem formatar valores.
/// Dias sem leitura são desenhados com textura hachurada diagonal para jamais sugerir `0 mm`.
class GraficoHistoricoChuvaPico extends StatelessWidget {
  /// Modelo de apresentação imutável do histórico de 14 dias.
  final HistoricoChuvaPicoViewModel historico;

  /// Cor principal de destaque herdada da paleta hídrica do cartão.
  final Color corDestaque;

  /// Cor base de texto herdada da paleta hídrica do cartão.
  final Color corTexto;

  /// Cria uma instância de [GraficoHistoricoChuvaPico].
  const GraficoHistoricoChuvaPico({
    super.key,
    required this.historico,
    this.corDestaque = const Color(0xFF38BDF8),
    this.corTexto = const Color(0xFFE0F2FE),
  });

  @override
  Widget build(BuildContext context) {
    final corSecundaria = corTexto.withValues(alpha: 0.78);
    final aviso = historico.textoAvisoPrincipal;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                historico.titulo,
                style: TextStyle(
                  color: corTexto,
                  fontSize: 11.8,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            if (historico.textoChuva24h != null)
              Text(
                historico.textoChuva24h!,
                style: TextStyle(
                  color: corDestaque,
                  fontSize: 11.0,
                  fontWeight: FontWeight.w700,
                ),
              ),
          ],
        ),
        if (aviso != null) ...[
          const SizedBox(height: 6),
          Text(
            aviso,
            style: TextStyle(
              color: corSecundaria,
              fontSize: 11.2,
              fontWeight: FontWeight.w500,
              height: 1.28,
            ),
          ),
        ] else ...[
          const SizedBox(height: 8),
          SizedBox(
            height: 46,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List<Widget>.generate(historico.barras.length, (i) {
                final barra = historico.barras[i];
                return Expanded(
                  child: Padding(
                    key: Key('barra_chuva_dia_$i'),
                    padding: EdgeInsetsDirectional.only(
                      end: i < historico.barras.length - 1 ? 3 : 0,
                    ),
                    child: Semantics(
                      label: barra.rotuloAcessibilidade,
                      child: Tooltip(
                        message: barra.rotuloAcessibilidade,
                        child: _BarraIndividualChuva(
                          indice: i,
                          barra: barra,
                          corDestaque: corDestaque,
                          corTexto: corTexto,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (historico.rotuloInicioJanela != null)
                Text(
                  historico.rotuloInicioJanela!,
                  style: TextStyle(
                    color: corSecundaria,
                    fontSize: 10.0,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              if (historico.rotuloFimJanela != null)
                Text(
                  historico.rotuloFimJanela!,
                  style: TextStyle(
                    color: corSecundaria,
                    fontSize: 10.0,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          if (historico.textoTotalPeriodo != null) ...[
            const SizedBox(height: 6),
            Text(
              historico.textoTotalPeriodo!,
              style: TextStyle(
                color: corTexto,
                fontSize: 11.4,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          if (historico.textoMaiorDia != null) ...[
            const SizedBox(height: 2),
            Text(
              historico.textoMaiorDia!,
              style: TextStyle(
                color: corSecundaria,
                fontSize: 11.0,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (historico.textoLegendaSemMedicao != null) ...[
            const SizedBox(height: 3),
            Text(
              historico.textoLegendaSemMedicao!,
              style: TextStyle(
                color: corSecundaria,
                fontSize: 10.4,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
          if (historico.textoEmFormacao != null) ...[
            const SizedBox(height: 3),
            Text(
              historico.textoEmFormacao!,
              style: TextStyle(
                color: corSecundaria,
                fontSize: 10.4,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
        if (historico.textoFonteEstacao != null) ...[
          const SizedBox(height: 4),
          Text(
            historico.textoFonteEstacao!,
            style: TextStyle(
              color: corSecundaria,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        if (historico.textoAtualizadoEm != null) ...[
          const SizedBox(height: 2),
          Text(
            historico.textoAtualizadoEm!,
            style: TextStyle(
              color: corTexto.withValues(alpha: 0.62),
              fontSize: 10.2,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );
  }
}

class _BarraIndividualChuva extends StatelessWidget {
  final int indice;
  final BarraHistoricoChuvaApresentacao barra;
  final Color corDestaque;
  final Color corTexto;

  const _BarraIndividualChuva({
    required this.indice,
    required this.barra,
    required this.corDestaque,
    required this.corTexto,
  });

  @override
  Widget build(BuildContext context) {
    if (!barra.medido) {
      return ClipRRect(
        key: Key('barra_hachurada_chuva_$indice'),
        borderRadius: BorderRadius.circular(4),
        child: CustomPaint(
          size: const Size(double.infinity, 46),
          painter: _PintorBarraHachurada(
            corTraco: corTexto.withValues(alpha: 0.24),
            corFundo: Colors.white.withValues(alpha: 0.05),
          ),
        ),
      );
    }

    final alturaPreenchida = barra.fracaoAltura <= 0.0
        ? 3.0
        : (46.0 * barra.fracaoAltura).clamp(5.0, 46.0);
    final corBarra = barra.fracaoAltura <= 0.0
        ? corTexto.withValues(alpha: 0.26)
        : corDestaque;

    return Container(
      key: Key('barra_medida_chuva_$indice'),
      height: 46,
      alignment: Alignment.bottomCenter,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Container(
        width: double.infinity,
        height: alturaPreenchida,
        decoration: BoxDecoration(
          color: corBarra,
          borderRadius: BorderRadius.circular(4),
        ),
      ),
    );
  }
}

class _PintorBarraHachurada extends CustomPainter {
  final Color corTraco;
  final Color corFundo;

  const _PintorBarraHachurada({
    required this.corTraco,
    required this.corFundo,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final retangulo = Offset.zero & size;
    canvas.drawRect(retangulo, Paint()..color = corFundo);
    final pincel = Paint()
      ..color = corTraco
      ..strokeWidth = 1.1
      ..style = PaintingStyle.stroke;
    const passo = 6.0;
    for (var y = -size.width; y < size.height + size.width; y += passo) {
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y - size.width),
        pincel,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PintorBarraHachurada oldDelegate) =>
      oldDelegate.corTraco != corTraco || oldDelegate.corFundo != corFundo;
}
