// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../aresta_api/openapi/generated/dart/catalogo.dart';
import '../../aresta_api/proto/generated/indice.pb.dart';
import '../../constants/constantes_rede.dart';
import '../firebase/app_logger.dart';
import '../repositorio_dataset.dart';
import 'sync_rede.dart';
import 'sync_service.dart';

/// Coordenador da migração de `kDataVersion` e da sincronização incremental (`apply_delta`)
/// ou integral (`full_download`) do banco SQLite local `catalogo.db`.
abstract final class SincronizadorCatalogoSqlite {
  /// Verifica se `kDataVersion` excede a versão gravada em `SharedPreferences`.
  static Future<bool> verificarNecessidadeMigracao() async {
    final prefs = await SharedPreferences.getInstance();
    final cachedVersion = prefs.getInt('cached_data_version') ?? 0;
    return NetworkConstants.kDataVersion > cachedVersion;
  }

  /// Registra a conclusão da migração para `NetworkConstants.kDataVersion`.
  static Future<void> confirmarMigracaoConcluida() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('cached_data_version', NetworkConstants.kDataVersion);
    AppLogger.instance.logInfo(
      '[SyncService] Nova versão de dados registrada com sucesso: ${NetworkConstants.kDataVersion}',
    );
  }

  /// Executa a migração completa de versão de dados (`syncIndex` + rebaixamento opcional dos croquis salvos).
  static Future<bool> executarMigracao({
    required DatasetRepository datasetRepository,
    required SyncStatus Function() obterSyncStatus,
    required Future<List<String>> Function() executarSyncIndexManual,
    required Future<List<String>>? Function() obterTarefaMidiasEmSegundoPlano,
    required Future<bool> Function(ResumoCroqui resumo) baixarCroqui,
    bool rebaixarCroquisSalvos = true,
  }) async {
    try {
      await executarSyncIndexManual();
      final falhas = await (obterTarefaMidiasEmSegundoPlano() ??
          Future.value(<String>[]));
      final status = obterSyncStatus();
      if (falhas.isNotEmpty ||
          status == SyncStatus.error ||
          status == SyncStatus.offline) {
        AppLogger.instance.logError(
          '[SyncService] Falha ao sincronizar índice durante a migração',
          stackTrace: StackTrace.current,
        );
        return false;
      }

      if (rebaixarCroquisSalvos) {
        final picosSalvos =
            datasetRepository.activeDataset.value?.downloadedPicos ?? [];
        final indice = datasetRepository.indiceData.value;
        if (indice != null && picosSalvos.isNotEmpty) {
          AppLogger.instance.logInfo(
            '[SyncService] Rebaixando ${picosSalvos.length} croquis salvos...',
          );
          for (final pico in picosSalvos) {
            final resumos = indice.croquis
                .where((r) => r.id == pico.id)
                .toList();
            if (resumos.isNotEmpty) {
              await baixarCroqui(resumos.first);
            }
          }
        }
      }

      await confirmarMigracaoConcluida();
      AppLogger.instance.logInfo(
        '[SyncService] Migração executada com sucesso.',
      );
      return true;
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        '[SyncService] Erro inesperado ao executar migração',
        error: e,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  /// Sincroniza `catalogo.db` com `catalogo.arestaclimb.com/sync` ou baixa o snapshot completo no modo experimental.
  static Future<void> sincronizarCatalogoSeNecessario({
    required DatasetRepository datasetRepository,
    required SyncNetwork network,
    required Indice indiceAlvo,
    required String baseUrl,
    required String? catalogoUrlOverride,
    bool forcarDownloadExperimental = false,
  }) async {
    final isExperimental =
        datasetRepository.editorDeCroqui.isExperimentalMode.value;
    final versaoDestino = indiceAlvo.versaoCatalogo;
    if (versaoDestino.isEmpty && !isExperimental) return;

    final repoCatalogo = datasetRepository.repositorioCatalogo;
    var versaoLocal = await repoCatalogo.obterVersaoCatalogo();

    if (!isExperimental && versaoLocal.isEmpty) {
      final directory = await getApplicationDocumentsDirectory();
      final localCatalogoPath = datasetRepository.editorDeCroqui.catalogoPath(
        directory.path,
      );
      await datasetRepository.extratorAssets.extrairCatalogoPreload(
        docsPath: directory.path,
        catalogoPath: localCatalogoPath,
        bundle: datasetRepository.assetBundle,
      );
      versaoLocal = await repoCatalogo.obterVersaoCatalogo();
    }

    if (versaoLocal.isNotEmpty &&
        versaoLocal == versaoDestino &&
        !(isExperimental && forcarDownloadExperimental)) {
      return;
    }

    if (isExperimental || versaoLocal.isEmpty) {
      final versaoCacheBusting = (isExperimental && forcarDownloadExperimental)
          ? '${versaoDestino}_${DateTime.now().millisecondsSinceEpoch}'
          : versaoDestino;
      final bytes = await network.baixarCatalogoCompleto(
        baseUrl,
        versaoCatalogo: versaoCacheBusting,
      );
      if (bytes != null) {
        await repoCatalogo.substituirBancoCompleto(bytes);
      }
      return;
    }

    final urlCatalogo = catalogoUrlOverride ?? urlServidorPadraoCatalogo;
    final resposta = await network.consultarSyncCatalogo(
      versaoLocal: versaoLocal,
      versaoDestino: versaoDestino,
      urlBaseCatalogo: urlCatalogo,
    );

    if (resposta == null) {
      AppLogger.instance.logAviso(
        '[SyncService] Não foi possível sincronizar catalogo.db (de "$versaoLocal" para "$versaoDestino"). Mantendo versão local.',
        origem: 'sync_catalogo',
        acao: 'sincronizacao_catalogo_adiada',
      );
      return;
    }

    if (resposta.acao == 'apply_delta') {
      await repoCatalogo.aplicarDelta(resposta);
      AppLogger.instance.logInfo(
        '[SyncService] Catálogo SQLite atualizado via delta para a versão $versaoDestino.',
      );
    } else if (resposta.acao == 'full_download') {
      final bytes = await network.baixarCatalogoCompleto(
        baseUrl,
        versaoCatalogo: versaoDestino,
      );
      if (bytes != null) {
        await repoCatalogo.substituirBancoCompleto(bytes);
        AppLogger.instance.logInfo(
          '[SyncService] Catálogo SQLite atualizado via full_download para a versão $versaoDestino.',
        );
      }
    }
  }
}
