// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'dart:isolate';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import '../repositorio_dataset.dart';
import '../editor_croqui.dart';
import '../firebase/app_logger.dart';
import '../firebase/remote_config.dart';
import '../http/cliente_http_aresta.dart';
import '../http/sync_service.dart';
import '../../utils/validador_caminho_confinado.dart';
import 'imagem_arquivo_aresta.dart';

/// Provedor unificado e em camadas para resolução de imagens do ecossistema Aresta.
///
/// Ordem de precedência:
/// 1. Armazenamento local permanente (`$downloadsRoot/<picoId>/...` ou `$downloadsRoot/thumbnails/...`)
/// 2. Cache temporário volátil do sistema operacional (`/temp_cache/<picoId>/<caminho>.<hash>`)
/// 3. Streaming remoto da CDN HTTP com gravação atômica em disco temporário reutilizando
///    o pool Keep-Alive de [ClienteHttpAresta].
abstract final class ProvedorImagemAresta {

  /// Tempo limite máximo para o download completo de uma imagem remota.
  static const Duration tempoLimiteDownload = Duration(seconds: 15);

  /// Registro em memória de downloads ativos para evitar requisições redundantes simultâneas.
  static final Map<String, Future<ImageProvider?>> _downloadsEmAndamento = {};

  /// Registro da última camada de resolução de cada mídia (`'downloads'`, `'temp_cache'`, `'cdn_remoto'`).
  static final Map<String, String> _ultimaOrigemPorMidia = {};

