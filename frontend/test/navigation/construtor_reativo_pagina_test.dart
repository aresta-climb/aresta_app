// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/navigation/construtor_reativo_pagina.dart';
import 'package:frontend/utils/consulta_dataset.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/main.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/navigation/arvore_navegacao.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class _MockPathProviderPlatform extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  final String tempPath;
  _MockPathProviderPlatform(this.tempPath);

  @override
  Future<String?> getApplicationDocumentsPath() async => tempPath;
  @override
  Future<String?> getApplicationSupportPath() async => tempPath;
  @override
  Future<String?> getLibraryPath() async => tempPath;
  @override
  Future<String?> getTemporaryPath() async => '$tempPath/temp_cache';
}

// Mock observer para testar se AppNav.back() foi chamado
class MockNavigatorObserver extends NavigatorObserver {
  bool hasPopped = false;

  @override
  void didPop(Route route, Route? previousRoute) {
    hasPopped = true;
    super.didPop(route, previousRoute);
  }
}

class _RepoLazyFalha extends DatasetRepository {
  _RepoLazyFalha({required super.editorDeCroqui});

  @override
  Future<Croqui?> getCroqui(
    String id, {
    bool indiceJaSincronizado = false,
  }) async => null;
}

class _RepoLazyContador extends DatasetRepository {
  int chamadasGetCroqui = 0;
  final Completer<Croqui?> completer = Completer<Croqui?>();

  _RepoLazyContador({required super.editorDeCroqui});

  @override
  Future<Croqui?> getCroqui(
    String id, {
    bool indiceJaSincronizado = false,
  }) {
    chamadasGetCroqui++;
    return completer.future;
  }
}

