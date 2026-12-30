// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'app_logger.dart';

/// Classificação do resultado da tentativa de atestação via Firebase App Check.
enum StatusTokenAppCheck {
  /// Token JWT válido emitido com sucesso pelo provedor de integridade.
  obtido,

  /// Aparelho comprovadamente offline / sem conectividade DNS reconhecido
  /// pela allowlist estrita.
  falhaRede,

  /// Dispositivo comprovadamente sem Google Play Services / Play Store ou
  /// sem suporte de hardware a App Attest na allowlist estrita.
  naoAtestado,

  /// Qualquer outra falha (incluindo timeout, `Too many attempts`, `App attestation failed`,
  /// erros de backend/403 ou token vazio); sempre reportada ao Sentry com `StackTrace`.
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

  /// Cria um resultado indicando aparelho comprovadamente offline.
  const ResultadoTokenAppCheck.falhaRede({this.motivo})
    : status = StatusTokenAppCheck.falhaRede,
      token = null;

  /// Cria um resultado indicando plataforma sem suporte a Google Play Services / App Attest.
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
/// App Attest (iOS) e Debug Provider durante o desenvolvimento, aplicando:
/// - **Cache em memória pelo TTL do JWT** (com margem de segurança de 5 minutos) para evitar
///   chamadas repetidas ao provedor nativo durante a vida da instância do app.
/// - **Single-flight** para unificar chamadas concorrentes (`app_startup`, `app_resumed`,
///   `foreground_imediato`) em uma única requisição ativa.
/// - **Timeout explícito** (`15s` por padrão) para evitar travamento silencioso do IPC nativo.
/// - **Allowlist cirúrgica** para `logAviso` (apenas offline confirmado ou ausência explícita de GMS),
///   enviando qualquer outra falha real ao Sentry via `logError`.
class AppCheckService {
  AppCheckService._privateConstructor();

  /// Instância singleton global mutável para permitir injeção de Fakes determinísticos nos testes.
  static AppCheckService instance = AppCheckService._privateConstructor();

  static const Duration _margemSegurancaTtl = Duration(minutes: 5);
  static const Duration _ttlPadraoTokenOpaco = Duration(minutes: 50);

  /// Prazo máximo de espera por resposta do SDK nativo do App Check.
  Duration timeoutObtencaoToken = const Duration(seconds: 15);

  /// Relógio injetável para testes determinísticos de expiração do cache em memória.
  DateTime Function() relogio = DateTime.now;

  String? _tokenEmMemoria;
  DateTime? _expiraEmMemoria;
  Future<ResultadoTokenAppCheck>? _requisicaoPadraoEmAndamento;
  Future<ResultadoTokenAppCheck>? _requisicaoForcadaEmAndamento;

  /// Instância opcional injetada pela suíte de testes (`FirebaseAppCheckFake`).
  @visibleForTesting
  FirebaseAppCheck? debugAppCheck;

  FirebaseAppCheck get _appCheck => debugAppCheck ?? FirebaseAppCheck.instance;

  /// Limpa o cache em memória e restaura configurações padrão para isolamento entre testes.
  @visibleForTesting
  void limparCacheParaTestes() {
    _tokenEmMemoria = null;
    _expiraEmMemoria = null;
    _requisicaoPadraoEmAndamento = null;
    _requisicaoForcadaEmAndamento = null;
    relogio = DateTime.now;
    timeoutObtencaoToken = const Duration(seconds: 15);
  }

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

  /// Solicita o token JWT atual do App Check com cache em memória, single-flight e timeout explícito.
  ///
  /// Classifica o desfecho via allowlist cirúrgica:
  /// - [StatusTokenAppCheck.obtido]: JWT válido emitido (ou reutilizado do cache em memória).
  /// - [StatusTokenAppCheck.falhaRede]: aparelho comprovadamente offline/sem DNS (`logAviso`).
  /// - [StatusTokenAppCheck.naoAtestado]: ausência/incompatibilidade explícita de Google Play Services
  ///   ou App Attest (`logAviso`).
  /// - [StatusTokenAppCheck.erroInesperado]: token vazio, timeout, `Too many attempts`,
  ///   `App attestation failed`, erro de backend/403 ou qualquer exceção fora da allowlist,
  ///   reportada imediatamente ao Sentry e ao Crashlytics com `StackTrace` completo (`logError`).
  Future<ResultadoTokenAppCheck> obterResultadoToken([
    bool forcarAtualizacao = false,
  ]) {
    if (!forcarAtualizacao) {
      final tokenCache = _tokenEmMemoria;
      final expiraEm = _expiraEmMemoria;
      if (tokenCache != null &&
          expiraEm != null &&
          relogio().toUtc().isBefore(expiraEm)) {
        return Future<ResultadoTokenAppCheck>.value(
          ResultadoTokenAppCheck.obtido(tokenCache),
        );
      }
      final emAndamento = _requisicaoPadraoEmAndamento;
      if (emAndamento != null) {
        return emAndamento;
      }
      final futuro = _executarObtencaoToken(false).whenComplete(() {
        _requisicaoPadraoEmAndamento = null;
      });
      _requisicaoPadraoEmAndamento = futuro;
      return futuro;
    }

    _tokenEmMemoria = null;
    _expiraEmMemoria = null;
    final emAndamentoForcada = _requisicaoForcadaEmAndamento;
    if (emAndamentoForcada != null) {
      return emAndamentoForcada;
    }
    final futuro = _executarObtencaoToken(true).whenComplete(() {
      _requisicaoForcadaEmAndamento = null;
    });
    _requisicaoForcadaEmAndamento = futuro;
    return futuro;
  }

