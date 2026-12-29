// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'shared_preferences_platform_fake.dart';

void main() {
  group('SharedPreferencesPlatformFake', () {
    test('persiste, lê, remove e limpa chaves em memória com contagem determinística', () async {
      SharedPreferences.setMockInitialValues({});
      final fake = SharedPreferencesPlatformFake({'chave_ini': 'valor_ini'});
      SharedPreferencesStorePlatform.instance = fake;

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('chave_ini'), 'valor_ini');
      expect(fake.totalLeituras, greaterThanOrEqualTo(1));

      await prefs.setString('nova', 'abc');
      expect(fake.totalGravacoes, 1);
      expect((await fake.getAll())['flutter.nova'], 'abc');

      await prefs.remove('nova');
      expect((await fake.getAll()).containsKey('flutter.nova'), isFalse);

      await prefs.clear();
      expect(await fake.getAll(), isEmpty);
    });

    test('propaga erros determinísticos em leitura, gravação e remoção', () async {
      final fake = SharedPreferencesPlatformFake()
        ..erroAoLer = StateError('erro ler')
        ..erroAoGravar = StateError('erro gravar')
        ..erroAoRemover = StateError('erro remover');

      await expectLater(fake.getAll(), throwsStateError);
      await expectLater(fake.setValue('String', 'flutter.k', 'v'), throwsStateError);
      await expectLater(fake.remove('flutter.k'), throwsStateError);
      await expectLater(fake.clear(), throwsStateError);
    });
  });
}
