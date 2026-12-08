// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'dart:io';
import 'package:feedback/feedback.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:frontend/application_managers/feedback/orquestrador_feedback.dart';
import 'package:frontend/data/modelos/perfil_escalador.dart';
import 'package:frontend/idioma/tradutor_app.dart';
import 'package:frontend/navigation/wrapper_navegacao_arvore.dart';
import 'package:frontend/services/autenticacao/autenticador_nativo.dart';
import 'package:frontend/services/autenticacao/servico_autenticacao.dart';
import 'package:frontend/services/caderneta/cliente_cadenas_supabase.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';
import 'package:frontend/services/clima/cliente_clima_altimetria_supabase.dart';
import 'package:frontend/services/clima/servico_clima_altimetria.dart';
import 'package:frontend/services/comunidade/cliente_fila_interacoes_supabase.dart';
import 'package:frontend/services/comunidade/repositorio_interacoes_via.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/midia/seletor_foto_perfil.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/services/smoke_ci/configuracao_smoke_ci.dart';
import 'package:frontend/services/smoke_ci/executor_jornada_smoke.dart';
import 'package:frontend/theme/temas.dart';
import '../../fakes/cliente_clima_altimetria_fake.dart';
import '../../fakes/seletor_foto_perfil_fake.dart';
import '../../mocks/mock_geolocator_platform.dart';
import '../autenticacao/servico_autenticacao_fake.dart';
import '../../../tool/release_tools/servidor_smoke_ci.dart';

