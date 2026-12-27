// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

// ignore_for_file: avoid_print

import 'dart:io';

/// Resultado consolidado da leitura de um arquivo `lcov.info` excluindo artefatos gerados.
class ResultadoCobertura {
  /// Indica se o arquivo `lcov.info` existia no caminho informado.
  final bool arquivoEncontrado;

  /// Total de linhas executáveis não geradas encontradas.
  final int linhasEncontradas;

  /// Total de linhas executáveis não geradas cobertas por testes.
  final int linhasCobertas;

  /// Percentual de cobertura (`0.0` a `100.0`).
  final double percentual;

  /// Lista de arquivos não gerados que ainda possuem ao menos uma linha descoberta.
  final List<({String arquivo, List<int> linhasDescobertas})>
  arquivosDescobertos;

  const ResultadoCobertura({
    required this.arquivoEncontrado,
    required this.linhasEncontradas,
    required this.linhasCobertas,
    required this.percentual,
    required this.arquivosDescobertos,
  });
}

/// Ponto de entrada CLI para geração do relatório HTML e validação do gate `--minimo`.
void main(List<String> args) {
  exitCode = executarCliCobertura(args);
}

/// Identifica caminhos gerados externamente que são excluídos da métrica de cobertura
/// em alinhamento exato com `isolamento_mvvm_modulos_test.dart`.
bool ehArquivoGeradoIgnorado(String caminhoOriginal) {
  final normalizado = caminhoOriginal.replaceAll('\\', '/');
  return normalizado.contains('lib/aresta_api/') ||
      normalizado.startsWith('aresta_api/') ||
      normalizado.endsWith('.g.dart') ||
      normalizado == 'lib/firebase_options.dart' ||
      normalizado.endsWith('/lib/firebase_options.dart') ||
      normalizado == 'firebase_options.dart';
}

/// Executa o comando CLI de cobertura, retornando o código de saída (`0` aprovado, `1` violação, `2` argumento inválido).
int executarCliCobertura(List<String> args) {
  final diretorioAtual = Directory.current.path.replaceAll('\\', '/');
  var lcovPath = diretorioAtual.endsWith('/coverage') ||
          diretorioAtual == 'coverage'
      ? 'lcov.info'
      : 'coverage/lcov.info';
  var outHtmlPath = diretorioAtual.endsWith('/coverage') ||
          diretorioAtual == 'coverage'
      ? 'coverage_report.html'
      : 'coverage/coverage_report.html';
  double? minimo;
  var gerarHtml = true;

  for (final arg in args) {
    if (arg.startsWith('--minimo=')) {
      final valorBruto = arg.substring('--minimo='.length).trim();
      final parseado = double.tryParse(valorBruto);
      if (parseado == null || parseado < 0 || parseado > 100) {
        stderr.writeln(
          'Valor inválido para --minimo: "$valorBruto". Informe um número entre 0 e 100.',
        );
        return 2;
      }
      minimo = parseado;
    } else if (arg.startsWith('--lcov=')) {
      lcovPath = arg.substring('--lcov='.length).trim();
    } else if (arg.startsWith('--html=')) {
      outHtmlPath = arg.substring('--html='.length).trim();
    } else if (arg == '--sem-html') {
      gerarHtml = false;
    }
  }

  final resultado = generateReport(
    lcovPath,
    outHtmlPath,
    gerarHtml: gerarHtml,
  );

  if (!resultado.arquivoEncontrado) {
    if (minimo != null) {
      stderr.writeln(
        'Gate de cobertura reprovado: arquivo LCOV ausente em "$lcovPath".',
      );
      return 1;
    }
    return 0;
  }

  print(
    'Cobertura não gerada: ${resultado.percentual.toStringAsFixed(2)}% '
    '(${resultado.linhasCobertas}/${resultado.linhasEncontradas} linhas)',
  );

  if (minimo != null) {
    final violouMinimo = resultado.linhasEncontradas == 0 ||
        resultado.percentual < minimo ||
        (minimo >= 100.0 && resultado.arquivosDescobertos.isNotEmpty);
    if (violouMinimo) {
      stderr.writeln(
        'Gate de cobertura reprovado: obtido ${resultado.percentual.toStringAsFixed(2)}% '
        '(${resultado.linhasCobertas}/${resultado.linhasEncontradas}), '
        'mínimo exigido: ${minimo.toStringAsFixed(2)}%.',
      );
      for (final item in resultado.arquivosDescobertos) {
        stderr.writeln(
          '  - ${item.arquivo}: ${item.linhasDescobertas.length} linha(s) descoberta(s) ${item.linhasDescobertas}',
        );
      }
      return 1;
    }
    print(
      'Gate de cobertura aprovado (>= ${minimo.toStringAsFixed(2)}%, 0 linhas descobertas).',
    );
  }

  return 0;
}

