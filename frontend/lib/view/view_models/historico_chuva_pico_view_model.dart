// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:math' as math;

import '../../data/modelos/modelos_clima_pico.dart';
import '../../idioma/tradutor_app.dart';
import '../../services/clima/projetor_historico_chuva_pico.dart';

/// Estado visual do bloco de histórico de chuva observada no cartão do pico.
enum EstadoGraficoHistoricoChuva {
  /// Existem registros diários do pico e há pluviômetro no raio configurado.
  comBarras,

  /// Não há pluviômetro CEMADEN próximo ao pico; o gráfico é substituído pelo aviso explícito.
  semPluviometro,

  /// Ainda não há registros sincronizados para o pico.
  aindaIndisponivel,
}

/// Projeção pronta para desenho de uma das 14 barras diárias (Dumb UI).
class BarraHistoricoChuvaApresentacao {
  /// Data curta formatada (`DD/MM`).
  final String rotuloDataCurta;

  /// Verdadeiro quando o dia teve leitura válida do pluviômetro (inclusive `0,0 mm` medido).
  final bool medido;

  /// Fração vertical normalizada em `[0.0, 1.0]` dentro da área útil das barras.
  final double fracaoAltura;

  /// Texto acessível completo descrevendo o dia (`DD/MM: X.X mm` ou `DD/MM: Sem medição`).
  final String rotuloAcessibilidade;

  const BarraHistoricoChuvaApresentacao({
    required this.rotuloDataCurta,
    required this.medido,
    required this.fracaoAltura,
    required this.rotuloAcessibilidade,
  });
}

/// ViewModel de apresentação pura do histórico de 14 dias de chuva observada (PEA-0015).
///
/// Concentra toda a formatação numérica, datas curtas, normalização de escala das barras e textos
/// traduzidos para que [GraficoHistoricoChuvaPico] opere como Dumb UI pura, sem importar serviços.
class HistoricoChuvaPicoViewModel {
  /// Teto mínimo da escala vertical (`mm`) para que chuvas fracas não preencham 100% da barra.
  static const double tetoMinimoEscalaMm = 10.0;

  /// Fração mínima visível para dias medidos com precipitação estritamente positiva (`> 0 mm`).
  static const double fracaoMinimaChuvaPositiva = 0.10;

  final EstadoGraficoHistoricoChuva estado;
  final String titulo;
  final List<BarraHistoricoChuvaApresentacao> barras;
  final String? rotuloInicioJanela;
  final String? rotuloFimJanela;
  final String? textoTotalPeriodo;
  final String? textoMaiorDia;
  final String? textoChuva24h;
  final String? textoFonteEstacao;
  final String? textoAvisoPrincipal;
  final String? textoEmFormacao;
  final String? textoLegendaSemMedicao;
  final String? textoAtualizadoEm;

  const HistoricoChuvaPicoViewModel({
    required this.estado,
    required this.titulo,
    required this.barras,
    this.rotuloInicioJanela,
    this.rotuloFimJanela,
    this.textoTotalPeriodo,
    this.textoMaiorDia,
    this.textoChuva24h,
    this.textoFonteEstacao,
    this.textoAvisoPrincipal,
    this.textoEmFormacao,
    this.textoLegendaSemMedicao,
    this.textoAtualizadoEm,
  });

