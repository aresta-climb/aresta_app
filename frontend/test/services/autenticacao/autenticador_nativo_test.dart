// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/autenticacao/autenticador_nativo.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const canal = MethodChannel(AutenticadorNativoCanal.nomeCanal);

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(canal, null);
    AutenticadorNativoCanal.redefinirParaTestes();
  });

  group('AutenticadorNativoCanal', () {
    test('gerencia singleton configurável, redefinição para testes e Client IDs padrão do projeto 737982062809', () {
      final padrao = AutenticadorNativoCanal.instancia;
      final customizado = AutenticadorNativoCanal();

      expect(
        AutenticadorNativoCanal.idClienteWebGooglePadrao,
        startsWith('737982062809-8tsnq2eb'),
      );
      expect(
        AutenticadorNativoCanal.idClienteIosGooglePadrao,
        startsWith('737982062809-ctpcrb4v'),
      );

      AutenticadorNativoCanal.instancia = customizado;
      expect(identical(AutenticadorNativoCanal.instancia, customizado), isTrue);

      AutenticadorNativoCanal.redefinirParaTestes();
      expect(identical(AutenticadorNativoCanal.instancia, customizado), isFalse);
      expect(padrao, isA<AutenticadorNativo>());
    });

    test('solicitarCredencialGoogle envia rawNonce, webClientId e iosClientId e retorna idToken com nonce preservado', () async {
      MethodCall? chamadaRecebida;
      var incluirNonceNaResposta = true;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(canal, (call) async {
            chamadaRecebida = call;
            return <String, dynamic>{
              'idToken': 'jwt-google-nativo-123',
              if (incluirNonceNaResposta) 'nonce': 'nonce-google-canal',
              'email': 'eduardo@aresta.com',
              'nomeExibicao': 'Eduardo Utsch',
              'fotoUrl': 'https://lh3.googleusercontent.com/a/eduardo.jpg',
              'cancelado': false,
            };
          });

      final autenticador = AutenticadorNativoCanal();
      final credencial = await autenticador.solicitarCredencialGoogle(
        rawNonce: 'nonce-solicitado-1',
        webClientId: 'client-id-web.apps.googleusercontent.com',
        iosClientId: 'client-id-ios.apps.googleusercontent.com',
      );

      expect(chamadaRecebida?.method, equals('solicitarIdTokenGoogle'));
      expect(
        chamadaRecebida?.arguments,
        equals({
          'rawNonce': 'nonce-solicitado-1',
          'webClientId': 'client-id-web.apps.googleusercontent.com',
          'iosClientId': 'client-id-ios.apps.googleusercontent.com',
        }),
      );
      expect(credencial, isNotNull);
      expect(credencial!.possuiIdToken, isTrue);
      expect(credencial.idToken, equals('jwt-google-nativo-123'));
      expect(credencial.nonce, equals('nonce-google-canal'));
      expect(credencial.email, equals('eduardo@aresta.com'));
      expect(credencial.nomeExibicao, equals('Eduardo Utsch'));
      expect(
        credencial.fotoUrl,
        equals('https://lh3.googleusercontent.com/a/eduardo.jpg'),
      );
      expect(credencial.semCredencialDispositivo, isFalse);
      expect(credencial.cancelado, isFalse);

      // Se a camada nativa omitir nonce no mapa, preserva o rawNonce solicitado
      incluirNonceNaResposta = false;
      final credencialFallbackNonce = await autenticador.solicitarCredencialGoogle(
        rawNonce: 'nonce-solicitado-2',
        webClientId: 'client-id-web.apps.googleusercontent.com',
        iosClientId: 'client-id-ios.apps.googleusercontent.com',
      );
      expect(credencialFallbackNonce?.nonce, equals('nonce-solicitado-2'));
    });

    test('solicitarCredencialApple envia rawNonce e interpreta sucesso ou cancelamento voluntário', () async {
      MethodCall? chamadaApple;
      var retornarCancelado = false;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(canal, (call) async {
            chamadaApple = call;
            if (call.method == 'solicitarIdTokenApple') {
              if (retornarCancelado) {
                return <String, dynamic>{'cancelado': true};
              }
              return <String, dynamic>{
                'idToken': 'jwt-apple-nativo-456',
                'nonce': 'nonce-bruto-123',
                'nomeExibicao': 'Escalador iOS',
                'cancelado': false,
              };
            }
            return null;
          });

      final autenticador = AutenticadorNativoCanal();
      final credencialSucesso = await autenticador.solicitarCredencialApple(
        rawNonce: 'nonce-bruto-123',
      );
      expect(chamadaApple?.arguments, equals({'rawNonce': 'nonce-bruto-123'}));
      expect(credencialSucesso, isNotNull);
      expect(credencialSucesso!.possuiIdToken, isTrue);
      expect(credencialSucesso.idToken, equals('jwt-apple-nativo-456'));
      expect(credencialSucesso.nonce, equals('nonce-bruto-123'));
      expect(credencialSucesso.nomeExibicao, equals('Escalador iOS'));
      expect(credencialSucesso.cancelado, isFalse);

      retornarCancelado = true;
      final credencialCancelada = await autenticador.solicitarCredencialApple(
        rawNonce: 'nonce-bruto-123',
      );
      expect(credencialCancelada, isNotNull);
      expect(credencialCancelada!.possuiIdToken, isFalse);
      expect(credencialCancelada.cancelado, isTrue);
    });

    test('interpreta sem_credencial_dispositivo, erroCodigo/erroMensagem, PlatformException, resposta nula/vazia e MissingPluginException', () async {
      var modo = 'nulo';
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(canal, (call) async {
            switch (modo) {
              case 'nulo':
                return null;
              case 'vazio':
                return <String, dynamic>{'idToken': '   '};
              case 'sem_conta':
                return <String, dynamic>{
                  'erroCodigo': 'sem_credencial_dispositivo',
                  'erroMensagem': 'No credentials available',
                };
              case 'sem_conta_por_mensagem':
                return <String, dynamic>{
                  'erroMensagem': 'Cannot find credential: No credentials available',
                };
              case 'apenas_codigo':
                return <String, dynamic>{
                  'erroCodigo': 'GetCredentialProviderConfigurationException',
                };
              case 'platform_exception':
                throw PlatformException(
                  code: 'FALHA_CREDENTIAL_MANAGER',
                  message: 'Play Services desatualizado',
                );
              case 'platform_exception_sem_msg':
                throw PlatformException(code: 'CODIGO_PURO');
              default:
                throw MissingPluginException('Canal não registrado');
            }
          });

      final autenticador = AutenticadorNativoCanal();
      expect(
        await autenticador.solicitarCredencialGoogle(
          rawNonce: 'n',
          webClientId: 'w',
          iosClientId: 'i',
        ),
        isNull,
      );

      modo = 'vazio';
      expect(
        await autenticador.solicitarCredencialGoogle(
          rawNonce: 'n',
          webClientId: 'w',
          iosClientId: 'i',
        ),
        isNull,
      );

      modo = 'sem_conta';
      final semConta = await autenticador.solicitarCredencialGoogle(
        rawNonce: 'n',
        webClientId: 'w',
        iosClientId: 'i',
      );
      expect(semConta?.semCredencialDispositivo, isTrue);
      expect(semConta?.codigoErroNativo, equals('sem_credencial_dispositivo'));
      expect(
        semConta?.erroNativo,
        equals('sem_credencial_dispositivo: No credentials available'),
      );

      modo = 'sem_conta_por_mensagem';
      final semContaMsg = await autenticador.solicitarCredencialGoogle(
        rawNonce: 'n',
        webClientId: 'w',
        iosClientId: 'i',
      );
      expect(semContaMsg?.semCredencialDispositivo, isTrue);
      expect(semContaMsg?.codigoErroNativo, isNull);

      modo = 'apenas_codigo';
      final apenasCodigo = await autenticador.solicitarCredencialApple(
        rawNonce: 'n',
      );
      expect(apenasCodigo?.semCredencialDispositivo, isFalse);
      expect(
        apenasCodigo?.erroNativo,
        equals('GetCredentialProviderConfigurationException'),
      );

      modo = 'platform_exception';
      final comErroPlatGoogle = await autenticador.solicitarCredencialGoogle(
        rawNonce: 'n',
        webClientId: 'w',
        iosClientId: 'i',
      );
      expect(comErroPlatGoogle?.codigoErroNativo, equals('FALHA_CREDENTIAL_MANAGER'));
      expect(comErroPlatGoogle?.erroNativo, contains('Play Services desatualizado'));

      modo = 'platform_exception_sem_msg';
      final comErroPlatApple = await autenticador.solicitarCredencialApple(
        rawNonce: 'n',
      );
      expect(comErroPlatApple?.erroNativo, equals('CODIGO_PURO'));

      modo = 'missing';
      expect(
        await autenticador.solicitarCredencialGoogle(
          rawNonce: 'n',
          webClientId: 'w',
          iosClientId: 'i',
        ),
        isNull,
      );
      expect(
        await autenticador.solicitarCredencialApple(rawNonce: 'n'),
        isNull,
      );
    });
  });
}