class _PathProviderTemp extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  final String dir;
  _PathProviderTemp(this.dir);

  @override
  Future<String?> getApplicationDocumentsPath() async => dir;

  @override
  Future<String?> getTemporaryPath() async => dir;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;

  late Directory tempDir;

  setUp(() {
    HttpOverrides.global = null;
    SharedPreferences.setMockInitialValues(<String, Object>{});
    FeedbackOrchestrator.debugIsConfiguredOverride = false;
    AutenticadorNativoCanal.redefinirParaTestes();
    ServicoAutenticacaoLocal.redefinirParaTestes();
    RepositorioInteracoesViaMemoria.redefinirParaTestes();
    SeletorFotoPerfilNativo.redefinirParaTestes();
    ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
    tempDir = Directory.systemTemp.createTempSync('smoke_executor_aresta_');
    PathProviderPlatform.instance = _PathProviderTemp(tempDir.path);
    GeolocatorPlatform.instance = MockGeolocatorPlatform();
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel(AutenticadorNativoCanal.nomeCanal),
          null,
        );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('app.escalada.croquis/seletor_midia'),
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
    ServicoClimaAltimetria.redefinirParaTestes();
    try {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    } catch (_) {}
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
    bool simularPkceGoogle = false,
  }) {
    const canalAuth = MethodChannel(AutenticadorNativoCanal.nomeCanal);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(canalAuth, (MethodCall call) async {
      if (call.method == 'solicitarIdTokenGoogle' ||
          call.method == 'solicitarIdTokenApple') {
        if (falhar) {
          return <String, dynamic>{'erro': 'Falha simulada no canal nativo'};
        }
        final args = call.arguments as Map<dynamic, dynamic>?;
        final urlPkce = args?['urlAutorizacaoPkce'] as String?;
        if (call.method == 'solicitarIdTokenGoogle' &&
            simularPkceGoogle &&
            urlPkce != null &&
            urlPkce.isNotEmpty) {
          final client = HttpClient();
          final req = await client.getUrl(Uri.parse(urlPkce));
          final resp = await req.close();
          final mapa = jsonDecode(
            await utf8.decoder.bind(resp).join(),
          ) as Map<String, dynamic>;
          client.close(force: true);
          return mapa;
        }
        final client = HttpClient();
        final req = await client.postUrl(
          servidor.uriLocalHost.replace(path: '/__smoke__/oidc-token'),
        );
        req.headers.contentType = ContentType.json;
        req.write(jsonEncode(<String, dynamic>{
          'rawNonce': 'nonce_canal_nativo',
          'webClientId': 'smoke-web-client',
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
    const canalMidia = MethodChannel('app.escalada.croquis/seletor_midia');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(canalMidia, (MethodCall call) async {
      if (call.method == 'selecionarFotoPerfil') {
        return SeletorFotoPerfilFake.webpMinimoValido;
      }
      return null;
    });
  }

  Future<void> executarEVerificarJornadaCompleta({
    required WidgetTester tester,
    required TargetPlatform plataforma,
    required bool simularPkceGoogle,
    required String tokenSmoke,
  }) async {
    HttpOverrides.global = null;
    configurarViewportMovel(tester);

    late Map<String, dynamic> resultadoLocal;
    late Map<String, dynamic> relatorioServidor;
    late ServicoAutenticacaoLocal servicoAuth;
    late RepositorioCadernetaLocal repoCaderneta;

    await tester.runAsync(() async {
      final servidor = await ServidorSmokeCi.iniciar(tokenEsperado: tokenSmoke);
      try {
        registrarMockCanalAutenticacaoOidc(
          servidor,
          simularPkceGoogle: simularPkceGoogle,
        );
        final cfg = ConfiguracaoSmokeCi.validar(
          servidorUrl: servidor.uriLocalHost.toString(),
          token: tokenSmoke,
        );

        final editor = EditorDeCroqui();
        final datasetRepo = DatasetRepository(editorDeCroqui: editor);
        final syncService = SyncService(datasetRepository: datasetRepo);
        ServicoClimaAltimetria.instancia = ServicoClimaAltimetria(
          armazenamento: ArmazenamentoClimaMemoriaFake(),
          fonteRemota: ClienteClimaAltimetriaSupabase(
            urlBaseSupabase: cfg.uriBase.toString(),
            chaveAnonima: 'smoke-anon-key',
          ),
        );
        repoCaderneta = RepositorioCadernetaLocal(
          clienteCadenas: ClienteCadenasSupabase(
            resolvedorBaseUrl: () => cfg.uriBase.toString(),
            resolvedorAnonKey: () => 'smoke-anon-key',
          ),
        );
        RepositorioCadernetaLocal.instancia = repoCaderneta;

        servicoAuth = ServicoAutenticacaoLocal(
          repositorio: repoCaderneta,
          obterUrlSupabase: () => cfg.uriBase.toString(),
          obterAnonKeySupabase: () => 'smoke-anon-key',
        );
        ServicoAutenticacaoLocal.instancia = servicoAuth;

        final repoInteracoes = RepositorioInteracoesViaMemoria(
          repositorioCaderneta: repoCaderneta,
          servicoAutenticacao: servicoAuth,
          clienteFila: ClienteFilaInteracoesSupabase(
            resolvedorBaseUrl: () => cfg.uriBase.toString(),
            resolvedorAnonKey: () => 'smoke-anon-key',
          ),
        );
        RepositorioInteracoesViaMemoria.instancia = repoInteracoes;

        await tester.pumpWidget(
          ValueListenableBuilder<IdiomaApp>(
            valueListenable: ControladorIdiomaApp.instancia.notificadorIdioma,
            builder: (context, idiomaAtual, _) => BetterFeedback(
              localeOverride: idiomaAtual.localeFeedbackCompativel,
              child: MaterialApp(
                themeMode: ThemeMode.dark,
                theme: construirTemaClaro().copyWith(platform: plataforma),
                darkTheme: construirTemaEscuro().copyWith(platform: plataforma),
                builder: (context, child) => EscopoIdiomaApp(
                  notificador: ControladorIdiomaApp.instancia.notificadorIdioma,
                  child: child!,
                ),
                home: TreeNavigationWrapper(
                  key: TreeNavigationWrapper.navKey,
                  datasetRepo: datasetRepo,
                  syncService: syncService,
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
          repositorioCaderneta: repoCaderneta,
          servicoAutenticacao: servicoAuth,
          repositorioInteracoes: repoInteracoes,
          aguardarFrameUi: () => Future<void>.delayed(
            const Duration(milliseconds: 5),
          ),
        );
        resultadoLocal = await executor.executarEEnviarRelatorio();
        relatorioServidor = await futuroRelatorio;
        await Future<void>.delayed(const Duration(milliseconds: 20));
      } finally {
        await servidor.encerrar();
      }
    });

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 12));
    await tester.pump(const Duration(seconds: 12));

    expect(
      resultadoLocal['sucesso'],
      isTrue,
      reason: 'Erros locais: ${resultadoLocal['erros']}',
    );
    expect(relatorioServidor['sucesso'], isTrue);
    expect(
      relatorioServidor['etapas'],
      containsAll(<String>[
        'termos_legais_aceitos',
        'croqui_protobuf_aberto',
        'atalho_configuracoes_e_idioma_login_ui',
        'login_magic_code_otp_ui_concluido',
        'login_apple_ui_validado',
        'login_google_nativo_ui_concluido',
        'foto_perfil_upload_storage_ui',
        'perfil_editado_modal_ui_sincronizado',
        'arvore_ui_navegada',
        'cadena_voto_e_beta_modal_ui_registrados',
        'consenso_estatico_sem_pilulas_via_ui',
        'comentario_editado_modal_ui',
        'comentario_excluido_pelo_autor_ui',
        'alerta_editado_pelo_autor_ui',
        'alerta_resolucao_desfeita_snackbar_ui',
        'alerta_waze_outbox_e_confirmacao_ui',
        'bolha_alerta_mapa_interativo_confirmada_ui',
        'meu_alerta_excluido_caderneta_ui',
        'caderneta_alertas_refresh_e_exclusao_ui',
      ]),
    );
    expect(servicoAuth.estaAutenticado, isFalse);
    expect(repoCaderneta.calcularEstatisticas().totalCadenas, 0);
  }

  testWidgets(
    'executa jornada completa Android via UI real: OTP, ocultação Apple, Google OIDC, perfil, modal cadena/voto/beta, alerta Waze offline/+1, Caderneta e exclusão',
    (WidgetTester tester) async {
      await executarEVerificarJornadaCompleta(
        tester: tester,
        plataforma: TargetPlatform.android,
        simularPkceGoogle: false,
        tokenSmoke: 'tok_exec_android',
      );
    },
  );

  testWidgets(
    'executa jornada completa iOS via UI real: OTP, Apple OIDC nativo, Google PKCE S256, perfil, modais de interação e exclusão',
    (WidgetTester tester) async {
      await executarEVerificarJornadaCompleta(
        tester: tester,
        plataforma: TargetPlatform.iOS,
        simularPkceGoogle: true,
        tokenSmoke: 'tok_exec_ios',
      );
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
    'reporta falha de invariante quando serviço retorna perfil sem vínculo autenticado',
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
          final authInvalido = _ServicoAutenticacaoSemVinculo(repoCaderneta);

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
      expect(
        (recebido['erros'] as List<dynamic>).join('\n'),
        contains('Perfil não ficou autenticado'),
      );
    },
  );
}

class _ServicoAutenticacaoSemVinculo extends ServicoAutenticacaoFake {
  _ServicoAutenticacaoSemVinculo(RepositorioCaderneta repo)
      : super(repositorio: repo);

  @override
  Future<PerfilEscalador> entrarComGoogle() async => obterPerfil();
}
