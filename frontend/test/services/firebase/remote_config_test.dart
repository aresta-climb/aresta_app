// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/constants/constantes_rede.dart';
import 'package:frontend/services/firebase/remote_config.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:mocktail/mocktail.dart';
import '../../mocks/mock_app_logger.dart';

class MockFirebaseRemoteConfig extends Mock implements FirebaseRemoteConfig {}

class FakeRemoteConfigSettings extends Fake implements RemoteConfigSettings {}

void main() {
  setUpAll(() {
    registerFallbackValue(FakeRemoteConfigSettings());
  });

  group('RemoteConfigService Initialize', () {
    late RemoteConfigService service;
    late MockFirebaseRemoteConfig mockFirebaseRemoteConfig;

    setUp(() {
      mockFirebaseRemoteConfig = MockFirebaseRemoteConfig();
      service = RemoteConfigService.instance;
      service.debugRemoteConfig = mockFirebaseRemoteConfig;
      service.clearInitFuture();
    });

    test(
      'initialize deve configurar defaults e rodar fetch sem bloquear o chamador, notificando ouvintes ao concluir',
      () async {
        when(
          () => mockFirebaseRemoteConfig.setDefaults(any()),
        ).thenAnswer((_) async {});
        when(
          () => mockFirebaseRemoteConfig.setConfigSettings(any()),
        ).thenAnswer((_) async {});
        when(
          () => mockFirebaseRemoteConfig.fetchAndActivate(),
        ).thenAnswer((_) async => true);

        bool notified = false;
        service.addListener(() {
          notified = true;
        });

        await service.initialize();

        // 1. setDefaults chamado com chave da comunidade do WhatsApp
        final capturedDefaults = verify(
          () => mockFirebaseRemoteConfig.setDefaults(captureAny()),
        ).captured;
        expect(capturedDefaults.isNotEmpty, isTrue);
        final defaultsMap = capturedDefaults.first as Map<String, dynamic>;
        expect(
          defaultsMap['whatsapp_community_url'],
          NetworkConstants.kDefaultWhatsappCommunityUrl,
        );
        expect(
          defaultsMap['discord_community_url'],
          NetworkConstants.kDefaultDiscordCommunityUrl,
        );

        // 2. setConfigSettings chamado com intervalo saudável de cache (12 horas)
        final capturedSettings = verify(
          () => mockFirebaseRemoteConfig.setConfigSettings(captureAny()),
        ).captured;
        expect(capturedSettings.isNotEmpty, isTrue);
        final settings = capturedSettings.first as RemoteConfigSettings;
        expect(settings.minimumFetchInterval, const Duration(hours: 12));
        expect(settings.fetchTimeout, const Duration(seconds: 10));

        // 3. fetchAndActivate chamado
        verify(() => mockFirebaseRemoteConfig.fetchAndActivate()).called(1);

        // 4. Ouvintes notificados
        expect(notified, isTrue);
      },
    );

    test('initialize deve capturar erros transitórios de rede e registrar como logAviso', () async {
      final mockLogger = MockAppLogger();
      AppLogger.instance = mockLogger;

      when(
        () => mockFirebaseRemoteConfig.setDefaults(any()),
      ).thenAnswer((_) async {});
      when(
        () => mockFirebaseRemoteConfig.setConfigSettings(any()),
      ).thenAnswer((_) async {});
      when(
        () => mockFirebaseRemoteConfig.fetchAndActivate(),
      ).thenThrow(Exception('Simulated network timeout'));

      await expectLater(service.initialize(), completes);

      expect(mockLogger.recordedWarnings, isNotEmpty);
      expect(mockLogger.recordedWarnings.first, contains('offline/timeout'));
      expect(mockLogger.recordedErrors, isEmpty);
    });

    test(
      'initialize deve tratar falha do Firebase Installations offline como logAviso e limpar _initFuture para permitir nova tentativa',
      () async {
        final mockLogger = MockAppLogger();
        AppLogger.instance = mockLogger;

        when(
          () => mockFirebaseRemoteConfig.setDefaults(any()),
        ).thenAnswer((_) async {});
        when(
          () => mockFirebaseRemoteConfig.setConfigSettings(any()),
        ).thenAnswer((_) async {});

        var tentativas = 0;
        when(() => mockFirebaseRemoteConfig.fetchAndActivate()).thenAnswer((_) async {
          tentativas++;
          if (tentativas == 1) {
            throw FirebaseException(
              plugin: 'firebase_remote_config',
              code: 'internal',
              message: 'Firebase Installations failed to get installation auth token for fetch.',
            );
          }
          return true;
        });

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
      final mockLogger = MockAppLogger();
      AppLogger.instance = mockLogger;

      when(
        () => mockFirebaseRemoteConfig.setDefaults(any()),
      ).thenAnswer((_) async {});
      when(
        () => mockFirebaseRemoteConfig.setConfigSettings(any()),
      ).thenAnswer((_) async {});
      when(
        () => mockFirebaseRemoteConfig.fetchAndActivate(),
      ).thenThrow(const FormatException('Configurações inválidas'));

      await expectLater(service.initialize(), completes);

      expect(mockLogger.recordedErrors, isNotEmpty);
      expect(mockLogger.recordedErrors.first['contextMessage'], contains('Erro inesperado ao buscar configurações'));
      expect(mockLogger.recordedErrors.first['stackTrace'], isNotNull);
    });
  });

  group('Feature Flags Getters', () {
    late MockFirebaseRemoteConfig mockFirebaseRemoteConfig;

    setUp(() {
      mockFirebaseRemoteConfig = MockFirebaseRemoteConfig();
      RemoteConfigService.instance.debugRemoteConfig = mockFirebaseRemoteConfig;
    });

    test('Acessar recommendedVersion retorna valor do mock', () {
      when(
        () => mockFirebaseRemoteConfig.getInt('recommended_version'),
      ).thenReturn(42);
      expect(RemoteConfigService.instance.recommendedVersion, 42);
    });

    test('Acessar softMinVersion retorna valor do mock', () {
      when(
        () => mockFirebaseRemoteConfig.getInt('soft_min_version'),
      ).thenReturn(15);
      expect(RemoteConfigService.instance.softMinVersion, 15);
    });

    test('Acessar hardMinVersion retorna valor do mock', () {
      when(
        () => mockFirebaseRemoteConfig.getInt('hard_min_version'),
      ).thenReturn(20);
      expect(RemoteConfigService.instance.hardMinVersion, 20);
    });

    test('Acessar storeUrlIos retorna valor do mock', () {
      when(
        () => mockFirebaseRemoteConfig.getString('store_url_ios'),
      ).thenReturn('https://custom.app.store');
      expect(RemoteConfigService.instance.storeUrlIos, 'https://custom.app.store');
    });

    test('Acessar feedbackEdgeFunctionUrl valida https em domínios oficiais e rejeita hosts externos reportando ao Sentry', () {
      final mockLogger = MockAppLogger();
      AppLogger.instance = mockLogger;
      addTearDown(AppLogger.resetForTesting);

      when(
        () => mockFirebaseRemoteConfig.getString('feedback_edge_function_url'),
      ).thenReturn('https://remote.supabase.co/functions/v1/app-feedback');
      expect(
        RemoteConfigService.instance.feedbackEdgeFunctionUrl,
        'https://remote.supabase.co/functions/v1/app-feedback',
      );

      when(
        () => mockFirebaseRemoteConfig.getString('feedback_edge_function_url'),
      ).thenReturn('https://feedback.arestaclimb.com/v1/app-feedback');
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
        when(
          () => mockFirebaseRemoteConfig.getString('feedback_edge_function_url'),
        ).thenReturn(urlMaliciosa);
        expect(
          RemoteConfigService.instance.feedbackEdgeFunctionUrl,
          NetworkConstants.kDefaultFeedbackEdgeFunctionUrl,
        );
      }
      expect(mockLogger.recordedErrors.length, equals(5));
    });

    test('Acessar servingBaseUrl valida estritamente https em *.arestaclimb.com, normaliza barra final e rejeita domínios externos', () {
      final mockLogger = MockAppLogger();
      AppLogger.instance = mockLogger;
      addTearDown(AppLogger.resetForTesting);

      when(
        () => mockFirebaseRemoteConfig.getString('serving_base_url'),
      ).thenReturn('https://remote.serving.arestaclimb.com/');
      expect(
        RemoteConfigService.instance.servingBaseUrl,
        'https://remote.serving.arestaclimb.com',
      );

      when(
        () => mockFirebaseRemoteConfig.getString('serving_base_url'),
      ).thenReturn('https://arestaclimb.com');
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
        when(
          () => mockFirebaseRemoteConfig.getString('serving_base_url'),
        ).thenReturn(urlMaliciosa);
        expect(
          RemoteConfigService.instance.servingBaseUrl,
          NetworkConstants.kDefaultServingBaseUrl,
        );
      }
      expect(mockLogger.recordedErrors.length, equals(5));
    });

    test('Acessar whatsappCommunityUrl retorna valor do mock', () {
      when(
        () => mockFirebaseRemoteConfig.getString('whatsapp_community_url'),
      ).thenReturn('https://chat.whatsapp.com/custom');
      expect(
        RemoteConfigService.instance.whatsappCommunityUrl,
        'https://chat.whatsapp.com/custom',
      );
    });

    test('Acessar discordCommunityUrl retorna valor do mock', () {
      when(
        () => mockFirebaseRemoteConfig.getString('discord_community_url'),
      ).thenReturn('https://discord.gg/custom');
      expect(
        RemoteConfigService.instance.discordCommunityUrl,
        'https://discord.gg/custom',
      );
    });

    test('Acessar supabaseUrl e supabaseAnonKey valida estritamente https em domínios *.supabase.co e *.arestaclimb.com rejeitando hosts externos', () {
      final mockLogger = MockAppLogger();
      AppLogger.instance = mockLogger;
      addTearDown(AppLogger.resetForTesting);

      when(
        () => mockFirebaseRemoteConfig.getString('supabase_url'),
      ).thenReturn('https://custom.supabase.co');
      when(
        () => mockFirebaseRemoteConfig.getString('supabase_anon_key'),
      ).thenReturn('eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.anon');

      expect(
        RemoteConfigService.instance.supabaseUrl,
        'https://custom.supabase.co',
      );
      expect(
        RemoteConfigService.instance.supabaseAnonKey,
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.anon',
      );

      // Aceita também subdomínio oficial *.arestaclimb.com sob HTTPS
      when(
        () => mockFirebaseRemoteConfig.getString('supabase_url'),
      ).thenReturn('https://auth.arestaclimb.com');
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
        when(
          () => mockFirebaseRemoteConfig.getString('supabase_url'),
        ).thenReturn(urlMaliciosa);
        when(
          () => mockFirebaseRemoteConfig.getString('feedback_edge_function_url'),
        ).thenReturn('');
        expect(
          RemoteConfigService.instance.supabaseUrl,
          NetworkConstants.kDefaultSupabaseUrl,
        );
      }
      expect(mockLogger.recordedErrors.length, equals(4));

      when(
        () => mockFirebaseRemoteConfig.getString('supabase_url'),
      ).thenReturn('   ');
      when(
        () => mockFirebaseRemoteConfig.getString('feedback_edge_function_url'),
      ).thenReturn('https://projeto2.supabase.co/functions/v1/app-feedback');
      when(
        () => mockFirebaseRemoteConfig.getString('supabase_anon_key'),
      ).thenReturn('   ');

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
      when(
        () => mockFirebaseRemoteConfig.getString('feedback_edge_function_url'),
      ).thenReturn('https://phishing.evil.org/functions/v1/app-feedback');
      expect(
        RemoteConfigService.instance.supabaseUrl,
        NetworkConstants.kDefaultSupabaseUrl,
      );
      expect(mockLogger.recordedErrors.length, equals(5));

      when(
        () => mockFirebaseRemoteConfig.getString('feedback_edge_function_url'),
      ).thenReturn('::url_invalida::');
      expect(
        RemoteConfigService.instance.supabaseUrl,
        NetworkConstants.kDefaultSupabaseUrl,
      );
      expect(mockLogger.recordedErrors.length, equals(6));
    });

    test('Acessar officialServerUrl combina servingBaseUrl com a versão de dados', () {
      when(
        () => mockFirebaseRemoteConfig.getString('serving_base_url'),
      ).thenReturn('https://remote.serving.arestaclimb.com');
      expect(
        RemoteConfigService.instance.officialServerUrl,
        'https://remote.serving.arestaclimb.com/v${NetworkConstants.kDataVersion}',
      );
    });

    test('officialServerUrl e URLs dinâmicas usam valores padrão quando Remote Config vazio ou com erro', () {
      when(() => mockFirebaseRemoteConfig.getString(any())).thenReturn('');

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
      expect(
        RemoteConfigService.instance.discordCommunityUrl,
        NetworkConstants.kDefaultDiscordCommunityUrl,
      );
    });

    test('Getters tratam exceções retornando valores padrão seguros', () {
      when(() => mockFirebaseRemoteConfig.getBool(any())).thenThrow(Exception('Error'));
      when(() => mockFirebaseRemoteConfig.getInt(any())).thenThrow(Exception('Error'));
      when(() => mockFirebaseRemoteConfig.getString(any())).thenThrow(Exception('Error'));

      expect(RemoteConfigService.instance.getBool('qualquer_bool'), isFalse);
      expect(RemoteConfigService.instance.getInt('qualquer_int'), 0);
      expect(RemoteConfigService.instance.getString('qualquer_string'), '');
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
      expect(
        RemoteConfigService.instance.discordCommunityUrl,
        NetworkConstants.kDefaultDiscordCommunityUrl,
      );
    });
  });

  group('RemoteConfigService - Guarda Defensiva AppLogger.firebaseInicializado', () {
    late MockAppLogger mockLogger;

    setUp(() {
      mockLogger = MockAppLogger();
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
        expect(RemoteConfigService.instance.storeUrlIos, '');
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
          RemoteConfigService.instance.discordCommunityUrl,
          NetworkConstants.kDefaultDiscordCommunityUrl,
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
