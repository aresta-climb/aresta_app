// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/indice.pb.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/http/armazem_artefato_sha256.dart';
import 'package:frontend/services/http/executor_isolate_download_croqui.dart';
import 'package:frontend/services/http/reconciliador_midias_segundo_plano_sync.dart';
import 'package:frontend/services/http/sync_armazenamento.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import '../../fakes/app_logger_fake.dart';
import '../../fakes/path_provider_platform_fake.dart';
void main() {
  test(
    'ReconciliadorMidiasSegundoPlanoSync reconcilia thumbnails, pasta downloads ausente, slugs inválidos e sessão online inativa',
    () async {
      final logger = AppLoggerFake();
      AppLogger.instance = logger;
      addTearDown(AppLogger.resetForTesting);

      final dir = await Directory.systemTemp.createTemp('reconciliador_sync_');
      PathProviderPlatform.instance = PathProviderPlatformFake(dir.path);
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

      // Reconciliação incremental de thumbnails: remove obsoleta em disco e preserva inalterada sem HTTP
      final dirThumbs = Directory('${dir.path}/downloads/thumbnails')
        ..createSync(recursive: true);
      final arqThumbMantida = File('${dirThumbs.path}/pico_mantido.webp')
        ..writeAsBytesSync(const [1, 2, 3]);
      final arqThumbObsoleta = File('${dirThumbs.path}/pico_obsoleto.webp')
        ..writeAsBytesSync(const [4, 5, 6]);
      final resThumbsIncremental =
          await ReconciliadorMidiasSegundoPlanoSync.sincronizarThumbnailsGlobais(
            oldIndice: Indice(
              croquis: [
                ResumoCroqui(
                  id: 'pico_mantido',
                  checksumSha256Thumbnail: 'hash_igual',
                ),
                ResumoCroqui(
                  id: 'pico_obsoleto',
                  checksumSha256Thumbnail: 'hash_antigo',
                ),
              ],
            ),
            newIndice: Indice(
              croquis: [
                ResumoCroqui(
                  id: 'pico_mantido',
                  checksumSha256Thumbnail: 'hash_igual',
                ),
              ],
            ),
            baseUrl: 'http://127.0.0.1:9',
            datasetRepository: repo,
            armazemArtefato: ArmazemArtefatoSha256(),
          );
      expect(resThumbsIncremental.hasErrors, isFalse);
      expect(
        resThumbsIncremental.filesToDelete,
        equals([arqThumbObsoleta.path]),
      );
      expect(
        resThumbsIncremental.filesToDelete,
        isNot(contains(arqThumbMantida.path)),
      );

      // Verificação incremental de múltiplos croquis offline: atualiza apenas o que mudou de hash
      for (final id in const ['pico_igual', 'pico_mudou']) {
        final p = Directory('${dir.path}/downloads/$id')
          ..createSync(recursive: true);
        File('${p.path}/compilado.binarypb').writeAsBytesSync(const [1]);
      }
      final chamadosUpdate = <String>[];
      final resDiffCroquis =
          await ReconciliadorMidiasSegundoPlanoSync.verificarCroquisOfflineDesatualizados(
            oldIndice: Indice(
              croquis: [
                ResumoCroqui(id: 'pico_igual', checksumSha256Croqui: 'h1'),
                ResumoCroqui(id: 'pico_mudou', checksumSha256Croqui: 'h2_old'),
              ],
            ),
            newIndice: Indice(
              croquis: [
                ResumoCroqui(id: 'pico_igual', checksumSha256Croqui: 'h1'),
                ResumoCroqui(id: 'pico_mudou', checksumSha256Croqui: 'h2_new'),
              ],
            ),
            datasetRepository: repo,
            picosAguardandoFase2: <String>{},
            downloadsPorPicoAtivos: <String, Future<bool>>{},
            diagnosticoDownloadManualPorPico: const {},
            atualizacoesFase2PorPico: <String, Future<bool>>{},
            picosReservadosNaFase2: null,
            aoAusenciaDiretorioDownloads: () {},
            baixarOuAtualizarPico: (r, _) async {
              chamadosUpdate.add(r.id);
              return AgregadorAtualizacoesSync();
            },
          );
      expect(chamadosUpdate, equals(['pico_mudou']));
      expect(resDiffCroquis.picosAtualizadosComSucesso, equals(['pico_mudou']));

      // Sessão online sem croqui registrado ou com mesmo checksum ignora download remoto
      await ReconciliadorMidiasSegundoPlanoSync.atualizarCroquiSessaoOnlineAtivaSeNecessario(
        abertoId: 'pico_ausente_sessao',
        newIndice: Indice(
          croquis: [
            ResumoCroqui(
              id: 'pico_ausente_sessao',
              caminhoRelativo: 'br/p/compilado.binarypb',
              checksumSha256Croqui: 'h_novo',
            ),
          ],
        ),
        baseUrl: 'http://127.0.0.1:9',
        picosOfflineAtualizados: const [],
        datasetRepository: repo,
      );
    },
  );

  test(
    'executarFase2EmSegundoPlano mantém downloadingCrags preenchido durante toda a janela até o término do commit atômico e limpa no finally',
    () async {
      final dir = await Directory.systemTemp.createTemp('reconciliador_fase2_');
      PathProviderPlatform.instance = PathProviderPlatformFake(dir.path);
      final repo = DatasetRepository(editorDeCroqui: EditorDeCroqui());
      addTearDown(() async {
        await repo.repositorioCatalogo.fechar();
        if (await dir.exists()) await dir.delete(recursive: true);
      });

      final pastaPico = Directory('${dir.path}/downloads/pico_fase2')
        ..createSync(recursive: true);
      final arquivoFinal = File('${pastaPico.path}/compilado.binarypb')
        ..writeAsBytesSync(const [1]);
      final arquivoTmp = File('${pastaPico.path}/compilado.binarypb.tmp')
        ..writeAsBytesSync(const [2]);

      final downloadingCrags = ValueNotifier<Map<String, double>>({});
      addTearDown(downloadingCrags.dispose);
      var estavaEmDownloadDurantePersist = false;
      var concluiuPrincipal = false;

      final oldIndice = Indice(
        croquis: [
          ResumoCroqui(id: 'pico_fase2', checksumSha256Croqui: 'hash_antigo'),
        ],
      );
      final newIndice = Indice(
        croquis: [
          ResumoCroqui(id: 'pico_fase2', checksumSha256Croqui: 'hash_novo'),
        ],
      );

      final falhas =
          await ReconciliadorMidiasSegundoPlanoSync.executarFase2EmSegundoPlano(
            oldIndice: oldIndice,
            newIndice: newIndice,
            baseUrl: 'http://127.0.0.1:8080',
            localIndicePath: '${dir.path}/indice.binarypb',
            localEtagPath: '${dir.path}/indice.binarypb.etag',
            responseBytes: Uint8List.fromList(newIndice.writeToBuffer()),
            newEtag: '"etag-v2"',
            forceBypassCache: false,
            ehRetentativaInterna: false,
            datasetRepository: repo,
            armazemArtefato: ArmazemArtefatoSha256(),
            storage: const SyncStorage(),
            syncStatus: ValueNotifier<SyncStatus>(SyncStatus.updating),
            quantidadeCroquisBaixadosAtualizadosNoUltimoSync:
                ValueNotifier<int>(0),
            picoAbertoId: ValueNotifier<String?>(null),
            lastSyncWasAuto: ValueNotifier<bool>(true),
            picosAguardandoFase2: <String>{},
            downloadsPorPicoAtivos: <String, Future<bool>>{},
            diagnosticoDownloadManualPorPico: const {},
            atualizacoesFase2PorPico: <String, Future<bool>>{},
            downloadingCrags: downloadingCrags,
            setUpdatedStatus: ({bool noNewUpdates = false}) {},
            baixarOuAtualizarPico: (resumo, _) async {
              // Simula comportamento de limparProgressoAoConcluir: false (mantém 1.0 no mapa)
              downloadingCrags.value = {
                ...downloadingCrags.value,
                resumo.id: 1.0,
              };
              final agg = AgregadorAtualizacoesSync();
              agg.filesToRename[arquivoTmp.path] = arquivoFinal.path;
              agg.picosAtualizadosComSucesso.add(resumo.id);
              return agg;
            },
            atualizarMetadadosPico: (_, _) async {},
            persistirNovoIndice: (_, _, _, _) async {
              estavaEmDownloadDurantePersist =
                  downloadingCrags.value.containsKey('pico_fase2');
            },
            executarRetentativaBypassInterna: () async => const [],
            aoConcluirFase2Principal: () => concluiuPrincipal = true,
          );

      expect(falhas, isEmpty);
      expect(estavaEmDownloadDurantePersist, isTrue);
      expect(concluiuPrincipal, isTrue);
      expect(downloadingCrags.value.containsKey('pico_fase2'), isFalse);
      expect(arquivoFinal.readAsBytesSync(), equals(const [2]));
    },
  );
}
