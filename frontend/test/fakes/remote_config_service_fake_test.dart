// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/constants/constantes_rede.dart';
import 'remote_config_service_fake.dart';

void main() {
  group('RemoteConfigServiceFake', () {
    test('expõe padrões canônicos de NetworkConstants e notifica ouvintes ao atualizar URLs', () {
      final fake = RemoteConfigServiceFake();
      addTearDown(fake.dispose);

      expect(
        fake.whatsappCommunityUrl,
        NetworkConstants.kDefaultWhatsappCommunityUrl,
      );
      expect(
        fake.discordCommunityUrl,
        NetworkConstants.kDefaultDiscordCommunityUrl,
      );
      expect(fake.supabaseUrl, NetworkConstants.kDefaultSupabaseUrl);
      expect(fake.supabaseAnonKey, NetworkConstants.kDefaultSupabaseAnonKey);
      expect(fake.servingBaseUrl, NetworkConstants.kDefaultServingBaseUrl);
      expect(
        fake.feedbackEdgeFunctionUrl,
        NetworkConstants.kDefaultFeedbackEdgeFunctionUrl,
      );
      expect(
        fake.officialServerUrl,
        '${NetworkConstants.kDefaultServingBaseUrl}/v${NetworkConstants.kDataVersion}',
      );

      var notificacoes = 0;
      fake.addListener(() => notificacoes++);

      fake.whatsappCommunityUrl = 'https://chat.whatsapp.com/NovoLink';
      expect(fake.whatsappCommunityUrl, 'https://chat.whatsapp.com/NovoLink');
      expect(notificacoes, 1);

      fake.discordCommunityUrl = 'https://discord.gg/NovoServidor';
      expect(fake.discordCommunityUrl, 'https://discord.gg/NovoServidor');
      expect(notificacoes, 2);

      fake.servingBaseUrl = 'https://Areia.exemplo';
      expect(
        fake.officialServerUrl,
        'https://Areia.exemplo/v${NetworkConstants.kDataVersion}',
      );
      fake.supabaseUrl = 'https://auth.exemplo';
      fake.supabaseAnonKey = 'anon-teste';
      fake.feedbackEdgeFunctionUrl = 'https://feedback.exemplo';
      expect(fake.supabaseUrl, 'https://auth.exemplo');
      expect(fake.supabaseAnonKey, 'anon-teste');
      expect(fake.feedbackEdgeFunctionUrl, 'https://feedback.exemplo');
      expect(notificacoes, 6);
    });

    test('armazena flags tipadas e gerencia ciclo initialize e clearInitFuture em memória', () async {
      final fake = RemoteConfigServiceFake();
      addTearDown(fake.dispose);

      expect(fake.inicializado, isFalse);
      expect(fake.getBool('flag_x'), isFalse);
      expect(fake.recommendedVersion, 0);
      expect(fake.softMinVersion, 0);
      expect(fake.hardMinVersion, 0);
      expect(fake.storeUrlIos, isEmpty);

      await fake.initialize();
      expect(fake.inicializado, isTrue);

      fake.definirBool('flag_x', true);
      fake.definirInt('recommended_version', 12);
      fake.definirInt('soft_min_version', 10);
      fake.definirInt('hard_min_version', 8);
      fake.definirString('store_url_ios', 'https://apps.apple.com/app/id123');

      expect(fake.getBool('flag_x'), isTrue);
      expect(fake.recommendedVersion, 12);
      expect(fake.softMinVersion, 10);
      expect(fake.hardMinVersion, 8);
      expect(fake.storeUrlIos, 'https://apps.apple.com/app/id123');

      fake.clearInitFuture();
      expect(fake.inicializado, isFalse);
    });
  });
}
