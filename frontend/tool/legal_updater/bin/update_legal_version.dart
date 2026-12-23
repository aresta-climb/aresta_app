// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:crypto/crypto.dart';

/// Utilitário responsável por monitorar alterações nos documentos legais canônicos
/// (`pt-BR` na raiz de `public/docs/`) e em suas traduções localizadas, atualizando
/// a versão compilada em `legal_version.g.dart`.
///
/// Somente mudanças nos documentos canônicos em português brasileiro (`pt-BR`)
/// incrementam `kLegalVersion` e renovam `kLegalLastUpdatedDate`; alterações
/// exclusivamente em traduções atualizam `kLegalHashes` sem exigir novo aceite.
class LegalVersionUpdater {
  static const String _canonicalTermsFile = 'termos-de-uso.md';
  static const String _canonicalPrivacyFile = 'politica-de-privacidade.md';
  static const List<String> _monitoredFiles = [
    _canonicalTermsFile,
    _canonicalPrivacyFile,
  ];

  final String repoPath;
  final String outputPath;

  LegalVersionUpdater(this.repoPath, this.outputPath);

  Future<Map<String, String>?> _collectCurrentHashes() async {
    final Directory docsDir = Directory('$repoPath/public/docs');
    final File termosFile = File('${docsDir.path}/$_canonicalTermsFile');
    final File politicaFile = File('${docsDir.path}/$_canonicalPrivacyFile');

    if (!await termosFile.exists() || !await politicaFile.exists()) {
      print('Erro: Arquivos Markdown não encontrados em $repoPath/public/docs/.');
      return null;
    }

    final hashes = <String, String>{
      _canonicalTermsFile:
          sha256.convert(await termosFile.readAsBytes()).toString(),
      _canonicalPrivacyFile:
          sha256.convert(await politicaFile.readAsBytes()).toString(),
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
              sha256.convert(await localizedFile.readAsBytes()).toString();
        }
      }
    }

    return hashes;
  }

  Future<bool> checkAndUpdate() async {
    final currentHashes = await _collectCurrentHashes();
    if (currentHashes == null) return false;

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
        print('Erro ao ler dart anterior: $e');
      }
    }

    final canonicalChanged =
        currentHashes[_canonicalTermsFile] != oldHashes[_canonicalTermsFile] ||
            currentHashes[_canonicalPrivacyFile] !=
                oldHashes[_canonicalPrivacyFile];

    final anyHashChanged = currentHashes.length != oldHashes.length ||
        currentHashes.entries.any((e) => oldHashes[e.key] != e.value);

    if (!anyHashChanged && oldVersion > 0) {
      return false;
    }

    final int newVersion;
    final String dateStr;
    if (oldVersion == 0) {
      newVersion = 1;
      dateStr = DateTime.now().toIso8601String().split('T')[0];
    } else if (canonicalChanged) {
      newVersion = oldVersion + 1;
      dateStr = DateTime.now().toIso8601String().split('T')[0];
    } else {
      newVersion = oldVersion;
      dateStr = oldDate.isNotEmpty
          ? oldDate
          : DateTime.now().toIso8601String().split('T')[0];
    }

    final entriesFormatted = currentHashes.entries
        .map((e) => "  '${e.key}': '${e.value}',")
        .join('\n');

    final dartContent = '''// GERADO AUTOMATICAMENTE. NÃO EDITE.
// Atualizado pelo script update_legal_version.dart

const int kLegalVersion = $newVersion;
const String kLegalLastUpdatedDate = '$dateStr';

const Map<String, String> kLegalHashes = {
$entriesFormatted
};
''';

    // Garante que o diretório de destino existe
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
  print('Checking for changes in legal documents...');

  final wasUpdated = await updater.checkAndUpdate();
  if (wasUpdated) {
    print('Changes detected. legal_version.g.dart bumped.');
  } else {
    print('No changes detected. legal_version.g.dart remains the same.');
  }
}
