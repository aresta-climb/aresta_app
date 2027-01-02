// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/autenticacao/armazenamento_seguro_sessao.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'app_logger_fake.dart';
import 'armazenamento_seguro_sessao_fake.dart';

void main() {
  late AppLoggerFake loggerFake;

  setUp(() {
    loggerFake = AppLoggerFake();
    AppLogger.instance = loggerFake;
  });

  tearDown(AppLogger.resetForTesting);

  group('ArmazenamentoSeguroSessaoFake', () {
    test('cumpre o contrato de leitura, escrita, remoção seletiva e limpeza completa em memória', () async {
      final fake = ArmazenamentoSeguroSessaoFake(
        accessTokenInicial: 'jwt_ini',
        refreshTokenInicial: 'rt_ini',
      );

      expect(
        await fake.lerTokens(),
        equals(
          const TokensSessao(
            accessToken: 'jwt_ini',
            refreshToken: 'rt_ini',
          ),
        ),
      );
      expect(fake.operacoesEscrita, equals(0));

      await fake.salvarTokens(accessToken: '  jwt_novo ', refreshToken: null);
      expect(fake.operacoesEscrita, equals(1));
      expect(
        await fake.lerTokens(),
        equals(const TokensSessao(accessToken: 'jwt_novo')),
      );
      expect(
        fake.dadosPersistidos[ArmazenamentoSeguroSessao.chaveAccessToken],
        equals('jwt_novo'),
      );
      expect(
        fake.dadosPersistidos.containsKey(
          ArmazenamentoSeguroSessao.chaveRefreshToken,
        ),
        isFalse,
      );

      await fake.limparTokens();
      expect(fake.operacoesLimpeza, equals(1));
      expect((await fake.lerTokens()).possuiTokens, isFalse);
      expect(fake.dadosPersistidos, isEmpty);
    });

    test('simula falhas determinísticas de I/O de Keystore reportando ao AppLogger exatamente como a implementação real', () async {
      final fake = ArmazenamentoSeguroSessaoFake(
        accessTokenInicial: 'jwt_ini',
        falharNaLeitura: true,
        falharNaEscrita: true,
        falharNaLimpeza: true,
      );

      final lidoSobFalha = await fake.lerTokens();
      expect(lidoSobFalha.possuiTokens, isFalse);
      expect(loggerFake.recordedErrors, hasLength(1));

      await fake.salvarTokens(accessToken: 'jwt_2', refreshToken: 'rt_2');
      expect(loggerFake.recordedErrors, hasLength(2));

      await fake.limparTokens();
      expect(loggerFake.recordedErrors, hasLength(3));
    });

    test('aguarda gancho determinístico aoAntesDeSalvarTokens antes de persistir ou limpar tokens', () async {
      final portao = Completer<void>();
      final fake = ArmazenamentoSeguroSessaoFake(
        accessTokenInicial: 'jwt_ini',
        aoAntesDeSalvarTokens: ({accessToken, refreshToken}) => portao.future,
      );

      final salvando = fake.salvarTokens(accessToken: null, refreshToken: null);
      expect(fake.operacoesEscrita, equals(1));
      expect((await fake.lerTokens()).accessToken, equals('jwt_ini'));

      portao.complete();
      await salvando;
      expect((await fake.lerTokens()).possuiTokens, isFalse);
    });
  });
}
