// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'dart:typed_data';
import 'package:frontend/services/firebase/app_logger.dart';
import '../../aresta_api/openapi/generated/dart/catalogo.dart';
import '../../aresta_api/proto/generated/indice.pb.dart';
import '../editor_croqui.dart';
import 'cliente_http_aresta.dart';

/// Resultado base para a busca do índice de croquis.
sealed class FetchIndiceResult {}

/// Retornado quando o índice não sofreu alterações no servidor (304 Not Modified).
class IndiceUnchanged extends FetchIndiceResult {}

/// Retornado quando o índice foi atualizado ou baixado pela primeira vez.
class IndiceUpdated extends FetchIndiceResult {
  final Indice newIndice;
  final Uint8List rawBytes;
  final String? newEtag;

  IndiceUpdated({
    required this.newIndice,
    required this.rawBytes,
    this.newEtag,
  });
}

/// Retornado quando não foi possível obter ou decodificar o índice por falha de conexão/offline.
class IndiceOffline extends FetchIndiceResult {}

/// Retornado quando o servidor respondeu com um código HTTP de erro (ex: 404, 500).
class IndiceErroServidor extends FetchIndiceResult {
  /// Código de status HTTP retornado pelo servidor.
  final int statusCode;

  IndiceErroServidor(this.statusCode);
}

/// Limite padrão de transferências simultâneas em voo para lotes de miniaturas e mídias.
const int kLimiteConcorrenciaDownloads = 4;

/// Resultado tipado para o download individual de um arquivo binário,
/// preservando a distinção entre falha transitória de conectividade e erro definitivo do servidor.
sealed class ResultadoDownloadArquivo {
  const ResultadoDownloadArquivo();
}

/// Retornado quando o arquivo foi transferido integralmente com status HTTP 200.
class DownloadArquivoSucesso extends ResultadoDownloadArquivo {
  /// Conteúdo binário recebido na resposta HTTP.
  final Uint8List bytes;

  const DownloadArquivoSucesso(this.bytes);
}

/// Retornado quando o download falhou por ausência de rede, socket abortado, timeout
/// ou indisponibilidade transitória de gateway/rate-limit (`502`, `503`, `504`, `429`).
class DownloadArquivoFalhaConectividade extends ResultadoDownloadArquivo {
  const DownloadArquivoFalhaConectividade();
}

/// Retornado quando o servidor respondeu com um código HTTP definitivo diferente de 200 (ex.: `404`, `500`).
class DownloadArquivoFalhaServidor extends ResultadoDownloadArquivo {
  /// Código de status HTTP retornado pelo servidor.
  final int statusCode;

  const DownloadArquivoFalhaServidor(this.statusCode);
}

/// Executa o processamento assíncrono de [itens] respeitando o teto de [limiteConcorrencia]
/// tarefas simultâneas em voo e interrompendo a retirada de novos itens caso [deveAbortarFila]
/// retorne `true` (curto-circuito em queda de conectividade).
Future<List<R>> executarLoteComConcorrenciaLimitada<T, R>({
  required List<T> itens,
  required Future<R> Function(T item) executarItem,
  int limiteConcorrencia = kLimiteConcorrenciaDownloads,
  bool Function()? deveAbortarFila,
}) async {
  final int total = itens.length;
  final int workers = total < limiteConcorrencia ? total : limiteConcorrencia;
  final Map<int, R> resultadosPorIndice = <int, R>{};
  int proximoIndice = 0;

  Future<void> executarWorker() async {
    while (proximoIndice < total) {
      if (deveAbortarFila != null && deveAbortarFila()) {
        return;
      }
      final int indiceAtual = proximoIndice++;
      resultadosPorIndice[indiceAtual] = await executarItem(itens[indiceAtual]);
    }
  }

  await Future.wait(
    List<Future<void>>.generate(workers, (_) => executarWorker()),
  );

  final indicesOrdenados = resultadosPorIndice.keys.toList()..sort();
  return <R>[
    for (final indice in indicesOrdenados) resultadosPorIndice[indice] as R,
  ];
}

