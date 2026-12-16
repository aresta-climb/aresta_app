// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../../data/modelos/modelos_clima_pico.dart';
import '../../idioma/tradutor_app.dart';
import '../../view/view_models/historico_chuva_pico_view_model.dart';
import 'grafico_historico_chuva_pico.dart';

/// Paleta semântica conservadora para a condição hídrica estimada do pico,
/// distinguindo `Possivelmente úmido` (janela cautelar azul-ciano/âmbar de 4 dias),
/// `Seco` (esmeralda discreto) e `Sem medição` (cinza neutro, sem sugerir rocha seca).
abstract final class PaletaUmidadePico {
  /// Cor terracota institucional dos pontos Aresta recolhidos no mapa.
  static const Color corPontoArestaPadrao = Color(0xFFE27D60);

  /// Duração total (em dias) da janela conservadora exibida na barra visual do pico.
  static const int totalDiasJanelaConservadora = 4;

  /// Cor vibrante de destaque usada em indicadores circulares e ícones no mapa.
  static Color corDestaque(NivelUmidadePico nivel) {
    return switch (nivel) {
      NivelUmidadePico.possivelmenteUmido => const Color(0xFF38BDF8),
      NivelUmidadePico.seco => const Color(0xFF22C55E),
      NivelUmidadePico.semMedicao => const Color(0xFF94A3B8),
    };
  }

  /// Cor de superfície escura saturada (alta opacidade para evitar sangramento de sombras).
  static Color corFundo(NivelUmidadePico nivel) {
    return switch (nivel) {
      NivelUmidadePico.possivelmenteUmido => const Color(0xF20B2536),
      NivelUmidadePico.seco => const Color(0xF20D2B1D),
      NivelUmidadePico.semMedicao => const Color(0xF21E242C),
    };
  }

  /// Cor da borda da tarja, cartão ou pílula expandida.
  static Color corBorda(NivelUmidadePico nivel) {
    return switch (nivel) {
      NivelUmidadePico.possivelmenteUmido => const Color(0xB838BDF8),
      NivelUmidadePico.seco => const Color(0x994ADE80),
      NivelUmidadePico.semMedicao => const Color(0x8094A3B8),
    };
  }

  /// Cor clara de alto contraste para o texto principal dentro da tarja ou cartão.
  static Color corTexto(NivelUmidadePico nivel) {
    return switch (nivel) {
      NivelUmidadePico.possivelmenteUmido => const Color(0xFFE0F2FE),
      NivelUmidadePico.seco => const Color(0xFFDCFCE7),
      NivelUmidadePico.semMedicao => const Color(0xFFE2E8F0),
    };
  }

  /// Ícone meteorológico distinto para cada estado conservador (não depende apenas de cor).
  static IconData icone(NivelUmidadePico nivel) {
    return switch (nivel) {
      NivelUmidadePico.possivelmenteUmido => Icons.water_drop_rounded,
      NivelUmidadePico.seco => Icons.wb_sunny_rounded,
      NivelUmidadePico.semMedicao => Icons.help_outline_rounded,
    };
  }

  /// Formata a contagem regressiva de dias (`1 dia` / `4 dias`) no idioma ativo.
  static String formatarContagemDias(int dias) {
    final seguro = dias < 1 ? 1 : dias;
    if (seguro == 1) {
      return tr(ChaveTexto.climaContagemUmDia);
    }
    return tr(ChaveTexto.climaContagemDias, {'dias': seguro});
  }

  /// Formata o complemento `"chuva próxima hoje (DD/MM)"` ou `"chuva próxima há X dias (DD/MM)"`.
  static String? formatarDetalheChuvaProxima(EstadoUmidadePico umidade) {
    final dataCurta = umidade.dataChuvaFormatadaCurta;
    if (dataCurta == null) return null;
    final diasAtras = umidade.diasDesdeChuva < 0 ? 0 : umidade.diasDesdeChuva;
    if (diasAtras == 0) {
      return tr(ChaveTexto.climaChuvaProximaHoje, {'data': dataCurta});
    }
    if (diasAtras == 1) {
      return tr(ChaveTexto.climaChuvaProximaUmDia, {'data': dataCurta});
    }
    return tr(
      ChaveTexto.climaChuvaProximaDias,
      {'dias': diasAtras, 'data': dataCurta},
    );
  }

  /// Formata o aviso conservador completo: `"Possivelmente úmido (4 dias) - chuva próxima ..."`.
  static String formatarResumo(EstadoUmidadePico umidade) {
    if (umidade.nivel == NivelUmidadePico.semMedicao) {
      return umidade.nivel.rotulo;
    }
    if (!umidade.nivel.estaUmido) {
      return tr(ChaveTexto.climaRochaSecaSemChuva);
    }
    final cabecalho =
        '${umidade.nivel.rotulo} (${formatarContagemDias(umidade.diasParaSecar)})';
    final detalheChuva = formatarDetalheChuvaProxima(umidade);
    if (detalheChuva == null) {
      return cabecalho;
    }
    return '$cabecalho - $detalheChuva';
  }
}

