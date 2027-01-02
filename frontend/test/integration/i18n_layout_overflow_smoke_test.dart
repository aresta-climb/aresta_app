// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/data/modelos/cadena.dart';
import 'package:frontend/data/modelos/dados_cartao_compartilhamento.dart';
import 'package:frontend/data/modelos/interacao_via.dart';
import 'package:frontend/data/modelos/item_fila_interacao.dart';
import 'package:frontend/data/modelos/perfil_escalador.dart';
import 'package:frontend/data/modelos/tipo_ascensao.dart';
import 'package:frontend/data/modelos/tipo_escalada.dart';
import 'package:frontend/i18n/generated/strings.g.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/pages/caderneta.dart';
import 'package:frontend/pages/configuracoes.dart';
import 'package:frontend/pages/conta_exclusao_agendada.dart';
import 'package:frontend/pages/excluir_conta.dart';
import 'package:frontend/pages/explorar.dart';
import 'package:frontend/pages/home.dart';
import 'package:frontend/pages/hub_perfil_caderneta.dart';
import 'package:frontend/pages/login.dart';
import 'package:frontend/pages/mapa_global.dart';
import 'package:frontend/pages/meus_croquis.dart';
import 'package:frontend/pages/pico.dart';
import 'package:frontend/pages/sobre_time.dart';
import 'package:frontend/pages/termos_de_uso.dart';
import 'package:frontend/pages/via.dart';
import 'package:frontend/services/autenticacao/servico_autenticacao.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';
import 'package:frontend/services/clima/servico_clima_altimetria.dart';
import 'package:frontend/services/comunidade/repositorio_interacoes_via.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/firebase/remote_config.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/preferencias/controlador_exploracao_clima_beta.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/theme/temas.dart';
import 'package:frontend/utils/filtro_grau_escalada.dart';
import 'package:frontend/view/function_library/biblioteca_funcoes_comuns.dart';
import 'package:frontend/view/function_library/funcoes_caderneta.dart';
import 'package:frontend/view/view_models/comunidade_view_model.dart';
import 'package:frontend/view/view_models/configuracoes_view_model.dart';
import 'package:frontend/view/view_models/explorar_view_model.dart';
import 'package:frontend/view/view_models/home_view_model.dart';
import 'package:frontend/view/view_models/hub_perfil_caderneta_view_model.dart';
import 'package:frontend/view/view_models/login_view_model.dart';
import 'package:frontend/view/view_models/mapa_global_view_model.dart';
import 'package:frontend/view/view_models/meus_croquis_view_model.dart';
import 'package:frontend/view/view_models/perfil_view_model.dart';
import 'package:frontend/view/view_models/pico_view_model.dart';
import 'package:frontend/view/view_models/via_view_model.dart';
import 'package:frontend/widgets/bottom_sheets/modal_croqui_sem_conexao.dart';
import 'package:frontend/widgets/caderneta/modal_registro_cadena.dart';
import 'package:frontend/widgets/compartilhamento/modal_compartilhamento_entidade.dart';
import 'package:frontend/widgets/configuracoes/dialogo_conexao_editor.dart';
import 'package:frontend/widgets/explorar/botao_camada_clima_mapa.dart';
import 'package:frontend/widgets/explorar/modal_filtros_ordenacao_explorar.dart';
import 'package:frontend/widgets/folha_estimativa_viagem_pico.dart';
import 'package:frontend/widgets/modal_beta_aberto.dart';
import 'package:frontend/widgets/modal_confirmacao_previa_experimental.dart';
import 'package:frontend/widgets/modal_confirmacao_saida.dart';
import 'package:frontend/widgets/modal_sessao_experimental_encerrada.dart';
import 'package:frontend/widgets/painel_filtros_indice.dart';
import 'package:frontend/widgets/perfil/dialogos_hub_perfil.dart';
import 'package:frontend/widgets/via/bolha_alerta_seguranca_via.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter_platform_interface/google_maps_flutter_platform_interface.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../fakes/cliente_clima_altimetria_fake.dart';
import '../fakes/geolocator_platform_fake.dart';
import '../fakes/google_maps_platform_fake.dart';
import '../fakes/telemetria_service_fake.dart';
import '../fakes/fabrica_servicos_reais_teste.dart';
import '../fakes/cliente_cadenas_supabase_fake.dart';
import '../fakes/cliente_interacoes_comunidade_supabase_fake.dart';
import '../fakes/leitor_comunidade_dinamica_fake.dart';
import '../fakes/path_provider_platform_fake.dart';
import '../fakes/asset_bundle_fake.dart';
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const idiomasEstresse = <IdiomaApp>[
    IdiomaApp.arabe,
    IdiomaApp.alemao,
    IdiomaApp.japones,
  ];

  late Directory tempDir;
  late DatasetRepository repo;
  late SyncService syncService;
  late EditorDeCroqui editor;
  late RepositorioCadernetaLocal caderneta;
  late ServicoAutenticacaoLocal auth;
  late RepositorioInteracoesViaMemoria repoInteracoes;
  late GoogleMapsFlutterPlatform plataformaMapaOriginal;
  late RemoteConfigService remoteConfigReal;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    PackageInfo.setMockInitialValues(
      appName: 'Aresta Climb',
      packageName: 'com.arestaclimb.app',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );
    await ControladorIdiomaApp.garantirFormatacaoDatasInicializada();
    remoteConfigReal = criarRemoteConfigRealTeste(
      instalarComoInstanciaGlobal: true,
    ).servico;
    TelemetryService.instance = TelemetriaServiceFake();
    tempDir = await Directory.systemTemp.createTemp('i18n_overflow_smoke_');
    PathProviderPlatform.instance = PathProviderPlatformFake(tempDir.path);
    GeolocatorPlatform.instance = GeolocatorPlatformFake();
    plataformaMapaOriginal = GoogleMapsFlutterPlatform.instance;
    GoogleMapsFlutterPlatform.instance = GoogleMapsPlatformFake();
    ControladorExploracaoClimaBeta.instancia.restaurarPadraoEmMemoria();
    ServicoClimaAltimetria.instancia = ServicoClimaAltimetria(
      armazenamento: ArmazenamentoClimaMemoriaFake(),
      fonteRemota: ClienteClimaAltimetriaFake(),
    );
    final prefs = await SharedPreferences.getInstance();
    caderneta = RepositorioCadernetaLocal(
      preferencias: prefs,
      clienteCadenas: ClienteCadenasFake(),
    );
    await caderneta.inicializar();
    RepositorioCadernetaLocal.instancia = caderneta;
    auth = (await criarAutenticacaoRealTeste(
      repositorio: caderneta,
      instalarComoInstanciaGlobal: true,
    )).servico;
    final clienteFila = ClienteInteracoesComunidadeFake()
      ..semearItens([
        ItemFilaInteracao.alertaSeguranca(
          picoId: 'serra_do_cipo',
          autorIdPublico: 'autSmokeI18n01',
          autorNomePublico: 'Escalador Internacional',
          escaladaUid: 'EscSmk00000001',
          alertaAlvoUid: 'altI18nFaun001',
          categoriaAlerta: CategoriaAlertaSeguranca.fauna,
          detalhe: 'Ninho de marimbondos no 4º grampo com exposição moderada.',
          criadoEm: DateTime.utc(2026, 12, 20, 10),
        ),
      ]);
    repoInteracoes = RepositorioInteracoesViaMemoria(
      repositorioCaderneta: caderneta,
      servicoAutenticacao: auth,
      clienteFila: clienteFila,
      leitorComunidade: LeitorComunidadeDinamicaFake(),
      preferencias: prefs,
    );
    RepositorioInteracoesViaMemoria.instancia = repoInteracoes;
    editor = EditorDeCroqui();
    repo = DatasetRepository(editorDeCroqui: editor);
    syncService = SyncService(datasetRepository: repo);
    ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
  });

  tearDown(() async {
    GoogleMapsFlutterPlatform.instance = plataformaMapaOriginal;
    ServicoAutenticacaoLocal.redefinirParaTestes();
    RepositorioInteracoesViaMemoria.redefinirParaTestes();
    RepositorioCadernetaLocal.instancia = null;
    ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  Widget montarComIdioma(
    IdiomaApp idioma,
    Widget pagina, {
    TargetPlatform? plataforma,
  }) {
    final temaBase = construirTemaEscuro();
    return TranslationProvider(
      child: MaterialApp(
        locale: idioma.locale,
        supportedLocales: AppLocaleUtils.supportedLocales,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: plataforma != null
            ? temaBase.copyWith(platform: plataforma)
            : temaBase,
        home: pagina,
      ),
    );
  }

  for (final idioma in idiomasEstresse) {
    testWidgets(
      'renderiza telas principais sem overflow em 360x800 no idioma ${idioma.codigoIso} (${idioma.ehRtl ? "RTL" : "LTR"})',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final errosFlutter = <FlutterErrorDetails>[];
        final handlerOriginal = FlutterError.onError;
        FlutterError.onError = (details) {
          errosFlutter.add(details);
        };

        try {
          ControladorIdiomaApp.instancia.definirIdiomaEmMemoria(idioma);

          final escalada = Escalada(
            uid: 'EscSmk00000001',
            viaEsportiva: ViaEsportiva(
              nome: 'Aresta do Sol',
              dificuldade: GrauVia_GrauVia.BR_7A,
              destaque: true,
              extensao: 22,
              quantidadeProtecoesIntermediarias: 8,
              quantidadeProtecoesParada: 2,
              descricao: 'Linha clássica em calcário vertical.',
            ),
          );
          final setor = Setor(
            uid: 'SetSmk00000001',
            nome: 'Setor Principal',
            descricao: 'Aproximação de 10 minutos.',
            escaladas: [escalada],
          );
          final pico = Pico(
            nome: 'Serra do Cipó',
            cidade: 'Santana do Riacho',
            estado: 'MG',
            setoresOuGrupos: [
              SetorOuGrupo(setor: ArquivoSetor(conteudo: setor)),
            ],
          );
          final croqui = Croqui(
            id: 'serra_do_cipo',
            uid: 'CrqSmk00000001',
            idiomaOriginal: 'pt-BR',
            picos: [pico],
          );

          repo.activeDataset.value = ConjuntoDadosCroqui(
            picosBaixados: [
              ResumoPico(
                id: 'serra_do_cipo',
                nome: 'Serra do Cipó',
                local: 'Santana do Riacho, MG',
                isDownloaded: true,
                pico: pico,
                croqui: croqui,
              ),
            ],
            picosDisponiveis: [
              ResumoPico(
                id: 'serra_do_cipo',
                nome: 'Serra do Cipó',
                local: 'Santana do Riacho, MG',
                isDownloaded: true,
                pico: pico,
                croqui: croqui,
              ),
            ],
            croquisBaixados: [croqui],
          );

          // 1. Home
          await tester.pumpWidget(
            montarComIdioma(
              idioma,
              HomePage(
                viewModel: HomeViewModel(
                  datasetRepo: repo,
                  syncService: syncService,
                ),
                onSwitchTab: (_) {},
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 200));
          final dirAtual = Directionality.of(
            tester.element(find.byType(HomePage)),
          );
          expect(
            dirAtual,
            idioma.ehRtl ? TextDirection.rtl : TextDirection.ltr,
          );

          // 2. ExplorarPage
          await tester.pumpWidget(
            montarComIdioma(
              idioma,
              ExplorarPage(
                viewModel: ExplorarViewModel(
                  repositorioDataset: repo,
                  servicoSincronizacao: syncService,
                ),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 200));

          // 3. PicoDetailsPage
          await tester.pumpWidget(
            montarComIdioma(
              idioma,
              PicoDetailsPage(
                viewModel: PicoViewModel(
                  pico: pico,
                  croqui: croqui,
                  cragId: 'serra_do_cipo',
                  datasetRepo: repo,
                ),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 200));

          // 4. ViaPage
          await tester.pumpWidget(
            montarComIdioma(
              idioma,
              ViaPage(
                escalada: escalada,
                cragId: 'serra_do_cipo',
                pico: pico,
                setor: setor,
                croqui: croqui,
                viewModel: ViaViewModel(
                  escalada: escalada,
                  cragId: 'serra_do_cipo',
                  croqui: croqui,
                ),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 200));

          // 5. SettingsPage
          await tester.pumpWidget(
            montarComIdioma(
              idioma,
              SettingsPage(
                viewModel: SettingsViewModel(
                  datasetRepo: repo,
                  editorDeCroqui: editor,
                ),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 200));

          // 6. TermsOfUsePage (1o acesso com seletor compacto)
          await tester.pumpWidget(
            montarComIdioma(
              idioma,
              TermsOfUsePage(
                onAccepted: () {},
                showAcceptButton: true,
                assetBundle: AssetBundleFake(textoPadrao: '### Legal\n[Privacy](#privacy-policy)'),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 200));
          expect(find.byKey(const Key('seletor_idioma_termos')), findsOneWidget);

          // 7. MapaGlobalPage clássico (sem Globo 3D)
          await tester.pumpWidget(
            montarComIdioma(
              idioma,
              MapaGlobalPage(
                construtorViewModel: () => MapaGlobalViewModel(
                  repositorioDataset: repo,
                  servicoSincronizacao: syncService,
                ),
                carregadorIconePino: (
                  _, {
                  int tamanho = 85,
                  aoFalharAsset,
                }) async => BitmapDescriptor.defaultMarker,
                carregadorIconeRotulo: (_) async =>
                    BitmapDescriptor.defaultMarker,
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 200));

          // 8. LoginPage (iOS com Google + Apple + etapa OTP com countdown e banner de erro)
          final loginVm = LoginViewModel(servicoAutenticacao: auth);
          addTearDown(loginVm.dispose);
          await tester.pumpWidget(
            montarComIdioma(
              idioma,
              LoginPage(viewModel: loginVm),
              plataforma: TargetPlatform.iOS,
            ),
          );
          await tester.pump(const Duration(milliseconds: 200));
          expect(find.byKey(const Key('btn_login_apple')), findsOneWidget);
          loginVm.definirEmail('escalador@arestaclimb.com');
          await loginVm.solicitarCodigoEmail();
          await tester.pump(const Duration(milliseconds: 200));
          loginVm.definirCodigoOtp('000000');
          await loginVm.confirmarCodigoEmail();
          await tester.pump(const Duration(milliseconds: 200));
          expect(find.byKey(const Key('banner_erro_login')), findsOneWidget);

          // 9a. Barra inferior principal de 3 abas + HubPerfilCadernetaPage (desautenticado - PMA-0014)
          await tester.pumpWidget(
            montarComIdioma(
              idioma,
              Builder(
                builder: (ctx) => Scaffold(
                  body: HubPerfilCadernetaPage(
                    construtorViewModel: () =>
                        HubPerfilCadernetaViewModel.comCatalogo(
                          repositorio: caderneta,
                          servicoAutenticacao: auth,
                          datasetRepo: repo,
                        ),
                    construtorComunidadeViewModel: () =>
                        ComunidadeViewModel.doServico(
                          servico: remoteConfigReal,
                        ),
                  ),
                  bottomNavigationBar: buildPrimaryBottomNav(
                    ctx,
                    2,
                    (_) {},
                  ),
                ),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 200));
          expect(
            tester
                .widget<BottomNavigationBar>(find.byType(BottomNavigationBar))
                .items
                .length,
            equals(3),
          );
          expect(
            find.byKey(const Key('item_menu_entrar_conta')),
            findsOneWidget,
          );
          await tester.drag(
            find.descendant(
              of: find.byType(HubPerfilCadernetaPage),
              matching: find.byType(Scrollable),
            ),
            const Offset(0, -520),
          );
          await tester.pump(const Duration(milliseconds: 200));
          expect(
            find.byKey(const Key('item_comunidade_avaliar_loja')),
            findsOneWidget,
          );

          // Preparar perfil autenticado com cadenas e alertas para as telas de conta
          await caderneta.salvarPerfil(
            PerfilEscalador(
              autorIdPublico: 'autSmokeI18n01',
              autorNomePublico: 'Escalador Internacional 🧗',
              clubeAssociacao: 'Associação Mineira de Escalada (AME)',
              userId: 'usr_i18n_01',
              accessToken: 'jwt_i18n_01',
              refreshToken: 'ref_i18n_01',
              perfilRemotoConfirmado: true,
            ),
          );
          await caderneta.salvarCadena(
            Cadena(
              id: 'cad-i18n-001',
              userId: 'usr_i18n_01',
              escaladaUid: 'EscSmk00000001',
              dataAscensao: DateTime.utc(2026, 12, 22),
              tipoAscensao: TipoAscensao.flash,
              tipoEscalada: TipoEscalada.guiado,
              tentativas: 1,
              notasPrivadas:
                  'Crux técnico no segundo grampo; manter pé alto à direita antes do bote.',
            ),
          );
          await repoInteracoes.sincronizarMeusAlertasContribuidos();

          // 9b. HubPerfilCadernetaPage (autenticado com métricas + menu completo)
          await tester.pumpWidget(
            montarComIdioma(
              idioma,
              HubPerfilCadernetaPage(
                construtorViewModel: () => HubPerfilCadernetaViewModel.comCatalogo(
                  repositorio: caderneta,
                  servicoAutenticacao: auth,
                  datasetRepo: repo,
                ),
                construtorComunidadeViewModel: () =>
                    ComunidadeViewModel.doServico(
                      servico: remoteConfigReal,
                    ),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 200));
          expect(
            Directionality.of(
              tester.element(find.byType(HubPerfilCadernetaPage)),
            ),
            idioma.ehRtl ? TextDirection.rtl : TextDirection.ltr,
          );
          expect(
            find.byKey(const Key('btn_editar_perfil_hub')),
            findsOneWidget,
          );

          // 10. CadernetaPage (resumo, pirâmide, Meus Alertas e histórico)
          await tester.pumpWidget(
            montarComIdioma(
              idioma,
              CadernetaPage(
                construtorViewModel: () => PerfilViewModel.comCatalogo(
                  repositorio: caderneta,
                  repositorioInteracoes: repoInteracoes,
                  datasetRepo: repo,
                ),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 200));
          expect(find.byKey(const Key('item_meu_alerta_altI18nFaun001')), findsOneWidget);

          // 11. PaginaExcluirConta (totais reais > 0 e zona de perigo)
          await tester.pumpWidget(
            montarComIdioma(
              idioma,
              PaginaExcluirConta(
                nomePublico: 'Escalador Internacional 🧗',
                totalCadenas: 12,
                totalTentativas: 5,
                totalVias: 9,
                aoExecutarExclusao: () async => null,
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 200));
          expect(find.byKey(const Key('pagina_excluir_conta')), findsOneWidget);

          // 12. PaginaContaExclusaoAgendada (carência de 7 dias com data local)
          await caderneta.salvarPerfil(
            caderneta.obterPerfil().copyWith(
              exclusaoAgendadaEm: DateTime.utc(2027, 1, 3, 18, 30),
            ),
          );
          await tester.pumpWidget(
            montarComIdioma(
              idioma,
              PaginaContaExclusaoAgendada(servicoAutenticacao: auth),
            ),
          );
          await tester.pump(const Duration(milliseconds: 200));
          expect(
            find.byKey(const Key('pagina_conta_exclusao_agendada')),
            findsOneWidget,
          );
          expect(
            Directionality.of(
              tester.element(find.byType(PaginaContaExclusaoAgendada)),
            ),
            idioma.ehRtl ? TextDirection.rtl : TextDirection.ltr,
          );
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          FlutterError.onError = handlerOriginal;
        }

        expect(
          errosFlutter,
          isEmpty,
          reason:
              'Overflow ou erro de layout detectado em ${idioma.codigoIso}:\n'
              '${errosFlutter.map((e) => e.exceptionAsString()).join('\n')}',
        );
      },
    );
  }

  for (final idioma in const <IdiomaApp>[
    IdiomaApp.portugues,
    IdiomaApp.alemao,
    IdiomaApp.arabe,
  ]) {
    testWidgets(
      'renderiza diálogos, modais e telas secundárias sem overflow em tela estreita 320x640 no idioma ${idioma.codigoIso}',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final errosPorComponente = <String>[];
        final handlerOriginal = FlutterError.onError;
        String componenteAtual = '';
        FlutterError.onError = (details) {
          errosPorComponente.add(
            '[$componenteAtual] ${details.exceptionAsString()}',
          );
        };

        try {
          ControladorIdiomaApp.instancia.definirIdiomaEmMemoria(idioma);

          final explorarVm = ExplorarViewModel(
            repositorioDataset: repo,
            servicoSincronizacao: syncService,
          );
          explorarVm.definirFaixaGrauVia(
            OpcoesGrau.grausVia[2].valor,
            OpcoesGrau.grausVia[8].valor,
          );
          explorarVm.definirFaixaGrauBoulder(
            OpcoesGrau.grausBoulder[1].valor,
            OpcoesGrau.grausBoulder[6].valor,
          );
          addTearDown(explorarVm.dispose);

          final casos = <MapEntry<String, Widget>>[
            MapEntry(
              'DialogoConexaoEditor',
              Scaffold(
                body: Builder(
                  builder: (ctx) => DialogoConexaoEditor(
                    parentContext: ctx,
                    datasetRepo: repo,
                    syncService: syncService,
                  ),
                ),
              ),
            ),
            const MapEntry(
              'DialogoConfirmarExclusaoCadena',
              Scaffold(body: DialogoConfirmarExclusaoCadena()),
            ),
            const MapEntry(
              'DialogoConfirmarSaida',
              Scaffold(body: DialogoConfirmarSaida()),
            ),
            const MapEntry(
              'DialogoConfirmarExclusaoGuia',
              Scaffold(
                body: DialogoConfirmarExclusaoGuia(
                  nomePico: 'Pedra Grande de Igarapé — Setor Principal',
                ),
              ),
            ),
            const MapEntry(
              'ModalConfirmacaoPreviaExperimental',
              Scaffold(
                body: ModalConfirmacaoPreviaExperimental(
                  identificadorAlvo: 'ABCD-1234',
                ),
              ),
            ),
            const MapEntry(
              'ModalSessaoExperimentalEncerrada',
              Scaffold(body: ModalSessaoExperimentalEncerrada()),
            ),
            const MapEntry(
              'DialogoAvisoPrecisaoClima',
              Scaffold(body: DialogoAvisoPrecisaoClima()),
            ),
            MapEntry(
              'ModalCroquiSemConexao',
              Scaffold(
                body: Align(
                  alignment: Alignment.bottomCenter,
                  child: ModalCroquiSemConexao(
                    item: const ItemCatalogoBusca(
                      uid: 'EscSmk00000001',
                      tipo: 'escalada',
                      croquiUid: 'CrqSmk00000001',
                      idSlug: 'serra_do_cipo',
                      nome: 'Aresta do Sol Nascente',
                      escaladaGrau: '7a',
                      setorNome: 'Setor Principal da Serra',
                      picoNome: 'Serra do Cipó',
                      cidade: 'Santana do Riacho',
                      estado: 'MG',
                    ),
                    aoTentarNovamente: () async => false,
                  ),
                ),
              ),
            ),
            MapEntry(
              'ModalDadosPrivacidade',
              Scaffold(
                body: Align(
                  alignment: Alignment.bottomCenter,
                  child: ModalDadosPrivacidade(
                    autorIdPublico: 'autSmokeI18n01',
                    aoCopiarId: () {},
                    aoSolicitarExclusaoConta: () {},
                  ),
                ),
              ),
            ),
            MapEntry(
              'ModalConfirmacaoSaida',
              Scaffold(
                body: Align(
                  alignment: Alignment.bottomCenter,
                  child: ModalConfirmacaoSaida(
                    nomePico: 'Pedra Grande de Igarapé',
                    tamanhoFormatado: '14,8 MB',
                    onSalvar: () {},
                    onSairSemSalvar: () {},
                  ),
                ),
              ),
            ),
            const MapEntry(
              'ModalBetaAberto',
              Scaffold(
                body: Align(
                  alignment: Alignment.bottomCenter,
                  child: ModalBetaAberto(),
                ),
              ),
            ),
            MapEntry(
              'HubPerfilCadernetaPage (320 dp com atalho Avaliar na Loja)',
              HubPerfilCadernetaPage(
                construtorViewModel: () =>
                    HubPerfilCadernetaViewModel.comCatalogo(
                      repositorio: caderneta,
                      servicoAutenticacao: auth,
                      datasetRepo: repo,
                    ),
                construtorComunidadeViewModel: () =>
                    ComunidadeViewModel.doServico(
                      servico: remoteConfigReal,
                    ),
              ),
            ),
            const MapEntry(
              'FolhaEstimativaViagemPico',
              Scaffold(
                body: Align(
                  alignment: Alignment.bottomCenter,
                  child: FolhaEstimativaViagemPico(
                    tituloPico: 'Gruta da Lapinha — Lagoa Santa',
                    tempoMedio: '~1h 10min',
                    distanciaEstradaKm: '54.1 km',
                    latitudePico: -19.561,
                    longitudePico: -43.958,
                  ),
                ),
              ),
            ),
            const MapEntry(
              'ModalRegistroCadena',
              Scaffold(
                body: Align(
                  alignment: Alignment.bottomCenter,
                  child: ModalRegistroCadena(
                    escaladaUid: 'EscSmk00000001',
                    nomeEscalada: 'Aresta do Sol',
                  ),
                ),
              ),
            ),
            MapEntry(
              'ModalFiltrosOrdenacaoExplorar',
              Scaffold(
                body: Align(
                  alignment: Alignment.bottomCenter,
                  child: ModalFiltrosOrdenacaoExplorar(viewModel: explorarVm),
                ),
              ),
            ),
            MapEntry(
              'MeusCroquisPage',
              MeusCroquisPage(
                construtorViewModel: () => MeusCroquisViewModel(
                  datasetRepo: repo,
                  syncService: syncService,
                ),
              ),
            ),
            const MapEntry(
              'SobreTimePage',
              SobreTimePage(),
            ),
            const MapEntry(
              'ModalCompartilhamentoEntidade',
              Scaffold(
                body: Align(
                  alignment: Alignment.bottomCenter,
                  child: ModalCompartilhamentoEntidade(
                    dados: DadosCartaoCompartilhamento(
                      tipoEntidade: TipoEntidadeCompartilhavel.via,
                      idCroqui: 'serra_do_cipo',
                      uid: 'EscSmk00000001',
                      titulo: 'Aresta do Sol Nascente',
                      subtituloLocalizacao: 'Serra do Cipó • Setor Principal',
                      etiquetaCategoria: 'ESPORTIVA',
                      nomePico: 'Serra do Cipó',
                      grauDestaque: '7a',
                      ehClassica: true,
                      chipsResumo: ['22m', '8 proteções'],
                    ),
                  ),
                ),
              ),
            ),
            MapEntry(
              'PainelFiltrosIndice (aberto com filtros ativos)',
              Scaffold(
                body: PainelFiltrosIndice(
                  cragId: 'serra_do_cipo',
                  abaAtiva: 'Setores',
                  modalidadesDisponiveis: const ['Esportiva', 'Boulder'],
                  setoresDisponiveis: const ['Setor Principal', 'Paredão Norte'],
                  conquistadoresDisponiveis: const ['Escalador Teste'],
                  estadoUnificado: const EstadoFiltrosUnificado(
                    setores: {'Setor Principal'},
                    apenasClassicas: true,
                  ),
                  totalResultados: 4,
                  inicialmenteExpandido: true,
                ),
              ),
            ),
          ];

          for (final caso in casos) {
            componenteAtual = caso.key;
            await tester.pumpWidget(montarComIdioma(idioma, caso.value));
            await tester.pump(const Duration(milliseconds: 200));
            if (caso.key == 'ModalBetaAberto') {
              expect(
                find.byKey(const Key('btn_avaliar_loja_modal_beta')),
                findsOneWidget,
              );
            } else if (caso.key.startsWith('HubPerfilCadernetaPage')) {
              await tester.drag(
                find.descendant(
                  of: find.byType(HubPerfilCadernetaPage),
                  matching: find.byType(Scrollable),
                ),
                const Offset(0, -520),
              );
              await tester.pump(const Duration(milliseconds: 200));
              expect(
                find.byKey(const Key('item_comunidade_avaliar_loja')),
                findsOneWidget,
              );
            } else if (caso.key.startsWith('PainelFiltrosIndice')) {
              await tester.pump(const Duration(milliseconds: 300));
            }
          }

          // Modais imperativos de interação de via (reportar, inspecionar e confirmar exclusão)
          final alertaSmoke = AlertaSegurancaVia(
            uid: 'altSmk32000001',
            escaladaUid: 'EscSmk00000001',
            categoria: CategoriaAlertaSeguranca.fauna,
            detalhe: 'Ninho de marimbondos no 4º grampo.',
            autorNomePublico: 'Escalador Internacional',
            confirmacoesAtivas: 2,
            criadoEm: DateTime.utc(2026, 12, 20),
          );
          final chaveBotaoModal = GlobalKey();
          await tester.pumpWidget(
            montarComIdioma(
              idioma,
              Scaffold(
                body: Center(
                  child: Builder(
                    key: chaveBotaoModal,
                    builder: (_) => const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          final ctxModal = chaveBotaoModal.currentContext!;

          componenteAtual = 'exibirModalFormularioAlertaVia';
          exibirModalFormularioAlertaVia(
            ctxModal,
            aoSubmeter: (_, _) async {},
          );
          await tester.pump(const Duration(milliseconds: 300));
          Navigator.of(ctxModal, rootNavigator: true).pop();
          await tester.pump(const Duration(milliseconds: 300));

          componenteAtual = 'exibirModalConfirmacaoAlertaVia';
          exibirModalConfirmacaoAlertaVia(
            ctxModal,
            alerta: alertaSmoke,
            estadoUsuario: EstadoInteracaoAlertaUsuario.podeConfirmar,
            aoResponder: (_) async {},
            aoSolicitarEdicao: () {},
            aoSolicitarExclusao: () {},
          );
          await tester.pump(const Duration(milliseconds: 300));
          Navigator.of(ctxModal, rootNavigator: true).pop();
          await tester.pump(const Duration(milliseconds: 300));

          componenteAtual = 'exibirDialogoConfirmarExclusaoInteracao';
          exibirDialogoConfirmarExclusaoInteracao(ctxModal, ehAlerta: true);
          await tester.pump(const Duration(milliseconds: 300));
          Navigator.of(ctxModal, rootNavigator: true).pop();
          await tester.pump(const Duration(milliseconds: 300));
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          FlutterError.onError = handlerOriginal;
        }

        expect(
          errosPorComponente,
          isEmpty,
          reason:
              'Overflow ou erro de layout detectado em 320x640 (${idioma.codigoIso}):\n'
              '${errosPorComponente.join('\n')}',
        );
      },
    );
  }
}
