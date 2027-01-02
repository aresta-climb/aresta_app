// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../firebase/app_logger.dart';

/// Classificação estruturada do retorno da camada nativa de avaliação nas lojas.
enum StatusAvaliacaoLojaNativa {
  /// Fluxo oficial de avaliação do sistema operacional foi acionado sem erro.
  solicitado,

  /// Loja indisponível no dispositivo (ex.: ROM sem Play Store, ambiente de teste ou sem cena ativa).
  indisponivel,

  /// Erro inesperado na chamada nativa, elegível para relato *Fail-Fast* no Sentry.
  erro,
}

/// Resultado imutável devolvido pelo canal nativo `app.escalada.croquis/avaliacao_loja`.
@immutable
class ResultadoAvaliacaoLojaNativa {
  /// Estado final da tentativa nativa.
  final StatusAvaliacaoLojaNativa status;

  /// Código curto de diagnóstico quando [status] não é [StatusAvaliacaoLojaNativa.solicitado].
  final String? codigoErro;

  /// Mensagem descritiva opcional de diagnóstico.
  final String? mensagemErro;

  /// Cria um [ResultadoAvaliacaoLojaNativa] indicando disparo solicitado com sucesso.
  const ResultadoAvaliacaoLojaNativa.solicitado()
    : status = StatusAvaliacaoLojaNativa.solicitado,
      codigoErro = null,
      mensagemErro = null;

  /// Cria um [ResultadoAvaliacaoLojaNativa] indicando loja ou canal indisponível no dispositivo.
  const ResultadoAvaliacaoLojaNativa.indisponivel({
    this.codigoErro,
    this.mensagemErro,
  }) : status = StatusAvaliacaoLojaNativa.indisponivel;

  /// Cria um [ResultadoAvaliacaoLojaNativa] indicando falha inesperada na camada nativa.
  const ResultadoAvaliacaoLojaNativa.erro({
    this.codigoErro,
    this.mensagemErro,
  }) : status = StatusAvaliacaoLojaNativa.erro;
}

/// Contrato abstrato da fronteira nativa de avaliação in-app (Android Play Review / iOS StoreKit).
abstract class CanalAvaliacaoLoja {
  /// Indica se a execução atual ocorre em ambiente automatizado de testes
  /// (Firebase Test Lab, sandbox de pré-lançamento Google Play ou Smoke CI Android/iOS).
  Future<bool> estaEmAmbienteTeste();

  /// Solicita ao sistema operacional a exibição do diálogo nativo de avaliação na loja.
  Future<ResultadoAvaliacaoLojaNativa> solicitarAvaliacaoNativa();
}

/// Implementação de [CanalAvaliacaoLoja] via `MethodChannel` próprio em `MainActivity.kt` e `AppDelegate.swift`.
class CanalAvaliacaoLojaMetodo implements CanalAvaliacaoLoja {
  /// Nome canônico do canal de plataforma compartilhado entre Dart, Kotlin e Swift.
  static const String nomeCanal = 'app.escalada.croquis/avaliacao_loja';

  static const MethodChannel _canal = MethodChannel(nomeCanal);

  static CanalAvaliacaoLoja? _instanciaCompartilhada;

  /// Instância compartilhada padrão do canal nativo de avaliação nas lojas.
  static CanalAvaliacaoLoja get instancia =>
      _instanciaCompartilhada ??= CanalAvaliacaoLojaMetodo();

  /// Permite substituir a instância compartilhada por um Fake determinístico em testes.
  static set instancia(CanalAvaliacaoLoja valor) {
    _instanciaCompartilhada = valor;
  }

  /// Restaura a instância compartilhada padrão após testes.
  static void redefinirParaTestes() {
    _instanciaCompartilhada = null;
  }

  /// Cria uma instância de [CanalAvaliacaoLojaMetodo].
  CanalAvaliacaoLojaMetodo();

  @override
  Future<bool> estaEmAmbienteTeste() async {
    try {
      final resposta = await _canal.invokeMethod<bool>('estaEmAmbienteTeste');
      return resposta == true;
    } on MissingPluginException {
      return false;
    } on PlatformException catch (e, stackTrace) {
      AppLogger.instance.logError(
        'Falha inesperada ao consultar estaEmAmbienteTeste no canal de avaliação nas lojas',
        error: e,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  @override
  Future<ResultadoAvaliacaoLojaNativa> solicitarAvaliacaoNativa() async {
    try {
      final mapa = await _canal.invokeMapMethod<String, dynamic>(
        'solicitarAvaliacaoNativa',
      );
      return _interpretarResposta(mapa);
    } on MissingPluginException catch (e) {
      return ResultadoAvaliacaoLojaNativa.indisponivel(
        codigoErro: 'canal_nao_registrado',
        mensagemErro: e.message,
      );
    } on PlatformException catch (e) {
      return ResultadoAvaliacaoLojaNativa.erro(
        codigoErro: e.code,
        mensagemErro: e.message ?? e.code,
      );
    }
  }

  static ResultadoAvaliacaoLojaNativa _interpretarResposta(
    Map<String, dynamic>? mapa,
  ) {
    if (mapa == null) {
      return const ResultadoAvaliacaoLojaNativa.erro(
        codigoErro: 'resposta_nula',
        mensagemErro: 'Canal nativo retornou resposta nula.',
      );
    }
    final statusBruto = (mapa['status'] as String?)?.trim();
    final codigoErro = (mapa['codigoErro'] as String?)?.trim();
    final mensagemErro = (mapa['mensagemErro'] as String?)?.trim();

    switch (statusBruto) {
      case 'solicitado':
        return const ResultadoAvaliacaoLojaNativa.solicitado();
      case 'indisponivel':
        return ResultadoAvaliacaoLojaNativa.indisponivel(
          codigoErro:
              (codigoErro == null || codigoErro.isEmpty) ? null : codigoErro,
          mensagemErro: (mensagemErro == null || mensagemErro.isEmpty)
              ? null
              : mensagemErro,
        );
      case 'erro':
        return ResultadoAvaliacaoLojaNativa.erro(
          codigoErro:
              (codigoErro == null || codigoErro.isEmpty) ? null : codigoErro,
          mensagemErro: (mensagemErro == null || mensagemErro.isEmpty)
              ? null
              : mensagemErro,
        );
      default:
        return ResultadoAvaliacaoLojaNativa.erro(
          codigoErro: 'status_desconhecido',
          mensagemErro: 'Status nativo inesperado: $statusBruto',
        );
    }
  }
}
