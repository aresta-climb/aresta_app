// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

// Como o script de cobertura reside em tool/, importamos por caminho relativo.
import '../../tool/coverage_report.dart';
import '../fakes/path_provider_platform_fake.dart';

void main() {
  group('Relatório e gate de cobertura (coverage_report.dart)', () {
    late Directory tempDir;
    late String lcovPath;
    late String outHtmlPath;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('coverage_test_');
      lcovPath = '${tempDir.path}/lcov.info';
      outHtmlPath = '${tempDir.path}/coverage_report.html';
    });

    tearDown(() {
      excluirDiretorioTemporarioSeguro(tempDir);
    });

    test('retorna resultado ausente sem falhar quando lcov.info não existe e --minimo não foi exigido', () {
      final resultado = generateReport(lcovPath, outHtmlPath);
      expect(resultado.arquivoEncontrado, isFalse);
      expect(resultado.linhasEncontradas, equals(0));
      expect(File(outHtmlPath).existsSync(), isFalse);

      final codigoSemGate = executarCliCobertura([
        '--lcov=$lcovPath',
        '--html=$outHtmlPath',
      ]);
      expect(codigoSemGate, equals(0));

      final codigoComGate = executarCliCobertura([
        '--lcov=$lcovPath',
        '--html=$outHtmlPath',
        '--minimo=100',
      ]);
      expect(codigoComGate, equals(1));
    });

    test('gera HTML e exclui artefatos gerados (aresta_api, *.g.dart e firebase_options.dart)', () {
      const lcovContent = '''
TN:
SF:lib/pages/home.dart
DA:1,1
DA:2,0
LF:2
LH:1
end_of_record
TN:
SF:lib/aresta_api/generated_api.dart
DA:1,0
DA:2,0
LF:2
LH:0
end_of_record
TN:
SF:lib\\i18n\\generated\\strings.g.dart
DA:1,0
LF:1
LH:0
end_of_record
TN:
SF:lib\\firebase_options.dart
DA:1,0
LF:1
LH:0
end_of_record
TN:
SF:lib/utils/helper.dart
DA:1,1
DA:2,1
LF:2
LH:2
end_of_record
''';
      File(lcovPath).writeAsStringSync(lcovContent);

      final resultado = generateReport(lcovPath, outHtmlPath);

      expect(resultado.arquivoEncontrado, isTrue);
      expect(resultado.linhasCobertas, equals(3));
      expect(resultado.linhasEncontradas, equals(4));
      expect(resultado.percentual, closeTo(75.0, 0.001));
      expect(resultado.arquivosDescobertos, hasLength(1));
      expect(
        resultado.arquivosDescobertos.first.arquivo,
        equals('lib/pages/home.dart'),
      );
      expect(
        resultado.arquivosDescobertos.first.linhasDescobertas,
        equals([2]),
      );

      final outFile = File(outHtmlPath);
      expect(outFile.existsSync(), isTrue);

      final htmlContent = outFile.readAsStringSync();
      expect(
        htmlContent,
        contains('Relatório Detalhado de Cobertura de Testes'),
      );
      expect(htmlContent, contains('lib/pages/home.dart'));
      expect(htmlContent, contains('lib/utils/helper.dart'));
      expect(htmlContent, contains('50.00%'));
      expect(htmlContent, contains('100.00%'));
      expect(htmlContent, contains('3 de 4'));
      expect(htmlContent, contains('75.00%'));

      expect(htmlContent, isNot(contains('lib/aresta_api/generated_api.dart')));
      expect(htmlContent, isNot(contains('strings.g.dart')));
      expect(htmlContent, isNot(contains('firebase_options.dart')));
    });

    test('executarCliCobertura aprova --minimo=100 somente com 0 linhas não geradas descobertas e valida argumentos', () {
      const lcovParcial = '''
TN:
SF:lib/utils/parcial.dart
DA:1,1
DA:2,0
LF:2
LH:1
end_of_record
''';
      File(lcovPath).writeAsStringSync(lcovParcial);

      expect(
        executarCliCobertura([
          '--lcov=$lcovPath',
          '--html=$outHtmlPath',
          '--minimo=100',
          '--sem-html',
        ]),
        equals(1),
      );
      expect(File(outHtmlPath).existsSync(), isFalse);

      expect(
        executarCliCobertura([
          '--lcov=$lcovPath',
          '--minimo=invalido',
        ]),
        equals(2),
      );

      const lcovCemPorCento = '''
TN:
SF:lib/utils/completo.dart
DA:1,1
DA:2,3
LF:2
LH:2
end_of_record
TN:
SF:lib/firebase_options.dart
DA:1,0
LF:1
LH:0
end_of_record
''';
      File(lcovPath).writeAsStringSync(lcovCemPorCento);

      expect(
        executarCliCobertura([
          '--lcov=$lcovPath',
          '--html=$outHtmlPath',
          '--minimo=100',
        ]),
        equals(0),
      );
      expect(File(outHtmlPath).existsSync(), isTrue);
    });
  });
}
