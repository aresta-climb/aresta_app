// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/indice.pb.dart';
import 'package:frontend/services/avaliacao_loja/armazenamento_avaliacao_loja.dart';
import 'package:frontend/services/avaliacao_loja/orquestrador_avaliacao_loja.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/http/executor_isolate_download_croqui.dart';
import 'package:frontend/services/http/sync_armazenamento.dart';
import 'package:frontend/services/http/sync_isolate.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../fakes/app_logger_fake.dart';
import '../../fakes/path_provider_platform_fake.dart';

void main() {
  test(
    'AgregadorAtualizacoesSync e ExecutorIsolateDownloadCroqui cobrem validações de pré-condição, falha de spawn e download manual',
    () async {
      final logger = AppLoggerFake();
      AppLogger.instance = logger;
      addTearDown(AppLogger.resetForTesting);

      final dir = await Directory.systemTemp.createTemp('exec_isolate_test_');
      PathProviderPlatform.instance = PathProviderPlatformFake(dir.path);
      final repo = DatasetRepository(editorDeCroqui: EditorDeCroqui());
      addTearDown(() async {
        await repo.repositorioCatalogo.fechar();
        if (await dir.exists()) await dir.delete(recursive: true);
      });

      final a = AgregadorAtualizacoesSync();
      final b = AgregadorAtualizacoesSync()
        ..filesToDelete.add('velho.webp')
        ..filesToRename['a.tmp'] = 'a.webp'
        ..failedPicos.add('cipo')
        ..picosAtualizadosComSucesso.add('bau')
        ..hasErrors = true
        ..teveDivergenciaIntegridade = true
        ..teveFalhaConectividade = true;

      a.merge(b);
      expect(a.filesToDelete, contains('velho.webp'));
      expect(a.filesToRename['a.tmp'], equals('a.webp'));
      expect(a.hasErrors, isTrue);

      ExecutorIsolateDownloadCroqui.tratarErroDownloadIsolate(
        'cipo',
        DownloadIsolateResult(
          filesToDelete: const [],
          filesToRename: const {},
          error: 'Checksum inválido',
          rastreamentoPilha: StackTrace.current.toString(),
          teveDivergenciaIntegridade: true,
        ),
      );
      expect(logger.recordedErrors, hasLength(1));

      final progresso = ValueNotifier<Map<String, double>>({});
      // 1. currentIndice == null
      final semIndice = await ExecutorIsolateDownloadCroqui.baixarOuAtualizarPico(
        newResumo: ResumoCroqui(id: 'cipo'),
        downloadsDir: dir,
        datasetRepository: repo,
        baseUrlOverride: null,
        downloadingCrags: progresso,
        executorIsolateDownload: null,
        pontoEntradaDownloadIsolate: null,
      );
      expect(semIndice.hasErrors, isTrue);

      // 2. resumo ausente no índice
      repo.indiceData.value = Indice(croquis: [ResumoCroqui(id: 'outro')]);
      final ausente = await ExecutorIsolateDownloadCroqui.baixarOuAtualizarPico(
        newResumo: ResumoCroqui(id: 'cipo'),
        downloadsDir: dir,
        datasetRepository: repo,
        baseUrlOverride: null,
        downloadingCrags: progresso,
        executorIsolateDownload: null,
        pontoEntradaDownloadIsolate: null,
      );
      expect(ausente.hasErrors, isTrue);

      // 3. baseUrl vazia (modo experimental sem URL definida)
      final editorBaseVazia = EditorDeCroqui()..isExperimentalMode.value = true;
      final repoBaseVazia = DatasetRepository(
        editorDeCroqui: editorBaseVazia,
      );
      addTearDown(repoBaseVazia.repositorioCatalogo.fechar);
      repoBaseVazia.indiceData.value = Indice(
        croquis: [ResumoCroqui(id: 'cipo')],
      );
      final semBase = await ExecutorIsolateDownloadCroqui.baixarOuAtualizarPico(
        newResumo: ResumoCroqui(id: 'cipo'),
        downloadsDir: dir,
        datasetRepository: repoBaseVazia,
        baseUrlOverride: null,
        downloadingCrags: progresso,
        executorIsolateDownload: null,
        pontoEntradaDownloadIsolate: null,
      );
      expect(semBase.hasErrors, isTrue);

      // 4. exceção durante spawn do isolate
      repo.indiceData.value = Indice(croquis: [ResumoCroqui(id: 'cipo')]);
      final erroSpawn = await ExecutorIsolateDownloadCroqui.baixarOuAtualizarPico(
        newResumo: ResumoCroqui(id: 'cipo'),
        downloadsDir: dir,
        datasetRepository: repo,
        baseUrlOverride: 'http://127.0.0.1:9',
        downloadingCrags: progresso,
        executorIsolateDownload: (_, _) async => throw StateError('falha spawn'),
        pontoEntradaDownloadIsolate: null,
      );
      expect(erroSpawn.hasErrors, isTrue);

      // 5. executarDownloadManualCrag com ID/URL vazio e versão descontinuada
      final diag =
          <String, ({bool divergenciaIntegridade, bool falhaConectividade})>{};
      final okVazio =
          await ExecutorIsolateDownloadCroqui.executarDownloadManualCrag(
            resumo: ResumoCroqui(id: '', caminhoRelativo: ''),
            antesDeIniciar: null,
            datasetRepository: repo,
            storage: const SyncStorage(),
            syncDinamicoService: null,
            downloadingCrags: progresso,
            atualizacoesFase2PorPico: {},
            picosAguardandoFase2: {},
            diagnosticoDownloadManualPorPico: diag,
            isNetworkDisabled: () async => false,
            sincronizarIndiceManual: ({required forceBypassCache}) async =>
                const [],
            estaFase2EmAndamento: () => false,
            atualizarIndiceBypassEmMemoria: () async {},
            baixarOuAtualizarSemLimparProgresso: (_, _) async =>
                AgregadorAtualizacoesSync(),
            atualizarMetadadosPico: (_, _) async {},
          );
      expect(okVazio, isFalse);

      final okDescontinuado =
          await ExecutorIsolateDownloadCroqui.executarDownloadManualCrag(
            resumo: ResumoCroqui(id: 'cipo', caminhoRelativo: 'cipo.binarypb'),
            antesDeIniciar: null,
            datasetRepository: repo,
            storage: const SyncStorage(),
            syncDinamicoService: null,
            downloadingCrags: progresso,
            atualizacoesFase2PorPico: {},
            picosAguardandoFase2: {},
            diagnosticoDownloadManualPorPico: diag,
            isNetworkDisabled: () async => true,
            sincronizarIndiceManual: ({required forceBypassCache}) async =>
                const [],
            estaFase2EmAndamento: () => false,
            atualizarIndiceBypassEmMemoria: () async {},
            baixarOuAtualizarSemLimparProgresso: (_, _) async =>
                AgregadorAtualizacoesSync(),
            atualizarMetadadosPico: (_, _) async {},
          );
      expect(okDescontinuado, isFalse);

      // Exercita fallback com logAviso quando diretório temporário é indisponível
      final originalPathProvider = PathProviderPlatform.instance;
      PathProviderPlatform.instance = PathProviderPlatformFake(
        dir.path,
        erroTemporario: StateError('temp_indisponivel'),
      );
      addTearDown(() => PathProviderPlatform.instance = originalPathProvider);

      repo.indiceData.value = Indice(
        croquis: [ResumoCroqui(id: 'cipo', caminhoRelativo: 'cipo.binarypb')],
      );
      final updatesTempErro =
          await ExecutorIsolateDownloadCroqui.baixarOuAtualizarPico(
            newResumo: ResumoCroqui(id: 'cipo', caminhoRelativo: 'cipo.binarypb'),
            downloadsDir: dir,
            datasetRepository: repo,
            baseUrlOverride: 'https://serving.arestaclimb.com/v4',
            downloadingCrags: progresso,
            executorIsolateDownload: (_, args) async {
              expect(args.tempCacheDirPath, isNull);
              args.sendPort.send(
                DownloadIsolateResult(
                  filesToDelete: const [],
                  filesToRename: const {},
                ),
              );
            },
            pontoEntradaDownloadIsolate: null,
          );
      expect(updatesTempErro.hasErrors, isFalse);
    },
  );

  test(
    'executarDownloadManualCrag registra atrito apenas em falha definitiva não-offline e nunca em offline ou índice nulo',
    () async {
      final dir = await Directory.systemTemp.createTemp('exec_atrito_test_');
      final originalPathProvider = PathProviderPlatform.instance;
      PathProviderPlatform.instance = PathProviderPlatformFake(dir.path);
      final repo = DatasetRepository(editorDeCroqui: EditorDeCroqui());
      addTearDown(() async {
        PathProviderPlatform.instance = originalPathProvider;
        await repo.repositorioCatalogo.fechar();
        if (await dir.exists()) await dir.delete(recursive: true);
      });

      final agoraUtc = DateTime.utc(2026, 12, 23, 10, 0);
      final armazenamento = ArmazenamentoAvaliacaoLoja(
        relogioLocal: () => agoraUtc.toLocal(),
      );
      final orq = OrquestradorAvaliacaoLoja(
        armazenamento: armazenamento,
        relogioLocal: () => agoraUtc.toLocal(),
        relogioUtc: () => agoraUtc,
      );
      final progresso = ValueNotifier<Map<String, double>>({});
      final diag =
          <String, ({bool divergenciaIntegridade, bool falhaConectividade})>{};
      final resumo = ResumoCroqui(
        id: 'cipo',
        caminhoRelativo: 'picos/cipo/compilado.binarypb',
      );

      // 1. Offline puro com indiceData == null NÃO grava atrito
      SharedPreferences.setMockInitialValues({});
      repo.indiceData.value = null;
      await ExecutorIsolateDownloadCroqui.executarDownloadManualCrag(
        resumo: resumo,
        antesDeIniciar: null,
        datasetRepository: repo,
        storage: const SyncStorage(),
        syncDinamicoService: null,
        downloadingCrags: progresso,
        atualizacoesFase2PorPico: {},
        picosAguardandoFase2: {},
        diagnosticoDownloadManualPorPico: diag,
        isNetworkDisabled: () async => false,
        sincronizarIndiceManual: ({required forceBypassCache}) async =>
            const [],
        estaFase2EmAndamento: () => false,
        atualizarIndiceBypassEmMemoria: () async {},
        baixarOuAtualizarSemLimparProgresso: (_, _) async =>
            AgregadorAtualizacoesSync()..hasErrors = true,
        atualizarMetadadosPico: (_, _) async {},
        estaOffline: () => false,
        orquestradorAvaliacao: orq,
      );
      expect((await armazenamento.carregarEstado()).ultimoAtritoMs, isNull);

      // 2. Falha de conectividade ou SyncStatus.offline NÃO grava atrito
      repo.indiceData.value = Indice(croquis: [resumo]);
      await ExecutorIsolateDownloadCroqui.executarDownloadManualCrag(
        resumo: resumo,
        antesDeIniciar: null,
        datasetRepository: repo,
        storage: const SyncStorage(),
        syncDinamicoService: null,
        downloadingCrags: progresso,
        atualizacoesFase2PorPico: {},
        picosAguardandoFase2: {},
        diagnosticoDownloadManualPorPico: diag,
        isNetworkDisabled: () async => false,
        sincronizarIndiceManual: ({required forceBypassCache}) async =>
            const [],
        estaFase2EmAndamento: () => false,
        atualizarIndiceBypassEmMemoria: () async {},
        baixarOuAtualizarSemLimparProgresso: (_, _) async =>
            AgregadorAtualizacoesSync()
              ..hasErrors = true
              ..teveFalhaConectividade = true,
        atualizarMetadadosPico: (_, _) async {},
        estaOffline: () => false,
        orquestradorAvaliacao: orq,
      );
      expect((await armazenamento.carregarEstado()).ultimoAtritoMs, isNull);

      await ExecutorIsolateDownloadCroqui.executarDownloadManualCrag(
        resumo: resumo,
        antesDeIniciar: null,
        datasetRepository: repo,
        storage: const SyncStorage(),
        syncDinamicoService: null,
        downloadingCrags: progresso,
        atualizacoesFase2PorPico: {},
        picosAguardandoFase2: {},
        diagnosticoDownloadManualPorPico: diag,
        isNetworkDisabled: () async => false,
        sincronizarIndiceManual: ({required forceBypassCache}) async =>
            const [],
        estaFase2EmAndamento: () => false,
        atualizarIndiceBypassEmMemoria: () async {},
        baixarOuAtualizarSemLimparProgresso: (_, _) async =>
            AgregadorAtualizacoesSync()..hasErrors = true,
        atualizarMetadadosPico: (_, _) async {},
        estaOffline: () => true,
        orquestradorAvaliacao: orq,
      );
      expect((await armazenamento.carregarEstado()).ultimoAtritoMs, isNull);

      // 3. Divergência de integridade definitiva grava atrito
      await ExecutorIsolateDownloadCroqui.executarDownloadManualCrag(
        resumo: resumo,
        antesDeIniciar: null,
        datasetRepository: repo,
        storage: const SyncStorage(),
        syncDinamicoService: null,
        downloadingCrags: progresso,
        atualizacoesFase2PorPico: {},
        picosAguardandoFase2: {},
        diagnosticoDownloadManualPorPico: diag,
        isNetworkDisabled: () async => false,
        sincronizarIndiceManual: ({required forceBypassCache}) async =>
            const [],
        estaFase2EmAndamento: () => false,
        atualizarIndiceBypassEmMemoria: () async {},
        baixarOuAtualizarSemLimparProgresso: (_, _) async =>
            AgregadorAtualizacoesSync()
              ..hasErrors = true
              ..teveDivergenciaIntegridade = true,
        atualizarMetadadosPico: (_, _) async {},
        estaOffline: () => false,
        orquestradorAvaliacao: orq,
      );
      expect(
        (await armazenamento.carregarEstado()).ultimoAtritoMs,
        agoraUtc.millisecondsSinceEpoch,
      );

      // 4. Exceção inesperada não-offline no catch grava atrito; SocketException não grava
      SharedPreferences.setMockInitialValues({});
      await ExecutorIsolateDownloadCroqui.executarDownloadManualCrag(
        resumo: resumo,
        antesDeIniciar: () async => throw const SocketException('offline'),
        datasetRepository: repo,
        storage: const SyncStorage(),
        syncDinamicoService: null,
        downloadingCrags: progresso,
        atualizacoesFase2PorPico: {},
        picosAguardandoFase2: {},
        diagnosticoDownloadManualPorPico: diag,
        isNetworkDisabled: () async => false,
        sincronizarIndiceManual: ({required forceBypassCache}) async =>
            const [],
        estaFase2EmAndamento: () => false,
        atualizarIndiceBypassEmMemoria: () async {},
        baixarOuAtualizarSemLimparProgresso: (_, _) async =>
            AgregadorAtualizacoesSync(),
        atualizarMetadadosPico: (_, _) async {},
        estaOffline: () => false,
        orquestradorAvaliacao: orq,
      );
      expect((await armazenamento.carregarEstado()).ultimoAtritoMs, isNull);

      await ExecutorIsolateDownloadCroqui.executarDownloadManualCrag(
        resumo: resumo,
        antesDeIniciar: () async => throw StateError('erro_disco_interno'),
        datasetRepository: repo,
        storage: const SyncStorage(),
        syncDinamicoService: null,
        downloadingCrags: progresso,
        atualizacoesFase2PorPico: {},
        picosAguardandoFase2: {},
        diagnosticoDownloadManualPorPico: diag,
        isNetworkDisabled: () async => false,
        sincronizarIndiceManual: ({required forceBypassCache}) async =>
            const [],
        estaFase2EmAndamento: () => false,
        atualizarIndiceBypassEmMemoria: () async {},
        baixarOuAtualizarSemLimparProgresso: (_, _) async =>
            AgregadorAtualizacoesSync(),
        atualizarMetadadosPico: (_, _) async {},
        estaOffline: () => false,
        orquestradorAvaliacao: orq,
      );
      expect(
        (await armazenamento.carregarEstado()).ultimoAtritoMs,
        agoraUtc.millisecondsSinceEpoch,
      );
    },
  );
}