  /// Constrói a apresentação imutável a partir do [ResumoHistoricoChuvaPico] projetado pelo serviço.
  factory HistoricoChuvaPicoViewModel.deResumo(
    ResumoHistoricoChuvaPico resumo,
  ) {
    final titulo = tr(ChaveTexto.climaHistoricoTitulo);
    final chuva24h = resumo.chuva24h;
    final texto24h = chuva24h != null &&
            chuva24h.status == StatusMedicaoChuva.medido &&
            chuva24h.milimetros != null
        ? tr(ChaveTexto.climaChuva24h, {'mm': _formatarMm(chuva24h.milimetros!)})
        : null;
    final textoAtualizado = resumo.atualizadoEm != null
        ? tr(
            ChaveTexto.climaHistoricoAtualizadoEm,
            {'data': _formatarDataCurta(resumo.atualizadoEm!)},
          )
        : null;
    final textoEstacao = !resumo.semPluviometro &&
            resumo.estacaoNome != null &&
            resumo.distanciaKm != null
        ? tr(
            ChaveTexto.climaHistoricoFonte,
            {
              'estacao': resumo.estacaoNome!,
              'km': _formatarMm(resumo.distanciaKm!),
            },
          )
        : null;

    if (resumo.semPluviometro) {
      return HistoricoChuvaPicoViewModel(
        estado: EstadoGraficoHistoricoChuva.semPluviometro,
        titulo: titulo,
        barras: const [],
        textoAvisoPrincipal: tr(ChaveTexto.climaHistoricoSemPluviometro),
        textoAtualizadoEm: textoAtualizado,
      );
    }

    if (!resumo.possuiRegistros) {
      return HistoricoChuvaPicoViewModel(
        estado: EstadoGraficoHistoricoChuva.aindaIndisponivel,
        titulo: titulo,
        barras: const [],
        textoChuva24h: texto24h,
        textoFonteEstacao: textoEstacao,
        textoAvisoPrincipal: tr(ChaveTexto.climaHistoricoAindaIndisponivel),
        textoAtualizadoEm: textoAtualizado,
      );
    }

    final tetoMm = math.max(
      tetoMinimoEscalaMm,
      resumo.maiorDia?.milimetros ?? 0.0,
    );
    final rotuloSemMedicao = tr(ChaveTexto.climaSemMedicao);
    var possuiBarraSemMedicao = false;

    final barras = resumo.barras.map((b) {
      final dataCurta = _formatarDataCurta(b.data);
      if (!b.medido || b.milimetros == null) {
        possuiBarraSemMedicao = true;
        return BarraHistoricoChuvaApresentacao(
          rotuloDataCurta: dataCurta,
          medido: false,
          fracaoAltura: 1.0,
          rotuloAcessibilidade: '$dataCurta: $rotuloSemMedicao',
        );
      }
      final mm = b.milimetros!;
      final fracao = mm <= 0.0
          ? 0.0
          : (mm / tetoMm).clamp(fracaoMinimaChuvaPositiva, 1.0);
      return BarraHistoricoChuvaApresentacao(
        rotuloDataCurta: dataCurta,
        medido: true,
        fracaoAltura: fracao,
        rotuloAcessibilidade: '$dataCurta: ${_formatarMm(mm)} mm',
      );
    }).toList(growable: false);

    final maior = resumo.maiorDia;
    final emFormacao = resumo.emFormacaoDesde;

    return HistoricoChuvaPicoViewModel(
      estado: EstadoGraficoHistoricoChuva.comBarras,
      titulo: titulo,
      barras: barras,
      rotuloInicioJanela: barras.first.rotuloDataCurta,
      rotuloFimJanela: barras.last.rotuloDataCurta,
      textoTotalPeriodo: tr(
        ChaveTexto.climaHistoricoTotal,
        {
          'mm': _formatarMm(resumo.totalMm),
          'medidos': resumo.diasMedidos,
          'dias': barras.length,
        },
      ),
      textoMaiorDia: maior != null && maior.milimetros != null
          ? tr(
              ChaveTexto.climaHistoricoMaiorDia,
              {
                'mm': _formatarMm(maior.milimetros!),
                'data': _formatarDataCurta(maior.data),
              },
            )
          : null,
      textoChuva24h: texto24h,
      textoFonteEstacao: textoEstacao,
      textoEmFormacao: emFormacao != null
          ? tr(
              ChaveTexto.climaHistoricoEmFormacao,
              {'data': _formatarDataCurta(emFormacao)},
            )
          : null,
      textoLegendaSemMedicao: possuiBarraSemMedicao
          ? tr(ChaveTexto.climaHistoricoDiaSemMedicao)
          : null,
      textoAtualizadoEm: textoAtualizado,
    );
  }

  /// Formata a linha compacta para os cartões da gaveta `Explorar`, retornando `null` quando
  /// não houver nenhum dia efetivamente medido por pluviômetro (evitando sugerir `0 mm` sem leitura).
  static String? formatarResumoCompacto(ResumoHistoricoChuvaPico resumo) {
    if (!resumo.possuiRegistros ||
        resumo.semPluviometro ||
        resumo.diasMedidos <= 0) {
      return null;
    }
    return tr(
      ChaveTexto.climaHistoricoResumoCompacto,
      {'mm': _formatarMm(resumo.totalMm)},
    );
  }

  static String _formatarMm(double valor) => valor.toStringAsFixed(1);

  static String _formatarDataCurta(DateTime data) {
    final d = data.day.toString().padLeft(2, '0');
    final m = data.month.toString().padLeft(2, '0');
    return '$d/$m';
  }
}
