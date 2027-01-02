// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import '../../aresta_api/proto/generated/croqui.pb.dart';
import '../../aresta_api/proto/generated/indice.pb.dart';
import '../../utils/validador_caminho_confinado.dart';
import '../firebase/app_logger.dart';
import '../firebase/performance_telemetria.dart';
import '../firebase/telemetria.dart';
import '../repositorio_dataset.dart';
import 'armazem_artefato_sha256.dart';
import 'executor_isolate_download_croqui.dart';
import 'sync_armazenamento.dart';
import 'sync_rede.dart';
import 'sync_service.dart';

/// Reconciliador da Fase 2 em segundo plano do `SyncService`: sincronização de thumbnails globais,
/// detecção/atualização de croquis offline desatualizados e recarga reativa da sessão online ativa.
abstract final class ReconciliadorMidiasSegundoPlanoSync {
  /// Sincroniza as thumbnails globais de todos os croquis do índice em `$downloadsRoot/thumbnails/`.
  static Future<AgregadorAtualizacoesSync> sincronizarThumbnailsGlobais({
    required Indice? oldIndice,
    required Indice newIndice,
    required String baseUrl,
    required DatasetRepository datasetRepository,
    required ArmazemArtefatoSha256 armazemArtefato,
  }) async {
    final updates = AgregadorAtualizacoesSync();
    try {
      final directory = await getApplicationDocumentsDirectory();
      final legacyThumbnailsDir = Directory('${directory.path}/thumbnails');
      if (await legacyThumbnailsDir.exists()) {
        await legacyThumbnailsDir.delete(recursive: true);
      }

      final downloadsPath = datasetRepository.editorDeCroqui.downloadsPath(
        directory.path,
      );
      final thumbnailsDir = Directory('$downloadsPath/thumbnails');
      if (!await thumbnailsDir.exists()) {
        await thumbnailsDir.create(recursive: true);
      }

      final oldHashes = <String, String>{};
      final oldIds = <String>{};
      if (oldIndice != null) {
        for (final c in oldIndice.croquis) {
          oldIds.add(c.id);
          if (c.checksumSha256Thumbnail.isNotEmpty) {
            oldHashes[c.id] = c.checksumSha256Thumbnail;
          }
        }
      }

      final newIdsWithThumbs = newIndice.croquis
          .where((c) => c.checksumSha256Thumbnail.isNotEmpty)
          .map((c) => c.id)
          .toSet();

      for (final oldId in oldIds) {
        if (!newIdsWithThumbs.contains(oldId) &&
            ValidadorCaminhoConfinado.ehSlugPicoValido(oldId)) {
          final thumbPath = ValidadorCaminhoConfinado.resolverCaminhoConfinado(
            thumbnailsDir.path,
            '$oldId.webp',
          );
          if (await File(thumbPath).exists()) {
            updates.filesToDelete.add(thumbPath);
          }
        }
      }

      final thumbnailsPendentes =
          <({String url, String thumbPath, String tmpPath, String newHash})>[];

      for (final newResumo in newIndice.croquis) {
        if (newResumo.checksumSha256Thumbnail.isEmpty) continue;

        final id = ValidadorCaminhoConfinado.validarSlugPico(newResumo.id);
        final newHash = newResumo.checksumSha256Thumbnail;
        final oldHash = oldHashes[id];
        final thumbPath = ValidadorCaminhoConfinado.resolverCaminhoConfinado(
          thumbnailsDir.path,
          '$id.webp',
        );

        var needsDownload = false;
        if (oldHash != newHash) {
          needsDownload = true;
        } else if (!await File(thumbPath).exists()) {
          needsDownload = true;
        }

        if (needsDownload) {
          thumbnailsPendentes.add((
            url: '$baseUrl/thumbnails/$id.webp',
            thumbPath: thumbPath,
            tmpPath: '$thumbPath.tmp',
            newHash: newHash,
          ));
        }
      }

      if (thumbnailsPendentes.isNotEmpty) {
        AppLogger.instance.logInfo(
          'Baixando ${thumbnailsPendentes.length} thumbnails...',
        );
        final results = await executarLoteComConcorrenciaLimitada(
          itens: thumbnailsPendentes,
          limiteConcorrencia: kLimiteConcorrenciaDownloads,
          deveAbortarFila: () => updates.teveFalhaConectividade,
          executarItem: (item) async {
            final res = await armazemArtefato.baixarParaTmpValidado(
              fileUrl: item.url,
              tmpFilePath: item.tmpPath,
              expectedHash: item.newHash,
            );
            if (res.sucesso) {
              updates.filesToRename[item.tmpPath] = item.thumbPath;
            }
            if (res.divergenciaIntegridade) {
              updates.teveDivergenciaIntegridade = true;
            }
            if (res.falhaConectividade) {
              updates.teveFalhaConectividade = true;
            }
            return res.sucesso;
          },
        );
        if (results.length < thumbnailsPendentes.length ||
            results.any((success) => !success)) {
          updates.hasErrors = true;
        }
      }
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        'Erro ao sincronizar thumbnails globais',
        error: e,
        stackTrace: stackTrace,
      );
      updates.hasErrors = true;
    }
    return updates;
  }

  /// Verifica quais croquis offline armazenados localmente estão com checksum defasado e os atualiza.
  static Future<AgregadorAtualizacoesSync>
  verificarCroquisOfflineDesatualizados({
    required Indice? oldIndice,
    required Indice newIndice,
    required DatasetRepository datasetRepository,
    required Set<String> picosAguardandoFase2,
    required Map<String, Future<bool>> downloadsPorPicoAtivos,
    required Map<
      String,
      ({bool divergenciaIntegridade, bool falhaConectividade})
    >
    diagnosticoDownloadManualPorPico,
    required Map<String, Future<bool>> atualizacoesFase2PorPico,
    required Map<String, Completer<bool>>? picosReservadosNaFase2,
    ValueNotifier<Map<String, double>>? downloadingCrags,
    required void Function() aoAusenciaDiretorioDownloads,
    required Future<AgregadorAtualizacoesSync> Function(
      ResumoCroqui resumo,
      Directory downloadsDir,
    )
    baixarOuAtualizarPico,
  }) async {
    final updates = AgregadorAtualizacoesSync();
    AppLogger.instance.logInfo('Checking for outdated picos...');
    final directory = await getApplicationDocumentsDirectory();
    final downloadsDir = Directory(
      datasetRepository.editorDeCroqui.downloadsPath(directory.path),
    );

    if (!await downloadsDir.exists()) {
      aoAusenciaDiretorioDownloads();
      return updates;
    }

    try {
      for (final newResumo in newIndice.croquis) {
        if (updates.teveFalhaConectividade) break;

        final slugId = ValidadorCaminhoConfinado.validarSlugPico(newResumo.id);
        final pastaPico = ValidadorCaminhoConfinado.resolverCaminhoConfinado(
          downloadsDir.path,
          slugId,
        );
        final picoFilePath = '$pastaPico/compilado.binarypb';
        final legacyPicoFilePath = '$pastaPico/$slugId.binarypb';
        if (await File(picoFilePath).exists() ||
            await File(legacyPicoFilePath).exists()) {
          var needsUpdate = false;
          if (oldIndice == null) {
            needsUpdate = true;
          } else {
            final oldResumoList = oldIndice.croquis
                .where((c) => c.id == newResumo.id)
                .toList();
            needsUpdate = oldResumoList.isEmpty
                ? true
                : oldResumoList.first.checksumSha256Croqui !=
                      newResumo.checksumSha256Croqui;
          }

          if (needsUpdate) {
            final downloadManualAtivo =
                picosAguardandoFase2.contains(newResumo.id)
                ? null
                : downloadsPorPicoAtivos[newResumo.id];
            if (downloadManualAtivo != null) {
              final concluiuManual = await downloadManualAtivo;
              if (concluiuManual) {
                updates.picosAtualizadosComSucesso.add(newResumo.id);
              } else {
                updates.failedPicos.add(newResumo.nome);
                updates.hasErrors = true;
                final diag = diagnosticoDownloadManualPorPico[newResumo.id];
                if (diag != null) {
                  updates.teveDivergenciaIntegridade =
                      updates.teveDivergenciaIntegridade ||
                      diag.divergenciaIntegridade;
                  updates.teveFalhaConectividade =
                      updates.teveFalhaConectividade || diag.falhaConectividade;
                }
              }
              continue;
            }

            if (picosReservadosNaFase2 != null) {
              final completerPico = Completer<bool>();
              picosReservadosNaFase2[newResumo.id] = completerPico;
              atualizacoesFase2PorPico[newResumo.id] = completerPico.future;
            }
            if (downloadingCrags != null &&
                !downloadingCrags.value.containsKey(newResumo.id)) {
              downloadingCrags.value = {
                ...downloadingCrags.value,
                newResumo.id: 0.0,
              };
            }
            AppLogger.instance.logInfo(
              'Pico ${newResumo.id} requires update (outdated or fallback). Updating...',
            );
            final picoUpdates = await baixarOuAtualizarPico(
              newResumo,
              downloadsDir,
            );
            if (picoUpdates.hasErrors) {
              updates.failedPicos.add(newResumo.nome);
              updates.hasErrors = true;
              if (picoUpdates.teveDivergenciaIntegridade) {
                updates.teveDivergenciaIntegridade = true;
              }
              if (picoUpdates.teveFalhaConectividade) {
                updates.teveFalhaConectividade = true;
              }
            } else {
              updates.picosAtualizadosComSucesso.add(newResumo.id);
              updates.merge(picoUpdates);
            }
          }
        }
      }
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        'Erro crítico durante atualização de picos',
        error: e,
        stackTrace: stackTrace,
      );
      updates.hasErrors = true;
    }

    AppLogger.instance.logInfo('Background update check complete.');
    return updates;
  }

  /// Atualiza em segundo plano o croqui aberto em sessão online caso seu checksum tenha mudado em [newIndice].
  static Future<void> atualizarCroquiSessaoOnlineAtivaSeNecessario({
    required String? abertoId,
    required Indice newIndice,
    required String baseUrl,
    required List<String> picosOfflineAtualizados,
    required DatasetRepository datasetRepository,
  }) async {
    if (abertoId == null || abertoId.isEmpty) return;
    if (picosOfflineAtualizados.contains(abertoId) ||
        datasetRepository.isPicoDownloaded(abertoId)) {
      return;
    }

    final croquiOnlineAtual = datasetRepository.gerenciadorSessaoOnline
        .obterCroquiOnline(abertoId);
    if (croquiOnlineAtual == null) return;

    final novoResumo = newIndice.croquis
        .where((r) => r.id == abertoId)
        .firstOrNull;
    if (novoResumo == null || novoResumo.caminhoRelativo.isEmpty) return;

    final novoChecksum = novoResumo.checksumSha256Croqui;
    final checksumMemoria = datasetRepository.gerenciadorSessaoOnline
        .obterChecksum(abertoId);
    if (checksumMemoria == null ||
        checksumMemoria.isEmpty ||
        checksumMemoria == novoChecksum) {
      return;
    }

    final queryParam = novoChecksum.isNotEmpty ? '?v=$novoChecksum' : '';
    final url = '$baseUrl/${novoResumo.caminhoRelativo}$queryParam';
    final croquiAtualizado = await datasetRepository.servicoCroquiOnline
        .carregarCroquiRemoto(
          url,
          picoId: abertoId,
          checksumSha256: novoChecksum,
        );
    if (croquiAtualizado != null) {
      datasetRepository.notificarAtualizacaoSessaoOnline(abertoId);
      datasetRepository.notificarCroquiOnlineAtualizadoNaUI(
        croquiAtualizado.nome.isNotEmpty ? croquiAtualizado.nome : abertoId,
      );
    }
  }

  /// Orquestra integralmente a Fase 2 da sincronização em segundo plano (thumbnails, croquis offline,
  /// commit atômico de arquivos, persistência do índice/ETag, retentativa com bypass de cache e telemetria).
  static Future<List<String>> executarFase2EmSegundoPlano({
    required Indice? oldIndice,
    required Indice newIndice,
    required String baseUrl,
    required String localIndicePath,
    required String localEtagPath,
    required Uint8List responseBytes,
    required String? newEtag,
    required bool forceBypassCache,
    required bool ehRetentativaInterna,
    required DatasetRepository datasetRepository,
    required ArmazemArtefatoSha256 armazemArtefato,
    required SyncStorage storage,
    required ValueNotifier<SyncStatus> syncStatus,
    required ValueNotifier<int>
    quantidadeCroquisBaixadosAtualizadosNoUltimoSync,
    required ValueNotifier<String?> picoAbertoId,
    required ValueNotifier<bool> lastSyncWasAuto,
    required Set<String> picosAguardandoFase2,
    required Map<String, Future<bool>> downloadsPorPicoAtivos,
    required Map<
      String,
      ({bool divergenciaIntegridade, bool falhaConectividade})
    >
    diagnosticoDownloadManualPorPico,
    required Map<String, Future<bool>> atualizacoesFase2PorPico,
    ValueNotifier<Map<String, double>>? downloadingCrags,
    required void Function({bool noNewUpdates}) setUpdatedStatus,
    required Future<AgregadorAtualizacoesSync> Function(
      ResumoCroqui resumo,
      Directory downloadsDir,
    )
    baixarOuAtualizarPico,
    required Future<void> Function(String id, Croqui croqui)
    atualizarMetadadosPico,
    required Future<void> Function(
      String localIndicePath,
      String localEtagPath,
      Uint8List responseBytes,
      String? newEtag,
    )
    persistirNovoIndice,
    required Future<List<String>> Function() executarRetentativaBypassInterna,
    required VoidCallback aoConcluirFase2Principal,
  }) async {
    final cronometroFase2 = Stopwatch()..start();
    final failedPicos = <String>[];
    final globalUpdates = AgregadorAtualizacoesSync();
    final picosReservadosNaFase2 = <String, Completer<bool>>{};
    var commitConcluidoComSucesso = false;

    try {
      final thumbUpdates = await sincronizarThumbnailsGlobais(
        oldIndice: oldIndice,
        newIndice: newIndice,
        baseUrl: baseUrl,
        datasetRepository: datasetRepository,
        armazemArtefato: armazemArtefato,
      );
      globalUpdates.merge(thumbUpdates);

      if (!thumbUpdates.teveFalhaConectividade) {
        syncStatus.value = SyncStatus.updating;
        final croquiUpdates = await verificarCroquisOfflineDesatualizados(
          oldIndice: oldIndice,
          newIndice: newIndice,
          datasetRepository: datasetRepository,
          picosAguardandoFase2: picosAguardandoFase2,
          downloadsPorPicoAtivos: downloadsPorPicoAtivos,
          diagnosticoDownloadManualPorPico: diagnosticoDownloadManualPorPico,
          atualizacoesFase2PorPico: atualizacoesFase2PorPico,
          picosReservadosNaFase2: picosReservadosNaFase2,
          downloadingCrags: downloadingCrags,
          aoAusenciaDiretorioDownloads: setUpdatedStatus,
          baixarOuAtualizarPico: baixarOuAtualizarPico,
        );
        globalUpdates.merge(croquiUpdates);
      }

      failedPicos.addAll(globalUpdates.failedPicos);

      if (failedPicos.isEmpty && !globalUpdates.hasErrors) {
        if (globalUpdates.filesToRename.isNotEmpty) {
          AppLogger.instance.logInfo(
            '🔄 [SyncService] Arquivos atualizados/renomeados no syncIndex (${globalUpdates.filesToRename.length}):',
          );
          for (final entrada in globalUpdates.filesToRename.entries) {
            AppLogger.instance.logInfo(
              '   • ${entrada.key} -> ${entrada.value}',
            );
          }
        }
        if (globalUpdates.filesToDelete.isNotEmpty) {
          AppLogger.instance.logInfo(
            '🗑️ [SyncService] Arquivos removidos no syncIndex (${globalUpdates.filesToDelete.length}):',
          );
          for (final arquivo in globalUpdates.filesToDelete) {
            AppLogger.instance.logInfo('   • $arquivo');
          }
        }

        if (globalUpdates.filesToDelete.isNotEmpty ||
            globalUpdates.filesToRename.isNotEmpty) {
          final docsDir = await getApplicationDocumentsDirectory();
          final raizDownloads = datasetRepository.editorDeCroqui.downloadsPath(
            docsDir.path,
          );
          await storage.applyAtomicFileUpdates(
            filesToDelete: globalUpdates.filesToDelete,
            filesToRename: globalUpdates.filesToRename,
            diretorioRaizConfinado: raizDownloads,
          );
        }
        for (final entry in globalUpdates.metadataToUpdate.entries) {
          await atualizarMetadadosPico(entry.key, entry.value);
        }
        await persistirNovoIndice(
          localIndicePath,
          localEtagPath,
          responseBytes,
          newEtag,
        );
        commitConcluidoComSucesso = true;

        datasetRepository.invalidarCroquisObsoletos(
          oldIndice: oldIndice,
          novoIndice: newIndice,
          picosAtualizados: globalUpdates.picosAtualizadosComSucesso,
          picoAbertoId: picoAbertoId.value,
        );

        await atualizarCroquiSessaoOnlineAtivaSeNecessario(
          abertoId: picoAbertoId.value,
          newIndice: newIndice,
          baseUrl: baseUrl,
          picosOfflineAtualizados: globalUpdates.picosAtualizadosComSucesso,
          datasetRepository: datasetRepository,
        );

        quantidadeCroquisBaixadosAtualizadosNoUltimoSync.value =
            globalUpdates.picosAtualizadosComSucesso.length;
        setUpdatedStatus();

        cronometroFase2.stop();
        final qtdThumbs = thumbUpdates.filesToRename.length;
        final qtdPicos = globalUpdates.picosAtualizadosComSucesso.length;
        await ServicoPerformance.instancia.registrarSyncIndexFase2(
          duracaoMs: cronometroFase2.elapsedMilliseconds,
          teveAtualizacao:
              qtdThumbs > 0 ||
              qtdPicos > 0 ||
              globalUpdates.filesToDelete.isNotEmpty,
          qtdPicosAtualizados: qtdPicos,
          qtdThumbs: qtdThumbs,
        );
      } else {
        AppLogger.instance.logAviso(
          '[SyncService] Falha na atualização de ${failedPicos.length} picos ou nas thumbnails. O índice não será sobrescrito.',
          origem: 'sync_midias',
          acao: 'falha_parcial_atualizacao_picos',
        );
        if (!forceBypassCache && globalUpdates.teveDivergenciaIntegridade) {
          AppLogger.instance.logAviso(
            '[SyncService] Falha na atualização de picos possivelmente devido a cache stale. Tentando novamente forçando bypass de cache...',
            origem: 'sync_midias',
            acao: 'retentativa_bypass_cache_stale',
          );
          final fallbackFailedPicos = await executarRetentativaBypassInterna();
          final retentativaOk =
              fallbackFailedPicos.isEmpty &&
              syncStatus.value != SyncStatus.offline &&
              syncStatus.value != SyncStatus.error;
          commitConcluidoComSucesso = retentativaOk;
          if (retentativaOk || fallbackFailedPicos.isNotEmpty) {
            failedPicos
              ..clear()
              ..addAll(fallbackFailedPicos);
          }
        } else {
          if (forceBypassCache) {
            AppLogger.instance.logAviso(
              '[SyncService] Falha definitiva na sincronização após tentativa de bypass de cache.',
              origem: 'sync_midias',
              acao: 'falha_apos_bypass_cache',
            );
          }
          final somenteFalhaConectividade =
              globalUpdates.teveFalhaConectividade &&
              !globalUpdates.teveDivergenciaIntegridade;
          syncStatus.value = somenteFalhaConectividade
              ? SyncStatus.offline
              : SyncStatus.error;
          TelemetryService.instance.logResultadoSincronizacao('erro');
          cronometroFase2.stop();
          await ServicoPerformance.instancia.registrarSyncIndexFase2(
            duracaoMs: cronometroFase2.elapsedMilliseconds,
            teveAtualizacao: false,
            qtdPicosAtualizados: 0,
            qtdThumbs: 0,
          );
        }
      }
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        '[SyncService] Erro inesperado durante a Fase 2 da sincronização',
        error: e,
        stackTrace: stackTrace,
      );
      syncStatus.value = SyncStatus.error;
      TelemetryService.instance.logResultadoSincronizacao('erro');
      cronometroFase2.stop();
      await ServicoPerformance.instancia.registrarSyncIndexFase2(
        duracaoMs: cronometroFase2.elapsedMilliseconds,
        teveAtualizacao: false,
        qtdPicosAtualizados: 0,
        qtdThumbs: 0,
      );
    } finally {
      if (downloadingCrags != null && picosReservadosNaFase2.isNotEmpty) {
        final mapaRestante = Map<String, double>.from(downloadingCrags.value);
        var removeuAlgum = false;
        for (final id in picosReservadosNaFase2.keys) {
          if (!downloadsPorPicoAtivos.containsKey(id) &&
              mapaRestante.remove(id) != null) {
            removeuAlgum = true;
          }
        }
        if (removeuAlgum) {
          downloadingCrags.value = mapaRestante;
        }
      }
      for (final entry in picosReservadosNaFase2.entries) {
        if (identical(atualizacoesFase2PorPico[entry.key], entry.value.future)) {
          atualizacoesFase2PorPico.remove(entry.key);
        }
        if (!entry.value.isCompleted) {
          entry.value.complete(commitConcluidoComSucesso);
        }
      }
      if (!ehRetentativaInterna) {
        aoConcluirFase2Principal();
      }
    }
    return failedPicos;
  }
}
