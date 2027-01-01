// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:feedback/feedback.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/application_managers/feedback/orquestrador_feedback.dart';
import 'package:frontend/aresta_api/openapi/generated/dart/identidade_perfil.dart';
import 'package:frontend/data/modelos/tipo_feedback.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/navigation/arvore_navegacao.dart';
import 'package:frontend/navigation/wrapper_navegacao_arvore.dart';
import 'package:frontend/pages/login.dart';
import 'package:frontend/services/autenticacao/autenticador_nativo.dart';
import 'package:frontend/services/autenticacao/servico_autenticacao.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/midia/seletor_foto_perfil.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/view/view_models/login_view_model.dart';
import 'package:frontend/widgets/feedback/construtor_feedback_usuario.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../fakes/autenticador_nativo_fake.dart';
import '../fakes/backend_auth_http_fake.dart';
import '../fakes/fabrica_servicos_reais_teste.dart';
import '../fakes/seletor_foto_perfil_fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ServicoAutenticacaoLocal servicoFake;
  late BackendAuthHttpFake backend;
  late AutenticadorNativoFake autenticadorNativo;

  setUp(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('dev.fluttercommunity.plus/connectivity'),
          (chamada) async => chamada.method == 'check' ? ['wifi'] : null,
        );
    SharedPreferences.setMockInitialValues({});
    final auth = await criarAutenticacaoRealTeste(
      instalarComoInstanciaGlobal: true,
    );
    servicoFake = auth.servico;
    backend = auth.backend;
    autenticadorNativo = auth.autenticadorNativo;
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('dev.fluttercommunity.plus/connectivity'),
          null,
        );
    ServicoAutenticacaoLocal.redefinirParaTestes();
  });

  Widget criarLoginWidget({
    LoginViewModel? viewModel,
    LoginViewModel Function()? construtorViewModel,
    TargetPlatform plataforma = TargetPlatform.android,
  }) {
    return MaterialApp(
      theme: ThemeData.dark().copyWith(
        platform: plataforma,
        extensions: const [AppColors.dark],
      ),
      home: LoginPage(
        viewModel: viewModel,
        construtorViewModel: construtorViewModel,
      ),
    );
  }

  group('LoginPage (Sem Senha e Por Plataforma)', () {
    testWidgets('no Android exibe Google e E-mail com peso igual sem campo de e-mail pré-aberto, ocultando Apple e botões desnecessários de atalho', (tester) async {
      await tester.pumpWidget(
        criarLoginWidget(
          plataforma: TargetPlatform.android,
          viewModel: LoginViewModel(servicoAutenticacao: servicoFake),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Entrar na sua conta'), findsOneWidget);
      expect(find.byKey(const Key('btn_login_google')), findsOneWidget);
      expect(find.byKey(const Key('btn_continuar_email')), findsOneWidget);
      expect(find.byKey(const Key('btn_login_apple')), findsNothing);
      expect(find.byKey(const Key('campo_login_email')), findsNothing);
      expect(find.textContaining('Senha'), findsNothing);
      expect(find.byKey(const Key('btn_abrir_configuracoes_login')), findsNothing);
      expect(find.byKey(const Key('btn_abrir_croquis_offline_login')), findsNothing);

      final tamGoogle = tester.getSize(find.byKey(const Key('btn_login_google')));
      final tamEmail = tester.getSize(find.byKey(const Key('btn_continuar_email')));
      expect((tamGoogle.height - tamEmail.height).abs(), lessThanOrEqualTo(1.0));
      expect((tamGoogle.width - tamEmail.width).abs(), lessThanOrEqualTo(1.0));

      // Ao tocar em Continuar com e-mail, revela o formulário de e-mail e permite voltar às opções
      await tester.tap(find.byKey(const Key('btn_continuar_email')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('campo_login_email')), findsOneWidget);
      expect(find.byKey(const Key('btn_voltar_opcoes_login')), findsOneWidget);

      await tester.tap(find.byKey(const Key('btn_voltar_opcoes_login')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('campo_login_email')), findsNothing);
      expect(find.byKey(const Key('btn_login_google')), findsOneWidget);
    });

    testWidgets('no iOS exibe tanto Continuar com o Google quanto Continuar com a Apple e não exibe alerta quando cancelado', (tester) async {
      autenticadorNativo.geradorApple = (_) =>
          const CredencialNativaOAuth(cancelado: true);
      final vm = LoginViewModel(servicoAutenticacao: servicoFake);

      await tester.pumpWidget(
        criarLoginWidget(
          plataforma: TargetPlatform.iOS,
          viewModel: vm,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('btn_login_google')), findsOneWidget);
      expect(find.byKey(const Key('btn_login_apple')), findsOneWidget);

      await tester.tap(find.byKey(const Key('btn_login_apple')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('banner_erro_login')), findsNothing);
    });

    testWidgets('realiza fluxo completo de Magic Code OTP de 6 a 8 dígitos por e-mail e exibe erros globais no BannerAvisoLogin', (tester) async {
      var autenticadoCallback = false;
      var relogio = DateTime.utc(2026, 12, 9, 12, 0, 0);
      final vm = LoginViewModel(
        servicoAutenticacao: servicoFake,
        aoAutenticarComSucesso: () => autenticadoCallback = true,
        obterAgora: () => relogio,
      );
      addTearDown(vm.dispose);

      await tester.pumpWidget(criarLoginWidget(viewModel: vm));
      await tester.pumpAndSettle();

      // 0. Abre etapa de e-mail a partir do botão de peso igual
      await tester.tap(find.byKey(const Key('btn_continuar_email')));
      await tester.pumpAndSettle();

      // 1. Submissão com e-mail vazio exibe banner_erro_login
      await tester.tap(find.byKey(const Key('btn_enviar_codigo_otp')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('banner_erro_login')), findsOneWidget);
      expect(find.text('Informe um endereço de e-mail válido.'), findsOneWidget);

      // 2. Digita e-mail válido e solicita o código OTP
      await tester.enterText(
        find.byKey(const Key('campo_login_email')),
        'escalador@aresta.com',
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('banner_erro_login')), findsNothing);

      await tester.tap(find.byKey(const Key('btn_enviar_codigo_otp')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('banner_info_otp_login')), findsOneWidget);
      expect(find.byKey(const Key('campo_login_codigo_otp')), findsOneWidget);

      // Reenvia o código após cooldown mínimo anti-duplo-toque e testa retorno à Etapa 1 ("Usar outro e-mail")
      await tester.enterText(
        find.byKey(const Key('campo_login_codigo_otp')),
        '999',
      );
      relogio = relogio.add(const Duration(seconds: 4));
      await tester.pump(const Duration(seconds: 4));
      await tester.tap(find.byKey(const Key('btn_reenviar_codigo_otp')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('btn_alterar_email_otp')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('campo_login_codigo_otp')), findsNothing);

      relogio = relogio.add(const Duration(seconds: 4));
      await tester.tap(find.byKey(const Key('btn_enviar_codigo_otp')));
      await tester.pumpAndSettle();

      // 3. Digita o código de 6 dígitos correto e confirma
      await tester.enterText(
        find.byKey(const Key('campo_login_codigo_otp')),
        '123456',
      );
      await tester.tap(find.byKey(const Key('btn_confirmar_codigo_otp')));
      await tester.pumpAndSettle();

      expect(autenticadoCallback, isTrue);
      expect(servicoFake.estaAutenticado, isTrue);
    });

    testWidgets('autentica via Google, Apple e Código OTP navegando para PerfilNode sem exibir atalhos extras na LoginPage', (tester) async {
      final datasetRepo = DatasetRepository(editorDeCroqui: EditorDeCroqui());
      final syncService = SyncService(datasetRepository: datasetRepo);
      final treeController = TreeNavigationController(
        estadoInicial: const ArvoreNavegacao(
          noAtual: LoginNode(HomeNode()),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(
            platform: TargetPlatform.iOS,
            extensions: const [AppColors.dark],
          ),
          home: TreeNavigationWrapper(
            key: TreeNavigationWrapper.navKey,
            datasetRepo: datasetRepo,
            syncService: syncService,
            treeController: treeController,
            child: LoginPage(
              construtorViewModel: () =>
                  LoginViewModel(servicoAutenticacao: servicoFake),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('btn_abrir_configuracoes_login')), findsNothing);
      expect(find.byKey(const Key('btn_abrir_croquis_offline_login')), findsNothing);

      // 1. Google -> PerfilNode
      await tester.tap(find.byKey(const Key('btn_login_google')));
      await tester.pumpAndSettle();
      expect(servicoFake.estaAutenticado, isTrue);
      expect(treeController.currentNode, isA<PerfilNode>());

      // 2. Apple -> PerfilNode
      await servicoFake.encerrarSessao();
      treeController.navigateTo(const LoginNode(HomeNode()));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('btn_login_apple')));
      await tester.pumpAndSettle();
      expect(servicoFake.estaAutenticado, isTrue);
      expect(treeController.currentNode, isA<PerfilNode>());

      // 3. Código OTP -> PerfilNode (após escolher Continuar com e-mail)
      await servicoFake.encerrarSessao();
      treeController.navigateTo(const LoginNode(HomeNode()));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('btn_continuar_email')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('campo_login_email')),
        'montanha@aresta.com',
      );
      await tester.tap(find.byKey(const Key('btn_enviar_codigo_otp')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('campo_login_codigo_otp')),
        '123456',
      );
      await tester.tap(find.byKey(const Key('btn_confirmar_codigo_otp')));
      await tester.pumpAndSettle();
      expect(servicoFake.estaAutenticado, isTrue);
      expect(treeController.currentNode, isA<PerfilNode>());
    });

    testWidgets('botão voltar desempilha a LoginPage e gerencia ViewModel interno', (tester) async {

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const LoginPage()),
                );
              },
              child: const Text('Abrir Login'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir Login'));
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);

      await tester.tap(find.byKey(const Key('btn_voltar_login')));
      await tester.pumpAndSettle();

      expect(find.byType(LoginPage), findsNothing);

      // Reabre e segura o botão voltar para retornar direto à raiz inicial
      await tester.tap(find.text('Abrir Login'));
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);

      final gestoSegurar = await tester.startGesture(
        tester.getCenter(find.byKey(const Key('btn_voltar_login'))),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      await gestoSegurar.up();
      await tester.pumpAndSettle();

      expect(find.byType(LoginPage), findsNothing);
    });

    testWidgets('não causa overflow em tela ultracompacta (320x568) com escala de texto 1.5x nas duas etapas do OTP', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final vm = LoginViewModel(servicoAutenticacao: servicoFake);
      addTearDown(vm.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(
            platform: TargetPlatform.iOS,
            extensions: const [AppColors.dark],
          ),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.5),
            ),
            child: child!,
          ),
          home: LoginPage(viewModel: vm),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      vm.definirEmail('compacto@aresta.com');
      await vm.solicitarCodigoEmail();
      await vm.confirmarCodigoEmail();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('exibe diálogo obrigatório de Completar perfil no 1º login sem public.perfis e encerra sessão se cancelado', (tester) async {
      backend.simularPrimeiroLoginSemPerfil = true;
      backend.nomeSugeridoOAuth = 'Tonico';
      var callbackSucesso = 0;
      final vm = LoginViewModel(
        servicoAutenticacao: servicoFake,
        aoAutenticarComSucesso: () => callbackSucesso++,
      );
      addTearDown(vm.dispose);

      await tester.pumpWidget(criarLoginWidget(viewModel: vm));
      await tester.pumpAndSettle();

      // 1. Login Google em 1º acesso abre diálogo Completar Perfil pré-preenchido; cancelar/sair encerra sessão
      await tester.tap(find.byKey(const Key('btn_login_google')));
      await tester.pumpAndSettle();
      expect(find.text('Completar Perfil'), findsOneWidget);
      expect(find.text('Tonico'), findsOneWidget);
      expect(callbackSucesso, 0);

      await tester.tap(find.text('Sair'));
      await tester.pumpAndSettle();
      expect(servicoFake.estaAutenticado, isFalse);
      expect(callbackSucesso, 0);

      // 2. Confirmar onboarding permite abrir seleção de foto (câmera/galeria), persiste nome e conclui a autenticação
      final seletorFotoFake = SeletorFotoPerfilFake(
        cancelarProximaSelecao: true,
      );
      SeletorFotoPerfilNativo.instancia = seletorFotoFake;
      addTearDown(SeletorFotoPerfilNativo.redefinirParaTestes);
      await tester.tap(find.byKey(const Key('btn_login_google')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('btn_alterar_foto_dialogo')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('opcao_foto_galeria')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('campo_editar_perfil_nome')),
        'Tonico Cipó',
      );
      await tester.tap(find.byKey(const Key('btn_salvar_editar_perfil')));
      await tester.pumpAndSettle();

      expect(servicoFake.estaAutenticado, isTrue);
      expect(servicoFake.obterPerfil().autorNomePublico, 'Tonico Cipó');
      expect(servicoFake.obterPerfil().precisaCompletarPerfil, isFalse);
      expect(callbackSucesso, 1);
    });

    testWidgets(
      'retorna diretamente para a página de conteúdo anterior (ex.: ViaNode) após login contextual em vez de desviar para PerfilNode',
      (tester) async {
        final datasetRepo = DatasetRepository(editorDeCroqui: EditorDeCroqui());
        final syncService = SyncService(datasetRepository: datasetRepo);
        const noViaOrigem = ViaNode(
          cragId: 'serra_cipo',
          setorNome: 'Setor Sol',
          escaladaNome: 'Via Estrela',
          parent: SetorNode(
            cragId: 'serra_cipo',
            setorNome: 'Setor Sol',
            parent: PicoNode(cragId: 'serra_cipo', parent: HomeNode()),
          ),
        );
        final treeController = TreeNavigationController(
          estadoInicial: const ArvoreNavegacao(
            noAtual: LoginNode(noViaOrigem),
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
              child: LoginPage(
                construtorViewModel: () =>
                    LoginViewModel(servicoAutenticacao: servicoFake),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('btn_login_google')));
        await tester.pumpAndSettle();

        expect(servicoFake.estaAutenticado, isTrue);
        expect(treeController.currentNode, isA<ViaNode>());
        expect(
          (treeController.currentNode as ViaNode).escaladaNome,
          equals('Via Estrela'),
        );
      },
    );

    testWidgets(
      'jornada ViaNode -> LoginNode -> buildFeedbackButton abre folha em modo neutro (sem SegmentedButton) e desfoca campos OTP via onTapOutside',
      (tester) async {
        FeedbackOrchestrator.debugIsConfiguredOverride = true;
        addTearDown(() => FeedbackOrchestrator.debugIsConfiguredOverride = null);

        final datasetRepo = DatasetRepository(editorDeCroqui: EditorDeCroqui());
        final syncService = SyncService(datasetRepository: datasetRepo);
        const noViaOrigem = ViaNode(
          cragId: 'serra_cipo',
          setorNome: 'Setor Sol',
          escaladaNome: 'Via Estrela',
          parent: SetorNode(
            cragId: 'serra_cipo',
            setorNome: 'Setor Sol',
            parent: PicoNode(cragId: 'serra_cipo', parent: HomeNode()),
          ),
        );
        final treeController = TreeNavigationController(
          estadoInicial: const ArvoreNavegacao(
            noAtual: LoginNode(noViaOrigem),
          ),
        );

        await tester.pumpWidget(
          BetterFeedback(
            feedbackBuilder: (ctx, onSubmit, scroll) =>
                construtorFeedbackUsuario(ctx, onSubmit, scroll),
            child: MaterialApp(
              theme: ThemeData.dark().copyWith(
                extensions: const [AppColors.dark],
              ),
              home: TreeNavigationWrapper(
                key: TreeNavigationWrapper.navKey,
                datasetRepo: datasetRepo,
                syncService: syncService,
                treeController: treeController,
                child: LoginPage(
                  construtorViewModel: () =>
                      LoginViewModel(servicoAutenticacao: servicoFake),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Abre etapa de e-mail e desfoca campo ao tocar fora sem perder rascunho
        await tester.tap(find.byKey(const Key('btn_continuar_email')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('campo_login_email')),
          'escalador@aresta.com',
        );
        await tester.pump();
        final editEmail = tester.widget<EditableText>(
          find.descendant(
            of: find.byKey(const Key('campo_login_email')),
            matching: find.byType(EditableText),
          ),
        );
        expect(editEmail.focusNode.hasFocus, isTrue);
        await tester.tap(find.text('ARESTA CLIMB'));
        await tester.pump();
        expect(editEmail.focusNode.hasFocus, isFalse);
        expect(editEmail.controller.text, 'escalador@aresta.com');

        // Aciona botão de feedback no topo do LoginPage e verifica modo neutro (sem SegmentedButton<TipoFeedback>)
        await tester.tap(find.byIcon(Icons.warning_amber_rounded));
        await tester.pumpAndSettle();
        expect(find.byType(SegmentedButton<TipoFeedback>), findsNothing);
        expect(find.text('Sobre o Croqui'), findsNothing);
      },
    );

    testWidgets(
      'jornada ponta a ponta na LoginPage envia data.idioma_preferido refletindo o idioma não-PT ativo no ControladorIdiomaApp',
      (tester) async {
        ControladorIdiomaApp.instancia.definirIdiomaEmMemoria(IdiomaApp.japones);
        addTearDown(ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria);

        final vm = LoginViewModel(servicoAutenticacao: servicoFake);
        addTearDown(vm.dispose);

        await tester.pumpWidget(criarLoginWidget(viewModel: vm));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('btn_continuar_email')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('campo_login_email')),
          'escalador.jp@aresta.com',
        );
        await tester.tap(find.byKey(const Key('btn_enviar_codigo_otp')));
        await tester.pumpAndSettle();

        expect(backend.ultimoEmailOtpSolicitado, 'escalador.jp@aresta.com');
        expect(backend.ultimoIdiomaOtpSolicitado, 'ja');
        expect(backend.ultimoRedirectToOtpSolicitado, urlRedirectOtpApp);
        expect(backend.idiomasOtpSolicitados, ['ja']);
      },
    );
  });
}
