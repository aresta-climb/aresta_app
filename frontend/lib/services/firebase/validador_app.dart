// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_logger.dart';

/// Classificação do resultado da tentativa de atestação via Firebase App Check.
enum StatusTokenAppCheck {
  /// Token JWT válido emitido com sucesso pelo provedor de integridade.
  obtido,

  /// Aparelho comprovadamente offline / sem conectividade DNS reconhecido
  /// pela allowlist estrita.
  falhaRede,

  /// Dispositivo sem suporte a Google Play Services / App Attest ou com
  /// recusa explícita de atestação de integridade (`App attestation failed`,
  /// `attestation_failed`, `app_not_installed`) na allowlist cirúrgica.
  naoAtestado,

  /// Qualquer outra falha real de serviço, rede prolongada ou configuração (incluindo
  /// timeout, `Too many attempts`, `Permission denied on the service`, erros de
  /// backend `400`/`403`/`5xx` distintos de `App attestation failed` ou token vazio);
  /// sempre reportada ao Sentry com `StackTrace`.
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

  /// Cria um resultado indicando plataforma sem suporte ou recusa explícita de atestação.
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
/// - **Persistência local do último estado de falha de atestação** (`SharedPreferences`) para
///   permitir feedback visual instantâneo (zero RPC) em aparelhos sem GMS ou desbloqueados,
///   revertendo automaticamente para `false` assim que uma nova atestação tiver sucesso.
/// - **Single-flight** para unificar chamadas concorrentes (`app_startup`, `app_resumed`,
///   `foreground_imediato`) em uma única requisição ativa.
/// - **Timeout explícito** (`15s` por padrão) para evitar travamento silencioso do IPC nativo.
/// - **Allowlist cirúrgica** para `logAviso` no GA4 (apenas offline confirmado, ausência
///   explícita de GMS/App Attest ou recusa explícita de atestação do dispositivo), enviando
///   qualquer falha de serviço, timeout ou configuração ao Sentry via `logError`.
class AppCheckService {
  AppCheckService._privateConstructor();

  /// Instância singleton global mutável para permitir injeção de Fakes determinísticos nos testes.
  static AppCheckService instance = AppCheckService._privateConstructor();

  /// Chave no `SharedPreferences` indicando se a última tentativa conclusiva de atestação falhou
  /// (ausência de GMS/App Attest ou recusa explícita de integridade do dispositivo).
  static const String chaveUltimaFalhaAtestacao =
      'app_check_ultima_execucao_falhou';

  static const Duration _margemSegurancaTtl = Duration(minutes: 5);
  static const Duration _ttlPadraoTokenOpaco = Duration(minutes: 50);
  static const MethodChannel _canalCicloVidaNativo = MethodChannel(
    'app.escalada.croquis/ciclo_vida',
  );

  /// Prazo máximo de espera por resposta do SDK nativo do App Check.
  Duration timeoutObtencaoToken = const Duration(seconds: 15);

  /// Relógio injetável para testes determinísticos de expiração do cache em memória.
  DateTime Function() relogio = DateTime.now;

  /// Sonda de diagnóstico acionada exclusivamente em [TimeoutException] para anexar
  /// contexto IPv4/IPv6 e estado nativo do Play Services ao evento do Sentry.
  @visibleForTesting
  Future<Map<String, dynamic>> Function() coletorDiagnosticoTimeout =
      coletarDiagnosticoTimeout;

  String? _tokenEmMemoria;
  DateTime? _expiraEmMemoria;
  Future<ResultadoTokenAppCheck>? _requisicaoPadraoEmAndamento;
  Future<ResultadoTokenAppCheck>? _requisicaoForcadaEmAndamento;
  bool _ultimaExecucaoFalhou = false;
  bool _estadoPersistidoCarregado = false;

  /// Instância opcional injetada pela suíte de testes (`FirebaseAppCheckFake`).
  @visibleForTesting
  FirebaseAppCheck? debugAppCheck;

  FirebaseAppCheck get _appCheck => debugAppCheck ?? FirebaseAppCheck.instance;

  /// Indica em memória se a última atestação conclusiva falhou.
  bool get ultimaExecucaoFalhou => _ultimaExecucaoFalhou;

  /// Limpa o cache em memória e restaura configurações padrão para isolamento entre testes.
  @visibleForTesting
  void limparCacheParaTestes() {
    _tokenEmMemoria = null;
    _expiraEmMemoria = null;
    _requisicaoPadraoEmAndamento = null;
    _requisicaoForcadaEmAndamento = null;
    _ultimaExecucaoFalhou = false;
    _estadoPersistidoCarregado = false;
    relogio = DateTime.now;
    timeoutObtencaoToken = const Duration(seconds: 15);
    coletorDiagnosticoTimeout = coletarDiagnosticoTimeout;
  }

