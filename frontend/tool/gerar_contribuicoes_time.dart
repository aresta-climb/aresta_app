// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

// ignore_for_file: avoid_print

/// Gera `assets/dados/contribuicoes_time.json` para a página "Sobre o Time".
///
/// Valida os perfis curados da equipe em `tool/dados/contribuicoes_curadas.json`
/// (período de participação e resumo geral multilíngue, sem contadores de commits)
/// e extrai os créditos reais dos mantenedores de `aresta_db/database/*/croqui.yaml`.
///
/// Uso (a partir de `frontend/`):
/// `dart run tool/gerar_contribuicoes_time.dart`
library;

import 'dart:convert';
import 'dart:io';
import 'package:yaml/yaml.dart';

const Set<String> _precisoesValidas = {'mes', 'mes_aproximado'};
const Set<String> _areasValidas = {'design', 'marketing', 'growth', 'codigo'};
const List<String> _idiomasObrigatorios = [
  'pt',
  'en',
  'es',
  'fr',
  'de',
  'it',
  'nl',
  'ja',
  'ar',
];
const Set<String> _placeholdersCreditosIgnorados = {
  'autores do croqui original',
};

final RegExp _regexMes = RegExp(r'^\d{4}-\d{2}$');

/// Extrai os créditos reais de mantenedores e autores de `database/*/croqui.yaml`.
List<Map<String, dynamic>> extrairCreditosCroquisArestaDb(
  Directory diretorioDatabase,
) {
  if (!diretorioDatabase.existsSync()) return const [];
  final saida = <Map<String, dynamic>>[];

  final pastas = diretorioDatabase
      .listSync()
      .whereType<Directory>()
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));

  for (final pasta in pastas) {
    final arquivoYaml = File('${pasta.path}/croqui.yaml');
    if (!arquivoYaml.existsSync()) continue;
    final doc = loadYaml(arquivoYaml.readAsStringSync());
    if (doc is! YamlMap) continue;

    final nome = (doc['nome'] as Object?)?.toString().trim() ?? '';
    final creditosBrutos = doc['creditos'];
    if (nome.isEmpty || creditosBrutos is! YamlList) continue;

    final vistosMinusculo = <String>{};
    final mantenedores = <String>[];
    for (final item in creditosBrutos) {
      final texto = item?.toString().trim() ?? '';
      final chave = texto.toLowerCase();
      if (texto.isEmpty ||
          _placeholdersCreditosIgnorados.contains(chave) ||
          !vistosMinusculo.add(chave)) {
        continue;
      }
      mantenedores.add(texto);
    }
    if (mantenedores.isEmpty) continue;

    saida.add(<String, dynamic>{
      'id': _nomePasta(pasta),
      'nome_croqui': nome,
      'mantenedores': mantenedores,
    });
  }

  saida.sort(
    (a, b) => (a['nome_croqui'] as String).compareTo(b['nome_croqui'] as String),
  );
  return saida;
}

/// Valida o arquivo curado e monta o JSON final com membros e créditos de croquis.
Map<String, dynamic> gerarContribuicoesTime({
  required Map<String, dynamic> curado,
  required DateTime geradoEm,
  List<Map<String, dynamic>> creditosCroquis = const [],
}) {
  final membrosSaida = [
    for (final membroBruto in curado['membros'] as List)
      _validarMembroCurado(Map<String, dynamic>.from(membroBruto as Map)),
  ];
  return <String, dynamic>{
    'gerado_em': geradoEm.toUtc().toIso8601String(),
    'membros': membrosSaida,
    'creditos_croquis': creditosCroquis,
  };
}

Map<String, dynamic> _validarMembroCurado(Map<String, dynamic> m) {
  final areas = m['areas'];
  if (areas is! List ||
      areas.isEmpty ||
      areas.any((a) => !_areasValidas.contains(a))) {
    throw FormatException('Áreas inválidas para ${m['id']}: $areas');
  }

  final dataIni = m['data_inicio'];
  final precIni = m['precisao_inicio'];
  if (dataIni is! String ||
      !_regexMes.hasMatch(dataIni) ||
      !_precisoesValidas.contains(precIni)) {
    throw FormatException(
      'Início inválido para ${m['id']}: $dataIni ($precIni)',
    );
  }

  final dataFim = m['data_fim'];
  final precFim = m['precisao_fim'];
  if (dataFim != null || precFim != null) {
    if (dataFim is! String ||
        !_regexMes.hasMatch(dataFim) ||
        !_precisoesValidas.contains(precFim)) {
      throw FormatException(
        'Fim inválido para ${m['id']}: $dataFim ($precFim)',
      );
    }
    if (DateTime.parse('$dataFim-01').isBefore(DateTime.parse('$dataIni-01'))) {
      throw FormatException(
        'data_fim ($dataFim) anterior à data_inicio ($dataIni).',
      );
    }
  }

  final resumo = m['resumo'];
  if (resumo is! Map ||
      _idiomasObrigatorios.any((i) => (resumo[i] as String? ?? '').isEmpty)) {
    throw FormatException(
      'Membro ${m['id']} sem resumo traduzido para $_idiomasObrigatorios.',
    );
  }

  return <String, dynamic>{
    'id': m['id'],
    'nome': m['nome'],
    'foto': m['foto'],
    'linkedin': m['linkedin'],
    'github': m['github'],
    'areas': List<String>.from(areas),
    'data_inicio': dataIni,
    'precisao_inicio': precIni,
    'data_fim': dataFim,
    'precisao_fim': precFim,
    'resumo': Map<String, String>.from(resumo),
  };
}

/// Valida os perfis curados, extrai os mantenedores do `aresta_db` e grava o asset final.
Future<void> executarGeracaoContribuicoesTime({
  required Directory diretorioArestaDb,
  required File arquivoCurado,
  required File arquivoSaida,
  required DateTime geradoEm,
}) async {
  if (!diretorioArestaDb.existsSync()) {
    throw FileSystemException(
      'Repositório aresta_db não encontrado',
      diretorioArestaDb.path,
    );
  }
  final dirDatabase = Directory('${diretorioArestaDb.path}/database');
  final creditosCroquis = extrairCreditosCroquisArestaDb(dirDatabase);
  final curado =
      jsonDecode(arquivoCurado.readAsStringSync()) as Map<String, dynamic>;
  final saida = gerarContribuicoesTime(
    curado: curado,
    geradoEm: geradoEm,
    creditosCroquis: creditosCroquis,
  );
  arquivoSaida.parent.createSync(recursive: true);
  arquivoSaida.writeAsStringSync(
    '${const JsonEncoder.withIndent('  ').convert(saida)}\n',
  );
}

String _nomePasta(Directory diretorio) =>
    diretorio.absolute.path
        .replaceAll('\\', '/')
        .split('/')
        .where((s) => s.isNotEmpty && s != '.')
        .last;

Future<void> main(List<String> args) async {
  await executarGeracaoContribuicoesTime(
    diretorioArestaDb: Directory('../../aresta_db'),
    arquivoCurado: File('tool/dados/contribuicoes_curadas.json'),
    arquivoSaida: File('assets/dados/contribuicoes_time.json'),
    geradoEm: DateTime.now().toUtc(),
  );
  print('✓ assets/dados/contribuicoes_time.json atualizado.');
}
