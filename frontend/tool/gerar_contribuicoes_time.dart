// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

// ignore_for_file: avoid_print

/// Gera `assets/dados/contribuicoes_time.json` para a página "Sobre o Time".
///
/// Existe para que a linha do tempo de cada pessoa venha **somente** de fontes reais
/// (Princípio XI do `AGENTS.md`): o histórico `git` dos repositórios do Aresta e as
/// contribuições não versionadas registradas pela equipe em `tool/dados/contribuicoes_curadas.json`.
/// Nenhuma data ou contribuição é estimada por este script.
///
/// Uso (a partir de `frontend/`):
/// `dart run tool/gerar_contribuicoes_time.dart`
library;

import 'dart:convert';
import 'dart:io';

/// Repositórios do ecossistema Aresta lidos por padrão (relativos a `frontend/`).
const List<String> kRepositoriosPadrao = <String>[
  '..',
  '../../aresta_api',
  '../../aresta_backend',
  '../../aresta_db',
  '../../arestaclimb.com',
];

const Set<String> _precisoesValidas = {'dia', 'mes', 'mes_aproximado', 'sem_data'};
const Set<String> _areasValidas = {'design', 'marketing', 'growth', 'codigo'};
const List<String> _idiomasObrigatorios = ['pt', 'en', 'es', 'de', 'nl'];
const int _maximoEscoposPorMes = 4;

final RegExp _regexEscopo = RegExp(r'^[a-zA-Z]+\(([^)]+)\)!?:');
final RegExp _regexDia = RegExp(r'^\d{4}-\d{2}-\d{2}$');
final RegExp _regexMes = RegExp(r'^\d{4}-\d{2}$');

/// Commit individual já filtrado de merges, lido de `git log`.
class CommitBruto {
  final String email;
  final String mes;
  final String repositorio;
  final String? escopo;

  const CommitBruto({
    required this.email,
    required this.mes,
    required this.repositorio,
    required this.escopo,
  });
}

/// Converte a saída de `git log --format=%ae|%ad|%s --date=short` em commits brutos.
List<CommitBruto> analisarLogGit(String saida, String repositorio) {
  final commits = <CommitBruto>[];
  for (final linha in const LineSplitter().convert(saida)) {
    if (linha.trim().isEmpty) continue;
    final partes = linha.split('|');
    final assunto = partes.sublist(2).join('|');
    commits.add(
      CommitBruto(
        email: partes[0].trim().toLowerCase(),
        mes: partes[1].trim().substring(0, 7),
        repositorio: repositorio,
        escopo: _regexEscopo.firstMatch(assunto)?.group(1),
      ),
    );
  }
  return commits;
}

/// Mescla o arquivo curado com os commits reais, produzindo o JSON consumido pelo app.
Map<String, dynamic> gerarContribuicoesTime({
  required Map<String, dynamic> curado,
  required List<CommitBruto> commits,
  required DateTime geradoEm,
}) {
  final membrosSaida = <Map<String, dynamic>>[];
  for (final membroBruto in curado['membros'] as List) {
    final membro = Map<String, dynamic>.from(membroBruto as Map);
    final emails = (membro['emails_git'] as List)
        .map((e) => (e as String).toLowerCase())
        .toSet();
    final curadas = (membro['contribuicoes'] as List)
        .map((c) => _validarContribuicaoCurada(Map<String, dynamic>.from(c as Map)))
        .toList();

    membrosSaida.add(<String, dynamic>{
      'id': membro['id'],
      'nome': membro['nome'],
      'foto': membro['foto'],
      'linkedin': membro['linkedin'],
      'github': membro['github'],
      'contribuicoes': [
        ..._agruparCommitsPorMesERepositorio(
          commits.where((c) => emails.contains(c.email)),
        ),
        ...curadas,
      ],
    });
  }
  return <String, dynamic>{
    'gerado_em': geradoEm.toUtc().toIso8601String(),
    'membros': membrosSaida,
  };
}

