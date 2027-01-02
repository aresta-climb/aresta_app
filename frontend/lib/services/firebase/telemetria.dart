// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';
import '../../utils/matematica_layout_segura.dart';
import '../feedback/gravador_breadcrumbs.dart';
import 'app_logger.dart';
import 'classificador_dispositivo.dart';
import 'construtor_parametros_telemetria.dart';
import 'formatador_aviso_telemetria.dart';

/// Serviço responsável por disparar eventos de telemetria para o Firebase Analytics.
class TelemetryService {
  TelemetryService._privateConstructor();

  static TelemetryService instance = TelemetryService._privateConstructor();

  @visibleForTesting
  FirebaseAnalytics? debugAnalytics;

  ControladorThrottleAvisos _throttleAvisos = ControladorThrottleAvisos();

  FirebaseAnalytics? get _analytics =>
      debugAnalytics ??
      (AppLogger.firebaseInicializado ? FirebaseAnalytics.instance : null);

  @visibleForTesting
  static void resetForTesting() {
    instance = TelemetryService._privateConstructor();
  }

  /// Inicializa e configura a coleta do Firebase Analytics.
  ///
  /// Em modo release oficial (`!isDebug`), conecta [AppLogger.aoRegistrarAviso] para
  /// encaminhar avisos operacionais estruturados como eventos `aviso_operacional` ao GA4
  /// com higienização PII e controle de frequência (*throttle*).
  Future<void> initialize({
    bool? isDebugMode,
    FirebaseAnalytics? analyticsInstance,
    ControladorThrottleAvisos? controladorThrottleAvisos,
  }) async {
    final isDebug = isDebugMode ?? kModoDesenvolvimento;
    final analytics = analyticsInstance ?? _analytics;
    if (controladorThrottleAvisos != null) {
      _throttleAvisos = controladorThrottleAvisos;
    }
    if (analytics == null) {
      AppLogger.instance.logAviso(
        '📊 [Telemetry] Firebase não inicializado. Telemetria nativa desativada.',
        origem: 'telemetria',
        acao: 'firebase_nao_inicializado',
      );
      return;
    }

    if (isDebug) {
      AppLogger.instance.aoRegistrarAviso = null;
      try {
        await analytics.setAnalyticsCollectionEnabled(false);
        AppLogger.instance.logInfo(
          '📊 [Telemetry] Modo debug detectado: coleta do Firebase Analytics desativada.',
        );
      } catch (e, stackTrace) {
        AppLogger.instance.logError(
          '⚠️ [Telemetry] Erro ao desativar coleta do Firebase Analytics',
          error: e,
          stackTrace: stackTrace,
        );
      }
      return;
    }

    AppLogger.instance.aoRegistrarAviso =
        ({
          required String origem,
          required String acao,
          required String mensagem,
        }) {
          _despacharAvisoOperacional(
            analytics: analytics,
            origem: origem,
            acao: acao,
            mensagem: mensagem,
          );
        };
  }

  void _despacharAvisoOperacional({
    required FirebaseAnalytics analytics,
    required String origem,
    required String acao,
    required String mensagem,
  }) {
    if (!_throttleAvisos.deveEmitir(origem, acao)) return;
    final parametros = ConstrutorParametrosTelemetria.construirAvisoOperacional(
      origem: origem,
      acao: acao,
      mensagem: mensagem,
    );
    dispararSemAguardar(
      analytics.logEvent(
        name: 'aviso_operacional',
        parameters: parametros,
      ),
      aoCapturarErro: (erro, stackTrace) {
        AppLogger.instance.logError(
          '⚠️ [Telemetry] Erro ao enviar aviso operacional para o Analytics',
          error: erro,
          stackTrace: stackTrace,
        );
      },
    );
  }

