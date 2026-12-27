// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'firebase_crashlytics_fake.dart';

void main() {
  group('FirebaseCrashlyticsFake', () {
    test('registra coleta, erros fatais, erros não fatais e logs em memória', () async {
      final fake = FirebaseCrashlyticsFake();
      final falhaFatal = StateError('fatal');
      final falhaComum = ArgumentError('comum');

      await fake.setCrashlyticsCollectionEnabled(true);
      await fake.recordFlutterFatalError(
        FlutterErrorDetails(exception: falhaFatal),
      );
      await fake.recordError(
        falhaComum,
        StackTrace.current,
        reason: 'contexto',
        fatal: false,
      );
      await fake.log('breadcrumb 1');

      expect(fake.coletaHabilitada, isTrue);
      expect(fake.ultimoErroFatal, same(falhaFatal));
      expect(fake.ultimoErroNaoFatal, same(falhaComum));
      expect(fake.errosRegistrados.single.motivo, 'contexto');
      expect(fake.logsRegistrados, ['breadcrumb 1']);
    });

    test('propaga erros determinísticos configurados', () async {
      final erroConfig = Exception('config');
      final erroRegistro = Exception('registro');
      final fake = FirebaseCrashlyticsFake()
        ..erroAoConfigurar = erroConfig
        ..erroAoRegistrar = erroRegistro;

      await expectLater(
        fake.setCrashlyticsCollectionEnabled(false),
        throwsA(same(erroConfig)),
      );
      await expectLater(
        fake.recordFlutterFatalError(
          FlutterErrorDetails(exception: Exception('x')),
        ),
        throwsA(same(erroRegistro)),
      );
      await expectLater(
        fake.recordError(Exception('y'), null),
        throwsA(same(erroRegistro)),
      );
    });
  });
}
