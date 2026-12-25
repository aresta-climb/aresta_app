// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/test/test_flutter_secure_storage_platform.dart';
import 'package:flutter_secure_storage_platform_interface/flutter_secure_storage_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/autenticacao/armazenamento_seguro_sessao.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import '../../mocks/mock_app_logger.dart';

class _PlataformaCofreComFalha extends FlutterSecureStoragePlatform {
  @override
  Future<bool> containsKey({
    required String key,
    required Map<String, String> options,
  }) async => throw PlatformException(code: 'KEYSTORE_CORROMPIDO');

  @override
  Future<void> delete({
    required String key,
    required Map<String, String> options,
  }) async => throw PlatformException(code: 'KEYSTORE_FALHA_DELETE');

  @override
  Future<void> deleteAll({required Map<String, String> options}) async =>
      throw PlatformException(code: 'KEYSTORE_FALHA_CLEAR');

  @override
  Future<String?> read({
    required String key,
    required Map<String, String> options,
  }) async => throw PlatformException(code: 'KEYSTORE_FALHA_LEITURA');

  @override
  Future<Map<String, String>> readAll({
    required Map<String, String> options,
  }) async => throw PlatformException(code: 'KEYSTORE_FALHA_READALL');

  @override
  Future<void> write({
    required String key,
    required String value,
    required Map<String, String> options,
  }) async => throw PlatformException(code: 'KEYSTORE_FALHA_ESCRITA');
}

void main() {
  late FlutterSecureStoragePlatform plataformaOriginal;
  late Map<String, String> mapaEmMemoria;
  late MockAppLogger mockLogger;

  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    plataformaOriginal = FlutterSecureStoragePlatform.instance;
    mapaEmMemoria = <String, String>{};
    FlutterSecureStoragePlatform.instance = TestFlutterSecureStoragePlatform(
      mapaEmMemoria,
    );
    mockLogger = MockAppLogger();
    AppLogger.instance = mockLogger;
  });

  tearDown(() {
    FlutterSecureStoragePlatform.instance = plataformaOriginal;
    AppLogger.resetForTesting();
  });

  group('ArmazenamentoSeguroSessaoKeystore', () {
    test('degrada sem exceção quando canal nativo não está registrado (MissingPluginException)', () async {
      FlutterSecureStoragePlatform.instance = MethodChannelFlutterSecureStorage();
      const cofre = ArmazenamentoSeguroSessaoKeystore();
      expect((await cofre.lerTokens()).possuiTokens, isFalse);
      await cofre.salvarTokens(accessToken: 'jwt', refreshToken: 'rt');
      await cofre.limparTokens();
      expect(mockLogger.recordedErrors, isEmpty);
    });

    test('grava, higieniza espaços, lê e remove individualmente ou em lote access_token e refresh_token', () async {
      const cofre = ArmazenamentoSeguroSessaoKeystore();

      expect((await cofre.lerTokens()).possuiTokens, isFalse);
      expect(await cofre.lerTokens(), equals(const TokensSessao()));

      await cofre.salvarTokens(
        accessToken: '  jwt_acesso_1  ',
        refreshToken: '  rt_renovacao_1  ',
      );

      final lidos = await cofre.lerTokens();
      expect(lidos.possuiTokens, isTrue);
      expect(
        lidos,
        equals(
          const TokensSessao(
            accessToken: 'jwt_acesso_1',
            refreshToken: 'rt_renovacao_1',
          ),
        ),
      );
      expect(
        lidos.hashCode,
        equals(
          const TokensSessao(
            accessToken: 'jwt_acesso_1',
            refreshToken: 'rt_renovacao_1',
          ).hashCode,
        ),
      );
      expect(
        mapaEmMemoria[ArmazenamentoSeguroSessao.chaveAccessToken],
        equals('jwt_acesso_1'),
      );
      expect(
        mapaEmMemoria[ArmazenamentoSeguroSessao.chaveRefreshToken],
        equals('rt_renovacao_1'),
      );

      // Valores vazios ou nulos removem a chave correspondente
      await cofre.salvarTokens(accessToken: 'jwt_acesso_2', refreshToken: '   ');
      final parcial = await cofre.lerTokens();
      expect(parcial.accessToken, equals('jwt_acesso_2'));
      expect(parcial.refreshToken, isNull);
      expect(parcial.possuiTokens, isTrue);

      await cofre.salvarTokens(accessToken: null, refreshToken: 'rt_sozinho');
      final soRefresh = await cofre.lerTokens();
      expect(soRefresh.accessToken, isNull);
      expect(soRefresh.refreshToken, equals('rt_sozinho'));
      expect(soRefresh.possuiTokens, isTrue);

      await cofre.limparTokens();
      expect((await cofre.lerTokens()).possuiTokens, isFalse);
      expect(mapaEmMemoria, isEmpty);
    });

    test('captura PlatformException do Keystore/Keychain, reporta ao Sentry via AppLogger e degrada sessão para deslogada', () async {
      FlutterSecureStoragePlatform.instance = _PlataformaCofreComFalha();
      const cofre = ArmazenamentoSeguroSessaoKeystore();

      final tokens = await cofre.lerTokens();
      expect(tokens, equals(const TokensSessao()));
      expect(tokens.possuiTokens, isFalse);
      expect(mockLogger.recordedErrors, hasLength(1));

      await cofre.salvarTokens(accessToken: 'jwt', refreshToken: 'rt');
      expect(mockLogger.recordedErrors, hasLength(2));

      await cofre.limparTokens();
      expect(mockLogger.recordedErrors, hasLength(3));
    });
  });
}
