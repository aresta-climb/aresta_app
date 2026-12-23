// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/utils/matematica_layout_segura.dart';
import '../mocks/mock_app_logger.dart';

void main() {
  group('clampSeguro e extensão ClampDoubleSeguro', () {
    test('limita valores finitos normalmente quando minimo <= maximo', () {
      expect(clampSeguro(15.0, 10.0, 20.0), equals(15.0));
      expect(clampSeguro(5.0, 10.0, 20.0), equals(10.0));
      expect(clampSeguro(25.0, 10.0, 20.0), equals(20.0));
      expect(12.5.clampSeguro(0.0, 10.0), equals(10.0));
    });

    test('retorna minimo sem lançar ArgumentError quando maximo < minimo', () {
      expect(clampSeguro(50.0, 28.0, 12.0), equals(28.0));
      expect(50.0.clampSeguro(100.0, 40.0), equals(100.0));
    });

    test('trata valores e limites NaN ou infinitos de forma determinística e finita', () {
      expect(clampSeguro(double.nan, 8.0, 64.0), equals(8.0));
      expect(clampSeguro(double.infinity, 8.0, 64.0), equals(64.0));
      expect(clampSeguro(double.negativeInfinity, 8.0, 64.0), equals(8.0));
      expect(clampSeguro(double.nan, double.nan, 64.0), equals(0.0));
      expect(clampSeguro(10.0, double.infinity, 64.0), equals(0.0));
      expect(clampSeguro(10.0, 5.0, double.nan), equals(10.0));
      expect(clampSeguro(2.0, 5.0, double.infinity), equals(5.0));
      expect(clampSeguro(20.0, 5.0, double.negativeInfinity), equals(5.0));
      expect(double.nan.clampSeguro(4.0, 12.0, padraoNaoFinito: 6.0), equals(6.0));
    });
  });

  group('clampInteiroSeguro e extensão ClampIntSeguro', () {
    test('limita inteiros normalmente e retorna minimo quando maximo < minimo', () {
      expect(clampInteiroSeguro(2, 0, 5), equals(2));
      expect(clampInteiroSeguro(-3, 0, 5), equals(0));
      expect(clampInteiroSeguro(9, 0, 5), equals(5));
      expect(clampInteiroSeguro(0, 0, -1), equals(0));
      expect(4.clampInteiroSeguro(10, 2), equals(10));
    });
  });

  group('dispararSemAguardar e AppLogger.supervisionar', () {
    late MockAppLogger mockLogger;

    setUp(() {
      mockLogger = MockAppLogger();
      AppLogger.instance = mockLogger;
    });

    tearDown(AppLogger.resetForTesting);

    test('dispararSemAguardar conclui silenciosamente em sucesso e encaminha erro com StackTrace em falha', () async {
      Object? erroCapturado;
      StackTrace? trilhaCapturada;

      dispararSemAguardar(
        Future<int>.value(42),
        aoCapturarErro: (e, st) {
          erroCapturado = e;
          trilhaCapturada = st;
        },
      );
      await Future<void>.delayed(Duration.zero);
      expect(erroCapturado, isNull);

      final completerErro = Completer<void>();
      dispararSemAguardar(
        Future<void>.error(StateError('falha bg'), StackTrace.fromString('linha_bg:12')),
        aoCapturarErro: (e, st) {
          erroCapturado = e;
          trilhaCapturada = st;
          completerErro.complete();
        },
      );
      await completerErro.future;

      expect(erroCapturado, isA<StateError>());
      expect(trilhaCapturada.toString(), contains('linha_bg:12'));
    });

    test('AppLogger.supervisionar diferencia logError padrão de logFalhaSyncOuDownload quando classificarRede é true', () async {
      AppLogger.instance.supervisionar(
        Future<void>.error(StateError('erro disco local')),
        'Falha ao hidratar cache',
      );
      AppLogger.instance.supervisionar(
        Future<void>.error(const SocketException('Sem rede')),
        'Falha ao sincronizar em background',
        classificarRede: true,
      );
      AppLogger.instance.supervisionar(
        Future<void>.error(const FormatException('Payload inválido')),
        'Falha de contrato em background',
        classificarRede: true,
      );

      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(mockLogger.recordedWarnings, hasLength(1));
      expect(
        mockLogger.recordedWarnings.single,
        contains('Falha ao sincronizar em background'),
      );
      expect(mockLogger.recordedErrors, hasLength(2));
      expect(
        mockLogger.recordedErrors[0]['contextMessage'],
        equals('Falha ao hidratar cache'),
      );
      expect(mockLogger.recordedErrors[0]['fatal'], isFalse);
      expect(
        mockLogger.recordedErrors[1]['contextMessage'],
        equals('Falha de contrato em background'),
      );
      expect(mockLogger.recordedErrors[1]['fatal'], isTrue);

      // Exercita também a implementação real de AppLogger.supervisionar
      AppLogger.resetForTesting();
      final motivosCapturados = <String>[];
      final avisosCapturados = <String>[];
      AppLogger.instance.debugModeOverride = false;
      AppLogger.instance.crashlyticsLogOverride = avisosCapturados.add;
      AppLogger.instance.crashlyticsOverride = (
        _,
        _, {
        reason,
        printDetails = false,
        fatal = false,
      }) async {
        if (reason != null) motivosCapturados.add('$reason:$fatal');
      };

      AppLogger.instance.supervisionar(
        Future<void>.error(StateError('erro real')),
        'Erro real supervisionado',
      );
      AppLogger.instance.supervisionar(
        Future<void>.error(const SocketException('offline real')),
        'Sync real offline',
        classificarRede: true,
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(motivosCapturados, equals(['Erro real supervisionado:false']));
      expect(avisosCapturados.single, contains('Sync real offline'));
    });
  });
}
