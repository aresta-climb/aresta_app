// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

/// Motor leve e nativo em Dart (zero dependências externas) de Mutation Testing para os
/// módulos críticos de lógica, segurança e protocolo do `aresta_app` acrescidos dos
/// arquivos modificados desde a última execução concluída (`--base-sha`).
library;

import 'dart:async';
import 'dart:convert';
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

/// Baseline versionado da trava positiva (*ratchet*) de Mutation Testing.
///
/// Armazena pisos mínimos que só podem ser elevados ao longo do tempo,
/// impedindo qualquer regressão de qualidade dos testes por módulo ou nos críticos.
class BaselineMutacaoDart {
  /// Versão do esquema JSON do baseline.
  final int versao;

  /// Piso mínimo global obrigatório (abaixo dele abre falha/bug de qualidade).
  final double pisoMinimoGlobal;

  /// Score mínimo travado para o conjunto fixo de módulos críticos.
  final double scoreCriticosMinimo;

  /// Score mínimo travado por módulo (`lib/...` -> percentual 0.0..100.0).
  final Map<String, double> modulos;

  /// Cria uma instância imutável de [BaselineMutacaoDart].
  const BaselineMutacaoDart({
    required this.versao,
    required this.pisoMinimoGlobal,
    required this.scoreCriticosMinimo,
    required this.modulos,
  });
}

/// Resultado da verificação de trava positiva (*ratchet*) após uma execução do auditor.
class ResultadoAvaliacaoRatchetDart {
  /// Indica se todas as regras (piso global, módulos críticos e cada módulo travado) passaram.
  final bool aprovado;

  /// Indica se houve aumento estrito ou inclusão de novo módulo no baseline.
  final bool houveAumento;

  /// Score global calculado sobre todos os alvos avaliados.
  final double scoreGlobal;

  /// Score agregado dos módulos críticos quando avaliados integralmente; `null` caso contrário.
  final double? scoreCriticos;

  /// Lista de violações que bloquearam a aprovação.
  final List<String> violacoes;

  /// Lista de evoluções positivas detectadas para atualização do ratchet.
  final List<String> aumentos;

  /// Novo baseline monotonicamente não decrescente (`novo >= anterior`).
  final BaselineMutacaoDart novoBaseline;

  /// Cria um [ResultadoAvaliacaoRatchetDart].
  const ResultadoAvaliacaoRatchetDart({
    required this.aprovado,
    required this.houveAumento,
    required this.scoreGlobal,
    required this.scoreCriticos,
    required this.violacoes,
    required this.aumentos,
    required this.novoBaseline,
  });
}

double _arredondarScore(double valor) => (valor * 10).round() / 10.0;

/// Desserializa o JSON canônico de [BaselineMutacaoDart] em modo Fail-Fast.
BaselineMutacaoDart carregarBaselineMutacaoDart(String conteudoJson) {
  final decodificado = jsonDecode(conteudoJson);
  if (decodificado is! Map<String, dynamic>) {
    throw const FormatException('Baseline de mutação deve ser um objeto JSON.');
  }
  final versao = (decodificado['versao'] as num?)?.toInt() ?? 1;
  final pisoMinimoGlobal = (decodificado['piso_minimo_global'] as num?)
      ?.toDouble();
  final scoreCriticosMinimo = (decodificado['score_criticos_minimo'] as num?)
      ?.toDouble();
  final modulosBrutos = decodificado['modulos'];
  if (pisoMinimoGlobal == null ||
      scoreCriticosMinimo == null ||
      modulosBrutos is! Map) {
    throw const FormatException(
      'Baseline de mutação inválido: campos obrigatórios ausentes.',
    );
  }
  final modulos = <String, double>{};
  for (final entrada in modulosBrutos.entries) {
    final chave = entrada.key.toString().trim();
    final valor = (entrada.value as num).toDouble();
    modulos[chave] = _arredondarScore(valor);
  }
  return BaselineMutacaoDart(
    versao: versao,
    pisoMinimoGlobal: _arredondarScore(pisoMinimoGlobal),
    scoreCriticosMinimo: _arredondarScore(scoreCriticosMinimo),
    modulos: Map<String, double>.unmodifiable(modulos),
  );
}

