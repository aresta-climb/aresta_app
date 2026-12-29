// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/foundation.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'app_logger.dart';

/// Classificação do resultado da tentativa de atestação via Firebase App Check.
enum StatusTokenAppCheck {
  /// Token JWT válido emitido com sucesso pelo provedor de integridade.
  obtido,

  /// Indisponibilidade transitória de rede, timeout ou servidores do Google Play
  /// reconhecida pela allowlist explícita.
  falhaRede,

  /// Dispositivo ou ambiente comprovadamente não atestado (ex.: ROM customizada
  /// sem Google Play Services ou recusa explícita de integridade na allowlist).
  naoAtestado,

  /// Falha inesperada ou token vazio fora das allowlists conhecidas; reportada ao Sentry.
  erroInesperado,
}

/// Resultado imutável da avaliação de integridade em [AppCheckService.obterResultadoToken].
class ResultadoTokenAppCheck {
  /// Estado da avaliação de atestação.
  final StatusTokenAppCheck status;

  /// Token JWT retornado quando [status] é [StatusTokenAppCheck.obtido]; `null` nos demais estados.
  final String? token;

  /// Motivo técnico resumido da falha quando [status] não é [StatusTokenAppCheck.obtido].
  final String? motivo;

  /// Cria um resultado de atestação bem-sucedida contendo o [token] JWT.
  const ResultadoTokenAppCheck.obtido(String this.token)
    : status = StatusTokenAppCheck.obtido,
      motivo = null;

  /// Cria um resultado indicando falha transitória de conectividade ou serviço remoto.
  const ResultadoTokenAppCheck.falhaRede({this.motivo})
    : status = StatusTokenAppCheck.falhaRede,
      token = null;

  /// Cria um resultado indicando que o dispositivo comprovadamente não pôde ser atestado.
  const ResultadoTokenAppCheck.naoAtestado({this.motivo})
    : status = StatusTokenAppCheck.naoAtestado,
      token = null;

  /// Cria um resultado indicando erro inesperado do provedor ou configuração (enviado ao Sentry).
  const ResultadoTokenAppCheck.erroInesperado({this.motivo})
    : status = StatusTokenAppCheck.erroInesperado,
      token = null;
}

/// Serviço responsável por gerenciar a atestação de integridade do aplicativo via Firebase App Check.
///
/// Encapsula a inicialização e obtenção tipada de tokens JWT do Play Integrity (Android),
/// App Attest (iOS) e Debug Provider durante o desenvolvimento.
class AppCheckService {
  AppCheckService._privateConstructor();

  /// Instância singleton global mutável para permitir injeção de Fakes determinísticos nos testes.
  static AppCheckService instance = AppCheckService._privateConstructor();

  /// Instância opcional injetada pela suíte de testes (`FirebaseAppCheckFake`).
  @visibleForTesting
  FirebaseAppCheck? debugAppCheck;

  FirebaseAppCheck get _appCheck => debugAppCheck ?? FirebaseAppCheck.instance;

  /// Inicializa e ativa o Firebase App Check com os provedores adequados para release e debug/profile.
  ///
  /// Fora de builds de release oficial ([kModoDesenvolvimento], o que inclui `--debug`, `--profile`
  /// e `--dart-define=RELEASE_LOCAL=true`), utiliza o provedor de depuração para evitar falhas de
  /// atestação `403` no Play Integrity causadas pela assinatura com `debug.keystore`.
  Future<void> activate({
    AndroidAppCheckProvider? providerAndroid,
    AppleAppCheckProvider? providerApple,
    bool? emModoRelease,
  }) async {
    final isRelease = emModoRelease ?? kModoReleaseOficial;
    try {
      await _appCheck.activate(
        providerAndroid:
            providerAndroid ??
            (isRelease
                ? const AndroidPlayIntegrityProvider()
                : const AndroidDebugProvider()),
        providerApple:
            providerApple ??
            (isRelease
                ? const AppleAppAttestProvider()
                : const AppleDebugProvider()),
      );
      AppLogger.instance.logInfo(
        '🛡️ [AppCheck] Firebase App Check ativado com sucesso.',
      );
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        '🛡️ [AppCheck] Erro ao ativar Firebase App Check',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Solicita o token JWT atual do App Check classificando o desfecho via allowlist estrita:
  /// - [StatusTokenAppCheck.obtido]: JWT válido emitido.
  /// - [StatusTokenAppCheck.falhaRede]: indisponibilidade transitória de rede/provedor (`logAviso`).
  /// - [StatusTokenAppCheck.naoAtestado]: ausência comprovada de GMS/App Attest ou recusa
  ///   explícita de integridade na allowlist (`logAviso`).
  /// - [StatusTokenAppCheck.erroInesperado]: token vazio ou qualquer outra exceção fora da allowlist,
  ///   reportada imediatamente ao Sentry e ao Crashlytics com `StackTrace` completo (`logError`).
  Future<ResultadoTokenAppCheck> obterResultadoToken([
    bool forcarAtualizacao = false,
  ]) async {
    try {
      final token = await _appCheck.getToken(forcarAtualizacao);
      if (token == null || token.isEmpty) {
        AppLogger.instance.logError(
          '🛡️ [AppCheck] SDK retornou token vazio do App Check',
          error: StateError('Token do App Check vazio'),
          stackTrace: StackTrace.current,
        );
        return const ResultadoTokenAppCheck.erroInesperado(
          motivo: 'token_vazio',
        );
      }
      return ResultadoTokenAppCheck.obtido(token);
    } catch (e, stackTrace) {
      if (_ehIndisponibilidadeTransitoriaAppCheck(e)) {
        AppLogger.instance.logAviso(
          '🛡️ [AppCheck] Indisponibilidade transitória ao obter token do App Check: $e',
          origem: 'app_check',
          acao: 'indisponibilidade_transitoria',
        );
        return const ResultadoTokenAppCheck.falhaRede(
          motivo: 'indisponibilidade_transitoria',
        );
      }
      if (_ehRecusaComprovadaAtestacao(e)) {
        AppLogger.instance.logAviso(
          '🛡️ [AppCheck] Dispositivo não atestado pelo App Check: $e',
          origem: 'app_check',
          acao: 'dispositivo_nao_atestado',
        );
        return const ResultadoTokenAppCheck.naoAtestado(
          motivo: 'dispositivo_nao_atestado',
        );
      }
      AppLogger.instance.logError(
        '🛡️ [AppCheck] Erro inesperado ao obter token do App Check',
        error: e,
        stackTrace: stackTrace,
      );
      return ResultadoTokenAppCheck.erroInesperado(motivo: e.toString());
    }
  }

  static bool _ehIndisponibilidadeTransitoriaAppCheck(Object erro) {
    if (AppLogger.isFalhaConexaoOuTimeout(erro)) return true;
    final texto = erro.toString().toLowerCase();
    return texto.contains('google_server_unavailable') ||
        texto.contains('cannot_bind_to_service') ||
        texto.contains('too_many_requests') ||
        texto.contains('too many attempts') ||
        texto.contains('play_services_updating');
  }

  static bool _ehRecusaComprovadaAtestacao(Object erro) {
    final texto = erro.toString().toLowerCase();
    return texto.contains('app attestation failed') ||
        texto.contains('attestation_failed') ||
        texto.contains('play_services_not_found') ||
        texto.contains('play_store_not_found') ||
        texto.contains('play_services_version_outdated') ||
        texto.contains('play_store_version_outdated') ||
        texto.contains('play_store_account_not_found') ||
        texto.contains('app_not_installed') ||
        texto.contains('app_attest_not_supported') ||
        texto.contains('device_not_supported');
  }
}
