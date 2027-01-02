// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/aresta_api/proto/generated/indice.pb.dart';
import 'package:frontend/i18n/generated/strings.g.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/main.dart';
import 'package:frontend/navigation/arvore_navegacao.dart';
import 'package:frontend/pages/meus_croquis.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/firebase/registro_primeira_visita.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/services/http/sync_dinamico_service.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/view/view_models/meus_croquis_view_model.dart';
import 'package:geolocator/geolocator.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../fakes/app_logger_fake.dart';
import '../fakes/geolocator_platform_fake.dart';
import '../fakes/path_provider_platform_fake.dart';
import '../fakes/sistema_arquivos_io_overrides_fake.dart';
import '../fakes/telemetria_service_fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late DatasetRepository repositorio;
  late SyncService servicoSync;
  late SyncDinamicoService servicoDinamico;
  late AppLoggerFake loggerFake;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
    RegistroPrimeiraVisita.resetForTesting();
    TelemetryService.instance = TelemetriaServiceFake();
    loggerFake = AppLoggerFake();
    AppLogger.instance = loggerFake;
    GeolocatorPlatform.instance = GeolocatorPlatformFake();

    tempDir = await Directory.systemTemp.createTemp(
      'jornada_meus_croquis_pma0063_',
    );
    PathProviderPlatform.instance = PathProviderPlatformFake(tempDir.path);

    servicoDinamico = SyncDinamicoService(
      uriBase: Uri.parse('http://127.0.0.1:9'),
    );
    repositorio = DatasetRepository(
      editorDeCroqui: EditorDeCroqui(),
      syncDinamicoService: servicoDinamico,
    );
    servicoSync = SyncService(
      datasetRepository: repositorio,
      syncDinamicoService: servicoDinamico,
    );
  });

  tearDown(() async {
    ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
    AppLogger.resetForTesting();
    TelemetryService.resetForTesting();
    servicoDinamico.dispose();
    await repositorio.repositorioCatalogo.fechar();
    excluirDiretorioTemporarioSeguro(tempDir);
  });

  Future<void> bombarAte(
    WidgetTester tester, {
    bool Function()? condicao,
    int maxPassos = 50,
  }) async {
    for (var i = 0; i < maxPassos; i++) {
      await tester.runAsync(() => Future<void>(() {}));
      await tester.pump();
      if (condicao != null && condicao()) {
        break;
      }
    }
    await tester.pump(const Duration(milliseconds: 60));
  }

  ResumoCroqui gravarCroquiSalvoEmDisco({
    required String id,
    required String nome,
    required String estado,
    required int tamanhoBytesIndice,
    int bytesTraducaoEfetivada = 0,
    int bytesTraducaoTmp = 0,
    bool criarDinamicoOffline = false,
    List<int>? bytesCompiladoCustomizados,
  }) {
    final croqui = Croqui(
      id: id,
      nome: nome,
      picos: [
        Pico(
          nome: nome,
          estado: estado,
          precomputados: PrecomputadosCroqui(totalSetores: 2, totalEscaladas: 8),
        ),
      ],
    );
    final bytesCroqui = bytesCompiladoCustomizados ?? croqui.writeToBuffer();
    final pastaPico = Directory('${tempDir.path}/downloads/$id')
      ..createSync(recursive: true);
    File('${pastaPico.path}/compilado.binarypb').writeAsBytesSync(bytesCroqui);

    if (bytesTraducaoEfetivada > 0 || bytesTraducaoTmp > 0) {
      final pastaTrad = Directory('${pastaPico.path}/traducoes')
        ..createSync(recursive: true);
      if (bytesTraducaoEfetivada > 0) {
        File(
          '${pastaTrad.path}/en.binarypb',
        ).writeAsBytesSync(List<int>.filled(bytesTraducaoEfetivada, 7));
      }
      if (bytesTraducaoTmp > 0) {
        File(
          '${pastaTrad.path}/es.binarypb.tmp',
        ).writeAsBytesSync(List<int>.filled(bytesTraducaoTmp, 9));
      }
    }

    if (criarDinamicoOffline) {
      final pastaDin = Directory('${tempDir.path}/dinamico/picos/$id')
        ..createSync(recursive: true);
      File('${pastaDin.path}/previsao.binarypb').writeAsBytesSync(const [1, 2]);
    }

    return ResumoCroqui(
      id: id,
      nome: nome,
      caminhoRelativo: 'brasil/$id/compilado.binarypb',
      checksumSha256Croqui: sha256.convert(bytesCroqui).toString(),
      precomputados: PrecomputadosResumoCroqui(
        totalSetores: 2,
        totalEscaladas: 8,
        tamanhoDownloadBytes: Int64(tamanhoBytesIndice),
      ),
    );
  }

  group('Jornada Ponta a Ponta e Escala Determinística - Meus Croquis (PMA-0063)', () {
    testWidgets(
      'percorre jornada real na TreeNavigationWrapper: índice em disco + traducoes/*.binarypb, ordenações após abertura de pico, bloqueio de download, 1º Voltar e exclusão em lote com falha parcial no Sentry',
      (tester) async {
        final rCipo = gravarCroquiSalvoEmDisco(
          id: 'serra_do_cipo',
          nome: 'Serra do Cipó',
          estado: 'MG',
          tamanhoBytesIndice: 20 * 1024 * 1024,
          bytesTraducaoEfetivada: 512 * 1024,
          bytesTraducaoTmp: 900 * 1024,
          criarDinamicoOffline: true,
        );
        final rAguas = gravarCroquiSalvoEmDisco(
          id: 'aguas_claras',
          nome: 'Águas Claras',
          estado: 'MG',
          tamanhoBytesIndice: 50 * 1024 * 1024,
          criarDinamicoOffline: true,
        );
        final rExperimental = gravarCroquiSalvoEmDisco(
          id: 'pico_experimental',
          nome: 'Baú Experimental',
          estado: 'SP',
          tamanhoBytesIndice: 0,
          bytesTraducaoEfetivada: 120 * 1024,
        );

        final indice = Indice()..croquis.addAll([rCipo, rAguas, rExperimental]);
        File(
          '${tempDir.path}/indice.binarypb',
        ).writeAsBytesSync(indice.writeToBuffer());

        await tester.runAsync(() => repositorio.loadIndiceToMemory(indice));

        final tree = TreeNavigationController(
          estadoInicial: const ArvoreNavegacao(
            noAtual: PerfilNode(HomeNode()),
          ),
        );

        await tester.pumpWidget(
          TranslationProvider(
            child: ValueListenableBuilder<IdiomaApp>(
              valueListenable: ControladorIdiomaApp.instancia.notificadorIdioma,
              builder: (context, idioma, _) => MaterialApp(
                locale: idioma.locale,
                supportedLocales: AppLocaleUtils.supportedLocales,
                localizationsDelegates: GlobalMaterialLocalizations.delegates,
                themeMode: ThemeMode.dark,
                darkTheme: construirTemaEscuro(),
                home: TreeNavigationWrapper(
                  key: TreeNavigationWrapper.navKey,
                  datasetRepo: repositorio,
                  syncService: servicoSync,
                  treeController: tree,
                ),
              ),
            ),
          ),
        );
        await bombarAte(
          tester,
          condicao: () => find
              .byKey(const Key('item_menu_meus_croquis_offline'))
              .evaluate()
              .isNotEmpty,
        );

        // Abre MeusCroquisPage pelo item real do Hub de Perfil.
        await tester.tap(
          find.byKey(const Key('item_menu_meus_croquis_offline')),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await bombarAte(
          tester,
          condicao: () =>
              find.text('3 croquis salvos • 70,5 MB no aparelho').evaluate().isNotEmpty,
        );

        expect(tree.currentNode, isA<MeusCroquisNode>());
        expect(
          find.text('3 croquis salvos • 70,5 MB no aparelho'),
          findsOneWidget,
        );
        expect(find.text('20,5 MB'), findsOneWidget);
        expect(find.text('50,0 MB'), findsOneWidget);
        expect(
          find.byKey(const Key('selo_tamanho_croqui_pico_experimental')),
          findsNothing,
        );

        // Guias nunca abertos iniciam desempatados alfabeticamente sem diacríticos.
        List<String> ordemIdsVisiveis() => tester
            .widgetList<InkWell>(
              find.byWidgetPredicate(
                (w) =>
                    w is InkWell &&
                    w.key is ValueKey<String> &&
                    (w.key! as ValueKey<String>).value.startsWith(
                      'card_meus_croquis_',
                    ),
              ),
            )
            .map(
              (w) => (w.key! as ValueKey<String>).value.substring(
                'card_meus_croquis_'.length,
              ),
            )
            .toList();

        expect(
          ordemIdsVisiveis(),
          equals(['aguas_claras', 'pico_experimental', 'serra_do_cipo']),
        );

        // Abre Serra do Cipó offline (atualizando recent_picos.yaml) e volta para Meus Croquis:
        // agora Serra do Cipó aparece em 1º lugar na ordem padrão "Abertos recentemente"!
        final scrollableLista = find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        );
        final btnAbrirCipo = find.descendant(
          of: find.byKey(const Key('card_meus_croquis_serra_do_cipo')),
          matching: find.text('ABRIR OFFLINE'),
        );
        await tester.scrollUntilVisible(
          btnAbrirCipo,
          180,
          scrollable: scrollableLista,
        );
        await tester.pumpAndSettle();
        await tester.tap(btnAbrirCipo);
        await bombarAte(tester, condicao: () => tree.currentNode is PicoNode);
        expect(tree.currentNode, isA<PicoNode>());

        tree.goBack();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await bombarAte(
          tester,
          condicao: () => ordemIdsVisiveis().first == 'serra_do_cipo',
        );
        expect(
          ordemIdsVisiveis(),
          equals(['serra_do_cipo', 'aguas_claras', 'pico_experimental']),
        );

        // Ordena por Maior tamanho -> Águas Claras (50,0 MB), Serra do Cipó (20,5 MB), Experimental (sem tamanho)
        await tester.tap(
          find.byKey(const Key('chip_ordenacao_meus_croquis_maiorTamanho')),
        );
        await tester.pump();
        expect(
          ordemIdsVisiveis(),
          equals(['aguas_claras', 'serra_do_cipo', 'pico_experimental']),
        );

        // Ordena por A-Z -> Águas Claras, Baú Experimental, Serra do Cipó
        await tester.tap(
          find.byKey(const Key('chip_ordenacao_meus_croquis_alfabetica')),
        );
        await tester.pump();
        expect(
          ordemIdsVisiveis(),
          equals(['aguas_claras', 'pico_experimental', 'serra_do_cipo']),
        );

        // Simula download/commit ativo em aguas_claras: bloqueia lixeira individual e seleção.
        servicoSync.downloadingCrags.value = const <String, double>{
          'aguas_claras': 0.75,
        };
        await tester.pump();
        expect(
          find.byKey(const Key('selo_download_ativo_croqui_aguas_claras')),
          findsOneWidget,
        );
        final lixeiraAguas = tester.widget<IconButton>(
          find.byKey(const Key('btn_excluir_individual_croqui_aguas_claras')),
        );
        expect(lixeiraAguas.onPressed, isNull);

        await tester.tap(find.byKey(const Key('btn_selecionar_meus_croquis')));
        await tester.pump();
        await tester.tap(
          find.byKey(const Key('btn_selecionar_todos_meus_croquis')),
        );
        await tester.pump();
        expect(
          find.text('Excluir 2 croquis (liberar 20,5 MB)'),
          findsOneWidget,
        );

        // 1º Voltar cancela apenas o modo de seleção mantendo MeusCroquisNode ativo.
        await tester.binding.handlePopRoute();
        await tester.pump();
        expect(tree.currentNode, isA<MeusCroquisNode>());
        expect(
          find.byKey(const Key('barra_exclusao_lote_meus_croquis')),
          findsNothing,
        );

        // Conclui download de aguas_claras, seleciona serra_do_cipo + aguas_claras por long-press + toque
        // e simula falha de I/O apenas em aguas_claras.
        servicoSync.downloadingCrags.value = const <String, double>{};
        await tester.pump();
        loggerFake.recordedErrors.clear();

        await tester.longPress(
          find.byKey(const Key('card_meus_croquis_aguas_claras')),
        );
        await tester.pump();
        final cardCipo = find.byKey(
          const Key('card_meus_croquis_serra_do_cipo'),
        );
        await tester.scrollUntilVisible(
          cardCipo,
          180,
          scrollable: find.descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(cardCipo);
        await tester.pump();
        expect(
          find.text('Excluir 2 croquis (liberar 70,5 MB)'),
          findsOneWidget,
        );

        final ioFake = SistemaArquivosIoOverridesFake(
          caminhosFalhaExclusaoDiretorio: const {'downloads/aguas_claras'},
        );
        await IOOverrides.runWithIOOverrides(() async {
          await tester.tap(
            find.byKey(const Key('btn_excluir_lote_meus_croquis')),
          );
          await tester.pumpAndSettle();
          await tester.tap(
            find.byKey(const Key('btn_confirmar_exclusao_lote_croquis')),
          );
          await tester.pumpAndSettle();
          await bombarAte(
            tester,
            condicao: () => find
                .text('Alguns guias não puderam ser excluídos (1 com falha).')
                .evaluate()
                .isNotEmpty,
          );
        }, ioFake);

        expect(
          find.text('Alguns guias não puderam ser excluídos (1 com falha).'),
          findsOneWidget,
        );
        expect(
          Directory('${tempDir.path}/downloads/serra_do_cipo').existsSync(),
          isFalse,
        );
        expect(
          Directory(
            '${tempDir.path}/dinamico/picos/serra_do_cipo',
          ).existsSync(),
          isFalse,
        );
        expect(
          Directory('${tempDir.path}/downloads/aguas_claras').existsSync(),
          isTrue,
        );
        expect(
          ordemIdsVisiveis(),
          equals(['aguas_claras', 'pico_experimental']),
        );
        expect(loggerFake.recordedErrors, isNotEmpty);
        expect(loggerFake.recordedErrors.last['stackTrace'], isNotNull);
      },
    );

    testWidgets(
      'renderiza sem RenderFlex overflow em viewport 320x640 com árabe RTL (formas plurais CLDR) e nomes tóxicos de 320+ caracteres',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        ControladorIdiomaApp.instancia.definirIdiomaEmMemoria(IdiomaApp.arabe);

        final nomeToxico = 'جبل_${'صخرةمتواصلةبدونمسافات' * 16}';
        final picos = <ResumoPico>[
          for (var i = 0; i < 5; i++)
            ResumoPico(
              id: 'toxico_$i',
              nome: '$nomeToxico$i',
              local: 'منطقة طويلة جداً لاختبار التفاف النص في الشاشات الصغيرة $i',
              isDownloaded: true,
              tamanhoBytes: (i + 1) * 12 * 1024 * 1024,
            ),
        ];
        repositorio.activeDataset.value = ConjuntoDadosCroqui(
          picosBaixados: picos,
        );

        final vm = MeusCroquisViewModel(
          datasetRepo: repositorio,
          syncService: servicoSync,
        );
        addTearDown(vm.dispose);

        await tester.pumpWidget(
          TranslationProvider(
            child: MaterialApp(
              locale: IdiomaApp.arabe.locale,
              supportedLocales: AppLocaleUtils.supportedLocales,
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
              home: Directionality(
                textDirection: TextDirection.rtl,
                child: MeusCroquisPage(viewModel: vm),
              ),
            ),
          ),
        );
        await bombarAte(tester);
        expect(tester.takeException(), isNull);

        // Exercita 0, 1, 2 e 5 selecionados em árabe RTL em 320x640.
        await tester.tap(find.byKey(const Key('btn_selecionar_meus_croquis')));
        await tester.pump();
        expect(tester.takeException(), isNull);

        vm.alternarSelecaoCroqui('toxico_0');
        await tester.pump();
        expect(tester.takeException(), isNull);

        vm.alternarSelecaoCroqui('toxico_1');
        await tester.pump();
        expect(tester.takeException(), isNull);

        await tester.tap(
          find.byKey(const Key('btn_selecionar_todos_meus_croquis')),
        );
        await tester.pump();
        expect(vm.quantidadeSelecionada, equals(5));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'escala determinística com fixture fixa de 120 croquis salvos: ordena exatamente, soma bytes de todos e exclui os 120 com 1 única notificação em activeDataset e zero leituras de compilado.binarypb',
      (tester) async {
        const totalCroquis = 120;
        final resumosIndice = <ResumoCroqui>[];
        var somaEsperadaBytes = 0;

        for (var i = 1; i <= totalCroquis; i++) {
          final id = 'pico_escala_${i.toString().padLeft(3, '0')}';
          final bytesIndice = i * 1024 * 1024;
          somaEsperadaBytes += bytesIndice;
          // Bytes propositalmente inválidos em compilado.binarypb: se excluirCroquisEmLote
          // tentasse chamar carregarCroqui (Isolate.run) antes de apagar, falharia no parser
          // Protobuf e registraria erro em loggerFake.recordedErrors!
          resumosIndice.add(
            gravarCroquiSalvoEmDisco(
              id: id,
              nome: 'Falésia ${(totalCroquis - i + 1).toString().padLeft(3, '0')}',
              estado: 'MG',
              tamanhoBytesIndice: bytesIndice,
              bytesCompiladoCustomizados: const <int>[0xFF, 0xFF, 0x00],
            ),
          );
        }

        final indice = Indice()..croquis.addAll(resumosIndice);
        File(
          '${tempDir.path}/indice.binarypb',
        ).writeAsBytesSync(indice.writeToBuffer());

        await tester.runAsync(() => repositorio.loadIndiceToMemory(indice));
        loggerFake.recordedErrors.clear();

        final vm = MeusCroquisViewModel(
          datasetRepo: repositorio,
          syncService: servicoSync,
        );
        addTearDown(vm.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: MeusCroquisPage(viewModel: vm),
          ),
        );
        await bombarAte(
          tester,
          condicao: () => vm.totalBytesOcupados == somaEsperadaBytes,
        );

        expect(vm.totalCroquisSalvos, equals(totalCroquis));
        expect(vm.totalBytesOcupados, equals(somaEsperadaBytes));

        // Ordenação por Maior tamanho posiciona pico_escala_120 (120 MB) em 1º e pico_escala_001 (1 MB) em último.
        await tester.tap(
          find.byKey(const Key('chip_ordenacao_meus_croquis_maiorTamanho')),
        );
        await tester.pump();
        expect(vm.croquisSalvos.first.id, equals('pico_escala_120'));
        expect(vm.croquisSalvos.last.id, equals('pico_escala_001'));

        // Ordenação A-Z posiciona "Falésia 001" (pico_escala_120) em 1º e "Falésia 120" (pico_escala_001) em último.
        await tester.tap(
          find.byKey(const Key('chip_ordenacao_meus_croquis_alfabetica')),
        );
        await tester.pump();
        expect(vm.croquisSalvos.first.titulo, equals('FALÉSIA 001'));
        expect(vm.croquisSalvos.last.titulo, equals('FALÉSIA 120'));

        // Marca todos os 120 croquis e verifica soma exata de bytes a liberar.
        await tester.tap(find.byKey(const Key('btn_selecionar_meus_croquis')));
        await tester.pump();
        await tester.tap(
          find.byKey(const Key('btn_selecionar_todos_meus_croquis')),
        );
        await tester.pump();
        expect(vm.quantidadeSelecionada, equals(totalCroquis));
        expect(vm.bytesSelecionadosParaLiberar, equals(somaEsperadaBytes));

        // Conta notificações em activeDataset durante a exclusão em lote dos 120 croquis.
        var notificacoesDatasetDuranteLote = 0;
        void contarNotificacoes() => notificacoesDatasetDuranteLote++;
        repositorio.activeDataset.addListener(contarNotificacoes);
        addTearDown(
          () => repositorio.activeDataset.removeListener(contarNotificacoes),
        );

        await tester.tap(
          find.byKey(const Key('btn_excluir_lote_meus_croquis')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('btn_confirmar_exclusao_lote_croquis')),
        );
        await tester.pumpAndSettle();
        await bombarAte(tester, condicao: () => vm.estaVazio, maxPassos: 900);

        expect(vm.estaVazio, isTrue);
        expect(
          notificacoesDatasetDuranteLote,
          equals(1),
          reason:
              'A exclusão em lote de 120 croquis DEVE emitir exatamente 1 única notificação coalescida em activeDataset.value.',
        );
        expect(
          loggerFake.recordedErrors,
          isEmpty,
          reason:
              'A exclusão em lote jamais deve desserializar compilado.binarypb do disco antes de remover os diretórios.',
        );
      },
    );
  });
}
