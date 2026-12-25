// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';

/// Utilitário responsável por monitorar alterações nos documentos legais canônicos
/// (`pt-BR` na raiz de `public/docs/`) e em suas traduções localizadas, atualizando
/// a versão compilada em `legal_version.g.dart`.
///
/// Somente mudanças nos documentos canônicos em português brasileiro (`pt-BR`)
/// incrementam `kLegalVersion`; alterações exclusivamente em traduções ou
/// correções de `kLegalLastUpdatedDate` atualizam o arquivo gerado sem exigir
/// novo aceite. A data `kLegalLastUpdatedDate` é sempre extraída e validada
/// diretamente da cláusula de vigência dos documentos canônicos em `pt-BR`.
class LegalVersionUpdater {
  static const String _canonicalTermsFile = 'termos-de-uso.md';
  static const String _canonicalPrivacyFile = 'politica-de-privacidade.md';
  static const List<String> _monitoredFiles = [
    _canonicalTermsFile,
    _canonicalPrivacyFile,
  ];

  static const Map<String, int> _mesesPtBr = {
    'janeiro': 1,
    'fevereiro': 2,
    'marco': 3,
    'março': 3,
    'abril': 4,
    'maio': 5,
    'junho': 6,
    'julho': 7,
    'agosto': 8,
    'setembro': 9,
    'outubro': 10,
    'novembro': 11,
    'dezembro': 12,
  };

  static final RegExp _regexVigenciaPtBr = RegExp(
    r'entra(?:m)?\s+em\s+vigor\s+(?:a\s+partir\s+de|em)\s+(\d{1,2})\s+de\s+([a-zA-ZçÇ]+)\s+de\s+(\d{4})',
    caseSensitive: false,
  );

  final String repoPath;
  final String outputPath;

  LegalVersionUpdater(this.repoPath, this.outputPath);

  /// Calcula o SHA-256 do conteúdo textual normalizado para LF (`\n`), garantindo
  /// hashes idênticos entre Windows (CRLF) e Linux/macOS (LF).
  static String _calcularHashNormalizado(String conteudo) {
    final normalizado = conteudo.replaceAll('\r\n', '\n');
    return sha256.convert(utf8.encode(normalizado)).toString();
  }

  /// Extrai a data de vigência em formato ISO (`YYYY-MM-DD`) de um documento
  /// legal canônico em português brasileiro (`pt-BR`).
  ///
  /// Lança [FormatException] quando a cláusula de vigência estiver ausente ou
  /// declarar uma data inexistente no calendário.
  static String extrairDataVigenciaIso(String conteudo, String nomeArquivo) {
    final correspondencia = _regexVigenciaPtBr.firstMatch(conteudo);
    if (correspondencia == null) {
      throw FormatException(
        'Data de vigência não encontrada em $nomeArquivo.',
      );
    }

    final dia = int.parse(correspondencia.group(1)!);
    final mesTexto = correspondencia.group(2)!.toLowerCase();
    final ano = int.parse(correspondencia.group(3)!);
    final mes = _mesesPtBr[mesTexto];
    if (mes == null) {
      throw FormatException(
        'Mês inválido ("$mesTexto") na data de vigência de $nomeArquivo.',
      );
    }

    final data = DateTime.utc(ano, mes, dia);
    if (data.year != ano || data.month != mes || data.day != dia) {
      throw FormatException(
        'Data de vigência inexistente no calendário ($dia/$mes/$ano) em $nomeArquivo.',
      );
    }

    final anoStr = ano.toString().padLeft(4, '0');
    final mesStr = mes.toString().padLeft(2, '0');
    final diaStr = dia.toString().padLeft(2, '0');
    return '$anoStr-$mesStr-$diaStr';
  }