  /// Retorna a camada que resolveu a imagem na última chamada de [resolver]:
  /// `'downloads'`, `'temp_cache'` ou `'cdn_remoto'`.
  static String? obterUltimaOrigemImagem(String caminho, {String? picoId}) {
    final norm = caminho.trim().replaceAll(r'\', '/');
    String clean = norm;
    while (clean.startsWith('./')) {
      clean = clean.substring(2);
    }
    while (clean.startsWith('/')) {
      clean = clean.substring(1);
    }
    if (picoId != null && picoId.trim().isNotEmpty) {
      final p = picoId.trim();
      return _ultimaOrigemPorMidia['$p|$norm'] ??
          _ultimaOrigemPorMidia['$p|$clean'] ??
          _ultimaOrigemPorMidia[norm] ??
          _ultimaOrigemPorMidia[clean];
    }
    return _ultimaOrigemPorMidia[norm] ?? _ultimaOrigemPorMidia[clean];
  }

  static void _registrarOrigemResolucao(
    String picoId,
    String caminhoOriginal,
    String cleanPath,
    String origem,
  ) {
    final norm = caminhoOriginal.trim().replaceAll(r'\', '/');
    _ultimaOrigemPorMidia[norm] = origem;
    _ultimaOrigemPorMidia[cleanPath] = origem;
    if (picoId.trim().isNotEmpty) {
      final p = picoId.trim();
      _ultimaOrigemPorMidia['$p|$norm'] = origem;
      _ultimaOrigemPorMidia['$p|$cleanPath'] = origem;
    }
  }

  /// Resolve e entrega a instância de [ImageProvider] apropriada para a mídia indicada.
  ///
  /// O [checksumSha256] é opcional; quando omitido ou nulo, o provedor tenta
  /// auto-resolvê-lo consultando a tabela de dispersão do [DatasetRepository].
  ///
  /// Se [larguraAlvo] ou [alturaAlvo] forem especificados, o [ImageProvider] resultante
  /// será encapsulado por um [ResizeImage] via [ResizeImage.resizeIfNeeded] para garantir
  /// que a decodificação do bitmap na memória RAM seja otimizada e caiba no orçamento de memória.
  static Future<ImageProvider?> resolver({
    required String picoId,
    required String caminho,
    String? checksumSha256,
    String? baseUrl,
    String? caminhoDownloads,
    String? caminhoCacheVolatil,
    DatasetRepository? datasetRepository,
    ClienteHttpAresta? clienteHttp,
    int? larguraAlvo,
    int? alturaAlvo,
  }) async {
    try {
      if (caminho.trim().isEmpty) return null;
      final bool ehUrlAbsoluta =
          caminho.startsWith('http://') || caminho.startsWith('https://');
      if (picoId.trim().isEmpty && !ehUrlAbsoluta) return null;
      final String slugPico = picoId.trim().isEmpty
          ? ''
          : ValidadorCaminhoConfinado.validarSlugPico(picoId);
      if (!ehUrlAbsoluta) {
        final semQueryParaValidacao = Uri.tryParse(caminho.trim())?.path;
        ValidadorCaminhoConfinado.normalizarCaminhoMidiaRelativo(
          (semQueryParaValidacao != null && semQueryParaValidacao.isNotEmpty)
              ? semQueryParaValidacao
              : caminho,
        );
      }

      ImageProvider? provedorBase;

      String cleanPath = caminho.trim().replaceAll(r'\', '/');
      final uriCaminho = Uri.tryParse(cleanPath);
      final pathSemQuery = (uriCaminho != null && uriCaminho.path.isNotEmpty)
          ? uriCaminho.path
          : cleanPath;

      // Identifica se a mídia solicitada é a miniatura global do catálogo (thumbnails/<picoId>.webp).
      // Não captura imagens internas de capa do croqui (ex: imagens/thumbnail.webp), que possuem
      // resolução e hash próprios registrados em Croqui.arquivos_externos.
      final bool ehThumbnail = picoId.isNotEmpty &&
          (cleanPath.startsWith('thumbnails/') ||
              cleanPath.contains('/thumbnails/') ||
              pathSemQuery.endsWith('/$picoId.webp') ||
              pathSemQuery == '$picoId.webp');

      if (ehThumbnail) {
        cleanPath = 'thumbnails/$picoId.webp';
      } else {
        while (cleanPath.startsWith('./')) {
          cleanPath = cleanPath.substring(2);
        }
        while (cleanPath.startsWith('/')) {
          cleanPath = cleanPath.substring(1);
        }
      }

      // Auto-resolução do checksum SHA-256 via parâmetro de URL ou DatasetRepository se não fornecido
      String? hashEfetivo = checksumSha256;
      if (hashEfetivo == null || hashEfetivo.isEmpty) {
        if (uriCaminho != null && uriCaminho.queryParameters.containsKey('v')) {
          final v = uriCaminho.queryParameters['v'];
          if (v != null && v.isNotEmpty) {
            hashEfetivo = v;
          }
        }
      }

      if (hashEfetivo == null || hashEfetivo.isEmpty) {
        final repo = datasetRepository ?? DatasetRepository.instance;
        if (repo != null) {
          hashEfetivo = repo.obterSha256DaMidia(picoId, cleanPath);
        }
      }

      // 1. Armazenamento Local Permanente ($downloadsRoot/<picoId>/... ou $downloadsRoot/thumbnails/...)
      String? origemResolucao;
      String downloadsRoot = caminhoDownloads ?? '';
      if (downloadsRoot.isEmpty) {
        final docsDir = await getApplicationDocumentsDirectory();
        final editor = EditorDeCroqui.instance;
        downloadsRoot = editor.downloadsPath(docsDir.path);
      }

      final downloadsPicoPath = slugPico.isEmpty
          ? ''
          : ValidadorCaminhoConfinado.resolverCaminhoConfinado(
              downloadsRoot,
              slugPico,
            );

      // 2. Cache Temporário Volátil (/temp_cache)
      String cacheRoot = caminhoCacheVolatil ?? '';
      if (cacheRoot.isEmpty) {
        final tempDir = await getTemporaryDirectory();
        cacheRoot = '${tempDir.path}/temp_cache';
      }

      String caminhoLocalCache = cleanPath;
      if (caminhoLocalCache.startsWith('http://') ||
          caminhoLocalCache.startsWith('https://')) {
        final uri = Uri.tryParse(caminhoLocalCache);
        if (uri != null) {
          caminhoLocalCache = uri.path;
          while (caminhoLocalCache.startsWith('/')) {
            caminhoLocalCache = caminhoLocalCache.substring(1);
          }
        }
      }

      final String caminhoDestinoCache = ehThumbnail
          ? '$cacheRoot/thumbnails/$picoId.webp${hashEfetivo != null && hashEfetivo.isNotEmpty ? '.$hashEfetivo' : ''}'
          : '$cacheRoot/$picoId/$caminhoLocalCache${hashEfetivo != null && hashEfetivo.isNotEmpty ? '.$hashEfetivo' : ''}';

      if (slugPico.isNotEmpty) {
        final resultadoLocal = await _resolverArquivoLocalEmIsolate(
          slugPico: slugPico,
          caminho: caminho,
          ehThumbnail: ehThumbnail,
          downloadsRoot: downloadsRoot,
          downloadsPicoPath: downloadsPicoPath,
          cacheRoot: cacheRoot,
          caminhoDestinoCache: caminhoDestinoCache,
          hashEfetivo: hashEfetivo,
          baseUrlOficial: '${RemoteConfigService.instance.officialServerUrl}/',
        );
        if (resultadoLocal != null) {
          provedorBase = ImagemArquivoAresta(
            File(resultadoLocal.caminhoArquivo),
            checksumSha256: hashEfetivo,
          );
          origemResolucao = resultadoLocal.origem;
        }
      }

      // 3. Streaming Remoto / CDN com Gravação Atômica no Cache Volátil
      if (provedorBase == null) {
        String serverBase = baseUrl ?? '';
        if (serverBase.isEmpty) {
          if (caminho.startsWith('http://') || caminho.startsWith('https://')) {
            final uri = Uri.tryParse(caminho);
            if (uri != null) {
              final segments = uri.pathSegments;
              if (segments.isNotEmpty && segments.first.startsWith('v')) {
                serverBase = '${uri.scheme}://${uri.host}${uri.hasPort ? ':${uri.port}' : ''}/${segments.first}';
              } else {
                serverBase = '${uri.scheme}://${uri.host}${uri.hasPort ? ':${uri.port}' : ''}';
              }
            }
          }
          if (serverBase.isEmpty) {
            final overrideSync = SyncService.baseUrlOverride?.trim() ?? '';
            if (overrideSync.isNotEmpty) {
              serverBase = overrideSync.replaceAll(RegExp(r'/+$'), '');
            } else {
              serverBase = EditorDeCroqui.instanciaOuNula?.activeBaseUrl ??
                  RemoteConfigService.instance.officialServerUrl;
            }
          }
        }

        String urlFinal;
        if (ehThumbnail && picoId.isNotEmpty) {
          // Garante rota canônica na CDN (/thumbnails/<picoId>.webp)
          urlFinal = '$serverBase/thumbnails/$picoId.webp';
        } else if (caminho.startsWith('http://') || caminho.startsWith('https://')) {
          urlFinal = caminho;
        } else {
          String remotePath = cleanPath;
          String baseDir = _obterBaseDirDoIndice(picoId);
          if (baseDir.isNotEmpty &&
              !remotePath.startsWith(baseDir) &&
              !remotePath.startsWith('picos/')) {
            remotePath = '$baseDir/$cleanPath';
          }
          urlFinal = '$serverBase/$remotePath';
        }

        // Se o hash for ausente ou nulo, recorre ao NetworkImage sem persistir em disco.
        // Emite logError apenas se o croqui estiver baixado offline; caso contrário, emite logAviso.
        if (hashEfetivo == null || hashEfetivo.isEmpty) {
          final repo = datasetRepository ?? DatasetRepository.instance;
          final bool ehBaixadoOffline = repo?.isPicoDownloaded(picoId) ?? false;
          final mensagem =
              'Checksum SHA-256 ausente ou nulo para mídia remota $picoId em $caminho. Recorrendo a NetworkImage sem cache volátil.';
          if (ehBaixadoOffline) {
            AppLogger.instance.logError(
              mensagem,
              stackTrace: StackTrace.current,
            );
          } else {
            AppLogger.instance.logAviso(
              mensagem,
              origem: 'midia',
              acao: 'fallback_cdn_remoto',
            );
          }
          provedorBase = NetworkImage(urlFinal);
          origemResolucao = 'cdn_remoto';
        } else {
          final uri = Uri.parse(urlFinal);
          final queryParams = Map<String, String>.from(uri.queryParameters);
          queryParams['v'] = hashEfetivo;
          urlFinal = uri.replace(queryParameters: queryParams).toString();

          final chaveDownload = caminhoDestinoCache;
          if (_downloadsEmAndamento.containsKey(chaveDownload)) {
            provedorBase = await _downloadsEmAndamento[chaveDownload];
            if (provedorBase != null) {
              origemResolucao = 'cdn_remoto';
            }
          } else {
            final futureDownload = _baixarESalvarNoCache(
              urlFinal: urlFinal,
              caminhoDestino: caminhoDestinoCache,
              hashEsperado: hashEfetivo,
              clienteHttp: clienteHttp,
            );
            _downloadsEmAndamento[chaveDownload] = futureDownload;
            try {
              provedorBase = await futureDownload;
              if (provedorBase != null) {
                origemResolucao = 'cdn_remoto';
              }
            } finally {
              _downloadsEmAndamento.remove(chaveDownload);
            }
          }
        }
      }

      if (provedorBase != null && origemResolucao != null) {
        _registrarOrigemResolucao(picoId, caminho, cleanPath, origemResolucao);
      }

      if (provedorBase != null && (larguraAlvo != null || alturaAlvo != null)) {
        return ResizeImage.resizeIfNeeded(larguraAlvo, alturaAlvo, provedorBase);
      }

      return provedorBase;
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        'Erro ao resolver provedor de imagem para $picoId em $caminho',
        error: e,
        stackTrace: stackTrace,
      );
    }
    return null;
  }

  /// Pré-carrega uma imagem diretamente para o armazenamento local ou cache em disco (`temp_cache`),
  /// sem decodificar o bitmap para a memória RAM e sem registrá-la no [ImageCache] do Flutter.
  ///
  /// Possui três propriedades garantidas:
  /// 1. **Idempotente**: Se o arquivo já existe no disco (`/downloads` ou `/temp_cache`), retorna
  ///    o [File] imediatamente sem nenhuma requisição de rede.
  /// 2. **Deduplicado**: Aproveita o mapa interno [_downloadsEmAndamento] para reutilizar conexões HTTP
  ///    ativas caso múltiplas rotinas solicitem a mesma mídia simultaneamente.
  /// 3. **Leve**: Grava os bytes compactados brutos diretamente no disco via I/O de arquivo. Não chama
  ///    `precacheImage`, não cria texturas e não consome memória de vídeo ou processamento de GPU.
  ///
  /// Retorna a referência ao [File] salvo em disco em caso de sucesso, ou `null` se houver falha
  /// de conexão ou dados inválidos.
  static Future<File?> preCarregarNoDisco({
    required String picoId,
    required String caminho,
    String? checksumSha256,
    String? baseUrl,
    String? caminhoDownloads,
    String? caminhoCacheVolatil,
    DatasetRepository? datasetRepository,
    ClienteHttpAresta? clienteHttp,
  }) async {
    if (picoId.trim().isEmpty || caminho.trim().isEmpty) return null;

    final provedor = await resolver(
      picoId: picoId,
      caminho: caminho,
      checksumSha256: checksumSha256,
      baseUrl: baseUrl,
      caminhoDownloads: caminhoDownloads,
      caminhoCacheVolatil: caminhoCacheVolatil,
      datasetRepository: datasetRepository,
      clienteHttp: clienteHttp,
    );

    if (provedor is ImagemArquivoAresta) {
      return provedor.arquivo;
    }
    return null;
  }

  /// Realiza o download atômico da imagem remota reutilizando a conexão Keep-Alive de
  /// [ClienteHttpAresta] e persiste no cache volátil.
  static Future<ImageProvider?> _baixarESalvarNoCache({
    required String urlFinal,
    required String caminhoDestino,
    required String hashEsperado,
    ClienteHttpAresta? clienteHttp,
  }) async {
    final cliente = clienteHttp ?? ClienteHttpAresta.instancia;
    try {
      final response = await cliente
          .get(Uri.parse(urlFinal))
          .timeout(tempoLimiteDownload);
      if (response.statusCode == 200) {
        final bytesResposta = response.bodyBytes;
        final hashCalculado = await Isolate.run(
          () => sha256.convert(bytesResposta).toString(),
        );
        if (hashCalculado.toLowerCase() != hashEsperado.trim().toLowerCase()) {
          throw FormatException(
            'Checksum SHA-256 divergente para imagem online ($urlFinal): esperado=$hashEsperado, recebido=$hashCalculado',
          );
        }
        final arquivoDestino = File(caminhoDestino);
        await arquivoDestino.parent.create(recursive: true);
        final arquivoTmp = File('$caminhoDestino.tmp');
        await arquivoTmp.writeAsBytes(bytesResposta, flush: true);
        await arquivoTmp.rename(caminhoDestino);

        // Expurga versões anteriores do mesmo arquivo com hashes divergentes
        await _expurgarVersoesAntigas(caminhoDestino);

        return ImagemArquivoAresta(File(caminhoDestino), checksumSha256: hashEsperado);
      } else {
        AppLogger.instance.logAviso(
          'HTTP ${response.statusCode} ao baixar imagem $urlFinal',
          origem: 'midia',
          acao: 'falha_http_download_imagem',
        );
      }
    } catch (e, stackTrace) {
      if (AppLogger.isFalhaConexaoOuTimeout(e)) {
        AppLogger.instance.logAviso(
          'Falha de conexão ao baixar e persistir imagem em cache volátil: $urlFinal ($e)',
          origem: 'midia',
          acao: 'falha_conexao_download_imagem',
        );
      } else {
        AppLogger.instance.logError(
          'Falha ao baixar e persistir imagem em cache volátil: $urlFinal',
          error: e,
          stackTrace: stackTrace,
        );
      }
    }
    return null;
  }

  /// Expurga arquivos de versões anteriores da mesma mídia que possuam hashes divergentes.
  ///
  /// No cache volátil (`temp_cache`), os arquivos seguem o padrão `<nome_original>.<hash>`,
  /// como por exemplo `capa.png.a1b2c3d4` ou `pico_baú.webp.e5f6g7h8`.
  /// Quando uma nova versão da mesma mídia é baixada com um novo hash, esta rotina localiza
  /// e deleta do mesmo diretório quaisquer arquivos irmãos que possuam o mesmo `<nome_original>`
  /// mas com hash anterior divergente, prevenindo o acúmulo desnecessário de cache em disco.
  static Future<void> _expurgarVersoesAntigas(String caminhoArquivoSalvo) async {
    final arquivoRecemSalvo = File(caminhoArquivoSalvo);
    final diretorioPai = arquivoRecemSalvo.parent;
    final nomeArquivoRecemSalvo =
        arquivoRecemSalvo.path.replaceAll(r'\', '/').split('/').last;
    final indiceUltimoPonto = nomeArquivoRecemSalvo.lastIndexOf('.');
    final nomeOriginalDaMidia =
        nomeArquivoRecemSalvo.substring(0, indiceUltimoPonto);
    final prefixoVersoesIrmas = '$nomeOriginalDaMidia.';

    await for (final entidade in diretorioPai.list()) {
      if (entidade is! File) continue;
      final nomeArquivoIrmao =
          entidade.path.replaceAll(r'\', '/').split('/').last;
      if (nomeArquivoIrmao.startsWith(prefixoVersoesIrmas) &&
          nomeArquivoIrmao != nomeArquivoRecemSalvo) {
        await entidade.delete();
      }
    }
  }


  /// Recupera o diretório base do pico a partir do índice carregado em memória.
  static String _obterBaseDirDoIndice(String picoId) {
    final repo = DatasetRepository.instance;
    if (repo != null) {
      final indice = repo.indiceData.value;
      if (indice != null) {
        final match = indice.croquis.where((r) => r.id == picoId);
        if (match.isNotEmpty) {
          final caminhoRelativo = match.first.caminhoRelativo;
          final lastSlash = caminhoRelativo.lastIndexOf('/');
          if (lastSlash != -1) {
            return caminhoRelativo.substring(0, lastSlash);
          }
        }
      }
    }
    return 'picos/$picoId';
  }

  /// Executa todas as verificações de existência e varreduras recursivas em `/downloads` e `/temp_cache`
  /// em um único turno de `Isolate.run`, preservando o orçamento de meio frame do UI Isolate.
  static Future<({String caminhoArquivo, String origem})?>
      _resolverArquivoLocalEmIsolate({
    required String slugPico,
    required String caminho,
    required bool ehThumbnail,
    required String downloadsRoot,
    required String downloadsPicoPath,
    required String cacheRoot,
    required String caminhoDestinoCache,
    required String? hashEfetivo,
    required String baseUrlOficial,
  }) =>
          Isolate.run(() async {
            if (ehThumbnail) {
              final thumbDownloads = File(
                ValidadorCaminhoConfinado.resolverCaminhoConfinado(
                  downloadsRoot,
                  'thumbnails/$slugPico.webp',
                ),
              );
              if (await thumbDownloads.exists()) {
                return (
                  caminhoArquivo: thumbDownloads.path,
                  origem: 'downloads',
                );
              }
            }

            if (downloadsPicoPath.isNotEmpty) {
              final localFile = await _buscarArquivoNoDiretorio(
                downloadsPicoPath,
                caminho,
                baseUrlOficial: baseUrlOficial,
              );
              if (localFile != null) {
                return (caminhoArquivo: localFile.path, origem: 'downloads');
              }
            }

            if (hashEfetivo != null && hashEfetivo.isNotEmpty) {
              final arquivoCacheHash = File(caminhoDestinoCache);
              if (await arquivoCacheHash.exists()) {
                return (
                  caminhoArquivo: arquivoCacheHash.path,
                  origem: 'temp_cache',
                );
              }
            }

            final cacheFile = await _buscarArquivoNoDiretorio(
              '$cacheRoot/$slugPico',
              caminho,
              baseUrlOficial: baseUrlOficial,
            );
            if (cacheFile != null) {
              return (caminhoArquivo: cacheFile.path, origem: 'temp_cache');
            }
            return null;
          });

  /// Busca assincronamente um arquivo em um diretório através de caminho direto ou busca recursiva.
  static Future<File?> _buscarArquivoNoDiretorio(
    String rootDir,
    String path, {
    required String baseUrlOficial,
  }) async {
    final dir = Directory(rootDir);
    if (!await dir.exists()) return null;

    String cleanUrl = Uri.decodeFull(path);
    if (cleanUrl.startsWith(baseUrlOficial)) {
      final relativePath = cleanUrl.replaceFirst(baseUrlOficial, '');
      final directFile = File('$rootDir/$relativePath');
      if (ValidadorCaminhoConfinado.estaDentroDaRaiz(
            rootDir,
            directFile.path,
          ) &&
          await directFile.exists()) {
        return directFile;
      }
    }

    String cleanPath = path.trim().replaceAll(r'\', '/');
    while (cleanPath.startsWith('./')) {
      cleanPath = cleanPath.substring(2);
    }
    while (cleanPath.startsWith('/')) {
      cleanPath = cleanPath.substring(1);
    }
    final directFile = File('$rootDir/$cleanPath');
    if (ValidadorCaminhoConfinado.estaDentroDaRaiz(rootDir, directFile.path) &&
        await directFile.exists()) {
      return directFile;
    }

    String fileName = cleanPath.split('/').last;
    if (fileName.isNotEmpty) {
      final searchName = Uri.decodeComponent(fileName).toLowerCase();
      String searchBaseName = searchName.contains('.')
          ? searchName.substring(0, searchName.lastIndexOf('.'))
          : searchName;

      await for (final entity in dir.list(recursive: true)) {
        if (entity is File) {
          final String ePath = entity.path.replaceAll('\\', '/');
          final String eName = ePath.split('/').last;
          final String eNameLower = Uri.decodeComponent(eName).toLowerCase();

          if (eNameLower == searchName) return entity;

          String eBaseName = eNameLower.contains('.')
              ? eNameLower.substring(0, eNameLower.lastIndexOf('.'))
              : eNameLower;

          if (eBaseName == searchBaseName) return entity;
        }
      }
    }
    return null;
  }
}
