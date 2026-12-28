// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

/// Motor leve e nativo em Dart (zero dependências externas) de Mutation Testing para os
/// módulos críticos de lógica, segurança e protocolo do `aresta_app` acrescidos dos
/// arquivos modificados desde a última execução concluída (`--base-sha`).
library;

import 'dart:async';
import 'dart:io';

/// Par (arquivo fonte em `lib/` e teste espelhado 1:1 em `test/`) avaliado pelo auditor.
class AlvoMutacaoDart {
  /// Caminho relativo ao diretório `frontend/` (ex.: `lib/services/...`).
  final String arquivoFonte;

  /// Caminho relativo ao diretório `frontend/` (ex.: `test/services/..._test.dart`).
  final String arquivoTeste;

  /// Cria um alvo de mutação Dart.
  const AlvoMutacaoDart({
    required this.arquivoFonte,
    required this.arquivoTeste,
  });
}

/// Representa uma mutação semântica determinística sobre uma linha executável Dart.
class MutanteCodigoDart {
  /// Identificador único do mutante (`L<linha>:<operador>:<indice>`).
  final String id;

  /// Número da linha 1-based onde a mutação foi aplicada.
  final int linha;

  /// Categoria do operador de mutação (`igualdade`, `logico`, `fronteira`, `booleano`, `negacao`).
  final String operador;

  /// Trecho original da linha.
  final String original;

  /// Trecho mutado da linha.
  final String mutado;

  /// Código completo do arquivo com a mutação aplicada.
  final String codigoMutado;

  /// Cria uma instância de [MutanteCodigoDart].
  const MutanteCodigoDart({
    required this.id,
    required this.linha,
    required this.operador,
    required this.original,
    required this.mutado,
    required this.codigoMutado,
  });
}

/// Resultado consolidado de Mutation Testing para um módulo Dart.
class ResultadoMutacaoAlvoDart {
  /// Caminho relativo do arquivo fonte avaliado.
  final String arquivoFonte;

  /// Total de mutantes gerados e executados.
  final int totalMutantes;

  /// Total de mutantes eliminados pela suíte de testes.
  final int eliminados;

  /// Lista ordenada de mutantes que sobreviveram aos testes.
  final List<MutanteCodigoDart> sobreviventes;

  /// Percentual de mutantes eliminados (0.0 a 100.0).
  final double scorePercentual;

  /// Cria um [ResultadoMutacaoAlvoDart].
  const ResultadoMutacaoAlvoDart({
    required this.arquivoFonte,
    required this.totalMutantes,
    required this.eliminados,
    required this.sobreviventes,
    required this.scorePercentual,
  });
}

/// Os 6 módulos críticos de lógica, segurança e protocolo sempre auditados no `aresta_app`.
const List<AlvoMutacaoDart> kAlvosMutacaoCriticosApp = <AlvoMutacaoDart>[
  AlvoMutacaoDart(
    arquivoFonte: 'lib/services/autenticacao/coordenador_exclusao_conta.dart',
    arquivoTeste:
        'test/services/autenticacao/coordenador_exclusao_conta_test.dart',
  ),
  AlvoMutacaoDart(
    arquivoFonte: 'lib/services/comunidade/despachante_fila_interacoes.dart',
    arquivoTeste:
        'test/services/comunidade/despachante_fila_interacoes_test.dart',
  ),
  AlvoMutacaoDart(
    arquivoFonte: 'lib/services/clima/decodificador_indice_dinamico.dart',
    arquivoTeste: 'test/services/clima/decodificador_indice_dinamico_test.dart',
  ),
  AlvoMutacaoDart(
    arquivoFonte: 'lib/services/clima/decodificador_comunidade_dinamica.dart',
    arquivoTeste:
        'test/services/clima/decodificador_comunidade_dinamica_test.dart',
  ),
  AlvoMutacaoDart(
    arquivoFonte: 'lib/services/clima/calculadora_umidade_pico.dart',
    arquivoTeste: 'test/services/clima/calculadora_umidade_pico_test.dart',
  ),
  AlvoMutacaoDart(
    arquivoFonte: 'lib/services/caderneta/compilador_estatisticas.dart',
    arquivoTeste: 'test/services/caderneta/compilador_estatisticas_test.dart',
  ),
];

class _RegraMutacaoDart {
  final String operador;
  final RegExp regex;
  final String Function(Match) substituir;

  const _RegraMutacaoDart(this.operador, this.regex, this.substituir);
}

