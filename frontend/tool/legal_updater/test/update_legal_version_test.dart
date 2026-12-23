// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:test/test.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';

import '../bin/update_legal_version.dart';

void main() {
  late Directory tempDir;
  late Directory docsDir;
  late File dartFile;
  late File termos;
  late File politica;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('legal_test_');
    docsDir = Directory('${tempDir.path}/public/docs');
    await docsDir.create(recursive: true);

    dartFile = File('${tempDir.path}/legal_version.g.dart');

    termos = File('${docsDir.path}/termos-de-uso.md');
    politica = File('${docsDir.path}/politica-de-privacidade.md');

    await termos.writeAsString('Conteudo termos');
    await politica.writeAsString('Conteudo politica');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test(
      'Deve retornar false e nao alterar arquivo quando não há mudanças nos textos',
      () async {
    final termosHash =
        sha256.convert(utf8.encode('Conteudo termos')).toString();
    final politicaHash =
        sha256.convert(utf8.encode('Conteudo politica')).toString();

    final initialDart = '''
const int kLegalVersion = 1;
const String kLegalLastUpdatedDate = '2026-06-04';

const Map<String, String> kLegalHashes = {
  'termos-de-uso.md': '$termosHash',
  'politica-de-privacidade.md': '$politicaHash',
};
''';
    await dartFile.writeAsString(initialDart);

    final updater = LegalVersionUpdater(tempDir.path, dartFile.path);
    final wasUpdated = await updater.checkAndUpdate();

    expect(wasUpdated, isFalse);
  });

  test('Deve retornar true e alterar versão para 2 se um dos textos mudar',
      () async {
    final termosHash =
        sha256.convert(utf8.encode('Conteudo termos antigo')).toString();
    final politicaHash =
        sha256.convert(utf8.encode('Conteudo politica')).toString();

    final initialDart = '''
const int kLegalVersion = 1;
const String kLegalLastUpdatedDate = '2026-06-04';

const Map<String, String> kLegalHashes = {
  'termos-de-uso.md': '$termosHash',
  'politica-de-privacidade.md': '$politicaHash',
};
''';
    await dartFile.writeAsString(initialDart);

    final updater = LegalVersionUpdater(tempDir.path, dartFile.path);
    final wasUpdated = await updater.checkAndUpdate();

    expect(wasUpdated, isTrue);

    final currentDart = await dartFile.readAsString();

    expect(currentDart.contains('const int kLegalVersion = 2;'), isTrue);

    final newTermosHash =
        sha256.convert(utf8.encode('Conteudo termos')).toString();
    expect(
        currentDart.contains("'termos-de-uso.md': '$newTermosHash'"),
        isTrue);
  });

  test(
      'Deve criar arquivo dart com versão 1 se ele não existir, e gravar os hashes atuais',
      () async {
    final updater = LegalVersionUpdater(tempDir.path, dartFile.path);
    final wasUpdated = await updater.checkAndUpdate();

    expect(wasUpdated, isTrue);
    expect(await dartFile.exists(), isTrue);

    final currentDart = await dartFile.readAsString();

    expect(currentDart.contains('const int kLegalVersion = 1;'), isTrue);
    final newTermosHash =
        sha256.convert(utf8.encode('Conteudo termos')).toString();
    expect(
        currentDart.contains("'termos-de-uso.md': '$newTermosHash'"),
        isTrue);
  });

  test('Deve recriar o arquivo dart se ele estiver corrompido', () async {
    await dartFile.writeAsString('const int kLegalVersion = lalala;');

    final updater = LegalVersionUpdater(tempDir.path, dartFile.path);
    final wasUpdated = await updater.checkAndUpdate();

    expect(wasUpdated, isTrue);

    final currentDart = await dartFile.readAsString();
    expect(currentDart.contains('const int kLegalVersion = 1;'), isTrue);
  });

  test(
      'Deve atualizar kLegalHashes sem incrementar kLegalVersion quando apenas traducao mudar',
      () async {
    final enDir = Directory('${docsDir.path}/en');
    await enDir.create(recursive: true);
    final termosEn = File('${enDir.path}/termos-de-uso.md');
    final politicaEn = File('${enDir.path}/politica-de-privacidade.md');
    await termosEn.writeAsString('EN terms v1');
    await politicaEn.writeAsString('EN privacy v1');

    final updater = LegalVersionUpdater(tempDir.path, dartFile.path);
    expect(await updater.checkAndUpdate(), isTrue);

    final initialContent = await dartFile.readAsString();
    expect(initialContent, contains('const int kLegalVersion = 1;'));
    expect(initialContent, contains("'en/termos-de-uso.md':"));
    expect(initialContent, contains("'en/politica-de-privacidade.md':"));

    // Altera apenas traducao em ingles — pt-BR intacto
    await termosEn.writeAsString('EN terms v2 typo fix');
    expect(await updater.checkAndUpdate(), isTrue);

    final updatedContent = await dartFile.readAsString();
    expect(updatedContent, contains('const int kLegalVersion = 1;'));
    expect(updatedContent, isNot(equals(initialContent)));

    // Segunda execucao sem mudancas retorna false
    expect(await updater.checkAndUpdate(), isFalse);
  });
}
