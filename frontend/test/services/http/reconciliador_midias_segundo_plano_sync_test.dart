// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/indice.pb.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/http/armazem_artefato_sha256.dart';
import 'package:frontend/services/http/reconciliador_midias_segundo_plano_sync.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import '../../fakes/app_logger_fake.dart';

class _PathTemp extends PathProviderPlatform with MockPlatformInterfaceMixin {
  final String path;
  _PathTemp(this.path);
  @override
  Future<String?> getApplicationDocumentsPath() async => path;
  @override
  Future<String?> getTemporaryPath() async => path;
}

void main() {
  test(
    'ReconciliadorMidiasSegundoPlanoSync reconcilia thumbnails, pasta downloads ausente, slugs inválidos e sessão online inativa',
    () async {
      final logger = AppLoggerFake();
      AppLogger.instance = logger;
      addTearDown(AppLogger.resetForTesting);

      final dir = await Directory.systemTemp.createTemp('reconciliador_sync_');
      PathProviderPlatform.instance = _PathTemp(dir.path);
      final repo = DatasetRepository(editorDeCroqui: EditorDeCroqui());
      addTearDown(() async {
        await repo.repositorioCatalogo.fechar();
        if (await dir.exists()) await dir.delete(recursive: true);
      });

      var avisouAusenciaDownloads = false;
      final resCroquis =
          await ReconciliadorMidiasSegundoPlanoSync.verificarCroquisOfflineDesatualizados(
            oldIndice: null,
            newIndice: Indice(),
            datasetRepository: repo,
            picosAguardandoFase2: <String>{},
            downloadsPorPicoAtivos: <String, Future<bool>>{},
            diagnosticoDownloadManualPorPico: const {},
            atualizacoesFase2PorPico: <String, Future<bool>>{},
            picosReservadosNaFase2: null,
            aoAusenciaDiretorioDownloads: () => avisouAusenciaDownloads = true,
            baixarOuAtualizarPico: (_, _) => throw UnimplementedError(),
          );
      expect(avisouAusenciaDownloads, isTrue);
      expect(resCroquis.hasErrors, isFalse);

      final resThumbs =
          await ReconciliadorMidiasSegundoPlanoSync.sincronizarThumbnailsGlobais(
            oldIndice: null,
            newIndice: Indice(),
            baseUrl: 'http://127.0.0.1:8080',
            datasetRepository: repo,
            armazemArtefato: ArmazemArtefatoSha256(),
          );
      expect(resThumbs.hasErrors, isFalse);

      // Slugs maliciosos (path traversal) são rejeitados com segurança por ValidadorCaminhoConfinado
      await Directory('${dir.path}/downloads').create(recursive: true);
      final indiceMalicioso = Indice(
        croquis: [
          ResumoCroqui(
            id: '../escape',
            checksumSha256Thumbnail: 'a' * 64,
          ),
        ],
      );
      final resThumbsMalicioso =
          await ReconciliadorMidiasSegundoPlanoSync.sincronizarThumbnailsGlobais(
            oldIndice: null,
            newIndice: indiceMalicioso,
            baseUrl: 'http://127.0.0.1:8080',
            datasetRepository: repo,
            armazemArtefato: ArmazemArtefatoSha256(),
          );
      expect(resThumbsMalicioso.hasErrors, isTrue);

      final resCroquisMalicioso =
          await ReconciliadorMidiasSegundoPlanoSync.verificarCroquisOfflineDesatualizados(
            oldIndice: null,
            newIndice: indiceMalicioso,
            datasetRepository: repo,
            picosAguardandoFase2: <String>{},
            downloadsPorPicoAtivos: <String, Future<bool>>{},
            diagnosticoDownloadManualPorPico: const {},
            atualizacoesFase2PorPico: <String, Future<bool>>{},
            picosReservadosNaFase2: null,
            aoAusenciaDiretorioDownloads: () {},
            baixarOuAtualizarPico: (_, _) => throw UnimplementedError(),
          );
      expect(resCroquisMalicioso.hasErrors, isTrue);

      await ReconciliadorMidiasSegundoPlanoSync.atualizarCroquiSessaoOnlineAtivaSeNecessario(
        abertoId: null,
        newIndice: Indice(),
        baseUrl: 'http://127.0.0.1:8080',
        picosOfflineAtualizados: const [],
        datasetRepository: repo,
      );
    },
  );
}
