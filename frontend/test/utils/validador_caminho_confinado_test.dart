// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/utils/validador_caminho_confinado.dart';
import '../mocks/mock_app_logger.dart';

void main() {
  late MockAppLogger mockLogger;
  late Directory dirRaiz;

  setUp(() async {
    mockLogger = MockAppLogger();
    AppLogger.instance = mockLogger;
    dirRaiz = await Directory.systemTemp.createTemp('jaula_caminho_test_');
  });

  tearDown(() async {
    AppLogger.resetForTesting();
    if (dirRaiz.existsSync()) {
      await dirRaiz.delete(recursive: true);
    }
  });

  group('ValidadorCaminhoConfinado', () {
    test('aceita slugs de pico válidos e rejeita slugs com maiúsculas, barras, pontos ou vazio reportando ao Sentry', () {
      expect(
        ValidadorCaminhoConfinado.ehSlugPicoValido('br_mg_serra_cipo-1'),
        isTrue,
      );
      expect(
        ValidadorCaminhoConfinado.validarSlugPico('  br_mg_serra_cipo-1 '),
        equals('br_mg_serra_cipo-1'),
      );
      expect(mockLogger.recordedErrors, isEmpty);

      for (final invalido in [
        '',
        '   ',
        '../shared_prefs',
        'pico/sub',
        r'pico\sub',
        'PicoMaiusculo',
        'pico.ponto',
        'pico espaco',
      ]) {
        expect(ValidadorCaminhoConfinado.ehSlugPicoValido(invalido), isFalse);
        expect(
          () => ValidadorCaminhoConfinado.validarSlugPico(invalido),
          throwsA(
            isA<ExcecaoCaminhoNaoConfinado>().having(
              (e) => e.toString(),
              'toString',
              contains('ExcecaoCaminhoNaoConfinado'),
            ),
          ),
        );
      }
      expect(mockLogger.recordedErrors.length, equals(8));
    });

    test('resolverCaminhoConfinado e normalizarCaminhoMidiaRelativo confinam caminhos relativos e bloqueiam ../, barras invertidas e caminhos absolutos do SO', () {
      expect(
        ValidadorCaminhoConfinado.normalizarCaminhoMidiaRelativo(
          './imagens/setor_1.webp',
        ),
        equals('imagens/setor_1.webp'),
      );
      expect(
        ValidadorCaminhoConfinado.normalizarCaminhoMidiaRelativo(
          '/imagens/setor_1.webp',
        ),
        equals('imagens/setor_1.webp'),
      );

      final resolvido = ValidadorCaminhoConfinado.resolverCaminhoConfinado(
        dirRaiz.path,
        'br_mg_cipo/imagens/setor_1.webp',
      );
      expect(resolvido, equals('${dirRaiz.path}/br_mg_cipo/imagens/setor_1.webp'));
      expect(
        ValidadorCaminhoConfinado.estaDentroDaRaiz(dirRaiz.path, resolvido),
        isTrue,
      );
      expect(
        ValidadorCaminhoConfinado.garantirDentroDaRaiz(dirRaiz.path, resolvido),
        equals(resolvido),
      );

      for (final malicioso in [
        '',
        './',
        '/',
        'imagens//foto.webp',
        '../../shared_prefs/aresta.xml',
        'imagens/../../../etc/passwd',
        r'imagens\..\..\segredo.db',
        'C:/Windows/System32/drivers/etc/hosts',
        '/etc/passwd',
        '/data/data/app.escalada.croquis/shared_prefs/prefs.xml',
        '//servidor/compartilhamento/arq.webp',
        'imagens/arq\x00.webp',
      ]) {
        expect(
          () => ValidadorCaminhoConfinado.normalizarCaminhoMidiaRelativo(
            malicioso,
          ),
          throwsA(isA<ExcecaoCaminhoNaoConfinado>()),
        );
        expect(
          () => ValidadorCaminhoConfinado.resolverCaminhoConfinado(
            dirRaiz.path,
            malicioso,
          ),
          throwsA(isA<ExcecaoCaminhoNaoConfinado>()),
        );
      }

      final caminhoExterno = '${dirRaiz.parent.path}/fora_da_jaula.txt';
      expect(
        ValidadorCaminhoConfinado.estaDentroDaRaiz(dirRaiz.path, '   '),
        isFalse,
      );
      expect(
        ValidadorCaminhoConfinado.estaDentroDaRaiz(
          dirRaiz.path,
          caminhoExterno,
        ),
        isFalse,
      );
      expect(
        () => ValidadorCaminhoConfinado.garantirDentroDaRaiz(
          dirRaiz.path,
          caminhoExterno,
        ),
        throwsA(isA<ExcecaoCaminhoNaoConfinado>()),
      );
      expect(mockLogger.recordedErrors, isNotEmpty);
    });
  });
}
