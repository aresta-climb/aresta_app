// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'firebase_performance_fake.dart';

void main() {
  group('FirebasePerformanceFake e TraceFake', () {
    test('registra coleta, cria traces e manipula atributos e métricas', () async {
      final perf = FirebasePerformanceFake();
      expect(await perf.isPerformanceCollectionEnabled(), isFalse);

      await perf.setPerformanceCollectionEnabled(true);
      expect(await perf.isPerformanceCollectionEnabled(), isTrue);

      final trace = perf.newTrace('sync_teste') as TraceFake;
      await trace.start();
      trace.putAttribute('origem', 'manual');
      trace.setMetric('bytes', 100);
      trace.incrementMetric('bytes', 50);
      await trace.stop();

      expect(perf.tracesCriadas, hasLength(1));
      expect(trace.nome, 'sync_teste');
      expect(trace.iniciada, isTrue);
      expect(trace.finalizada, isTrue);
      expect(trace.getAttribute('origem'), 'manual');
      expect(trace.getAttributes(), {'origem': 'manual'});
      expect(trace.getMetric('bytes'), 150);
      trace.removeAttribute('origem');
      expect(trace.getAttribute('origem'), isNull);
    });

    test('propaga erros determinísticos ao configurar ou criar trace', () async {
      final erroConfig = Exception('erro config');
      final erroTrace = Exception('erro trace');
      final perf = FirebasePerformanceFake()
        ..erroAoConfigurar = erroConfig
        ..erroNaTrace = erroTrace;

      await expectLater(
        perf.setPerformanceCollectionEnabled(true),
        throwsA(same(erroConfig)),
      );
      expect(() => perf.newTrace('falha'), throwsA(same(erroTrace)));
    });
  });
}