void main() {
  group('PageListenableBuilder Hot-Reload Tests', () {
    late DatasetRepository repo;
    late EditorDeCroqui editor;
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('page_listenable_test_');
      PathProviderPlatform.instance = _MockPathProviderPlatform(tempDir.path);
      editor = EditorDeCroqui();
      repo = DatasetRepository(editorDeCroqui: editor);
    });

    tearDown(() async {
      try {
        if (tempDir.existsSync()) {
          await tempDir.delete(recursive: true);
        }
      } catch (_) {}
    });

    testWidgets(
      'Deve injetar o Pico na UI e recarregar quando o dataset mudar',
      (WidgetTester tester) async {
        final picoV1 = Pico()..nome = 'Pico Versão 1';
        final picoV2 = Pico()..nome = 'Pico Versão 2';
        final croqui = Croqui();

        repo.activeDataset.value = ConjuntoDadosCroqui(
          picosBaixados: [
            {
              'id': 'pico_1',
              'data': {'pico': picoV1, 'croqui': croqui},
            },
          ],
          picosDisponiveis: [],
        );

        await tester.pumpWidget(
          MaterialApp(
            home: PageListenableBuilder(
              datasetRepo: repo,
              cragId: 'pico_1',
              builder: (context, pico, croqui, setor, grupo, escalada) {
                return Text(pico.nome);
              },
            ),
          ),
        );

        await tester.pump();

        // Verifica se a Versão 1 foi renderizada
        expect(find.text('Pico Versão 1'), findsOneWidget);
        expect(find.text('Pico Versão 2'), findsNothing);

        // Simula um Hot-Reload (Novo download do _checkForUpdates)
        repo.activeDataset.value = ConjuntoDadosCroqui(
          picosBaixados: [
            {
              'id': 'pico_1',
              'data': {'pico': picoV2, 'croqui': croqui},
            },
          ],
          picosDisponiveis: [],
        );

        await tester.pump();

        // Verifica se a UI se atualizou sozinha para a Versão 2
        expect(find.text('Pico Versão 1'), findsNothing);
        expect(find.text('Pico Versão 2'), findsOneWidget);
      },
    );

    testWidgets(
      'Deve executar AppNav.back() se o Setor for deletado do Dataset',
      (WidgetTester tester) async {
        final mockObserver = MockNavigatorObserver();

        final setorV1 = Setor()..nome = 'Setor de Teste';
        final arquivoSetor = ArquivoSetor()..conteudo = setorV1;

        final picoV1 = Pico()..nome = 'Pico V1';
        picoV1.setoresOuGrupos.add(SetorOuGrupo()..setor = arquivoSetor);

        final croqui = Croqui();

        repo.activeDataset.value = ConjuntoDadosCroqui(
          picosBaixados: [
            {
              'id': 'pico_1',
              'data': {'pico': picoV1, 'croqui': croqui},
            },
          ],
          picosDisponiveis: [],
        );

        await tester.pumpWidget(
          MaterialApp(
            navigatorObservers: [mockObserver],
            home: Builder(
              builder: (context) {
                return Scaffold(
                  body: ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => PageListenableBuilder(
                            datasetRepo: repo,
                            cragId: 'pico_1',
                            setorNome: 'Setor de Teste',
                            builder:
                                (
                                  context,
                                  pico,
                                  croqui,
                                  setor,
                                  grupo,
                                  escalada,
                                ) {
                                  return Scaffold(
                                    body: Text('View do ${setor?.nome}'),
                                  );
                                },
                          ),
                        ),
                      );
                    },
                    child: const Text('Go'),
                  ),
                );
              },
            ),
          ),
        );

        // Entra na tela
        await tester.tap(find.text('Go'));
        await tester.pumpAndSettle();

        // Verifica que o Setor de Teste carregou
        expect(find.text('View do Setor de Teste'), findsOneWidget);
        expect(mockObserver.hasPopped, isFalse);

        // Hot-Reload: Um novo Pico entra, mas o "Setor de Teste" foi deletado no servidor!
        final picoV2 = Pico()..nome = 'Pico V2 Sem Setores';
        repo.activeDataset.value = ConjuntoDadosCroqui(
          picosBaixados: [
            {
              'id': 'pico_1',
              'data': {'pico': picoV2, 'croqui': croqui},
            },
          ],
          picosDisponiveis: [],
        );

        // Pump para processar o builder
        await tester.pump();

        // O PageListenableBuilder deve agendar um pop
        await tester.pumpAndSettle();

        // Verifica se ele fez pop de volta para a primeira tela
        expect(mockObserver.hasPopped, isTrue);
        expect(find.text('Go'), findsOneWidget);
      },
    );

    testWidgets('Deve encontrar Setor aninhado dentro de um Grupo', (
      WidgetTester tester,
    ) async {
      final mockObserver = MockNavigatorObserver();

      final subSetor = Setor()..nome = 'Sub-setor Teste';
      final arquivoSubSetor = ArquivoSetor()..conteudo = subSetor;

      final grupo = Grupo()..nome = 'Grupo Teste';
      grupo.setores.add(arquivoSubSetor);

      final arquivoGrupo = ArquivoGrupo()..conteudo = grupo;

      final pico = Pico()..nome = 'Pico Teste';
      pico.setoresOuGrupos.add(SetorOuGrupo()..grupo = arquivoGrupo);

      final croqui = Croqui();

      repo.activeDataset.value = ConjuntoDadosCroqui(
        picosBaixados: [
          {
            'id': 'pico_1',
            'data': {'pico': pico, 'croqui': croqui},
          },
        ],
        picosDisponiveis: [],
      );

      await tester.pumpWidget(
        MaterialApp(
          navigatorObservers: [mockObserver],
          home: Builder(
            builder: (context) {
              return Scaffold(
                body: ElevatedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => PageListenableBuilder(
                          datasetRepo: repo,
                          cragId: 'pico_1',
                          setorNome: 'Sub-setor Teste',
                          builder:
                              (context, pico, croqui, setor, grupo, escalada) {
                                return Scaffold(
                                  body: Text('View do ${setor?.nome}'),
                                );
                              },
                        ),
                      ),
                    );
                  },
                  child: const Text('Go'),
                ),
              );
            },
          ),
        ),
      );

      // Entra na tela
      await tester.tap(find.text('Go'));
      await tester.pumpAndSettle();

      // Verifica que o Sub-setor de Teste carregou e não fez pop
      expect(find.text('View do Sub-setor Teste'), findsOneWidget);
      expect(mockObserver.hasPopped, isFalse);
    });
    testWidgets(
      'Deve atualizar a UI de forma transparente e contínua sem popup bloqueante',
      (WidgetTester tester) async {
        final picoV1 = Pico()..nome = 'Pico Teste';
        final croqui = Croqui();

        repo.activeDataset.value = ConjuntoDadosCroqui(
          picosBaixados: [
            {
              'id': 'pico_1',
              'data': {'pico': picoV1, 'croqui': croqui},
              'isDownloaded': true,
            },
          ],
          picosDisponiveis: [],
        );

        final syncService = SyncService(datasetRepository: repo);

        await tester.pumpWidget(
          MaterialApp(
            home: TreeNavigationWrapper(
              datasetRepo: repo,
              syncService: syncService,
            ),
          ),
        );

        await tester.pump(const Duration(milliseconds: 500));

        final wrapperState =
            tester.state<State<TreeNavigationWrapper>>(
                  find.byType(TreeNavigationWrapper),
                )
                as dynamic;
        final treeController = wrapperState.treeController;

        treeController.navigateTo(
          PicoNode(cragId: 'pico_1', parent: const HomeNode()),
        );
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.text('PICO TESTE'), findsOneWidget);
        expect(find.text('Croqui Atualizado'), findsNothing);

        // Simula atualização no dataset
        final picoV2 = Pico()..nome = 'Pico Teste Atualizado';
        repo.activeDataset.value = ConjuntoDadosCroqui(
          picosBaixados: [
            {
              'id': 'pico_1',
              'data': {'pico': picoV2, 'croqui': croqui},
              'isDownloaded': true,
            },
          ],
          picosDisponiveis: [],
        );
        await tester.pump(const Duration(milliseconds: 500));

        // A UI atualiza automaticamente sem popup bloqueante
        expect(find.text('PICO TESTE ATUALIZADO'), findsOneWidget);
        expect(find.text('Croqui Atualizado'), findsNothing);
      },
    );

    testWidgets(
      'Deve injetar o Pico da sessão online na UI e recarregar quando a sessão online for atualizada',
      (WidgetTester tester) async {
        final picoV1 = Pico()..nome = 'Pico Online V1';
        final croquiV1 = Croqui()..id = 'pico_online_1';
        croquiV1.picos.add(picoV1);

        repo.gerenciadorSessaoOnline.registrarCroquiOnline('pico_online_1', croquiV1);
        repo.activeDataset.value = ConjuntoDadosCroqui(
          picosBaixados: [],
          picosDisponiveis: [
            {'id': 'pico_online_1', 'nome': 'Pico Online V1'},
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            home: PageListenableBuilder(
              datasetRepo: repo,
              cragId: 'pico_online_1',
              builder: (context, pico, croqui, setor, grupo, escalada) {
                return Text(pico.nome);
              },
            ),
          ),
        );

        await tester.pump();

        expect(find.text('Pico Online V1'), findsOneWidget);
        expect(find.text('Pico Online V2'), findsNothing);

        // Atualiza a sessão online com V2 e aciona notificação
        final picoV2 = Pico()..nome = 'Pico Online V2';
        final croquiV2 = Croqui()..id = 'pico_online_1';
        croquiV2.picos.add(picoV2);

        repo.gerenciadorSessaoOnline.registrarCroquiOnline('pico_online_1', croquiV2);
        repo.notificarAtualizacaoSessaoOnline('pico_online_1');

        await tester.pump();

        expect(find.text('Pico Online V1'), findsNothing);
        expect(find.text('Pico Online V2'), findsOneWidget);
      },
    );

    testWidgets(
      'Deve resolver o Pico a partir de croquisBaixados quando downloadedPicos não tiver o pico',
      (WidgetTester tester) async {
        final pico = Pico()..nome = 'Pico de Croquis Baixados';
        final croqui = Croqui()
          ..id = 'pico_croqui_baixado'
          ..nome = 'Croqui Baixado';
        croqui.picos.add(pico);

        repo.activeDataset.value = ConjuntoDadosCroqui(
          croquisBaixados: [croqui],
          picosBaixados: [],
          picosDisponiveis: [],
        );

        await tester.pumpWidget(
          MaterialApp(
            home: PageListenableBuilder(
              datasetRepo: repo,
              cragId: 'pico_croqui_baixado',
              builder: (context, pico, croqui, setor, grupo, escalada) {
                return Text(pico.nome);
              },
            ),
          ),
        );

        await tester.pump();

        expect(find.text('Pico de Croquis Baixados'), findsOneWidget);
      },
    );

    testWidgets(
      'Deve fornecer DatasetResolver compartilhado do Pico e Croqui via PageListenableBuilder.resolverOf',
      (WidgetTester tester) async {
        final pagina = PaginaTexto()
          ..uid = 'pg_apoie_1'
          ..titulo = 'Apoie';
        final croqui = Croqui()
          ..id = 'pico_compartilhado'
          ..paginas = PaginasCroqui(
            comunidade: SecaoPaginas(subpaginas: [pagina]),
          );
        final pico = Pico()..nome = 'Pico Compartilhado';
        croqui.picos.add(pico);

        repo.activeDataset.value = ConjuntoDadosCroqui(
          picosBaixados: [
            {
              'id': 'pico_compartilhado',
              'data': {'pico': pico, 'croqui': croqui},
            },
          ],
          picosDisponiveis: [],
        );

        DatasetResolver? resolverDoContexto;

        await tester.pumpWidget(
          MaterialApp(
            home: PageListenableBuilder(
              datasetRepo: repo,
              cragId: 'pico_compartilhado',
              builder: (context, p, c, setor, grupo, escalada) {
                resolverDoContexto = PageListenableBuilder.resolverOf(context);
                return Text(p.nome);
              },
            ),
          ),
        );

        await tester.pump();

        expect(resolverDoContexto, isNotNull);
        expect(identical(resolverDoContexto, DatasetResolver(pico: pico)), isTrue);
        expect(resolverDoContexto!.obterPorUid('pg_apoie_1')?.pagina?.titulo, equals('Apoie'));
      },
    );

    testWidgets(
      'Deve carregar croqui sob demanda do disco quando o pico consta como baixado sem Croqui em memória',
      (WidgetTester tester) async {
        final mockObserver = MockNavigatorObserver();
        const picoId = 'pico_lazy_offline';

        final downloadsPath = editor.downloadsPath(tempDir.path);
        final picoDir = Directory('$downloadsPath/$picoId')
          ..createSync(recursive: true);
        final croquiDisco = Croqui(
          id: picoId,
          nome: 'Croqui Lazy Disco',
          picos: [Pico(nome: 'Pico Lazy Carregado')],
        );
        File('${picoDir.path}/compilado.binarypb')
            .writeAsBytesSync(croquiDisco.writeToBuffer());

        repo.activeDataset.value = ConjuntoDadosCroqui(
          picosDisponiveis: [
            const ResumoPico(
              id: picoId,
              nome: 'Pico Lazy Resumo',
              local: 'MG',
              isDownloaded: true,
            ),
          ],
          picosBaixados: [
            const ResumoPico(
              id: picoId,
              nome: 'Pico Lazy Resumo',
              local: 'MG',
              isDownloaded: true,
            ),
          ],
          croquisBaixados: const [],
        );

        await tester.runAsync(() async {
          await tester.pumpWidget(
            MaterialApp(
              navigatorObservers: [mockObserver],
              home: PageListenableBuilder(
                datasetRepo: repo,
                cragId: picoId,
                builder: (context, pico, croqui, setor, grupo, escalada) {
                  return Scaffold(body: Text(pico.nome));
                },
              ),
            ),
          );
          await Future<void>.delayed(const Duration(milliseconds: 50));
        });
        await tester.pump();

        expect(mockObserver.hasPopped, isFalse);
        expect(find.text('Pico Lazy Carregado'), findsOneWidget);
      },
    );

    testWidgets(
      'Não deve desempilhar (pop) da tela ao concluir download para modo offline',
      (WidgetTester tester) async {
        final mockObserver = MockNavigatorObserver();
        const picoId = 'pico_lapinha';

        final picoOnline = Pico()..nome = 'Gruta da Lapinha';
        final croquiOnline = Croqui()
          ..id = picoId
          ..nome = 'Croqui Lapinha';
        croquiOnline.picos.add(picoOnline);

        // Configura o croqui na sessão online ativa
        repo.gerenciadorSessaoOnline.registrarCroquiOnline(picoId, croquiOnline);

        repo.activeDataset.value = ConjuntoDadosCroqui(
          croquisBaixados: [],
          picosBaixados: [],
          picosDisponiveis: [],
        );

        await tester.pumpWidget(
          MaterialApp(
            navigatorObservers: [mockObserver],
            home: Builder(
              builder: (context) {
                return Scaffold(
                  body: ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => PageListenableBuilder(
                            datasetRepo: repo,
                            cragId: picoId,
                            builder: (context, pico, croqui, setor, grupo, escalada) {
                              return Scaffold(
                                body: Text(pico.nome),
                              );
                            },
                          ),
                        ),
                      );
                    },
                    child: const Text('Abrir Pico'),
                  ),
                );
              },
            ),
          ),
        );

        // Abre a tela do pico
        await tester.tap(find.text('Abrir Pico'));
        await tester.pumpAndSettle();

        expect(find.text('Gruta da Lapinha'), findsOneWidget);
        expect(mockObserver.hasPopped, isFalse);

        // Simula a conclusão do download do croqui offline
        await tester.runAsync(() async {
          await repo.updateDatasetAfterDownload(picoId);
        });
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        // O usuário NÃO deve ser desempilhado nem jogado para fora da tela
        expect(mockObserver.hasPopped, isFalse);
        expect(find.text('Gruta da Lapinha'), findsOneWidget);
      },
    );

    testWidgets(
      'Deve executar AppNav.back() quando o lazy loading de um croqui marcado como baixado retorna nulo',
      (WidgetTester tester) async {
        final mockObserver = MockNavigatorObserver();
        final repoFalho = _RepoLazyFalha(editorDeCroqui: editor);
        repoFalho.activeDataset.value = TopoDataset(
          picosDisponiveis: [],
          picosBaixados: [
            const ResumoPico(
              id: 'lazy_nulo',
              nome: 'Lazy Nulo',
              local: 'MG',
              isDownloaded: true,
            ),
          ],
          croquisBaixados: [],
        );

        await tester.pumpWidget(
          MaterialApp(
            navigatorObservers: [mockObserver],
            home: Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PageListenableBuilder(
                          datasetRepo: repoFalho,
                          cragId: 'lazy_nulo',
                          builder: (_, pico, _, _, _, _) =>
                              Scaffold(body: Text(pico.nome)),
                        ),
                      ),
                    );
                  },
                  child: const Text('Abrir Lazy'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Abrir Lazy'));
        await tester.pump();
        await tester.pump();
        await tester.pumpAndSettle();

        expect(mockObserver.hasPopped, isTrue);
      },
    );

    testWidgets(
      'deduplica chamadas concorrentes pós-frame de getCroqui para o mesmo cragId e poda cirurgicamente apenas o nó inválido preservando SettingsNode no topo',
      (WidgetTester tester) async {
        // 1. Três PageListenableBuilders da mesma linhagem montando juntos disparam getCroqui apenas 1 vez
        final repoContador = _RepoLazyContador(editorDeCroqui: editor);
        repoContador.activeDataset.value = TopoDataset(
          picosDisponiveis: const [],
          picosBaixados: const [
            ResumoPico(
              id: 'crag_dedup',
              nome: 'Crag Dedup',
              local: 'MG',
              isDownloaded: true,
            ),
          ],
          croquisBaixados: const [],
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Column(
              children: [
                Expanded(
                  child: PageListenableBuilder(
                    datasetRepo: repoContador,
                    cragId: 'crag_dedup',
                    builder: (_, p, _, _, _, _) => Text('P:${p.nome}'),
                  ),
                ),
                Expanded(
                  child: PageListenableBuilder(
                    datasetRepo: repoContador,
                    cragId: 'crag_dedup',
                    setorNome: 'Setor A',
                    builder: (_, _, _, s, _, _) => Text('S:${s?.nome}'),
                  ),
                ),
                Expanded(
                  child: PageListenableBuilder(
                    datasetRepo: repoContador,
                    cragId: 'crag_dedup',
                    setorNome: 'Setor A',
                    escaladaNome: 'Via A',
                    builder: (_, _, _, _, _, e) => Text('V:${e?.nome}'),
                  ),
                ),
              ],
            ),
          ),
        );
        await tester.pump();

        expect(repoContador.chamadasGetCroqui, equals(1));

        final croquiResolvido = Croqui(
          id: 'crag_dedup',
          picos: [
            Pico(
              nome: 'Pico Dedup',
              setoresOuGrupos: [
                SetorOuGrupo(
                  setor: ArquivoSetor(
                    conteudo: Setor(
                      nome: 'Setor A',
                      escaladas: [
                        Escalada(viaEsportiva: ViaEsportiva(nome: 'Via A')),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
        repoContador.completer.complete(croquiResolvido);
        repoContador.activeDataset.value = TopoDataset(
          picosDisponiveis: const [],
          picosBaixados: [
            ResumoPico(
              id: 'crag_dedup',
              nome: 'Pico Dedup',
              local: 'MG',
              isDownloaded: true,
              pico: croquiResolvido.picos.first,
              croqui: croquiResolvido,
            ),
          ],
          croquisBaixados: [croquiResolvido],
        );
        await tester.pump();

        expect(find.text('P:Pico Dedup'), findsOneWidget);
        expect(find.text('S:Setor A'), findsOneWidget);
        expect(find.text('V:Via A'), findsOneWidget);

        // 2. Poda cirúrgica na árvore: Home -> Pico -> Setor Removido -> SettingsNode
        // Quando Setor Removido desaparece em segundo plano, SettingsNode no topo é preservado e reancorado em PicoNode!
        final sync = SyncService(datasetRepository: repo);
        final picoComSetor = Pico(
          nome: 'Pico Base',
          setoresOuGrupos: [
            SetorOuGrupo(
              setor: ArquivoSetor(conteudo: Setor(nome: 'Setor Efemero')),
            ),
          ],
        );
        final croquiBase = Croqui(id: 'pico_poda', picos: [picoComSetor]);
        repo.activeDataset.value = TopoDataset(
          picosDisponiveis: const [],
          picosBaixados: [
            ResumoPico(
              id: 'pico_poda',
              nome: 'Pico Base',
              local: 'MG',
              isDownloaded: true,
              pico: picoComSetor,
              croqui: croquiBase,
            ),
          ],
          croquisBaixados: [croquiBase],
        );

        const noPico = PicoNode(cragId: 'pico_poda', parent: HomeNode());
        const noSetor = SetorNode(
          cragId: 'pico_poda',
          setorNome: 'Setor Efemero',
          parent: noPico,
        );
        const noSettings = SettingsNode(noSetor);
        final tree = TreeNavigationController(
          estadoInicial: const ArvoreNavegacao(noAtual: noSettings),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: construirTemaEscuro(),
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: repo,
              syncService: sync,
              treeController: tree,
            ),
          ),
        );
        await tester.pump();

        expect(tree.currentNode, isA<SettingsNode>());

        // Remove 'Setor Efemero' do Pico enquanto o usuário está em SettingsNode
        final picoSemSetor = Pico(nome: 'Pico Base');
        final croquiSemSetor = Croqui(id: 'pico_poda', picos: [picoSemSetor]);
        repo.activeDataset.value = TopoDataset(
          picosDisponiveis: const [],
          picosBaixados: [
            ResumoPico(
              id: 'pico_poda',
              nome: 'Pico Base',
              local: 'MG',
              isDownloaded: true,
              pico: picoSemSetor,
              croqui: croquiSemSetor,
            ),
          ],
          croquisBaixados: [croquiSemSetor],
        );
        await tester.pump();
        await tester.pump();

        // SettingsNode continua no topo, mas agora ancorado diretamente em PicoNode!
        expect(tree.currentNode, isA<SettingsNode>());
        expect(tree.currentNode.parent, isA<PicoNode>());
      },
    );
  });
}

