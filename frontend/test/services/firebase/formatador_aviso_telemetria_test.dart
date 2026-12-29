// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/firebase/formatador_aviso_telemetria.dart';

void main() {
  group('FormatadorAvisoTelemetria.higienizarDetalhe', () {
    test('mascara segredos, JWT, e-mail e código de prévia preservando contexto legível', () {
      const mensagem =
          'Falha com Bearer segredo123 para usuario@aresta.cc em https://previa.arestaclimb.com/K9X2-P83A';

      final resultado = FormatadorAvisoTelemetria.higienizarDetalhe(mensagem);

      expect(resultado, isNot(contains('segredo123')));
      expect(resultado, isNot(contains('usuario@aresta.cc')));
      expect(resultado, isNot(contains('K9X2-P83A')));
      expect(resultado, contains('[REDACTED]'));
      expect(resultado, contains('[EMAIL_REDACTED]'));
      expect(resultado.length, lessThanOrEqualTo(100));
    });

    test('colapsa quebras de linha e espaços múltiplos e trunca no limite exato do GA4', () {
      final longa = 'Aviso   com\nquebras\t\te   ${'a' * 140}';

      final resultado = FormatadorAvisoTelemetria.higienizarDetalhe(longa);

      expect(resultado, isNot(contains('\n')));
      expect(resultado, isNot(contains('\t')));
      expect(resultado.startsWith('Aviso com quebras e '), isTrue);
      expect(resultado.length, equals(100));
      expect(resultado.endsWith('...'), isTrue);
    });

    test('retorna string vazia para entradas vazias ou apenas espaços e aceita limite curto', () {
      expect(FormatadorAvisoTelemetria.higienizarDetalhe('   \n\t  '), isEmpty);
      expect(
        FormatadorAvisoTelemetria.higienizarDetalhe('abcdef', limite: 3),
        equals('abc'),
      );
      expect(
        FormatadorAvisoTelemetria.higienizarDetalhe('curto'),
        equals('curto'),
      );
    });
  });

  group('ControladorThrottleAvisos', () {
    test('suprime duplicatas do mesmo par origem/acao dentro da janela e libera após expiração', () {
      var agora = DateTime.utc(2026, 12, 29, 12, 0, 0);
      final controlador = ControladorThrottleAvisos(
        janela: const Duration(seconds: 60),
        relogio: () => agora,
      );

      expect(controlador.deveEmitir('app_check', 'falha_rede'), isTrue);
      expect(controlador.deveEmitir('app_check', 'falha_rede'), isFalse);
      // Outro par (origem, acao) passa normalmente
      expect(controlador.deveEmitir('feedback', 'falha_rede'), isTrue);

      // Ainda dentro da janela (59s)
      agora = agora.add(const Duration(seconds: 59));
      expect(controlador.deveEmitir('app_check', 'falha_rede'), isFalse);

      // Atingiu a janela (60s)
      agora = agora.add(const Duration(seconds: 1));
      expect(controlador.deveEmitir('app_check', 'falha_rede'), isTrue);

      // Limpeza do estado interno permite reemissão imediata
      controlador.limpar();
      expect(controlador.deveEmitir('app_check', 'falha_rede'), isTrue);
    });

    test('usa relógio padrão e janela de 60s quando parâmetros opcionais são omitidos', () {
      final controlador = ControladorThrottleAvisos();
      expect(controlador.deveEmitir('sync', 'timeout'), isTrue);
      expect(controlador.deveEmitir('sync', 'timeout'), isFalse);
    });
  });
}