final List<_RegraMutacaoDart> _regrasMutacaoDart = <_RegraMutacaoDart>[
  _RegraMutacaoDart('igualdade', RegExp(r'(?<![=!<>])==(?!=)'), (_) => '!='),
  _RegraMutacaoDart('igualdade', RegExp(r'!='), (_) => '=='),
  _RegraMutacaoDart('logico', RegExp(r'&&'), (_) => '||'),
  _RegraMutacaoDart('fronteira', RegExp(r'>='), (_) => '>'),
  _RegraMutacaoDart('fronteira', RegExp(r'<='), (_) => '<'),
  _RegraMutacaoDart(
    'booleano',
    RegExp(r'\breturn\s+false\b'),
    (_) => 'return true',
  ),
  _RegraMutacaoDart(
    'negacao',
    RegExp(r'\bif\s*\(\s*!([a-zA-Z_$][\w$.]*)\s*\)'),
    (m) => m.group(0)!.replaceFirst('!', ''),
  ),
];

bool _linhaIgnoravelDart(String linhaTrim) {
  if (linhaTrim.isEmpty) return true;
  return linhaTrim.startsWith('//') ||
      linhaTrim.startsWith('*') ||
      linhaTrim.startsWith('import ') ||
      linhaTrim.startsWith('export ') ||
      linhaTrim.startsWith('part ') ||
      linhaTrim.startsWith('library') ||
      linhaTrim.startsWith('debugPrint(') ||
      linhaTrim.startsWith('assert(');
}

/// Gera mutantes semânticos determinísticos sobre linhas executáveis Dart.
List<MutanteCodigoDart> gerarMutantesCodigoDart(
  String codigoFonte, {
  int limiteMutantes = 30,
}) {
  final linhas = codigoFonte.split(RegExp(r'\r?\n'));
  final mutantes = <MutanteCodigoDart>[];
  var dentroComentarioBloco = false;

  for (var idx = 0; idx < linhas.length; idx++) {
    final linhaOriginal = linhas[idx];
    final trim = linhaOriginal.trim();

    if (dentroComentarioBloco) {
      if (trim.contains('*/')) dentroComentarioBloco = false;
      continue;
    }
    if (trim.startsWith('/*')) {
      if (!trim.contains('*/')) dentroComentarioBloco = true;
      continue;
    }
    if (_linhaIgnoravelDart(trim)) {
      continue;
    }

    for (final regra in _regrasMutacaoDart) {
      final match = regra.regex.firstMatch(linhaOriginal);
      if (match == null) continue;

      final linhaMutada = linhaOriginal.replaceFirstMapped(
        regra.regex,
        regra.substituir,
      );
      if (linhaMutada == linhaOriginal) continue;

      final copia = List<String>.of(linhas);
      copia[idx] = linhaMutada;
      mutantes.add(
        MutanteCodigoDart(
          id: 'L${idx + 1}:${regra.operador}:${mutantes.length + 1}',
          linha: idx + 1,
          operador: regra.operador,
          original: trim,
          mutado: linhaMutada.trim(),
          codigoMutado: copia.join('\n'),
        ),
      );

      if (mutantes.length >= limiteMutantes) {
        return mutantes;
      }
    }
  }

  return mutantes;
}

double _calcularScore(int eliminados, int total) {
  if (total <= 0) return 100.0;
  return ((eliminados / total) * 1000).round() / 10.0;
}