  Future<ResultadoTokenAppCheck> _executarObtencaoToken(
    bool forcarAtualizacao,
  ) async {
    try {
      final token = await _appCheck
          .getToken(forcarAtualizacao)
          .timeout(timeoutObtencaoToken);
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
      final agoraUtc = relogio().toUtc();
      final expiraEm = _calcularExpiracaoCache(token, agoraUtc);
      if (expiraEm != null && agoraUtc.isBefore(expiraEm)) {
        _tokenEmMemoria = token;
        _expiraEmMemoria = expiraEm;
      }
      return ResultadoTokenAppCheck.obtido(token);
    } catch (e, stackTrace) {
      if (_ehDispositivoOfflineConfirmado(e)) {
        AppLogger.instance.logAviso(
          'AppCheck offline: $e',
          origem: 'app_check',
          acao: 'dispositivo_offline',
        );
        return const ResultadoTokenAppCheck.falhaRede(
          motivo: 'dispositivo_offline',
        );
      }
      if (_ehPlataformaSemSuporteAtestacao(e)) {
        AppLogger.instance.logAviso(
          'AppCheck sem suporte: $e',
          origem: 'app_check',
          acao: 'dispositivo_sem_suporte',
        );
        return const ResultadoTokenAppCheck.naoAtestado(
          motivo: 'dispositivo_sem_suporte',
        );
      }
      AppLogger.instance.logError(
        '🛡️ [AppCheck] Erro ao obter token do App Check',
        error: e,
        stackTrace: stackTrace,
      );
      return ResultadoTokenAppCheck.erroInesperado(motivo: e.toString());
    }
  }

  static DateTime? _calcularExpiracaoCache(String token, DateTime agoraUtc) {
    final partes = token.split('.');
    if (partes.length == 3) {
      try {
        final normalizado = base64Url.normalize(partes[1]);
        final jsonStr = utf8.decode(base64Url.decode(normalizado));
        final payload = jsonDecode(jsonStr);
        if (payload is Map<String, dynamic>) {
          final exp = payload['exp'];
          if (exp is int) {
            final expiraJwt = DateTime.fromMillisecondsSinceEpoch(
              exp * 1000,
              isUtc: true,
            );
            final comMargem = expiraJwt.subtract(_margemSegurancaTtl);
            return comMargem.isAfter(agoraUtc) ? comMargem : null;
          }
        }
      } catch (_) {
        // Token não decodificável como JWT padrão: aplica TTL seguro padrão em memória.
      }
    }
    return agoraUtc.add(_ttlPadraoTokenOpaco);
  }

  static bool _ehDispositivoOfflineConfirmado(Object erro) {
    if (erro is SocketException) return true;
    final texto = erro.toString().toLowerCase();
    return texto.contains('socketexception') ||
        texto.contains('failed host lookup') ||
        texto.contains('unable to resolve host') ||
        texto.contains('no address associated with hostname') ||
        texto.contains('network is unreachable') ||
        texto.contains('internet connection appears to be offline') ||
        texto.contains('data connection is not currently allowed') ||
        texto.contains('no route to host') ||
        texto.contains('network_error') ||
        texto.contains('network-error') ||
        texto.contains('network-request-failed');
  }

  static bool _ehPlataformaSemSuporteAtestacao(Object erro) {
    final texto = erro.toString().toLowerCase();
    return texto.contains('play_services_not_found') ||
        texto.contains('play_store_not_found') ||
        texto.contains('play_services_version_outdated') ||
        texto.contains('play_store_version_outdated') ||
        texto.contains('play_store_account_not_found') ||
        texto.contains('app_attest_not_supported') ||
        texto.contains('device_not_supported');
  }
}
