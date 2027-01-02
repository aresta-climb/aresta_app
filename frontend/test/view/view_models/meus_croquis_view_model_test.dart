// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/data/modelos/ordenacao_meus_croquis.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/firebase/performance_telemetria.dart';
import 'package:frontend/services/firebase/registro_primeira_visita.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/view/view_models/meus_croquis_view_model.dart';
import 'package:frontend/view/view_models/orquestrador_sincronizacao_abertura_view_model.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../fakes/app_logger_fake.dart';
import '../../fakes/path_provider_platform_fake.dart';
import '../../fakes/sistema_arquivos_io_overrides_fake.dart';
import '../../fakes/telemetria_service_fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late DatasetRepository repositorio;
  late SyncService servicoSync;
  late MeusCroquisViewModel viewModel;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
    RegistroPrimeiraVisita.resetForTesting();
    ServicoPerformance.resetarParaTestes();
    TelemetryService.resetForTesting();
    tempDir = Directory.systemTemp.createTempSync(
      'aresta_meus_croquis_vm_test_',
    );
    PathProviderPlatform.instance = PathProviderPlatformFake(tempDir.path);
    final editor = EditorDeCroqui();
    repositorio = DatasetRepository(editorDeCroqui: editor);
    servicoSync = SyncService(datasetRepository: repositorio);
    viewModel = MeusCroquisViewModel(
      datasetRepo: repositorio,
      syncService: servicoSync,
    );
  });

  tearDown(() async {
    ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
    viewModel.dispose();
    await repositorio.repositorioCatalogo.fechar();
    if (tempDir.existsSync()) {
      try {
        tempDir.deleteSync(recursive: true);
      } on FileSystemException {
        // Ignora bloqueio transitório de descritor de arquivo do Windows em pasta temporária.
      }
    }
  });

  Future<void> aguardarMedicaoAssincrona() async {
    for (var i = 0; i < 6; i++) {
      await pumpEventQueue();
    }
  }

  group('MeusCroquisViewModel', () {
    test(
      'inicialmente sem croquis baixados retorna lista vazia, estaVazio true e totais nulos',
      () {
        expect(viewModel.croquisSalvos, isEmpty);
        expect(viewModel.estaVazio, isTrue);
        expect(viewModel.totalCroquisSalvos, equals(0));
        expect(viewModel.totalBytesOcupados, isNull);
        expect(viewModel.totalBytesOcupadosFormatado, isNull);
        expect(viewModel.ordenacaoAtual, equals(OrdenacaoMeusCroquis.recentes));
        expect(viewModel.modoSelecaoAtivo, isFalse);
        expect(viewModel.idsSelecionados, isEmpty);
        expect(viewModel.quantidadeSelecionada, equals(0));
        expect(viewModel.bytesSelecionadosParaLiberar, isNull);
        expect(viewModel.bytesSelecionadosFormatado, isNull);
        expect(viewModel.todosElegiveisSelecionados, isFalse);
      },
    );

    test(
      'ao atualizar dataset notifica ouvintes, expõe tamanho base no 1º frame e soma apenas traducoes/*.binarypb assincronamente omitindo tamanho quando base <= 0',
      () async {
        final dirComTrad = Directory(
          '${tempDir.path}/downloads/pico_offline_teste/traducoes',
        )..createSync(recursive: true);
        File('${dirComTrad.path}/en.binarypb').writeAsBytesSync(
          List<int>.filled(512 * 1024, 1),
        );
        File('${dirComTrad.path}/fr.binarypb.tmp').writeAsBytesSync(
          List<int>.filled(900 * 1024, 2),
        );

        final dirExpTrad = Directory(
          '${tempDir.path}/downloads/pico_experimental/traducoes',
        )..createSync(recursive: true);
        File('${dirExpTrad.path}/en.binarypb').writeAsBytesSync(
          List<int>.filled(200 * 1024, 3),
        );

        var notificacoes = 0;
        viewModel.addListener(() {
          notificacoes++;
        });

        final croqui = Croqui(
          id: 'pico_offline_teste',
          nome: 'Falésia Paraíso',
          caminhoThumbnail: 'thumbnails/pico_offline_teste.webp',
          picos: [
            Pico(
              estado: 'Minas Gerais',
              precomputados: PrecomputadosCroqui(
                totalSetores: 4,
                totalEscaladas: 28,
              ),
            ),
          ],
        );
        final croquiExp = Croqui(
          id: 'pico_experimental',
          nome: 'Croqui Experimental',
          picos: [Pico(estado: 'SP')],
        );

        repositorio.activeDataset.value = ConjuntoDadosCroqui(
          croquisBaixados: [croqui, croquiExp],
          picosBaixados: [
            ResumoPico(
              id: 'pico_offline_teste',
              nome: 'Falésia Paraíso',
              local: 'Minas Gerais',
              isDownloaded: true,
              tamanhoBytes: 2 * 1024 * 1024,
              croqui: croqui,
            ),
            ResumoPico(
              id: 'pico_experimental',
              nome: 'Croqui Experimental',
              local: 'SP',
              isDownloaded: true,
              tamanhoBytes: 0,
              croqui: croquiExp,
            ),
          ],
        );

        // No 1º frame síncrono o tamanho base do índice já está disponível.
        expect(notificacoes, greaterThanOrEqualTo(1));
        expect(viewModel.estaVazio, isFalse);
        expect(viewModel.totalCroquisSalvos, equals(2));
        expect(viewModel.croquisSalvos.first.tamanhoBytes, equals(2 * 1024 * 1024));
        expect(viewModel.croquisSalvos.last.tamanhoBytes, isNull);

        await aguardarMedicaoAssincrona();

        // Após a medição assíncrona, soma apenas en.binarypb (512 KB), ignora .tmp e mantém experimental null.
        final cardComTamanho = viewModel.croquisSalvos.first;
        final cardExperimental = viewModel.croquisSalvos.last;
        expect(cardComTamanho.id, equals('pico_offline_teste'));
        expect(cardComTamanho.titulo, equals('FALÉSIA PARAÍSO'));
        expect(cardComTamanho.localizacao, equals('MINAS GERAIS'));
        expect(cardComTamanho.textoEstatisticas, equals('4 setores • 28 escaladas'));
        expect(
          cardComTamanho.caminhoMiniatura,
          equals('thumbnails/pico_offline_teste.webp'),
        );
        expect(cardComTamanho.tamanhoBytes, equals((2 * 1024 + 512) * 1024));
        expect(cardComTamanho.tamanhoFormatado, equals('2,5 MB'));
        expect(cardExperimental.tamanhoBytes, isNull);
        expect(cardExperimental.tamanhoFormatado, isNull);
        expect(viewModel.totalBytesOcupados, equals((2 * 1024 + 512) * 1024));
        expect(viewModel.totalBytesOcupadosFormatado, equals('2,5 MB'));

        // Mudança de idioma atualiza separador decimal reativamente.
        ControladorIdiomaApp.instancia.definirIdiomaEmMemoria(IdiomaApp.ingles);
        expect(viewModel.totalBytesOcupadosFormatado, equals('2.5 MB'));
        expect(viewModel.croquisSalvos.first.tamanhoFormatado, equals('2.5 MB'));

        // Quando existem apenas croquis sem tamanho pré-computado, totalBytesOcupados é null.
        repositorio.activeDataset.value = ConjuntoDadosCroqui(
          croquisBaixados: [croquiExp],
          picosBaixados: [
            ResumoPico(
              id: 'pico_experimental',
              nome: 'Croqui Experimental',
              local: 'SP',
              isDownloaded: true,
              croqui: croquiExp,
            ),
          ],
        );
        await aguardarMedicaoAssincrona();
        expect(viewModel.totalCroquisSalvos, equals(1));
        expect(viewModel.totalBytesOcupados, isNull);
        expect(viewModel.totalBytesOcupadosFormatado, isNull);
      },
    );

    test(
      'alterna ordenação em memória entre recentes, maiorTamanho e alfabetica sem acentos',
      () async {
        repositorio.activeDataset.value = ConjuntoDadosCroqui(
          picosBaixados: const [
            ResumoPico(
              id: 'cipo',
              nome: 'Serra do Cipó',
              local: 'MG',
              isDownloaded: true,
              tamanhoBytes: 10 * 1024 * 1024,
            ),
            ResumoPico(
              id: 'aguas',
              nome: 'Águas Claras',
              local: 'MG',
              isDownloaded: true,
              tamanhoBytes: 40 * 1024 * 1024,
            ),
            ResumoPico(
              id: 'sem_tam',
              nome: 'Baú Experimental',
              local: 'SP',
              isDownloaded: true,
            ),
            ResumoPico(
              id: 'homonimo_b',
              nome: 'Serra do Cipo',
              local: 'MG',
              isDownloaded: true,
              tamanhoBytes: 10 * 1024 * 1024,
            ),
          ],
        );
        await aguardarMedicaoAssincrona();

        expect(viewModel.excluindoEmLote, isFalse);
        expect(
          viewModel.croquisSalvos.map((c) => c.id),
          equals(['cipo', 'aguas', 'sem_tam', 'homonimo_b']),
        );

        var notificacoes = 0;
        viewModel.addListener(() => notificacoes++);
        viewModel.definirOrdenacao(OrdenacaoMeusCroquis.recentes);
        expect(notificacoes, equals(0));

        viewModel.definirOrdenacao(OrdenacaoMeusCroquis.maiorTamanho);
        expect(notificacoes, equals(1));
        expect(viewModel.ordenacaoAtual, equals(OrdenacaoMeusCroquis.maiorTamanho));
        expect(
          viewModel.croquisSalvos.map((c) => c.id),
          equals(['aguas', 'cipo', 'homonimo_b', 'sem_tam']),
        );

        viewModel.definirOrdenacao(OrdenacaoMeusCroquis.alfabetica);
        expect(viewModel.ordenacaoAtual, equals(OrdenacaoMeusCroquis.alfabetica));
        expect(
          viewModel.croquisSalvos.map((c) => c.id),
          equals(['aguas', 'sem_tam', 'cipo', 'homonimo_b']),
        );
      },
    );

    test(
      'gerencia seleção múltipla, bloqueia e desmarca downloads ativos com coalescência de progresso e executa exclusão em lote com falha parcial honesta',
      () async {
        final loggerFake = AppLoggerFake();
        AppLogger.instance = loggerFake;
        addTearDown(AppLogger.resetForTesting);

        for (final id in const ['p_a', 'p_b', 'p_c']) {
          final dir = Directory('${tempDir.path}/downloads/$id')
            ..createSync(recursive: true);
          File('${dir.path}/compilado.binarypb').writeAsBytesSync(const [1, 2]);
        }

        // Em lista vazia entrarModoSelecao e cancelarModoSelecaoSeAtivo são seguros.
        viewModel.entrarModoSelecao();
        expect(viewModel.modoSelecaoAtivo, isFalse);
        expect(viewModel.cancelarModoSelecaoSeAtivo(), isFalse);

        repositorio.activeDataset.value = ConjuntoDadosCroqui(
          picosBaixados: const [
            ResumoPico(
              id: 'p_a',
              nome: 'Pico A',
              local: 'MG',
              isDownloaded: true,
              tamanhoBytes: 10 * 1024 * 1024,
            ),
            ResumoPico(
              id: 'p_b',
              nome: 'Pico B',
              local: 'RJ',
              isDownloaded: true,
              tamanhoBytes: 20 * 1024 * 1024,
            ),
            ResumoPico(
              id: 'p_c',
              nome: 'Pico C',
              local: 'SP',
              isDownloaded: true,
              tamanhoBytes: 5 * 1024 * 1024,
            ),
          ],
        );
        await aguardarMedicaoAssincrona();

        // Bloqueio em download ativo: long-press em item baixando não entra na seleção,
        // e excluirCroqui individual retorna false sem apagar o arquivo.
        servicoSync.downloadingCrags.value = const <String, double>{'p_c': 0.1};
        expect(viewModel.estaBaixando('p_c'), isTrue);
        viewModel.entrarModoSelecao(idInicial: 'p_c');
        expect(viewModel.modoSelecaoAtivo, isFalse);
        expect(await viewModel.excluirCroqui('p_c'), isFalse);
        expect(
          Directory('${tempDir.path}/downloads/p_c').existsSync(),
          isTrue,
        );

        // Coalescência de progresso: ticks 0.1 -> 0.5 do mesmo conjunto de IDs não notificam UI à toa.
        var notificacoesProgresso = 0;
        void ouvinteProgresso() => notificacoesProgresso++;
        viewModel.addListener(ouvinteProgresso);
        servicoSync.downloadingCrags.value = const <String, double>{'p_c': 0.5};
        expect(notificacoesProgresso, equals(0));
        viewModel.removeListener(ouvinteProgresso);

        // Entra no modo de seleção marcando p_a.
        viewModel.entrarModoSelecao(idInicial: 'p_a');
        expect(viewModel.modoSelecaoAtivo, isTrue);
        expect(viewModel.idsSelecionados, equals({'p_a'}));
        expect(viewModel.quantidadeSelecionada, equals(1));
        expect(viewModel.bytesSelecionadosParaLiberar, equals(10 * 1024 * 1024));
        expect(viewModel.bytesSelecionadosFormatado, equals('10,0 MB'));
        expect(viewModel.todosElegiveisSelecionados, isFalse);

        // Tentar alternar item bloqueado (p_c) ou inexistente é ignorado.
        viewModel.alternarSelecaoCroqui('p_c');
        viewModel.alternarSelecaoCroqui('inexistente');
        expect(viewModel.idsSelecionados, equals({'p_a'}));

        // Selecionar todos marca apenas elegíveis (p_a e p_b, ignorando p_c em download).
        viewModel.alternarSelecionarTodosElegiveis();
        expect(viewModel.idsSelecionados, equals({'p_a', 'p_b'}));
        expect(viewModel.todosElegiveisSelecionados, isTrue);
        expect(viewModel.bytesSelecionadosParaLiberar, equals(30 * 1024 * 1024));

        // Segundo toque em alternarSelecionarTodosElegiveis desmarca todos.
        viewModel.alternarSelecionarTodosElegiveis();
        expect(viewModel.idsSelecionados, isEmpty);
        expect(viewModel.todosElegiveisSelecionados, isFalse);

        // Marca p_a e p_b; se p_b entrar em download no meio da seleção, é desmarcado reativamente!
        viewModel.alternarSelecaoCroqui('p_a');
        viewModel.alternarSelecaoCroqui('p_b');
        expect(viewModel.idsSelecionados, equals({'p_a', 'p_b'}));
        servicoSync.downloadingCrags.value = const <String, double>{
          'p_b': 0.2,
          'p_c': 0.8,
        };
        expect(viewModel.idsSelecionados, equals({'p_a'}));

        // Cancelamento explícito (1º Voltar) limpa seleção e retorna true.
        expect(viewModel.cancelarModoSelecaoSeAtivo(), isTrue);
        expect(viewModel.modoSelecaoAtivo, isFalse);
        expect(viewModel.idsSelecionados, isEmpty);

        // Libera downloads e testa exclusão em lote com falha parcial simulada em p_b:
        // apenas os 10 MB de p_a são reportados como liberados (zero espaço fabricado!).
        servicoSync.downloadingCrags.value = const <String, double>{};
        viewModel.entrarModoSelecao();
        viewModel.alternarSelecaoCroqui('p_a');
        viewModel.alternarSelecaoCroqui('p_b');

        final ioFake = SistemaArquivosIoOverridesFake(
          caminhosFalhaExclusaoDiretorio: const {'downloads/p_b'},
        );
        final limpeza = await ioFake.executar(viewModel.excluirSelecionados);

        expect(viewModel.modoSelecaoAtivo, isFalse);
        expect(viewModel.idsSelecionados, isEmpty);
        expect(limpeza.quantidadeExcluida, equals(1));
        expect(limpeza.quantidadeFalhas, equals(1));
        expect(limpeza.resultado.idsExcluidos, equals({'p_a'}));
        expect(limpeza.resultado.idsComFalha, equals({'p_b'}));
        expect(limpeza.bytesEfetivamenteLiberados, equals(10 * 1024 * 1024));
        expect(limpeza.bytesEfetivamenteLiberadosFormatado, equals('10,0 MB'));
        expect(Directory('${tempDir.path}/downloads/p_a').existsSync(), isFalse);
        expect(Directory('${tempDir.path}/downloads/p_b').existsSync(), isTrue);
        expect(loggerFake.recordedErrors, isNotEmpty);
        expect(loggerFake.recordedErrors.last['stackTrace'], isNotNull);
      },
    );

    test(
      'excluirCroqui remove a pasta real do guia e informa o resultado sem depender de widgets',
      () async {
        final pasta = Directory('${tempDir.path}/downloads/pico_para_excluir')
          ..createSync(recursive: true);
        File('${pasta.path}/compilado.binarypb').writeAsBytesSync([0]);

        expect(await viewModel.excluirCroqui('pico_para_excluir'), isTrue);
        expect(pasta.existsSync(), isFalse);

        expect(await viewModel.excluirCroqui('pico_inexistente'), isFalse);
      },
    );

    testWidgets(
      'abrirCroqui retorna ResultadoAberturaCroqui puro e dispara telemetria abrir_croqui exatamente uma vez via callback pós-frame',
      (tester) async {
        final mockTelemetry = TelemetriaServiceFake();
        TelemetryService.instance = mockTelemetry;

        final croqui = Croqui(
          id: 'pico_meus_croquis_1',
          nome: 'Pico Offline',
          picos: [Pico(nome: 'Pico Offline')],
        );

        late ResultadoAberturaCroqui resultado;
        await tester.runAsync(() async {
          resultado = await viewModel.abrirCroqui(
            'pico_meus_croquis_1',
            croquiPrecarregado: croqui,
          );
          final telemetriaFuture = resultado.concluirTelemetriaPosNavegacao!();
          await pumpEventQueue();
          tester.binding.scheduleFrame();
          await tester.pump();
          await telemetriaFuture;
        });

        expect(resultado.sucesso, isTrue);
        expect(resultado.pico?.nome, equals('Pico Offline'));
        expect(
          mockTelemetry.recordedEvents.where((e) => e == 'acao_croqui').length,
          equals(1),
        );
        expect(
          mockTelemetry.recordedParams['acao_croqui']!['acao'],
          equals('abrir_croqui'),
        );
        expect(
          mockTelemetry.recordedParams['acao_croqui']!['origem'],
          equals('meus_croquis'),
        );
        expect(
          mockTelemetry.recordedParams['acao_croqui']!['modo_acesso'],
          equals('offline'),
        );
        expect(
          mockTelemetry.recordedParams['acao_croqui']!['detalhe'],
          equals('offline'),
        );
        expect(
          mockTelemetry.recordedParams['acao_croqui']!['primeira_visita'],
          equals('true'),
        );
        expect(
          ServicoPerformance.instancia.tracesRegistradas
              .where((t) => t.nome == 'abrir_croqui')
              .length,
          equals(1),
        );

        mockTelemetry.clear();
        await tester.runAsync(() async {
          final resultado2 = await viewModel.abrirCroqui('pico_meus_croquis_1');
          final telemetriaFuture2 = resultado2.concluirTelemetriaPosNavegacao!();
          tester.binding.scheduleFrame();
          await tester.pump();
          await telemetriaFuture2;
        });
        expect(
          mockTelemetry.recordedParams['acao_croqui']!['modo_acesso'],
          equals('memoria'),
        );
        expect(
          mockTelemetry.recordedParams['acao_croqui']!['detalhe'],
          equals('offline'),
        );
        expect(File('${tempDir.path}/recent_picos.yaml').existsSync(), isTrue);
      },
    );

    testWidgets(
      'abrirCroqui propaga origemAbertura customizada (perfil_meus_croquis e login_offline) na telemetria e reporta exatamente 1 logError no Sentry quando croqui salvo falha sem duplicar exceção de desserialização',
      (tester) async {
        final mockTelemetry = TelemetriaServiceFake();
        TelemetryService.instance = mockTelemetry;
        final loggerFake = AppLoggerFake();
        AppLogger.instance = loggerFake;
        addTearDown(AppLogger.resetForTesting);

        final vmPerfil = MeusCroquisViewModel(
          datasetRepo: repositorio,
          syncService: servicoSync,
          origemAbertura: 'perfil_meus_croquis',
        );
        addTearDown(vmPerfil.dispose);

        final resultadoAusente = await tester.runAsync(
          () => vmPerfil.abrirCroqui('pico_inexistente_local'),
        );
        expect(resultadoAusente!.sucesso, isFalse);
        expect(
          resultadoAusente.status,
          equals(StatusAberturaCroqui.erroIntegridadeOffline),
        );
        expect(mockTelemetry.recordedEvents, isNot(contains('acao_croqui')));
        expect(ServicoPerformance.instancia.tracesRegistradas, isEmpty);
        expect(loggerFake.recordedErrors, hasLength(1));
        expect(loggerFake.recordedErrors.single['stackTrace'], isNotNull);

        loggerFake.recordedErrors.clear();
        final pastaCorrompida = Directory(
          '${tempDir.path}/downloads/pico_bytes_invalidos',
        )..createSync(recursive: true);
        File(
          '${pastaCorrompida.path}/compilado.binarypb',
        ).writeAsBytesSync(<int>[0xFF, 0xFF, 0xFF, 0x00]);
        final resultadoCorrompido = await tester.runAsync(
          () => vmPerfil.abrirCroqui('pico_bytes_invalidos'),
        );
        expect(
          resultadoCorrompido!.status,
          equals(StatusAberturaCroqui.erroIntegridadeOffline),
        );
        expect(loggerFake.recordedErrors, hasLength(1));

        final croquiPerfil = Croqui(
          id: 'pico_perfil_offline',
          nome: 'Pico Perfil',
          picos: [Pico(nome: 'Pico Perfil')],
        );
        await tester.runAsync(() async {
          final resPerfil = await vmPerfil.abrirCroqui(
            'pico_perfil_offline',
            croquiPrecarregado: croquiPerfil,
          );
          expect(resPerfil.sucesso, isTrue);
          final futuroTelemetriaPerfil =
              resPerfil.concluirTelemetriaPosNavegacao!();
          tester.binding.scheduleFrame();
          await tester.pump();
          await futuroTelemetriaPerfil;
        });
        expect(
          mockTelemetry.recordedParams['acao_croqui']?['origem'],
          equals('perfil_meus_croquis'),
        );
        expect(
          mockTelemetry.recordedParams['acao_croqui']?['detalhe'],
          equals('offline'),
        );

        mockTelemetry.clear();
        final vmLogin = MeusCroquisViewModel(
          datasetRepo: repositorio,
          syncService: servicoSync,
          origemAbertura: 'login_offline',
        );
        addTearDown(vmLogin.dispose);
        final croquiLogin = Croqui(
          id: 'pico_login_offline',
          nome: 'Pico Login',
          picos: [Pico(nome: 'Pico Login')],
        );
        await tester.runAsync(() async {
          final resOk = await vmLogin.abrirCroqui(
            'pico_login_offline',
            croquiPrecarregado: croquiLogin,
          );
          expect(resOk.sucesso, isTrue);
          final futuroTelemetriaLogin =
              resOk.concluirTelemetriaPosNavegacao!();
          tester.binding.scheduleFrame();
          await tester.pump();
          await futuroTelemetriaLogin;
        });
        expect(
          mockTelemetry.recordedParams['acao_croqui']?['origem'],
          equals('login_offline'),
        );
        expect(
          mockTelemetry.recordedParams['acao_croqui']?['detalhe'],
          equals('offline'),
        );

        var iniciou = false;
        final resSync = await tester.runAsync(() async {
          final res = await viewModel.sincronizarManual(
            aoIniciarVerificacao: () => iniciou = true,
          );
          await repositorio.repositorioCatalogo.fechar();
          await pumpEventQueue();
          return res;
        });
        expect(iniciou, isTrue);
        expect(resSync, isA<ResultadoSincronizacaoManual>());
      },
    );

    test(
      'cobre bordas de seleção vazia, remoção externa do dataset e alternar desmarcação individual',
      () async {
        repositorio.activeDataset.value = ConjuntoDadosCroqui(
          picosBaixados: const [
            ResumoPico(
              id: 'unico',
              nome: 'Único',
              local: 'MG',
              isDownloaded: true,
              tamanhoBytes: 1024 * 1024,
            ),
          ],
        );
        await aguardarMedicaoAssincrona();

        // Fora do modo de seleção alternarSelecaoCroqui e alternarSelecionarTodosElegiveis não fazem nada.
        viewModel.alternarSelecaoCroqui('unico');
        viewModel.alternarSelecionarTodosElegiveis();
        expect(viewModel.idsSelecionados, isEmpty);

        // excluirSelecionados sem itens selecionados retorna resultado vazio sem mutar estado.
        final vazio = await viewModel.excluirSelecionados();
        expect(vazio.quantidadeExcluida, equals(0));
        expect(vazio.quantidadeFalhas, equals(0));
        expect(vazio.bytesEfetivamenteLiberados, isNull);
        expect(vazio.bytesEfetivamenteLiberadosFormatado, isNull);

        // Alterna marcação e desmarcação individual.
        viewModel.entrarModoSelecao();
        viewModel.alternarSelecaoCroqui('unico');
        expect(viewModel.idsSelecionados, equals({'unico'}));
        viewModel.alternarSelecaoCroqui('unico');
        expect(viewModel.idsSelecionados, isEmpty);

        // Quando todos estão em download no modo de seleção, alternarSelecionarTodosElegiveis ignora.
        servicoSync.downloadingCrags.value = const <String, double>{
          'unico': 0.3,
        };
        viewModel.alternarSelecionarTodosElegiveis();
        expect(viewModel.idsSelecionados, isEmpty);

        // Quando o dataset esvazia externamente, sai automaticamente do modo de seleção.
        servicoSync.downloadingCrags.value = const <String, double>{};
        viewModel.alternarSelecaoCroqui('unico');
        repositorio.activeDataset.value = ConjuntoDadosCroqui();
        await aguardarMedicaoAssincrona();
        expect(viewModel.modoSelecaoAtivo, isFalse);
        expect(viewModel.idsSelecionados, isEmpty);
      },
    );
  });
}
