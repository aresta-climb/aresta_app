// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';
import 'package:frontend/view/function_library/sobre_time_functions.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import '../../fakes/app_logger_fake.dart';
import '../../fakes/telemetria_service_fake.dart';

class _UrlLauncherFake extends Fake
    with MockPlatformInterfaceMixin
    implements UrlLauncherPlatform {
  String? ultimaUrl;
  bool deveLancarExcecao = false;
  bool deveFalhar = false;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    ultimaUrl = url;
    if (deveLancarExcecao) {
      throw Exception('Falha ao abrir URL nativa');
    }
    return !deveFalhar;
  }
}

void main() {
  group('abrirLinkSobreTime', () {
    late AppLoggerFake logger;
    late TelemetriaServiceFake telemetria;
    late _UrlLauncherFake launcher;

    setUp(() {
      logger = AppLoggerFake();
      AppLogger.instance = logger;
      telemetria = TelemetriaServiceFake();
      TelemetryService.instance = telemetria;
      launcher = _UrlLauncherFake();
      UrlLauncherPlatform.instance = launcher;
    });

    test('abre link com sucesso e registra evento de telemetria sobre_time', () async {
      const url = 'https://discord.gg/NT9uSKJWYs';
      await abrirLinkSobreTime(url, 'Discord');

      expect(launcher.ultimaUrl, equals(url));
      expect(telemetria.recordedEvents, contains('link_externo'));
      final params = telemetria.recordedParams['link_externo']!;
      expect(params['acao'], equals('abrir_link_externo'));
      expect(params['origem'], equals('sobre_time'));
      expect(params['detalhe'], equals(url));
      expect(logger.recordedErrors, isEmpty);
    });

    test('trata exceção ao abrir link registrando erro no AppLogger', () async {
      launcher.deveLancarExcecao = true;
      const url = 'https://github.com/invalido';
      await abrirLinkSobreTime(url, 'GitHub');

      expect(telemetria.recordedEvents, contains('link_externo'));
      expect(
        logger.recordedErrors.any(
          (e) => e['contextMessage'].contains(
            'Erro ao abrir link do GitHub em sobre_time_functions ($url)',
          ),
        ),
        isTrue,
      );
    });

    test('registra erro no AppLogger quando launchUrl retorna false sem lançar exceção', () async {
      launcher.deveFalhar = true;
      const url = 'https://github.com/semApp';
      await abrirLinkSobreTime(url, 'GitHub');

      expect(
        logger.recordedErrors.any(
          (e) => e['contextMessage'].contains(
            'Falha ao abrir link do GitHub em sobre_time_functions ($url)',
          ),
        ),
        isTrue,
      );
    });
  });
}
