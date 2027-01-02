// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/constants/constantes_rede.dart';
import 'package:frontend/services/avaliacao_loja/resolvedor_url_loja.dart';
import 'package:frontend/services/firebase/remote_config.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import '../../fakes/app_logger_fake.dart';
import '../../fakes/firebase_remote_config_fake.dart';

void main() {
  group('RemoteConfigService Initialize', () {
    late RemoteConfigService service;
    late FirebaseRemoteConfigFake remoteConfigFake;

    setUp(() {
      remoteConfigFake = FirebaseRemoteConfigFake();
      service = RemoteConfigService.instance;
      service.debugRemoteConfig = remoteConfigFake;
      service.clearInitFuture();
    });

    test(
      'initialize deve configurar defaults e rodar fetch sem bloquear o chamador, notificando ouvintes ao concluir',
      () async {
        bool notified = false;
        service.addListener(() {
          notified = true;
        });

        await service.initialize();

        // 1. setDefaults chamado com chave da comunidade do WhatsApp
        expect(remoteConfigFake.padroesConfigurados.isNotEmpty, isTrue);
        expect(
          remoteConfigFake.padroesConfigurados['whatsapp_community_url'],
          NetworkConstants.kDefaultWhatsappCommunityUrl,
        );
        expect(
          remoteConfigFake.padroesConfigurados['store_url_ios'],
          ResolvedorUrlLoja.urlAppStoreIosPadrao,
        );
        expect(
          remoteConfigFake.padroesConfigurados['avaliacao_loja_ativa'],
          isTrue,
        );
        expect(
          remoteConfigFake.padroesConfigurados['avaliacao_loja_cooldown_dias'],
          120,
        );

        // 2. setConfigSettings chamado com intervalo saudável de cache (12 horas)
        final settings = remoteConfigFake.configuracoesAplicadas;
        expect(settings, isNotNull);
        expect(settings!.minimumFetchInterval, const Duration(hours: 12));
        expect(settings.fetchTimeout, const Duration(seconds: 10));

        // 3. fetchAndActivate chamado
        expect(remoteConfigFake.chamadasFetchAndActivate, 1);

        // 4. Ouvintes notificados
        expect(notified, isTrue);
      },
    );

    test('initialize deve capturar erros transitórios de rede e registrar como logAviso', () async {
      final mockLogger = AppLoggerFake();
      AppLogger.instance = mockLogger;

      remoteConfigFake.aoBuscarEAtivar = () async {
        throw Exception('Simulated network timeout');
      };

      await expectLater(service.initialize(), completes);

      expect(mockLogger.recordedWarnings, isNotEmpty);
      expect(mockLogger.recordedWarnings.first, contains('offline/timeout'));
      expect(mockLogger.recordedErrors, isEmpty);
    });

    test(
      'initialize deve tratar falha do Firebase Installations offline como logAviso e limpar _initFuture para permitir nova tentativa',
      () async {
        final mockLogger = AppLoggerFake();
        AppLogger.instance = mockLogger;

        var tentativas = 0;
        remoteConfigFake.aoBuscarEAtivar = () async {
          tentativas++;
          if (tentativas == 1) {
            throw FirebaseException(
              plugin: 'firebase_remote_config',
              code: 'internal',
              message: 'Firebase Installations failed to get installation auth token for fetch.',
            );
          }
          return true;
        };

        // 1ª chamada falha por estar offline
        await expectLater(service.initialize(), completes);
        expect(mockLogger.recordedWarnings, hasLength(1));
        expect(
          mockLogger.recordedWarnings.first,
          contains('Firebase Installations failed to get installation auth token'),
        );
        expect(mockLogger.recordedErrors, isEmpty);

        // 2ª chamada (sem clearInitFuture manual) deve executar novamente porque _initFuture foi limpo na falha transitória
        await expectLater(service.initialize(), completes);
        expect(tentativas, 2);
      },
    );

    test('initialize deve registrar erros inesperados de configuração via logError', () async {
      final mockLogger = AppLoggerFake();
      AppLogger.instance = mockLogger;

      remoteConfigFake.aoBuscarEAtivar = () async {
        throw const FormatException('Configurações inválidas');
      };

      await expectLater(service.initialize(), completes);

      expect(mockLogger.recordedErrors, isNotEmpty);
      expect(mockLogger.recordedErrors.first['contextMessage'], contains('Erro inesperado ao buscar configurações'));
      expect(mockLogger.recordedErrors.first['stackTrace'], isNotNull);
    });
  });

  group('Feature Flags Getters', () {
    late FirebaseRemoteConfigFake remoteConfigFake;

    setUp(() {
      remoteConfigFake = FirebaseRemoteConfigFake();
      RemoteConfigService.instance.debugRemoteConfig = remoteConfigFake;
    });

    test('Acessar recommendedVersion retorna valor configurado no Remote Config', () {
      remoteConfigFake.valoresRemotos['recommended_version'] = 42;
      expect(RemoteConfigService.instance.recommendedVersion, 42);
    });

    test('Acessar softMinVersion retorna valor configurado no Remote Config', () {
      remoteConfigFake.valoresRemotos['soft_min_version'] = 15;
      expect(RemoteConfigService.instance.softMinVersion, 15);
    });

    test('Acessar hardMinVersion retorna valor configurado no Remote Config', () {
      remoteConfigFake.valoresRemotos['hard_min_version'] = 20;
      expect(RemoteConfigService.instance.hardMinVersion, 20);
    });

    test('Acessar storeUrlIos valida domínios Apple HTTPS autorizados, mantém padrão oficial sem erro em vazio e reporta URL inválida ao Sentry', () {
      final mockLogger = AppLoggerFake();
      AppLogger.instance = mockLogger;
      addTearDown(AppLogger.resetForTesting);

      // Ausente ou vazia -> padrão canônico sem erro no Sentry
      expect(
        RemoteConfigService.instance.storeUrlIos,
        ResolvedorUrlLoja.urlAppStoreIosPadrao,
      );
      remoteConfigFake.valoresRemotos['store_url_ios'] = '   ';
      expect(
        RemoteConfigService.instance.storeUrlIos,
        ResolvedorUrlLoja.urlAppStoreIosPadrao,
      );
      expect(mockLogger.recordedErrors, isEmpty);

      // Domínio Apple autorizado -> aceito
      remoteConfigFake.valoresRemotos['store_url_ios'] =
          'https://testflight.apple.com/join/abc123';
      expect(
        RemoteConfigService.instance.storeUrlIos,
        'https://testflight.apple.com/join/abc123',
      );
      expect(mockLogger.recordedErrors, isEmpty);

      // Host externo não autorizado -> rejeitado com reporte ao Sentry
      remoteConfigFake.valoresRemotos['store_url_ios'] =
          'https://custom.app.store/aresta';
      expect(
        RemoteConfigService.instance.storeUrlIos,
        ResolvedorUrlLoja.urlAppStoreIosPadrao,
      );
      expect(mockLogger.recordedErrors, hasLength(1));
    });

    test('Parâmetros de avaliação nas lojas usam padrões offline seguros, respeitam false remoto, rejeitam <= 0 com logAviso e limitam dias a 30', () {
      final mockLogger = AppLoggerFake();
      AppLogger.instance = mockLogger;
      addTearDown(AppLogger.resetForTesting);

      // Sem chaves configuradas (ValueSource.valueStatic) -> defaults canônicos
      expect(RemoteConfigService.instance.avaliacaoLojaAtiva, isTrue);
      expect(RemoteConfigService.instance.avaliacaoLojaMinDiasApp, 2);
      expect(RemoteConfigService.instance.avaliacaoLojaMinDiasCroqui, 3);
      expect(RemoteConfigService.instance.avaliacaoLojaMinCadenas, 2);
      expect(RemoteConfigService.instance.avaliacaoLojaCooldownDias, 120);
      expect(RemoteConfigService.instance.avaliacaoLojaCooldownAtritoDias, 14);
      expect(RemoteConfigService.instance.avaliacaoLojaSilencioManualDias, 365);
      expect(RemoteConfigService.instance.avaliacaoLojaBloquearMesmaVersao, isTrue);
      expect(mockLogger.recordedWarnings, isEmpty);
      expect(mockLogger.recordedErrors, isEmpty);

      // Sobrescritas remotas válidas (incluindo kill-switch false)
      remoteConfigFake.valoresRemotos['avaliacao_loja_ativa'] = false;
      remoteConfigFake.valoresRemotos['avaliacao_loja_min_dias_app'] = 5;
      remoteConfigFake.valoresRemotos['avaliacao_loja_min_dias_croqui'] = 45;
      remoteConfigFake.valoresRemotos['avaliacao_loja_min_cadenas'] = 4;
      remoteConfigFake.valoresRemotos['avaliacao_loja_cooldown_dias'] = 90;
      remoteConfigFake.valoresRemotos['avaliacao_loja_cooldown_atrito_dias'] = 21;
      remoteConfigFake.valoresRemotos['avaliacao_loja_silencio_manual_dias'] = 180;
      remoteConfigFake.valoresRemotos['avaliacao_loja_bloquear_mesma_versao'] = false;

      expect(RemoteConfigService.instance.avaliacaoLojaAtiva, isFalse);
      expect(RemoteConfigService.instance.avaliacaoLojaMinDiasApp, 5);
      expect(RemoteConfigService.instance.avaliacaoLojaMinDiasCroqui, 30);
      expect(RemoteConfigService.instance.avaliacaoLojaMinCadenas, 4);
      expect(RemoteConfigService.instance.avaliacaoLojaCooldownDias, 90);
      expect(RemoteConfigService.instance.avaliacaoLojaCooldownAtritoDias, 21);
      expect(RemoteConfigService.instance.avaliacaoLojaSilencioManualDias, 180);
      expect(RemoteConfigService.instance.avaliacaoLojaBloquearMesmaVersao, isFalse);

      // Valor <= 0 recai no padrão canônico com logAviso estruturado
      remoteConfigFake.valoresRemotos['avaliacao_loja_cooldown_dias'] = 0;
      remoteConfigFake.valoresRemotos['avaliacao_loja_min_dias_app'] = -3;
      expect(RemoteConfigService.instance.avaliacaoLojaCooldownDias, 120);
      expect(RemoteConfigService.instance.avaliacaoLojaMinDiasApp, 2);
      expect(mockLogger.recordedWarnings, isNotEmpty);
    });

    test('Acessar feedbackEdgeFunctionUrl valida https em domínios oficiais e rejeita hosts externos reportando ao Sentry', () {
      final mockLogger = AppLoggerFake();
      AppLogger.instance = mockLogger;
      addTearDown(AppLogger.resetForTesting);

      remoteConfigFake.valoresRemotos['feedback_edge_function_url'] =
          'https://remote.supabase.co/functions/v1/app-feedback';
      expect(
        RemoteConfigService.instance.feedbackEdgeFunctionUrl,
        'https://remote.supabase.co/functions/v1/app-feedback',
      );

      remoteConfigFake.valoresRemotos['feedback_edge_function_url'] =
          'https://feedback.arestaclimb.com/v1/app-feedback';
      expect(
        RemoteConfigService.instance.feedbackEdgeFunctionUrl,
        'https://feedback.arestaclimb.com/v1/app-feedback',
      );
      expect(mockLogger.recordedErrors, isEmpty);

      for (final urlMaliciosa in [
        'http://remote.supabase.co/functions/v1/app-feedback',
        'https://evil.example.com/functions/v1/app-feedback',
        'https://supabase.co/functions/v1/app-feedback',
        'https://usuario:senha@remote.supabase.co/functions/v1/app-feedback',
        '::url_invalida::',
      ]) {
        remoteConfigFake.valoresRemotos['feedback_edge_function_url'] = urlMaliciosa;
        expect(
          RemoteConfigService.instance.feedbackEdgeFunctionUrl,
          NetworkConstants.kDefaultFeedbackEdgeFunctionUrl,
        );
      }
      expect(mockLogger.recordedErrors.length, equals(5));
    });

    test('Acessar servingBaseUrl valida estritamente https em *.arestaclimb.com, normaliza barra final e rejeita domínios externos', () {
      final mockLogger = AppLoggerFake();
      AppLogger.instance = mockLogger;
      addTearDown(AppLogger.resetForTesting);

      remoteConfigFake.valoresRemotos['serving_base_url'] =
          'https://remote.serving.arestaclimb.com/';
      expect(
        RemoteConfigService.instance.servingBaseUrl,
        'https://remote.serving.arestaclimb.com',
      );

      remoteConfigFake.valoresRemotos['serving_base_url'] = 'https://arestaclimb.com';
      expect(
        RemoteConfigService.instance.servingBaseUrl,
        'https://arestaclimb.com',
      );
      expect(mockLogger.recordedErrors, isEmpty);

      for (final urlMaliciosa in [
        'http://serving.arestaclimb.com',
        'https://evil.example.com',
        'https://outro.supabase.co',
        'https://usuario:senha@serving.arestaclimb.com',
        '::url_invalida::',
      ]) {
        remoteConfigFake.valoresRemotos['serving_base_url'] = urlMaliciosa;
        expect(
          RemoteConfigService.instance.servingBaseUrl,
          NetworkConstants.kDefaultServingBaseUrl,
        );
      }
      expect(mockLogger.recordedErrors.length, equals(5));
    });

    test('Acessar whatsappCommunityUrl retorna valor configurado no Remote Config', () {
      remoteConfigFake.valoresRemotos['whatsapp_community_url'] =
          'https://chat.whatsapp.com/custom';
      expect(
        RemoteConfigService.instance.whatsappCommunityUrl,
        'https://chat.whatsapp.com/custom',
      );
    });

    test('Acessar supabaseUrl e supabaseAnonKey valida estritamente https em domínios *.supabase.co e *.arestaclimb.com rejeitando hosts externos', () {
      final mockLogger = AppLoggerFake();
      AppLogger.instance = mockLogger;
      addTearDown(AppLogger.resetForTesting);

      remoteConfigFake.valoresRemotos['supabase_url'] = 'https://custom.supabase.co';
      remoteConfigFake.valoresRemotos['supabase_anon_key'] =
          'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.anon';

      expect(
        RemoteConfigService.instance.supabaseUrl,
        'https://custom.supabase.co',
      );
      expect(
        RemoteConfigService.instance.supabaseAnonKey,
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.anon',
      );

      // Aceita também subdomínio oficial *.arestaclimb.com sob HTTPS
      remoteConfigFake.valoresRemotos['supabase_url'] = 'https://auth.arestaclimb.com';
      expect(
        RemoteConfigService.instance.supabaseUrl,
        'https://auth.arestaclimb.com',
      );
      expect(mockLogger.recordedErrors, isEmpty);

      // Rejeita HTTP inseguro ou domínio externo não autorizado reportando ao Sentry
      for (final urlMaliciosa in [
        'http://custom.supabase.co',
        'https://atacante.exemplo.com',
        'https://supabase.co',
        'https://usuario:senha@custom.supabase.co',
      ]) {
        remoteConfigFake.valoresRemotos['supabase_url'] = urlMaliciosa;
        remoteConfigFake.valoresRemotos['feedback_edge_function_url'] = '';
        expect(
          RemoteConfigService.instance.supabaseUrl,
          NetworkConstants.kDefaultSupabaseUrl,
        );
      }
      expect(mockLogger.recordedErrors.length, equals(4));

      remoteConfigFake.valoresRemotos['supabase_url'] = '   ';
      remoteConfigFake.valoresRemotos['feedback_edge_function_url'] =
          'https://projeto2.supabase.co/functions/v1/app-feedback';
      remoteConfigFake.valoresRemotos['supabase_anon_key'] = '   ';

      // Deriva automaticamente a URL base do Supabase a partir de feedback_edge_function_url autorizada
      expect(
        RemoteConfigService.instance.supabaseUrl,
        'https://projeto2.supabase.co',
      );
      expect(
        RemoteConfigService.instance.supabaseAnonKey,
        NetworkConstants.kDefaultSupabaseAnonKey,
      );

      // Rejeita feedback_edge_function_url com host externo ou URL malformada
      remoteConfigFake.valoresRemotos['feedback_edge_function_url'] =
          'https://phishing.evil.org/functions/v1/app-feedback';
      expect(
        RemoteConfigService.instance.supabaseUrl,
        NetworkConstants.kDefaultSupabaseUrl,
      );
      expect(mockLogger.recordedErrors.length, equals(5));

      remoteConfigFake.valoresRemotos['feedback_edge_function_url'] = '::url_invalida::';
      expect(
        RemoteConfigService.instance.supabaseUrl,
        NetworkConstants.kDefaultSupabaseUrl,
      );
      expect(mockLogger.recordedErrors.length, equals(6));
    });

    test('Acessar officialServerUrl combina servingBaseUrl com a versão de dados', () {
      remoteConfigFake.valoresRemotos['serving_base_url'] =
          'https://remote.serving.arestaclimb.com';
      expect(
        RemoteConfigService.instance.officialServerUrl,
        'https://remote.serving.arestaclimb.com/v${NetworkConstants.kDataVersion}',
      );
    });

    test('officialServerUrl e URLs dinâmicas usam valores padrão quando Remote Config vazio ou com erro', () {
      expect(
        RemoteConfigService.instance.servingBaseUrl,
        NetworkConstants.kDefaultServingBaseUrl,
      );
      expect(
        RemoteConfigService.instance.officialServerUrl,
        NetworkConstants.kDefaultOfficialServerUrl,
      );
      expect(
        RemoteConfigService.instance.feedbackEdgeFunctionUrl,
        NetworkConstants.kDefaultFeedbackEdgeFunctionUrl,
      );
      expect(
        RemoteConfigService.instance.whatsappCommunityUrl,
        NetworkConstants.kDefaultWhatsappCommunityUrl,
      );
    });

    test('Getters tratam exceções reportando ao Sentry e retornando valores padrão seguros', () {
      final mockLogger = AppLoggerFake();
      AppLogger.instance = mockLogger;
      addTearDown(AppLogger.resetForTesting);

      remoteConfigFake.erroNasLeituras = Exception('Error');

      expect(RemoteConfigService.instance.getBool('qualquer_bool'), isFalse);
      expect(RemoteConfigService.instance.getInt('qualquer_int'), 0);
      expect(RemoteConfigService.instance.getString('qualquer_string'), '');
      expect(RemoteConfigService.instance.avaliacaoLojaAtiva, isTrue);
      expect(RemoteConfigService.instance.avaliacaoLojaCooldownDias, 120);
      expect(
        RemoteConfigService.instance.storeUrlIos,
        ResolvedorUrlLoja.urlAppStoreIosPadrao,
      );
      expect(
        RemoteConfigService.instance.servingBaseUrl,
        NetworkConstants.kDefaultServingBaseUrl,
      );
      expect(
        RemoteConfigService.instance.officialServerUrl,
        NetworkConstants.kDefaultOfficialServerUrl,
      );
      expect(
        RemoteConfigService.instance.feedbackEdgeFunctionUrl,
        NetworkConstants.kDefaultFeedbackEdgeFunctionUrl,
      );
      expect(
        RemoteConfigService.instance.whatsappCommunityUrl,
        NetworkConstants.kDefaultWhatsappCommunityUrl,
      );
      expect(mockLogger.recordedErrors, isNotEmpty);
    });
  });

  group('RemoteConfigService - Guarda Defensiva AppLogger.firebaseInicializado', () {
    late AppLoggerFake mockLogger;

    setUp(() {
      mockLogger = AppLoggerFake();
      AppLogger.instance = mockLogger;
      RemoteConfigService.instance.debugRemoteConfig = null;
      RemoteConfigService.instance.clearInitFuture();
    });

    tearDown(() {
      AppLogger.resetForTesting();
    });

    test(
      'quando Firebase não estiver inicializado e debugRemoteConfig for nulo, initialize conclui com logAviso sem lançar [core/no-app] nem chamar logError',
      () async {
        expect(AppLogger.firebaseInicializado, isFalse);

        await expectLater(RemoteConfigService.instance.initialize(), completes);

        expect(mockLogger.recordedErrors, isEmpty);
        expect(mockLogger.recordedWarnings, isNotEmpty);
        expect(
          mockLogger.recordedWarnings.first,
          contains('Firebase não inicializado'),
        );
      },
    );

    test(
      'quando Firebase não estiver inicializado e debugRemoteConfig for nulo, getters retornam valores padrão seguros sem lançar exceções nem chamar logError',
      () {
        expect(AppLogger.firebaseInicializado, isFalse);

        expect(RemoteConfigService.instance.recommendedVersion, 0);
        expect(RemoteConfigService.instance.softMinVersion, 0);
        expect(RemoteConfigService.instance.hardMinVersion, 0);
        expect(
          RemoteConfigService.instance.storeUrlIos,
          ResolvedorUrlLoja.urlAppStoreIosPadrao,
        );
        expect(RemoteConfigService.instance.avaliacaoLojaAtiva, isTrue);
        expect(RemoteConfigService.instance.avaliacaoLojaMinDiasApp, 2);
        expect(RemoteConfigService.instance.avaliacaoLojaMinDiasCroqui, 3);
        expect(RemoteConfigService.instance.avaliacaoLojaMinCadenas, 2);
        expect(RemoteConfigService.instance.avaliacaoLojaCooldownDias, 120);
        expect(RemoteConfigService.instance.avaliacaoLojaCooldownAtritoDias, 14);
        expect(RemoteConfigService.instance.avaliacaoLojaSilencioManualDias, 365);
        expect(RemoteConfigService.instance.avaliacaoLojaBloquearMesmaVersao, isTrue);
        expect(
          RemoteConfigService.instance.feedbackEdgeFunctionUrl,
          NetworkConstants.kDefaultFeedbackEdgeFunctionUrl,
        );
        expect(
          RemoteConfigService.instance.servingBaseUrl,
          NetworkConstants.kDefaultServingBaseUrl,
        );
        expect(
          RemoteConfigService.instance.whatsappCommunityUrl,
          NetworkConstants.kDefaultWhatsappCommunityUrl,
        );
        expect(
          RemoteConfigService.instance.officialServerUrl,
          NetworkConstants.kDefaultOfficialServerUrl,
        );
        expect(RemoteConfigService.instance.getBool('feature_flag'), isFalse);
        expect(RemoteConfigService.instance.getInt('chave_int'), 0);
        expect(RemoteConfigService.instance.getString('chave_string'), '');
        expect(mockLogger.recordedErrors, isEmpty);
      },
    );
  });
}
