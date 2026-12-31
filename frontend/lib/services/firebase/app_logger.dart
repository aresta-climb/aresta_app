// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import '../../utils/matematica_layout_segura.dart';
import '../http/cliente_http_aresta.dart';

/// Indica se a compilação em modo release foi marcada como execução local (`--dart-define=RELEASE_LOCAL=true`),
/// permitindo testar o binário AOT/R8 de produção assinado com `debug.keystore` sem acionar o Play Integrity.
const bool kReleaseLocal = bool.fromEnvironment('RELEASE_LOCAL');

/// Indica se o aplicativo está rodando em modo de produção oficial (`kReleaseMode` ativo e fora de [kReleaseLocal]).
const bool kModoReleaseOficial = kReleaseMode && !kReleaseLocal;

/// Indica se o aplicativo está em modo de desenvolvimento ou validação local (`!kReleaseMode` ou [kReleaseLocal]).
const bool kModoDesenvolvimento = !kModoReleaseOficial;

/// Contrato para exceções de domínio ou transporte que transportam o código de status HTTP
/// retornado pelo servidor, permitindo que [AppLogger.isFalhaConexaoOuTimeout] diferencie
/// indisponibilidades transitórias (`408`, `429`, `502`, `503`, `504`) de falhas definitivas
/// (`400`, `401`, `403`, `404`, `422`, `500`).
abstract interface class ExcecaoComStatusHttp {
  /// Código de status HTTP retornado pelo servidor, quando aplicável.
  int? get codigoStatusHttp;
}

/// Serviço para centralizar logs de erro silenciosos, falhas críticas e mensagens informativas do aplicativo.
/// No modo de debug, as mensagens e erros são impressos no console local para facilidade de diagnóstico.
/// Tanto em desenvolvimento quanto em produção (release):
/// - Mensagens informativas e avisos são registrados como breadcrumbs via [FirebaseCrashlytics.instance.log]
///   e [Sentry.addBreadcrumb].
/// - Erros operacionais e falhas fatais são enviados ao Firebase Crashlytics e ao Sentry com [StackTrace] obrigatório.
class AppLogger {
  AppLogger._privateConstructor();
  static AppLogger instance = AppLogger._privateConstructor();

  @visibleForTesting
  static void resetForTesting() {
    instance = AppLogger._privateConstructor();
  }

  @visibleForTesting
  bool? debugModeOverride;

  /// Permite exercitar em testes unitários os caminhos de verificação de inicialização
  /// (`false`) ou de chamada direta aos SDKs nativos (`true`).
  @visibleForTesting
  bool? ignorarAmbienteDeTestesOverride;

  @visibleForTesting
  Future<void> Function(
    dynamic,
    StackTrace?, {
    dynamic reason,
    bool printDetails,
    bool fatal,
  })?
  crashlyticsOverride;

  @visibleForTesting
  void Function(String)? crashlyticsLogOverride;

  @visibleForTesting
  void Function(Breadcrumb)? sentryBreadcrumbOverride;

  @visibleForTesting
  Future<void> Function(
    dynamic, {
    StackTrace? stackTrace,
    String? reason,
    bool fatal,
    Map<String, Map<String, dynamic>>? contextosExtras,
    List<String>? fingerprint,
  })?
  sentryCaptureOverride;

  /// Callback opcional invocado sempre que [logAviso] registra um aviso operacional,
  /// permitindo que o [TelemetryService] encaminhe avisos estruturados ao GA4 sem
  /// acoplamento circular.
  void Function({
    required String origem,
    required String acao,
    required String mensagem,
  })?
  aoRegistrarAviso;

  bool _notificandoAviso = false;

  /// Callback opcional invocado sempre que [logError] ou [logCrash] registra uma falha,
  /// permitindo que oráculos de teste (como o Robô Caótico) detectem erros tratados por `try/catch`.
  @visibleForTesting
  void Function(
    Object erro,
    StackTrace stackTrace,
    String mensagem, {
    required bool fatal,
  })?
  aoRegistrarErroOuCrash;

  /// Indica se a execução atual está rodando sob o ambiente de testes do Flutter (`flutter test`).
  static bool get estaEmAmbienteDeTestes =>
      Platform.environment.containsKey('FLUTTER_TEST');

