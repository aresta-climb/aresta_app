// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'app_logger_fake.dart';

void main() {
  group('AppLoggerFake', () {
    test('registra infos, avisos, erros, crashes e supervisiona futures falhos', () async {
      final logger = AppLoggerFake();
      var notificacoesHook = 0;
      logger.aoRegistrarErroOuCrash = (_, _, _, {required fatal}) {
        notificacoesHook++;
      };

      var avisosHook = 0;
      logger.aoRegistrarAviso = ({
        required origem,
        required acao,
        required mensagem,
      }) {
        avisosHook++;
      };

      logger.logInfo('inicializado');
      logger.logAviso(
        'cache ausente',
        origem: 'cache',
        acao: 'cache_ausente',
      );
      logger.logError('erro recuperável', stackTrace: StackTrace.current);
      logger.logCrash(
        'falha fatal',
        error: StateError('invariante'),
        stackTrace: StackTrace.current,
        fingerprint: const ['fp-1'],
      );

      expect(logger.recordedInfos, ['inicializado']);
      expect(logger.recordedWarnings, ['cache ausente']);
      expect(logger.recordedStructuredWarnings.first, {
        'origem': 'cache',
        'acao': 'cache_ausente',
        'mensagem': 'cache ausente',
      });
      expect(avisosHook, 1);
      expect(logger.recordedErrors, hasLength(2));
      expect(logger.recordedErrors.first['fatal'], isFalse);
      expect(logger.recordedErrors.last['fatal'], isTrue);
      expect(logger.recordedErrors.last['fingerprint'], ['fp-1']);
      expect(notificacoesHook, 2);

      logger.logFalhaSyncOuDownload(
        'sync offline',
        error: const SocketException('sem rede'),
        stackTrace: StackTrace.current,
      );
      expect(logger.recordedWarnings.last, contains('sync offline'));

      logger.logFalhaSyncOuDownload(
        'checksum divergente',
        error: StateError('hash invalido'),
        stackTrace: StackTrace.current,
      );
      expect(logger.recordedErrors, hasLength(3));

      logger.supervisionar(
        Future<void>.error(StateError('bg erro')),
        'falha segundo plano',
      );
      logger.supervisionar(
        Future<void>.error(const SocketException('offline bg')),
        'sync segundo plano',
        classificarRede: true,
      );
      await Future<void>.delayed(Duration.zero);
      await logger.aguardarEnviosSentryPendentes();

      expect(logger.recordedErrors, hasLength(4));
      expect(logger.recordedWarnings.last, contains('sync segundo plano'));
    });
  });
}
