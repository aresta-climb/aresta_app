// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import '../../aresta_api/proto/generated/croqui.pb.dart';
import '../../aresta_api/proto/generated/indice.pb.dart';
import '../../utils/validador_caminho_confinado.dart';
import '../avaliacao_loja/orquestrador_avaliacao_loja.dart';
import '../dataset/normalizador_croqui.dart';
import '../firebase/app_logger.dart';
import '../firebase/telemetria.dart';
import '../repositorio_dataset.dart';
import 'sync_armazenamento.dart';
import 'sync_dinamico_service.dart';
import 'sync_isolate.dart';

/// Agregador transacional de operações de disco (`.tmp` -> renomeio, deleções) e metadados em memória.
class AgregadorAtualizacoesSync {
  final List<String> filesToDelete = [];
  final Map<String, String> filesToRename = {};
  final Map<String, Croqui> metadataToUpdate = {};
  final List<String> failedPicos = [];
  final List<String> picosAtualizadosComSucesso = [];
  bool hasErrors = false;
  bool teveDivergenciaIntegridade = false;
  bool teveFalhaConectividade = false;

  void merge(AgregadorAtualizacoesSync other) {
    filesToDelete.addAll(other.filesToDelete);
    filesToRename.addAll(other.filesToRename);
    metadataToUpdate.addAll(other.metadataToUpdate);
    failedPicos.addAll(other.failedPicos);
    picosAtualizadosComSucesso.addAll(other.picosAtualizadosComSucesso);
    if (other.hasErrors) hasErrors = true;
    if (other.teveDivergenciaIntegridade) teveDivergenciaIntegridade = true;
    if (other.teveFalhaConectividade) teveFalhaConectividade = true;
  }
}

/// Executor supervisionado que dispara o Isolate de download e validação SHA-256 de um croqui.
abstract final class ExecutorIsolateDownloadCroqui {
  /// Reconstitui a trilha de pilha original do Isolate e registra a falha no [AppLogger].
  static void tratarErroDownloadIsolate(
    String id,
    DownloadIsolateResult message,
  ) {
    final stackTrace = message.rastreamentoPilha != null
        ? StackTrace.fromString(message.rastreamentoPilha!)
        : StackTrace.current;
    AppLogger.instance.logFalhaSyncOuDownload(
      'Erro no isolate de download do pico $id: ${message.error}',
      error: message.error,
      stackTrace: stackTrace,
    );
  }