/// Gerencia as requisições de rede para sincronização,
/// ocultando detalhes como retries, cabeçalhos HTTP e caminhos de fallback.
class SyncNetwork {
  final ClienteHttpAresta client;

  /// Intervalo de espera entre retentativas em caso de falha de rede.
  final Duration retryDelay;

  SyncNetwork([
    ClienteHttpAresta? client,
    this.retryDelay = const Duration(seconds: 2),
  ]) : client = client ?? ClienteHttpAresta.instancia;

  /// Executa uma função [action] com repetições automáticas em caso de erro.
  Future<T?> _executeWithRetries<T>(
    Future<T> Function() action, {
    int retries = 3,
  }) async {
    while (retries > 0) {
      try {
        return await action();
      } catch (e, stackTrace) {
        if (AppLogger.isFalhaConexaoOuTimeout(e)) {
          AppLogger.instance.logAviso(
            '[SyncNetwork] Falha transitória na tentativa de fetch (tentativas restantes: ${retries - 1}): $e',
          );
        } else {
          AppLogger.instance.logError(
            '[SyncNetwork] Erro na tentativa de fetch',
            error: e,
            stackTrace: stackTrace,
          );
        }
        retries--;
        if (retries > 0) {
          await Future.delayed(retryDelay);
        }
      }
    }
    return null;
  }

  /// Busca o arquivo de índice mestre (`indice.binarypb`) com suporte automático a retries.
  ///
  /// Retorna uma variante de [FetchIndiceResult] ([IndiceUnchanged], [IndiceUpdated],
  /// [IndiceOffline] ou [IndiceErroServidor]).
  Future<FetchIndiceResult> fetchIndiceWithRetries(
    String baseUrl,
    String? localEtag, {
    int retries = 3,
    bool forceBypassCache = false,
  }) async {
    final response = await _executeWithRetries(() async {
      String urlStr = '$baseUrl/indice.binarypb';
      if (forceBypassCache) {
        final timestamp = DateTime.now().millisecondsSinceEpoch;
        urlStr += '?t=$timestamp';
      }
      final request = Request('GET', Uri.parse(urlStr));
      if (localEtag != null && localEtag.isNotEmpty) {
        request.headers['If-None-Match'] = localEtag;
      }
      final streamedResponse = await client.send(request);
      return await Response.fromStream(streamedResponse);
    }, retries: retries);

    if (response == null) {
      AppLogger.instance.logAviso(
        '[SyncNetwork] Falha de conexão após várias tentativas de sincronização do índice.',
      );
      return IndiceOffline();
    }

    if (response.statusCode == 200) {
      try {
        final bytes = response.bodyBytes;
        final indice = Indice.fromBuffer(bytes);
        return IndiceUpdated(
          newIndice: indice,
          rawBytes: bytes,
          newEtag: response.headers['etag'],
        );
      } catch (e, stackTrace) {
        AppLogger.instance.logError(
          'Falha ao parsear binário do índice',
          error: e,
          stackTrace: stackTrace,
        );
        return IndiceOffline();
      }
    } else if (response.statusCode == 304) {
      return IndiceUnchanged();
    } else {
      if (AppLogger.isFalhaConexaoOuTimeout(response.statusCode)) {
        AppLogger.instance.logAviso(
          '[SyncNetwork] Servidor retornou erro transitório: ${response.statusCode}',
        );
      } else if (EditorDeCroqui.isUrlExperimental(baseUrl)) {
        AppLogger.instance.logAviso(
          '[SyncNetwork] Servidor experimental retornou status ${response.statusCode} em $baseUrl',
        );
      } else {
        AppLogger.instance.logError(
          'Server returned an error: ${response.statusCode}',
          stackTrace: StackTrace.current,
        );
      }
      return IndiceErroServidor(response.statusCode);
    }
  }

