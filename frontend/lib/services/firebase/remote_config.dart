// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/foundation.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import '../../constants/constantes_rede.dart';
import '../avaliacao_loja/armazenamento_avaliacao_loja.dart';
import '../avaliacao_loja/resolvedor_url_loja.dart';
import 'app_logger.dart';

/// Serviço responsável por gerenciar o Firebase Remote Config de forma reativa e não-bloqueante.
///
/// O Remote Config permite alterar o comportamento e a aparência do aplicativo
/// sem precisar publicar uma nova atualização nas lojas (App Store/Google Play).
/// É ideal para:
/// - Feature Flags (ativar/desativar novas funcionalidades).
/// - Version Enforcement (bloqueio de versões defasadas ou aviso de atualização).
/// - Mensagens e avisos globais.
///
/// Como o aplicativo adota uma arquitetura estritamente *offline-first*, este serviço:
/// 1. Carrega valores padrão locais imediatamente no dispositivo via [setDefaults].
/// 2. Executa a sincronização de rede em segundo plano (`fetchAndActivate`).
/// 3. Notifica ouvintes registrados via [ChangeNotifier] quando novos parâmetros são baixados.
class RemoteConfigService extends ChangeNotifier {
  RemoteConfigService._privateConstructor();

  /// Cria uma instância isolada de [RemoteConfigService] acoplada a uma fronteira
  /// [FirebaseRemoteConfig] determinística para testes comportamentais.
  @visibleForTesting
  RemoteConfigService.paraTestes({FirebaseRemoteConfig? remoteConfig}) {
    debugRemoteConfig = remoteConfig;
  }

  /// Instância singleton global mutável para permitir injeção de dependência nos testes.
  static RemoteConfigService instance =
      RemoteConfigService._privateConstructor();

  @visibleForTesting
  FirebaseRemoteConfig? debugRemoteConfig;

  FirebaseRemoteConfig? get _remoteConfig =>
      debugRemoteConfig ??
      (AppLogger.firebaseInicializado ? FirebaseRemoteConfig.instance : null);

  Future<void>? _initFuture;

  @visibleForTesting
  void clearInitFuture() => _initFuture = null;

  /// Inicializa o serviço definindo os padrões (defaults) e buscando atualizações em segundo plano.
  ///
  /// Retorna um [Future] que conclui após a definição dos defaults e tentativa de fetch.
  /// Caso a etapa de rede (`fetchAndActivate`) falhe por ausência de conectividade ou
  /// indisponibilidade transitória do Firebase Installations/Remote Config, o estado
  /// de `_initFuture` é limpo para permitir nova tentativa em chamadas subsequentes.
  Future<void> initialize() {
    _initFuture ??= _initializeInternal();
    return _initFuture!;
  }