  /// Lê localmente (sem RPC) se a última execução conclusiva do App Check falhou.
  Future<bool> consultarUltimaExecucaoFalhou() async {
    if (!_estadoPersistidoCarregado) {
      final prefs = await SharedPreferences.getInstance();
      _ultimaExecucaoFalhou = prefs.getBool(chaveUltimaFalhaAtestacao) ?? false;
      _estadoPersistidoCarregado = true;
    }
    return _ultimaExecucaoFalhou;
  }

  Future<void> _persistirFalhaAtestacao(bool falhou) async {
    _ultimaExecucaoFalhou = falhou;
    _estadoPersistidoCarregado = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(chaveUltimaFalhaAtestacao, falhou);
  }

  /// Carrega o estado persistido na abertura do aplicativo e, em compilações de release
  /// oficial fora de robôs de loja/Firebase Test Lab ([emRoboLoja] == `false`), realiza
  /// um único pré-aquecimento assíncrono do token do App Check.
  ///
  /// Isso aquece o cache em memória para envios futuros sem latência e atualiza
  /// antecipadamente [chaveUltimaFalhaAtestacao] em dispositivos sem suporte ou recuperados,
  /// sem gerar falsos positivos de Play Integrity no Smoke CI ou Google Play Pre-Launch Report.
  Future<void> preAquecerAtestacaoNaAbertura({
    bool? emModoRelease,
    bool emRoboLoja = false,
  }) async {
    await consultarUltimaExecucaoFalhou();
    final isRelease = emModoRelease ?? kModoReleaseOficial;
    if (!isRelease || emRoboLoja) return;
    await obterResultadoToken();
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
  /// - [StatusTokenAppCheck.obtido]: JWT válido emitido (ou reutilizado do cache em memória);
  ///   grava `false` em [chaveUltimaFalhaAtestacao].
  /// - [StatusTokenAppCheck.falhaRede]: aparelho comprovadamente offline/sem DNS (`logAviso`);
  ///   preserva [chaveUltimaFalhaAtestacao] sem sobrescrever.
  /// - [StatusTokenAppCheck.naoAtestado]: ausência/incompatibilidade explícita de Google Play Services
  ///   ou App Attest (`acao: 'dispositivo_sem_suporte'`) ou recusa explícita de integridade do dispositivo
  ///   (`App attestation failed`, `attestation_failed`, `app_not_installed` -> `acao: 'atestacao_recusada'`),
  ///   ambas registradas via `logAviso` no GA4 com gravação de `true` em [chaveUltimaFalhaAtestacao] e sem
  ///   disparar `logError` no Sentry.
  /// - [StatusTokenAppCheck.erroInesperado]: token vazio, timeout, `Too many attempts`,
  ///   `Permission denied on the service`, erro de backend (`400`/`403`/`5xx` distinto de
  ///   `App attestation failed`) ou qualquer exceção fora da allowlist, reportada imediatamente ao
  ///   Sentry e ao Crashlytics com `StackTrace` completo (`logError`).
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
      await _persistirFalhaAtestacao(false);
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
        await _persistirFalhaAtestacao(true);
        return const ResultadoTokenAppCheck.naoAtestado(
          motivo: 'dispositivo_sem_suporte',
        );
      }
      if (_ehRecusaExplicitaAtestacao(e)) {
        AppLogger.instance.logAviso(
          'AppCheck atestação recusada: $e',
          origem: 'app_check',
          acao: 'atestacao_recusada',
        );
        await _persistirFalhaAtestacao(true);
        return const ResultadoTokenAppCheck.naoAtestado(
          motivo: 'atestacao_recusada',
        );
      }
      Map<String, Map<String, dynamic>>? contextosExtras;
      if (e is TimeoutException) {
        contextosExtras = <String, Map<String, dynamic>>{
          'diagnostico_timeout_app_check': await coletorDiagnosticoTimeout(),
        };
      }
      AppLogger.instance.logError(
        '🛡️ [AppCheck] Erro ao obter token do App Check',
        error: e,
        stackTrace: stackTrace,
        contextosExtras: contextosExtras,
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

  /// Coleta um diagnóstico rápido (limitado a [timeoutSonda]) de DNS/TCP IPv4 vs IPv6
  /// contra o endpoint do Firebase App Check e do estado nativo do Google Play Services / Play Store.
  ///
  /// Executada exclusivamente quando [obterResultadoToken] estoura [timeoutObtencaoToken],
  /// permitindo distinguir no Sentry buracos negros de IPv6 em redes Wi-Fi residenciais
  /// (onde `HttpURLConnection` do SDK Android trava sem Happy Eyeballs) de problemas no GMS.
  static Future<Map<String, dynamic>> coletarDiagnosticoTimeout({
    String host = 'firebaseappcheck.googleapis.com',
    int porta = 443,
    Duration timeoutSonda = const Duration(seconds: 3),
    Future<List<InternetAddress>> Function(String host)? lookupOverride,
    Future<Socket> Function(
      dynamic host,
      int port, {
      Duration? timeout,
    })? conectarSocketOverride,
    MethodChannel canalNativo = _canalCicloVidaNativo,
  }) async {
    final resultado = <String, dynamic>{'host': host};
    final lookup = lookupOverride ?? InternetAddress.lookup;
    final conectar = conectarSocketOverride ?? Socket.connect;

    final futuroAmbienteNativo = _consultarAmbienteNativoAppCheck(
      canalNativo,
      timeoutSonda,
    );

    InternetAddress? ipv4;
    InternetAddress? ipv6;
    try {
      final enderecos = await lookup(host).timeout(timeoutSonda);
      final listaV4 = enderecos
          .where((a) => a.type == InternetAddressType.IPv4)
          .toList();
      final listaV6 = enderecos
          .where((a) => a.type == InternetAddressType.IPv6)
          .toList();
      resultado['dns_qtd_ipv4'] = listaV4.length;
      resultado['dns_qtd_ipv6'] = listaV6.length;
      if (listaV4.isNotEmpty) ipv4 = listaV4.first;
      if (listaV6.isNotEmpty) ipv6 = listaV6.first;
    } catch (e) {
      resultado['dns_erro'] = e.runtimeType.toString();
    }

    final sondasRede = await Future.wait<Map<String, dynamic>>([
      if (ipv4 != null)
        _testarConexaoTcp(ipv4, porta, 'ipv4', timeoutSonda, conectar),
      if (ipv6 != null)
        _testarConexaoTcp(ipv6, porta, 'ipv6', timeoutSonda, conectar),
    ]);
    for (final mapa in sondasRede) {
      resultado.addAll(mapa);
    }

    final ambienteNativo = await futuroAmbienteNativo;
    if (ambienteNativo != null) {
      resultado['ambiente_nativo'] = ambienteNativo;
    }
    return resultado;
  }

  static Future<Map<String, dynamic>> _testarConexaoTcp(
    InternetAddress endereco,
    int porta,
    String rotulo,
    Duration timeoutSonda,
    Future<Socket> Function(
      dynamic host,
      int port, {
      Duration? timeout,
    }) conectar,
  ) async {
    final cronometro = Stopwatch()..start();
    try {
      final socket = await conectar(endereco, porta, timeout: timeoutSonda);
      cronometro.stop();
      socket.destroy();
      return <String, dynamic>{
        'tcp_${rotulo}_ok': true,
        'tcp_${rotulo}_ms': cronometro.elapsedMilliseconds,
      };
    } catch (e) {
      cronometro.stop();
      return <String, dynamic>{
        'tcp_${rotulo}_ok': false,
        'tcp_${rotulo}_ms': cronometro.elapsedMilliseconds,
        'tcp_${rotulo}_erro': e.runtimeType.toString(),
      };
    }
  }

  static Future<Map<String, dynamic>?> _consultarAmbienteNativoAppCheck(
    MethodChannel canalNativo,
    Duration timeoutSonda,
  ) async {
    try {
      final resposta = await canalNativo
          .invokeMethod<Map<Object?, Object?>>('diagnosticarAmbienteAppCheck')
          .timeout(timeoutSonda);
      if (resposta == null) return null;
      return resposta.map((k, v) => MapEntry(k.toString(), v));
    } on MissingPluginException {
      return null;
    } on PlatformException catch (e) {
      return <String, dynamic>{'erro_nativo': e.code};
    } on TimeoutException {
      return <String, dynamic>{'erro_nativo': 'timeout'};
    }
  }

  static bool _ehPlataformaSemSuporteAtestacao(Object erro) {
    final texto = erro.toString().toLowerCase();
    return texto.contains('play_services_not_found') ||
        texto.contains('play_store_not_found') ||
        texto.contains('play_services_version_outdated') ||
        texto.contains('play_store_version_outdated') ||
        texto.contains('play_store_account_not_found') ||
        texto.contains('integrity api is not available') ||
        texto.contains('api_not_available') ||
        texto.contains('app_attest_not_supported') ||
        texto.contains('device_not_supported');
  }

  static bool _ehRecusaExplicitaAtestacao(Object erro) {
    final texto = erro.toString().toLowerCase();
    return texto.contains('app attestation failed') ||
        texto.contains('attestation_failed') ||
        texto.contains('app_not_installed');
  }
}