  /// Realiza o download de um arquivo classificando explicitamente o resultado entre
  /// sucesso ([DownloadArquivoSucesso]), falha transitória de conectividade
  /// ([DownloadArquivoFalhaConectividade]) ou erro definitivo do servidor ([DownloadArquivoFalhaServidor]).
  Future<ResultadoDownloadArquivo> baixarArquivoComDiagnostico(
    String url, {
    int retries = 3,
  }) async {
    final response = await _executeWithRetries(() async {
      return await client.get(
        Uri.parse(url),
        headers: {
          'Connection': 'Keep-Alive',
          'Keep-Alive': 'timeout=5, max=1000',
        },
      );
    }, retries: retries);

    if (response == null) {
      return const DownloadArquivoFalhaConectividade();
    }

    if (response.statusCode == 200) {
      return DownloadArquivoSucesso(response.bodyBytes);
    }

    if (AppLogger.isFalhaConexaoOuTimeout(response.statusCode)) {
      AppLogger.instance.logAviso(
        '[SyncNetwork] Falha transitória ao baixar $url, status: ${response.statusCode}',
      );
      return const DownloadArquivoFalhaConectividade();
    }

    if (EditorDeCroqui.isUrlExperimental(url)) {
      AppLogger.instance.logAviso(
        '[SyncNetwork] Servidor experimental retornou status ${response.statusCode} ao baixar $url',
      );
    } else {
      AppLogger.instance.logError(
        '[SyncNetwork] Failed to download $url, status: ${response.statusCode}',
        stackTrace: StackTrace.current,
      );
    }
    return DownloadArquivoFalhaServidor(response.statusCode);
  }

  /// Realiza uma requisição GET para realizar o download de um arquivo.
  /// Oculta os códigos de status e retries, retornando os bytes binários do arquivo
  /// ou `null` caso ocorram erros ou falhas definitivas de rede.
  Future<Uint8List?> downloadFile(String url, {int retries = 3}) async {
    final resultado = await baixarArquivoComDiagnostico(url, retries: retries);
    if (resultado is DownloadArquivoSucesso) {
      return resultado.bytes;
    }
    return null;
  }

  /// Consulta o endpoint `/sync` do servidor do catálogo (`catalogo.arestaclimb.com/sync`)
  /// para obter as atualizações incrementais (deltas) ou instrução de download completo (`full_download`).
  ///
  /// Retorna [RespostaSyncCatalogo] em caso de resposta HTTP 200 válida, ou `null`
  /// em caso de erro de rede, status HTTP diferente de 200 ou JSON malformado.
  Future<RespostaSyncCatalogo?> consultarSyncCatalogo({
    required String versaoLocal,
    required String versaoDestino,
    String urlBaseCatalogo = urlServidorPadraoCatalogo,
    int retries = 3,
  }) async {
    final uri = Uri.parse('$urlBaseCatalogo$rotaSincronizarCatalogo').replace(
      queryParameters: <String, String>{
        'versao_local': versaoLocal,
        'versao_destino': versaoDestino,
      },
    );

    final response = await _executeWithRetries(() async {
      return await client.get(uri);
    }, retries: retries);

    if (response == null || response.statusCode != 200) {
      if (response != null) {
        AppLogger.instance.logAviso(
          '[SyncNetwork] Falha ao consultar sync do catálogo em $uri, status: ${response.statusCode}',
        );
      }
      return null;
    }

    try {
      final jsonMap =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      return RespostaSyncCatalogo.fromJson(jsonMap);
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        '[SyncNetwork] Falha ao decodificar resposta JSON de sync do catálogo',
        error: e,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  /// Realiza o download binário completo do banco SQLite `catalogo.db` a partir de [baseUrl].
  ///
  /// Quando [versaoCatalogo] é informada, adiciona `?v=<versaoCatalogo>` para evitar cache stale na CDN.
  Future<Uint8List?> baixarCatalogoCompleto(
    String baseUrl, {
    String? versaoCatalogo,
    int retries = 3,
  }) async {
    final sufixoCache = (versaoCatalogo != null && versaoCatalogo.isNotEmpty)
        ? '?v=$versaoCatalogo'
        : '';
    return downloadFile('$baseUrl/catalogo.db$sufixoCache', retries: retries);
  }
}
