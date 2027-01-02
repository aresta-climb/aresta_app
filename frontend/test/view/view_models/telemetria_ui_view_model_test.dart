// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/avaliacao_loja/orquestrador_avaliacao_loja.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/firebase/remote_config.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/view/view_models/telemetria_ui_view_model.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';
import '../../fakes/app_logger_fake.dart';
import '../../fakes/firebase_remote_config_fake.dart';
import '../../fakes/telemetria_service_fake.dart';
import '../../fakes/plataforma_lancador_url_fake.dart';
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late TelemetriaServiceFake telemetria;
  late AppLoggerFake logger;
  late PlataformaLancadorUrlFake launcher;
  late RemoteConfigService remoteOriginal;

  setUp(() {
    telemetria = TelemetriaServiceFake();
    logger = AppLoggerFake();
    launcher = PlataformaLancadorUrlFake();
    TelemetryService.instance = telemetria;
    AppLogger.instance = logger;
    UrlLauncherPlatform.instance = launcher;
    remoteOriginal = RemoteConfigService.instance;
    RemoteConfigService.instance.debugRemoteConfig = FirebaseRemoteConfigFake()
      ..valoresRemotos['whatsapp_community_url'] =
          'https://chat.whatsapp.com/grupo_aresta';
  });

  tearDown(() {
    RemoteConfigService.instance.debugRemoteConfig = null;
    RemoteConfigService.instance = remoteOriginal;
  });

  testWidgets('registra eventos de telemetria de banners, filtros, abas, feedback e navegação interna', (tester) async {
    TelemetriaUiViewModel.registrarSalvarOfflineBanner(null);
    TelemetriaUiViewModel.registrarSalvarOfflineBanner('cipo');
    TelemetriaUiViewModel.registrarAberturaSetorLocalizacao(
      cragId: 'cipo',
      nomeSetor: 'Farofa',
      nomeVia: 'Via 1',
    );
    TelemetriaUiViewModel.registrarAcaoGuardiaoSaida('cipo', 'exibir_modal');
    TelemetriaUiViewModel.registrarAcaoPainelFiltros(
      cragId: null,
      acao: 'ignorar',
      abaEfetiva: 'Setores',
    );
    TelemetriaUiViewModel.registrarOrdenacaoPainelFiltros(
      cragId: 'cipo',
      abaEfetiva: 'Setores',
      detalhe: 'grau_asc',
    );
    TelemetriaUiViewModel.registrarAberturaFeedback(
      origem: 'app_bar',
      temCroqui: true,
      idCroqui: 'cipo',
    );
    TelemetriaUiViewModel.registrarNavegacaoAbaPorIndice(0);
    expect(
      telemetria.recordedParams['navegar_aba']?['acao'],
      equals('inicio'),
    );
    TelemetriaUiViewModel.registrarNavegacaoAbaPorIndice(1);
    expect(
      telemetria.recordedParams['navegar_aba']?['acao'],
      equals('explorar'),
    );
    TelemetriaUiViewModel.registrarNavegacaoAbaPorIndice(2);
    expect(
      telemetria.recordedParams['navegar_aba']?['acao'],
      equals('perfil'),
    );
    TelemetriaUiViewModel.registrarNavegacaoAbaPorIndice(3);
    expect(
      telemetria.recordedParams['navegar_aba']?['acao'],
      equals('desconhecida'),
    );
    TelemetriaUiViewModel.registrarNavegacaoAbaPorIndice(99);
    TelemetriaUiViewModel.registrarEventoComunidade(
      'abrir_termos_uso',
      acao: 'abrir_termos_uso',
    );
    TelemetriaUiViewModel.registrarAcaoBetaAberto(
      'abrir_modal_beta',
      origem: 'home_header',
    );

    final cronometro = Stopwatch()..start();
    TelemetriaUiViewModel.registrarNavegacaoInternaCroqui(
      cragId: 'cipo',
      destino: 'setor',
      cronometro: cronometro,
      nomeSetor: 'Farofa',
    );
    tester.binding.scheduleFrame();
    await tester.pump();

    expect(
      telemetria.recordedEvents.contains('banner_modo_online'),
      isTrue,
    );
    expect(
      telemetria.recordedEvents.contains('guardiao_saida'),
      isTrue,
    );
    expect(
      telemetria.recordedEvents.contains('alterar_ordenacao'),
      isTrue,
    );
    expect(
      telemetria.recordedParams['navegar_aba']?['acao'],
      equals('desconhecida'),
    );
  });

  test('abre links externos auditados cobrindo sucesso, recusa do SO, bloqueio de esquema e exceção', () async {
    await TelemetriaUiViewModel.abrirWhatsappBetaAberto();
    await TelemetriaUiViewModel.abrirInstagramBetaAberto();
    expect(
      await TelemetriaUiViewModel.abrirLinkMarkdownAuditado('javascript:alert(1)'),
      isFalse,
    );
    expect(
      await TelemetriaUiViewModel.abrirLinkMarkdownAuditado('https://arestaclimb.com'),
      isTrue,
    );
    expect(
      await TelemetriaUiViewModel.abrirLinkSobreTimeAuditado(
        'https://github.com/aresta-climb',
        'GitHub',
      ),
      isTrue,
    );
    expect(
      await TelemetriaUiViewModel.abrirLinkExternoAuditado(
        'https://github.com/aresta-climb',
        'GitHub',
        origem: 'comunidade',
      ),
      isTrue,
    );

    launcher.urlsAbertas.clear();
    launcher.aoAbrirUrl = (_, _) async => launcher.urlsAbertas.length > 1;
    expect(
      await TelemetriaUiViewModel.abrirUrlComFallbackExterno(
        'https://arestaclimb.com',
      ),
      isTrue,
    );
    expect(launcher.urlsAbertas.length, 2);

    launcher.aoAbrirUrl = null;
    expect(
      await TelemetriaUiViewModel.abrirUrlComFallbackExterno(
        'https://arestaclimb.com',
        tentarModoPadraoPrimeiro: false,
      ),
      isTrue,
    );

    launcher.resultadoSimulado = false;
    expect(
      await TelemetriaUiViewModel.abrirLinkSobreTimeAuditado(
        'https://github.com/aresta-climb',
        'GitHub',
      ),
      isFalse,
    );
    expect(
      await TelemetriaUiViewModel.abrirLinkExternoAuditado(
        'https://github.com/aresta-climb',
        'GitHub',
        origem: 'comunidade',
      ),
      isFalse,
    );

    launcher.erroSimulado = Exception('Falha simulada do launcher');
    await TelemetriaUiViewModel.abrirWhatsappBetaAberto();
    await TelemetriaUiViewModel.abrirInstagramBetaAberto();
    expect(
      await TelemetriaUiViewModel.abrirLinkMarkdownAuditado('https://arestaclimb.com'),
      isFalse,
    );
    expect(
      await TelemetriaUiViewModel.abrirLinkSobreTimeAuditado(
        'https://github.com/aresta-climb',
        'GitHub',
      ),
      isFalse,
    );
    expect(
      await TelemetriaUiViewModel.abrirLinkExternoAuditado(
        'https://github.com/aresta-climb',
        'GitHub',
        origem: 'comunidade',
      ),
      isFalse,
    );
    expect(
      await TelemetriaUiViewModel.abrirUrlComFallbackExterno('https://arestaclimb.com'),
      isFalse,
    );
    expect(logger.recordedErrors.length, greaterThanOrEqualTo(6));
  });

  test('abrirAvaliacaoLojaModalBeta delega ao OrquestradorAvaliacaoLoja com origem modal_beta', () async {
    final orq = OrquestradorAvaliacaoLoja(
      telemetria: telemetria,
      ehIosOverride: false,
    );
    expect(
      await TelemetriaUiViewModel.abrirAvaliacaoLojaModalBeta(
        orquestrador: orq,
      ),
      isTrue,
    );
    expect(
      telemetria.recordedParams['acao_avaliacao_loja'],
      {
        'acao': 'abrir_loja_manual',
        'origem': 'modal_beta',
        'plataforma': 'android',
        'sucesso': 'true',
      },
    );
  });
}
