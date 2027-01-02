// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/openapi/generated/dart/catalogo.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/aresta_api/proto/generated/indice.pb.dart';
import 'package:frontend/data/modelos/cadena.dart';
import 'package:frontend/data/modelos/interacao_via.dart';
import 'package:frontend/data/modelos/tipo_ascensao.dart';
import 'package:frontend/data/modelos/tipo_escalada.dart';
import 'package:frontend/main.dart';
import 'package:frontend/navigation/arvore_navegacao.dart';
import 'package:frontend/pages/caderneta.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/http/cliente_http_aresta.dart';
import 'package:frontend/services/http/sync_rede.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/view/view_models/perfil_view_model.dart';
import 'package:frontend/widgets/bottom_sheets/modal_croqui_sem_conexao.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:frontend/aresta_api/proto/generated/dinamico.pb.dart';
import '../fakes/cliente_http_fake.dart';
import '../fakes/app_logger_fake.dart';
import '../fakes/fabrica_servicos_reais_teste.dart';
import '../fakes/path_provider_platform_fake.dart';
import '../fakes/servico_compartilhamento_fake.dart';
import 'dart:convert';
import 'package:frontend/services/compartilhamento/servico_compartilhamento.dart';
import 'package:frontend/services/firebase/app_logger.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  Future<void> drenarTurnosIo(
    WidgetTester tester, {
    bool Function()? ateQue,
    int maxTurnos = 60,
  }) async {
    for (var i = 0; i < maxTurnos; i++) {
      await tester.runAsync(() {
        final turno = Completer<void>();
        Timer.run(turno.complete);
        return turno.future;
      });
      await tester.pump(const Duration(milliseconds: 10));
      if (ateQue != null && ateQue()) return;
    }
  }

  late RepositorioCadernetaLocal repositorio;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    repositorio = RepositorioCadernetaLocal(preferencias: prefs);
    await repositorio.inicializar();
  });

  Widget criarCadernetaWidget({PerfilViewModel? viewModel}) {
    final vm =
        viewModel ??
        PerfilViewModel(
          repositorio: repositorio,
          obterGrauDaVia: (uid) => uid == 'via-1' ? '7a' : 'V4',
          obterNomeDaVia: (uid) =>
              uid == 'via-1' ? 'Fenda do Crepúsculo' : 'Bloco Lunar',
        );

    return MaterialApp(
      theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
      home: CadernetaPage(viewModel: vm),
    );
  }

  group('CadernetaPage', () {
    testWidgets('renderiza pirâmide de graus e estado vazio quando não há cadenas', (tester) async {
      await tester.pumpWidget(criarCadernetaWidget());
      await tester.pumpAndSettle();

      expect(find.text('MINHA CADERNETA'), findsOneWidget);
      expect(find.text('Total de Cadenas'), findsOneWidget);
      expect(find.text('Taxa À Vista/Flash'), findsOneWidget);
      expect(find.text('Maior Grau (Vias)'), findsOneWidget);
      expect(find.text('Maior Grau (Boulders)'), findsOneWidget);
      expect(find.text('Pirâmide de Graduação'), findsOneWidget);
      expect(
        find.text('Nenhuma ascensão registrada nesta modalidade.'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Nenhuma ascensão registrada ainda'),
        findsOneWidget,
      );
    });

    testWidgets('renderiza histórico com cadenas e permite cancelar ou confirmar exclusão', (tester) async {
      final c1 = Cadena.criar(
        escaladaUid: 'via-1',
        dataAscensao: DateTime(2026, 9, 20),
        tipoAscensao: TipoAscensao.flash,
        tipoEscalada: TipoEscalada.guiado,
        notasPrivadas: 'Super suave',
      );
      final c2 = Cadena.criar(
        escaladaUid: 'via-2',
        dataAscensao: DateTime(2026, 9, 15),
        tipoAscensao: TipoAscensao.tentativa,
        tipoEscalada: TipoEscalada.boulder,
      );

      await repositorio.salvarCadena(c1);
      await repositorio.salvarCadena(c2);

      await tester.pumpWidget(criarCadernetaWidget());
      await tester.pumpAndSettle();

      expect(find.text('Fenda do Crepúsculo'), findsOneWidget);
      expect(find.text('Flash'), findsOneWidget);
      expect(find.text('Tentativa'), findsOneWidget);
      expect(find.text('“Super suave”'), findsOneWidget);

      final btnExcluir = find.byKey(Key('btn_excluir_cadena_${c1.id}'));
      await tester.ensureVisible(btnExcluir);

      // Toca para excluir e cancela
      await tester.tap(btnExcluir);
      await tester.pumpAndSettle();
      expect(find.text('Excluir Ascensão?'), findsOneWidget);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(find.text('Excluir Ascensão?'), findsNothing);
      expect(find.text('Fenda do Crepúsculo'), findsOneWidget);

      // Toca novamente e confirma
      await tester.tap(btnExcluir);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('btn_confirmar_exclusao')));
      await tester.pumpAndSettle();

      expect(find.text('Fenda do Crepúsculo'), findsNothing);
      expect(repositorio.cadenasNotifier.value.length, 1);
    });

    testWidgets('permite editar uma ascensão existente pelo histórico e exibe snackbar de confirmação', (tester) async {
      final c1 = Cadena(
        id: 'cadena-edicao-1',
        escaladaUid: 'via-1',
        dataAscensao: DateTime(2026, 9, 20),
        tipoAscensao: TipoAscensao.tentativa,
        tipoEscalada: TipoEscalada.guiado,
        tentativas: 2,
        notasPrivadas: 'Faltou força no crux',
      );
      await repositorio.salvarCadena(c1);

      await tester.pumpWidget(criarCadernetaWidget());
      await tester.pumpAndSettle();

      final btnEditar = find.byKey(const Key('btn_editar_cadena_cadena-edicao-1'));
      await tester.ensureVisible(btnEditar);
      await tester.tap(btnEditar);
      await tester.pumpAndSettle();

      expect(find.text('Editar Ascensão'), findsOneWidget);
      expect(find.text('Fenda do Crepúsculo'), findsWidgets);

      await tester.tap(find.text('Trabalhado'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('campo_notas_privadas')),
        'Encadenada com beta novo!',
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('btn_salvar_cadena')));
      await tester.pumpAndSettle();

      expect(find.text('Ascensão atualizada na caderneta!'), findsOneWidget);
      expect(find.text('“Encadenada com beta novo!”'), findsOneWidget);
      expect(repositorio.cadenasNotifier.value.first.tipoAscensao, TipoAscensao.trabalhado);
    });

    testWidgets(
      'fechar modal de edição de ascensão enquanto teclado recolhe na animação de saída não usa ViewModel descartado',
      (tester) async {
        addTearDown(tester.view.resetViewInsets);
        final c1 = Cadena(
          id: 'cadena-edicao-saida',
          escaladaUid: 'via-1',
          dataAscensao: DateTime(2026, 9, 20),
          tipoAscensao: TipoAscensao.tentativa,
          tipoEscalada: TipoEscalada.guiado,
        );
        await repositorio.salvarCadena(c1);

        await tester.pumpWidget(criarCadernetaWidget());
        await tester.pumpAndSettle();

        final btnEditar = find.byKey(
          const Key('btn_editar_cadena_cadena-edicao-saida'),
        );
        await tester.ensureVisible(btnEditar);
        await tester.tap(btnEditar);
        await tester.pumpAndSettle();

        tester.view.viewInsets = const FakeViewPadding(bottom: 280);
        await tester.pump();

        Navigator.of(
          tester.element(find.text('Editar Ascensão')),
        ).pop();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        // Simula o teclado recolhendo enquanto o BottomSheet ainda anima a saída
        tester.view.viewInsets = FakeViewPadding.zero;
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Editar Ascensão'), findsNothing);
      },
    );

    testWidgets('delega ações de edição, exclusão e toque na via para callbacks customizados do PerfilViewModel', (tester) async {
      final c1 = Cadena(
        id: 'cadena-cb-1',
        escaladaUid: 'via-1',
        dataAscensao: DateTime(2026, 9, 20),
        tipoAscensao: TipoAscensao.flash,
        tipoEscalada: TipoEscalada.guiado,
      );
      await repositorio.salvarCadena(c1);

      Cadena? editada;
      Cadena? excluida;
      Cadena? tocada;

      final vm = PerfilViewModel(
        repositorio: repositorio,
        obterNomeDaVia: (_) => 'Fenda do Crepúsculo',
        obterGrauDaVia: (_) => '7a',
        aoEditarCadena: (c) => editada = c,
        aoExcluirCadena: (c) => excluida = c,
        aoTocarVia: (c) => tocada = c,
      );

      await tester.pumpWidget(criarCadernetaWidget(viewModel: vm));
      await tester.pumpAndSettle();

      final itemCb = find.byKey(
        const Key('item_historico_cadena_cadena-cb-1'),
      );
      await tester.ensureVisible(itemCb);
      await tester.pumpAndSettle();
      await tester.tap(itemCb);
      await tester.pump();
      expect(tocada, equals(c1));

      await tester.tap(find.byKey(const Key('btn_editar_cadena_cadena-cb-1')));
      await tester.pump();
      expect(editada, equals(c1));

      await tester.tap(find.byKey(const Key('btn_excluir_cadena_cadena-cb-1')));
      await tester.pump();
      expect(excluida, equals(c1));
    });

    testWidgets('tocar em item do histórico navega para a ViaPage (local ou online), abre ModalCroquiSemConexao quando offline e exibe snackbar adequado para erro', (tester) async {
      final dirTemp = await tester.runAsync(
        () => Directory.systemTemp.createTemp('caderneta_uid_nav_'),
      );
      addTearDown(() async {
        if (dirTemp!.existsSync()) {
          await dirTemp.delete(recursive: true);
        }
      });
      PathProviderPlatform.instance = PathProviderPlatformFake(
        dirTemp!.path,
        caminhoTemporario: '${dirTemp.path}/temp',
      );

      final cEncontrada = Cadena(
        id: 'cadena-nav-ok',
        escaladaUid: 'uidViaEncontrada',
        dataAscensao: DateTime(2026, 10, 4),
        tipoAscensao: TipoAscensao.flash,
        tipoEscalada: TipoEscalada.guiado,
      );
      final cOnline = Cadena(
        id: 'cadena-nav-online',
        escaladaUid: 'uidViaOnline01',
        dataAscensao: DateTime(2026, 10, 3),
        tipoAscensao: TipoAscensao.trabalhado,
        tipoEscalada: TipoEscalada.guiado,
      );
      final cOfflineCatalogada = Cadena(
        id: 'cadena-nav-offline-cat',
        escaladaUid: 'uidViaOffCat01',
        dataAscensao: DateTime(2026, 10, 2),
        tipoAscensao: TipoAscensao.aVista,
        tipoEscalada: TipoEscalada.guiado,
      );
      final cAusente = Cadena(
        id: 'cadena-nav-ausente',
        escaladaUid: 'uidViaInexistente',
        dataAscensao: DateTime(2026, 9, 1),
        tipoAscensao: TipoAscensao.aVista,
        tipoEscalada: TipoEscalada.guiado,
      );
      await repositorio.salvarCadena(cEncontrada);
      await repositorio.salvarCadena(cOnline);
      await repositorio.salvarCadena(cOfflineCatalogada);
      await repositorio.salvarCadena(cAusente);

      final escalada = Escalada()
        ..uid = 'uidViaEncontrada'
        ..viaEsportiva = (ViaEsportiva()..nome = 'Via Encontrada');
      final setor = Setor()
        ..nome = 'Setor Sol'
        ..escaladas.add(escalada);
      final pico = Pico()
        ..nome = 'Pico Sol'
        ..setoresOuGrupos.add(
          SetorOuGrupo()..setor = (ArquivoSetor()..conteudo = setor),
        );
      final croqui = Croqui()
        ..id = 'pico_sol'
        ..nome = 'Pico Sol'
        ..picos.add(pico);

      final croquiOnline = Croqui()
        ..id = 'pico_online'
        ..uid = 'cUidPicoOnl001'
        ..nome = 'Pico Online'
        ..picos.add(
          Pico()
            ..nome = 'Pico Online'
            ..setoresOuGrupos.add(
              SetorOuGrupo()
                ..setor = (ArquivoSetor()
                  ..conteudo = (Setor()
                    ..uid = 'sUidPicoOnl001'
                    ..nome = 'Setor Remoto'
                    ..escaladas.add(
                      Escalada()
                        ..uid = 'uidViaOnline01'
                        ..viaEsportiva = (ViaEsportiva()..nome = 'Via Online'),
                    ))),
            ),
        );

      final repoCatalogo = RepositorioCatalogo(
        provedorCaminhoBanco: () async => '${dirTemp.path}/catalogo.db',
        fabricaBanco: databaseFactoryFfi,
      );
      addTearDown(() async {
        await repoCatalogo.fechar();
      });

      await tester.runAsync(() async {
        await repoCatalogo.aplicarDelta(
          const RespostaSyncCatalogo(
            acao: 'apply_delta',
            versaoDestino: 'v_cad_nav',
            upserts: UpsertsSyncCatalogo(
              croquis: [
                CatalogoCroqui(
                  croquiUid: 'cUidPicoOnl001',
                  idSlug: 'pico_online',
                  nome: 'Pico Online',
                ),
                CatalogoCroqui(
                  croquiUid: 'cUidPicoOff001',
                  idSlug: 'pico_offline',
                  nome: 'Pico Offline',
                  cidade: 'Ouro Preto',
                  estado: 'MG',
                ),
              ],
              entidades: [
                CatalogoEntidade(
                  uid: 'uidViaOnline01',
                  tipo: 'escalada',
                  croquiUid: 'cUidPicoOnl001',
                  nome: 'Via Online',
                ),
                CatalogoEntidade(
                  uid: 'uidViaOffCat01',
                  tipo: 'escalada',
                  croquiUid: 'cUidPicoOff001',
                  nome: 'Via Catalogada Sem Rede',
                  escaladaGrau: '6º',
                ),
              ],
            ),
          ),
        );
      });

      bool simularOffline = false;
      Completer<void>? bloqueioDownloadOnline;
      int downloadsOnline = 0;

      final shaCroquiOnline =
          sha256.convert(croquiOnline.writeToBuffer()).toString();
      final clienteFake = ClienteHttpFake(
        manipulador: (req) async {
          if (simularOffline) {
            throw const SocketException('Sem rede');
          }
          if (req.url.path.endsWith('/indice.binarypb')) {
            final indice = Indice()
              ..croquis.add(
                ResumoCroqui()
                  ..id = 'pico_online'
                  ..croquiUid = 'cUidPicoOnl001'
                  ..nome = 'Pico Online'
                  ..caminhoRelativo = 'picos/pico_online/compilado.binarypb'
                  ..checksumSha256Croqui = shaCroquiOnline,
              );
            return http.Response.bytes(indice.writeToBuffer(), 200);
          }
          if (req.url.path.endsWith('/picos/pico_online/compilado.binarypb')) {
            downloadsOnline++;
            final bloqueio = bloqueioDownloadOnline;
            if (bloqueio != null && !bloqueio.isCompleted) {
              await bloqueio.future;
            }
            return http.Response.bytes(croquiOnline.writeToBuffer(), 200);
          }
          return http.Response('Not Found', 404);
        },
      );
      final clienteAresta = ClienteHttpAresta.paraTestes(clienteFake);

      final sessaoOnline = GerenciadorSessaoOnline();
      final datasetRepo = DatasetRepository(
        editorDeCroqui: EditorDeCroqui(),
        gerenciadorSessaoOnline: sessaoOnline,
        servicoCroquiOnline: ServicoCroquiOnline(
          client: clienteAresta,
          sessaoOnline: sessaoOnline,
          intervaloEntreTentativas: Duration.zero,
        ),
        repositorioCatalogo: repoCatalogo,
      );
      datasetRepo.activeDataset.value = ConjuntoDadosCroqui(
        picosBaixados: [
          ResumoPico(
            id: 'pico_sol',
            nome: 'Pico Sol',
            local: 'MG',
            isDownloaded: true,
            pico: pico,
            croqui: croqui,
          ),
        ],
        croquisBaixados: [croqui],
        metadadosDisponiveis: [
          ResumoCroqui()
            ..id = 'pico_online'
            ..croquiUid = 'cUidPicoOnl001'
            ..nome = 'Pico Online'
            ..caminhoRelativo = 'picos/pico_online/compilado.binarypb'
            ..checksumSha256Croqui = shaCroquiOnline,
        ],
      );
      final syncService = SyncService(
        datasetRepository: datasetRepo,
        client: clienteAresta,
        network: SyncNetwork(clienteAresta, Duration.zero),
      );
      syncService.syncStatus.value = SyncStatus.updated;
      final treeController = TreeNavigationController(
        estadoInicial: const ArvoreNavegacao(noAtual: CadernetaNode(HomeNode())),
      );

      final vm = PerfilViewModel(
        repositorio: repositorio,
        obterNomeDaVia: (uid) => switch (uid) {
          'uidViaEncontrada' => 'Via Encontrada',
          'uidViaOnline01' => 'Via Online',
          'uidViaOffCat01' => 'Via Catalogada Sem Rede',
          _ => 'Via Ausente',
        },
        obterGrauDaVia: (_) => '7a',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: TreeNavigationWrapper(
            key: TreeNavigationWrapper.navKey,
            datasetRepo: datasetRepo,
            syncService: syncService,
            treeController: treeController,
            child: CadernetaPage(viewModel: vm),
          ),
        ),
      );
      await tester.pump();

      // 1. UID já baixado em memória -> navega diretamente
      final itemEncontrado = find.byKey(const Key('item_historico_cadena_cadena-nav-ok'));
      await tester.ensureVisible(itemEncontrado);
      await tester.tap(itemEncontrado);
      await drenarTurnosIo(
        tester,
        ateQue: () => treeController.currentNode is ViaNode,
      );
      expect(treeController.currentNode, isA<ViaNode>());
      expect(treeController.currentNode.parent, isA<CadernetaNode>());
      treeController.goBack();
      await tester.pump();

      // 2. UID ausente online -> exibe snackbar de via indisponível
      final itemAusente = find.byKey(const Key('item_historico_cadena_cadena-nav-ausente'));
      await tester.ensureVisible(itemAusente);
      await tester.tap(itemAusente);
      await drenarTurnosIo(
        tester,
        ateQue: () =>
            find.text('Via não disponível offline no momento.').evaluate().isNotEmpty,
      );

      expect(find.text('Via não disponível offline no momento.'), findsOneWidget);
      expect(treeController.currentNode, isA<CadernetaNode>());
      ScaffoldMessenger.of(tester.element(find.byType(CadernetaPage)))
          .clearSnackBars();
      await tester.pump();
      // Aguarda a fase 2 em segundo plano do syncIndex anterior encerrar antes de simular offline
      var fase2Concluida = false;
      unawaited(
        syncService.tarefaMidiasEmSegundoPlano.whenComplete(
          () => fase2Concluida = true,
        ),
      );
      await drenarTurnosIo(tester, ateQue: () => fase2Concluida);
      expect(fase2Concluida, isTrue);

      // 2. UID ausente quando offline -> exibe snackbar explícito de sem conexão
      simularOffline = true;
      await tester.tap(itemAusente);
      await drenarTurnosIo(
        tester,
        ateQue: () => find.text('Sem conexão com a internet.').evaluate().isNotEmpty,
      );
      expect(find.text('Sem conexão com a internet.'), findsOneWidget);
      ScaffoldMessenger.of(tester.element(find.byType(CadernetaPage)))
          .clearSnackBars();
      await tester.pump();
      simularOffline = false;

      // 3. UID no catálogo local mas croqui indisponível offline -> abre ModalCroquiSemConexao e permite tentar novamente
      final itemOfflineCat = find.byKey(
        const Key('item_historico_cadena_cadena-nav-offline-cat'),
      );
      await tester.ensureVisible(itemOfflineCat);
      await tester.tap(itemOfflineCat);
      await drenarTurnosIo(
        tester,
        ateQue: () => find.byType(ModalCroquiSemConexao).evaluate().isNotEmpty,
      );
      await tester.pumpAndSettle();
      expect(find.byType(ModalCroquiSemConexao), findsOneWidget);

      // Disponibiliza croqui (simulando reconexão) e toca em Tentar novamente
      final croquiOfflineRecuperado = Croqui()
        ..id = 'pico_offline'
        ..uid = 'cUidPicoOff001'
        ..nome = 'Pico Offline'
        ..picos.add(
          Pico()
            ..nome = 'Pico Offline'
            ..setoresOuGrupos.add(
              SetorOuGrupo()
                ..setor = (ArquivoSetor()
                  ..conteudo = (Setor()
                    ..nome = 'Setor Reconectado'
                    ..escaladas.add(
                      Escalada()
                        ..uid = 'uidViaOffCat01'
                        ..viaEsportiva = (ViaEsportiva()
                          ..nome = 'Via Catalogada Sem Rede'),
                    ))),
            ),
        );
      datasetRepo.activeDataset.value = ConjuntoDadosCroqui(
        picosBaixados: [
          ...datasetRepo.activeDataset.value!.picosBaixados,
          ResumoPico(
            id: 'pico_offline',
            nome: 'Pico Offline',
            local: 'MG',
            isDownloaded: true,
            pico: croquiOfflineRecuperado.picos.first,
            croqui: croquiOfflineRecuperado,
          ),
        ],
        croquisBaixados: [
          ...datasetRepo.activeDataset.value!.croquisBaixados,
          croquiOfflineRecuperado,
        ],
        metadadosDisponiveis:
            datasetRepo.activeDataset.value!.metadadosDisponiveis,
      );
      await tester.tap(find.text('Tentar novamente'));
      await drenarTurnosIo(
        tester,
        ateQue: () => treeController.currentNode is ViaNode,
      );
      await tester.pumpAndSettle();
      expect(find.byType(ModalCroquiSemConexao), findsNothing);
      expect(treeController.currentNode, isA<ViaNode>());
      expect(
        (treeController.currentNode as ViaNode).escaladaNome,
        'Via Catalogada Sem Rede',
      );
      expect(treeController.currentNode.parent, isA<CadernetaNode>());

      // 4. UID de croqui NÃO baixado com conexão -> baixa sob demanda e ignora toque duplo concorrente
      treeController.goBack();
      await tester.pump();
      bloqueioDownloadOnline = Completer<void>();
      final itemOnline = find.byKey(
        const Key('item_historico_cadena_cadena-nav-online'),
      );
      await tester.ensureVisible(itemOnline);
      await tester.tap(itemOnline);
      await drenarTurnosIo(tester, ateQue: () => downloadsOnline == 1);
      // Segundo toque enquanto o primeiro ainda carrega deve ser ignorado
      await tester.tap(itemOnline);
      await tester.pump();
      expect(downloadsOnline, 1);

      bloqueioDownloadOnline.complete();
      await drenarTurnosIo(
        tester,
        ateQue: () => treeController.currentNode is ViaNode,
      );
      expect(treeController.currentNode, isA<ViaNode>());
      expect((treeController.currentNode as ViaNode).escaladaNome, 'Via Online');
      expect(treeController.currentNode.parent, isA<CadernetaNode>());

      var syncFinalConcluido = false;
      unawaited(
        syncService.syncIndex().whenComplete(() => syncFinalConcluido = true),
      );
      await drenarTurnosIo(tester, ateQue: () => syncFinalConcluido);
      var fase2FinalConcluida = false;
      unawaited(
        syncService.tarefaMidiasEmSegundoPlano.whenComplete(
          () => fase2FinalConcluida = true,
        ),
      );
      await drenarTurnosIo(tester, ateQue: () => fase2FinalConcluida);
      await tester.pump(const Duration(seconds: 5));
      await tester.runAsync(() => repoCatalogo.fechar());
    });

    testWidgets('CadernetaPage instancia e descarta viewModel interno quando não injetado', (tester) async {
      RepositorioCadernetaLocal.instancia = repositorio;

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(
            extensions: const [AppColors.dark],
          ),
          home: const CadernetaPage(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('MINHA CADERNETA'), findsOneWidget);

      // Desmonta a página para exercitar o dispose
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('não causa overflow em tela compacta (360x800) com cadeias e dados completos', (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final c1 = Cadena.criar(
        escaladaUid: 'via-1',
        dataAscensao: DateTime(2026, 9, 20),
        tipoAscensao: TipoAscensao.flash,
        tipoEscalada: TipoEscalada.guiado,
        tentativas: 1,
        notasPrivadas: 'Super suave no crux de reglete',
      );
      await repositorio.salvarCadena(c1);

      await tester.pumpWidget(criarCadernetaWidget());
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('MINHA CADERNETA'), findsOneWidget);
      expect(find.text('Fenda do Crepúsculo'), findsOneWidget);
    });

    testWidgets('não causa overflow em tela ultracompacta (320x568) com escala de fonte 1.5x e pirâmide preenchida', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final c1 = Cadena.criar(
        escaladaUid: 'via-1',
        dataAscensao: DateTime(2026, 9, 20),
        tipoAscensao: TipoAscensao.flash,
        tipoEscalada: TipoEscalada.guiado,
        tentativas: 1,
      );
      final c2 = Cadena.criar(
        escaladaUid: 'via-2',
        dataAscensao: DateTime(2026, 9, 21),
        tipoAscensao: TipoAscensao.aVista,
        tipoEscalada: TipoEscalada.guiado,
        tentativas: 1,
      );
      await repositorio.salvarCadena(c1);
      await repositorio.salvarCadena(c2);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.5),
            ),
            child: child!,
          ),
          home: CadernetaPage(
            viewModel: PerfilViewModel(
              repositorio: repositorio,
              obterGrauDaVia: (uid) => uid == 'via-1' ? '7a' : '8a',
              obterNomeDaVia: (uid) => uid == 'via-1' ? 'Fenda do Crepúsculo' : 'Via Lunar',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('MINHA CADERNETA'), findsOneWidget);
      expect(find.text('Pirâmide de Graduação'), findsOneWidget);
      expect(find.text('Fenda do Crepúsculo'), findsOneWidget);
    });

    testWidgets('botão de voltar desempilha a CadernetaPage com sucesso', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => CadernetaPage(
                      viewModel: PerfilViewModel(repositorio: repositorio),
                    ),
                  ),
                ),
                child: const Text('Abrir Caderneta'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Abrir Caderneta'));
      await tester.pumpAndSettle();
      expect(find.text('MINHA CADERNETA'), findsOneWidget);

      // Toca na seta de voltar
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();

      // Confirma que CadernetaPage foi desempilhada
      expect(find.text('MINHA CADERNETA'), findsNothing);
      expect(find.text('Abrir Caderneta'), findsOneWidget);
    });

    testWidgets('exibe alertas criados e confirmados na Caderneta e permite resolver com Desfazer', (tester) async {
      final comunidade = await criarInteracoesViaRealTeste();
      final repoAlertas = comunidade.repositorio;
      final criado = await repoAlertas.reportarAlerta(
        picoId: 'serra_do_cipo',
        escaladaUid: 'viaCaderneta01',
        categoria: CategoriaAlertaSeguranca.fauna,
        detalhe: 'Colmeia ativa',
      );
      semearComunidadeEscaladaNoLeitor(
        comunidade.leitorComunidade,
        picoId: 'serra_do_cipo',
        escaladaUid: 'viaCaderneta02',
        alertasAtivos: [
          AlertaAtivoComunidade(
            uid: 'alertaOutro001',
            categoria: CategoriaAlertaComunidade_Enum.EXPOSICAO_E4_MAIS,
            autorIdPublico: 'outroAutor0001',
            autorNomePublico: 'Outro Escalador',
            criadoEm: '2026-11-20T12:00:00Z',
            confirmadoresUids: const ['outroAutor0001'],
          ),
        ],
      );
      await repoAlertas.sincronizarEscalada(
        'viaCaderneta02',
        picoId: 'serra_do_cipo',
      );
      await repoAlertas.confirmarAlerta(
        picoId: 'serra_do_cipo',
        escaladaUid: 'viaCaderneta02',
        alertaUid: 'alertaOutro001',
        aindaEstaLa: true,
      );

      final vm = PerfilViewModel(
        repositorio: repositorio,
        repositorioInteracoes: repoAlertas,
        obterNomeDaVia: (uid) =>
            uid == 'viaCaderneta01' ? 'Fenda do Crepúsculo' : 'Bloco Lunar',
        obterGrauDaVia: (uid) => uid == 'viaCaderneta01' ? '7a' : 'V4',
      );
      addTearDown(vm.dispose);

      await tester.pumpWidget(criarCadernetaWidget(viewModel: vm));
      await tester.pumpAndSettle();

      expect(find.text('Meus Alertas na Rocha (2)'), findsOneWidget);
      expect(find.text('CRIADO POR VOCÊ'), findsOneWidget);
      expect(find.text('CONFIRMADO (+1)'), findsOneWidget);

      final btnResolver = find.byKey(Key('btn_resolver_meu_alerta_${criado.uid}'));
      await tester.ensureVisible(btnResolver);
      await tester.tap(btnResolver);
      await tester.pumpAndSettle();

      expect(find.text('Alerta marcado como resolvido.'), findsOneWidget);
      expect(find.text('Desfazer'), findsOneWidget);

      await tester.tap(find.text('Desfazer'));
      await tester.pumpAndSettle();
      expect(find.byKey(Key('btn_resolver_meu_alerta_${criado.uid}')), findsOneWidget);

      // Edição (com falha e sucesso) e exclusão (cancelar e confirmar) de alerta CRIADO POR VOCÊ
      final btnEditarMeu = find.byKey(
        Key('btn_editar_meu_alerta_${criado.uid}'),
      );
      comunidade.prefsPlataforma.erroAoGravar = StateError('Erro simulado');
      await tester.ensureVisible(btnEditarMeu);
      await tester.tap(btnEditarMeu);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('btn_enviar_alerta_via')));
      await tester.pumpAndSettle();
      expect(
        find.text('Não foi possível atualizar este alerta.'),
        findsOneWidget,
      );
      ScaffoldMessenger.of(tester.element(find.byType(CadernetaPage)))
          .clearSnackBars();
      await tester.pumpAndSettle();

      comunidade.prefsPlataforma.erroAoGravar = null;
      await tester.tap(btnEditarMeu);
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('opcao_alerta_PROTECAO_PRECARIA')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('btn_enviar_alerta_via')));
      await tester.pumpAndSettle();
      expect(find.text('Alerta atualizado!'), findsOneWidget);
      ScaffoldMessenger.of(tester.element(find.byType(CadernetaPage)))
          .clearSnackBars();
      await tester.pumpAndSettle();

      final btnExcluirMeu = find.byKey(
        Key('btn_excluir_meu_alerta_${criado.uid}'),
      );
      await tester.ensureVisible(btnExcluirMeu);
      await tester.tap(btnExcluirMeu);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(btnExcluirMeu, findsOneWidget);

      await tester.tap(btnExcluirMeu);
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('btn_confirmar_exclusao_interacao_via')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Alerta excluído.'), findsOneWidget);
      expect(btnExcluirMeu, findsNothing);
    });

    testWidgets(
      'filtra resumo, pirâmide e histórico, limpa pelo estado vazio filtrado e exporta CSV com diálogo de escopo e tratamento de falhas',
      (tester) async {
        final loggerFake = AppLoggerFake();
        AppLogger.instance = loggerFake;
        addTearDown(AppLogger.resetForTesting);

        final shareFake = ServicoCompartilhamentoFake();
        ServicoCompartilhamento.instancia = shareFake;
        addTearDown(ServicoCompartilhamento.restaurarPadrao);

        final vm = PerfilViewModel(
          repositorio: repositorio,
          obterGrauDaVia: (uid) => uid == 'via-1' ? '7b' : 'V5',
          obterNomeDaVia: (uid) =>
              uid == 'via-1' ? 'Fenda da Águia' : 'Bloco Lunar',
          relogio: () => DateTime(2027, 1, 2),
        );
        addTearDown(vm.dispose);

        await tester.pumpWidget(criarCadernetaWidget(viewModel: vm));
        await tester.pumpAndSettle();

        // 1. Exportar caderneta vazia exibe toast informativo
        await tester.tap(find.byKey(const Key('btn_exportar_csv_caderneta')));
        await tester.pumpAndSettle();
        expect(
          find.text(
            'Registre ao menos uma ascensão para exportar sua caderneta.',
          ),
          findsOneWidget,
        );
        ScaffoldMessenger.of(tester.element(find.byType(CadernetaPage)))
            .clearSnackBars();
        await tester.pumpAndSettle();

        // 2. Popula 2 ascensões em anos distintos
        await repositorio.salvarCadena(
          Cadena.criar(
            escaladaUid: 'via-1',
            dataAscensao: DateTime(2026, 7, 10),
            tipoAscensao: TipoAscensao.aVista,
            tipoEscalada: TipoEscalada.guiado,
            notasPrivadas: 'Calcanhar técnico',
          ),
        );
        await repositorio.salvarCadena(
          Cadena.criar(
            escaladaUid: 'via-2',
            dataAscensao: DateTime(2025, 4, 2),
            tipoAscensao: TipoAscensao.flash,
            tipoEscalada: TipoEscalada.boulder,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Histórico de Ascensões (2)'), findsOneWidget);

        // 3. Busca sem acento filtra lista e recalcula resumo/pirâmide
        await tester.enterText(
          find.byKey(const Key('campo_busca_caderneta')),
          'aguia',
        );
        await tester.pumpAndSettle();
        expect(find.text('Mostrando 1 de 2 registros'), findsOneWidget);
        expect(find.text('Histórico de Ascensões (1)'), findsOneWidget);
        expect(find.text('Bloco Lunar'), findsNothing);

        // 4. Com filtro ativo, exportar abre diálogo -> cancelar não exporta; exportar apenas filtro exporta 1 linha
        await tester.tap(find.byKey(const Key('btn_exportar_csv_caderneta')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('btn_cancelar_exportacao_csv')));
        await tester.pumpAndSettle();
        expect(shareFake.arquivosCsvCompartilhados, isEmpty);

        await tester.tap(find.byKey(const Key('btn_exportar_csv_caderneta')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('btn_exportar_apenas_filtro_csv')),
        );
        await tester.pumpAndSettle();
        expect(shareFake.arquivosCsvCompartilhados, hasLength(1));
        final csvFiltrado = utf8.decode(
          shareFake.arquivosCsvCompartilhados.single.bytesCsv.sublist(3),
        );
        expect(csvFiltrado, contains('Fenda da Águia'));
        expect(csvFiltrado, isNot(contains('Bloco Lunar')));

        // 5. Busca sem resultados mostra estado vazio filtrado; exportar apenas filtro vazio mostra toast; botão limpa filtros
        await tester.enterText(
          find.byKey(const Key('campo_busca_caderneta')),
          'inexistente_xyz',
        );
        await tester.pumpAndSettle();
        expect(
          find.text('Nenhum registro corresponde aos filtros'),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('btn_exportar_csv_caderneta')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('btn_exportar_apenas_filtro_csv')),
        );
        await tester.pumpAndSettle();
        expect(
          find.text(
            'Registre ao menos uma ascensão para exportar sua caderneta.',
          ),
          findsOneWidget,
        );
        ScaffoldMessenger.of(tester.element(find.byType(CadernetaPage)))
            .clearSnackBars();
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.byKey(const Key('btn_limpar_filtros_estado_vazio')),
        );
        await tester.tap(
          find.byKey(const Key('btn_limpar_filtros_estado_vazio')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Histórico de Ascensões (2)'), findsOneWidget);

        // 6. Sem filtro ativo, exporta diretamente sem exibir SnackBar de erro; falha simulada reporta ao Sentry e mostra toast de erro
        await tester.tap(find.byKey(const Key('btn_exportar_csv_caderneta')));
        await tester.pumpAndSettle();
        expect(shareFake.arquivosCsvCompartilhados, hasLength(2));
        expect(find.byType(SnackBar), findsNothing);

        shareFake.simularErroCompartilhamento = true;
        await tester.tap(find.byKey(const Key('btn_exportar_csv_caderneta')));
        await tester.pumpAndSettle();
        expect(
          find.text('Não foi possível exportar a planilha CSV.'),
          findsOneWidget,
        );
        expect(loggerFake.recordedErrors, isNotEmpty);
      },
    );
  });
}