List<Map<String, dynamic>> _agruparCommitsPorMesERepositorio(
  Iterable<CommitBruto> commits,
) {
  final grupos = <String, List<CommitBruto>>{};
  for (final c in commits) {
    grupos.putIfAbsent('${c.mes}|${c.repositorio}', () => []).add(c);
  }
  final chaves = grupos.keys.toList()..sort();
  return [
    for (final chave in chaves)
      () {
        final lista = grupos[chave]!;
        final frequencia = <String, int>{};
        for (final c in lista) {
          final escopo = c.escopo;
          if (escopo != null) frequencia[escopo] = (frequencia[escopo] ?? 0) + 1;
        }
        final escopos = frequencia.keys.toList()
          ..sort((a, b) {
            final porFrequencia = frequencia[b]!.compareTo(frequencia[a]!);
            return porFrequencia != 0 ? porFrequencia : a.compareTo(b);
          });
        return <String, dynamic>{
          'fonte': 'git',
          'data': lista.first.mes,
          'precisao': 'mes',
          'repositorio': lista.first.repositorio,
          'total_commits': lista.length,
          'escopos': escopos.take(_maximoEscoposPorMes).toList(),
        };
      }(),
  ];
}

Map<String, dynamic> _validarContribuicaoCurada(Map<String, dynamic> c) {
  final precisao = c['precisao'];
  final data = c['data'];
  final area = c['area'];
  if (!_precisoesValidas.contains(precisao)) {
    throw FormatException('Precisão inválida na contribuição curada: $precisao');
  }
  if (!_areasValidas.contains(area)) {
    throw FormatException('Área inválida na contribuição curada: $area');
  }
  final dataValida = switch (precisao) {
    'dia' => data is String && _regexDia.hasMatch(data),
    'sem_data' => data == null,
    _ => data is String && _regexMes.hasMatch(data),
  };
  if (!dataValida) {
    throw FormatException('Data "$data" incompatível com a precisão "$precisao".');
  }
  final textos = c['textos'];
  if (textos is! Map ||
      _idiomasObrigatorios.any((i) => (textos[i] as String? ?? '').isEmpty)) {
    throw FormatException(
      'Contribuição curada sem tradução para todos os idiomas $_idiomasObrigatorios.',
    );
  }
  return <String, dynamic>{
    'fonte': 'registro_equipe',
    'data': data,
    'precisao': precisao,
    'area': area,
    'textos': Map<String, String>.from(textos),
  };
}

/// Lê os repositórios, mescla com o arquivo curado e grava o asset final.
Future<void> executarGeracaoContribuicoesTime({
  required List<String> caminhosRepositorios,
  required File arquivoCurado,
  required File arquivoSaida,
  required DateTime geradoEm,
}) async {
  final commits = <CommitBruto>[];
  for (final caminho in caminhosRepositorios) {
    final diretorio = Directory(caminho);
    if (!diretorio.existsSync()) {
      throw FileSystemException('Repositório não encontrado', caminho);
    }
    final resultado = await Process.run(
      'git',
      ['log', '--no-merges', '--format=%ae|%ad|%s', '--date=short', 'HEAD'],
      workingDirectory: diretorio.path,
      stdoutEncoding: utf8,
    );
    if (resultado.exitCode != 0) {
      throw ProcessException('git', ['log'], '${resultado.stderr}', resultado.exitCode);
    }
    commits.addAll(
      analisarLogGit(resultado.stdout as String, _nomeRepositorio(diretorio)),
    );
  }

  final curado =
      jsonDecode(arquivoCurado.readAsStringSync()) as Map<String, dynamic>;
  final saida = gerarContribuicoesTime(
    curado: curado,
    commits: commits,
    geradoEm: geradoEm,
  );
  arquivoSaida.parent.createSync(recursive: true);
  arquivoSaida.writeAsStringSync(
    '${const JsonEncoder.withIndent('  ').convert(saida)}\n',
  );
}

/// Resolve `..` para obter o nome real da pasta do repositório (ex.: `..` -> `aresta_app`).
String _nomeRepositorio(Directory diretorio) {
  final pilha = <String>[];
  for (final s in diretorio.absolute.path.replaceAll('\\', '/').split('/')) {
    if (s == '..') {
      pilha.removeLast();
    } else if (s.isNotEmpty && s != '.') {
      pilha.add(s);
    }
  }
  return pilha.last;
}

Future<void> main(List<String> args) async {
  await executarGeracaoContribuicoesTime(
    caminhosRepositorios: kRepositoriosPadrao,
    arquivoCurado: File('tool/dados/contribuicoes_curadas.json'),
    arquivoSaida: File('assets/dados/contribuicoes_time.json'),
    geradoEm: DateTime.now().toUtc(),
  );
  print('✓ assets/dados/contribuicoes_time.json atualizado.');
}
