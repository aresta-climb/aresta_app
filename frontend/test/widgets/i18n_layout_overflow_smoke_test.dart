// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/i18n/generated/strings.g.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/pages/configuracoes.dart';
import 'package:frontend/pages/explorar.dart';
import 'package:frontend/pages/home.dart';
import 'package:frontend/pages/hub_perfil_caderneta.dart';
import 'package:frontend/pages/pico.dart';
import 'package:frontend/pages/termos_de_uso.dart';
import 'package:frontend/pages/via.dart';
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
import 'package:frontend/view/function_library/biblioteca_funcoes_comuns.dart';
import 'package:frontend/view/view_models/comunidade_view_model.dart';
import 'package:frontend/view/view_models/configuracoes_view_model.dart';
import 'package:frontend/view/view_models/explorar_view_model.dart';
import 'package:frontend/view/view_models/home_view_model.dart';
import 'package:frontend/view/view_models/hub_perfil_caderneta_view_model.dart';
import 'package:frontend/view/view_models/pico_view_model.dart';
import 'package:frontend/view/view_models/via_view_model.dart';
import 'package:geolocator/geolocator.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../fakes/cliente_clima_altimetria_fake.dart';
import '../fakes/geolocator_platform_fake.dart';
import '../fakes/remote_config_service_fake.dart';
import '../fakes/telemetria_service_fake.dart';
import '../services/autenticacao/servico_autenticacao_fake.dart';
import '../services/caderneta/cliente_cadenas_supabase_fake.dart';
import '../services/comunidade/cliente_interacoes_comunidade_supabase_fake.dart';
import '../services/http/leitor_comunidade_dinamica_fake.dart';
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
  late ServicoAutenticacaoFake auth;
  late RemoteConfigService remoteConfigOriginal;
  late RemoteConfigServiceFake remoteConfigFake;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    PackageInfo.setMockInitialValues(
      appName: 'Aresta Climb',
      packageName: 'com.arestaclimb.app',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );
    remoteConfigOriginal = RemoteConfigService.instance;
    remoteConfigFake = RemoteConfigServiceFake();
    RemoteConfigService.instance = remoteConfigFake;
    TelemetryService.instance = TelemetriaServiceFake();
    tempDir = await Directory.systemTemp.createTemp('i18n_overflow_smoke_');
    PathProviderPlatform.instance = PathProviderPlatformFake(tempDir.path);
    GeolocatorPlatform.instance = GeolocatorPlatformFake();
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
    auth = ServicoAutenticacaoFake(repositorio: caderneta);
    RepositorioInteracoesViaMemoria.instancia = RepositorioInteracoesViaMemoria(
      repositorioCaderneta: caderneta,
      servicoAutenticacao: auth,
      clienteFila: ClienteInteracoesComunidadeFake(),
      leitorComunidade: LeitorComunidadeDinamicaFake(),
      preferencias: prefs,
    );
    editor = EditorDeCroqui();
    repo = DatasetRepository(editorDeCroqui: editor);
    syncService = SyncService(datasetRepository: repo);
    ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
  });

  tearDown(() async {
    RemoteConfigService.instance = remoteConfigOriginal;
    remoteConfigFake.dispose();
    ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  Widget montarComIdioma(IdiomaApp idioma, Widget pagina) {
    return TranslationProvider(
      child: MaterialApp(
        locale: idioma.locale,
        supportedLocales: AppLocaleUtils.supportedLocales,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: construirTemaEscuro(),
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

          // 7. Barra inferior principal de 3 abas + HubPerfilCadernetaPage (desautenticado e autenticado - PEA-0014)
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
                          servico: remoteConfigFake,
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

          await auth.entrarComGoogle();
          await tester.pump(const Duration(milliseconds: 200));
          await tester.drag(
            find.descendant(
              of: find.byType(HubPerfilCadernetaPage),
              matching: find.byType(Scrollable),
            ),
            const Offset(0, 520),
          );
          await tester.pump(const Duration(milliseconds: 200));
          expect(
            find.byKey(const Key('btn_editar_perfil_hub')),
            findsOneWidget,
          );
          await auth.encerrarSessao();
          await tester.pump(const Duration(milliseconds: 200));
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
}