  /// Dispara o download atômico de [newResumo] em um Isolate isolado com supervisão de `errorPort`/`exitPort`.
  static Future<AgregadorAtualizacoesSync> baixarOuAtualizarPico({
    required ResumoCroqui newResumo,
    required Directory downloadsDir,
    required DatasetRepository datasetRepository,
    required String? baseUrlOverride,
    required ValueNotifier<Map<String, double>> downloadingCrags,
    required Future<void> Function(
      void Function(DownloadIsolateArgs),
      DownloadIsolateArgs,
    )?
    executorIsolateDownload,
    required void Function(DownloadIsolateArgs)? pontoEntradaDownloadIsolate,
    bool limparProgressoAoConcluir = true,
  }) async {
    final updates = AgregadorAtualizacoesSync();
    final currentIndice = datasetRepository.indiceData.value;
    if (currentIndice == null) {
      updates.hasErrors = true;
      return updates;
    }

    final latestResumoList = currentIndice.croquis
        .where((c) => c.id == newResumo.id)
        .toList();
    if (latestResumoList.isEmpty) {
      AppLogger.instance.logError(
        'Croqui ${newResumo.id} não foi encontrado no índice atualizado.',
        stackTrace: StackTrace.current,
      );
      updates.hasErrors = true;
      return updates;
    }

    final latestResumo = latestResumoList.first;
    final baseUrl =
        baseUrlOverride ?? datasetRepository.editorDeCroqui.activeBaseUrl;
    final id = ValidadorCaminhoConfinado.validarSlugPico(latestResumo.id);

    if (baseUrl.isEmpty) {
      AppLogger.instance.logError(
        'Base URL vazia ao tentar baixar croqui $id.',
        stackTrace: StackTrace.current,
      );
      updates.hasErrors = true;
      return updates;
    }

    final receivePort = ReceivePort();
    final errorPort = ReceivePort();
    final exitPort = ReceivePort();
    var concluiuFluxoIsolate = false;
    try {
      String? tempCacheDirPath;
      try {
        final tempDir = await getTemporaryDirectory();
        tempCacheDirPath = '${tempDir.path}/temp_cache';
      } catch (e) {
        AppLogger.instance.logAviso(
          '[SyncService] Diretório temporário indisponível para pré-aquecimento do Isolate: $e',
          origem: 'sync_croqui',
          acao: 'diretorio_temporario_indisponivel',
        );
      }

      final args = DownloadIsolateArgs(
        newResumoBytes: latestResumo.writeToBuffer(),
        downloadsDirPath: downloadsDir.path,
        baseUrl: baseUrl,
        sendPort: receivePort.sendPort,
        tempCacheDirPath: tempCacheDirPath,
      );

      errorPort.listen((dynamic erroBruto) {
        if (concluiuFluxoIsolate) return;
        concluiuFluxoIsolate = true;
        updates.hasErrors = true;
        final parErro = erroBruto as List<dynamic>;
        final erroIsolate = parErro[0] as Object;
        final trilhaIsolate = StackTrace.fromString(parErro[1].toString());
        AppLogger.instance.logError(
          'Erro fatal não tratado no Isolate de download do croqui $id',
          error: erroIsolate,
          stackTrace: trilhaIsolate,
        );
        receivePort.close();
      });

      exitPort.listen((_) async {
        await Future<void>.delayed(Duration.zero);
        if (concluiuFluxoIsolate) return;
        concluiuFluxoIsolate = true;
        updates.hasErrors = true;
        AppLogger.instance.logError(
          'Isolate de download do croqui $id encerrou abruptamente sem enviar resultado.',
          stackTrace: StackTrace.current,
        );
        receivePort.close();
      });

      AppLogger.instance.logInfo(
        '[SyncService] Iniciando download do croqui $id a partir de: $baseUrl',
      );
      if (executorIsolateDownload != null) {
        await executorIsolateDownload(downloadIsolateMain, args);
      } else {
        await Isolate.spawn(
          pontoEntradaDownloadIsolate ?? downloadIsolateMain,
          args,
          errorsAreFatal: true,
          onError: errorPort.sendPort,
          onExit: exitPort.sendPort,
        );
      }

      await for (final message in receivePort) {
        if (message is double) {
          downloadingCrags.value = {...downloadingCrags.value, id: message};
        } else if (message is DownloadIsolateResult) {
          concluiuFluxoIsolate = true;
          receivePort.close();

          if (message.error != null) {
            tratarErroDownloadIsolate(id, message);
            updates.hasErrors = true;
            if (message.teveDivergenciaIntegridade) {
              updates.teveDivergenciaIntegridade = true;
            }
            if (message.teveFalhaConectividade) {
              updates.teveFalhaConectividade = true;
            }
            return updates;
          }

          updates.filesToDelete.addAll(message.filesToDelete);
          updates.filesToRename.addAll(message.filesToRename);

          if (message.newPicoDataBytes != null) {
            final newPicoData = NormalizadorCroqui.deBuffer(
              message.newPicoDataBytes!,
            );
            updates.metadataToUpdate[id] = newPicoData;
          }

          TelemetryService.instance.logAtualizarCroqui(
            id,
            latestResumo.checksumSha256Croqui,
            latestResumo.timestampUpdate.toDateTime().toIso8601String(),
          );
          AppLogger.instance.logInfo(
            'Updated pico $id successfully (pending atomic apply).',
          );
          return updates;
        }
      }
      return updates;
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        'Erro crítico durante o download do pico $id',
        error: e,
        stackTrace: stackTrace,
      );
      updates.hasErrors = true;
      return updates;
    } finally {
      concluiuFluxoIsolate = true;
      receivePort.close();
      errorPort.close();
      exitPort.close();
      if (limparProgressoAoConcluir) {
        downloadingCrags.value = {...downloadingCrags.value}..remove(id);
      }
    }
  }

  /// Orquestra o download manual completo de [resumo] com coalescência com a Fase 2,
  /// retentativa de índice ignorando cache em caso de divergência SHA-256 e persistência atômica.
  static Future<bool> executarDownloadManualCrag({
    required ResumoCroqui resumo,
    required Future<void> Function()? antesDeIniciar,
    required DatasetRepository datasetRepository,
    required SyncStorage storage,
    required SyncDinamicoService? syncDinamicoService,
    required ValueNotifier<Map<String, double>> downloadingCrags,
    required Map<String, Future<bool>> atualizacoesFase2PorPico,
    required Set<String> picosAguardandoFase2,
    required Map<
      String,
      ({bool divergenciaIntegridade, bool falhaConectividade})
    >
    diagnosticoDownloadManualPorPico,
    required Future<bool> Function() isNetworkDisabled,
    required Future<List<String>> Function({required bool forceBypassCache})
    sincronizarIndiceManual,
    required bool Function() estaFase2EmAndamento,
    required Future<void> Function() atualizarIndiceBypassEmMemoria,
    required Future<AgregadorAtualizacoesSync> Function(
      ResumoCroqui resumo,
      Directory downloadsDir,
    )
    baixarOuAtualizarSemLimparProgresso,
    required Future<void> Function(String id, Croqui croqui)
    atualizarMetadadosPico,
    bool Function()? estaOffline,
    OrquestradorAvaliacaoLoja? orquestradorAvaliacao,
  }) async {
    final id = resumo.id;
    final url = resumo.caminhoRelativo;

    if (url.isEmpty || id.isEmpty) {
      AppLogger.instance.logError(
        'Tentativa de download do pico falhou: ID ou URL vazios. id=$id',
        stackTrace: StackTrace.current,
      );
      return false;
    }

    Future<void> garantirArtefatosDinamicosBestEffort() async {
      final dinamico = syncDinamicoService;
      if (dinamico == null ||
          datasetRepository.editorDeCroqui.isExperimentalMode.value) {
        return;
      }
      try {
        await dinamico.garantirArtefatosOfflinePico(id);
      } catch (e, stackTrace) {
        AppLogger.instance.logFalhaSyncOuDownload(
          '[SyncService] Falha best-effort ao garantir artefatos dinâmicos do pico $id',
          error: e,
          stackTrace: stackTrace,
        );
      }
    }

    downloadingCrags.value = {...downloadingCrags.value, id: 0.0};
    try {
      if (await isNetworkDisabled()) {
        AppLogger.instance.logAviso(
          'Download abortado: O aplicativo está em uma versão descontinuada.',
          origem: 'sync_croqui',
          acao: 'download_abortado_versao_descontinuada',
        );
        return false;
      }

      if (antesDeIniciar != null) {
        await antesDeIniciar();
      }

      AppLogger.instance.logInfo('Baixando pico $id de $url...');
      await sincronizarIndiceManual(forceBypassCache: false);

      final atualizacaoFase2EmVoo = atualizacoesFase2PorPico[id];
      if (atualizacaoFase2EmVoo != null) {
        picosAguardandoFase2.add(id);
        final bool concluiuNaFase2;
        try {
          concluiuNaFase2 = await atualizacaoFase2EmVoo;
        } finally {
          picosAguardandoFase2.remove(id);
        }
        if (concluiuNaFase2) {
          await datasetRepository.updateDatasetAfterDownload(id);
          await garantirArtefatosDinamicosBestEffort();
          TelemetryService.instance.logAcaoExplorar(id, 'baixar');
          diagnosticoDownloadManualPorPico[id] = (
            divergenciaIntegridade: false,
            falhaConectividade: false,
          );
          return true;
        }
      }

      final directory = await getApplicationDocumentsDirectory();
      final downloadsDir = Directory(
        datasetRepository.editorDeCroqui.downloadsPath(directory.path),
      );

      var updates = await baixarOuAtualizarSemLimparProgresso(
        resumo,
        downloadsDir,
      );
      var success = !updates.hasErrors;

      if (!success && updates.teveDivergenciaIntegridade) {
        AppLogger.instance.logAviso(
          '🛑 [SyncService] Tentativa 1 de download de $id falhou. Forçando atualização do índice ignorando o cache...',
          origem: 'sync_croqui',
          acao: 'retentativa_download_bypass_cache',
        );
        if (estaFase2EmAndamento()) {
          await atualizarIndiceBypassEmMemoria();
        } else {
          await sincronizarIndiceManual(forceBypassCache: true);
        }

        final currentIndice = datasetRepository.indiceData.value;
        if (currentIndice != null) {
          final updatedResumoList = currentIndice.croquis
              .where((c) => c.id == id)
              .toList();
          if (updatedResumoList.isNotEmpty) {
            AppLogger.instance.logInfo(
              '[SyncService] Tentando download novamente com o índice atualizado para $id...',
            );
            updates = await baixarOuAtualizarSemLimparProgresso(
              updatedResumoList.first,
              downloadsDir,
            );
            success = !updates.hasErrors;
          }
        }
        if (!success) {
          AppLogger.instance.logAviso(
            '[SyncService] Falha definitiva no download do croqui $id após retentativa.',
            origem: 'sync_croqui',
            acao: 'falha_definitiva_download_croqui',
          );
        }
      } else if (!success) {
        AppLogger.instance.logAviso(
          '[SyncService] Falha no download do croqui $id por indisponibilidade de rede.',
          origem: 'sync_croqui',
          acao: 'download_croqui_sem_conexao',
        );
      }

      if (!success) {
        final falhaDefinitivaNaoOffline =
            updates.teveDivergenciaIntegridade ||
            (!updates.teveFalhaConectividade &&
                datasetRepository.indiceData.value != null &&
                !(estaOffline?.call() ?? false));
        if (falhaDefinitivaNaoOffline) {
          await (orquestradorAvaliacao ?? OrquestradorAvaliacaoLoja.instancia)
              .registrarAtrito();
        }
      }

      if (success) {
        if (updates.filesToDelete.isNotEmpty ||
            updates.filesToRename.isNotEmpty) {
          await storage.applyAtomicFileUpdates(
            filesToDelete: updates.filesToDelete,
            filesToRename: updates.filesToRename,
            diretorioRaizConfinado: downloadsDir.path,
          );
        }
        for (final entry in updates.metadataToUpdate.entries) {
          await atualizarMetadadosPico(entry.key, entry.value);
        }
        await datasetRepository.updateDatasetAfterDownload(id);
        await garantirArtefatosDinamicosBestEffort();
        TelemetryService.instance.logAcaoExplorar(id, 'baixar');
      }

      diagnosticoDownloadManualPorPico[id] = (
        divergenciaIntegridade: updates.teveDivergenciaIntegridade,
        falhaConectividade: updates.teveFalhaConectividade,
      );
      return success;
    } catch (e, stack) {
      diagnosticoDownloadManualPorPico[id] = (
        divergenciaIntegridade: false,
        falhaConectividade: AppLogger.isFalhaConexaoOuTimeout(e),
      );
      AppLogger.instance.logFalhaSyncOuDownload(
        'Erro ao baixar croqui $id',
        error: e,
        stackTrace: stack,
      );
      if (!AppLogger.isFalhaConexaoOuTimeout(e)) {
        await (orquestradorAvaliacao ?? OrquestradorAvaliacaoLoja.instancia)
            .registrarAtrito();
      }
    } finally {
      downloadingCrags.value = {...downloadingCrags.value}..remove(id);
    }
    return false;
  }
}
