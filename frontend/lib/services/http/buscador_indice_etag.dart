// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'dart:typed_data';

import 'package:connectivity_plus/connectivity_plus.dart';

import '../firebase/app_logger.dart';
import 'cliente_http_aresta.dart';

/// Resultado tipado de uma busca condicional HTTP de índice binário via `ETag`.
sealed class ResultadoBuscaIndiceEtag {
  const ResultadoBuscaIndiceEtag();
}

/// Retornado quando o servidor responde `HTTP 200` com novo payload binário.
class IndiceEtagAtualizado extends ResultadoBuscaIndiceEtag {
  /// Bytes brutos do índice retornado pelo servidor.
  final Uint8List bytes;

  /// `ETag` normalizado conforme RFC 9110 (apenas `.trim()`), ou nulo se ausente.
  final String? novoEtag;

  const IndiceEtagAtualizado({
    required this.bytes,
    this.novoEtag,
  });
}

/// Retornado quando o servidor confirma `HTTP 304 Not Modified`.
class IndiceEtagNaoModificado extends ResultadoBuscaIndiceEtag {
  /// `ETag` efetivo ecoado pelo servidor ou preservado do `If-None-Match` enviado.
  final String? etagEfetivo;

  const IndiceEtagNaoModificado({this.etagEfetivo});
}

/// Retornado quando a requisição falhou por ausência de rede, timeout ou exceção após retentativas.
class IndiceEtagOffline extends ResultadoBuscaIndiceEtag {
  /// Última exceção capturada durante as tentativas.
  final Object erro;

  /// Rastreamento de pilha correspondente a [erro].
  final StackTrace stackTrace;

  const IndiceEtagOffline({required this.erro, required this.stackTrace});
}

/// Retornado quando o servidor respondeu com status HTTP de erro (ou `304` inesperado sem ETag).
class IndiceEtagErroServidor extends ResultadoBuscaIndiceEtag {
  /// Código de status HTTP retornado pelo servidor.
  final int statusCode;

  /// Mensagem descritiva do erro HTTP.
  final String mensagem;

  /// URI efetivamente requisitada.
  final Uri uri;

  const IndiceEtagErroServidor({
    required this.statusCode,
    required this.mensagem,
    required this.uri,
  });
}

/// Cliente HTTP stateless compartilhado por composição para busca condicional de índices
/// binários (`serving.arestaclimb.com/indice.binarypb` e `dinamico.arestaclimb.com/v1/indice.binarypb`).
///
/// Não grava arquivos em disco por conta própria: cada orquestrador decide o momento seguro
/// de persistir o índice e o `.etag` (por exemplo, após validação Protobuf ou commit da Fase 2).
class BuscadorIndiceEtag {
  /// Atraso controlado quando o dispositivo está confirmado sem rede (ex.: Modo Avião)
  /// para evitar transição instantânea brusca sem desperdiçar múltiplas retentativas.
  static const Duration atrasoPadraoOfflineConfirmado = Duration(seconds: 1);

  final ClienteHttpAresta _client;
  final Duration _retryDelay;
  final Duration _atrasoOfflineConfirmado;
  final Future<List<ConnectivityResult>> Function() _consultarConectividade;

  static Future<List<ConnectivityResult>> _consultarConectividadePadrao() =>
      Connectivity().checkConnectivity();

  BuscadorIndiceEtag({
    ClienteHttpAresta? client,
    Duration retryDelay = const Duration(seconds: 2),
    Duration atrasoOfflineConfirmado = atrasoPadraoOfflineConfirmado,
    Future<List<ConnectivityResult>> Function()? consultarConectividade,
  })  : _client = client ?? ClienteHttpAresta.instancia,
        _retryDelay = retryDelay,
        _atrasoOfflineConfirmado = atrasoOfflineConfirmado,
        _consultarConectividade =
            consultarConectividade ?? _consultarConectividadePadrao;

  Future<bool> _estaConfirmadoSemRede() async {
    try {
      final resultados = await _consultarConectividade();
      return resultados.isNotEmpty &&
          resultados.every((r) => r == ConnectivityResult.none);
    } catch (e) {
      AppLogger.instance.logAviso(
        '[BuscadorIndiceEtag] Não foi possível consultar conectividade: $e',
        origem: 'sync_indice',
        acao: 'falha_consulta_conectividade',
      );
      return false;
    }
  }

  /// Normaliza um valor de `ETag` preservando aspas duplas e eventual prefixo `W/` (RFC 9110).
  static String? normalizarEtag(String? valor) {
    final limpo = valor?.trim();
    return (limpo == null || limpo.isEmpty) ? null : limpo;
  }