/// Tarja declarativa compacta (Dumb UI) de condição hídrica exibida nos cards da gaveta `Explorar`.
class TarjaUmidadePico extends StatelessWidget {
  /// Estado conservador calculado de umidade do pico.
  final EstadoUmidadePico umidade;

  /// Quando `true`, renderiza também o estado conservador seco.
  final bool exibirQuandoSeco;

  /// Margem externa opcional da tarja.
  final EdgeInsetsGeometry? margem;

  /// Cria uma instância de [TarjaUmidadePico].
  const TarjaUmidadePico({
    super.key,
    required this.umidade,
    this.exibirQuandoSeco = false,
    this.margem,
  });

  @override
  Widget build(BuildContext context) {
    context.idiomaApp;
    final nivel = umidade.nivel;
    if (!nivel.estaUmido && !exibirQuandoSeco) {
      return const SizedBox.shrink();
    }

    final corTexto = PaletaUmidadePico.corTexto(nivel);
    final corDestaque = PaletaUmidadePico.corDestaque(nivel);

    return Container(
      width: double.infinity,
      margin: margem,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: PaletaUmidadePico.corFundo(nivel),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: PaletaUmidadePico.corBorda(nivel)),
      ),
      child: Row(
        children: [
          Icon(
            PaletaUmidadePico.icone(nivel),
            size: 15,
            color: corDestaque,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              PaletaUmidadePico.formatarResumo(umidade),
              style: TextStyle(
                color: corTexto,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Cartão expandido (Dumb UI) para a `PicoDetailsPage`, apresentando o contador conservador
/// de 4 dias reiniciado a cada chuva regional próxima e a nota explícita de estimativa.
class CartaoCondicaoHidricaPico extends StatelessWidget {
  /// Estado conservador vigente do pico.
  final EstadoUmidadePico umidade;

  /// Apresentação opcional do histórico de 14 dias de chuva medida integrada ao cartão.
  final HistoricoChuvaPicoViewModel? historicoChuva;

  /// Margem externa opcional do cartão.
  final EdgeInsetsGeometry? margem;

  /// Cria uma instância de [CartaoCondicaoHidricaPico].
  const CartaoCondicaoHidricaPico({
    super.key,
    required this.umidade,
    this.historicoChuva,
    this.margem,
  });

  @override
  Widget build(BuildContext context) {
    context.idiomaApp;
    final nivel = umidade.nivel;
    final estaUmido = nivel.estaUmido;
    final corDestaque = PaletaUmidadePico.corDestaque(nivel);
    final corTexto = PaletaUmidadePico.corTexto(nivel);
    final diasRestantes = umidade.diasParaSecar.clamp(
      0,
      PaletaUmidadePico.totalDiasJanelaConservadora,
    );

    return Container(
      width: double.infinity,
      margin: margem,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: PaletaUmidadePico.corFundo(nivel),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: PaletaUmidadePico.corBorda(nivel),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: corDestaque.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  PaletaUmidadePico.icone(nivel),
                  size: 16,
                  color: corDestaque,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  PaletaUmidadePico.formatarResumo(umidade),
                  style: TextStyle(
                    color: corTexto,
                    fontSize: 12.8,
                    fontWeight: FontWeight.w800,
                    height: 1.25,
                  ),
                ),
              ),
              if (estaUmido) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: corDestaque.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: corDestaque.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Text(
                    '${diasRestantes}d / ${PaletaUmidadePico.totalDiasJanelaConservadora}d',
                    style: TextStyle(
                      color: corTexto,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (estaUmido) ...[
            const SizedBox(height: 10),
            Row(
              key: const Key('barra_janela_secagem_pico'),
              children: List<Widget>.generate(
                PaletaUmidadePico.totalDiasJanelaConservadora,
                (indice) {
                  final ativo = indice < diasRestantes;
                  return Expanded(
                    child: Container(
                      height: 5,
                      margin: EdgeInsets.only(
                        right: indice <
                                PaletaUmidadePico.totalDiasJanelaConservadora -
                                    1
                            ? 5
                            : 0,
                      ),
                      decoration: BoxDecoration(
                        color: ativo
                            ? corDestaque
                            : Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            switch (nivel) {
              NivelUmidadePico.possivelmenteUmido =>
                tr(ChaveTexto.climaNotaJanelaQuatroDias),
              NivelUmidadePico.seco =>
                tr(ChaveTexto.climaNotaEstimativaSatelite),
              NivelUmidadePico.semMedicao =>
                tr(ChaveTexto.climaNotaSemMedicao),
            },
            style: TextStyle(
              color: corTexto.withValues(alpha: 0.76),
              fontSize: 11,
              fontWeight: FontWeight.w500,
              height: 1.28,
            ),
          ),
          if (historicoChuva != null) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Divider(
                height: 1,
                thickness: 1,
                color: corTexto.withValues(alpha: 0.14),
              ),
            ),
            GraficoHistoricoChuvaPico(
              historico: historicoChuva!,
              corDestaque: corDestaque,
              corTexto: corTexto,
            ),
          ],
        ],
      ),
    );
  }
}
