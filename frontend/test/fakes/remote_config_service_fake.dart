// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:frontend/constants/constantes_rede.dart';
import 'package:frontend/services/firebase/remote_config.dart';

/// Biblioteca `test-only` de Fake determinístico em memória para [RemoteConfigService].
///
/// Cumpre integralmente o contrato público de [RemoteConfigService] em memória sem
/// depender do SDK nativo do Firebase, expondo parâmetros tipados com os padrões
/// canônicos de [NetworkConstants] e notificando ouvintes reativos ([ChangeNotifier]).
class RemoteConfigServiceFake with ChangeNotifier implements RemoteConfigService {
  @override
  FirebaseRemoteConfig? debugRemoteConfig;

  final Map<String, bool> _booleanos = <String, bool>{};
  final Map<String, int> _inteiros = <String, int>{};
  final Map<String, String> _textos = <String, String>{};

  String _urlWhatsapp = NetworkConstants.kDefaultWhatsappCommunityUrl;
  String _urlDiscord = NetworkConstants.kDefaultDiscordCommunityUrl;
  String _urlSupabase = NetworkConstants.kDefaultSupabaseUrl;
  String _chaveAnonSupabase = NetworkConstants.kDefaultSupabaseAnonKey;
  String _urlBaseServing = NetworkConstants.kDefaultServingBaseUrl;
  String _urlFeedback = NetworkConstants.kDefaultFeedbackEdgeFunctionUrl;
  bool _inicializado = false;

  /// Indica se [initialize] foi concluído desde o último [clearInitFuture].
  bool get inicializado => _inicializado;

  @override
  void clearInitFuture() {
    _inicializado = false;
  }

  @override
  Future<void> initialize() async {
    _inicializado = true;
    notifyListeners();
  }

  /// Define um parâmetro booleano em memória e notifica ouvintes.
  void definirBool(String chave, bool valor) {
    _booleanos[chave] = valor;
    notifyListeners();
  }

  /// Define um parâmetro inteiro em memória e notifica ouvintes.
  void definirInt(String chave, int valor) {
    _inteiros[chave] = valor;
    notifyListeners();
  }

  /// Define um parâmetro textual em memória e notifica ouvintes.
  void definirString(String chave, String valor) {
    _textos[chave] = valor;
    notifyListeners();
  }

  @override
  bool getBool(String key) => _booleanos[key] ?? false;

  @override
  int getInt(String key) => _inteiros[key] ?? 0;

  @override
  String getString(String key) => _textos[key] ?? '';

  @override
  int get recommendedVersion => getInt('recommended_version');

  @override
  int get softMinVersion => getInt('soft_min_version');

  @override
  int get hardMinVersion => getInt('hard_min_version');

  @override
  String get storeUrlIos => getString('store_url_ios');

  @override
  String get feedbackEdgeFunctionUrl => _urlFeedback;

  /// Atualiza o endpoint de feedback em memória e notifica ouvintes.
  set feedbackEdgeFunctionUrl(String novoValor) {
    _urlFeedback = novoValor;
    notifyListeners();
  }

  @override
  String get servingBaseUrl => _urlBaseServing;

  /// Atualiza a URL base de dados em memória e notifica ouvintes.
  set servingBaseUrl(String novoValor) {
    _urlBaseServing = novoValor;
    notifyListeners();
  }

  @override
  String get officialServerUrl =>
      '$servingBaseUrl/v${NetworkConstants.kDataVersion}';

  @override
  String get supabaseUrl => _urlSupabase;

  /// Atualiza a URL do Supabase em memória e notifica ouvintes.
  set supabaseUrl(String novoValor) {
    _urlSupabase = novoValor;
    notifyListeners();
  }

  @override
  String get supabaseAnonKey => _chaveAnonSupabase;

  /// Atualiza a chave pública `anon` do Supabase em memória e notifica ouvintes.
  set supabaseAnonKey(String novoValor) {
    _chaveAnonSupabase = novoValor;
    notifyListeners();
  }

  @override
  String get whatsappCommunityUrl => _urlWhatsapp;

  /// Atualiza o link do WhatsApp em memória e notifica os ouvintes registrados.
  set whatsappCommunityUrl(String novoValor) {
    _urlWhatsapp = novoValor;
    notifyListeners();
  }

  @override
  String get discordCommunityUrl => _urlDiscord;

  /// Atualiza o link do Discord em memória e notifica os ouvintes registrados.
  set discordCommunityUrl(String novoValor) {
    _urlDiscord = novoValor;
    notifyListeners();
  }
}
