// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'firebase_analytics_fake.dart';

void main() {
  group('FirebaseAnalyticsFake', () {
    test('registra estado de coleta, eventos, parâmetros e appInstanceId', () async {
      final fake = FirebaseAnalyticsFake();

      await fake.setAnalyticsCollectionEnabled(false);
      await fake.logEvent(
        name: 'abertura_pico',
        parameters: {'pico_id': 'pedra_grande'},
      );

      expect(fake.coletaHabilitada, isFalse);
      expect(fake.eventosRegistrados, ['abertura_pico']);
      expect(fake.parametrosPorEvento['abertura_pico'], {
        'pico_id': 'pedra_grande',
      });
      expect(await fake.appInstanceId, 'fake_app_instance_id');
    });

    test('propaga erros determinísticos configurados em cada operação', () async {
      final erroConfig = Exception('erro config');
      final erroEvento = Exception('erro evento');
      final erroInstancia = Exception('erro instancia');

      final fake = FirebaseAnalyticsFake(
        erroAoConfigurar: erroConfig,
        erroNoLogEvent: erroEvento,
        erroNoAppInstanceId: erroInstancia,
      );

      await expectLater(
        fake.setAnalyticsCollectionEnabled(true),
        throwsA(same(erroConfig)),
      );
      await expectLater(
        fake.logEvent(name: 'teste'),
        throwsA(same(erroEvento)),
      );
      await expectLater(fake.appInstanceId, throwsA(same(erroInstancia)));
    });
  });
}
