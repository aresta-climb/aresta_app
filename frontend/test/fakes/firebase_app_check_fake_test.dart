// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter_test/flutter_test.dart';
import 'firebase_app_check_fake.dart';

void main() {
  group('FirebaseAppCheckFake', () {
    test('registra provedores configurados em activate quando sem erro', () async {
      final fake = FirebaseAppCheckFake();

      await fake.activate(
        providerAndroid: const AndroidPlayIntegrityProvider(),
        providerApple: const AppleAppAttestProvider(),
      );

      expect(fake.ultimoProviderAndroid, isA<AndroidPlayIntegrityProvider>());
      expect(fake.ultimoProviderApple, isA<AppleAppAttestProvider>());
    });

    test('lança erro determinístico configurado em activate', () async {
      final fake = FirebaseAppCheckFake(
        erroNoActivate: StateError('falha de ativação'),
      );

      await expectLater(
        fake.activate(providerAndroid: const AndroidDebugProvider()),
        throwsA(isA<StateError>()),
      );
    });

    test('retorna token configurado e contabiliza chamadas em getToken', () async {
      final fake = FirebaseAppCheckFake(tokenParaRetornar: 'jwt-123');

      final token = await fake.getToken(true);

      expect(token, 'jwt-123');
      expect(fake.ultimoForceRefresh, isTrue);
      expect(fake.totalChamadasGetToken, 1);
    });

    test('lança erro determinístico configurado em getToken', () async {
      final fake = FirebaseAppCheckFake(
        erroNoGetToken: Exception('App attestation failed'),
      );

      await expectLater(fake.getToken(false), throwsException);
      expect(fake.ultimoForceRefresh, isFalse);
      expect(fake.totalChamadasGetToken, 1);
    });

    test('delega para callback assíncrono aoObterToken quando configurado', () async {
      final fake = FirebaseAppCheckFake(
        aoObterToken: (forceRefresh) async =>
            forceRefresh == true ? 'token-forcado' : 'token-normal',
      );

      expect(await fake.getToken(false), 'token-normal');
      expect(await fake.getToken(true), 'token-forcado');
      expect(fake.totalChamadasGetToken, 2);
      expect(fake.ultimoForceRefresh, isTrue);
    });
  });
}
