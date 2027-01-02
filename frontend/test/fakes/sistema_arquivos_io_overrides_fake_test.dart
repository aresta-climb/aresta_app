// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'sistema_arquivos_io_overrides_fake.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('io_overrides_fake_test_');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('SistemaArquivosIoOverridesFake', () {
    test('permite operações reais em caminhos não interceptados e simula FileSystemException apenas nos alvos configurados', () async {
      final pastaProtegida = Directory('${tempDir.path}/pico_protegido')
        ..createSync(recursive: true);
      final pastaLivre = Directory('${tempDir.path}/pico_livre')
        ..createSync(recursive: true);
      final pastaTraducaoFalha = Directory('${tempDir.path}/traducoes_falha')
        ..createSync(recursive: true);
      final arquivoFalha = File('${tempDir.path}/recent_picos.yaml')
        ..writeAsStringSync('- "pico_1"');
      final arquivoLivre = File('${tempDir.path}/outro.yaml');

      final fake = SistemaArquivosIoOverridesFake(
        caminhosFalhaExclusaoDiretorio: const {'pico_protegido'},
        caminhosFalhaListagemDiretorio: const {'traducoes_falha'},
        caminhosFalhaEscritaArquivo: const {'recent_picos.yaml'},
      );

      await fake.executar(() async {
        // 1. Exclusão falha apenas no diretório configurado, mantendo-o intacto em disco
        await expectLater(
          () => Directory(pastaProtegida.path).delete(recursive: true),
          throwsA(isA<FileSystemException>()),
        );
        expect(
          () => Directory(pastaProtegida.path).deleteSync(recursive: true),
          throwsA(isA<FileSystemException>()),
        );
        expect(await Directory(pastaProtegida.path).exists(), isTrue);

        // 2. Diretório não interceptado é removido normalmente
        await Directory(pastaLivre.path).delete(recursive: true);
        expect(await Directory(pastaLivre.path).exists(), isFalse);

        // 3. Listagem falha apenas no diretório configurado
        await expectLater(
          Directory(pastaTraducaoFalha.path).list().toList(),
          throwsA(isA<FileSystemException>()),
        );
        expect(
          () => Directory(pastaTraducaoFalha.path).listSync(),
          throwsA(isA<FileSystemException>()),
        );

        // 4. Escrita falha apenas no arquivo configurado, preservando leitura real
        expect(await File(arquivoFalha.path).exists(), isTrue);
        expect(await File(arquivoFalha.path).readAsString(), equals('- "pico_1"'));
        await expectLater(
          () => File(arquivoFalha.path).writeAsString('novo'),
          throwsA(isA<FileSystemException>()),
        );
        expect(
          () => File(arquivoFalha.path).writeAsStringSync('novo'),
          throwsA(isA<FileSystemException>()),
        );
        await expectLater(
          () => File(arquivoFalha.path).writeAsBytes(const [1, 2]),
          throwsA(isA<FileSystemException>()),
        );
        expect(
          () => File(arquivoFalha.path).writeAsBytesSync(const [1, 2]),
          throwsA(isA<FileSystemException>()),
        );

        // 5. Escrita em arquivo não interceptado funciona normalmente
        await File(arquivoLivre.path).writeAsString('ok');
        expect(await File(arquivoLivre.path).readAsString(), equals('ok'));
      });
    });
  });
}
