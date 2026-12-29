// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:collection';
import 'package:flutter/services.dart';
import 'package:frontend/services/autenticacao/armazenamento_seguro_sessao.dart';
import 'package:frontend/services/firebase/app_logger.dart';

/// Biblioteca `test-only` de Fake determinístico em memória para [ArmazenamentoSeguroSessao].
///
/// Cumpre integralmente o contrato do cofre criptografado de sessão sem depender de canais
/// nativos, incluindo simulação determinística de falhas de I/O (`PlatformException`) do Keystore.
class ArmazenamentoSeguroSessaoFake implements ArmazenamentoSeguroSessao {
  final Map<String, String> _armazenamento = <String, String>{};

  /// Configura falha determinística de leitura (`PlatformException` capturada e reportada).
  bool falharNaLeitura;

  /// Configura falha determinística de escrita (`PlatformException` capturada e reportada).
  bool falharNaEscrita;

  /// Configura falha determinística de limpeza (`PlatformException` capturada e reportada).
  bool falharNaLimpeza;

  /// Contador observável de chamadas a [salvarTokens].
  int operacoesEscrita = 0;

  /// Contador observável de chamadas a [limparTokens].
  int operacoesLimpeza = 0;

  /// Gancho assíncrono opcional invocado antes de concluir [salvarTokens],
  /// permitindo sincronizar testes determinísticos com latência do KeyStore.
  Future<void> Function({String? accessToken, String? refreshToken})?
  aoAntesDeSalvarTokens;

  /// Cria o cofre Fake opcionalmente pré-populado com tokens iniciais.
  ArmazenamentoSeguroSessaoFake({
    String? accessTokenInicial,
    String? refreshTokenInicial,
    this.falharNaLeitura = false,
    this.falharNaEscrita = false,
    this.falharNaLimpeza = false,
    this.aoAntesDeSalvarTokens,
  }) {
    final access = _normalizar(accessTokenInicial);
    final refresh = _normalizar(refreshTokenInicial);
    if (access != null) {
      _armazenamento[ArmazenamentoSeguroSessao.chaveAccessToken] = access;
    }
    if (refresh != null) {
      _armazenamento[ArmazenamentoSeguroSessao.chaveRefreshToken] = refresh;
    }
  }

  /// Visão somente-leitura das chaves atualmente persistidas no cofre em memória.
  Map<String, String> get dadosPersistidos =>
      UnmodifiableMapView<String, String>(_armazenamento);

  static String? _normalizar(String? valor) {
    final aparado = valor?.trim();
    if (aparado == null || aparado.isEmpty) return null;
    return aparado;
  }

  @override
  Future<TokensSessao> lerTokens() async {
    if (falharNaLeitura) {
      AppLogger.instance.logError(
        '[ArmazenamentoSeguroSessao] Falha ao ler tokens do cofre seguro; degradando sessão para deslogada.',
        error: PlatformException(code: 'FAKE_KEYSTORE_READ_ERROR'),
        stackTrace: StackTrace.current,
      );
      return const TokensSessao();
    }
    return TokensSessao(
      accessToken: _armazenamento[ArmazenamentoSeguroSessao.chaveAccessToken],
      refreshToken: _armazenamento[ArmazenamentoSeguroSessao.chaveRefreshToken],
    );
  }

  @override
  Future<void> salvarTokens({
    String? accessToken,
    String? refreshToken,
  }) async {
    operacoesEscrita++;
    await aoAntesDeSalvarTokens?.call(
      accessToken: accessToken,
      refreshToken: refreshToken,
    );
    if (falharNaEscrita) {
      AppLogger.instance.logError(
        '[ArmazenamentoSeguroSessao] Falha ao gravar tokens no cofre seguro.',
        error: PlatformException(code: 'FAKE_KEYSTORE_WRITE_ERROR'),
        stackTrace: StackTrace.current,
      );
      return;
    }
    final access = _normalizar(accessToken);
    final refresh = _normalizar(refreshToken);
    if (access != null) {
      _armazenamento[ArmazenamentoSeguroSessao.chaveAccessToken] = access;
    } else {
      _armazenamento.remove(ArmazenamentoSeguroSessao.chaveAccessToken);
    }
    if (refresh != null) {
      _armazenamento[ArmazenamentoSeguroSessao.chaveRefreshToken] = refresh;
    } else {
      _armazenamento.remove(ArmazenamentoSeguroSessao.chaveRefreshToken);
    }
  }

  @override
  Future<void> limparTokens() async {
    operacoesLimpeza++;
    if (falharNaLimpeza) {
      AppLogger.instance.logError(
        '[ArmazenamentoSeguroSessao] Falha ao limpar tokens do cofre seguro.',
        error: PlatformException(code: 'FAKE_KEYSTORE_CLEAR_ERROR'),
        stackTrace: StackTrace.current,
      );
      return;
    }
    _armazenamento.remove(ArmazenamentoSeguroSessao.chaveAccessToken);
    _armazenamento.remove(ArmazenamentoSeguroSessao.chaveRefreshToken);
  }
}