  /// Executa `GET` condicional para [uriBase] enviando `If-None-Match` quando [etagLocal]
  /// estiver preenchido e aplicando políticas explícitas de retentativa, timeout e Fail-Fast.
  Future<ResultadoBuscaIndiceEtag> buscarBinarioComEtag(
    Uri uriBase, {
    String? etagLocal,
    int retries = 3,
    Duration? timeoutPorTentativa,
    bool forceBypassCache = false,
    Map<String, String> cabecalhosExtras = const <String, String>{},
    bool tratarErrosComoExperimental = false,
    bool rejeitar304SemEtag = true,
    bool registrarErroNoLogger = true,
  }) async {
    final etagEnviado = normalizarEtag(etagLocal);
    final uriEfetiva = forceBypassCache
        ? uriBase.replace(
            queryParameters: <String, String>{
              ...uriBase.queryParameters,
              't': DateTime.now().millisecondsSinceEpoch.toString(),
            },
          )
        : uriBase;

    final headers = <String, String>{
      ...cabecalhosExtras,
      'If-None-Match': ?etagEnviado,
    };

    late final Response response;
    var restantes = retries < 1 ? 1 : retries;

    while (true) {
      try {
        final requisicao = _client.get(uriEfetiva, headers: headers);
        response = timeoutPorTentativa != null
            ? await requisicao.timeout(timeoutPorTentativa)
            : await requisicao;
        break;
      } catch (e, stackTrace) {
        if (registrarErroNoLogger) {
          if (AppLogger.isFalhaConexaoOuTimeout(e)) {
            AppLogger.instance.logAviso(
              '[BuscadorIndiceEtag] Falha transitória ao buscar $uriEfetiva (restantes: ${restantes - 1}): $e',
              origem: 'sync_indice',
              acao: 'falha_transitoria_etag',
            );
          } else {
            AppLogger.instance.logError(
              '[BuscadorIndiceEtag] Erro ao buscar índice em $uriEfetiva',
              error: e,
              stackTrace: stackTrace,
              fingerprint: AppLogger.gerarFingerprintFalhaSync(
                servico: 'buscador-indice-etag',
                error: e,
                uri: uriBase,
              ),
            );
          }
        }
        restantes--;
        if (restantes <= 0) {
          if (registrarErroNoLogger) {
            AppLogger.instance.logAviso(
              '[BuscadorIndiceEtag] Falha de conexão após retentativas ao buscar $uriEfetiva.',
              origem: 'sync_indice',
              acao: 'falha_conexao_apos_retentativas',
            );
          }
          return IndiceEtagOffline(erro: e, stackTrace: stackTrace);
        }
        if (AppLogger.isFalhaConexaoOuTimeout(e) &&
            await _estaConfirmadoSemRede()) {
          if (registrarErroNoLogger) {
            AppLogger.instance.logAviso(
              '[BuscadorIndiceEtag] Dispositivo confirmado sem rede (modo avião/offline); encerrando retentativas para $uriEfetiva.',
              origem: 'sync_indice',
              acao: 'modo_aviao_ou_sem_rede',
            );
          }
          await Future<void>.delayed(_atrasoOfflineConfirmado);
          return IndiceEtagOffline(erro: e, stackTrace: stackTrace);
        }
        await Future<void>.delayed(_retryDelay);
      }
    }

    if (response.statusCode == HttpStatus.ok) {
      return IndiceEtagAtualizado(
        bytes: response.bodyBytes,
        novoEtag: normalizarEtag(response.headers['etag']),
      );
    }

    if (response.statusCode == HttpStatus.notModified) {
      if (rejeitar304SemEtag && etagEnviado == null) {
        final mensagem =
            'Erro HTTP 304 inesperado sem cabeçalho If-None-Match ao consultar ${uriBase.path}.';
        if (registrarErroNoLogger) {
          AppLogger.instance.logError(
            '[BuscadorIndiceEtag] $mensagem',
            stackTrace: StackTrace.current,
            fingerprint: AppLogger.gerarFingerprintFalhaSync(
              servico: 'buscador-indice-etag',
              uri: uriBase,
              statusCode: HttpStatus.notModified,
            ),
          );
        }
        return IndiceEtagErroServidor(
          statusCode: HttpStatus.notModified,
          mensagem: mensagem,
          uri: uriEfetiva,
        );
      }
      return IndiceEtagNaoModificado(
        etagEfetivo: normalizarEtag(response.headers['etag']) ?? etagEnviado,
      );
    }

    final statusCode = response.statusCode;
    final mensagem = 'Erro HTTP $statusCode ao consultar ${uriBase.path}.';
    if (registrarErroNoLogger) {
      if (AppLogger.isFalhaConexaoOuTimeout(statusCode)) {
        AppLogger.instance.logAviso(
          '[BuscadorIndiceEtag] Servidor retornou erro transitório: $statusCode em $uriEfetiva',
          origem: 'sync_indice',
          acao: 'status_http_transitorio',
        );
      } else if (tratarErrosComoExperimental) {
        AppLogger.instance.logAviso(
          '[BuscadorIndiceEtag] Servidor experimental retornou status $statusCode em $uriEfetiva',
          origem: 'sync_indice',
          acao: 'status_servidor_experimental',
        );
      } else {
        AppLogger.instance.logError(
          '[BuscadorIndiceEtag] $mensagem',
          stackTrace: StackTrace.current,
          fingerprint: AppLogger.gerarFingerprintFalhaSync(
            servico: 'buscador-indice-etag',
            uri: uriBase,
            statusCode: statusCode,
          ),
        );
      }
    }
    return IndiceEtagErroServidor(
      statusCode: statusCode,
      mensagem: mensagem,
      uri: uriEfetiva,
    );
  }
}