  /// Coleta os hashes normalizados dos documentos monitorados e valida que os
  /// documentos canônicos em `pt-BR` compartilham a mesma data de vigência.
  Future<({Map<String, String> hashes, String dataVigencia})?>
      _coletarEstadoAtual() async {
    final Directory docsDir = Directory('$repoPath/public/docs');
    final File termosFile = File('${docsDir.path}/$_canonicalTermsFile');
    final File politicaFile = File('${docsDir.path}/$_canonicalPrivacyFile');

    if (!await termosFile.exists() || !await politicaFile.exists()) {
      stderr.writeln(
        'Erro: Arquivos Markdown não encontrados em $repoPath/public/docs/.',
      );
      return null;
    }

    final conteudoTermos = await termosFile.readAsString();
    final conteudoPolitica = await politicaFile.readAsString();

    final dataTermos =
        extrairDataVigenciaIso(conteudoTermos, _canonicalTermsFile);
    final dataPolitica =
        extrairDataVigenciaIso(conteudoPolitica, _canonicalPrivacyFile);
    if (dataTermos != dataPolitica) {
      throw StateError(
        'Datas de vigência divergentes entre $_canonicalTermsFile ($dataTermos) '
        'e $_canonicalPrivacyFile ($dataPolitica).',
      );
    }

    final hashes = <String, String>{
      _canonicalTermsFile: _calcularHashNormalizado(conteudoTermos),
      _canonicalPrivacyFile: _calcularHashNormalizado(conteudoPolitica),
    };

    final subdirs = docsDir
        .listSync()
        .whereType<Directory>()
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));

    for (final subdir in subdirs) {
      final locale = subdir.uri.pathSegments.where((s) => s.isNotEmpty).last;
      for (final fileName in _monitoredFiles) {
        final localizedFile = File('${subdir.path}/$fileName');
        if (await localizedFile.exists()) {
          hashes['$locale/$fileName'] =
              _calcularHashNormalizado(await localizedFile.readAsString());
        }
      }
    }

    return (hashes: hashes, dataVigencia: dataTermos);
  }

  /// Verifica alterações nos hashes ou na data de vigência canônica e atualiza
  /// `legal_version.g.dart` quando necessário.
  Future<bool> checkAndUpdate() async {
    final estadoAtual = await _coletarEstadoAtual();
    if (estadoAtual == null) return false;

    final currentHashes = estadoAtual.hashes;
    final dataVigencia = estadoAtual.dataVigencia;

    final File dartFile = File(outputPath);
    int oldVersion = 0;
    String oldDate = '';
    final oldHashes = <String, String>{};

    if (await dartFile.exists()) {
      try {
        final content = await dartFile.readAsString();

        final versionMatch =
            RegExp(r'const int kLegalVersion = (\d+);').firstMatch(content);
        if (versionMatch != null) {
          oldVersion = int.parse(versionMatch.group(1)!);
        }

        final dateMatch =
            RegExp(r"const String kLegalLastUpdatedDate = '([^']+)';")
                .firstMatch(content);
        if (dateMatch != null) {
          oldDate = dateMatch.group(1)!;
        }

        for (final match
            in RegExp(r"'([^']+\.md)': '([0-9a-f]+)'").allMatches(content)) {
          oldHashes[match.group(1)!] = match.group(2)!;
        }
      } catch (e) {
        stderr.writeln('Erro ao ler dart anterior: $e');
      }
    }

    final canonicalChanged =
        currentHashes[_canonicalTermsFile] != oldHashes[_canonicalTermsFile] ||
            currentHashes[_canonicalPrivacyFile] !=
                oldHashes[_canonicalPrivacyFile];

    final anyHashChanged = currentHashes.length != oldHashes.length ||
        currentHashes.entries.any((e) => oldHashes[e.key] != e.value);

    final dateChanged = oldDate != dataVigencia;

    if (!anyHashChanged && !dateChanged && oldVersion > 0) {
      return false;
    }

    final int newVersion;
    if (oldVersion == 0) {
      newVersion = 1;
    } else if (canonicalChanged) {
      newVersion = oldVersion + 1;
    } else {
      newVersion = oldVersion;
    }

    final entriesFormatted = currentHashes.entries
        .map((e) => "  '${e.key}': '${e.value}',")
        .join('\n');

    final dartContent = '''// GERADO AUTOMATICAMENTE. NÃO EDITE.
// Atualizado pelo script update_legal_version.dart

const int kLegalVersion = $newVersion;
const String kLegalLastUpdatedDate = '$dataVigencia';

const Map<String, String> kLegalHashes = {
$entriesFormatted
};
''';

    if (!dartFile.parent.existsSync()) {
      dartFile.parent.createSync(recursive: true);
    }

    await dartFile.writeAsString(dartContent);
    return true;
  }
}

Future<void> main(List<String> args) async {
  final String repoPath = args.isNotEmpty
      ? args[0]
      : Platform.script.resolve('../../../legal/repo').toFilePath();

  final String outputPath = args.length > 1
      ? args[1]
      : Platform.script
          .resolve('../../../lib/constants/legal_version.g.dart')
          .toFilePath();

  final updater = LegalVersionUpdater(repoPath, outputPath);
  stdout.writeln('Verificando alterações nos documentos legais...');

  final wasUpdated = await updater.checkAndUpdate();
  if (wasUpdated) {
    stdout.writeln('Alterações detectadas. legal_version.g.dart atualizado.');
  } else {
    stdout.writeln(
      'Nenhuma alteração detectada. legal_version.g.dart permanece inalterado.',
    );
  }
}
