// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/autenticacao/autenticador_nativo.dart';
import 'autenticador_nativo_fake.dart';

void main() {
  group('AutenticadorNativoFake', () {
    test('registra parâmetros recebidos e delega aos geradores configurados', () async {
      final fake = AutenticadorNativoFake(
        geradorGoogle: (nonce) =>
            CredencialNativaOAuth(idToken: 'tok-g-$nonce', nonce: nonce),
        geradorApple: (nonce) =>
            CredencialNativaOAuth(idToken: 'tok-a-$nonce', nonce: nonce),
      );

      final credGoogle = await fake.solicitarCredencialGoogle(
        rawNonce: 'nonce-1',
        webClientId: 'web-id',
        iosClientId: 'ios-id',
      );
      final credApple = await fake.solicitarCredencialApple(rawNonce: 'nonce-2');

      expect(fake.ultimoRawNonceGoogle, 'nonce-1');
      expect(fake.ultimoWebClientIdGoogle, 'web-id');
      expect(fake.ultimoIosClientIdGoogle, 'ios-id');
      expect(fake.ultimoRawNonceApple, 'nonce-2');
      expect(credGoogle?.idToken, 'tok-g-nonce-1');
      expect(credApple?.idToken, 'tok-a-nonce-2');
    });

    test('fábrica jwtDeterministico gera id_token válido com nonce vinculado', () async {
      final fake = AutenticadorNativoFake.jwtDeterministico(
        sub: 'escalador-42',
        email: 'climb@aresta.cc',
      );

      final cred = await fake.solicitarCredencialGoogle(
        rawNonce: 'meu-nonce',
        webClientId: 'w',
        iosClientId: 'i',
      );

      expect(cred, isNotNull);
      expect(cred!.possuiIdToken, isTrue);
      expect(cred.idToken!.split('.'), hasLength(3));
      expect(cred.nonce, 'meu-nonce');
      expect(cred.email, 'climb@aresta.cc');
    });
  });
}
