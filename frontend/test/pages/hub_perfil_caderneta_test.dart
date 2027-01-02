// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';
import 'package:frontend/data/modelos/cadena.dart';
import 'package:frontend/data/modelos/tipo_ascensao.dart';
import 'package:frontend/data/modelos/tipo_escalada.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/navigation/arvore_navegacao.dart';
import 'package:frontend/navigation/wrapper_navegacao_arvore.dart';
import 'package:frontend/pages/caderneta.dart';
import 'package:frontend/pages/hub_perfil_caderneta.dart';
import 'package:frontend/services/avaliacao_loja/armazenamento_avaliacao_loja.dart';
import 'package:frontend/services/avaliacao_loja/resolvedor_url_loja.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/firebase/remote_config.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/midia/seletor_foto_perfil.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/view/view_models/comunidade_view_model.dart';
import 'package:frontend/view/view_models/hub_perfil_caderneta_view_model.dart';
import 'dart:io';
import '../fakes/app_logger_fake.dart';
import '../fakes/backend_auth_http_fake.dart';
import '../fakes/fabrica_servicos_reais_teste.dart';
import '../fakes/firebase_remote_config_fake.dart';
import '../fakes/plataforma_lancador_url_fake.dart';
import '../fakes/seletor_foto_perfil_fake.dart';
import '../fakes/telemetria_service_fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late RepositorioCadernetaLocal repositorio;
  late UrlLauncherPlatform launcherOriginal;
  late RemoteConfigService remoteConfigOriginal;
  late PlataformaLancadorUrlFake launcherFake;
  late RemoteConfigService remoteConfigReal;
  late FirebaseRemoteConfigFake sdkRemoteConfigFake;
  late TelemetriaServiceFake telemetriaFake;
  late AppLoggerFake loggerFake;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    PackageInfo.setMockInitialValues(
      appName: 'Aresta Climb',
      packageName: 'com.arestaclimb',
      version: '2.5.0',
      buildNumber: '50',
      buildSignature: '',
    );
    final prefs = await SharedPreferences.getInstance();
    repositorio = RepositorioCadernetaLocal(preferencias: prefs);
    await repositorio.inicializar();

    launcherOriginal = UrlLauncherPlatform.instance;
    remoteConfigOriginal = RemoteConfigService.instance;
    launcherFake = PlataformaLancadorUrlFake();
    UrlLauncherPlatform.instance = launcherFake;
    final bundleRemoteConfig = criarRemoteConfigRealTeste(
      instalarComoInstanciaGlobal: true,
    );
    remoteConfigReal = bundleRemoteConfig.servico;
    sdkRemoteConfigFake = bundleRemoteConfig.sdkFake;
    telemetriaFake = TelemetriaServiceFake();
    TelemetryService.instance = telemetriaFake;
    loggerFake = AppLoggerFake();
    AppLogger.instance = loggerFake;
  });

  tearDown(() {
    UrlLauncherPlatform.instance = launcherOriginal;
    RemoteConfigService.instance = remoteConfigOriginal;
    SeletorFotoPerfilNativo.redefinirParaTestes();
    AppLogger.resetForTesting();
    TelemetryService.resetForTesting();
  });

  Future<void> autenticarRepositorio({
    String nome = 'Escalador Logado',
  }) async {
    await repositorio.salvarPerfil(
      repositorio.obterPerfil().copyWith(
        userId: 'usr-logado-99',
        autorNomePublico: nome,
        perfilRemotoConfirmado: true,
      ),
    );
  }

  Widget criarHubWidget({
    HubPerfilCadernetaViewModel? viewModel,
    ComunidadeViewModel? comunidadeViewModel,
  }) {
    final vm =
        viewModel ?? HubPerfilCadernetaViewModel(repositorio: repositorio);

    return MaterialApp(
      theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
      home: HubPerfilCadernetaPage(
        viewModel: vm,
        comunidadeViewModel: comunidadeViewModel,
      ),
    );
  }

  group('HubPerfilCadernetaPage (Central de 2 Seções - PMA-0014)', () {
    testWidgets(
      'modo desautenticado renderiza as 2 seções, convite Entrar na conta, itens offline/comunidade e oculta Editar perfil, métricas e Sair',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(criarHubWidget());
        await tester.pumpAndSettle();

        expect(find.text('CONTA E ESCALADAS'), findsOneWidget);
        expect(find.text('APLICATIVO E COMUNIDADE'), findsOneWidget);
        expect(
          find.byKey(const Key('item_menu_entrar_conta')),
          findsOneWidget,
        );
        expect(find.text('Entrar na conta'), findsOneWidget);
        expect(find.text('Minha caderneta'), findsNothing);
        expect(find.text('Meus croquis offline'), findsOneWidget);
        expect(find.text('Dados e privacidade'), findsNothing);
        expect(find.text('Configurações'), findsOneWidget);
        expect(find.text('SOBRE O TIME'), findsOneWidget);
        expect(find.text('GRUPO DO WHATSAPP'), findsOneWidget);
        expect(find.text('INSTAGRAM OFICIAL'), findsOneWidget);
        expect(find.text('LINKEDIN DO PROJETO'), findsNothing);
        expect(find.text('DISCORD DOS DESENVOLVEDORES'), findsNothing);
        expect(find.text('GITHUB DO ARESTA'), findsOneWidget);
        expect(find.text('Termos de Uso e Privacidade'), findsOneWidget);
        expect(find.textContaining('• Beta Aberto'), findsOneWidget);

        // Elementos exclusivos de sessão autenticada não devem aparecer
        expect(find.byKey(const Key('btn_editar_perfil_hub')), findsNothing);
        expect(find.byKey(const Key('card_metrica_cadenas')), findsNothing);
        expect(find.byKey(const Key('item_menu_minha_caderneta')), findsNothing);
        expect(find.byKey(const Key('item_menu_dados_privacidade')), findsNothing);
        expect(find.byKey(const Key('item_menu_sair')), findsNothing);
      },
    );

    testWidgets(
      'modo autenticado renderiza cabeçalho do atleta, 4 métricas e opção Sair, ocultando o convite Entrar na conta',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await autenticarRepositorio(nome: 'Escalador');
        await repositorio.salvarCadena(
          Cadena.criar(
            escaladaUid: 'via-1',
            dataAscensao: DateTime(2026, 9, 20),
            tipoAscensao: TipoAscensao.flash,
            tipoEscalada: TipoEscalada.guiado,
          ),
        );
        await repositorio.salvarCadena(
          Cadena.criar(
            escaladaUid: 'via-2',
            dataAscensao: DateTime(2026, 9, 21),
            tipoAscensao: TipoAscensao.tentativa,
            tipoEscalada: TipoEscalada.boulder,
          ),
        );

        await tester.pumpWidget(criarHubWidget());
        await tester.pumpAndSettle();

        expect(find.text('Escalador'), findsNWidgets(2));
        expect(find.byKey(const Key('btn_editar_perfil_hub')), findsOneWidget);
        expect(find.byIcon(Icons.edit_outlined), findsOneWidget);
        expect(find.text('Editar perfil'), findsNothing);
        expect(find.byKey(const Key('item_menu_minha_caderneta')), findsOneWidget);
        expect(find.byKey(const Key('item_menu_dados_privacidade')), findsOneWidget);
        expect(
          find.byKey(const Key('item_menu_entrar_conta')),
          findsNothing,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('card_metrica_cadenas')),
            matching: find.text('1'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('card_metrica_tentativas')),
            matching: find.text('1'),
          ),
          findsOneWidget,
        );
        expect(find.text('PICOS'), findsOneWidget);
        expect(find.text('VIAS'), findsOneWidget);
        expect(find.byKey(const Key('item_menu_sair')), findsOneWidget);
      },
    );

    testWidgets(
      'navega para CadernetaNode, MeusCroquisNode, SettingsNode, SobreTimeNode e LoginNode preservando PerfilNode deslogado como pai',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1400);
        tester.view.devicePixelRatio = 1.0;
        RepositorioCadernetaLocal.instancia = repositorio;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final datasetRepo = DatasetRepository(editorDeCroqui: EditorDeCroqui());
        final syncService = SyncService(datasetRepository: datasetRepo);
        final treeController = TreeNavigationController(
          estadoInicial: const ArvoreNavegacao(
            noAtual: PerfilNode(HomeNode()),
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: TreeNavigationWrapper(
              key: TreeNavigationWrapper.navKey,
              datasetRepo: datasetRepo,
              syncService: syncService,
              treeController: treeController,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const Key('item_menu_meus_croquis_offline')),
        );
        await tester.pumpAndSettle();
        expect(treeController.currentNode, isA<MeusCroquisNode>());
        expect(
          (treeController.currentNode as MeusCroquisNode).origemEntrada,
          'perfil_meus_croquis',
        );

        treeController.goBack();
        await tester.pumpAndSettle();
        expect(treeController.currentNode, isA<PerfilNode>());

        await tester.ensureVisible(
          find.byKey(const Key('item_menu_configuracoes')),
        );
        await tester.tap(find.byKey(const Key('item_menu_configuracoes')));
        await tester.pumpAndSettle();
        expect(treeController.currentNode, isA<SettingsNode>());
        expect(treeController.currentNode.parent, isA<PerfilNode>());

        treeController.goBack();
        await tester.pumpAndSettle();
        expect(treeController.currentNode, isA<PerfilNode>());

        await tester.ensureVisible(
          find.byKey(const Key('item_menu_entrar_conta')),
        );
        await tester.tap(find.byKey(const Key('item_menu_entrar_conta')));
        await tester.pumpAndSettle();
        expect(treeController.currentNode, isA<LoginNode>());
        expect(treeController.currentNode.parent, isA<PerfilNode>());

        treeController.goBack();
        await tester.pumpAndSettle();
        expect(treeController.currentNode, isA<PerfilNode>());

        await tester.ensureVisible(
          find.byKey(const Key('item_comunidade_sobre_time')),
        );
        await tester.tap(find.byKey(const Key('item_comunidade_sobre_time')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(treeController.currentNode, isA<SobreTimeNode>());
        expect(treeController.currentNode.parent, isA<PerfilNode>());
        expect(telemetriaFake.recordedEvents, contains('navegar_sobre_time'));

        // Autenticado: exibe e navega para CadernetaNode
        treeController.goBack();
        await tester.pumpAndSettle();
        await autenticarRepositorio();
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const Key('item_menu_minha_caderneta')),
        );
        await tester.tap(find.byKey(const Key('item_menu_minha_caderneta')));
        await tester.pumpAndSettle();
        expect(treeController.currentNode, isA<CadernetaNode>());
        expect(find.byType(CadernetaPage), findsOneWidget);
      },
    );

    testWidgets(
      'Seção 2 consome RemoteConfigService, valida links HTTPS e telemetria link_externo, abre Termos e exibe SnackBar com logAviso em recusa do SO',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        sdkRemoteConfigFake.valoresRemotos['whatsapp_community_url'] =
            'https://chat.whatsapp.com/NovaComunidade123';
        remoteConfigReal.clearInitFuture();
        await remoteConfigReal.initialize();
        await tester.pumpWidget(criarHubWidget());
        await tester.pumpAndSettle();

        const cartoesEHosts = <(Key, String, String)>[
          (
            Key('item_comunidade_whatsapp'),
            'https://chat.whatsapp.com/NovaComunidade123',
            'chat.whatsapp.com',
          ),
          (
            Key('item_comunidade_instagram'),
            'https://www.instagram.com/arestaclimb/',
            'www.instagram.com',
          ),
          (
            Key('item_comunidade_github'),
            'https://github.com/aresta-climb',
            'github.com',
          ),
        ];

        for (final (chave, urlEsperada, hostEsperado) in cartoesEHosts) {
          telemetriaFake.clear();
          launcherFake.urlsAbertas.clear();
          launcherFake.opcoesRegistradas.clear();
          await tester.ensureVisible(find.byKey(chave));
          await tester.tap(find.byKey(chave));
          await tester.pumpAndSettle();

          expect(launcherFake.ultimaUrl, urlEsperada);
          final uri = Uri.parse(launcherFake.ultimaUrl!);
          expect(uri.scheme, 'https');
          expect(uri.host, hostEsperado);
          expect(
            launcherFake.ultimasOpcoes?.mode,
            PreferredLaunchMode.platformDefault,
          );
          expect(telemetriaFake.recordedEvents, contains('link_externo'));
          expect(
            telemetriaFake.recordedParams['link_externo']?['origem'],
            'comunidade',
          );
          expect(loggerFake.recordedErrors, isEmpty);
        }

        // Recusa do SO: exibe SnackBar com URL e registra logAviso sem logError
        launcherFake.resultadoSimulado = false;
        await tester.ensureVisible(
          find.byKey(const Key('item_comunidade_instagram')),
        );
        await tester.tap(find.byKey(const Key('item_comunidade_instagram')));
        await tester.pumpAndSettle();
        expect(loggerFake.recordedErrors, isEmpty);
        expect(loggerFake.recordedWarnings, isNotEmpty);
        expect(find.byType(SnackBar), findsOneWidget);
        expect(
          find.textContaining('https://www.instagram.com/arestaclimb/'),
          findsOneWidget,
        );

        // Termos de Uso e Privacidade dispara telemetria abrir_termos_uso
        telemetriaFake.clear();
        await tester.ensureVisible(
          find.byKey(const Key('item_comunidade_termos')),
        );
        await tester.tap(find.byKey(const Key('item_comunidade_termos')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(telemetriaFake.recordedEvents, contains('abrir_termos_uso'));
      },
    );

    testWidgets(
      'gerencia ciclo de vida em initState, didUpdateWidget e dispose preservando instâncias próprias em rebuilds com novas closures e sem descartar instâncias externas',
      (tester) async {
        RepositorioCadernetaLocal.instancia = repositorio;
        final vmComunidadeExterno =
            ComunidadeViewModel.doServico(servico: remoteConfigReal);
        final vmPerfilExterno =
            HubPerfilCadernetaViewModel(repositorio: repositorio);
        addTearDown(() {
          if (!vmComunidadeExterno.descartado) vmComunidadeExterno.dispose();
          vmPerfilExterno.dispose();
        });

        var criacoesPerfilProprio = 0;
        var criacoesComunidadeProprio = 0;
        ComunidadeViewModel? ultimoComunidadeProprio;

        Widget montarComClosuresNovas() {
          return MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: HubPerfilCadernetaPage(
              construtorViewModel: () {
                criacoesPerfilProprio++;
                return HubPerfilCadernetaViewModel(
                  repositorio: repositorio,
                );
              },
              construtorComunidadeViewModel: () {
                criacoesComunidadeProprio++;
                final vm = ComunidadeViewModel.doServico(
                  servico: remoteConfigReal,
                );
                ultimoComunidadeProprio = vm;
                return vm;
              },
            ),
          );
        }

        // 1. Monta com fábricas inline e força rebuild do pai com novas closures anônimas
        await tester.pumpWidget(montarComClosuresNovas());
        await tester.pumpAndSettle();
        expect(criacoesPerfilProprio, 1);
        expect(criacoesComunidadeProprio, 1);
        expect(ultimoComunidadeProprio!.descartado, isFalse);

        await tester.pumpWidget(montarComClosuresNovas());
        await tester.pumpAndSettle();
        expect(criacoesPerfilProprio, 1);
        expect(criacoesComunidadeProprio, 1);
        expect(ultimoComunidadeProprio!.descartado, isFalse);

        // 2. Troca via didUpdateWidget para instâncias externas -> descarta apenas as internas
        await tester.pumpWidget(
          criarHubWidget(
            viewModel: vmPerfilExterno,
            comunidadeViewModel: vmComunidadeExterno,
          ),
        );
        await tester.pumpAndSettle();
        expect(ultimoComunidadeProprio!.descartado, isTrue);
        expect(vmComunidadeExterno.descartado, isFalse);

        // 3. Volta a usar instâncias internas padrão (sem construtor nem viewModel externo) preservando as externas
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: const HubPerfilCadernetaPage(),
          ),
        );
        await tester.pumpAndSettle();
        expect(vmComunidadeExterno.descartado, isFalse);

        // 4. Desmonta a página -> descarta as instâncias padrão internas e preserva as externas
        await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
        expect(vmComunidadeExterno.descartado, isFalse);
      },
    );

    testWidgets('ao tocar em Editar perfil ou no avatar (autenticado), exibe opções câmera/galeria/recorte/remoção e salva nome', (tester) async {
      tester.view.physicalSize = const Size(800, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final seletorFake = SeletorFotoPerfilFake();
      SeletorFotoPerfilNativo.instancia = seletorFake;

      await autenticarRepositorio();
      await tester.pumpWidget(criarHubWidget());
      await tester.pumpAndSettle();

      // Sem foto personalizada: tocar no avatar exibe Câmera e Galeria (sem opção de remover)
      await tester.tap(find.byKey(const Key('btn_alterar_foto_perfil_hub')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('opcao_foto_camera')), findsOneWidget);
      expect(find.byKey(const Key('opcao_foto_galeria')), findsOneWidget);
      expect(find.byKey(const Key('opcao_remover_foto_hub')), findsNothing);

      // Seleciona Galeria -> abre tela de recorte circular -> confirma e persiste foto
      await tester.tap(find.byKey(const Key('opcao_foto_galeria')));
      for (var i = 0; i < 400; i++) {
        await tester.pump();
        if (find
            .byKey(const Key('visor_recorte_foto_perfil'))
            .evaluate()
            .isNotEmpty) {
          break;
        }
        await tester.runAsync(() => Future<void>(() {}));
      }
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('visor_recorte_foto_perfil')), findsOneWidget);
      await tester.tap(find.byKey(const Key('btn_confirmar_recorte_foto')));
      for (var i = 0; i < 400; i++) {
        await tester.pump();
        if (repositorio.obterPerfil().fotoUrl != null) {
          break;
        }
        await tester.runAsync(() => Future<void>(() {}));
      }
      await tester.pumpAndSettle();
      expect(repositorio.obterPerfil().fotoUrl, isNotNull);

      // Com foto personalizada já definida: tocar no avatar também oferece Usar avatar padrão
      await tester.tap(find.byKey(const Key('btn_alterar_foto_perfil_hub')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('opcao_foto_camera')), findsOneWidget);
      expect(find.byKey(const Key('opcao_foto_galeria')), findsOneWidget);
      expect(find.byKey(const Key('opcao_remover_foto_hub')), findsOneWidget);

      await tester.tap(find.byKey(const Key('opcao_remover_foto_hub')));
      await tester.pumpAndSettle();
      expect(repositorio.obterPerfil().fotoUrl, isNull);

      // Cancelar folha de foto no Hub não altera perfil
      await tester.tap(find.byKey(const Key('btn_alterar_foto_perfil_hub')));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('btn_editar_perfil_hub')));
      await tester.pumpAndSettle();

      expect(find.text('Editar Perfil'), findsOneWidget);

      // Botão de alterar foto dentro do Editar Perfil abre folha Câmera/Galeria
      seletorFake.cancelarProximaSelecao = true;
      await tester.tap(find.byKey(const Key('btn_alterar_foto_dialogo')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('opcao_foto_camera')));
      await tester.pumpAndSettle();

      final campoNome = find.byKey(const Key('campo_editar_perfil_nome'));
      await tester.enterText(campoNome, 'Fernanda Rocha');
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('btn_salvar_editar_perfil')));
      await tester.pumpAndSettle();

      expect(find.text('Fernanda Rocha'), findsOneWidget);
      expect(repositorio.obterPerfil().autorNomePublico, 'Fernanda Rocha');
    });

    testWidgets('ao tocar em Dados e privacidade (autenticado), abre modal exibindo o NanoID 14c e permite copiar', (tester) async {
      tester.view.physicalSize = const Size(800, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (MethodCall methodCall) async => null,
      );

      await autenticarRepositorio();
      await tester.pumpWidget(criarHubWidget());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('item_menu_dados_privacidade')));
      await tester.pumpAndSettle();

      expect(find.text('Dados e Privacidade'), findsOneWidget);
      expect(find.text(repositorio.obterPerfil().autorIdPublico), findsOneWidget);

      await tester.tap(find.byKey(const Key('btn_copiar_id_privacidade')));
      await tester.pumpAndSettle();

      expect(find.text('ID público copiado!'), findsOneWidget);
    });

    testWidgets('ao tocar em Sair (autenticado), cancela ou confirma encerrando sessão e fechando a tela', (tester) async {
      tester.view.physicalSize = const Size(800, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await autenticarRepositorio();
      final vm = HubPerfilCadernetaViewModel(repositorio: repositorio);
      addTearDown(vm.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: Builder(
            builder: (context) {
              return ElevatedButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => HubPerfilCadernetaPage(viewModel: vm),
                    ),
                  );
                },
                child: const Text('Abrir Hub'),
              );
            },
          ),
        ),
      );

      await tester.tap(find.text('Abrir Hub'));
      await tester.pumpAndSettle();
      expect(find.byType(HubPerfilCadernetaPage), findsOneWidget);

      // 1. Cancelar mantém na tela
      await tester.tap(find.byKey(const Key('item_menu_sair')));
      await tester.pumpAndSettle();
      expect(find.text('Deseja realmente sair?'), findsOneWidget);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(repositorio.obterPerfil().estaAutenticado, isTrue);

      // 2. Confirmar encerra sessão e fecha
      await tester.tap(find.byKey(const Key('item_menu_sair')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('btn_confirmar_saida')));
      await tester.pumpAndSettle();

      expect(find.byType(HubPerfilCadernetaPage), findsNothing);
      expect(find.text('Abrir Hub'), findsOneWidget);
      expect(repositorio.obterPerfil().estaAutenticado, isFalse);
    });

    testWidgets('ao tocar no botão voltar do topo, desempilha a HubPerfilCadernetaPage', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: Builder(
            builder: (context) {
              return ElevatedButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => HubPerfilCadernetaPage(
                        viewModel: HubPerfilCadernetaViewModel(repositorio: repositorio),
                      ),
                    ),
                  );
                },
                child: const Text('Abrir Hub'),
              );
            },
          ),
        ),
      );

      await tester.tap(find.text('Abrir Hub'));
      await tester.pumpAndSettle();
      expect(find.byType(HubPerfilCadernetaPage), findsOneWidget);

      await tester.tap(find.byKey(const Key('btn_voltar_hub_perfil')));
      await tester.pumpAndSettle();

      expect(find.byType(HubPerfilCadernetaPage), findsNothing);
      expect(find.text('Abrir Hub'), findsOneWidget);
    });

    testWidgets('não causa overflow em tela ultracompacta (320x568) com escala de fonte aumentada (1.5x) tanto desautenticada quanto autenticada', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      Widget montarEscala15() {
        return MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.5),
            ),
            child: child!,
          ),
          home: HubPerfilCadernetaPage(
            viewModel: HubPerfilCadernetaViewModel(repositorio: repositorio),
          ),
        );
      }

      // 1. Desautenticado
      await tester.pumpWidget(montarEscala15());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Entrar na conta'), findsOneWidget);

      // 2. Autenticado
      await autenticarRepositorio();
      await tester.pumpWidget(montarEscala15());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('CADENAS'), findsOneWidget);
      expect(find.text('TENTATIVAS'), findsOneWidget);
      expect(find.text('PICOS'), findsOneWidget);
      expect(find.text('VIAS'), findsOneWidget);
      expect(find.text('Minha caderneta'), findsOneWidget);
    });

    testWidgets(
      'ao tocar em Entrar na conta e Configurações sem árvore montada, aciona navegação padrão sem erro',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(criarHubWidget());
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('item_menu_entrar_conta')));
        await tester.pump();

        await tester.ensureVisible(
          find.byKey(const Key('item_menu_configuracoes')),
        );
        await tester.tap(find.byKey(const Key('item_menu_configuracoes')));
        await tester.pump();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'exibe Excluir conta quando autenticado, mostra erro em falha e fecha Hub após exclusão confirmada',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final auth = await criarAutenticacaoRealTeste(
          repositorio: repositorio,
        );
        await auth.servico.entrarComGoogle();
        final vm = HubPerfilCadernetaViewModel(
          repositorio: repositorio,
          servicoAutenticacao: auth.servico,
        );
        addTearDown(vm.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => HubPerfilCadernetaPage(viewModel: vm),
                      ),
                    );
                  },
                  child: const Text('Abrir Hub Logado'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Abrir Hub Logado'));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('item_menu_excluir_conta')), findsNothing);

        Future<void> abrirTelaExclusaoPelaPrivacidade() async {
          await tester.tap(find.byKey(const Key('item_menu_dados_privacidade')));
          await tester.pumpAndSettle();
          expect(
            find.byKey(const Key('btn_abrir_exclusao_conta')),
            findsOneWidget,
          );
          await tester.tap(find.byKey(const Key('btn_abrir_exclusao_conta')));
          await tester.pumpAndSettle();
          expect(find.byKey(const Key('pagina_excluir_conta')), findsOneWidget);
        }

        await abrirTelaExclusaoPelaPrivacidade();
        await tester.ensureVisible(
          find.byKey(const Key('btn_cancelar_exclusao_conta')),
        );
        await tester.tap(find.byKey(const Key('btn_cancelar_exclusao_conta')));
        await tester.pumpAndSettle();
        expect(repositorio.obterPerfil().estaAutenticado, isTrue);

        await ControladorIdiomaApp.garantirFormatacaoDatasInicializada();
        auth.backend.erroAoAgendarExclusaoConta = const SocketException(
          'Sem conexão com a internet',
        );
        await abrirTelaExclusaoPelaPrivacidade();
        final nomePerfil = repositorio.obterPerfil().autorNomePublico;
        await tester.ensureVisible(
          find.byKey(const Key('checkbox_ciencia_exclusao_conta')),
        );
        await tester.tap(
          find.byKey(const Key('checkbox_ciencia_exclusao_conta')),
        );
        await tester.ensureVisible(
          find.byKey(const Key('campo_confirmacao_exclusao_conta')),
        );
        await tester.enterText(
          find.byKey(const Key('campo_confirmacao_exclusao_conta')),
          nomePerfil.toLowerCase(),
        );
        await tester.pump();
        await tester.ensureVisible(
          find.byKey(const Key('btn_confirmar_exclusao_conta')),
        );
        await tester.tap(find.byKey(const Key('btn_confirmar_exclusao_conta')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('pagina_excluir_conta')), findsOneWidget);
        expect(
          find.byKey(const Key('banner_erro_exclusao_conta')),
          findsOneWidget,
        );

        // 3. Tentar novamente com sucesso agenda exclusão, exibe confirmação com data e desempilha o Hub
        auth.backend.erroAoAgendarExclusaoConta = null;
        auth.backend.exclusaoAgendadaEm = DateTime.utc(2026, 12, 31, 4, 15);
        await tester.ensureVisible(
          find.byKey(const Key('btn_confirmar_exclusao_conta')),
        );
        await tester.tap(find.byKey(const Key('btn_confirmar_exclusao_conta')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('pagina_excluir_conta')), findsNothing);
        expect(find.byType(HubPerfilCadernetaPage), findsNothing);
        expect(repositorio.obterPerfil().estaAutenticado, isFalse);
        expect(find.textContaining('a partir de'), findsOneWidget);
      },
    );

    testWidgets(
      'aciona onboarding obrigatório ao abrir com sessão pendente de perfil e encerra sessão se cancelado',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final auth = await criarAutenticacaoRealTeste(
          repositorio: repositorio,
          backend: BackendAuthHttpFake(simularPrimeiroLoginSemPerfil: true),
        );
        final authFake = auth.servico;
        await authFake.verificarCodigoOtpEmail(
          email: 'novo@aresta.com',
          codigo: '123456',
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => HubPerfilCadernetaPage(
                        viewModel: HubPerfilCadernetaViewModel(
                          repositorio: repositorio,
                          servicoAutenticacao: authFake,
                        ),
                      ),
                    ),
                  );
                },
                child: const Text('Abrir Hub Pendente'),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Abrir Hub Pendente'));
        await tester.pumpAndSettle();
        expect(find.text('Completar Perfil'), findsOneWidget);

        await tester.tap(find.byKey(const Key('btn_cancelar_editar_perfil')));
        await tester.pumpAndSettle();
        expect(authFake.estaAutenticado, isFalse);
        expect(find.byType(HubPerfilCadernetaPage), findsNothing);

        await authFake.verificarCodigoOtpEmail(
          email: 'novo@aresta.com',
          codigo: '123456',
        );
        await tester.tap(find.text('Abrir Hub Pendente'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('campo_editar_perfil_nome')),
          'Tonico Hub',
        );
        await tester.tap(find.byKey(const Key('btn_salvar_editar_perfil')));
        await tester.pumpAndSettle();
        expect(find.text('Tonico Hub'), findsOneWidget);
        expect(authFake.obterPerfil().precisaCompletarPerfil, isFalse);
      },
    );

    testWidgets(
      'cartão Avaliar o Aresta na Seção 2 grava silêncio manual de 365 dias com fallback HTTPS e renderiza sem overflow em 320 dp RTL árabe',
      (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        launcherFake.aoAbrirUrl = (url, _) async =>
            url == ResolvedorUrlLoja.urlPlayStoreHttpsAndroid;

        await tester.pumpWidget(criarHubWidget());
        await tester.pumpAndSettle();

        final cartaoAvaliar = find.byKey(
          const Key('item_comunidade_avaliar_loja'),
        );
        await tester.ensureVisible(cartaoAvaliar);
        await tester.tap(cartaoAvaliar);
        await tester.pumpAndSettle();

        expect(launcherFake.urlsAbertas, [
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
        final estado = await ArmazenamentoAvaliacaoLoja().carregarEstado();
        expect(estado.ultimoCliqueManualMs, isNotNull);

        // Renderiza em 320 dp no idioma árabe (RTL) sem overflow
        await ControladorIdiomaApp.instancia.definirIdioma(IdiomaApp.arabe);
        await tester.pumpWidget(
          MaterialApp(
            locale: IdiomaApp.arabe.locale,
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: HubPerfilCadernetaPage(
                viewModel: HubPerfilCadernetaViewModel(repositorio: repositorio),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byKey(const Key('item_comunidade_avaliar_loja')), findsOneWidget);
      },
    );
  });
}