  Future<void> _logEvent(String name, [Map<String, Object>? parameters]) async {
    final Map<String, Object>? parametrosEnriquecidos;
    if (parameters != null && parameters.containsKey('duracao_ms')) {
      parametrosEnriquecidos = <String, Object>{
        'tier_dispositivo': ClassificadorDispositivo.instancia.tierDispositivo,
        'ram_gb': ClassificadorDispositivo.instancia.ramGb,
        ...parameters,
      };
    } else {
      parametrosEnriquecidos = parameters;
    }
    GravadorBreadcrumbs.instance.registrar(
      evento: name,
      parametros: parametrosEnriquecidos,
    );
    AppLogger.instance.logInfo(
      '📈 [Telemetry] Evento disparado: $name | Parâmetros: $parametrosEnriquecidos',
    );
    final analytics = _analytics;
    if (analytics == null) return;
    try {
      await analytics.logEvent(name: name, parameters: parametrosEnriquecidos);
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        '⚠️ [Telemetry] Erro ao enviar evento (Firebase pronto?)',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  Future<String?> getAppInstanceId() async {
    final analytics = _analytics;
    if (analytics == null) return null;
    try {
      return await analytics.appInstanceId;
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        '⚠️ [Telemetry] Erro ao obter appInstanceId',
        error: e,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  Future<void> logAcaoExplorar(String idCroqui, String acao) =>
      _logEvent('acao_explorar', {'id_croqui': idCroqui, 'acao': acao});

  Future<void> logAtualizarCroqui(
    String idCroqui,
    String versao,
    String timestampAtualizacao,
  ) => _logEvent('atualizar_croqui', {
    'id_croqui': idCroqui,
    'versao': versao,
    'timestamp_atualizacao': timestampAtualizacao,
  });

  Future<void> logAcaoCroqui(
    String idCroqui,
    String acao, {
    String? origem,
    String? modoAcesso,
    bool? primeiraVisita,
    int? duracaoMs,
    String? detalhe,
  }) => _logEvent(
    'acao_croqui',
    ConstrutorParametrosTelemetria.construirAcaoCroqui(
      idCroqui,
      acao,
      origem: origem,
      modoAcesso: modoAcesso,
      primeiraVisita: primeiraVisita,
      duracaoMs: duracaoMs,
      detalhe: detalhe,
    ),
  );

  Future<void> logAbrirSetor(
    String idCroqui,
    String nomeSetor, {
    String? modoAcesso,
    int? duracaoMs,
  }) => _logEvent(
    'abrir_setor',
    ConstrutorParametrosTelemetria.construirAbrirSetor(
      idCroqui,
      nomeSetor,
      modoAcesso: modoAcesso,
      duracaoMs: duracaoMs,
    ),
  );

  Future<void> logAbrirGrupo(
    String idCroqui,
    String nomeGrupo, {
    String? modoAcesso,
    int? duracaoMs,
  }) => _logEvent(
    'abrir_grupo',
    ConstrutorParametrosTelemetria.construirAbrirGrupo(
      idCroqui,
      nomeGrupo,
      modoAcesso: modoAcesso,
      duracaoMs: duracaoMs,
    ),
  );

  Future<void> logAbrirMapa(
    String idCroqui,
    String nomeSetor, {
    String? modoAcesso,
    String? origemImagem,
    int? duracaoMs,
  }) => _logEvent(
    'abrir_mapa',
    ConstrutorParametrosTelemetria.construirAbrirMapa(
      idCroqui,
      nomeSetor,
      modoAcesso: modoAcesso,
      origemImagem: origemImagem,
      duracaoMs: duracaoMs,
    ),
  );

  Future<void> logAcaoEscalada(
    String idCroqui,
    String nomeSetor,
    String nomeEscalada,
    String acao,
    String origem, {
    String? modoAcesso,
    int? duracaoMs,
  }) => _logEvent(
    'acao_escalada',
    ConstrutorParametrosTelemetria.construirAcaoEscalada(
      idCroqui,
      nomeSetor,
      nomeEscalada,
      acao,
      origem,
      modoAcesso: modoAcesso,
      duracaoMs: duracaoMs,
    ),
  );

  Future<void> logNavegarAba(String acao) =>
      _logEvent('navegar_aba', {'acao': acao});

  Future<void> logBuscaCroquis(String query, int numeroResultados) =>
      _logEvent('busca_croquis', {
        'query': query,
        'numero_resultados': numeroResultados,
      });

  Future<void> logBuscaEscaladas(
    String query,
    int numeroResultados,
    String idCroqui,
  ) => _logEvent('busca_escaladas', {
    'query': query,
    'numero_resultados': numeroResultados,
    'id_croqui': idCroqui,
  });

  Future<void> logSincronizarApp({required String acao}) =>
      _logEvent('sincronizar_app', {'acao': acao});

  Future<void> logResultadoSincronizacao(String status) =>
      _logEvent('resultado_sincronizacao', {'acao': status});

  Future<void> logNavegacaoHierarquica(String idCroqui, String destino) =>
      _logEvent('navegacao_hierarquica_mapa', {
        'id_croqui': idCroqui,
        'acao': destino,
      });

  Future<void> logLinkExterno(String url, String origem, {String? detalhe}) =>
      _logEvent('link_externo', {
        'acao': 'abrir_link_externo',
        'url': url,
        'origem': origem,
        'detalhe': detalhe ?? url,
      });

  Future<void> logAcaoIndiceEscaladas(
    String idCroqui,
    String acao, {
    required String modalidade,
    String? detalhe,
  }) => _logEvent(
    'acao_indice_escaladas',
    ConstrutorParametrosTelemetria.construirAcaoIndiceEscaladas(
      idCroqui,
      acao,
      modalidade: modalidade,
      detalhe: detalhe,
    ),
  );

  Future<void> logDeepLinkAberto({
    required String idCroqui,
    required String destino,
    required bool sucesso,
    String? tipoStart,
    String? origemLink,
    bool? abrirMapa,
    String? motivoErro,
    String? modoAcesso,
    int? duracaoMs,
    Map<String, String>? parametrosUtm,
  }) => _logEvent(
    'deep_link_aberto',
    ConstrutorParametrosTelemetria.construirDeepLinkAberto(
      idCroqui: idCroqui,
      destino: destino,
      sucesso: sucesso,
      tipoStart: tipoStart,
      origemLink: origemLink,
      abrirMapa: abrirMapa,
      motivoErro: motivoErro,
      modoAcesso: modoAcesso,
      duracaoMs: duracaoMs,
      parametrosUtm: parametrosUtm,
    ),
  );

  Future<void> logPerformanceAberturaApp({
    required String tipoStart,
    required String destino,
    required int duracaoMs,
  }) => _logEvent('performance_abertura_app', {
    'tipo_start': tipoStart,
    'destino': destino,
    'acao': destino,
    'origem': tipoStart,
    'duracao_ms': duracaoMs,
  });

  Future<void> logPerformanceSyncIndex({
    required String fase,
    required int duracaoMs,
    String? statusHttp,
    String? origem,
    String? modo,
    bool? teveAtualizacao,
    int? qtdPicosAtualizados,
    int? qtdThumbs,
  }) => _logEvent(
    'performance_sync_index',
    ConstrutorParametrosTelemetria.construirPerformanceSyncIndex(
      fase: fase,
      duracaoMs: duracaoMs,
      statusHttp: statusHttp,
      origem: origem,
      modo: modo,
      teveAtualizacao: teveAtualizacao,
      qtdPicosAtualizados: qtdPicosAtualizados,
      qtdThumbs: qtdThumbs,
    ),
  );

  Future<void> logAcaoBetaAberto(
    String acao, {
    String? origem,
    String? canal,
    String? detalhe,
  }) => _logEvent(
    'acao_beta_aberto',
    ConstrutorParametrosTelemetria.construirAcaoBetaAberto(
      acao,
      origem: origem,
      canal: canal,
      detalhe: detalhe,
    ),
  );

  Future<void> logApoioPix(String idCroqui) => _logEvent('apoio_pico', {
    'id_croqui': idCroqui,
    'acao': 'copiar_pix',
    'origem': 'apoie_pico',
  });

  Future<void> logAcaoGuardiaoSaida(String idCroqui, String acao) =>
      _logEvent('guardiao_saida', {
        'id_croqui': idCroqui,
        'acao': acao,
        'origem': 'guardiao_saida',
        'modo_acesso': 'online',
      });

  Future<void> logSalvarOfflineBanner(String idCroqui) =>
      _logEvent('banner_modo_online', {
        'id_croqui': idCroqui,
        'acao': 'banner_salvar_offline',
        'origem': 'banner_online',
        'modo_acesso': 'online',
      });

  Future<void> logNavegacaoPicoHub(String idCroqui, String secao) =>
      _logEvent('navegacao_pico_hub', {
        'id_croqui': idCroqui,
        'acao': secao,
        'origem': 'pico_hub',
      });

  Future<void> logAlterarOrdenacao(String contexto, String modo) =>
      _logEvent('alterar_ordenacao', {
        'acao': 'alterar_ordenacao',
        'origem': contexto,
        'detalhe': modo,
      });

  Future<void> logAcaoConfiguracoes(String acao) =>
      _logEvent('acao_configuracoes', {'acao': acao});

  Future<void> logAcaoFeedback(
    String acao, {
    String? origem,
    String? tipoFeedback,
    String? idCroqui,
    bool? temCroqui,
    int? qtdCaracteres,
    String? dispatcher,
    String? status,
    String? motivoErro,
    String? detalhe,
    int? qtdPendentes,
  }) => _logEvent(
    'acao_feedback',
    ConstrutorParametrosTelemetria.construirAcaoFeedback(
      acao,
      origem: origem,
      tipoFeedback: tipoFeedback,
      idCroqui: idCroqui,
      temCroqui: temCroqui,
      qtdCaracteres: qtdCaracteres,
      dispatcher: dispatcher,
      status: status,
      motivoErro: motivoErro,
      detalhe: detalhe,
      qtdPendentes: qtdPendentes,
    ),
  );

  Future<void> logDatabaseMigrationScreenOpened() =>
      _logEvent('migracao_db', {'acao': 'aberta_tela_migracao'});

  Future<void> logDatabaseMigrationTryAgain() => _logEvent('migracao_db', {
    'acao': 'tentar_novamente_clicado_tela_migracao',
  });

  Future<void> logAppVersionHardBlock() =>
      _logEvent('migracao_db', {'acao': 'tela_hard_block_mostrada'});

  Future<void> logAppVersionSoftBlock() =>
      _logEvent('migracao_db', {'acao': 'banner_soft_block_mostrado'});

  Future<void> logAppVersionRecommendedUpdate() =>
      _logEvent('migracao_db', {'acao': 'banner_versao_recomendada_mostrado'});

  Future<void> logCompartilharEntidade({
    required String idCroqui,
    required String tipoEntidade,
    required String uid,
    bool abrirMapa = false,
    String formato = 'link',
  }) => _logEvent(
    'compartilhar_entidade',
    ConstrutorParametrosTelemetria.construirCompartilharEntidade(
      idCroqui: idCroqui,
      tipoEntidade: tipoEntidade,
      uid: uid,
      abrirMapa: abrirMapa,
      formato: formato,
    ),
  );

  Future<void> logFluidezSessaoTela({
    required String tela,
    String? idCroqui,
    required int duracaoMs,
    required int totalFrames,
    required int framesJank,
    required int taxaJankPct,
    required int p95UiMs,
    required int p95RasterMs,
  }) => _logEvent(
    'fluidez_sessao_tela',
    ConstrutorParametrosTelemetria.construirFluidezSessaoTela(
      tela: tela,
      idCroqui: idCroqui,
      duracaoMs: duracaoMs,
      totalFrames: totalFrames,
      framesJank: framesJank,
      taxaJankPct: taxaJankPct,
      p95UiMs: p95UiMs,
      p95RasterMs: p95RasterMs,
    ),
  );

  Future<void> logAcaoAvaliacaoLoja({
    required String acao,
    required String plataforma,
    String? gatilho,
    String? trilhaAcoes,
    int? diasUsoApp,
    int? diasCroqui,
    int? totalCadenas,
    String? versaoApp,
    String? origem,
    bool? sucesso,
    String? codigoErro,
    String? motivo,
  }) => _logEvent(
    'acao_avaliacao_loja',
    ConstrutorParametrosTelemetria.construirAcaoAvaliacaoLoja(
      acao: acao,
      plataforma: plataforma,
      gatilho: gatilho,
      trilhaAcoes: trilhaAcoes,
      diasUsoApp: diasUsoApp,
      diasCroqui: diasCroqui,
      totalCadenas: totalCadenas,
      versaoApp: versaoApp,
      origem: origem,
      sucesso: sucesso,
      codigoErro: codigoErro,
      motivo: motivo,
    ),
  );

  Future<void> logEvento(String nome, {Map<String, Object>? parametros}) =>
      _logEvent(nome, parametros);
}
