// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/utils/matematica_layout_segura.dart';

/// Biblioteca Fake determinística de [AppLogger] para inspeção de logs, avisos e erros sem rede externa.
class AppLoggerFake implements AppLogger {
  /// Erros e crashes capturados durante o teste.
  final List<Map<String, dynamic>> recordedErrors = [];

  /// Mensagens informativas capturadas.
  final List<String> recordedInfos = [];

  /// Avisos operacionais e falhas transitórias de rede capturadas.
  final List<String> recordedWarnings = [];

  /// Avisos estruturados (`origem`, `acao`, `mensagem`) capturados em ordem cronológica.
  final List<Map<String, String>> recordedStructuredWarnings = [];

  @override
  bool? debugModeOverride;

  @override
  bool? ignorarAmbienteDeTestesOverride;

  @override
  Future<void> Function(
    dynamic,
    StackTrace?, {
    bool printDetails,
    dynamic reason,
    bool fatal,
  })?
  crashlyticsOverride;

  @override
  void Function(String)? crashlyticsLogOverride;

  @override
  void Function(Breadcrumb)? sentryBreadcrumbOverride;

  @override
  Future<void> Function(
    dynamic, {
    StackTrace? stackTrace,
    String? reason,
    bool fatal,
    Map<String, Map<String, dynamic>>? contextosExtras,
    List<String>? fingerprint,
  })?
  sentryCaptureOverride;

  @override
  void Function({
    required String origem,
    required String acao,
    required String mensagem,
  })?
  aoRegistrarAviso;

  @override
  void Function(
    Object erro,
    StackTrace stackTrace,
    String mensagem, {
    required bool fatal,
  })?
  aoRegistrarErroOuCrash;

  @override
  Future<void> aguardarEnviosSentryPendentes() async {}

  @override
  void logInfo(String mensagem) {
    recordedInfos.add(mensagem);
  }

  @override
  void logAviso(
    String mensagem, {
    required String origem,
    required String acao,
  }) {
    recordedWarnings.add(mensagem);
    recordedStructuredWarnings.add({
      'origem': origem,
      'acao': acao,
      'mensagem': mensagem,
    });
    aoRegistrarAviso?.call(origem: origem, acao: acao, mensagem: mensagem);
  }

  @override
  void logError(
    String contextMessage, {
    dynamic error,
    required StackTrace stackTrace,
    bool fatal = false,
    Map<String, Map<String, dynamic>>? contextosExtras,
    List<String>? fingerprint,
  }) {
    final excecaoEfetiva = error ?? Exception(contextMessage);
    aoRegistrarErroOuCrash?.call(
      excecaoEfetiva as Object,
      stackTrace,
      contextMessage,
      fatal: fatal,
    );
    recordedErrors.add({
      'contextMessage': contextMessage,
      'error': error,
      'stackTrace': stackTrace,
      'fatal': fatal,
      'contextosExtras': contextosExtras,
      'fingerprint': fingerprint,
    });
  }

  @override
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

  @override
  void logFalhaSyncOuDownload(
    String contextMessage, {
    dynamic error,
    required StackTrace stackTrace,
    List<String>? fingerprint,
    String origem = 'sync',
    String acao = 'falha_conexao_ou_timeout',
  }) {
    final ehConexaoOuTimeout =
        AppLogger.isFalhaConexaoOuTimeout(error) ||
        AppLogger.isFalhaConexaoOuTimeout(contextMessage);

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

  @override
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
