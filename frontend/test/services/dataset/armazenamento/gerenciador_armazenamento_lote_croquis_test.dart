// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import '../../../fakes/app_logger_fake.dart';
import '../../../fakes/path_provider_platform_fake.dart';
import '../../../fakes/sistema_arquivos_io_overrides_fake.dart';

void main() {
  late Directory tempDir;
  late String downloadsPath;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('lote_croquis_test_');
    downloadsPath = '${tempDir.path}/downloads';
    await Directory(downloadsPath).create(recursive: true);
  });

  tearDown(() async {
    AppLogger.resetForTesting();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('GerenciadorArmazenamentoLoteCroquis', () {
    test(
      'resolverTamanhoBytesCroquisSalvos soma tamanhoBytes do índice com apenas *.binarypb em traducoes/ e retorna null quando base inexiste',
      () async {
        // 1. Croqui com tamanhoBytes > 0 e traducoes/ contendo .binarypb e .tmp
        final tradValido = Directory('$downloadsPath/pico_com_trad/traducoes')
          ..createSync(recursive: true);
        File('${tradValido.path}/en.binarypb')
            .writeAsBytesSync(List<int>.filled(400, 1));
        File('${tradValido.path}/es.binarypb')
            .writeAsBytesSync(List<int>.filled(600, 2));
        // Arquivo .tmp em download parcial e subdiretório não devem ser somados
        File('${tradValido.path}/fr.binarypb.tmp')
            .writeAsBytesSync(List<int>.filled(9999, 3));
        Directory('${tradValido.path}/subpasta').createSync();

        // 2. Croqui com tamanhoBytes > 0 sem pasta traducoes/
        Directory('$downloadsPath/pico_sem_trad').createSync(recursive: true);

        // 3. Croqui experimental sem tamanhoBytes no índice, mas com pasta traducoes/ -> DEVE retornar null!
        final tradExp = Directory('$downloadsPath/pico_exp_sem_indice/traducoes')
          ..createSync(recursive: true);
        File('${tradExp.path}/en.binarypb')
            .writeAsBytesSync(List<int>.filled(500, 1));

        final dataset = ConjuntoDadosCroqui(
          picosBaixados: const [
            ResumoPico(
              id: 'pico_com_trad',
              nome: 'Com Tradução',
              local: 'MG',
              isDownloaded: true,
              tamanhoBytes: 10000,
            ),
            ResumoPico(
              id: 'pico_sem_trad',
              nome: 'Sem Tradução',
              local: 'SP',
              isDownloaded: true,
              tamanhoBytes: 25000,
            ),
            ResumoPico(
              id: 'pico_exp_sem_indice',
              nome: 'Experimental',
              local: 'RJ',
              isDownloaded: true,
            ),
          ],
        );

        final tamanhos =
            await GerenciadorArmazenamentoLoteCroquis.resolverTamanhoBytesCroquisSalvos(
              dataset: dataset,
              downloadsPath: downloadsPath,
            );

        expect(tamanhos['pico_com_trad'], equals(11000));
        expect(tamanhos['pico_sem_trad'], equals(25000));
        expect(tamanhos['pico_exp_sem_indice'], isNull);
        expect(
          await GerenciadorArmazenamentoLoteCroquis.resolverTamanhoBytesCroquisSalvos(
            dataset: null,
            downloadsPath: downloadsPath,
          ),
          isEmpty,
        );

        // Falha de I/O na listagem de traducoes/ reporta ao AppLogger com StackTrace e preserva baseBytes do índice
        final loggerFake = AppLoggerFake();
        AppLogger.instance = loggerFake;
        final ioFake = SistemaArquivosIoOverridesFake(
          caminhosFalhaListagemDiretorio: const {'pico_com_trad/traducoes'},
        );
        final tamanhosComErroIo = await ioFake.executar(
          () => GerenciadorArmazenamentoLoteCroquis.resolverTamanhoBytesCroquisSalvos(
            dataset: dataset,
            downloadsPath: downloadsPath,
          ),
        );
        expect(tamanhosComErroIo['pico_com_trad'], equals(10000));
        expect(loggerFake.recordedErrors, hasLength(1));
        expect(loggerFake.recordedErrors.single['stackTrace'], isNotNull);
      },
    );

    test(
      'executarExclusaoEmLote ignora downloads ativos, preserva apenas Croqui já em RAM, isola falha de I/O via IOOverrides e atualiza dataset uma única vez',
      () async {
        final loggerFake = AppLoggerFake();
        AppLogger.instance = loggerFake;

        for (final id in const [
          'pico_ok_mem',
          'pico_ok_disco',
          'pico_baixando',
          'pico_falha_io',
        ]) {
          final pasta = Directory('$downloadsPath/$id')
            ..createSync(recursive: true);
          File('${pasta.path}/compilado.binarypb').writeAsBytesSync(
            Croqui(id: id, nome: id).writeToBuffer(),
          );
        }

        final prioridade = GerenciadorPrioridadePicos();
        await prioridade.atualizarPrioridade(tempDir.path, 'pico_ok_mem');
        await prioridade.atualizarPrioridade(tempDir.path, 'pico_falha_io');
        await prioridade.atualizarPrioridade(tempDir.path, 'pico_ok_disco');

        final sessaoOnline = GerenciadorSessaoOnline();
        final croquiMem = Croqui(id: 'pico_ok_mem', nome: 'Em Memória');
        final gerTrad = GerenciadorTraducaoCroqui(
          obterIdiomaAtivo: () => 'en',
          resolverDiretorioOffline: (_) async => null,
          resolverUrlDiretorioOnline: (_) => null,
        );
        addTearDown(gerTrad.dispose);
        final removidosDinamicos = <String>[];
        var chamadasRefresh = 0;

        final ioFake = SistemaArquivosIoOverridesFake(
          caminhosFalhaExclusaoDiretorio: const {'pico_falha_io'},
        );

        final resultado = await ioFake.executar(
          () => GerenciadorArmazenamentoLoteCroquis.executarExclusaoEmLote(
            idsSelecionados: const {
              'pico_ok_mem',
              'pico_ok_disco',
              'pico_baixando',
              'pico_falha_io',
              'pico_ja_ausente',
            },
            downloadsEmAndamento: const {'pico_baixando'},
            docsPath: tempDir.path,
            downloadsPath: downloadsPath,
            croquisEmMemoria: {'pico_ok_mem': croquiMem},
            gerenciadorArquivosLocais: GerenciadorArquivosLocais(),
            gerenciadorPrioridade: prioridade,
            gerenciadorSessaoOnline: sessaoOnline,
            gerenciadorTraducao: gerTrad,
            removerArtefatosDinamicosPico: (id) async {
              if (id == 'pico_ok_disco') {
                throw const FileSystemException('Falha dinâmica simulada');
              }
              removidosDinamicos.add(id);
            },
            atualizarDatasetAtivo: () async {
              chamadasRefresh++;
            },
          ),
        );

        expect(resultado.sucessoTotal, isFalse);
        expect(resultado.teveExclusao, isTrue);
        expect(
          resultado.idsExcluidos,
          equals({'pico_ok_mem', 'pico_ok_disco', 'pico_ja_ausente'}),
        );
        expect(resultado.idsIgnoradosEmDownload, equals({'pico_baixando'}));
        expect(resultado.idsComFalha, equals({'pico_falha_io'}));
        expect(chamadasRefresh, equals(1));

        // Preserva na sessão online APENAS o croqui que já estava em memória (sem carregar pico_ok_disco do disco)
        expect(sessaoOnline.obterCroquiOnline('pico_ok_mem'), same(croquiMem));
        expect(sessaoOnline.obterCroquiOnline('pico_ok_disco'), isNull);
        expect(removidosDinamicos, contains('pico_ok_mem'));

        // Pastas reais em disco refletem exatamente o desfecho
        expect(await Directory('$downloadsPath/pico_ok_mem').exists(), isFalse);
        expect(
          await Directory('$downloadsPath/pico_ok_disco').exists(),
          isFalse,
        );
        expect(await Directory('$downloadsPath/pico_baixando').exists(), isTrue);
        expect(await Directory('$downloadsPath/pico_falha_io').exists(), isTrue);
        expect(
          await prioridade.obterListaPrioridade(tempDir.path),
          equals(['pico_falha_io']),
        );
        // Reportou tanto a falha de exclusão quanto a falha dinâmica ao AppLogger
        expect(loggerFake.recordedErrors.length, greaterThanOrEqualTo(2));

        // Lote vazio ou contendo apenas downloads ativos não chama atualizarDatasetAtivo
        chamadasRefresh = 0;
        final resBloqueado =
            await GerenciadorArmazenamentoLoteCroquis.executarExclusaoEmLote(
              idsSelecionados: const {'pico_baixando'},
              downloadsEmAndamento: const {'pico_baixando'},
              docsPath: tempDir.path,
              downloadsPath: downloadsPath,
              croquisEmMemoria: const {},
              gerenciadorArquivosLocais: GerenciadorArquivosLocais(),
              gerenciadorPrioridade: prioridade,
              gerenciadorSessaoOnline: sessaoOnline,
              gerenciadorTraducao: gerTrad,
              removerArtefatosDinamicosPico: null,
              atualizarDatasetAtivo: () async => chamadasRefresh++,
            );
        expect(resBloqueado.teveExclusao, isFalse);
        expect(resBloqueado.sucessoTotal, isFalse);
        expect(chamadasRefresh, equals(0));

        expect(
          const ResultadoExclusaoLoteCroquis(
            idsExcluidos: {'a'},
            idsIgnoradosEmDownload: {},
            idsComFalha: {},
          ).sucessoTotal,
          isTrue,
        );
        expect(
          const ResultadoExclusaoLoteCroquis(
            idsExcluidos: {'a'},
            idsIgnoradosEmDownload: {},
            idsComFalha: {'b'},
          ).sucessoTotal,
          isFalse,
        );
      },
    );

    test(
      'excluirNoRepositorio bloqueia download ativo, retorna false quando ausente e preserva apenas o Croqui correspondente em memória',
      () async {
        PathProviderPlatform.instance = PathProviderPlatformFake(tempDir.path);
        final repo = DatasetRepository(editorDeCroqui: EditorDeCroqui());
        addTearDown(repo.repositorioCatalogo.fechar);

        final croquiAlvo = Croqui(id: 'pico_alvo', nome: 'Alvo');
        final croquiOutro = Croqui(id: 'pico_outro', nome: 'Outro');
        for (final c in [croquiAlvo, croquiOutro]) {
          final p = Directory('$downloadsPath/${c.id}')
            ..createSync(recursive: true);
          File('${p.path}/compilado.binarypb').writeAsBytesSync(
            c.writeToBuffer(),
          );
        }

        repo.activeDataset.value = ConjuntoDadosCroqui(
          picosBaixados: [
            ResumoPico(
              id: 'pico_outro',
              nome: 'Outro',
              local: 'MG',
              isDownloaded: true,
              croqui: croquiOutro,
            ),
            const ResumoPico(
              id: 'pico_alvo_sem_croqui',
              nome: 'Sem Croqui',
              local: 'SP',
              isDownloaded: true,
            ),
            ResumoPico(
              id: 'pico_alvo',
              nome: 'Alvo',
              local: 'RJ',
              isDownloaded: true,
              croqui: croquiAlvo,
            ),
          ],
        );

        var refreshes = 0;
        // 1. Download em andamento -> retorna false e não apaga nem chama refresh
        expect(
          await GerenciadorArmazenamentoLoteCroquis.excluirNoRepositorio(
            repositorio: repo,
            id: 'pico_alvo',
            downloadsEmAndamento: const {'pico_alvo'},
            atualizarDatasetAtivo: () async => refreshes++,
          ),
          isFalse,
        );
        expect(refreshes, equals(0));
        expect(await Directory('$downloadsPath/pico_alvo').exists(), isTrue);

        // 2. Diretório inexistente -> retorna false sem refresh
        expect(
          await GerenciadorArmazenamentoLoteCroquis.excluirNoRepositorio(
            repositorio: repo,
            id: 'pico_inexistente',
            downloadsEmAndamento: const {},
            atualizarDatasetAtivo: () async => refreshes++,
          ),
          isFalse,
        );
        expect(refreshes, equals(0));

        // 3. Exclusão real -> retorna true, chama refresh e registra croquiAlvo (não croquiOutro) na sessão online
        expect(
          await GerenciadorArmazenamentoLoteCroquis.excluirNoRepositorio(
            repositorio: repo,
            id: 'pico_alvo',
            downloadsEmAndamento: const {},
            atualizarDatasetAtivo: () async => refreshes++,
          ),
          isTrue,
        );
        expect(refreshes, equals(1));
        expect(await Directory('$downloadsPath/pico_alvo').exists(), isFalse);
        expect(
          repo.gerenciadorSessaoOnline.obterCroquiOnline('pico_alvo'),
          same(croquiAlvo),
        );
        expect(
          repo.gerenciadorSessaoOnline.obterCroquiOnline('pico_outro'),
          isNull,
        );
      },
    );
  });
}
