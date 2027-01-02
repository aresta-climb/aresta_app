// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/avaliacao_loja/canal_avaliacao_loja.dart';
import 'package:frontend/services/firebase/app_logger.dart';

import '../../fakes/app_logger_fake.dart';
import '../../fakes/canal_avaliacao_loja_fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const canal = MethodChannel(CanalAvaliacaoLojaMetodo.nomeCanal);
  late AppLoggerFake loggerFake;

  setUp(() {
    loggerFake = AppLoggerFake();
    AppLogger.instance = loggerFake;
    CanalAvaliacaoLojaMetodo.redefinirParaTestes();
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(canal, null);
    CanalAvaliacaoLojaMetodo.redefinirParaTestes();
    AppLogger.resetForTesting();
  });

  group('CanalAvaliacaoLojaMetodo', () {
    test('estaEmAmbienteTeste interpreta true, false, MissingPluginException e PlatformException', () async {
      final servico = CanalAvaliacaoLojaMetodo();

      // Sem handler -> MissingPluginException -> false sem logError
      expect(await servico.estaEmAmbienteTeste(), isFalse);
      expect(loggerFake.recordedErrors, isEmpty);

      // Handler retornando true
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(canal, (chamada) async {
            if (chamada.method == 'estaEmAmbienteTeste') return true;
            return null;
          });
      expect(await servico.estaEmAmbienteTeste(), isTrue);

      // Handler retornando false
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(canal, (chamada) async => false);
      expect(await servico.estaEmAmbienteTeste(), isFalse);

      // Handler lançando PlatformException -> reporta ao Sentry e retorna false
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(canal, (chamada) async {
            throw PlatformException(code: 'ERRO_TESTE', message: 'falha');
          });
      expect(await servico.estaEmAmbienteTeste(), isFalse);
      expect(loggerFake.recordedErrors, hasLength(1));
    });

    test('solicitarAvaliacaoNativa interpreta solicitado, indisponivel, erro e respostas nulas/desconhecidas', () async {
      final servico = CanalAvaliacaoLojaMetodo();

      // Sem handler -> MissingPluginException -> indisponivel (canal_nao_registrado)
      final semPlugin = await servico.solicitarAvaliacaoNativa();
      expect(semPlugin.status, StatusAvaliacaoLojaNativa.indisponivel);
      expect(semPlugin.codigoErro, 'canal_nao_registrado');

      // Status solicitado
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(canal, (chamada) async {
            expect(chamada.method, 'solicitarAvaliacaoNativa');
            return <String, Object?>{'status': 'solicitado'};
          });
      final solicitado = await servico.solicitarAvaliacaoNativa();
      expect(solicitado.status, StatusAvaliacaoLojaNativa.solicitado);
      expect(solicitado.codigoErro, isNull);

      // Status indisponivel
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(canal, (_) async {
            return <String, Object?>{
              'status': 'indisponivel',
              'codigoErro': 'play_store_indisponivel',
              'mensagemErro': 'Google Play ausente',
            };
          });
      final indisponivel = await servico.solicitarAvaliacaoNativa();
      expect(indisponivel.status, StatusAvaliacaoLojaNativa.indisponivel);
      expect(indisponivel.codigoErro, 'play_store_indisponivel');
      expect(indisponivel.mensagemErro, 'Google Play ausente');

      // Status erro explícito
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(canal, (_) async {
            return <String, Object?>{
              'status': 'erro',
              'codigoErro': 'INTERNAL_ERROR',
              'mensagemErro': 'Falha interna',
            };
          });
      final erroExplicito = await servico.solicitarAvaliacaoNativa();
      expect(erroExplicito.status, StatusAvaliacaoLojaNativa.erro);
      expect(erroExplicito.codigoErro, 'INTERNAL_ERROR');
      expect(erroExplicito.mensagemErro, 'Falha interna');

      // Mapa nulo ou status desconhecido -> erro explícito (Fail-Fast)
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(canal, (_) async => null);
      final nulo = await servico.solicitarAvaliacaoNativa();
      expect(nulo.status, StatusAvaliacaoLojaNativa.erro);
      expect(nulo.codigoErro, 'resposta_nula');

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(canal, (_) async => {'status': 'inesperado'});
      final desconhecido = await servico.solicitarAvaliacaoNativa();
      expect(desconhecido.status, StatusAvaliacaoLojaNativa.erro);
      expect(desconhecido.codigoErro, 'status_desconhecido');

      // PlatformException -> erro explícito
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(canal, (_) async {
            throw PlatformException(code: 'REVIEW_FAIL', message: 'crash nativo');
          });
      final platformErro = await servico.solicitarAvaliacaoNativa();
      expect(platformErro.status, StatusAvaliacaoLojaNativa.erro);
      expect(platformErro.codigoErro, 'REVIEW_FAIL');
      expect(platformErro.mensagemErro, 'crash nativo');
    });

    test('permite substituir e redefinir a instância compartilhada para testes', () {
      expect(CanalAvaliacaoLojaMetodo.instancia, isA<CanalAvaliacaoLojaMetodo>());
      final fake = CanalAvaliacaoLojaFake();
      CanalAvaliacaoLojaMetodo.instancia = fake;
      expect(CanalAvaliacaoLojaMetodo.instancia, same(fake));
      CanalAvaliacaoLojaMetodo.redefinirParaTestes();
      expect(CanalAvaliacaoLojaMetodo.instancia, isA<CanalAvaliacaoLojaMetodo>());
    });
  });
}
