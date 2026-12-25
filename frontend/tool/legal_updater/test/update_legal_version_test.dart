// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:test/test.dart';

import '../bin/update_legal_version.dart';

String _sha256Lf(String texto) =>
    sha256.convert(utf8.encode(texto.replaceAll('\r\n', '\n'))).toString();

void main() {
  const termosBase =
      '### TERMOS DE USO\n\n**6. Vigência:** Estes termos entram em vigor a partir de 24 de Dezembro de 2026.\n';
  const politicaBase =
      '# Política de Privacidade\n\n## Vigência\n\nEsta política entra em vigor a partir de 24 de Dezembro de 2026.\n';

  late Directory tempDir;
  late Directory docsDir;
  late File dartFile;
  late File termos;
  late File politica;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('legal_test_');
    docsDir = Directory('${tempDir.path}/public/docs');
    await docsDir.create(recursive: true);

    dartFile = File('${tempDir.path}/saida/legal_version.g.dart');

    termos = File('${docsDir.path}/termos-de-uso.md');
    politica = File('${docsDir.path}/politica-de-privacidade.md');

    await termos.writeAsString(termosBase);
    await politica.writeAsString(politicaBase);
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test(
    'Deve retornar false e não alterar arquivo quando hashes e data canônica são idênticos',
    () async {
      await dartFile.parent.create(recursive: true);
      final initialDart = '''
const int kLegalVersion = 1;
const String kLegalLastUpdatedDate = '2026-12-24';

const Map<String, String> kLegalHashes = {
  'termos-de-uso.md': '${_sha256Lf(termosBase)}',
  'politica-de-privacidade.md': '${_sha256Lf(politicaBase)}',
};
''';
      await dartFile.writeAsString(initialDart);

      final updater = LegalVersionUpdater(tempDir.path, dartFile.path);
      final wasUpdated = await updater.checkAndUpdate();

      expect(wasUpdated, isFalse);
      expect(await dartFile.readAsString(), equals(initialDart));
    },
  );

  test(
    'Deve incrementar versão para 2 e gravar a data extraída do Markdown quando um documento canônico muda',
    () async {
      await dartFile.parent.create(recursive: true);
      final termosAntigo =
          '### TERMOS DE USO\n\n**6. Vigência:** Estes termos entram em vigor a partir de 04 de Junho de 2026.\n';
      final initialDart = '''
const int kLegalVersion = 1;
const String kLegalLastUpdatedDate = '2026-06-04';

const Map<String, String> kLegalHashes = {
  'termos-de-uso.md': '${_sha256Lf(termosAntigo)}',
  'politica-de-privacidade.md': '${_sha256Lf(politicaBase)}',
};
''';
      await dartFile.writeAsString(initialDart);

      final updater = LegalVersionUpdater(tempDir.path, dartFile.path);
      final wasUpdated = await updater.checkAndUpdate();

      expect(wasUpdated, isTrue);

      final currentDart = await dartFile.readAsString();
      expect(currentDart, contains('const int kLegalVersion = 2;'));
      expect(
        currentDart,
        contains("const String kLegalLastUpdatedDate = '2026-12-24';"),
      );
      expect(
        currentDart,
        contains("'termos-de-uso.md': '${_sha256Lf(termosBase)}'"),
      );
    },
  );

  test(
    'Deve criar arquivo dart inicial com versão 1 e data extraída do Markdown quando não existir',
    () async {
      final updater = LegalVersionUpdater(tempDir.path, dartFile.path);
      final wasUpdated = await updater.checkAndUpdate();

      expect(wasUpdated, isTrue);
      expect(await dartFile.exists(), isTrue);

      final currentDart = await dartFile.readAsString();
      expect(currentDart, contains('const int kLegalVersion = 1;'));
      expect(
        currentDart,
        contains("const String kLegalLastUpdatedDate = '2026-12-24';"),
      );
      expect(
        currentDart,
        contains("'termos-de-uso.md': '${_sha256Lf(termosBase)}'"),
      );
    },
  );

  test('Deve recriar o arquivo dart se ele estiver corrompido ou ilegível', () async {
    await dartFile.parent.create(recursive: true);
    await dartFile.writeAsBytes([0xFF, 0xFE, 0xFD]);

    final updater = LegalVersionUpdater(tempDir.path, dartFile.path);
    final wasUpdated = await updater.checkAndUpdate();

    expect(wasUpdated, isTrue);

    final currentDart = await dartFile.readAsString();
    expect(currentDart, contains('const int kLegalVersion = 1;'));
    expect(
      currentDart,
      contains("const String kLegalLastUpdatedDate = '2026-12-24';"),
    );
  });

  test('Deve retornar false quando arquivos canônicos estiverem ausentes', () async {
    await termos.delete();

    final updater = LegalVersionUpdater(tempDir.path, dartFile.path);
    expect(await updater.checkAndUpdate(), isFalse);
    expect(await dartFile.exists(), isFalse);
  });

  test(
    'Deve atualizar kLegalHashes sem incrementar kLegalVersion quando apenas tradução mudar',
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
      expect(
        initialContent,
        contains("const String kLegalLastUpdatedDate = '2026-12-24';"),
      );
      expect(initialContent, contains("'en/termos-de-uso.md':"));
      expect(initialContent, contains("'en/politica-de-privacidade.md':"));

      await termosEn.writeAsString('EN terms v2 typo fix');
      expect(await updater.checkAndUpdate(), isTrue);

      final updatedContent = await dartFile.readAsString();
      expect(updatedContent, contains('const int kLegalVersion = 1;'));
      expect(
        updatedContent,
        contains("const String kLegalLastUpdatedDate = '2026-12-24';"),
      );
      expect(updatedContent, isNot(equals(initialContent)));

      expect(await updater.checkAndUpdate(), isFalse);
    },
  );

  test(
    'Deve gerar o mesmo SHA-256 para quebras de linha CRLF e LF sem incrementar versão',
    () async {
      await termos.writeAsString(termosBase.replaceAll('\n', '\r\n'));
      await politica.writeAsString(politicaBase.replaceAll('\n', '\r\n'));

      await dartFile.parent.create(recursive: true);
      await dartFile.writeAsString('''
const int kLegalVersion = 18;
const String kLegalLastUpdatedDate = '2026-12-24';

const Map<String, String> kLegalHashes = {
  'termos-de-uso.md': '${_sha256Lf(termosBase)}',
  'politica-de-privacidade.md': '${_sha256Lf(politicaBase)}',
};
''');

      final updater = LegalVersionUpdater(tempDir.path, dartFile.path);
      expect(await updater.checkAndUpdate(), isFalse);
    },
  );

  test(
    'Deve corrigir kLegalLastUpdatedDate divergente sem incrementar kLegalVersion quando pt-BR não muda',
    () async {
      await dartFile.parent.create(recursive: true);
      await dartFile.writeAsString('''
const int kLegalVersion = 18;
const String kLegalLastUpdatedDate = '2026-12-25';

const Map<String, String> kLegalHashes = {
  'termos-de-uso.md': '${_sha256Lf(termosBase)}',
  'politica-de-privacidade.md': '${_sha256Lf(politicaBase)}',
};
''');

      final updater = LegalVersionUpdater(tempDir.path, dartFile.path);
      expect(await updater.checkAndUpdate(), isTrue);

      final updated = await dartFile.readAsString();
      expect(updated, contains('const int kLegalVersion = 18;'));
      expect(
        updated,
        contains("const String kLegalLastUpdatedDate = '2026-12-24';"),
      );
    },
  );

  test(
    'Deve aceitar todos os meses em português incluindo março com dia de 1 dígito',
    () async {
      await termos.writeAsString(
        'Estes termos entram em vigor em 4 de Março de 2026.',
      );
      await politica.writeAsString(
        'Esta política entra em vigor a partir de 04 de março de 2026.',
      );

      final updater = LegalVersionUpdater(tempDir.path, dartFile.path);
      expect(await updater.checkAndUpdate(), isTrue);

      final content = await dartFile.readAsString();
      expect(
        content,
        contains("const String kLegalLastUpdatedDate = '2026-03-04';"),
      );
    },
  );

  test(
    'Deve lançar FormatException e não sobrescrever saída quando data de vigência estiver ausente ou inválida',
    () async {
      await dartFile.parent.create(recursive: true);
      await dartFile.writeAsString('conteudo preservado');

      await termos.writeAsString('### TERMOS SEM DATA DE VIGÊNCIA');
      final updater = LegalVersionUpdater(tempDir.path, dartFile.path);
      await expectLater(
        updater.checkAndUpdate(),
        throwsA(isA<FormatException>()),
      );
      expect(await dartFile.readAsString(), equals('conteudo preservado'));

      await termos.writeAsString(
        'Estes termos entram em vigor a partir de 31 de Fevereiro de 2026.',
      );
      await expectLater(
        updater.checkAndUpdate(),
        throwsA(isA<FormatException>()),
      );

      await termos.writeAsString(
        'Estes termos entram em vigor a partir de 10 de Mesinvalido de 2026.',
      );
      await expectLater(
        updater.checkAndUpdate(),
        throwsA(isA<FormatException>()),
      );

      await termos.writeAsString(termosBase);
      await politica.writeAsString('# Política sem vigência');
      await expectLater(
        updater.checkAndUpdate(),
        throwsA(isA<FormatException>()),
      );
    },
  );

  test(
    'Deve lançar StateError e não sobrescrever saída quando datas entre Termos e Política divergirem',
    () async {
      await dartFile.parent.create(recursive: true);
      await dartFile.writeAsString('conteudo preservado');

      await termos.writeAsString(
        '**6. Vigência:** Estes termos entram em vigor a partir de 25 de Outubro de 2026.',
      );

      final updater = LegalVersionUpdater(tempDir.path, dartFile.path);
      await expectLater(
        updater.checkAndUpdate(),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            allOf(contains('2026-10-25'), contains('2026-12-24')),
          ),
        ),
      );
      expect(await dartFile.readAsString(), equals('conteudo preservado'));
    },
  );
}