/// Serializa [baseline] em JSON determinístico ordenado alfabeticamente por módulo.
String serializarBaselineMutacaoDart(BaselineMutacaoDart baseline) {
  final chavesOrdenadas = baseline.modulos.keys.toList()..sort();
  final modulosOrdenados = <String, double>{
    for (final chave in chavesOrdenadas)
      chave: _arredondarScore(baseline.modulos[chave]!),
  };
  final mapa = <String, Object>{
    'versao': baseline.versao,
    'piso_minimo_global': _arredondarScore(baseline.pisoMinimoGlobal),
    'score_criticos_minimo': _arredondarScore(baseline.scoreCriticosMinimo),
    'modulos': modulosOrdenados,
  };
  return '${const JsonEncoder.withIndent('  ').convert(mapa)}\n';
}

/// Avalia os [resultados] contra o [baseline] aplicando trava positiva (*ratchet*):
/// reprova qualquer redução abaixo do travado e calcula um [BaselineMutacaoDart]
/// que só aceita aumentos (ou novos módulos qualificados).
ResultadoAvaliacaoRatchetDart avaliarRatchetMutacaoDart({
  required List<ResultadoMutacaoAlvoDart> resultados,
  required BaselineMutacaoDart baseline,
  required double minScore,
  List<AlvoMutacaoDart> alvosCriticos = kAlvosMutacaoCriticosApp,
  required bool validarCriticos,
}) {
  final pisoEfetivo = minScore > baseline.pisoMinimoGlobal
      ? _arredondarScore(minScore)
      : baseline.pisoMinimoGlobal;
  final totalMutantes = resultados.fold<int>(
    0,
    (acc, r) => acc + r.totalMutantes,
  );
  final totalEliminados = resultados.fold<int>(
    0,
    (acc, r) => acc + r.eliminados,
  );
  final scoreGlobal = _calcularScore(totalEliminados, totalMutantes);

  final violacoes = <String>[];
  final aumentos = <String>[];

  if (scoreGlobal < pisoEfetivo) {
    violacoes.add(
      'Score global ${scoreGlobal.toStringAsFixed(1)}% abaixo do piso mínimo '
      '${pisoEfetivo.toStringAsFixed(1)}%.',
    );
  }

  double? scoreCriticos;
  var novoScoreCriticos = baseline.scoreCriticosMinimo;
  if (validarCriticos) {
    final conjuntoCriticos = alvosCriticos.map((a) => a.arquivoFonte).toSet();
    final resultadosCriticos = resultados
        .where((r) => conjuntoCriticos.contains(r.arquivoFonte))
        .toList();
    if (resultadosCriticos.length == conjuntoCriticos.length) {
      final mutCriticos = resultadosCriticos.fold<int>(
        0,
        (acc, r) => acc + r.totalMutantes,
      );
      final elimCriticos = resultadosCriticos.fold<int>(
        0,
        (acc, r) => acc + r.eliminados,
      );
      scoreCriticos = _calcularScore(elimCriticos, mutCriticos);
      if (scoreCriticos < baseline.scoreCriticosMinimo) {
        violacoes.add(
          'Regressão nos módulos críticos: ${scoreCriticos.toStringAsFixed(1)}% '
          '< baseline travado ${baseline.scoreCriticosMinimo.toStringAsFixed(1)}%.',
        );
      } else if (scoreCriticos > baseline.scoreCriticosMinimo) {
        novoScoreCriticos = scoreCriticos;
        aumentos.add(
          'Módulos críticos: ${baseline.scoreCriticosMinimo.toStringAsFixed(1)}% '
          '-> ${scoreCriticos.toStringAsFixed(1)}%',
        );
      }
    }
  }

  final novosModulos = Map<String, double>.of(baseline.modulos);
  for (final res in resultados) {
    final travado = baseline.modulos[res.arquivoFonte];
    if (travado != null) {
      if (res.scorePercentual < travado) {
        violacoes.add(
          'Regressão de ratchet em ${res.arquivoFonte}: '
          '${res.scorePercentual.toStringAsFixed(1)}% < baseline travado '
          '${travado.toStringAsFixed(1)}%.',
        );
      } else if (res.scorePercentual > travado) {
        novosModulos[res.arquivoFonte] = res.scorePercentual;
        aumentos.add(
          '${res.arquivoFonte}: ${travado.toStringAsFixed(1)}% -> '
          '${res.scorePercentual.toStringAsFixed(1)}%',
        );
      }
    } else if (res.totalMutantes > 0 && res.scorePercentual >= pisoEfetivo) {
      novosModulos[res.arquivoFonte] = res.scorePercentual;
      aumentos.add(
        'Novo módulo travado ${res.arquivoFonte}: '
        '${res.scorePercentual.toStringAsFixed(1)}%',
      );
    }
  }

  final aprovado = violacoes.isEmpty;
  final novoBaseline = aprovado
      ? BaselineMutacaoDart(
          versao: baseline.versao,
          pisoMinimoGlobal: baseline.pisoMinimoGlobal,
          scoreCriticosMinimo: novoScoreCriticos,
          modulos: Map<String, double>.unmodifiable(novosModulos),
        )
      : baseline;

  return ResultadoAvaliacaoRatchetDart(
    aprovado: aprovado,
    houveAumento: aprovado && aumentos.isNotEmpty,
    scoreGlobal: scoreGlobal,
    scoreCriticos: scoreCriticos,
    violacoes: List<String>.unmodifiable(violacoes),
    aumentos: List<String>.unmodifiable(aumentos),
    novoBaseline: novoBaseline,
  );
}

