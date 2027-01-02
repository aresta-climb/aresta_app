// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:feedback/feedback.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import 'package:frontend/application_managers/feedback/caso_uso_enviar_feedback.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/constants/legal_version.g.dart';
import 'package:frontend/data/modelos/cadena.dart';
import 'package:frontend/data/modelos/tipo_ascensao.dart';
import 'package:frontend/data/modelos/tipo_escalada.dart';
import 'package:frontend/main.dart';
import 'package:frontend/navigation/arvore_navegacao.dart';
import 'package:frontend/navigation/localizador_destino_uid.dart';
import 'package:frontend/pages/hub_perfil_caderneta.dart';
import 'package:frontend/services/avaliacao_loja/armazenamento_avaliacao_loja.dart';
import 'package:frontend/services/avaliacao_loja/orquestrador_avaliacao_loja.dart';
import 'package:frontend/services/avaliacao_loja/resolvedor_url_loja.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/feedback/feedback_metadata_collector.dart';
import 'package:frontend/services/feedback/feedback_queue_service.dart';
import 'package:frontend/services/feedback/gravador_breadcrumbs.dart';
import 'package:frontend/services/firebase/remote_config.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/services/http/cliente_http_aresta.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/view/view_models/comunidade_view_model.dart';
import 'package:frontend/view/view_models/hub_perfil_caderneta_view_model.dart';
import 'package:frontend/view/view_models/orquestrador_sincronizacao_abertura_view_model.dart';
import 'package:frontend/view/view_models/registro_cadena_view_model.dart';
import 'package:frontend/widgets/caderneta/modal_registro_cadena.dart';
import 'package:frontend/widgets/modal_beta_aberto.dart';

