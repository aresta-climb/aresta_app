// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import '../aresta_api/openapi/generated/dart/clima_dinamico.dart';
import '../aresta_api/openapi/generated/dart/feedback.dart';
import '../aresta_api/openapi/generated/dart/perfil.dart';

/// Constantes globais de rede e servidores do Aresta Climb.
class NetworkConstants {
  /// Versão atual dos dados embutidos. Alterar isso forçará um hard update em aparelhos atualizados.
  static const int kDataVersion = 4;

  /// URL base oficial padrão onde os dados estão hospedados.
  static const String kDefaultServingBaseUrl = 'https://serving.arestaclimb.com';

  /// URL base oficial combinada com a versão atual de dados (usada pelo pre-bundling e fallbacks).
  static const String kDefaultOfficialServerUrl =
      '$kDefaultServingBaseUrl/v$kDataVersion';

  /// URL base pública do servidor de dados dinâmicos em borda no Cloudflare R2
  /// (derivada do contrato canônico `clima_dinamico.yaml` em `aresta_api`,
  /// sobrescritível via `--dart-define=CLIMA_DINAMICO_URL=...`).
  static const String urlPadraoClimaDinamico = String.fromEnvironment(
    'CLIMA_DINAMICO_URL',
    defaultValue: urlServidorPadraoClimaDinamico,
  );

  /// URL padrão do endpoint seguro de feedback do aplicativo (derivada do contrato canônico em `aresta_api`).
  static const String kDefaultFeedbackEdgeFunctionUrl =
      '$urlServidorPadraoFeedback$rotaEnviarFeedbackApp';

  /// URL base padrão do projeto Supabase (sobrescritível via `--dart-define=SUPABASE_URL=...` ou Remote Config).
  static const String kDefaultSupabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: urlServidorPadraoPerfil,
  );

  /// Chave pública anônima (`anon` key) padrão do Supabase (provida via Remote Config `supabase_anon_key` ou `--dart-define=SUPABASE_ANON_KEY=...`).
  static const String kDefaultSupabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_dHPpa5I1hOmKQ9RiNcaXWA_TP5edNam',
  );

  /// URL oficial padrão de convite para a comunidade do WhatsApp.
  static const String kDefaultWhatsappCommunityUrl =
      'https://chat.whatsapp.com/JmxWeLSmGTT66AREtrKyjA';

  /// URL oficial padrão de convite para o servidor do Discord dos desenvolvedores.
  static const String kDefaultDiscordCommunityUrl =
      'https://discord.gg/NT9uSKJWYs';
}
