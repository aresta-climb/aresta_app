// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'dart:isolate';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import '../../aresta_api/proto/generated/croqui.pb.dart';
import '../../aresta_api/proto/generated/indice.pb.dart';
import '../../utils/validador_caminho_confinado.dart';
import '../dataset/normalizador_croqui.dart';
import '../firebase/app_logger.dart';
import 'cliente_http_aresta.dart';
import 'sync_armazenamento.dart';
import 'sync_rede.dart';

/// Argumentos necessários para instanciar o [downloadIsolateMain].
///
/// Como Isolates não compartilham memória com a Main Isolate (Thread da UI),
/// todos os dados de configuração e a porta de comunicação de mão única
/// ([SendPort]) precisam ser empacotados e serializados nesta classe de entrada.
class DownloadIsolateArgs {
  final Uint8List newResumoBytes;
  final String downloadsDirPath;
  final String baseUrl;
  final SendPort sendPort;
  final Duration timeoutDuration;
  final String? tempCacheDirPath;

  DownloadIsolateArgs({
    required this.newResumoBytes,
    required this.downloadsDirPath,
    required this.baseUrl,
    required this.sendPort,
    this.timeoutDuration = const Duration(seconds: 30),
    this.tempCacheDirPath,
  });
}

/// Resultado final do processamento empacotado que o Isolate envia para a Main Thread.
///
/// Contém o resumo das operações físicas (arquivos deletados e temporários a renomear),
/// o novo buffer de dados que o Dart (Main Isolate) usará para atualizar
/// a memória do aplicativo de forma atômica e segura, e o [rastreamentoPilha]
/// em caso de erro para diagnósticos no Crashlytics.
class DownloadIsolateResult {
  final List<String> filesToDelete;
  final Map<String, String> filesToRename;
  final Uint8List? newPicoDataBytes;
  final String? error;
  final String? rastreamentoPilha;

  /// Indica se a falha foi causada por divergência de SHA-256 ou recurso ausente (`HTTP 4xx`),
  /// sinalizando que o índice local pode estar obsoleto em relação à CDN.
  final bool teveDivergenciaIntegridade;

  /// Indica se a falha decorreu de queda de rede, socket abortado, timeout ou gateway transitório (`5xx`/`429`).
  final bool teveFalhaConectividade;

  DownloadIsolateResult({
    required this.filesToDelete,
    required this.filesToRename,
    this.newPicoDataBytes,
    this.error,
    this.rastreamentoPilha,
    this.teveDivergenciaIntegridade = false,
    this.teveFalhaConectividade = false,
  });
}

/// Identifica se um código HTTP indica falha de rede transitória passível de retentativa (502, 503, 504, 429).
bool ehStatusTransitorio(int statusCode) {
  return statusCode == 502 ||
      statusCode == 503 ||
      statusCode == 504 ||
      statusCode == 429;
}