/// Valida que a evolução entre [anterior] e [atual] é estritamente positiva
/// (sem reduções nem remoção de módulos que ainda existem em `lib/`).
List<String> validarEvolucaoBaselineDart({
  required BaselineMutacaoDart anterior,
  required BaselineMutacaoDart atual,
  required bool Function(String caminhoRelativoFrontend) existeArquivoFonte,
}) {
  final violacoes = <String>[];
  if (atual.pisoMinimoGlobal < anterior.pisoMinimoGlobal) {
    violacoes.add(
      'Redução proibida em piso_minimo_global: '
      '${atual.pisoMinimoGlobal.toStringAsFixed(1)}% < '
      '${anterior.pisoMinimoGlobal.toStringAsFixed(1)}%.',
    );
  }
  if (atual.scoreCriticosMinimo < anterior.scoreCriticosMinimo) {
    violacoes.add(
      'Redução proibida em score_criticos_minimo: '
      '${atual.scoreCriticosMinimo.toStringAsFixed(1)}% < '
      '${anterior.scoreCriticosMinimo.toStringAsFixed(1)}%.',
    );
  }
  final chavesAnteriores = anterior.modulos.keys.toList()..sort();
  for (final modulo in chavesAnteriores) {
    final scoreAnterior = anterior.modulos[modulo]!;
    final scoreAtual = atual.modulos[modulo];
    if (scoreAtual == null) {
      if (existeArquivoFonte(modulo)) {
        violacoes.add(
          'Remoção proibida no baseline do módulo ativo $modulo '
          '(travado em ${scoreAnterior.toStringAsFixed(1)}%).',
        );
      }
    } else if (scoreAtual < scoreAnterior) {
      violacoes.add(
        'Redução proibida no baseline de $modulo: '
        '${scoreAtual.toStringAsFixed(1)}% < '
        '${scoreAnterior.toStringAsFixed(1)}%.',
      );
    }
  }
  return violacoes;
}

/// Os 7 módulos críticos de lógica, segurança e protocolo sempre auditados no `aresta_app`.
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
    arquivoFonte: 'lib/services/clima/decodificador_consenso_climatico.dart',
    arquivoTeste:
        'test/services/clima/decodificador_consenso_climatico_test.dart',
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
        caminho.startsWith('lib/services/smoke_ci/') ||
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
  if (mutantes.isNotEmpty) {
    final baselineFalhou = await executarTeste(alvo.arquivoTeste);
    if (baselineFalhou) {
      throw StateError(
        'Teste base ${alvo.arquivoTeste} falhou sem mutações aplicadas '
        '(impossível auditar ${alvo.arquivoFonte} com segurança).',
      );
    }
  }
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

