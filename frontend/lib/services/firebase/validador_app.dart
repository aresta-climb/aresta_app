// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/foundation.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'app_logger.dart';

/// Classificação do resultado da tentativa de atestação via Firebase App Check.
enum StatusTokenAppCheck {
  /// Token JWT válido emitido com sucesso pelo provedor de integridade.
  obtido,

  /// Indisponibilidade transitória de rede, timeout ou servidores do Google Play.
  falhaRede,

  /// Dispositivo ou ambiente não atestado (ex.: ROM customizada sem Google Play Services
  /// ou reprovação permanente nos critérios de integridade).
  naoAtestado,
}

/// Resultado imutável da avaliação de integridade em [AppCheckService.obterResultadoToken].
class ResultadoTokenAppCheck {
  /// Estado da avaliação de atestação.
  final StatusTokenAppCheck status;

  /// Token JWT retornado quando [status] é [StatusTokenAppCheck.obtido]; `null` nos demais estados.
  final String? token;

  /// Cria um resultado de atestação bem-sucedida contendo o [token] JWT.
  const ResultadoTokenAppCheck.obtido(String this.token)
    : status = StatusTokenAppCheck.obtido;

  /// Cria um resultado indicando falha transitória de conectividade ou serviço remoto.
  const ResultadoTokenAppCheck.falhaRede()
    : status = StatusTokenAppCheck.falhaRede,
      token = null;

  /// Cria um resultado indicando que o dispositivo não pôde ser atestado.
  const ResultadoTokenAppCheck.naoAtestado()
    : status = StatusTokenAppCheck.naoAtestado,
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

  /// Solicita o token JWT atual do App Check classificando explicitamente o desfecho
  /// entre sucesso ([StatusTokenAppCheck.obtido]), indisponibilidade transitória de rede
  /// ([StatusTokenAppCheck.falhaRede]) e recusa de integridade/ausência de Play Services
  /// ([StatusTokenAppCheck.naoAtestado]).
  ///
  /// Tanto indisponibilidades de rede quanto aparelhos não certificados (ex.: LineageOS sem GMS)
  /// são registrados via [AppLogger.instance.logAviso] (breadcrumb), evitando falsos alertas de
  /// bug no Sentry e no Crashlytics.
  Future<ResultadoTokenAppCheck> obterResultadoToken([
    bool forcarAtualizacao = false,
  ]) async {
    try {
      final token = await _appCheck.getToken(forcarAtualizacao);
      if (token == null || token.isEmpty) {
        AppLogger.instance.logAviso(
          '🛡️ [AppCheck] Token do App Check vazio (dispositivo não atestado).',
        );
        return const ResultadoTokenAppCheck.naoAtestado();
      }
      return ResultadoTokenAppCheck.obtido(token);
    } catch (e) {
      if (_ehIndisponibilidadeTransitoriaAppCheck(e)) {
        AppLogger.instance.logAviso(
          '🛡️ [AppCheck] Indisponibilidade transitória ao obter token do App Check: $e',
        );
        return const ResultadoTokenAppCheck.falhaRede();
      }
      AppLogger.instance.logAviso(
        '🛡️ [AppCheck] Dispositivo não atestado pelo App Check: $e',
      );
      return const ResultadoTokenAppCheck.naoAtestado();
    }
  }

  static bool _ehIndisponibilidadeTransitoriaAppCheck(Object erro) {
    if (AppLogger.isFalhaConexaoOuTimeout(erro)) return true;
    final texto = erro.toString().toLowerCase();
    return texto.contains('google_server_unavailable') ||
        texto.contains('cannot_bind_to_service') ||
        texto.contains('too_many_requests');
  }
}
