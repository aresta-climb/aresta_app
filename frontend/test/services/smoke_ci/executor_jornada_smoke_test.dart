// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:feedback/feedback.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter_platform_interface/google_maps_flutter_platform_interface.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:frontend/application_managers/feedback/orquestrador_feedback.dart';
import 'package:frontend/constants/legal_version.g.dart';
import 'package:frontend/i18n/generated/strings.g.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/idioma/delegado_localizacao_feedback.dart';
import 'package:frontend/navigation/wrapper_navegacao_arvore.dart';
import 'package:frontend/pages/termos_de_uso.dart';
import 'package:frontend/services/autenticacao/armazenamento_seguro_sessao.dart';
import 'package:frontend/services/autenticacao/autenticador_nativo.dart';
import 'package:frontend/services/autenticacao/cliente_supabase_autenticacao.dart';
import 'package:frontend/services/autenticacao/servico_autenticacao.dart';
import 'package:frontend/services/avaliacao_loja/canal_avaliacao_loja.dart';
import 'package:frontend/services/caderneta/armazenamento_local_caderneta.dart';
import 'package:frontend/services/caderneta/cliente_cadenas_supabase.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';
import 'package:frontend/services/clima/cliente_clima_altimetria.dart';
import 'package:frontend/services/clima/servico_clima_altimetria.dart';
import 'package:frontend/services/comunidade/cliente_interacoes_comunidade_supabase.dart';
import 'package:frontend/services/comunidade/repositorio_interacoes_via.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/http/cliente_http_aresta.dart';
import 'package:frontend/services/http/sync_dinamico_service.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/midia/seletor_foto_perfil.dart';
import 'package:frontend/services/preferencias/controlador_exploracao_clima_beta.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/services/smoke_ci/configuracao_smoke_ci.dart';
import 'package:frontend/services/smoke_ci/executor_jornada_smoke.dart';
import 'package:frontend/theme/temas.dart';
import 'package:frontend/widgets/modal_confirmacao_saida.dart';
import 'package:frontend/widgets/portao_conta_exclusao_agendada.dart';
import '../../fakes/armazenamento_seguro_sessao_fake.dart';
import '../../fakes/autenticador_nativo_fake.dart';
import '../../fakes/cliente_clima_altimetria_fake.dart';
import '../../fakes/cliente_http_fake.dart';
import '../../fakes/google_maps_platform_fake.dart';
import '../../fakes/seletor_foto_perfil_fake.dart';
import '../../fakes/geolocator_platform_fake.dart';
import '../../../tool/release_tools/servidor_smoke_ci.dart';
import '../../fakes/path_provider_platform_fake.dart';
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;

  late Directory tempDir;
  late GoogleMapsFlutterPlatform plataformaMapaOriginal;

  setUp(() {
    HttpOverrides.global = null;
    SharedPreferences.setMockInitialValues(<String, Object>{
      'accepted_legal_version': kLegalVersion > 1 ? kLegalVersion - 1 : 0,
    });
    PackageInfo.setMockInitialValues(
      appName: 'Aresta Climb',
      packageName: 'com.arestaclimb.app',
      version: '0.2.8',
      buildNumber: '1',
      buildSignature: '',
    );
    FeedbackOrchestrator.debugIsConfiguredOverride = false;
    AutenticadorNativoCanal.redefinirParaTestes();
    ServicoAutenticacaoLocal.redefinirParaTestes();
    RepositorioInteracoesViaMemoria.redefinirParaTestes();
    SeletorFotoPerfilNativo.redefinirParaTestes();
    ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
    ControladorExploracaoClimaBeta.instancia.restaurarPadraoEmMemoria();
    ModalConfirmacaoSaida.resetarSessaoParaTestes();
    tempDir = Directory.systemTemp.createTempSync('smoke_executor_aresta_');
    PathProviderPlatform.instance = PathProviderPlatformFake(tempDir.path);
    GeolocatorPlatform.instance = GeolocatorPlatformFake();
    plataformaMapaOriginal = GoogleMapsFlutterPlatform.instance;
    GoogleMapsFlutterPlatform.instance = GoogleMapsPlatformFake();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('dev.fluttercommunity.plus/connectivity'),
          (chamada) async => chamada.method == 'check' ? ['wifi'] : null,
        );
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('dev.fluttercommunity.plus/connectivity'),
          null,
        );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel(AutenticadorNativoCanal.nomeCanal),
          null,
        );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel(CanalAvaliacaoLojaMetodo.nomeCanal),
          null,
        );
    SyncService.baseUrlOverride = null;
    FeedbackOrchestrator.debugIsConfiguredOverride = null;
    AutenticadorNativoCanal.redefinirParaTestes();
    ServicoAutenticacaoLocal.redefinirParaTestes();
    RepositorioInteracoesViaMemoria.redefinirParaTestes();
    RepositorioCadernetaLocal.instancia = null;
    SeletorFotoPerfilNativo.redefinirParaTestes();
    ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
    ControladorExploracaoClimaBeta.instancia.restaurarPadraoEmMemoria();
    ModalConfirmacaoSaida.resetarSessaoParaTestes();
    ServicoClimaAltimetria.redefinirParaTestes();
    GoogleMapsFlutterPlatform.instance = plataformaMapaOriginal;
    excluirDiretorioTemporarioSeguro(tempDir);
  });

  void configurarViewportMovel(WidgetTester tester) {
    tester.view.physicalSize = const Size(1236, 2745);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  void registrarMockCanalAutenticacaoOidc(
    ServidorSmokeCi servidor, {
    bool falhar = false,
    Duration atrasoSelecaoFoto = Duration.zero,
  }) {
    const canalAuth = MethodChannel(AutenticadorNativoCanal.nomeCanal);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(canalAuth, (MethodCall call) async {
      if (call.method == 'solicitarIdTokenGoogle' ||
          call.method == 'solicitarIdTokenApple') {
        if (falhar) {
          return <String, dynamic>{
            'erroCodigo': 'falha_simulada',
            'erroMensagem': 'Falha simulada no canal nativo',
          };
        }
        final args = call.arguments as Map<dynamic, dynamic>?;
        final rawNonce =
            (args?['rawNonce'] as String?)?.trim() ?? 'nonce_canal_nativo';
        final webClientId =
            (args?['webClientId'] as String?)?.trim() ?? 'smoke-web-client';
        final client = HttpClient();
        final req = await client.postUrl(
          servidor.uriLocalHost.replace(path: '/__smoke__/oidc-token'),
        );
        req.headers.contentType = ContentType.json;
        req.write(jsonEncode(<String, dynamic>{
          'rawNonce': rawNonce,
          'webClientId': webClientId,
          'provedor':
              call.method == 'solicitarIdTokenApple' ? 'apple' : 'google',
        }));
        final resp = await req.close();
        final mapa = jsonDecode(
          await utf8.decoder.bind(resp).join(),
        ) as Map<String, dynamic>;
        client.close(force: true);
        return mapa;
      }
      return null;
    });
    SeletorFotoPerfilNativo.instancia = SeletorFotoPerfilNativo(
      capturadorImagem: (_) async {
        if (atrasoSelecaoFoto > Duration.zero) {
          await Future<void>.delayed(atrasoSelecaoFoto);
        }
        return SeletorFotoPerfilFake.webpMinimoValido;
      },
    );
  }

  Future<void> executarEVerificarJornadaCompleta({
    required WidgetTester tester,
    required TargetPlatform plataforma,
    required String tokenSmoke,
    Duration atrasoSelecaoFoto = Duration.zero,
    Duration atrasoAtualizacaoPerfil = Duration.zero,
    Duration timeoutInvarianteAssincrona = const Duration(seconds: 8),
    bool esperarSucesso = true,
    ArmazenamentoSeguroSessao? armazenamentoSeguro,
  }) async {
    HttpOverrides.global = null;
    configurarViewportMovel(tester);

    late Map<String, dynamic> resultadoLocal;
    late Map<String, dynamic> relatorioServidor;
    late ServicoAutenticacao servicoAuth;
    late RepositorioCadernetaLocal repoCaderneta;
    var chamadasSolicitarAvaliacaoNativa = 0;

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel(CanalAvaliacaoLojaMetodo.nomeCanal),
          (MethodCall call) async {
            if (call.method == 'estaEmAmbienteTeste') return true;
            if (call.method == 'solicitarAvaliacaoNativa') {
              chamadasSolicitarAvaliacaoNativa++;
              return <String, dynamic>{'status': 'solicitado'};
            }
            return null;
          },
        );

    await tester.runAsync(() async {
      await ControladorIdiomaApp.garantirFormatacaoDatasInicializada();
      final servidor = await ServidorSmokeCi.iniciar(
        tokenEsperado: tokenSmoke,
        atrasoUploadAvatar: atrasoAtualizacaoPerfil,
      );
      SyncDinamicoService? syncDinamicoService;
      try {
        registrarMockCanalAutenticacaoOidc(
          servidor,
          atrasoSelecaoFoto: atrasoSelecaoFoto,
        );
        final cfg = ConfiguracaoSmokeCi.validar(
          servidorUrl: servidor.uriLocalHost.toString(),
          token: tokenSmoke,
        );

        final editor = EditorDeCroqui();
        syncDinamicoService = SyncDinamicoService(uriBase: cfg.uriBase);
        final datasetRepo = DatasetRepository(
          editorDeCroqui: editor,
          syncDinamicoService: syncDinamicoService,
        );
        final syncService = SyncService(
          datasetRepository: datasetRepo,
          syncDinamicoService: syncDinamicoService,
        );
        ServicoClimaAltimetria.instancia = ServicoClimaAltimetria(
          armazenamento: ArmazenamentoClimaMemoriaFake(),
          fonteRemota: ClienteClimaAltimetria(
            urlBaseSupabase: cfg.uriBase.toString(),
            urlBaseClimaDinamico: cfg.uriBase.toString(),
            chaveAnonima: 'smoke-anon-key',
          ),
          syncDinamicoService: syncDinamicoService,
        );
        repoCaderneta = RepositorioCadernetaLocal(
          armazenamento: armazenamentoSeguro != null
              ? ArmazenamentoLocalCaderneta(
                  armazenamentoSeguro: armazenamentoSeguro,
                )
              : null,
          clienteCadenas: ClienteCadenasSupabase(
            resolvedorBaseUrl: () => cfg.uriBase.toString(),
            resolvedorAnonKey: () => 'smoke-anon-key',
          ),
        );
        RepositorioCadernetaLocal.instancia = repoCaderneta;

        final servicoBase = ServicoAutenticacaoLocal(
          repositorio: repoCaderneta,
          obterUrlSupabase: () => cfg.uriBase.toString(),
          obterAnonKeySupabase: () => 'smoke-anon-key',
        );
        servicoAuth = servicoBase;
        ServicoAutenticacaoLocal.instancia = servicoBase;

        final repoInteracoes = RepositorioInteracoesViaMemoria(
          repositorioCaderneta: repoCaderneta,
          servicoAutenticacao: servicoAuth,
          clienteFila: ClienteInteracoesComunidadeSupabase(
            resolvedorBaseUrl: () => cfg.uriBase.toString(),
            resolvedorAnonKey: () => 'smoke-anon-key',
          ),
          leitorComunidade: syncDinamicoService,
        );
        RepositorioInteracoesViaMemoria.instancia = repoInteracoes;
        servicoBase.configurarLimpadorInteracoesLocais(
          repoInteracoes.limparDadosContaLocal,
        );

        final navKeySmoke = GlobalKey<NavigatorState>();
        final termosAceitos = ValueNotifier<bool>(false);
        final geracaoArvoreRaiz = ValueNotifier<int>(0);
        addTearDown(termosAceitos.dispose);
        addTearDown(geracaoArvoreRaiz.dispose);

        await tester.pumpWidget(
          TranslationProvider(
            child: ValueListenableBuilder<IdiomaApp>(
              valueListenable: ControladorIdiomaApp.instancia.notificadorIdioma,
              builder: (context, idiomaAtual, _) => BetterFeedback(
                localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
                  DelegadoLocalizacaoFeedback.instancia,
                ],
                localeOverride: idiomaAtual.locale,
                child: MaterialApp(
                  navigatorKey: navKeySmoke,
                  locale: idiomaAtual.locale,
                  supportedLocales: AppLocaleUtils.supportedLocales,
                  localizationsDelegates: GlobalMaterialLocalizations.delegates,
                  themeMode: ThemeMode.dark,
                  theme: construirTemaClaro().copyWith(platform: plataforma),
                  darkTheme: construirTemaEscuro().copyWith(platform: plataforma),
                  home: ValueListenableBuilder<bool>(
                    valueListenable: termosAceitos,
                    builder: (context, aceito, _) {
                      if (!aceito) {
                        return TermsOfUsePage(
                          isUpdatingTerms: kLegalVersion > 1,
                          onAccepted: () async {
                            final p = await SharedPreferences.getInstance();
                            await p.setInt(
                              'accepted_legal_version',
                              kLegalVersion,
                            );
                            await p.setString(
                              'accepted_legal_timestamp',
                              DateTime.now().toIso8601String(),
                            );
                            termosAceitos.value = true;
                          },
                        );
                      }
                      return ValueListenableBuilder<int>(
                        valueListenable: geracaoArvoreRaiz,
                        builder: (context, geracao, _) =>
                            PortaoContaExclusaoAgendada(
                              key: ValueKey<int>(geracao),
                              navigatorKey: navKeySmoke,
                              servicoAutenticacao: servicoAuth,
                              child: TreeNavigationWrapper(
                                key: TreeNavigationWrapper.navKey,
                                datasetRepo: datasetRepo,
                                syncService: syncService,
                              ),
                            ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        final futuroRelatorio = servidor.aguardarRelatorio();
        final executor = ExecutorJornadaSmoke(
          configuracao: cfg,
          datasetRepo: datasetRepo,
          syncService: syncService,
          syncDinamicoService: syncDinamicoService,
          repositorioCaderneta: repoCaderneta,
          servicoAutenticacao: servicoAuth,
          repositorioInteracoes: repoInteracoes,
          timeoutInvarianteAssincrona: timeoutInvarianteAssincrona,
          aoRemontarArvoreRaiz: () async {
            geracaoArvoreRaiz.value++;
          },
          aguardarFrameUi: () => Future<void>.delayed(
            const Duration(milliseconds: 5),
          ),
        );
        resultadoLocal = await executor.executarEEnviarRelatorio();
        relatorioServidor = await futuroRelatorio;
        await Future<void>.delayed(const Duration(milliseconds: 20));
      } finally {
        if (atrasoAtualizacaoPerfil > Duration.zero) {
          await Future<void>.delayed(atrasoAtualizacaoPerfil);
        }
        syncDinamicoService?.dispose();
        await servidor.encerrar();
      }
    });

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 12));
    await tester.pump(const Duration(seconds: 12));

    if (!esperarSucesso) {
      expect(resultadoLocal['sucesso'], isFalse);
      expect(relatorioServidor['sucesso'], isFalse);
      expect(
        (relatorioServidor['erros'] as List<dynamic>).join('\n'),
        contains(
          'Upload de foto de perfil via DialogoEditarPerfil não gerou URL pública válida no Cloudflare R2.',
        ),
      );
      return;
    }

    expect(
      resultadoLocal['sucesso'],
      isTrue,
      reason: 'Erros locais: ${resultadoLocal['erros']}',
    );
    expect(relatorioServidor['sucesso'], isTrue);
    expect(
      relatorioServidor['etapas'],
      containsAll(<String>[
        'termos_legais_aceitos_ui',
        'termos_legais_aceitos',
        'croqui_protobuf_aberto',
        'indice_dinamico_e_previsao_validados',
        'modo_padrao_classico_sem_clima_beta_ui',
        'atalho_avaliar_loja_visivel_perfil_ui',
        'atalho_configuracoes_e_idioma_login_ui',
        'onboarding_otp_cancelado_sem_perfil_ui',
        'login_magic_code_otp_ui_concluido',
        'login_apple_ui_validado',
        'arvore_ui_navegada',
        'isolamento_multiusuario_offline_otp_google_ui',
        'login_google_nativo_ui_concluido',
        'retorno_contextual_pos_login_via_ui',
        'foto_perfil_upload_storage_ui',
        'foto_perfil_removida_delete_r2_ui',
        'perfil_editado_modal_ui_sincronizado',
        'tentativa_sem_voto_quorum_2_de_3_ui',
        'cadena_voto_e_beta_modal_ui_registrados',
        'quorum_consenso_3_de_3_atingido_ui',
        'consenso_estatico_sem_pilulas_via_ui',
        'comentario_editado_modal_ui',
        'comentario_excluido_pelo_autor_ui',
        'alerta_editado_pelo_autor_ui',
        'alerta_resolucao_desfeita_snackbar_ui',
        'alerta_waze_outbox_e_confirmacao_ui',
        'bolha_alerta_mapa_interativo_confirmada_ui',
        'meu_alerta_excluido_caderneta_ui',
        'crud_cadena_caderneta_ui',
        'agendamento_exclusao_e_ocultacao_ui',
        'sair_conta_offline_portao_carencia_ui',
        'portao_carencia_persistido_offline_ui',
        'cancelamento_exclusao_restaurado_ui',
        'caderneta_alertas_refresh_e_exclusao_ui',
      ]),
    );
    expect(servicoAuth.estaAutenticado, isTrue);
    expect(servicoAuth.obterPerfil().estaEmCarenciaExclusao, isFalse);
    expect(repoCaderneta.calcularEstatisticas().totalCadenas, greaterThanOrEqualTo(1));
    expect(chamadasSolicitarAvaliacaoNativa, 0);
  }

  testWidgets(
    'executa jornada completa Android via UI real: OTP, ocultação Apple, Google OIDC id_token, perfil, modal cadena/voto/beta, alerta Waze offline/+1, Caderneta e exclusão',
    (WidgetTester tester) async {
      await executarEVerificarJornadaCompleta(
        tester: tester,
        plataforma: TargetPlatform.android,
        tokenSmoke: 'tok_exec_android',
      );
    },
  );

  testWidgets(
    'aguarda saída efetiva do Hub de Perfil no logout quando o cofre seguro demora vários quadros para limpar tokens',
    (WidgetTester tester) async {
      Future<void> aguardarQuadros(int quantidade) async {
        for (var i = 0; i < quantidade; i++) {
          final quadro = Completer<void>();
          SchedulerBinding.instance.addPostFrameCallback((_) {
            if (!quadro.isCompleted) quadro.complete();
          });
          SchedulerBinding.instance.scheduleFrame();
          await quadro.future;
        }
      }

      var viuTokenAutenticado = false;
      final cofreLentoNoLogout = ArmazenamentoSeguroSessaoFake(
        aoAntesDeSalvarTokens: ({accessToken, refreshToken}) async {
          if (accessToken != null && accessToken.trim().isNotEmpty) {
            viuTokenAutenticado = true;
            return;
          }
          if (viuTokenAutenticado &&
              accessToken == null &&
              refreshToken == null) {
            viuTokenAutenticado = false;
            await aguardarQuadros(25);
          }
        },
      );

      await executarEVerificarJornadaCompleta(
        tester: tester,
        plataforma: TargetPlatform.android,
        tokenSmoke: 'tok_exec_android_logout_lento',
        armazenamentoSeguro: cofreLentoNoLogout,
      );
    },
  );

  testWidgets(
    'executa jornada completa iOS via UI real: OTP, Apple OIDC nativo, Google OIDC id_token com nonce, perfil com latência assíncrona de transcodificação/upload R2, modais de interação e exclusão',
    (WidgetTester tester) async {
      await executarEVerificarJornadaCompleta(
        tester: tester,
        plataforma: TargetPlatform.iOS,
        tokenSmoke: 'tok_exec_ios',
        atrasoSelecaoFoto: const Duration(milliseconds: 520),
        atrasoAtualizacaoPerfil: const Duration(milliseconds: 450),
      );
    },
  );

  testWidgets(
    'reporta falha de invariante quando upload de avatar excede timeoutInvarianteAssincrona',
    (WidgetTester tester) async {
      await executarEVerificarJornadaCompleta(
        tester: tester,
        plataforma: TargetPlatform.android,
        tokenSmoke: 'tok_exec_timeout_r2',
        atrasoAtualizacaoPerfil: const Duration(milliseconds: 700),
        timeoutInvarianteAssincrona: const Duration(milliseconds: 40),
        esperarSucesso: false,
      );
    },
  );

  testWidgets(
    'executa jornada headless sem árvore montada e registra cadena com sucesso',
    (WidgetTester tester) async {
      HttpOverrides.global = null;
      late Map<String, dynamic> resultado;
      late Map<String, dynamic> recebido;
      late RepositorioCadernetaLocal repoCaderneta;

      await tester.runAsync(() async {
        final servidor = await ServidorSmokeCi.iniciar(
          tokenEsperado: 'tok_exec_headless',
        );
        try {
          registrarMockCanalAutenticacaoOidc(servidor);
          final cfg = ConfiguracaoSmokeCi.validar(
            servidorUrl: servidor.uriLocalHost.toString(),
            token: 'tok_exec_headless',
          );
          final editor = EditorDeCroqui();
          final datasetRepo = DatasetRepository(editorDeCroqui: editor);
          final syncService = SyncService(datasetRepository: datasetRepo);
          repoCaderneta = RepositorioCadernetaLocal(
            clienteCadenas: ClienteCadenasSupabase(
              resolvedorBaseUrl: () => cfg.uriBase.toString(),
              resolvedorAnonKey: () => 'smoke-anon-key',
            ),
          );
          final servicoAuth = ServicoAutenticacaoLocal(
            repositorio: repoCaderneta,
            obterUrlSupabase: () => cfg.uriBase.toString(),
            obterAnonKeySupabase: () => 'smoke-anon-key',
          );

          final futuroRelatorio = servidor.aguardarRelatorio();
          final executor = ExecutorJornadaSmoke(
            configuracao: cfg,
            datasetRepo: datasetRepo,
            syncService: syncService,
            repositorioCaderneta: repoCaderneta,
            servicoAutenticacao: servicoAuth,
          );
          resultado = await executor.executarEEnviarRelatorio();
          recebido = await futuroRelatorio;
          await Future<void>.delayed(const Duration(milliseconds: 20));
        } finally {
          await servidor.encerrar();
        }
      });

      expect(resultado['sucesso'], isTrue);
      expect(recebido['sucesso'], isTrue);
      expect(
        recebido['etapas'],
        containsAll(<String>[
          'login_google_nativo_ui_concluido',
          'perfil_editado_modal_ui_sincronizado',
          'cadena_voto_e_beta_modal_ui_registrados',
        ]),
      );
      expect(repoCaderneta.calcularEstatisticas().totalCadenas, 1);
    },
  );

  testWidgets(
    'reporta falha estruturada (sucesso=false) ao servidor quando o login OIDC falha',
    (WidgetTester tester) async {
      HttpOverrides.global = null;
      late Map<String, dynamic> resultado;
      late Map<String, dynamic> recebido;

      await tester.runAsync(() async {
        final servidor = await ServidorSmokeCi.iniciar(tokenEsperado: 'tok_exec_2');
        try {
          registrarMockCanalAutenticacaoOidc(servidor, falhar: true);
          final cfg = ConfiguracaoSmokeCi.validar(
            servidorUrl: servidor.uriLocalHost.toString(),
            token: 'tok_exec_2',
          );
          final editor = EditorDeCroqui();
          final datasetRepo = DatasetRepository(editorDeCroqui: editor);
          final syncService = SyncService(datasetRepository: datasetRepo);
          final repoCaderneta = RepositorioCadernetaLocal();
          final servicoAuth = ServicoAutenticacaoLocal(
            repositorio: repoCaderneta,
            obterUrlSupabase: () => cfg.uriBase.toString(),
            obterAnonKeySupabase: () => 'smoke-anon-key',
          );

          final futuroRelatorio = servidor.aguardarRelatorio();
          final executor = ExecutorJornadaSmoke(
            configuracao: cfg,
            datasetRepo: datasetRepo,
            syncService: syncService,
            repositorioCaderneta: repoCaderneta,
            servicoAutenticacao: servicoAuth,
          );
          resultado = await executor.executarEEnviarRelatorio();
          recebido = await futuroRelatorio;
          await Future<void>.delayed(const Duration(milliseconds: 20));
        } finally {
          await servidor.encerrar();
        }
      });

      expect(resultado['sucesso'], isFalse);
      expect(recebido['sucesso'], isFalse);
      expect((recebido['erros'] as List<dynamic>).isNotEmpty, isTrue);
    },
  );

  testWidgets(
    'reporta falha de invariante quando servidor OIDC retorna sessão sem user_id autenticado',
    (WidgetTester tester) async {
      HttpOverrides.global = null;
      late Map<String, dynamic> resultado;
      late Map<String, dynamic> recebido;

      await tester.runAsync(() async {
        final servidor = await ServidorSmokeCi.iniciar(tokenEsperado: 'tok_exec_3');
        try {
          final cfg = ConfiguracaoSmokeCi.validar(
            servidorUrl: servidor.uriLocalHost.toString(),
            token: 'tok_exec_3',
          );
          final editor = EditorDeCroqui();
          final datasetRepo = DatasetRepository(editorDeCroqui: editor);
          final syncService = SyncService(datasetRepository: datasetRepo);
          final repoCaderneta = RepositorioCadernetaLocal();
          final clienteSemVinculo = ClienteHttpFake(
            respostaPadrao: http.Response(
              '{"access_token":"tok","user":{"id":""}}',
              200,
              headers: const {'content-type': 'application/json'},
            ),
          );
          final authInvalido = ServicoAutenticacaoLocal(
            repositorio: repoCaderneta,
            clienteSupabase: ClienteSupabaseAutenticacao(
              clienteHttp: ClienteHttpAresta.paraTestes(clienteSemVinculo),
              obterUrlSupabase: () => cfg.uriBase.toString(),
              autenticadorNativo: AutenticadorNativoFake.jwtDeterministico(),
            ),
            obterAnonKeySupabase: () => 'smoke-anon-key',
          );

          final futuroRelatorio = servidor.aguardarRelatorio();
          final executor = ExecutorJornadaSmoke(
            configuracao: cfg,
            datasetRepo: datasetRepo,
            syncService: syncService,
            repositorioCaderneta: repoCaderneta,
            servicoAutenticacao: authInvalido,
          );
          resultado = await executor.executarEEnviarRelatorio();
          recebido = await futuroRelatorio;
          await Future<void>.delayed(const Duration(milliseconds: 20));
        } finally {
          await servidor.encerrar();
        }
      });

      expect(resultado['sucesso'], isFalse);
      expect(recebido['sucesso'], isFalse);
      expect((recebido['erros'] as List<dynamic>).isNotEmpty, isTrue);
    },
  );
}
