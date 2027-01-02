// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter_test/flutter_test.dart';
import 'firebase_remote_config_fake.dart';

void main() {
  group('FirebaseRemoteConfigFake', () {
    test('armazena defaults, aplica sobrescritas remotas e registra fetchAndActivate', () async {
      final fake = FirebaseRemoteConfigFake();
      await fake.setDefaults({
        'flag': false,
        'versao': 1,
        'peso': 1.5,
        'url': 'https://padrao.arestaclimb.com',
      });
      await fake.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 10),
          minimumFetchInterval: const Duration(hours: 12),
        ),
      );

      expect(fake.getBool('flag'), isFalse);
      expect(fake.getInt('versao'), 1);
      expect(fake.getDouble('peso'), 1.5);
      expect(fake.getString('url'), 'https://padrao.arestaclimb.com');
      expect(fake.getValue('flag').source, ValueSource.valueDefault);
      expect(fake.getValue('flag').asBool(), isFalse);
      expect(fake.getValue('versao').asInt(), 1);
      expect(fake.getValue('peso').asDouble(), 1.5);
      expect(fake.getValue('url').asString(), 'https://padrao.arestaclimb.com');
      expect(fake.getValue('ausente').source, ValueSource.valueStatic);
      expect(fake.getValue('ausente').asBool(), isFalse);
      expect(fake.getValue('ausente').asInt(), 0);
      expect(fake.getBool('ausente'), isFalse);
      expect(fake.getInt('ausente'), 0);
      expect(fake.getDouble('ausente'), 0.0);
      expect(fake.getString('ausente'), '');

      fake.valoresRemotos['flag'] = true;
      fake.valoresRemotos['versao'] = 9;
      fake.valoresRemotos['url'] = 'https://remoto.arestaclimb.com';

      expect(await fake.fetchAndActivate(), isTrue);
      expect(fake.chamadasFetchAndActivate, 1);
      expect(fake.configuracoesAplicadas?.minimumFetchInterval, const Duration(hours: 12));
      expect(fake.getValue('flag').source, ValueSource.valueRemote);
      expect(fake.getValue('flag').asBool(), isTrue);
      expect(fake.getValue('versao').asInt(), 9);
      expect(fake.getBool('flag'), isTrue);
      expect(fake.getInt('versao'), 9);
      expect(fake.getString('url'), 'https://remoto.arestaclimb.com');
    });

    test('executa callback customizado em fetchAndActivate e lança erroNasLeituras quando configurado', () async {
      final fake = FirebaseRemoteConfigFake()
        ..aoBuscarEAtivar = () async => false;

      expect(await fake.fetchAndActivate(), isFalse);

      fake.erroNasLeituras = Exception('erro_leitura');
      expect(() => fake.getBool('a'), throwsException);
      expect(() => fake.getInt('a'), throwsException);
      expect(() => fake.getDouble('a'), throwsException);
      expect(() => fake.getString('a'), throwsException);
      expect(() => fake.getValue('a'), throwsException);
    });
  });
}