import '../fakes/canal_avaliacao_loja_fake.dart';
import '../fakes/cliente_cadenas_supabase_fake.dart';
import '../fakes/cliente_http_fake.dart';
import '../fakes/fabrica_servicos_reais_teste.dart';
import '../fakes/geolocator_platform_fake.dart';
import '../fakes/path_provider_platform_fake.dart';
import '../fakes/plataforma_lancador_url_fake.dart';
import '../fakes/telemetria_service_fake.dart';
import '../fakes/workmanager_fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Jornada ponta a ponta — Avaliação não invasiva nas lojas (PMA-0056)', () {
    late Directory tempDir;
    late PathProviderPlatform pathProviderOriginal;
    late UrlLauncherPlatform urlLauncherOriginal;
    late PlataformaLancadorUrlFake lancadorUrlFake;
    late RemoteConfigService remoteConfig;
    late TelemetriaServiceFake telemetriaFake;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      tempDir = await Directory.systemTemp.createTemp('avaliacao_loja_e2e_');
      pathProviderOriginal = PathProviderPlatform.instance;
      PathProviderPlatform.instance = PathProviderPlatformFake(tempDir.path);
      GeolocatorPlatform.instance = GeolocatorPlatformFake();
      urlLauncherOriginal = UrlLauncherPlatform.instance;
      lancadorUrlFake = PlataformaLancadorUrlFake();
      UrlLauncherPlatform.instance = lancadorUrlFake;
      remoteConfig = criarRemoteConfigRealTeste(
        instalarComoInstanciaGlobal: true,
      ).servico;
      telemetriaFake = TelemetriaServiceFake();
      TelemetryService.instance = telemetriaFake;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('dev.fluttercommunity.plus/connectivity_status'),
            (MethodCall call) async => null,
          );
    });

    tearDown(() async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('dev.fluttercommunity.plus/connectivity_status'),
            null,
          );
      UrlLauncherPlatform.instance = urlLauncherOriginal;
      PathProviderPlatform.instance = pathProviderOriginal;
      TelemetryService.resetForTesting();
      OrquestradorAvaliacaoLoja.redefinirParaTestes();
      RepositorioCadernetaLocal.instancia = null;
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    testWidgets(
      'exercita ciclo completo real: dias de uso via MyApp, croquis em 3 dias, retorno calmo vs Guardião, nova cadena vs tentativa/edição, atrito de feedback (14d), contexto especial e silêncio 365d via atalhos passivos',
      (tester) async {
        var relogio = DateTime(2026, 12, 10, 9, 0);
        var versaoApp = '0.8.0';

        final armazenamento = ArmazenamentoAvaliacaoLoja(
          relogioLocal: () => relogio,
        );
        final canalFake = CanalAvaliacaoLojaFake();
        final breadcrumbs = GravadorBreadcrumbs.instance..limpar();
        breadcrumbs.registrar(
          evento: 'navegar_aba',
          parametros: {'acao': 'explorar'},
        );
        breadcrumbs.registrar(
          evento: 'abrir_croqui',
          parametros: {'id_croqui': 'cipo'},
        );

        final orquestrador = OrquestradorAvaliacaoLoja(
          armazenamento: armazenamento,
          remoteConfig: remoteConfig,
          telemetria: telemetriaFake,
          canal: canalFake,
          breadcrumbs: breadcrumbs,
          verificarOnline: () async => true,
          obterVersaoApp: () async => versaoApp,
          relogioLocal: () => relogio,
          relogioUtc: () => relogio.toUtc(),
          ehIosOverride: false,
          emAmbienteTesteOverride: false,
        );
        OrquestradorAvaliacaoLoja.instancia = orquestrador;

        final editor = EditorDeCroqui();
        final datasetRepo = DatasetRepository(editorDeCroqui: editor);
        final clienteHttp = ClienteHttpAresta.paraTestes(
          ClienteHttpFake(manipulador: (_) async => http.Response('', 304)),
        );
        final syncService = SyncService(
          datasetRepository: datasetRepo,
          client: clienteHttp,
          registrarComoInstanciaGlobal: false,
        );
        final prefs = await SharedPreferences.getInstance();
        final repoCaderneta = RepositorioCadernetaLocal(
          preferencias: prefs,
          clienteCadenas: ClienteCadenasFake(),
        );
        await repoCaderneta.inicializar();
        RepositorioCadernetaLocal.instancia = repoCaderneta;

        final croquiCipo = Croqui(
          id: 'serra_do_cipo',
          uid: 'CrqE2eAval0001',
          nome: 'Serra do Cipó',
          picos: [
            Pico(
              nome: 'Serra do Cipó',
              setoresOuGrupos: [
                SetorOuGrupo(
                  setor: ArquivoSetor(
                    conteudo: Setor(
                      uid: 'SetE2eAval0001',
                      nome: 'Setor Principal',
                      escaladas: [
                        Escalada(
                          uid: 'ViaE2eAval0001',
                          viaEsportiva: ViaEsportiva(nome: 'Via E2E'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        );

        // 1. Dias de uso do aplicativo via ciclo de vida real do MyApp (Dia 1 e Dia 2)
        await tester.pumpWidget(
          MyApp(
            datasetRepo: datasetRepo,
            syncService: syncService,
            syncDinamicoService: null,
            needsMigration: false,
            remoteConfigService: remoteConfig,
            acceptedLegalVersion: kLegalVersion,
          ),
        );
        await tester.pump();
        await tester.runAsync(() => pumpEventQueue());

        // Abre croqui no Dia 1 via orquestrador de domínio
        final resDia1 = await tester.runAsync(
          () => resolverAberturaCroquiDominio(
            datasetRepo,
            'serra_do_cipo',
            origem: 'home',
            croquiPrecarregado: croquiCipo,
          ),
        );
        expect(resDia1!.sucesso, isTrue);

        // Dia 2: retorno ao primeiro plano (resumed) + 2º dia de croqui
        relogio = DateTime(2026, 12, 11, 10, 0);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.runAsync(() async {
          await pumpEventQueue();
          await resolverAberturaCroquiDominio(
            datasetRepo,
            'serra_do_cipo',
            origem: 'explorar',
            croquiPrecarregado: croquiCipo,
          );
        });

        // Dia 3: abertura de via por UID (Busca Global / Deep Link / Caderneta)
        relogio = DateTime(2026, 12, 12, 11, 0);
        await tester.runAsync(() async {
          final destino = await LocalizadorDestinoUid(
            datasetRepo: datasetRepo,
          ).localizar('ViaE2eAval0001');
          expect(destino, isNotNull);
        });

        final estadoDias = await tester.runAsync(
          () => armazenamento.carregarEstado(),
        );
        expect(estadoDias!.diasUsoApp, ['2026-12-10', '2026-12-11']);
        expect(
          estadoDias.diasUsoCroqui,
          ['2026-12-10', '2026-12-11', '2026-12-12'],
        );

        // 2. Retorno de croqui com Guardião de Saída (suprimido) vs Retorno calmo (disparado)
        final treeController = TreeNavigationWrapper.currentTreeController!;
        const picoNode = PicoNode(cragId: 'serra_do_cipo', parent: HomeNode());
        treeController.navigateTo(picoNode);
        await tester.pump();

        VoidCallback? prosseguirGuardiao;
        treeController.registrarInterceptadorSaida(picoNode, (prosseguir) {
          prosseguirGuardiao = prosseguir;
          return true;
        });
        treeController.goHome();
        prosseguirGuardiao!();
        await tester.runAsync(() => pumpEventQueue());
        expect(canalFake.chamadasSolicitar, 0);
        expect(
          telemetriaFake.recordedParams['acao_avaliacao_loja']?['motivo'],
          'guardiao_saida',
        );

        telemetriaFake.clear();
        treeController.navigateTo(picoNode);
        await tester.pump();
        treeController.goBack();
        await tester.runAsync(() => pumpEventQueue());
        expect(canalFake.chamadasSolicitar, 1);
        expect(
          telemetriaFake.recordedParams['acao_avaliacao_loja']?['acao'],
          'solicitar_nativo',
        );
        expect(
          telemetriaFake.recordedParams['acao_avaliacao_loja']?['gatilho'],
          'retorno_croqui',
        );
        expect(
          telemetriaFake.recordedParams['acao_avaliacao_loja']?['trilha_acoes'],
          'navegar_aba:explorar>abrir_croqui',
        );

        // 3. Trava de mesma versão bloqueia após 130 dias; ao subir versão para 0.9.0, nova cadena dispara gatilho cadena
        relogio = DateTime(2027, 4, 22, 10, 0);
        telemetriaFake.clear();
        treeController.navigateTo(picoNode);
        await tester.pump();
        treeController.goBack();
        await tester.runAsync(() => pumpEventQueue());
        expect(canalFake.chamadasSolicitar, 1);
        expect(
          telemetriaFake.recordedParams['acao_avaliacao_loja']?['motivo'],
          'mesma_versao',
        );

        // Desmonta MyApp para exercitar os modais e telas de UI diretamente
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 4));

        versaoApp = '0.9.0';
        final cadenaPrevia = Cadena.criar(
          escaladaUid: 'ViaE2eAval0001',
          dataAscensao: DateTime(2026, 12, 1),
          tipoAscensao: TipoAscensao.trabalhado,
          tipoEscalada: TipoEscalada.guiado,
          tentativas: 2,
        );
        await repoCaderneta.salvarCadena(cadenaPrevia);

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: Scaffold(
              body: Builder(
                builder: (ctx) => Column(
                  children: [
                    ElevatedButton(
                      onPressed: () => exibirModalRegistroCadena(
                        ctx,
                        construtorViewModel: () => RegistroCadenaViewModel(
                          escaladaUid: 'ViaE2eAval0001',
                          nomeEscalada: 'Via E2E',
                          tipoAscensaoPadrao: TipoAscensao.tentativa,
                          repositorio: repoCaderneta,
                        ),
                      ),
                      child: const Text('Nova Tentativa'),
                    ),
                    ElevatedButton(
                      onPressed: () => exibirModalRegistroCadena(
                        ctx,
                        construtorViewModel: () =>
                            RegistroCadenaViewModel.paraEdicao(
                              cadena: cadenaPrevia,
                              nomeEscalada: 'Via E2E',
                              repositorio: repoCaderneta,
                            ),
                      ),
                      child: const Text('Editar Cadena'),
                    ),
                    ElevatedButton(
                      onPressed: () => exibirModalRegistroCadena(
                        ctx,
                        construtorViewModel: () => RegistroCadenaViewModel(
                          escaladaUid: 'ViaE2eAval0001',
                          nomeEscalada: 'Via E2E',
                          tipoAscensaoPadrao: TipoAscensao.flash,
                          repositorio: repoCaderneta,
                        ),
                      ),
                      child: const Text('Nova Cadena'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        // Tentativa e edição não disparam convite nativo nem incrementam totalCadenas
        await tester.tap(find.text('Nova Tentativa'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('btn_salvar_cadena')));
        await tester.pumpAndSettle();
        expect(canalFake.chamadasSolicitar, 1);

        await tester.tap(find.text('Editar Cadena'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('btn_salvar_cadena')));
        await tester.pumpAndSettle();
        expect(canalFake.chamadasSolicitar, 1);
        expect(
          (await tester.runAsync(() => armazenamento.carregarEstado()))!
              .totalCadenas,
          0,
        );

        // Nova cadena real (flash) fecha o modal e dispara gatilho cadena
        telemetriaFake.clear();
        await tester.tap(find.text('Nova Cadena'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('btn_salvar_cadena')));
        await tester.pumpAndSettle();
        await tester.runAsync(() => pumpEventQueue());
        expect(canalFake.chamadasSolicitar, 2);
        expect(
          telemetriaFake.recordedParams['acao_avaliacao_loja']?['gatilho'],
          'cadena',
        );
        expect(
          (await tester.runAsync(() => armazenamento.carregarEstado()))!
              .totalCadenas,
          1,
        );

        // 4. Envio de feedback ativa pausa de atrito recente (14 dias)
        versaoApp = '0.10.0';
        relogio = DateTime(2027, 9, 1, 10, 0);
        final casoUsoFeedback = SubmitFeedbackUseCase(
          metadataCollector: FeedbackMetadataCollector(
            getNavigationTreeOverride: () => 'Home',
            getUuidOverride: () => 'uuid-e2e-atrito',
            getAppInstanceIdOverride: () async => 'inst-e2e',
            getPackageInfoOverride: () async => PackageInfo(
              appName: 'Aresta Climb',
              packageName: 'com.arestaclimb.app',
              version: versaoApp,
              buildNumber: '10',
            ),
            getConnectivityOverride: () async => [ConnectivityResult.wifi],
            getOSOverride: () => 'android',
            getCragIdOverride: () => null,
            getDocsPathOverride: () async => tempDir.path,
            getTempCachePathOverride: () async => tempDir.path,
          ),
          queueService: FeedbackQueueService(
            getSupportDirectoryOverride: () async => tempDir,
            workmanager: WorkmanagerFake(),
          ),
          telemetryService: telemetriaFake,
          processarFilaImediatamente: () async => true,
        );

        late BuildContext ctxFeedback;
        await tester.pumpWidget(
          BetterFeedback(
            child: MaterialApp(
              theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
              home: Builder(
                builder: (ctx) {
                  ctxFeedback = ctx;
                  return const Scaffold(body: Text('Host Feedback'));
                },
              ),
            ),
          ),
        );
        await tester.runAsync(
          () => casoUsoFeedback.execute(
            ctxFeedback,
            UserFeedback(
              text: 'Bug no croqui',
              screenshot: Uint8List.fromList([1, 2]),
              extra: {'tipo_feedback': 'app'},
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 5 dias depois ainda dentro da pausa de 14 dias -> suprimido por atrito_recente
        relogio = DateTime(2027, 9, 6, 10, 0);
        telemetriaFake.clear();
        expect(
          await tester.runAsync(
            () => orquestrador.avaliarEDispararSeElegivel(
              gatilho: GatilhoAvaliacaoLoja.retornoCroqui,
              contexto: orquestrador.construirContextoAtual(),
            ),
          ),
          isFalse,
        );
        expect(
          telemetriaFake.recordedParams['acao_avaliacao_loja']?['motivo'],
          'atrito_recente',
        );

        // 5. Contexto especial (modo experimental + aviso de versão) bloqueia com modo_especial
        relogio = DateTime(2027, 9, 21, 10, 0);
        editor.isExperimentalMode.value = true;
        telemetriaFake.clear();
        expect(
          await tester.runAsync(
            () => orquestrador.avaliarEDispararSeElegivel(
              gatilho: GatilhoAvaliacaoLoja.retornoCroqui,
              contexto: orquestrador.construirContextoAtual(),
            ),
          ),
          isFalse,
        );
        expect(
          telemetriaFake.recordedParams['acao_avaliacao_loja']?['motivo'],
          'modo_especial',
        );
        editor.isExperimentalMode.value = false;

        final fonteAviso = Object();
        OrquestradorAvaliacaoLoja.registrarAvisoVersaoAtivo(
          fonteAviso,
          ativo: true,
        );
        telemetriaFake.clear();
        expect(
          await tester.runAsync(
            () => orquestrador.avaliarEDispararSeElegivel(
              gatilho: GatilhoAvaliacaoLoja.retornoCroqui,
              contexto: orquestrador.construirContextoAtual(),
            ),
          ),
          isFalse,
        );
        expect(
          telemetriaFake.recordedParams['acao_avaliacao_loja']?['motivo'],
          'modo_especial',
        );
        OrquestradorAvaliacaoLoja.registrarAvisoVersaoAtivo(
          fonteAviso,
          ativo: false,
        );

        // 6. Atalhos passivos em HubPerfilCadernetaPage (comunidade) e ModalBetaAberto (modal_beta)
        //    abrem a loja (com fallback HTTPS no Android) e silenciam convites automáticos por 365 dias
        lancadorUrlFake.aoAbrirUrl = (url, _) async =>
            url == ResolvedorUrlLoja.urlPlayStoreHttpsAndroid;
        final auth = (await criarAutenticacaoRealTeste(
          repositorio: repoCaderneta,
          instalarComoInstanciaGlobal: true,
        )).servico;

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: Scaffold(
              body: HubPerfilCadernetaPage(
                construtorViewModel: () =>
                    HubPerfilCadernetaViewModel.comCatalogo(
                      repositorio: repoCaderneta,
                      servicoAutenticacao: auth,
                      datasetRepo: datasetRepo,
                    ),
                construtorComunidadeViewModel: () =>
                    ComunidadeViewModel.doServico(servico: remoteConfig),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final cardAvaliar = find.byKey(
          const Key('item_comunidade_avaliar_loja'),
        );
        await tester.drag(
          find.descendant(
            of: find.byType(HubPerfilCadernetaPage),
            matching: find.byType(Scrollable),
          ),
          const Offset(0, -600),
        );
        await tester.pumpAndSettle();
        await tester.ensureVisible(cardAvaliar);
        telemetriaFake.clear();
        await tester.tap(cardAvaliar);
        await tester.pumpAndSettle();

        expect(lancadorUrlFake.urlsAbertas, [
          ResolvedorUrlLoja.urlPlayStoreMarketAndroid,
          ResolvedorUrlLoja.urlPlayStoreHttpsAndroid,
        ]);
        expect(
          telemetriaFake.recordedParams['acao_avaliacao_loja'],
          {
            'acao': 'abrir_loja_manual',
            'origem': 'comunidade',
            'plataforma': 'android',
            'sucesso': 'true',
          },
        );

        // Após clique manual, convite automático permanece silenciado por 365 dias
        relogio = DateTime(2027, 10, 1, 10, 0);
        telemetriaFake.clear();
        expect(
          await tester.runAsync(
            () => orquestrador.avaliarEDispararSeElegivel(
              gatilho: GatilhoAvaliacaoLoja.retornoCroqui,
              contexto: orquestrador.construirContextoAtual(),
            ),
          ),
          isFalse,
        );
        expect(
          telemetriaFake.recordedParams['acao_avaliacao_loja']?['motivo'],
          'pos_clique_manual',
        );

        // Botão secundário no ModalBetaAberto também abre a loja com origem modal_beta sem fechar o modal
        lancadorUrlFake.urlsAbertas.clear();
        telemetriaFake.clear();
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: Scaffold(
              body: Builder(
                builder: (ctx) => ElevatedButton(
                  onPressed: () => exibirModalBetaAberto(ctx),
                  child: const Text('Abrir Modal Beta'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Abrir Modal Beta'));
        await tester.pumpAndSettle();
        final btnModalBeta = find.byKey(
          const Key('btn_avaliar_loja_modal_beta'),
        );
        await tester.ensureVisible(btnModalBeta);
        await tester.tap(btnModalBeta);
        await tester.pumpAndSettle();
        expect(find.byType(ModalBetaAberto), findsOneWidget);
        expect(
          telemetriaFake.recordedParams['acao_avaliacao_loja'],
          {
            'acao': 'abrir_loja_manual',
            'origem': 'modal_beta',
            'plataforma': 'android',
            'sucesso': 'true',
          },
        );
        expect(canalFake.chamadasSolicitar, 2);
      },
    );
  });
}