/// Resolve caminhos modificados no repositório em alvos de mutação com teste espelhado 1:1,
/// excluindo arquivos gerados (`.g.dart`, `.pb*.dart`), submódulo `aresta_api` e duplicatas.
List<AlvoMutacaoDart> resolverAlvosModificadosDart(
  Iterable<String> caminhosModificados, {
  required bool Function(String caminhoRelativoFrontend) existeArquivo,
  List<AlvoMutacaoDart> alvosJaIncluidos = kAlvosMutacaoCriticosApp,
}) {
  final fontesIncluidas = alvosJaIncluidos.map((a) => a.arquivoFonte).toSet();
  final resolvidos = <AlvoMutacaoDart>[];

  for (final bruto in caminhosModificados) {
    var caminho = bruto.trim().replaceAll(r'\', '/');
    if (caminho.startsWith('./')) {
      caminho = caminho.substring(2);
    }
    if (caminho.startsWith('frontend/')) {
      caminho = caminho.substring('frontend/'.length);
    }
    if (!caminho.startsWith('lib/') ||
        !caminho.endsWith('.dart') ||
        caminho.startsWith('lib/aresta_api/') ||
        caminho.startsWith('lib/i18n/generated/') ||
        caminho.endsWith('.g.dart') ||
        caminho.endsWith('.pb.dart') ||
        caminho.endsWith('.pbenum.dart') ||
        caminho.endsWith('.pbjson.dart') ||
        caminho.endsWith('.pbserver.dart') ||
        fontesIncluidas.contains(caminho)) {
      continue;
    }

    final testeEspelhado =
        'test/${caminho.substring('lib/'.length).replaceAll(RegExp(r'\.dart$'), '_test.dart')}';
    if (existeArquivo(testeEspelhado)) {
      fontesIncluidas.add(caminho);
      resolvidos.add(
        AlvoMutacaoDart(
          arquivoFonte: caminho,
          arquivoTeste: testeEspelhado,
        ),
      );
    }
  }

  return resolvidos;
}

/// Executa os mutantes de um alvo restaurando garantidamente o arquivo original em `finally`.
///
/// [executarTeste] deve retornar `true` quando o mutante foi **eliminado** (isto é, o teste falhou).
Future<ResultadoMutacaoAlvoDart> avaliarAlvoEmDisco({
  required AlvoMutacaoDart alvo,
  required String raizFrontend,
  required Future<bool> Function(String arquivoTeste) executarTeste,
  int limiteMutantesPorArquivo = 30,
}) async {
  final arquivo = File('$raizFrontend/${alvo.arquivoFonte}');
  final codigoOriginal = arquivo.readAsStringSync();
  final mutantes = gerarMutantesCodigoDart(
    codigoOriginal,
    limiteMutantes: limiteMutantesPorArquivo,
  );
  final sobreviventes = <MutanteCodigoDart>[];

  try {
    for (final mutante in mutantes) {
      arquivo.writeAsStringSync(mutante.codigoMutado);
      final eliminado = await executarTeste(alvo.arquivoTeste);
      if (!eliminado) {
        sobreviventes.add(mutante);
      }
    }
  } finally {
    arquivo.writeAsStringSync(codigoOriginal);
  }

  final eliminados = mutantes.length - sobreviventes.length;
  return ResultadoMutacaoAlvoDart(
    arquivoFonte: alvo.arquivoFonte,
    totalMutantes: mutantes.length,
    eliminados: eliminados,
    sobreviventes: List<MutanteCodigoDart>.unmodifiable(sobreviventes),
    scorePercentual: _calcularScore(eliminados, mutantes.length),
  );
}

/// Formata o relatório textual consolidado com Mutation Score e mutantes sobreviventes.
String formatarRelatorioMutacaoDart(
  List<ResultadoMutacaoAlvoDart> resultados,
  double minScore,
) {
  var totalMutantes = 0;
  var totalEliminados = 0;
  final linhas = <String>[];

  for (final res in resultados) {
    totalMutantes += res.totalMutantes;
    totalEliminados += res.eliminados;
    linhas.add(
      '  - ${res.arquivoFonte}: ${res.scorePercentual.toStringAsFixed(1)}% '
      '(${res.eliminados}/${res.totalMutantes} eliminados)',
    );
    for (final s in res.sobreviventes) {
      linhas.add(
        '      [Sobrevivente] ${s.id} (L${s.linha} ${s.operador}): '
        '${s.original}  ==>  ${s.mutado}',
      );
    }
  }

  final scoreGlobal = _calcularScore(totalEliminados, totalMutantes);
  final status = scoreGlobal >= minScore ? 'APROVADO' : 'REPROVADO';
  return <String>[
    '[Auditoria Mutação App: $status] Score Global: '
        '${scoreGlobal.toStringAsFixed(1)}% '
        '($totalEliminados/$totalMutantes, mínimo ${minScore.toStringAsFixed(1)}%)',
    ...linhas,
  ].join('\n');
}

Future<List<String>> _listarArquivosModificadosGitPadrao(
  String baseSha,
  String raizFrontend,
) async {
  final resultado = await Process.run(
    'git',
    <String>['diff', '--name-only', '$baseSha...HEAD'],
    workingDirectory: raizFrontend,
  );
  if (resultado.exitCode != 0) {
    return const <String>[];
  }
  return resultado.stdout
      .toString()
      .split(RegExp(r'\r?\n'))
      .map((l) => l.trim())
      .where((l) => l.isNotEmpty)
      .toList();
}

/// Executa um processo externo drenando `stdout`/`stderr` com timeout rígido.
///
/// Retorna `true` quando o processo termina com código diferente de zero **ou**
/// excede [timeout] (encerrando o processo via `SIGKILL` para eliminar mutantes
/// que introduzam loops infinitos).
Future<bool> executarProcessoComTimeout({
  required String executavel,
  required List<String> argumentos,
  required String workingDirectory,
  Duration timeout = const Duration(seconds: 60),
}) async {
  final processo = await Process.start(
    executavel,
    argumentos,
    workingDirectory: workingDirectory,
  );
  unawaited(processo.stdout.drain<void>());
  unawaited(processo.stderr.drain<void>());

  final codigoSaida = await processo.exitCode.timeout(
    timeout,
    onTimeout: () {
      processo.kill(ProcessSignal.sigkill);
      return -1;
    },
  );
  return codigoSaida != 0;
}

Future<bool> _executarFlutterTestPadrao(
  String arquivoTeste,
  String raizFrontend,
) {
  return executarProcessoComTimeout(
    executavel: Platform.isWindows ? 'flutter.bat' : 'flutter',
    argumentos: <String>[
      'test',
      '--no-pub',
      '--fail-fast',
      '--timeout=25s',
      arquivoTeste,
    ],
    workingDirectory: raizFrontend,
  );
}

/// Orquestra a CLI de Mutation Testing retornando `0` (aprovado) ou `1` (reprovado).
Future<int> executarCliAuditorMutacaoDart(
  List<String> args, {
  List<AlvoMutacaoDart>? alvos,
  bool Function(String caminhoRelativoFrontend)? existeArquivo,
  Future<List<String>> Function(String baseSha)? listarArquivosModificadosGit,
  Future<ResultadoMutacaoAlvoDart> Function(AlvoMutacaoDart alvo)? avaliarAlvo,
  void Function(String mensagem)? imprimir,
  String? raizFrontend,
}) async {
  var minScore = 80.0;
  var filtroAlvo = '';
  var baseSha = '';
  var limiteMutantesPorArquivo = 30;
  final arquivosModificadosCli = <String>[];

  for (var i = 0; i < args.length; i++) {
    if (args[i] == '--min-score' && i + 1 < args.length) {
      minScore = double.parse(args[++i]);
    } else if (args[i] == '--alvo' && i + 1 < args.length) {
      filtroAlvo = args[++i];
    } else if (args[i] == '--base-sha' && i + 1 < args.length) {
      baseSha = args[++i].trim();
    } else if (args[i] == '--limite-mutantes' && i + 1 < args.length) {
      limiteMutantesPorArquivo = int.parse(args[++i]);
    } else if (args[i] == '--arquivos-modificados' && i + 1 < args.length) {
      for (final item in args[++i].split(',')) {
        if (item.trim().isNotEmpty) arquivosModificadosCli.add(item.trim());
      }
    }
  }

  final raiz = raizFrontend ?? Directory.current.path;
  final checarExiste =
      existeArquivo ?? (caminho) => File('$raiz/$caminho').existsSync();
  final escrever = imprimir ?? stdout.writeln;

  final alvosEfetivos = List<AlvoMutacaoDart>.of(
    alvos ?? kAlvosMutacaoCriticosApp,
  );
  final modificados = List<String>.of(arquivosModificadosCli);
  if (baseSha.isNotEmpty) {
    final listarGit =
        listarArquivosModificadosGit ??
        (sha) => _listarArquivosModificadosGitPadrao(sha, raiz);
    modificados.addAll(await listarGit(baseSha));
  }
  if (modificados.isNotEmpty) {
    alvosEfetivos.addAll(
      resolverAlvosModificadosDart(
        modificados,
        existeArquivo: checarExiste,
        alvosJaIncluidos: alvosEfetivos,
      ),
    );
  }

  final alvosFiltrados = filtroAlvo.isEmpty
      ? alvosEfetivos
      : alvosEfetivos
            .where((a) => a.arquivoFonte.contains(filtroAlvo))
            .toList();

  final avaliador =
      avaliarAlvo ??
      (alvo) => avaliarAlvoEmDisco(
        alvo: alvo,
        raizFrontend: raiz,
        limiteMutantesPorArquivo: limiteMutantesPorArquivo,
        executarTeste: (teste) => _executarFlutterTestPadrao(teste, raiz),
      );

  final resultados = <ResultadoMutacaoAlvoDart>[];
  for (var i = 0; i < alvosFiltrados.length; i++) {
    final alvo = alvosFiltrados[i];
    final res = await avaliador(alvo);
    resultados.add(res);
    escrever(
      '  [${i + 1}/${alvosFiltrados.length}] ${res.arquivoFonte}: '
      '${res.scorePercentual.toStringAsFixed(1)}% '
      '(${res.eliminados}/${res.totalMutantes} eliminados)',
    );
    if (imprimir == null) {
      await stdout.flush();
    }
  }

  escrever(formatarRelatorioMutacaoDart(resultados, minScore));
  final totalMutantes = resultados.fold<int>(
    0,
    (acc, r) => acc + r.totalMutantes,
  );
  final totalEliminados = resultados.fold<int>(
    0,
    (acc, r) => acc + r.eliminados,
  );
  final scoreGlobal = _calcularScore(totalEliminados, totalMutantes);
  return scoreGlobal >= minScore ? 0 : 1;
}

Future<void> main(List<String> args) async {
  exitCode = await executarCliAuditorMutacaoDart(args);
}