/// Processa o arquivo LCOV em [lcovPath], gera opcionalmente o relatório HTML em [outHtmlPath]
/// e devolve o [ResultadoCobertura] consolidado apenas para arquivos não gerados.
ResultadoCobertura generateReport(
  String lcovPath,
  String outHtmlPath, {
  bool gerarHtml = true,
}) {
  final file = File(lcovPath);
  if (!file.existsSync()) {
    print('Arquivo de coverage não encontrado em: $lcovPath');
    return const ResultadoCobertura(
      arquivoEncontrado: false,
      linhasEncontradas: 0,
      linhasCobertas: 0,
      percentual: 0.0,
      arquivosDescobertos: [],
    );
  }

  final lines = file.readAsLinesSync();

  var currentFile = '';
  var fileFound = 0;
  var fileHit = 0;
  var totalFound = 0;
  var totalHit = 0;
  var currentUncoveredLines = <int>[];

  final fileStats = <Map<String, dynamic>>[];
  final arquivosDescobertos =
      <({String arquivo, List<int> linhasDescobertas})>[];

  var ignoreCurrentFile = false;

  for (final line in lines) {
    if (line.startsWith('SF:')) {
      currentFile = line.substring(3).replaceAll('\\', '/');
      if (ehArquivoGeradoIgnorado(currentFile)) {
        ignoreCurrentFile = true;
      } else {
        ignoreCurrentFile = false;
        fileFound = 0;
        fileHit = 0;
        currentUncoveredLines = <int>[];
      }
    } else if (!ignoreCurrentFile) {
      if (line.startsWith('DA:')) {
        final partes = line.substring(3).split(',');
        if (partes.length >= 2) {
          final numeroLinha = int.tryParse(partes[0]);
          final acertos = int.tryParse(partes[1]);
          if (numeroLinha != null && acertos != null && acertos == 0) {
            currentUncoveredLines.add(numeroLinha);
          }
        }
      } else if (line.startsWith('LF:')) {
        fileFound = int.parse(line.substring(3));
        totalFound += fileFound;
      } else if (line.startsWith('LH:')) {
        fileHit = int.parse(line.substring(3));
        totalHit += fileHit;
      } else if (line == 'end_of_record') {
        if (fileFound > 0) {
          fileStats.add({
            'file': currentFile,
            'found': fileFound,
            'hit': fileHit,
            'percentage': (fileHit / fileFound) * 100,
          });
          if (fileHit < fileFound || currentUncoveredLines.isNotEmpty) {
            arquivosDescobertos.add((
              arquivo: currentFile,
              linhasDescobertas: List<int>.unmodifiable(currentUncoveredLines),
            ));
          }
        }
      }
    }
  }

  fileStats.sort(
    (a, b) => (a['percentage'] as double).compareTo(b['percentage'] as double),
  );

  final totalPercentage = totalFound > 0 ? (totalHit / totalFound) * 100 : 0.0;

  if (gerarHtml) {
    final html = StringBuffer();
    html.writeln('<!DOCTYPE html>');
    html.writeln('<html lang="pt-BR">');
    html.writeln('<head>');
    html.writeln('    <meta charset="UTF-8">');
    html.writeln(
      '    <meta name="viewport" content="width=device-width, initial-scale=1.0">',
    );
    html.writeln('    <title>Relatório de Cobertura de Testes</title>');
    html.writeln('    <style>');
    html.writeln(
      '        body { font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Helvetica, Arial, sans-serif; line-height: 1.6; color: #333; max-width: 1000px; margin: 0 auto; padding: 20px; }',
    );
    html.writeln(
      '        h1 { border-bottom: 2px solid #eee; padding-bottom: 10px; }',
    );
    html.writeln(
      '        .summary { background: #f8f9fa; border-radius: 8px; padding: 20px; margin-bottom: 30px; border-left: 5px solid #007bff; }',
    );
    html.writeln('        .summary h2 { margin-top: 0; }');
    html.writeln(
      '        table { width: 100%; border-collapse: collapse; margin-top: 20px; }',
    );
    html.writeln(
      '        th, td { padding: 12px; text-align: left; border-bottom: 1px solid #ddd; }',
    );
    html.writeln('        th { background-color: #f2f2f2; font-weight: bold; }');
    html.writeln('        tr:hover { background-color: #f5f5f5; }');
    html.writeln('        .pct-low { color: #d9534f; font-weight: bold; }');
    html.writeln('        .pct-medium { color: #f0ad4e; font-weight: bold; }');
    html.writeln('        .pct-high { color: #5cb85c; font-weight: bold; }');
    html.writeln('    </style>');
    html.writeln('</head>');
    html.writeln('<body>');

    html.writeln('    <h1>📊 Relatório Detalhado de Cobertura de Testes</h1>');

    html.writeln('    <div class="summary">');
    html.writeln('        <h2>Resumo Geral (Excluindo código gerado)</h2>');
    html.writeln(
      '        <p><strong>Cobertura Total:</strong> ${totalPercentage.toStringAsFixed(2)}%</p>',
    );
    html.writeln(
      '        <p><strong>Linhas Cobertas:</strong> $totalHit de $totalFound</p>',
    );
    html.writeln('    </div>');

    html.writeln('    <h2>Cobertura por Arquivo</h2>');
    html.writeln('    <table>');
    html.writeln('        <thead>');
    html.writeln('            <tr>');
    html.writeln('                <th>Arquivo</th>');
    html.writeln('                <th>Cobertura (%)</th>');
    html.writeln('                <th>Linhas Cobertas</th>');
    html.writeln('                <th>Total de Linhas</th>');
    html.writeln('            </tr>');
    html.writeln('        </thead>');
    html.writeln('        <tbody>');

    for (final stat in fileStats) {
      final pct = stat['percentage'] as double;
      var pctClass = 'pct-high';
      if (pct < 50) {
        pctClass = 'pct-low';
      } else if (pct < 80) {
        pctClass = 'pct-medium';
      }

      final hit = stat['hit'] as int;
      final found = stat['found'] as int;
      final fileStr = stat['file'] as String;

      html.writeln('            <tr>');
      html.writeln('                <td>$fileStr</td>');
      html.writeln(
        '                <td class="$pctClass">${pct.toStringAsFixed(2)}%</td>',
      );
      html.writeln('                <td>$hit</td>');
      html.writeln('                <td>$found</td>');
      html.writeln('            </tr>');
    }

    html.writeln('        </tbody>');
    html.writeln('    </table>');
    html.writeln('</body>');
    html.writeln('</html>');

    final outFile = File(outHtmlPath);
    outFile.writeAsStringSync(html.toString());
    print('HTML gerado em: ${outFile.absolute.path}');
  }

  return ResultadoCobertura(
    arquivoEncontrado: true,
    linhasEncontradas: totalFound,
    linhasCobertas: totalHit,
    percentual: totalPercentage,
    arquivosDescobertos: List.unmodifiable(arquivosDescobertos),
  );
}