/// Formata o relatório textual consolidado com Mutation Score e mutantes sobreviventes,
/// ordenando os módulos do menor para o maior score para diagnóstico imediato.
String formatarRelatorioMutacaoDart(
  List<ResultadoMutacaoAlvoDart> resultados,
  double minScore,
) {
  var totalMutantes = 0;
  var totalEliminados = 0;
  final linhas = <String>[];
  final ordenados = List<ResultadoMutacaoAlvoDart>.of(resultados)
    ..sort((a, b) {
      final cmpScore = a.scorePercentual.compareTo(b.scorePercentual);
      if (cmpScore != 0) return cmpScore;
      return a.arquivoFonte.compareTo(b.arquivoFonte);
    });

  for (final res in ordenados) {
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
    <String>['diff', '--name-only', '--diff-filter=ACMR', '$baseSha...HEAD'],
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

void _encerrarArvoreProcesso(Process processo) {
  final pid = processo.pid;
  try {
    if (Platform.isWindows) {
      Process.runSync('taskkill', <String>['/PID', '$pid', '/T', '/F']);
    } else {
      Process.runSync('pkill', <String>['-KILL', '-P', '$pid']);
    }
  } catch (_) {
    // Fallback direto abaixo se taskkill/pkill não estiver disponível no PATH.
  }
  processo.kill(ProcessSignal.sigkill);
}

/// Executa um processo externo drenando `stdout`/`stderr` com timeout rígido.
///
/// Retorna `true` quando o processo termina com código diferente de zero **ou**
/// excede [timeout] (encerrando toda a árvore de processos filhos para eliminar
/// mutantes em loop infinito sem deixar `flutter_tester` órfão).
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
      _encerrarArvoreProcesso(processo);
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

Future<String?> _lerBaselineGitPadrao(
  String refGit,
  String caminhoBaseline,
  String raizFrontend,
) async {
  var normalizado = caminhoBaseline.trim().replaceAll(r'\', '/');
  if (normalizado.startsWith('./')) {
    normalizado = normalizado.substring(2);
  }
  final caminhoRepo = normalizado.startsWith('frontend/')
      ? normalizado
      : 'frontend/$normalizado';
  final resultado = await Process.run(
    'git',
    <String>['show', '$refGit:$caminhoRepo'],
    workingDirectory: raizFrontend,
  );
  if (resultado.exitCode != 0) {
    return null;
  }
  final conteudo = resultado.stdout.toString();
  return conteudo.trim().isEmpty ? null : conteudo;
}

/// Orquestra a CLI de Mutation Testing retornando `0` (aprovado) ou `1` (reprovado).
Future<int> executarCliAuditorMutacaoDart(
  List<String> args, {
  List<AlvoMutacaoDart>? alvos,
  bool Function(String caminhoRelativoFrontend)? existeArquivo,
  Future<List<String>> Function(String baseSha)? listarArquivosModificadosGit,
  Future<String?> Function(String refGit)? lerBaselineGit,
  Future<ResultadoMutacaoAlvoDart> Function(AlvoMutacaoDart alvo)? avaliarAlvo,
  void Function(String mensagem)? imprimir,
  DateTime Function()? agora,
  String? raizFrontend,
}) async {
  var minScore = 80.0;
  var filtroAlvo = '';
  var baseSha = '';
  var caminhoBaseline = '';
  var atualizarBaseline = false;
  var somenteModificados = false;
  var refRatchetGit = '';
  var limiteMutantesPorArquivo = 30;
  int? maxAlvosDiff;
  int? orcamentoSegundos;
  final arquivosModificadosCli = <String>[];

  for (var i = 0; i < args.length; i++) {
    if (args[i] == '--min-score' && i + 1 < args.length) {
      minScore = double.parse(args[++i]);
    } else if (args[i] == '--alvo' && i + 1 < args.length) {
      filtroAlvo = args[++i];
    } else if (args[i] == '--base-sha' && i + 1 < args.length) {
      baseSha = args[++i].trim();
    } else if (args[i] == '--baseline' && i + 1 < args.length) {
      caminhoBaseline = args[++i].trim();
    } else if (args[i] == '--atualizar-baseline') {
      atualizarBaseline = true;
    } else if (args[i] == '--somente-modificados') {
      somenteModificados = true;
    } else if (args[i] == '--validar-ratchet-git' && i + 1 < args.length) {
      refRatchetGit = args[++i].trim();
    } else if (args[i] == '--limite-mutantes' && i + 1 < args.length) {
      limiteMutantesPorArquivo = int.parse(args[++i]);
    } else if (args[i] == '--max-alvos-diff' && i + 1 < args.length) {
      maxAlvosDiff = int.parse(args[++i]);
    } else if (args[i] == '--orcamento-segundos' && i + 1 < args.length) {
      final valor = int.parse(args[++i]);
      if (valor <= 0) {
        throw const FormatException(
          'Valor de --orcamento-segundos deve ser maior que zero.',
        );
      }
      orcamentoSegundos = valor;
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

  if (refRatchetGit.isNotEmpty) {
    final alvoBaseline = caminhoBaseline.isEmpty
        ? 'tool/baseline_mutacao.json'
        : caminhoBaseline;
    final arquivoAtual = File('$raiz/$alvoBaseline');
    if (!arquivoAtual.existsSync()) {
      escrever(
        '[Ratchet Mutação: REPROVADO] Baseline ausente em $alvoBaseline.',
      );
      return 1;
    }
    final baselineAtual = carregarBaselineMutacaoDart(
      arquivoAtual.readAsStringSync(),
    );
    final leitorGit =
        lerBaselineGit ??
        (ref) => _lerBaselineGitPadrao(ref, alvoBaseline, raiz);
    final jsonAnterior = await leitorGit(refRatchetGit);
    if (jsonAnterior == null) {
      escrever(
        '[Ratchet Mutação: APROVADO] Baseline ainda não existia em '
        '$refRatchetGit; inicialização aceita '
        '(${baselineAtual.modulos.length} módulos travados).',
      );
      return 0;
    }
    final baselineAnterior = carregarBaselineMutacaoDart(jsonAnterior);
    final violacoes = validarEvolucaoBaselineDart(
      anterior: baselineAnterior,
      atual: baselineAtual,
      existeArquivoFonte: checarExiste,
    );
    if (violacoes.isNotEmpty) {
      escrever('[Ratchet Mutação: REPROVADO] Redução detectada no baseline:');
      for (final v in violacoes) {
        escrever('  - $v');
      }
      return 1;
    }
    escrever(
      '[Ratchet Mutação: APROVADO] Evolução do baseline em relação a '
      '$refRatchetGit é estritamente não regressiva.',
    );
    return 0;
  }

  final alvosCriticos = alvos ?? kAlvosMutacaoCriticosApp;
  final alvosEfetivos = somenteModificados
      ? <AlvoMutacaoDart>[]
      : List<AlvoMutacaoDart>.of(alvosCriticos);
  final modificados = List<String>.of(arquivosModificadosCli);
  if (baseSha.isNotEmpty) {
    final listarGit =
        listarArquivosModificadosGit ??
        (sha) => _listarArquivosModificadosGitPadrao(sha, raiz);
    modificados.addAll(await listarGit(baseSha));
  }
  if (modificados.isNotEmpty) {
    var alvosDiff = resolverAlvosModificadosDart(
      modificados,
      existeArquivo: checarExiste,
      alvosJaIncluidos: alvosEfetivos,
    );
    if (maxAlvosDiff != null &&
        maxAlvosDiff >= 0 &&
        alvosDiff.length > maxAlvosDiff) {
      alvosDiff = alvosDiff.take(maxAlvosDiff).toList();
    }
    alvosEfetivos.addAll(alvosDiff);
  }

  final arquivoBaseline = caminhoBaseline.isNotEmpty
      ? File('$raiz/$caminhoBaseline')
      : null;
  final baselineCarregado = arquivoBaseline == null
      ? null
      : (arquivoBaseline.existsSync()
            ? carregarBaselineMutacaoDart(arquivoBaseline.readAsStringSync())
            : BaselineMutacaoDart(
                versao: 1,
                pisoMinimoGlobal: minScore,
                scoreCriticosMinimo: 0.0,
                modulos: const <String, double>{},
              ));

  final alvosFiltrados = filtroAlvo.isEmpty
      ? List<AlvoMutacaoDart>.of(alvosEfetivos)
      : alvosEfetivos
            .where((a) => a.arquivoFonte.contains(filtroAlvo))
            .toList();

  if (somenteModificados || orcamentoSegundos != null) {
    final conjuntoCriticos = alvosCriticos.map((a) => a.arquivoFonte).toSet();
    int prioridadeAlvo(AlvoMutacaoDart alvo) {
      final travadoNoBaseline =
          baselineCarregado != null &&
          baselineCarregado.modulos.containsKey(alvo.arquivoFonte);
      if (!travadoNoBaseline) return 0;
      if (conjuntoCriticos.contains(alvo.arquivoFonte)) return 1;
      return 2;
    }

    alvosFiltrados.sort((a, b) {
      final cmpPrio = prioridadeAlvo(a).compareTo(prioridadeAlvo(b));
      if (cmpPrio != 0) return cmpPrio;
      return a.arquivoFonte.compareTo(b.arquivoFonte);
    });
  }

  if (alvosFiltrados.isEmpty) {
    escrever(
      '[Auditoria Mutação App: APROVADO] Nenhum módulo Dart elegível para '
      'avaliar.',
    );
    return 0;
  }

  final avaliador =
      avaliarAlvo ??
      (alvo) => avaliarAlvoEmDisco(
        alvo: alvo,
        raizFrontend: raiz,
        limiteMutantesPorArquivo: limiteMutantesPorArquivo,
        executarTeste: (teste) => _executarFlutterTestPadrao(teste, raiz),
      );

  final relogio = agora ?? DateTime.now;
  final inicioAuditoria = relogio();
  final alvosAdiados = <AlvoMutacaoDart>[];
  final resultados = <ResultadoMutacaoAlvoDart>[];
  for (var i = 0; i < alvosFiltrados.length; i++) {
    if (i > 0 && orcamentoSegundos != null) {
      final decorridoSegundos = relogio().difference(inicioAuditoria).inSeconds;
      if (decorridoSegundos >= orcamentoSegundos) {
        alvosAdiados.addAll(alvosFiltrados.sublist(i));
        break;
      }
    }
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

  if (alvosAdiados.isNotEmpty) {
    escrever(
      '[Auditoria Mutação App] Orçamento de tempo (${orcamentoSegundos}s) '
      'atingido após ${resultados.length}/${alvosFiltrados.length} módulos; '
      '${alvosAdiados.length} módulo(s) adiado(s) para a auditoria diária na '
      'main: ${alvosAdiados.map((a) => a.arquivoFonte).join(', ')}',
    );
  }

  escrever(formatarRelatorioMutacaoDart(resultados, minScore));

  if (arquivoBaseline != null && baselineCarregado != null) {
    final avaliacao = avaliarRatchetMutacaoDart(
      resultados: resultados,
      baseline: baselineCarregado,
      minScore: minScore,
      alvosCriticos: alvosCriticos,
      validarCriticos: !somenteModificados && filtroAlvo.isEmpty,
    );
    final resumoRatchet = avaliacao.scoreCriticos != null
        ? 'global=${avaliacao.scoreGlobal.toStringAsFixed(1)}%, '
              'críticos=${avaliacao.scoreCriticos!.toStringAsFixed(1)}%'
        : 'global=${avaliacao.scoreGlobal.toStringAsFixed(1)}%';
    if (!avaliacao.aprovado) {
      escrever('[Ratchet Mutação: REPROVADO] ($resumoRatchet)');
      for (final v in avaliacao.violacoes) {
        escrever('  - $v');
      }
      return 1;
    }
    if (avaliacao.houveAumento) {
      escrever('[Ratchet Mutação: AUMENTO DETECTADO] ($resumoRatchet)');
      for (final a in avaliacao.aumentos) {
        escrever('  + $a');
      }
      if (atualizarBaseline) {
        arquivoBaseline.parent.createSync(recursive: true);
        arquivoBaseline.writeAsStringSync(
          serializarBaselineMutacaoDart(avaliacao.novoBaseline),
        );
        escrever('[Ratchet Mutação] Baseline atualizado em $caminhoBaseline.');
      }
    } else {
      escrever(
        '[Ratchet Mutação: APROVADO] ($resumoRatchet) Nenhuma regressão detectada.',
      );
    }
    return 0;
  }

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
