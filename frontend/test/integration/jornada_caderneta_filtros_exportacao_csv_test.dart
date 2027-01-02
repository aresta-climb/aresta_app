// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/openapi/generated/dart/catalogo.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pbenum.dart';
import 'package:frontend/data/modelos/cadena.dart';
import 'package:frontend/data/modelos/filtro_caderneta.dart';
import 'package:frontend/data/modelos/interacao_via.dart';
import 'package:frontend/data/modelos/perfil_escalador.dart';
import 'package:frontend/data/modelos/tipo_ascensao.dart';
import 'package:frontend/data/modelos/tipo_escalada.dart';
import 'package:frontend/i18n/generated/strings.g.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/navigation/arvore_navegacao.dart';
import 'package:frontend/navigation/wrapper_navegacao_arvore.dart';
import 'package:frontend/pages/caderneta.dart';
import 'package:frontend/services/autenticacao/servico_autenticacao.dart';
import 'package:frontend/services/caderneta/exportador_csv_caderneta.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';
import 'package:frontend/services/compartilhamento/servico_compartilhamento.dart';
import 'package:frontend/services/comunidade/repositorio_interacoes_via.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/http/cliente_http_aresta.dart';
import 'package:frontend/services/http/sync_rede.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/theme/temas.dart';
import 'package:frontend/view/view_models/perfil_view_model.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../fakes/armazenamento_seguro_sessao_fake.dart';
import 'package:frontend/services/caderneta/armazenamento_local_caderneta.dart';
import '../fakes/cliente_http_fake.dart';
import '../fakes/fabrica_servicos_reais_teste.dart';
import '../fakes/path_provider_platform_fake.dart';
import '../fakes/servico_compartilhamento_fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late Directory dirTemp;
  late PathProviderPlatform pathProviderOriginal;

  setUp(() async {
    dirTemp = await Directory.systemTemp.createTemp(
      'jornada_caderneta_pma62_',
    );
    pathProviderOriginal = PathProviderPlatform.instance;
    PathProviderPlatform.instance = PathProviderPlatformFake(
      dirTemp.path,
      caminhoTemporario: '${dirTemp.path}/temp',
    );
    SharedPreferences.setMockInitialValues({});
    ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
  });

  tearDown(() async {
    ServicoCompartilhamento.restaurarPadrao();
    ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
    RepositorioCadernetaLocal.instancia = null;
    ServicoAutenticacaoLocal.redefinirParaTestes();
    RepositorioInteracoesViaMemoria.redefinirParaTestes();
    PathProviderPlatform.instance = pathProviderOriginal;
    excluirDiretorioTemporarioSeguro(dirTemp);
  });

  testWidgets(
    'Jornada E2E na árvore real (HubPerfil -> CadernetaPage -> filtros + CSV + retorno limpo + RTL árabe 320px)',
    (tester) async {
      final shareFake = ServicoCompartilhamentoFake();
      ServicoCompartilhamento.instancia = shareFake;

      final cofreFake = ArmazenamentoSeguroSessaoFake(
        accessTokenInicial: 'jwt-local-offline',
        refreshTokenInicial: 'ref-local-offline',
      );
      final prefs = await SharedPreferences.getInstance();
      final repoCaderneta = RepositorioCadernetaLocal(
        armazenamento: ArmazenamentoLocalCaderneta(
          preferencias: prefs,
          armazenamentoSeguro: cofreFake,
        ),
      );
      await repoCaderneta.inicializar();
      await repoCaderneta.salvarPerfil(
        PerfilEscalador(
          userId: 'usr-e2e-pma62',
          autorIdPublico: 'autE2ePma00062',
          autorNomePublico: 'Escaladora Cipó',
          accessToken: 'jwt-local-offline',
          refreshToken: 'ref-local-offline',
          perfilRemotoConfirmado: true,
        ),
      );
      RepositorioCadernetaLocal.instancia = repoCaderneta;

      final servicoAuth = ServicoAutenticacaoLocal(
        repositorio: repoCaderneta,
      );
      ServicoAutenticacaoLocal.instancia = servicoAuth;

      final comunidade = await criarInteracoesViaRealTeste(
        repositorioCaderneta: repoCaderneta,
      );
      RepositorioInteracoesViaMemoria.instancia = comunidade.repositorio;

      final repoCatalogo = RepositorioCatalogo(
        provedorCaminhoBanco: () async => '${dirTemp.path}/catalogo.db',
        fabricaBanco: databaseFactoryFfi,
      );

      await tester.runAsync(() async {
        await repoCatalogo.aplicarDelta(
          const RespostaSyncCatalogo(
            acao: 'apply_delta',
            versaoDestino: 'v_e2e_62',
            upserts: UpsertsSyncCatalogo(
              croquis: [
                CatalogoCroqui(
                  croquiUid: 'crqCipoUid0001',
                  idSlug: 'serra_do_cipo',
                  nome: 'Serra do Cipó',
                ),
                CatalogoCroqui(
                  croquiUid: 'crqIgarape0002',
                  idSlug: 'pedra_grande_igarape',
                  nome: 'Pedra Grande',
                ),
              ],
              entidades: [
                CatalogoEntidade(
                  uid: 'setCipoUid0001',
                  tipo: 'setor',
                  croquiUid: 'crqCipoUid0001',
                  nome: 'Setor Grande',
                ),
                CatalogoEntidade(
                  uid: 'viaCipoUid0001',
                  tipo: 'escalada',
                  croquiUid: 'crqCipoUid0001',
                  setorUid: 'setCipoUid0001',
                  nome: 'Fenda da Águia',
                  escaladaGrau: '7b',
                  escaladaTipo: 'esportiva',
                ),
                CatalogoEntidade(
                  uid: 'setIgaUid00002',
                  tipo: 'setor',
                  croquiUid: 'crqIgarape0002',
                  nome: 'Família I',
                ),
                CatalogoEntidade(
                  uid: 'bldIgaUid00002',
                  tipo: 'escalada',
                  croquiUid: 'crqIgarape0002',
                  setorUid: 'setIgaUid00002',
                  nome: 'Bloco Democracia',
                  escaladaGrau: 'v5',
                  escaladaTipo: 'boulder',
                ),
              ],
            ),
          ),
        );
      });

      await repoCaderneta.salvarCadena(
        Cadena(
          id: '11111111-1111-4111-8111-111111111111',
          escaladaUid: 'viaCipoUid0001',
          dataAscensao: DateTime.utc(2026, 7, 18),
          tipoAscensao: TipoAscensao.aVista,
          tipoEscalada: TipoEscalada.guiado,
          tentativas: 1,
          notasPrivadas: '- Calcanhar esquerdo no crux',
        ),
      );
      await repoCaderneta.salvarCadena(
        Cadena(
          id: '22222222-2222-4222-8222-222222222222',
          escaladaUid: 'bldIgaUid00002',
          dataAscensao: DateTime.utc(2025, 5, 4),
          tipoAscensao: TipoAscensao.flash,
          tipoEscalada: TipoEscalada.boulder,
          tentativas: 1,
        ),
      );
      await comunidade.repositorio.reportarAlerta(
        picoId: 'pedra_grande_igarape',
        escaladaUid: 'bldIgaUid00002',
        categoria: CategoriaAlertaSeguranca.fauna,
        detalhe: 'Marimbondos na saída',
      );

      final datasetRepo = DatasetRepository(
        editorDeCroqui: EditorDeCroqui(),
        repositorioCatalogo: repoCatalogo,
      );
      datasetRepo.activeDataset.value = ConjuntoDadosCroqui();
      final clienteOffline = ClienteHttpAresta.paraTestes(
        ClienteHttpFake(
          manipulador: (_) async => http.Response('Offline', 503),
        ),
      );
      final syncService = SyncService(
        datasetRepository: datasetRepo,
        client: clienteOffline,
        network: SyncNetwork(clienteOffline, Duration.zero),
      );
      syncService.syncStatus.value = SyncStatus.updated;
      final treeController = TreeNavigationController(
        estadoInicial: const ArvoreNavegacao(noAtual: PerfilNode(HomeNode())),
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
                datasetRepo: datasetRepo,
                syncService: syncService,
                treeController: treeController,
              ),
            ),
          ),
        ),
      );
      await tester.runAsync(() => Future<void>.value());
      await tester.pumpAndSettle();

      // 1. Parte do HubPerfilCadernetaPage real e navega para CadernetaPage
      final itemMinhaCaderneta = find.byKey(
        const Key('item_menu_minha_caderneta'),
      );
      await tester.ensureVisible(itemMinhaCaderneta);
      await tester.tap(itemMinhaCaderneta);
      await tester.pump();
      for (var i = 0;
          i < 40 && find.text('Fenda da Águia').evaluate().isEmpty;
          i++) {
        await tester.runAsync(() {
          final turno = Completer<void>();
          Timer.run(turno.complete);
          return turno.future;
        });
        await tester.pump(const Duration(milliseconds: 10));
      }
      await tester.pumpAndSettle();

      expect(treeController.currentNode, isA<CadernetaNode>());
      expect(find.text('Histórico de Ascensões (2)'), findsOneWidget);
      expect(find.text('Fenda da Águia'), findsOneWidget);
      // Bloco Democracia aparece em Meus Alertas e no Histórico de Ascensões
      expect(find.text('Bloco Democracia'), findsNWidgets(2));

      // 2. Combina filtro de Pico + Ano + Busca sem acento -> recalcula pirâmide e mantém Meus Alertas
      await tester.tap(find.byKey(const Key('btn_secao_filtro_pico')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('chip_filtro_pico_crqCipoUid0001')),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('btn_secao_filtro_ano')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('chip_filtro_ano_2026')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('campo_busca_caderneta')),
        'aguia calcanhar',
      );
      await tester.pumpAndSettle();

      expect(find.text('Mostrando 1 de 2 registros'), findsOneWidget);
      expect(find.text('Histórico de Ascensões (1)'), findsOneWidget);
      expect(find.text('Fenda da Águia'), findsOneWidget);
      expect(
        find.byKey(
          const Key(
            'item_historico_cadena_22222222-2222-4222-8222-222222222222',
          ),
        ),
        findsNothing,
      );
      // Meus Alertas (pertencente a Pedra Grande / Bloco Democracia) permanece visível!
      expect(find.text('Meus Alertas na Rocha (1)'), findsOneWidget);
      expect(find.text('Bloco Democracia'), findsOneWidget);

      // 3. Exporta toda a caderneta mesmo com filtro ativo pelo diálogo de escopo
      await tester.tap(find.byKey(const Key('btn_exportar_csv_caderneta')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('btn_exportar_toda_caderneta_csv')),
      );
      await tester.pumpAndSettle();

      expect(shareFake.arquivosCsvCompartilhados, hasLength(1));
      final bytesCsv = shareFake.arquivosCsvCompartilhados.single.bytesCsv;
      expect(bytesCsv.sublist(0, 3), equals(const [0xEF, 0xBB, 0xBF]));
      final textoCsv = utf8.decode(bytesCsv.sublist(3));
      expect(textoCsv.split('\r\n').first, equals(cabecalhoCanonicoCsvCaderneta));
      expect(
        textoCsv,
        contains(
          '2026-07-18,Serra do Cipó,Setor Grande,Fenda da Águia,7b,Guiado,À Vista,1,,"\'- Calcanhar esquerdo no crux",viaCipoUid0001,crqCipoUid0001',
        ),
      );
      expect(
        textoCsv,
        contains(
          '2025-05-04,Pedra Grande,Família I,Bloco Democracia,V5,Boulder,Flash,1,,,bldIgaUid00002,crqIgarape0002',
        ),
      );

      // 4. Volta ao HubPerfil e reabre a Caderneta -> filtros iniciam limpos!
      treeController.goBack();
      await tester.pumpAndSettle();
      expect(treeController.currentNode, isA<PerfilNode>());

      await tester.ensureVisible(itemMinhaCaderneta);
      await tester.tap(itemMinhaCaderneta);
      await tester.pump();
      for (var i = 0;
          i < 40 && find.text('Fenda da Águia').evaluate().isEmpty;
          i++) {
        await tester.runAsync(() {
          final turno = Completer<void>();
          Timer.run(turno.complete);
          return turno.future;
        });
        await tester.pump(const Duration(milliseconds: 10));
      }
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('banner_filtro_ativo_caderneta')),
        findsNothing,
      );
      expect(find.text('Histórico de Ascensões (2)'), findsOneWidget);

      // 5. Valida layout RTL árabe (ar) em 360x800 na árvore completa e em 320x640 na CadernetaPage isolada
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await ControladorIdiomaApp.instancia.definirIdioma(IdiomaApp.arabe);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final btnAnoRtl = find.byKey(const Key('btn_secao_filtro_ano'));
      await tester.ensureVisible(btnAnoRtl);
      await tester.pumpAndSettle();
      await tester.tap(btnAnoRtl);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('chip_filtro_ano_2026')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(const Key('btn_exportar_csv_caderneta')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const Key('btn_cancelar_exportacao_csv')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Agora valida CadernetaPage + diálogo de escopo em 320x640 estreito em árabe RTL
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(repoCatalogo.fechar);

      tester.view.physicalSize = const Size(320, 640);
      final vmEstreito = PerfilViewModel(
        repositorio: repoCaderneta,
        repositorioInteracoes: RepositorioInteracoesViaMemoria(),
        obterNomeDaVia: (_) => 'Fenda da Águia',
        obterGrauDaVia: (_) => '7b',
      );
      addTearDown(vmEstreito.dispose);
      await tester.pumpWidget(
        TranslationProvider(
          child: MaterialApp(
            locale: IdiomaApp.arabe.locale,
            supportedLocales: AppLocaleUtils.supportedLocales,
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            themeMode: ThemeMode.dark,
            darkTheme: construirTemaEscuro(),
            home: CadernetaPage(viewModel: vmEstreito),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(btnAnoRtl);
      await tester.pumpAndSettle();
      await tester.tap(btnAnoRtl);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('chip_filtro_ano_2026')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('btn_exportar_csv_caderneta')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const Key('btn_cancelar_exportacao_csv')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Validação determinística de escala sobre fixture sintética fixa de 1.500 ascensões com exportação via Isolate.run',
    (tester) async {
      final shareFake = ServicoCompartilhamentoFake();
      ServicoCompartilhamento.instancia = shareFake;

      const picos = <(String, String)>[
        ('crqEscala00001', 'Serra do Cipó'),
        ('crqEscala00002', 'Pedra Grande'),
        ('crqEscala00003', 'Pão de Açúcar'),
        ('crqEscala00004', 'Pedra do Baú'),
        ('crqEscala00005', 'Serra do Lenheiro'),
      ];
      const estilos = TipoAscensao.values;
      const modalidades = TipoEscalada.values;

      // Gera deterministicamente 1.500 ascensões sem depender de relógio real
      final loteFixo = List<Cadena>.generate(1500, (i) {
        final idxPico = i % picos.length;
        final ano = 2023 + (i % 4); // 2023, 2024, 2025, 2026
        final estilo = estilos[i % estilos.length];
        final mod = modalidades[i % modalidades.length];
        final uidVia =
            'viaEscala${idxPico.toString().padLeft(2, '0')}${(i % 25).toString().padLeft(3, '0')}';
        return Cadena(
          id: '00000000-0000-4000-8000-${i.toString().padLeft(12, '0')}',
          escaladaUid: uidVia,
          dataAscensao: DateTime.utc(ano, (i % 12) + 1, (i % 28) + 1),
          tipoAscensao: estilo,
          tipoEscalada: mod,
          tentativas: (i % 5) + 1,
          grauSugerido: mod.isBoulder
              ? GrauBoulder_GrauBoulder.V4.value
              : GrauVia_GrauVia.BR_7A.value,
          notasPrivadas: i % 10 == 0
              ? '=NOTA_FORMULA_$i'
              : 'Nota determinística registro $i',
          criadoEm: DateTime.utc(2026, 1, 1),
        );
      });
      SharedPreferences.setMockInitialValues({
        'aresta_cadenas_v1': jsonEncode([
          for (final c in loteFixo) c.toMap(),
        ]),
      });
      final prefs = await SharedPreferences.getInstance();
      final repoCaderneta = RepositorioCadernetaLocal(preferencias: prefs);
      await repoCaderneta.inicializar();

      final vm = PerfilViewModel(
        repositorio: repoCaderneta,
        obterNomeDaVia: (uid) => 'Via $uid',
        obterGrauDaVia: (uid) => uid.endsWith('0') ? '7b' : '6ºsup',
        obterMetadadosDaVia: (uid) {
          final idxPico = int.parse(uid.substring(9, 11));
          final pico = picos[idxPico];
          return extrairMetaEscala(uid, pico.$1, pico.$2);
        },
        relogio: () => DateTime(2027, 1, 2),
      );
      addTearDown(vm.dispose);

      await tester.pumpWidget(
        TranslationProvider(
          child: MaterialApp(
            darkTheme: construirTemaEscuro(),
            themeMode: ThemeMode.dark,
            home: CadernetaPage(viewModel: vm),
          ),
        ),
      );
      await tester.pump();

      expect(vm.totalCadenasBruto, equals(1500));
      expect(vm.anosDisponiveisFiltro, equals([2026, 2025, 2024, 2023]));
      expect(vm.picosDisponiveisFiltro, hasLength(5));

      // Filtra combinando Ano 2026 (i % 4 == 3) + Pico Serra do Cipó (i % 5 == 0)
      // Solução de i ≡ 3 (mod 4) e i ≡ 0 (mod 5) -> i ≡ 15 (mod 20) -> 1500 / 20 = 75 registros exatos!
      vm.alternarAnoFiltro(2026);
      vm.alternarPicoFiltro('crqEscala00001');
      await tester.pump();

      expect(vm.historicoCadenas, hasLength(75));
      expect(
        vm.textoBannerFiltroAtivo,
        equals('Mostrando 75 de 1500 registros'),
      );

      // Exporta os 1.500 registros completos (> 200 -> caminho real via Isolate.run!)
      final status = await tester.runAsync(
        () => vm.exportarCsvCaderneta(),
      );
      await tester.pump();

      expect(status, isNotNull);
      expect(shareFake.arquivosCsvCompartilhados, hasLength(1));
      expect(
        shareFake.arquivosCsvCompartilhados.single.nomeArquivo,
        equals('aresta_caderneta_2027-01-02.csv'),
      );

      final texto = utf8.decode(
        shareFake.arquivosCsvCompartilhados.single.bytesCsv.sublist(3),
      );
      final linhas = texto
          .split('\r\n')
          .where((l) => l.isNotEmpty)
          .toList(growable: false);
      // 1 cabeçalho canônico + 1.500 linhas de ascensão
      expect(linhas, hasLength(1501));
      expect(linhas.first, equals(cabecalhoCanonicoCsvCaderneta));
      expect(texto, contains('"\'=NOTA_FORMULA_0"'));
    },
  );
}

MetadadosViaCaderneta extrairMetaEscala(
  String uid,
  String croquiUid,
  String nomePico,
) => MetadadosViaCaderneta(
  nomeVia: 'Via $uid',
  grauOficial: uid.endsWith('0') ? '7b' : '6ºsup',
  nomeSetor: 'Setor ${uid.substring(11)}',
  nomePico: nomePico,
  croquiUid: croquiUid,
);
