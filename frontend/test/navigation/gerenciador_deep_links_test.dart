// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/navigation/servico_navegacao_deep_link.dart';
import 'package:frontend/navigation/gerenciador_deep_links.dart';
import 'package:frontend/navigation/arvore_navegacao.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/firebase/performance_telemetria.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:app_links_platform_interface/app_links_platform_interface.dart';
import '../fakes/app_links_platform_fake.dart';
import '../fakes/app_logger_fake.dart';
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppLinksPlatformFake fakeAppLinks;
  late EditorDeCroqui editorDeCroqui;
  late DatasetRepository datasetRepo;
  late TreeNavigationController treeController;
  late DeepLinkNavigatorService navigatorService;
  late GerenciadorDeepLinks gerenciador;

  setUp(() {
    ServicoPerformance.resetarParaTestes();
    final plataformaAtual = AppLinksPlatform.instance;
    if (plataformaAtual is AppLinksPlatformFake &&
        !plataformaAtual.uriStreamController.isClosed) {
      fakeAppLinks = plataformaAtual..resetar();
    } else {
      fakeAppLinks = AppLinksPlatformFake();
      AppLinksPlatform.instance = fakeAppLinks;
    }

    editorDeCroqui = EditorDeCroqui();
    datasetRepo = DatasetRepository(editorDeCroqui: editorDeCroqui);
    treeController = TreeNavigationController();
    navigatorService = DeepLinkNavigatorService(
      datasetRepo: datasetRepo,
      treeController: treeController,
    );

    // Popula pico no repositório
    final pico = Pico()..nome = 'Pedra Grande';
    final croqui = Croqui()
      ..id = 'br_mg_igarape_pedra_grande'
      ..uid = 'pQ9mRt2Kx1Vw8L'
      ..picos.add(pico);
    datasetRepo.activeDataset.value = TopoDataset(
      picosBaixados: [
        {
          'id': 'br_mg_igarape_pedra_grande',
          'data': {'pico': pico, 'croqui': croqui},
        }
      ],
      picosDisponiveis: [],
    );

    gerenciador = GerenciadorDeepLinks(
      appLinks: AppLinks(),
      navigatorService: navigatorService,
    );
  });

  tearDown(() {
    gerenciador.dispose();
    fakeAppLinks.resetar();
    ServicoPerformance.resetarParaTestes();
  });

  test('processa link inicial no Cold Start quando disponivel e registra cold_start_deep_link', () async {
    final initialUri = Uri.parse(
      'https://aresta.cc/pQ9mRt2Kx1Vw8L',
    );
    fakeAppLinks.initialLink = initialUri;

    await gerenciador.inicializar();

    expect(treeController.currentNode, isA<PicoNode>());
    final picoNode = treeController.currentNode as PicoNode;
    expect(picoNode.cragId, equals('br_mg_igarape_pedra_grande'));
    expect(
      ServicoPerformance.instancia.tracesRegistradas
          .any((t) => t.nome == 'cold_start_deep_link'),
      isTrue,
    );
  });

  test('ignora Cold Start quando initialLink for nulo', () async {
    fakeAppLinks.initialLink = null;

    await gerenciador.inicializar();

    expect(treeController.currentNode, isA<HomeNode>());
  });

  test('processa links recebidos no Warm Start via stream e registra warm_start_deep_link', () async {
    fakeAppLinks.initialLink = null;

    await gerenciador.inicializar();
    expect(treeController.currentNode, isA<HomeNode>());

    // Dispara evento na stream
    final warmUri = Uri.parse(
      'https://aresta.cc/pQ9mRt2Kx1Vw8L',
    );
    fakeAppLinks.uriStreamController.add(warmUri);

    // Aguarda processamento assíncrono
    await Future.delayed(const Duration(milliseconds: 50));

    expect(treeController.currentNode, isA<PicoNode>());
    expect(
      ServicoPerformance.instancia.tracesRegistradas
          .any((t) => t.nome == 'warm_start_deep_link'),
      isTrue,
    );
  });

  test('ignora disparo duplicado imediato da mesma URI entre Cold Start e stream ou no Warm Start', () async {
    final uri = Uri.parse('https://aresta.cc/pQ9mRt2Kx1Vw8L');
    fakeAppLinks.initialLink = uri;

    await gerenciador.inicializar();
    expect(treeController.currentNode, isA<PicoNode>());

    // Volta para a Home para observar se o disparo duplicado da mesma URI navegaria novamente
    treeController.navigateTo(const HomeNode());
    expect(treeController.currentNode, isA<HomeNode>());

    // Emite a mesma URI imediatamente na stream (comportamento padrão do app_links no Android)
    fakeAppLinks.uriStreamController.add(uri);
    await Future.delayed(const Duration(milliseconds: 50));

    // Deve ter ignorado a duplicata imediata, permanecendo na HomeNode
    expect(treeController.currentNode, isA<HomeNode>());
  });

  test(
    'registrarLinkInicialJaProcessado evita reprocessar o mesmo link inicial no inicializar() e na stream',
    () async {
      final uri = Uri.parse('https://aresta.cc/pQ9mRt2Kx1Vw8L');
      fakeAppLinks.initialLink = uri;

      gerenciador.registrarLinkInicialJaProcessado(uri);
      await gerenciador.inicializar();

      // Permanece em HomeNode porque o link inicial já havia sido processado durante o Cold Start
      expect(treeController.currentNode, isA<HomeNode>());

      // Se a stream emitir o mesmo link logo em seguida, também deve ser ignorado
      fakeAppLinks.uriStreamController.add(uri);
      await Future.delayed(const Duration(milliseconds: 50));
      expect(treeController.currentNode, isA<HomeNode>());
    },
  );

  test(
    'registrarLinkInicialJaProcessado mantém deduplicação do getInitialLink mesmo após expirar a janela de 2 segundos',
    () async {
      final uri = Uri.parse('https://aresta.cc/pQ9mRt2Kx1Vw8L');
      fakeAppLinks.initialLink = uri;

      gerenciador.registrarLinkInicialJaProcessado(uri);
      await Future<void>.delayed(const Duration(milliseconds: 2150));
      await gerenciador.inicializar();

      // getInitialLink() não deve ser reprocessado mesmo após > 2s (ex: splash ou modal demorado)
      expect(treeController.currentNode, isA<HomeNode>());

      // Mas um novo toque explícito do usuário via uriLinkStream após 2s continua funcionando normalmente
      fakeAppLinks.uriStreamController.add(uri);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(treeController.currentNode, isA<PicoNode>());
    },
  );

  test(
    'registra no AppLogger erros em getInitialLink, na stream de warm start e ao criar a stream',
    () async {
      final loggerFake = AppLoggerFake();
      AppLogger.instance = loggerFake;

      // 1. Erro em getInitialLink e erro síncrono ao assinar uriLinkStream
      // Escuta e fecha o controlador anterior para acionar onSourceDone e zerar cache do singleton AppLinks()
      final fakeAnterior = fakeAppLinks;
      final subLimpeza = AppLinks().uriLinkStream.listen((_) {});
      await fakeAnterior.uriStreamController.close();
      await Future<void>.delayed(Duration.zero);
      await subLimpeza.cancel();
      final fakeComErro = AppLinksPlatformFake()
        ..erroLinkInicial = StateError('falha_cold_start')
        ..erroAoObterStream = StateError('falha_criar_stream');
      AppLinksPlatform.instance = fakeComErro;
      addTearDown(fakeComErro.dispose);

      await gerenciador.inicializar();

      expect(
        loggerFake.recordedErrors.map((e) => e['contextMessage']),
        containsAll([
          '[DeepLinks] Falha ao processar link inicial de Cold Start',
          '[DeepLinks] Falha ao inicializar stream de deep links',
        ]),
      );

      // 2. Erro emitido assincronamente na uriLinkStream
      fakeComErro.resetar();
      loggerFake.recordedErrors.clear();
      await gerenciador.inicializar();
      fakeComErro.uriStreamController.addError(
        StateError('falha_stream_warm'),
        StackTrace.current,
      );
      await Future<void>.delayed(Duration.zero);

      expect(
        loggerFake.recordedErrors.map((e) => e['contextMessage']),
        contains('[DeepLinks] Erro na stream de escuta de deep links'),
      );

      // Restaura plataforma limpa e reseta cache do singleton AppLinks() para o próximo teste
      final subReset = AppLinks().uriLinkStream.listen((_) {});
      await fakeComErro.uriStreamController.close();
      await Future<void>.delayed(Duration.zero);
      await subReset.cancel();
      final novoFake = AppLinksPlatformFake();
      AppLinksPlatform.instance = novoFake;
      fakeAppLinks = novoFake;
    },
  );

  testWidgets(
    'processa Cold Start e Warm Start sem contexto visual quando o BuildContext fornecido já foi desmontado',
    (tester) async {
      late BuildContext contextoDesmontado;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (ctx) {
              contextoDesmontado = ctx;
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      // Desmonta o widget para tornar contextoDesmontado.mounted == false
      await tester.pumpWidget(const SizedBox.shrink());
      expect(contextoDesmontado.mounted, isFalse);

      final uriCold = Uri.parse('https://aresta.cc/pQ9mRt2Kx1Vw8L');
      fakeAppLinks.initialLink = uriCold;
      await gerenciador.inicializar(context: contextoDesmontado);
      expect(treeController.currentNode, isA<PicoNode>());

      treeController.navigateTo(const HomeNode());
      final uriWarm = Uri.parse('https://aresta.cc/s/pQ9mRt2Kx1Vw8L');
      fakeAppLinks.uriStreamController.add(uriWarm);
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      expect(treeController.currentNode, isA<PicoNode>());
    },
  );
}