  /// Verifica se o SDK do Firebase foi devidamente inicializado pela aplicação (`initFirebase`).
  static bool get firebaseInicializado {
    try {
      return Firebase.apps.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// Determina se o envio para o Crashlytics pode ser realizado com segurança.
  /// Nunca tenta acessar canais nativos do Crashlytics durante testes automatizados
  /// sem override explícito ou quando o Firebase não tiver sido inicializado.
  bool _podeAcessarCrashlytics({bool ehLog = false}) {
    if (ehLog && crashlyticsLogOverride != null) return true;
    if (!ehLog && crashlyticsOverride != null) return true;
    if (ignorarAmbienteDeTestesOverride == true) return true;

    // Em testes automatizados, previne chamadas a plugins nativos não inicializados
    if (ignorarAmbienteDeTestesOverride == null && estaEmAmbienteDeTestes) {
      return false;
    }

    // Em execução real de dev ou release, só acessa se o Firebase estiver inicializado
    return firebaseInicializado;
  }

  /// Determina se o envio para o Sentry pode ser realizado.
  bool _podeAcessarSentry({bool ehBreadcrumb = false}) {
    if (ehBreadcrumb && sentryBreadcrumbOverride != null) return true;
    if (!ehBreadcrumb && sentryCaptureOverride != null) return true;
    if (ignorarAmbienteDeTestesOverride == true) return true;
    if (ignorarAmbienteDeTestesOverride == null && estaEmAmbienteDeTestes) {
      return false;
    }
    return Sentry.isEnabled;
  }

  /// Registra um breadcrumb no Sentry (ou no override de teste configurado).
  void _registrarBreadcrumbSentry(String mensagem, SentryLevel nivel) {
    if (!_podeAcessarSentry(ehBreadcrumb: true)) return;

    try {
      final breadcrumb = Breadcrumb(
        message: mensagem,
        level: nivel,
        timestamp: DateTime.now().toUtc(),
      );
      if (sentryBreadcrumbOverride != null) {
        sentryBreadcrumbOverride!(breadcrumb);
      } else {
        Sentry.addBreadcrumb(breadcrumb);
      }
    } catch (e) {
      debugPrint('⚠️ [AppLogger] Erro ao enviar breadcrumb para Sentry: $e');
    }
  }

  /// Configura o escopo do evento Sentry com nível de severidade, contexto da falha,
  /// eventuais contextos estruturados extras (como `receita_robo_caotico`) e [fingerprint]
  /// explícito para agrupamento estável entre chamadores distintos.
  @visibleForTesting
  static void configurarEscopoSentry(
    Scope scope,
    String contextMessage, {
    required bool fatal,
    Map<String, Map<String, dynamic>>? contextosExtras,
    List<String>? fingerprint,
  }) {
    scope.level = fatal ? SentryLevel.fatal : SentryLevel.error;
    scope.setContexts('contexto_erro', {
      'mensagem': contextMessage,
      'fatal': fatal,
    });
    if (contextosExtras != null) {
      for (final entrada in contextosExtras.entries) {
        scope.setContexts(entrada.key, entrada.value);
      }
    }
    if (fingerprint != null && fingerprint.isNotEmpty) {
      scope.fingerprint = List<String>.unmodifiable(fingerprint);
    }
  }

  final Set<Future<void>> _enviosSentryPendentes = <Future<void>>{};

  /// Registra um futuro de envio ao Sentry para permitir flush determinístico
  /// antes do encerramento de isolates de curta duração (como o WorkManager).
  void _rastrearEnvioSentry(Future<dynamic> futuro) {
    late final Future<void> tarefa;
    tarefa = futuro
        .then<void>(
          (_) {},
          onError: (Object e) {
            debugPrint(
              '⚠️ [AppLogger] Erro assíncrono ao enviar exceção para Sentry: $e',
            );
          },
        )
        .whenComplete(() {
          _enviosSentryPendentes.remove(tarefa);
        });
    _enviosSentryPendentes.add(tarefa);
  }

  /// Aguarda a conclusão de todas as capturas assíncronas pendentes ao Sentry.
  ///
  /// Deve ser invocado antes de `Sentry.close()` em isolates de curta duração
  /// (como o `callbackDispatcher` do WorkManager) para evitar descarte de erros
  /// em voo quando o sistema operacional encerra a tarefa em segundo plano.
  Future<void> aguardarEnviosSentryPendentes() async {
    while (_enviosSentryPendentes.isNotEmpty) {
      await Future.wait(List<Future<void>>.of(_enviosSentryPendentes));
    }
  }

  /// Registra uma exceção no Sentry (ou no override de teste configurado).
  void _registrarExcecaoSentry(
    String contextMessage, {
    required dynamic excecao,
    required StackTrace stackTrace,
    required bool fatal,
    Map<String, Map<String, dynamic>>? contextosExtras,
    List<String>? fingerprint,
  }) {
    if (!_podeAcessarSentry(ehBreadcrumb: false)) return;

    try {
      if (sentryCaptureOverride != null) {
        final futuro = sentryCaptureOverride!(
          excecao,
          stackTrace: stackTrace,
          reason: contextMessage,
          fatal: fatal,
          contextosExtras: contextosExtras,
          fingerprint: fingerprint,
        );
        _rastrearEnvioSentry(futuro);
      } else {
        final futuro = Sentry.captureException(
          excecao,
          stackTrace: stackTrace,
          withScope: (scope) => configurarEscopoSentry(
            scope,
            contextMessage,
            fatal: fatal,
            contextosExtras: contextosExtras,
            fingerprint: fingerprint,
          ),
        );
        _rastrearEnvioSentry(futuro);
      }
    } catch (e) {
      debugPrint('⚠️ [AppLogger] Erro ao enviar exceção para Sentry: $e');
    }
  }

  /// Registra uma mensagem informativa de ciclo de vida ou operação.
  /// No modo debug, imprime no console local com prefixo informativo.
  /// Registra a mensagem como breadcrumb no Firebase Crashlytics e no Sentry tanto em desenvolvimento quanto em produção.
  void logInfo(String mensagem) {
    final isDebug = debugModeOverride ?? kModoDesenvolvimento;
    if (isDebug) {
      debugPrint('ℹ️ [AppLogger] $mensagem');
    }

    _registrarBreadcrumbSentry(mensagem, SentryLevel.info);

    if (!_podeAcessarCrashlytics(ehLog: true)) return;

    try {
      if (crashlyticsLogOverride != null) {
        crashlyticsLogOverride!(mensagem);
      } else {
        FirebaseCrashlytics.instance.log(mensagem);
      }
    } catch (e) {
      debugPrint('⚠️ [AppLogger] Erro ao enviar log para Crashlytics: $e');
    }
  }

  /// Registra uma mensagem de aviso operacional estruturada.
  ///
  /// Exige [origem] e [acao] curtos em `snake_case` (baixa cardinalidade) para alimentar
  /// de forma segura o evento `aviso_operacional` no GA4 via [aoRegistrarAviso].
  /// No modo debug, imprime no console local com prefixo de aviso.
  /// Em produção, registra breadcrumb contextual no Firebase Crashlytics e no Sentry
  /// sem abrir issues de erro.
  void logAviso(
    String mensagem, {
    required String origem,
    required String acao,
  }) {
    final isDebug = debugModeOverride ?? kModoDesenvolvimento;
    if (isDebug) {
      debugPrint('⚠️ [AppLogger AVISO][$origem/$acao] $mensagem');
    }

    final textoLog = '⚠️ AVISO [$origem/$acao]: $mensagem';
    _registrarBreadcrumbSentry(textoLog, SentryLevel.warning);

    final observadorAviso = aoRegistrarAviso;
    if (observadorAviso != null && !_notificandoAviso) {
      _notificandoAviso = true;
      try {
        observadorAviso(origem: origem, acao: acao, mensagem: mensagem);
      } catch (e) {
        debugPrint('⚠️ [AppLogger] Erro ao notificar aviso para telemetria: $e');
      } finally {
        _notificandoAviso = false;
      }
    }

    if (!_podeAcessarCrashlytics(ehLog: true)) return;

    try {
      if (crashlyticsLogOverride != null) {
        crashlyticsLogOverride!(textoLog);
      } else {
        FirebaseCrashlytics.instance.log(textoLog);
      }
    } catch (e) {
      debugPrint('⚠️ [AppLogger] Erro ao enviar aviso para Crashlytics: $e');
    }
  }

  static final RegExp _padraoHashHexadecimal = RegExp(
    r'\b[0-9a-f]{32,64}\b',
    caseSensitive: false,
  );

  static final RegExp _padraoCodigoStatusHttp = RegExp(
    r'(?:\b(?:http(?:/\d(?:\.\d)?)?|status)\s*[:=/]?\s*|\(\s*)([1-5]\d{2})\b',
    caseSensitive: false,
  );

  static final RegExp _padraoStatusTransitorioContextual = RegExp(
    r'\b(?:http(?:/\d(?:\.\d)?)?|status|code|codigo|código|erro|error)\s*[:=/]?\s*(?:408|429|502|503|504)\b'
    r'|\(\s*(?:408|429|502|503|504)\s*\)'
    r'|\b(?:408|429|502|503|504)\s+(?:bad gateway|service unavailable|gateway timeout|too many requests|request timeout)\b',
    caseSensitive: false,
  );

  static int? _extrairCodigoStatusHttp(String textoSemHashes) {
    final correspondencia = _padraoCodigoStatusHttp.firstMatch(textoSemHashes);
    if (correspondencia == null) return null;
    return int.parse(correspondencia.group(1)!);
  }

  /// Gera um fingerprint determinístico para agrupar falhas equivalentes de rede/sincronização
  /// no Sentry independentemente do ViewModel ou pilha de chamada que acionou o serviço.
  ///
  /// Normaliza a URI mantendo apenas `host + path` (removendo query strings voláteis como
  /// `?slot=eq.atual` ou cache-busters `?t=...`) e extrai o código HTTP quando disponível.
  static List<String> gerarFingerprintFalhaSync({
    required String servico,
    Object? error,
    Uri? uri,
    int? statusCode,
  }) {
    final tipo = error != null ? error.runtimeType.toString() : 'ErroSincronizacao';
    final uriEfetiva = uri ?? (error is HttpException ? error.uri : null);
    final rota = uriEfetiva != null
        ? '${uriEfetiva.host}${uriEfetiva.path}'
        : 'sem-uri';
    var codigo = statusCode;
    if (codigo == null && error is ExcecaoComStatusHttp) {
      codigo = error.codigoStatusHttp;
    }
    if (codigo == null && error != null) {
      final texto = (error is HttpException ? error.message : error.toString())
          .replaceAll(_padraoHashHexadecimal, '');
      codigo = _extrairCodigoStatusHttp(texto);
    }
    final statusRotulo = codigo != null ? 'http-$codigo' : 'sem-status';
    return List<String>.unmodifiable(<String>[servico, tipo, rota, statusRotulo]);
  }

  /// Indica se [codigo] representa uma falha HTTP transitória de gateway, timeout ou rate-limit.
  static bool isCodigoHttpTransitorio(int codigo) =>
      codigo == 408 ||
      codigo == 429 ||
      codigo == 502 ||
      codigo == 503 ||
      codigo == 504;

  /// Verifica se o erro ou mensagem descreve uma falha transitória de conectividade,
  /// timeout de socket, instabilidade de gateway/servidor (HTTP 408, 429, 502, 503, 504) ou
  /// falha de transporte nos SDKs nativos do Firebase (Installations, Remote Config e App Check)
  /// e na pilha `NSURLErrorDomain` / `CFNetwork` quando o dispositivo encontra-se offline.
  static bool isFalhaConexaoOuTimeout(dynamic error) {
    if (error == null) return false;

    // 1. Códigos numéricos diretos de status HTTP transitório
    if (error is int) {
      return isCodigoHttpTransitorio(error);
    }

    // 2. Exceções tipadas que carregam código de status HTTP explícito
    if (error is ExcecaoComStatusHttp && error.codigoStatusHttp != null) {
      return isCodigoHttpTransitorio(error.codigoStatusHttp!);
    }

    // 3. HttpException: inspeciona se há código HTTP na mensagem antes de tratar como transporte puro
    if (error is HttpException) {
      final mensagemLimpa = error.message.replaceAll(_padraoHashHexadecimal, '');
      final codigoHttp = _extrairCodigoStatusHttp(mensagemLimpa);
      if (codigoHttp != null) {
        return isCodigoHttpTransitorio(codigoHttp);
      }
      return true;
    }

    // 4. Tipos de exceção conhecidos de transporte/socket do Dart/HTTP
    if (error is TimeoutException ||
        error is SocketException ||
        error is HandshakeException ||
        error is CertificateException ||
        error is ClientException) {
      return true;
    }

    // 5. Códigos padronizados de indisponibilidade/rede em FirebaseException
    if (error is FirebaseException) {
      final codigo = error.code.toLowerCase();
      if (codigo == 'unavailable' ||
          codigo == 'network-request-failed' ||
          codigo == 'network_error' ||
          codigo == 'network-error' ||
          codigo == 'deadline-exceeded' ||
          codigo == 'throttled') {
        return true;
      }
    }

    // 6. Análise por mensagem textual (removendo hashes MD5/SHA-1/SHA-256 para evitar falso-positivo numérico)
    final msg = error
        .toString()
        .toLowerCase()
        .replaceAll(_padraoHashHexadecimal, '');

    final codigoExplicito = _extrairCodigoStatusHttp(msg);
    if (codigoExplicito != null) {
      return isCodigoHttpTransitorio(codigoExplicito);
    }

    // Códigos de erro HTTP transitórios em contexto explícito (Gateway/CDN/Rate-limit)
    if (_padraoStatusTransitorioContextual.hasMatch(msg) ||
        msg.contains('gateway timeout') ||
        msg.contains('bad gateway') ||
        msg.contains('service unavailable') ||
        msg.contains('too many requests')) {
      return true;
    }

    // Mensagens nativas de falha de transporte dos SDKs do Firebase (Android/iOS via Pigeon)
    if (msg.contains('firebase installations failed to get installation auth token') ||
        msg.contains('failed to get installations token') ||
        msg.contains('error while calling the backend') ||
        msg.contains('unable to connect to the server') ||
        msg.contains('fetch failed') ||
        msg.contains('fetch throttled') ||
        msg.contains('network-request-failed') ||
        msg.contains('network_error') ||
        msg.contains('network-error') ||
        msg.contains('network error') ||
        msg.contains('unavailable') ||
        msg.contains('[28404]') ||
        msg.contains('failed to retrieve an id token')) {
      return true;
    }

    return msg.contains('timeout') ||
        msg.contains('timed out') ||
        msg.contains('socketexception') ||
        msg.contains('failed host lookup') ||
        msg.contains('unable to resolve host') ||
        msg.contains('no address associated with hostname') ||
        msg.contains('network is unreachable') ||
        msg.contains('internet connection appears to be offline') ||
        msg.contains('network connection was lost') ||
        msg.contains('could not connect to the server') ||
        msg.contains('specified hostname could not be found') ||
        msg.contains('cannot find host') ||
        msg.contains('data connection is not currently allowed') ||
        msg.contains('connection refused') ||
        msg.contains('connection reset') ||
        msg.contains('connection closed') ||
        msg.contains('connection abort') ||
        msg.contains('no route to host') ||
        msg.contains('handshake') ||
        msg.contains('clientexception') ||
        msg.contains('falha de rede') ||
        msg.contains('sem conexão') ||
        msg.contains('sem conexao');
  }

  /// Registra um erro de operação no Firebase Crashlytics e no Sentry.
  /// [contextMessage] deve explicar o que falhou (ex: "Falha ao baixar imagem").
  /// [error] é a exceção original capturada.
  /// [stackTrace] é o rastreamento de pilha associado, estritamente obrigatório para diagnóstico.
  /// [fatal] indica se o erro deve ser tratado com nível de crash fatal (padrão: false).
  /// [contextosExtras] permite acoplar mapas de diagnóstico adicionais no `Scope` do Sentry.
  void logError(
    String contextMessage, {
    dynamic error,
    required StackTrace stackTrace,
    bool fatal = false,
    Map<String, Map<String, dynamic>>? contextosExtras,
    List<String>? fingerprint,
  }) {
    // Sempre imprime no console apenas para debug local.
    final prefixo = fatal ? '💥 [AppLogger CRASH]' : '🛑 [AppLogger]';
    debugPrint('$prefixo $contextMessage');
    if (error != null) debugPrint('Exception: $error');
    debugPrint('Stack: $stackTrace');

    final excecaoEfetiva = error ?? Exception(contextMessage);
    aoRegistrarErroOuCrash?.call(
      excecaoEfetiva as Object,
      stackTrace,
      contextMessage,
      fatal: fatal,
    );

    _registrarExcecaoSentry(
      contextMessage,
      excecao: excecaoEfetiva,
      stackTrace: stackTrace,
      fatal: fatal,
      contextosExtras: contextosExtras,
      fingerprint: fingerprint,
    );

    if (!_podeAcessarCrashlytics(ehLog: false)) return;

    // Envia o erro pro Crashlytics tanto em desenvolvimento quanto em produção
    try {
      if (crashlyticsOverride != null) {
        crashlyticsOverride!(
          excecaoEfetiva,
          stackTrace,
          reason: contextMessage,
          printDetails: false,
          fatal: fatal,
        );
      } else {
        FirebaseCrashlytics.instance.recordError(
          excecaoEfetiva,
          stackTrace,
          reason: contextMessage,
          printDetails: false,
          fatal: fatal,
        );
      }
    } catch (e) {
      // Se falhar o envio para o Crashlytics (ex: Firebase não inicializado), loga localmente
      debugPrint('⚠️ [AppLogger] Erro ao enviar log para Crashlytics: $e');
    }
  }

  /// Registra um erro crítico no nível de crash (`fatal: true`) no Firebase Crashlytics e no Sentry.
  /// Deve ser usado para falhas severas de integridade, sincronização offline, downloads corrompidos
  /// ou falhas capturadas pelo robô caótico de testes exploratórios.
  void logCrash(
    String contextMessage, {
    dynamic error,
    required StackTrace stackTrace,
    Map<String, Map<String, dynamic>>? contextosExtras,
    List<String>? fingerprint,
  }) {
    logError(
      contextMessage,
      error: error,
      stackTrace: stackTrace,
      fatal: true,
      contextosExtras: contextosExtras,
      fingerprint: fingerprint,
    );
  }

  /// Registra uma falha de sincronização ou download de croqui.
  /// Se a falha for decorrente de queda de conexão ou timeout (esperada em ambientes móveis),
  /// o erro é registrado como aviso/breadcrumb contextual ([logAviso]) sem abrir issues no Crashlytics ou Sentry.
  /// Para qualquer outro erro de integridade (ex: 404, 500, checksum divergente, corrupção),
  /// o erro é registrado como crash fatal (`fatal: true`).
  void logFalhaSyncOuDownload(
    String contextMessage, {
    dynamic error,
    required StackTrace stackTrace,
    List<String>? fingerprint,
    String origem = 'sync',
    String acao = 'falha_conexao_ou_timeout',
  }) {
    final ehConexaoOuTimeout =
        isFalhaConexaoOuTimeout(error) || isFalhaConexaoOuTimeout(contextMessage);

    if (ehConexaoOuTimeout) {
      final detalhe = error != null ? ' ($error)' : '';
      logAviso('$contextMessage$detalhe', origem: origem, acao: acao);
    } else {
      logCrash(
        contextMessage,
        error: error,
        stackTrace: stackTrace,
        fingerprint: fingerprint,
      );
    }
  }

  /// Executa [futuro] em segundo plano sem bloquear o chamador, capturando e reportando
  /// qualquer exceção assíncrona ao Sentry/Crashlytics (ou rebaixando quedas transitórias de
  /// conectividade quando [classificarRede] for `true`).
  void supervisionar(
    Future<Object?> futuro,
    String contextMessage, {
    bool classificarRede = false,
  }) {
    dispararSemAguardar(
      futuro,
      aoCapturarErro: (erro, stackTrace) {
        if (classificarRede) {
          logFalhaSyncOuDownload(
            contextMessage,
            error: erro,
            stackTrace: stackTrace,
          );
        } else {
          logError(
            contextMessage,
            error: erro,
            stackTrace: stackTrace,
          );
        }
      },
    );
  }
}