  /// Executa o fluxo interno de inicialização e sincronização com o Firebase Remote Config.
  Future<void> _initializeInternal() async {
    final remoteConfig = _remoteConfig;
    if (remoteConfig == null) {
      AppLogger.instance.logAviso(
        '🔧 [RemoteConfig] Firebase não inicializado. Usando valores locais padrão.',
        origem: 'remote_config',
        acao: 'firebase_nao_inicializado',
      );
      return;
    }

    try {
      // 1. Define os padrões locais seguros para garantir funcionamento offline imediato
      await remoteConfig.setDefaults({
        "recommended_version": 0,
        "soft_min_version": 0,
        "hard_min_version": 0,
        "store_url_ios": ResolvedorUrlLoja.urlAppStoreIosPadrao,
        "avaliacao_loja_ativa": true,
        "avaliacao_loja_min_dias_app": 2,
        "avaliacao_loja_min_dias_croqui": 3,
        "avaliacao_loja_min_cadenas": 2,
        "avaliacao_loja_cooldown_dias": 120,
        "avaliacao_loja_cooldown_atrito_dias": 14,
        "avaliacao_loja_silencio_manual_dias": 365,
        "avaliacao_loja_bloquear_mesma_versao": true,
        "feedback_edge_function_url":
            NetworkConstants.kDefaultFeedbackEdgeFunctionUrl,
        "supabase_url": NetworkConstants.kDefaultSupabaseUrl,
        "supabase_anon_key": NetworkConstants.kDefaultSupabaseAnonKey,
        "serving_base_url": NetworkConstants.kDefaultServingBaseUrl,
        "whatsapp_community_url":
            NetworkConstants.kDefaultWhatsappCommunityUrl,
      });

      // 2. Define o timeout e o intervalo padrão de cache (12 horas) para evitar requisições repetitivas a frio
      await remoteConfig.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 10),
          minimumFetchInterval: const Duration(hours: 12),
        ),
      );

      // 3. Tenta buscar e ativar novas configurações do servidor
      final updated = await remoteConfig.fetchAndActivate();

      AppLogger.instance.logInfo(
        '🔧 [RemoteConfig] Configuração atualizada com sucesso (novo valor: $updated).',
      );

      // 4. Notifica widgets ouvintes para atualizarem seu estado reativamente
      notifyListeners();
    } catch (e, stackTrace) {
      if (AppLogger.isFalhaConexaoOuTimeout(e)) {
        _initFuture = null;
        AppLogger.instance.logAviso(
          '🔧 [RemoteConfig] Falha ao atualizar (offline/timeout). Usando cache e defaults: $e',
          origem: 'remote_config',
          acao: 'atualizacao_adiada_offline',
        );
      } else {
        AppLogger.instance.logError(
          '🔧 [RemoteConfig] Erro inesperado ao buscar configurações remotas',
          error: e,
          stackTrace: stackTrace,
        );
      }
    }
  }

  /// Retorna um valor booleano do Remote Config ou [false] reportando falha inesperada ao Sentry.
  bool getBool(String key) {
    try {
      return _remoteConfig?.getBool(key) ?? false;
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        '🔧 [RemoteConfig] Erro inesperado ao ler booleano "$key"',
        error: e,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  /// Retorna um valor inteiro do Remote Config ou `0` reportando falha inesperada ao Sentry.
  int getInt(String key) {
    try {
      return _remoteConfig?.getInt(key) ?? 0;
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        '🔧 [RemoteConfig] Erro inesperado ao ler inteiro "$key"',
        error: e,
        stackTrace: stackTrace,
      );
      return 0;
    }
  }

  /// Retorna uma string do Remote Config ou `""` reportando falha inesperada ao Sentry.
  String getString(String key) {
    try {
      return _remoteConfig?.getString(key) ?? "";
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        '🔧 [RemoteConfig] Erro inesperado ao ler texto "$key"',
        error: e,
        stackTrace: stackTrace,
      );
      return "";
    }
  }

  bool _obterBoolComPadrao(String chave, bool padrao) {
    final rc = _remoteConfig;
    if (rc == null) return padrao;
    try {
      final valor = rc.getValue(chave);
      if (valor.source == ValueSource.valueStatic) {
        return padrao;
      }
      return valor.asBool();
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        '🔧 [RemoteConfig] Erro inesperado ao ler flag "$chave"',
        error: e,
        stackTrace: stackTrace,
      );
      return padrao;
    }
  }

  int _obterIntComPadrao(
    String chave,
    int padrao, {
    int? tetoMaximo,
  }) {
    final rc = _remoteConfig;
    if (rc == null) return padrao;
    try {
      final valor = rc.getValue(chave);
      if (valor.source == ValueSource.valueStatic) {
        return padrao;
      }
      final numero = valor.asInt();
      if (numero <= 0) {
        AppLogger.instance.logAviso(
          '🔧 [RemoteConfig] Parâmetro inteiro "$chave" inválido ($numero); mantendo padrão $padrao.',
          origem: 'remote_config',
          acao: 'parametro_avaliacao_invalido',
        );
        return padrao;
      }
      if (tetoMaximo != null && numero > tetoMaximo) {
        return tetoMaximo;
      }
      return numero;
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        '🔧 [RemoteConfig] Erro inesperado ao ler parâmetro "$chave"',
        error: e,
        stackTrace: stackTrace,
      );
      return padrao;
    }
  }

  // ===========================================================================
  // GETTERS TIPADOS (FEATURE FLAGS & VERSÕES)
  // ===========================================================================

  /// Versão recomendada para apresentar banner leve azul.
  int get recommendedVersion => getInt('recommended_version');

  /// Versão mínima para apresentar banner fixo laranja e bloquear downloads (soft block).
  int get softMinVersion => getInt('soft_min_version');

  /// Versão mínima absoluta para o app funcionar (bloqueia o app com tela vermelha).
  int get hardMinVersion => getInt('hard_min_version');

  /// URL oficial para a loja de aplicativos no iOS (padrão canônico da App Store,
  /// sobrescritível remotamente apenas por domínios Apple HTTPS autorizados).
  String get storeUrlIos {
    final bruta = getString('store_url_ios').trim();
    if (bruta.isEmpty) {
      return ResolvedorUrlLoja.urlAppStoreIosPadrao;
    }
    final validada = ResolvedorUrlLoja.validarUrlAppStoreIos(bruta);
    if (validada != null) {
      return validada;
    }
    AppLogger.instance.logError(
      '🔧 [RemoteConfig] store_url_ios remota rejeitada fora de domínio Apple HTTPS autorizado: $bruta',
      stackTrace: StackTrace.current,
    );
    return ResolvedorUrlLoja.urlAppStoreIosPadrao;
  }

  /// Kill-switch remoto para ativar ou pausar o convite nativo de avaliação nas lojas.
  bool get avaliacaoLojaAtiva =>
      _obterBoolComPadrao('avaliacao_loja_ativa', true);

  /// Mínimo de dias locais distintos de uso do app antes do primeiro convite nativo (teto 30).
  int get avaliacaoLojaMinDiasApp => _obterIntComPadrao(
    'avaliacao_loja_min_dias_app',
    2,
    tetoMaximo: ArmazenamentoAvaliacaoLoja.limiteDiasRetidos,
  );

  /// Mínimo de dias locais distintos abrindo croquis para elegibilidade pela trilha de croquis (teto 30).
  int get avaliacaoLojaMinDiasCroqui => _obterIntComPadrao(
    'avaliacao_loja_min_dias_croqui',
    3,
    tetoMaximo: ArmazenamentoAvaliacaoLoja.limiteDiasRetidos,
  );

  /// Mínimo de novas cadenas concluídas para elegibilidade pela trilha da caderneta.
  int get avaliacaoLojaMinCadenas =>
      _obterIntComPadrao('avaliacao_loja_min_cadenas', 2);

  /// Intervalo mínimo em dias entre dois disparos do diálogo nativo de avaliação.
  int get avaliacaoLojaCooldownDias =>
      _obterIntComPadrao('avaliacao_loja_cooldown_dias', 120);

  /// Pausa em dias após envio de feedback ou falha definitiva de croqui.
  int get avaliacaoLojaCooldownAtritoDias =>
      _obterIntComPadrao('avaliacao_loja_cooldown_atrito_dias', 14);

  /// Período em dias de supressão automática após clique no atalho manual da loja.
  int get avaliacaoLojaSilencioManualDias =>
      _obterIntComPadrao('avaliacao_loja_silencio_manual_dias', 365);

  /// Impede novo convite nativo enquanto a versão instalada for igual à última solicitada.
  bool get avaliacaoLojaBloquearMesmaVersao =>
      _obterBoolComPadrao('avaliacao_loja_bloquear_mesma_versao', true);

  /// URL do endpoint seguro de feedback do aplicativo (Edge Function Supabase).
  ///
  /// Exige esquema `https://` e domínio oficial autorizado (`*.supabase.co` ou
  /// `*.arestaclimb.com`). Valores inválidos são reportados ao Sentry via [AppLogger]
  /// e substituídos por [NetworkConstants.kDefaultFeedbackEdgeFunctionUrl].
  String get feedbackEdgeFunctionUrl {
    final value = getString('feedback_edge_function_url').trim();
    if (value.isEmpty) {
      return NetworkConstants.kDefaultFeedbackEdgeFunctionUrl;
    }
    final uriValidada = _validarUriAutorizada(value, permitirSupabase: true);
    if (uriValidada != null) {
      return uriValidada.toString();
    }
    AppLogger.instance.logError(
      '🔧 [RemoteConfig] feedback_edge_function_url remota rejeitada fora de domínio oficial autorizado: $value',
      stackTrace: StackTrace.current,
    );
    return NetworkConstants.kDefaultFeedbackEdgeFunctionUrl;
  }

  /// URL base do servidor de dados de escalada (Cloudflare Serving).
  ///
  /// Exige esquema `https://` e domínio oficial `arestaclimb.com` ou subdomínio
  /// `*.arestaclimb.com`. Valores inválidos são reportados ao Sentry via [AppLogger]
  /// e substituídos por [NetworkConstants.kDefaultServingBaseUrl].
  String get servingBaseUrl {
    final value = getString('serving_base_url').trim();
    if (value.isEmpty) {
      return NetworkConstants.kDefaultServingBaseUrl;
    }
    final uriValidada = _validarUriAutorizada(value);
    if (uriValidada != null) {
      return uriValidada.toString().replaceFirst(RegExp(r'/+$'), '');
    }
    AppLogger.instance.logError(
      '🔧 [RemoteConfig] serving_base_url remota rejeitada fora de domínio oficial autorizado: $value',
      stackTrace: StackTrace.current,
    );
    return NetworkConstants.kDefaultServingBaseUrl;
  }

  /// URL de convite para a comunidade oficial do WhatsApp.
  String get whatsappCommunityUrl {
    final value = getString('whatsapp_community_url');
    return value.isNotEmpty
        ? value
        : NetworkConstants.kDefaultWhatsappCommunityUrl;
  }

  static String _dominioRaizCanonica(String urlPadrao) {
    final partes = Uri.parse(urlPadrao).host.toLowerCase().split('.');
    return partes.sublist(partes.length - 2).join('.');
  }

  static Uri? _validarUriAutorizada(
    String urlCandidata, {
    bool permitirSupabase = false,
  }) {
    final uri = Uri.tryParse(urlCandidata);
    if (uri == null ||
        uri.scheme != 'https' ||
        !uri.hasAuthority ||
        uri.userInfo.isNotEmpty) {
      return null;
    }
    final host = uri.host.toLowerCase();
    final raizAresta = _dominioRaizCanonica(
      NetworkConstants.kDefaultServingBaseUrl,
    );
    if (host == raizAresta || host.endsWith('.$raizAresta')) {
      return uri;
    }
    if (permitirSupabase) {
      final sufixoSupabase =
          '.${_dominioRaizCanonica(NetworkConstants.kDefaultSupabaseUrl)}';
      if (host.endsWith(sufixoSupabase)) {
        return uri;
      }
    }
    return null;
  }

  static String? _extrairOrigemSupabaseAutorizada(String urlCandidata) =>
      _validarUriAutorizada(urlCandidata, permitirSupabase: true)?.origin;

  /// URL base do projeto Supabase para autenticação e sincronização.
  ///
  /// Exige esquema `https://` e domínio oficial autorizado (`*.supabase.co` ou
  /// `*.arestaclimb.com`). Valores inválidos são reportados ao Sentry via [AppLogger]
  /// e substituídos por [NetworkConstants.kDefaultSupabaseUrl].
  String get supabaseUrl {
    final value = getString('supabase_url').trim();
    if (value.isNotEmpty) {
      final origemValidada = _extrairOrigemSupabaseAutorizada(value);
      if (origemValidada != null) {
        return origemValidada;
      }
      AppLogger.instance.logError(
        '🔧 [RemoteConfig] supabase_url remota rejeitada fora de domínio oficial autorizado: $value',
        stackTrace: StackTrace.current,
      );
      return NetworkConstants.kDefaultSupabaseUrl;
    }
    final feedbackRemoto = getString('feedback_edge_function_url').trim();
    if (feedbackRemoto.isNotEmpty &&
        feedbackRemoto != NetworkConstants.kDefaultFeedbackEdgeFunctionUrl) {
      final origemFeedback = _extrairOrigemSupabaseAutorizada(feedbackRemoto);
      if (origemFeedback != null) {
        return origemFeedback;
      }
      AppLogger.instance.logError(
        '🔧 [RemoteConfig] Origem de feedback_edge_function_url rejeitada para supabaseUrl: $feedbackRemoto',
        stackTrace: StackTrace.current,
      );
    }
    return NetworkConstants.kDefaultSupabaseUrl;
  }

  /// Chave pública anônima (`anon` key) do Supabase provida via Remote Config.
  String get supabaseAnonKey {
    final value = getString('supabase_anon_key').trim();
    return value.isNotEmpty ? value : NetworkConstants.kDefaultSupabaseAnonKey;
  }

  /// URL combinada do servidor de dados com a versão atual de dados.
  String get officialServerUrl =>
      '$servingBaseUrl/v${NetworkConstants.kDataVersion}';
}
