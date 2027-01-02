// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/avaliacao_loja/resolvedor_url_loja.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import '../../fakes/app_logger_fake.dart';
import '../../fakes/plataforma_lancador_url_fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppLoggerFake loggerFake;
  late PlataformaLancadorUrlFake lancadorUrlFake;

  setUp(() {
    loggerFake = AppLoggerFake();
    AppLogger.instance = loggerFake;
    lancadorUrlFake = PlataformaLancadorUrlFake();
    UrlLauncherPlatform.instance = lancadorUrlFake;
  });

  tearDown(() {
    AppLogger.resetForTesting();
  });

  group('ResolvedorUrlLoja - Validação e Composição de URLs', () {
    test('valida domínios HTTPS oficiais da Apple e rejeita hosts não autorizados ou malformados', () {
      expect(
        ResolvedorUrlLoja.validarUrlAppStoreIos('https://apps.apple.com/app/id6776467893'),
        'https://apps.apple.com/app/id6776467893',
      );
      expect(
        ResolvedorUrlLoja.validarUrlAppStoreIos('  https://itunes.apple.com/br/app/id6776467893  '),
        'https://itunes.apple.com/br/app/id6776467893',
      );
      expect(
        ResolvedorUrlLoja.validarUrlAppStoreIos('https://testflight.apple.com/join/abc123'),
        'https://testflight.apple.com/join/abc123',
      );
      expect(
        ResolvedorUrlLoja.validarUrlAppStoreIos('https://br.apps.apple.com/app/id6776467893'),
        'https://br.apps.apple.com/app/id6776467893',
      );

      for (final invalida in [
        null,
        '',
        '   ',
        'http://apps.apple.com/app/id6776467893',
        'https://evil.example.com/app/id6776467893',
        'https://custom.app.store/id123',
        'https://fakeapps.apple.com/app/id6776467893',
        'https://user:pass@apps.apple.com/app/id6776467893',
        '::url_invalida::',
      ]) {
        expect(
          ResolvedorUrlLoja.validarUrlAppStoreIos(invalida),
          isNull,
          reason: 'Esperava rejeição para "$invalida"',
        );
      }
    });

    test('construirUrlAvaliacaoIos adiciona action=write-review preservando query params existentes sem duplicar', () {
      expect(
        ResolvedorUrlLoja.construirUrlAvaliacaoIos(
          'https://apps.apple.com/app/id6776467893',
        ),
        'https://apps.apple.com/app/id6776467893?action=write-review',
      );
      expect(
        ResolvedorUrlLoja.construirUrlAvaliacaoIos(
          'https://apps.apple.com/app/id6776467893?l=pt',
        ),
        'https://apps.apple.com/app/id6776467893?l=pt&action=write-review',
      );
      expect(
        ResolvedorUrlLoja.construirUrlAvaliacaoIos(
          'https://apps.apple.com/app/id6776467893?action=write-review',
        ),
        'https://apps.apple.com/app/id6776467893?action=write-review',
      );
      expect(
        ResolvedorUrlLoja.construirUrlAvaliacaoIos('   '),
        'https://apps.apple.com/app/id6776467893?action=write-review',
      );
    });

    test('obterUrlLoja resolve URL canônica por plataforma e usa fallback oficial iOS quando vazia', () {
      expect(
        ResolvedorUrlLoja.obterUrlLoja(isIOS: false, urlStoreIos: ''),
        ResolvedorUrlLoja.urlPlayStoreMarketAndroid,
      );
      expect(
        ResolvedorUrlLoja.obterUrlLoja(isIOS: true, urlStoreIos: ''),
        ResolvedorUrlLoja.urlAppStoreIosPadrao,
      );
      expect(
        ResolvedorUrlLoja.obterUrlLoja(
          isIOS: true,
          urlStoreIos: 'https://testflight.apple.com/join/xyz',
        ),
        'https://testflight.apple.com/join/xyz',
      );
      expect(
        ResolvedorUrlLoja.obterUrlLoja(
          isIOS: true,
          urlStoreIos: 'https://apps.apple.com/app/id6776467893',
          paraAvaliacao: true,
        ),
        'https://apps.apple.com/app/id6776467893?action=write-review',
      );
    });
  });

  group('ResolvedorUrlLoja - Abertura Externa e Fallback HTTPS', () {
    test('no Android abre market:// diretamente quando Play Store está disponível', () async {
      final abriu = await ResolvedorUrlLoja.abrirLojaExterna(
        isIOS: false,
        urlStoreIos: ResolvedorUrlLoja.urlAppStoreIosPadrao,
      );

      expect(abriu, isTrue);
      expect(lancadorUrlFake.urlsAbertas, [
        ResolvedorUrlLoja.urlPlayStoreMarketAndroid,
      ]);
      expect(loggerFake.recordedErrors, isEmpty);
    });

    test('no Android aciona fallback HTTPS quando market:// retorna false', () async {
      lancadorUrlFake.aoAbrirUrl = (url, _) async =>
          url == ResolvedorUrlLoja.urlPlayStoreHttpsAndroid;

      final abriu = await ResolvedorUrlLoja.abrirLojaExterna(
        isIOS: false,
        urlStoreIos: ResolvedorUrlLoja.urlAppStoreIosPadrao,
      );

      expect(abriu, isTrue);
      expect(lancadorUrlFake.urlsAbertas, [
        ResolvedorUrlLoja.urlPlayStoreMarketAndroid,
        ResolvedorUrlLoja.urlPlayStoreHttpsAndroid,
      ]);
      expect(loggerFake.recordedErrors, isEmpty);
    });

    test('no Android aciona fallback HTTPS quando market:// lança exceção e retorna true se navegador abrir', () async {
      lancadorUrlFake.aoAbrirUrl = (url, _) async {
        if (url == ResolvedorUrlLoja.urlPlayStoreMarketAndroid) {
          throw Exception('ActivityNotFoundException');
        }
        return true;
      };

      final abriu = await ResolvedorUrlLoja.abrirLojaExterna(
        isIOS: false,
        urlStoreIos: ResolvedorUrlLoja.urlAppStoreIosPadrao,
      );

      expect(abriu, isTrue);
      expect(lancadorUrlFake.urlsAbertas, [
        ResolvedorUrlLoja.urlPlayStoreMarketAndroid,
        ResolvedorUrlLoja.urlPlayStoreHttpsAndroid,
      ]);
      expect(loggerFake.recordedErrors, isEmpty);
    });

    test('no Android reporta ao Sentry via logError quando fallback HTTPS também lança exceção', () async {
      lancadorUrlFake.erroSimulado = Exception('sem_navegador');

      final abriu = await ResolvedorUrlLoja.abrirLojaExterna(
        isIOS: false,
        urlStoreIos: ResolvedorUrlLoja.urlAppStoreIosPadrao,
      );

      expect(abriu, isFalse);
      expect(loggerFake.recordedErrors, hasLength(1));
      expect(loggerFake.recordedErrors.first['stackTrace'], isNotNull);
    });

    test('no Android retorna false sem logError quando market:// e fallback HTTPS retornam false', () async {
      lancadorUrlFake.resultadoSimulado = false;

      final abriu = await ResolvedorUrlLoja.abrirLojaExterna(
        isIOS: false,
        urlStoreIos: ResolvedorUrlLoja.urlAppStoreIosPadrao,
      );

      expect(abriu, isFalse);
      expect(lancadorUrlFake.urlsAbertas, [
        ResolvedorUrlLoja.urlPlayStoreMarketAndroid,
        ResolvedorUrlLoja.urlPlayStoreHttpsAndroid,
      ]);
      expect(loggerFake.recordedErrors, isEmpty);
    });

    test('no iOS abre URL com action=write-review quando paraAvaliacao for true e reporta exceção ao Sentry', () async {
      final abriu = await ResolvedorUrlLoja.abrirLojaExterna(
        isIOS: true,
        urlStoreIos: 'https://apps.apple.com/app/id6776467893',
        paraAvaliacao: true,
      );

      expect(abriu, isTrue);
      expect(lancadorUrlFake.urlsAbertas, [
        'https://apps.apple.com/app/id6776467893?action=write-review',
      ]);
      expect(loggerFake.recordedErrors, isEmpty);

      lancadorUrlFake.erroSimulado = Exception('falha_launch_ios');
      final abriuErro = await ResolvedorUrlLoja.abrirLojaExterna(
        isIOS: true,
        urlStoreIos: 'https://apps.apple.com/app/id6776467893',
        paraAvaliacao: false,
      );
      expect(abriuErro, isFalse);
      expect(loggerFake.recordedErrors, hasLength(1));
    });

    test('permite injeção de lançador customizado para testes determinísticos', () async {
      final urisChamadas = <Uri>[];
      final abriu = await ResolvedorUrlLoja.abrirLojaExterna(
        isIOS: true,
        urlStoreIos: 'https://apps.apple.com/app/id6776467893',
        paraAvaliacao: true,
        lancador: (uri) async {
          urisChamadas.add(uri);
          return true;
        },
      );

      expect(abriu, isTrue);
      expect(
        urisChamadas.single.toString(),
        'https://apps.apple.com/app/id6776467893?action=write-review',
      );
    });
  });
}
