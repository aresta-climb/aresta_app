// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import '../../data/modelos/modelos_clima_pico.dart';

/// Barra diária do histórico de chuva observada de um pico.
class BarraDiaChuva {
  final DateTime data;
  final StatusMedicaoChuva status;

  /// Milímetros medidos (somente quando [status] é `medido`).
  final double? milimetros;

  const BarraDiaChuva({
    required this.data,
    required this.status,
    this.milimetros,
  });

  /// Verdadeiro quando o dia possui chuva medida por pluviômetro (inclusive `0 mm` medido).
  bool get medido => status == StatusMedicaoChuva.medido;
}

/// Resumo imutável dos últimos [ProjetorHistoricoChuvaPico.totalDias] dias de chuva medida de um pico.
class ResumoHistoricoChuvaPico {
  /// Barras do dia mais antigo (índice 0) até ontem.
  final List<BarraDiaChuva> barras;
  final double totalMm;
  final int diasMedidos;

  /// Dia medido com o maior acumulado (`null` quando nenhum dia medido teve chuva).
  final BarraDiaChuva? maiorDia;

  /// Estação do registro mais recente com estação conhecida.
  final String? estacaoNome;
  final double? distanciaKm;

  /// Verdadeiro quando o registro mais recente do pico indica ausência de pluviômetro no raio.
  final bool semPluviometro;

  /// Data do primeiro registro quando posterior ao início da janela (histórico em formação).
  final DateTime? emFormacaoDesde;

  /// Verdadeiro quando existe ao menos um registro do pico na janela.
  final bool possuiRegistros;

  /// Acumulado das últimas 24 h publicado no snapshot atual (quando disponível).
  final Chuva24hPico? chuva24h;

  /// Instante da última sincronização do histórico (exibido offline).
  final DateTime? atualizadoEm;

  const ResumoHistoricoChuvaPico({
    required this.barras,
    required this.totalMm,
    required this.diasMedidos,
    this.maiorDia,
    this.estacaoNome,
    this.distanciaKm,
    this.semPluviometro = false,
    this.emFormacaoDesde,
    this.possuiRegistros = false,
    this.chuva24h,
    this.atualizadoEm,
  });
}

/// Projeção pura dos registros diários de chuva medida na janela fixa exibida no cartão do pico.
abstract final class ProjetorHistoricoChuvaPico {
  /// Quantidade de dias exibidos no gráfico (PEA-0015).
  static const int totalDias = 14;

  /// Projeta [registros] do pico na janela `[hoje - 14, hoje - 1]`; dias sem registro aparecem
  /// como `sem_medicao` (nunca como `0 mm`).
  static ResumoHistoricoChuvaPico projetar({
    required List<RegistroHistoricoChuvaPico> registros,
    Chuva24hPico? chuva24h,
    required DateTime hoje,
    DateTime? atualizadoEm,
  }) {
    final dataHoje = DateTime.utc(hoje.year, hoje.month, hoje.day);
    final inicio = dataHoje.subtract(const Duration(days: totalDias));
    final naJanela = registros
        .where((r) => !r.data.isBefore(inicio) && r.data.isBefore(dataHoje))
        .toList()
      ..sort((a, b) => a.data.compareTo(b.data));
    final porData = {for (final r in naJanela) r.data: r};

    final barras = List<BarraDiaChuva>.generate(totalDias, (i) {
      final data = inicio.add(Duration(days: i));
      final registro = porData[data];
      return BarraDiaChuva(
        data: data,
        status: registro?.status ?? StatusMedicaoChuva.semMedicao,
        milimetros: registro?.milimetros,
      );
    }, growable: false);

    final medidas = barras.where((b) => b.medido).toList();
    final totalMm = medidas.fold<double>(0, (s, b) => s + b.milimetros!);
    BarraDiaChuva? maiorDia;
    for (final b in medidas) {
      if (b.milimetros! > (maiorDia?.milimetros ?? 0)) maiorDia = b;
    }
    final comEstacao = naJanela.where((r) => r.estacaoNome != null);
    final ultimoStatus =
        naJanela.isNotEmpty ? naJanela.last.status : chuva24h?.status;
    final semPluviometro = ultimoStatus == StatusMedicaoChuva.semPluviometro;

    return ResumoHistoricoChuvaPico(
      barras: barras,
      totalMm: totalMm,
      diasMedidos: medidas.length,
      maiorDia: maiorDia,
      estacaoNome: comEstacao.isNotEmpty
          ? comEstacao.last.estacaoNome
          : chuva24h?.estacaoNome,
      distanciaKm: comEstacao.isNotEmpty
          ? comEstacao.last.distanciaKm
          : chuva24h?.distanciaKm,
      semPluviometro: semPluviometro,
      emFormacaoDesde:
          !semPluviometro && naJanela.isNotEmpty && naJanela.first.data.isAfter(inicio)
              ? naJanela.first.data
              : null,
      possuiRegistros: naJanela.isNotEmpty,
      chuva24h: chuva24h,
      atualizadoEm: atualizadoEm,
    );
  }
}