/// Ponto de entrada (Entrypoint) estático para o Isolate de download em background.
///
/// Esta função roda em uma thread computacional apartada (Background Isolate),
/// totalmente isolada do Event Loop principal (Main Isolate) onde a UI funciona.
///
/// **Fluxo de Trabalho**:
/// 1. Baixa o arquivo principal (`.binarypb`) como um `.tmp` e valida o seu Hash.
/// 2. Lê os arquivos antigos e novos para definir um Diff (arquivos a deletar vs a baixar).
/// 3. Inicia downloads atômicos dos arquivos de mídia (`.tmp`) paralelamente.
/// 4. Emite mensagens do tipo [double] periodicamente via `args.sendPort` com o progresso de 0.0 a 1.0.
/// 5. Ao finalizar (ou falhar), envia um objeto [DownloadIsolateResult] de volta à Thread principal.
///
/// **Ausência de Race Conditions**:
/// Como este método apenas baixa para `.tmp` e não faz o `rename` dos arquivos originais,
/// ele nunca interfere na leitura em disco que o App possa estar fazendo na Thread principal.
Future<void> downloadIsolateMain(DownloadIsolateArgs args) async {
  final client = ClienteHttpAresta.instancia;
  try {
    final storage = SyncStorage();
    final newResumo = ResumoCroqui.fromBuffer(args.newResumoBytes);
    final id = ValidadorCaminhoConfinado.validarSlugPico(newResumo.id);
    final url = '${args.baseUrl}/${newResumo.caminhoRelativo}';
    final picoDirPath = ValidadorCaminhoConfinado.resolverCaminhoConfinado(
      args.downloadsDirPath,
      id,
    );
    final picoFilePath = '$picoDirPath/compilado.binarypb';
    final tmpPicoFilePath = '$picoDirPath/compilado.binarypb.tmp';
    final legacyPicoFilePath = '$picoDirPath/$id.binarypb';

    final List<String> errosDownloads = [];
    String ultimoRastreamentoPilha = StackTrace.current.toString();
    bool teveDivergenciaIntegridade = false;
    bool teveFalhaConectividade = false;

    // Auxiliar para download atômico com aproveitamento do cache volátil (temp_cache) e retentativas resilientes.
    Future<bool> downloadAtomic(
      String fileUrl,
      String tmpPath,
      String expectedHash, {
      String? caminhoRelativo,
    }) async {
      final isTmpValid = await storage.validateExistingTmpFile(
        tmpPath,
        expectedHash,
      );
      if (isTmpValid) return true;

      // 1. Verificação prévia no cache volátil (temp_cache):
      // Se a mídia com o hash SHA-256 esperado já residir no cache temporário volátil,
      // copia diretamente para o arquivo de destino temporário (.tmp) sem acionar requisição de rede.
      if (args.tempCacheDirPath != null &&
          args.tempCacheDirPath!.isNotEmpty &&
          expectedHash.isNotEmpty &&
          caminhoRelativo != null &&
          caminhoRelativo.isNotEmpty) {
        final caminhoLimpo =
            ValidadorCaminhoConfinado.normalizarCaminhoMidiaRelativo(
              caminhoRelativo,
            );
        final String caminhoNoCache;
        if (caminhoLimpo.startsWith('thumbnails/')) {
          caminhoNoCache = ValidadorCaminhoConfinado.resolverCaminhoConfinado(
            args.tempCacheDirPath!,
            'thumbnails/$id.webp.$expectedHash',
          );
        } else {
          caminhoNoCache = ValidadorCaminhoConfinado.resolverCaminhoConfinado(
            args.tempCacheDirPath!,
            '$id/$caminhoLimpo.$expectedHash',
          );
        }

        final arquivoCache = File(caminhoNoCache);
        if (arquivoCache.existsSync()) {
          try {
            await File(tmpPath).parent.create(recursive: true);
            await arquivoCache.copy(tmpPath);
            final valido =
                await storage.validateExistingTmpFile(tmpPath, expectedHash);
            if (valido) {
              return true;
            }
          } catch (e) {
            // Em caso de falha de I/O na cópia, registra aviso de observabilidade e prossegue para o download HTTP resiliente
            AppLogger.instance.logAviso(
              '🛑 [SyncIsolate] Falha de I/O ao copiar mídia do cache volátil ($caminhoNoCache) para $tmpPath: $e. Prosseguindo com download HTTP.',
              origem: 'sync_isolate',
              acao: 'falha_copia_cache_volatil',
            );
          }
        }
      }

      final cacheBustingUrl = fileUrl.contains('?')
          ? '$fileUrl&v=$expectedHash'
          : '$fileUrl?v=$expectedHash';

      int tentativa = 0;
      const int maxTentativas = 3;

      while (tentativa < maxTentativas) {
        tentativa++;
        try {
          final response = await client
              .get(Uri.parse(cacheBustingUrl))
              .timeout(args.timeoutDuration);

          if (response.statusCode != 200) {
            final erroMsg =
                'HTTP ${response.statusCode} ao baixar $cacheBustingUrl';
            AppLogger.instance.logAviso(
              '🛑 [SyncIsolate] $erroMsg (tentativa $tentativa/$maxTentativas)',
              origem: 'sync_isolate',
              acao: 'falha_http_download_midia',
            );

            if (ehStatusTransitorio(response.statusCode)) {
              if (tentativa < maxTentativas) {
                await Future.delayed(Duration(milliseconds: 150 * tentativa));
                continue;
              }
              teveFalhaConectividade = true;
            } else if (response.statusCode >= 400 &&
                response.statusCode < 500) {
              teveDivergenciaIntegridade = true;
            }

            errosDownloads.add(erroMsg);
            ultimoRastreamentoPilha = StackTrace.current.toString();
            return false;
          }

          final hashCalculado = sha256.convert(response.bodyBytes).toString();
          if (expectedHash.isEmpty || hashCalculado != expectedHash) {
            final erroMsg =
                'Checksum SHA-256 inválido para $tmpPath. Esperado: $expectedHash';
            AppLogger.instance.logAviso(
              '🛑 [SyncIsolate] $erroMsg',
              origem: 'sync_isolate',
              acao: 'checksum_sha256_invalido',
            );
            errosDownloads.add(erroMsg);
            ultimoRastreamentoPilha = StackTrace.current.toString();
            teveDivergenciaIntegridade = true;
            return false;
          }

          await storage.saveTmpFile(tmpPath, response.bodyBytes);
          return true;
        } catch (e, stack) {
          final erroMsg = 'Exceção ao baixar $fileUrl: $e';
          AppLogger.instance.logAviso(
            '🛑 [SyncIsolate] $erroMsg (tentativa $tentativa/$maxTentativas)',
            origem: 'sync_isolate',
            acao: 'excecao_download_midia',
          );

          if (tentativa < maxTentativas) {
            await Future.delayed(Duration(milliseconds: 150 * tentativa));
            continue;
          }

          if (AppLogger.isFalhaConexaoOuTimeout(e)) {
            teveFalhaConectividade = true;
          }
          errosDownloads.add(erroMsg);
          ultimoRastreamentoPilha = stack.toString();
          return false;
        }
      }
      return false;
    }

    // Progresso inicial de 5% para início do download do arquivo principal
    args.sendPort.send(0.05);

    final mainFileSuccess = await downloadAtomic(
      url,
      tmpPicoFilePath,
      newResumo.checksumSha256Croqui,
    );
    if (!mainFileSuccess) {
      final detalhe =
          errosDownloads.isNotEmpty ? ': ${errosDownloads.join("; ")}' : '';
      args.sendPort.send(
        DownloadIsolateResult(
          filesToDelete: [],
          filesToRename: {},
          error: 'Falha ao baixar binarypb de $url$detalhe',
          rastreamentoPilha: ultimoRastreamentoPilha,
          teveDivergenciaIntegridade: teveDivergenciaIntegridade,
          teveFalhaConectividade: teveFalhaConectividade,
        ),
      );
      return;
    }

    final Croqui newPicoData;
    try {
      final bytes = await File(tmpPicoFilePath).readAsBytes();
      newPicoData = NormalizadorCroqui.deBuffer(bytes);
    } catch (e, stack) {
      args.sendPort.send(
        DownloadIsolateResult(
          filesToDelete: [],
          filesToRename: {},
          error:
              'Falha ao ler dados do croqui baixado em $tmpPicoFilePath: $e',
          rastreamentoPilha: stack.toString(),
          teveDivergenciaIntegridade: true,
        ),
      );
      return;
    }

    final oldPicoData = await storage.readLocalCroqui(picoFilePath) ??
        await storage.readLocalCroqui(legacyPicoFilePath);

    final newContent = {
      for (var ext in newPicoData.arquivosExternos)
        ext.caminho: ext.checksumSha256,
    };
    final oldContent = oldPicoData != null
        ? {
            for (var ext in oldPicoData.arquivosExternos)
              ext.caminho: ext.checksumSha256,
          }
        : <String, String>{};

    final List<String> filesToDelete = [];
    if (await File(legacyPicoFilePath).exists()) {
      filesToDelete.add(legacyPicoFilePath);
    }
    if (oldPicoData != null) {
      for (var oldExt in oldPicoData.arquivosExternos) {
        if (!newContent.containsKey(oldExt.caminho)) {
          filesToDelete.add(
            ValidadorCaminhoConfinado.resolverCaminhoConfinado(
              picoDirPath,
              oldExt.caminho,
            ),
          );
        }
      }
    } else {
      final dir = Directory(picoDirPath);
      if (await dir.exists()) {
        final picoFilePathNorm = picoFilePath.replaceAll('\\', '/');
        final tmpPicoFilePathNorm = tmpPicoFilePath.replaceAll('\\', '/');
        await for (var entity in dir.list(recursive: true)) {
          if (entity is File) {
            final filePath = entity.path;
            final filePathNorm = filePath.replaceAll('\\', '/');
            if (filePathNorm == picoFilePathNorm ||
                filePathNorm == tmpPicoFilePathNorm) {
              continue;
            }
            bool isNeeded = false;
            for (var key in newContent.keys) {
              if (filePathNorm.endsWith(key.replaceAll('\\', '/'))) {
                isNeeded = true;
                break;
              }
            }
            if (!isNeeded) filesToDelete.add(filePath);
          }
        }
      }
    }

    final baseDir = newResumo.caminhoRelativo.lastIndexOf('/') != -1
        ? newResumo.caminhoRelativo.substring(
            0,
            newResumo.caminhoRelativo.lastIndexOf('/'),
          )
        : '';

    final Map<String, String> filesToRename = {};
    filesToRename[tmpPicoFilePath] = picoFilePath;

    final int totalFiles = newPicoData.arquivosExternos.length;
    int processedFiles = 0;

    if (totalFiles == 0) {
      args.sendPort.send(1.0);
    }

    final List<({String remotePath, String localPath, String checksum})>
        midiasPendentes = [];
    for (var newExt in newPicoData.arquivosExternos) {
      final String localPath =
          ValidadorCaminhoConfinado.normalizarCaminhoMidiaRelativo(
            newExt.caminho,
          );
      final caminhoArquivoLocal =
          ValidadorCaminhoConfinado.resolverCaminhoConfinado(
            picoDirPath,
            localPath,
          );

      bool needsDownload = false;
      if (oldContent.containsKey(newExt.caminho)) {
        needsDownload = oldContent[newExt.caminho] != newExt.checksumSha256;
      } else {
        final existingFileValid = await storage
            .verificarIntegridadeArquivoExistente(
              caminhoArquivoLocal,
              newExt.checksumSha256,
            );
        needsDownload = !existingFileValid;
      }

      if (needsDownload) {
        String remotePath =
            (baseDir.isNotEmpty && !localPath.startsWith(baseDir))
            ? '$baseDir/$localPath'
            : localPath;
        midiasPendentes.add((
          remotePath: remotePath,
          localPath: localPath,
          checksum: newExt.checksumSha256,
        ));
      } else {
        processedFiles++;
        args.sendPort.send(0.05 + (0.95 * (processedFiles / totalFiles)));
      }
    }

    if (midiasPendentes.isNotEmpty) {
      final results = await executarLoteComConcorrenciaLimitada(
        itens: midiasPendentes,
        limiteConcorrencia: kLimiteConcorrenciaDownloads,
        deveAbortarFila: () => teveFalhaConectividade,
        executarItem: (midia) async {
          final success = await downloadAtomic(
            '${args.baseUrl}/${midia.remotePath}',
            '$picoDirPath/${midia.localPath}.tmp',
            midia.checksum,
            caminhoRelativo: midia.localPath,
          );
          if (success) {
            filesToRename['$picoDirPath/${midia.localPath}.tmp'] =
                '$picoDirPath/${midia.localPath}';
          }
          processedFiles++;
          args.sendPort.send(0.05 + (0.95 * (processedFiles / totalFiles)));
          return success;
        },
      );

      if (results.length < midiasPendentes.length ||
          results.any((success) => !success)) {
        final detalhe = errosDownloads.isNotEmpty
            ? ': ${errosDownloads.join("; ")}'
            : '';
        AppLogger.instance.logAviso(
          '🛑 [SyncIsolate] Falha em downloads de imagens$detalhe',
          origem: 'sync_isolate',
          acao: 'falha_lote_downloads_imagens',
        );
        args.sendPort.send(
          DownloadIsolateResult(
            filesToDelete: [],
            filesToRename: {},
            error: 'Falha em downloads de imagens$detalhe',
            rastreamentoPilha: ultimoRastreamentoPilha,
            teveDivergenciaIntegridade: teveDivergenciaIntegridade,
            teveFalhaConectividade: teveFalhaConectividade,
          ),
        );
        return;
      }
    }

    args.sendPort.send(
      DownloadIsolateResult(
        filesToDelete: filesToDelete,
        filesToRename: filesToRename,
        newPicoDataBytes: newPicoData.writeToBuffer(),
      ),
    );
  } catch (e, stack) {
    args.sendPort.send(
      DownloadIsolateResult(
        filesToDelete: [],
        filesToRename: {},
        error: e.toString(),
        rastreamentoPilha: stack.toString(),
      ),
    );
  }
}
