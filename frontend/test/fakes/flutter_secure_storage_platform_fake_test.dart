// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'flutter_secure_storage_platform_fake.dart';

void main() {
  group('FlutterSecureStoragePlatformFake', () {
    test('grava, lê, lista e remove chaves em memória', () async {
      final fake = FlutterSecureStoragePlatformFake();
      const opts = <String, String>{};

      expect(await fake.containsKey(key: 'token', options: opts), isFalse);
      await fake.write(key: 'token', value: 'jwt-1', options: opts);
      expect(await fake.containsKey(key: 'token', options: opts), isTrue);
      expect(await fake.read(key: 'token', options: opts), 'jwt-1');
      expect(await fake.readAll(options: opts), {'token': 'jwt-1'});

      await fake.delete(key: 'token', options: opts);
      expect(await fake.read(key: 'token', options: opts), isNull);

      await fake.write(key: 'a', value: '1', options: opts);
      await fake.deleteAll(options: opts);
      expect(await fake.readAll(options: opts), isEmpty);
    });

    test('propaga exceções determinísticas configuradas por operação', () async {
      const opts = <String, String>{};
      final fake = FlutterSecureStoragePlatformFake(
        erroContainsKey: PlatformException(code: 'E_CONTAINS'),
        erroRead: PlatformException(code: 'E_READ'),
        erroReadAll: PlatformException(code: 'E_READALL'),
        erroWrite: PlatformException(code: 'E_WRITE'),
        erroDelete: PlatformException(code: 'E_DELETE'),
        erroDeleteAll: PlatformException(code: 'E_DELETEALL'),
      );

      await expectLater(
        fake.containsKey(key: 'k', options: opts),
        throwsA(isA<PlatformException>()),
      );
      await expectLater(
        fake.read(key: 'k', options: opts),
        throwsA(isA<PlatformException>()),
      );
      await expectLater(
        fake.readAll(options: opts),
        throwsA(isA<PlatformException>()),
      );
      await expectLater(
        fake.write(key: 'k', value: 'v', options: opts),
        throwsA(isA<PlatformException>()),
      );
      await expectLater(
        fake.delete(key: 'k', options: opts),
        throwsA(isA<PlatformException>()),
      );
      await expectLater(
        fake.deleteAll(options: opts),
        throwsA(isA<PlatformException>()),
      );
    });
  });
}
