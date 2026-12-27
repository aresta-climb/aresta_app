// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'app_links_platform_fake.dart';

void main() {
  group('AppLinksPlatformFake', () {
    test('expõe link inicial e propaga emissões nos fluxos de Uri e String', () async {
      final fake = AppLinksPlatformFake()
        ..initialLink = Uri.parse('https://aresta.cc/p/cipo');
      addTearDown(fake.dispose);

      expect(await fake.getInitialLink(), Uri.parse('https://aresta.cc/p/cipo'));
      expect(await fake.getInitialLinkString(), 'https://aresta.cc/p/cipo');
      expect(await fake.getLatestLink(), Uri.parse('https://aresta.cc/p/cipo'));
      expect(await fake.getLatestLinkString(), 'https://aresta.cc/p/cipo');

      final urisRecebidas = <Uri>[];
      final textosRecebidos = <String>[];
      final subUri = fake.uriLinkStream.listen(urisRecebidas.add);
      final subTxt = fake.stringLinkStream.listen(textosRecebidos.add);
      addTearDown(subUri.cancel);
      addTearDown(subTxt.cancel);

      final destino = Uri.parse('https://aresta.cc/v/via123');
      fake.uriStreamController.add(destino);
      await Future<void>.delayed(Duration.zero);

      expect(urisRecebidas, [destino]);
      expect(textosRecebidos, ['https://aresta.cc/v/via123']);

      fake.erroLinkInicial = StateError('canal_indisponivel');
      await expectLater(fake.getInitialLink(), throwsA(isA<StateError>()));
      await expectLater(fake.getInitialLinkString(), throwsA(isA<StateError>()));

      fake.erroAoObterStream = StateError('stream_indisponivel');
      expect(() => fake.uriLinkStream, throwsA(isA<StateError>()));
      expect(() => fake.stringLinkStream, throwsA(isA<StateError>()));

      fake.resetar();
      expect(await fake.getInitialLink(), isNull);
      expect(fake.uriLinkStream, isA<Stream<Uri>>());
    });
  });
}
