// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/avaliacao_loja/orquestrador_avaliacao_loja.dart';
import 'package:frontend/services/avaliacao_loja/resolvedor_url_loja.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/firebase/remote_config.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/view/view_models/verificador_versao_app_view_model.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';
import '../../fakes/app_logger_fake.dart';
import '../../fakes/fabrica_servicos_reais_teste.dart';
import '../../fakes/firebase_remote_config_fake.dart';
import '../../fakes/telemetria_service_fake.dart';
import '../../fakes/plataforma_lancador_url_fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late TelemetriaServiceFake telemetria;
  late PlataformaLancadorUrlFake launcher;

  setUp(() {
    telemetria = TelemetriaServiceFake();
    launcher = PlataformaLancadorUrlFake();
    TelemetryService.instance = telemetria;
    UrlLauncherPlatform.instance = launcher;
    PackageInfo.setMockInitialValues(
      appName: 'Aresta',
      packageName: 'app.escalada.croquis',
      version: '0.3.0',
      buildNumber: '10',
      buildSignature: '',
    );
  });

  tearDown(() {
    RemoteConfigService.instance.debugRemoteConfig = null;
    TelemetryService.resetForTesting();
  });

  test('classifica bloqueio duro, banner suave e recomendado, fecha banner e abre loja oficial', () async {
    final (:servico, :sdkFake) = criarRemoteConfigRealTeste(
      recommendedVersion: 15,
      storeUrlIos: 'https://apps.apple.com/app/aresta/id123',
    );
    final vm = VerificadorVersaoAppViewModel(remoteConfigService: servico);
    addTearDown(vm.dispose);

    await pumpEventQueue();
    expect(vm.exigeBloqueioDuro, isFalse);
    expect(vm.exibirBannerSuave, isFalse);
    expect(vm.exibirBannerRecomendado, isTrue);

    vm.fecharBannerRecomendado();
    expect(vm.exibirBannerRecomendado, isFalse);

    sdkFake.valoresRemotos['soft_min_version'] = 12;
    servico.clearInitFuture();
    await servico.initialize();
    expect(vm.exibirBannerSuave, isTrue);

    sdkFake.valoresRemotos['hard_min_version'] = 20;
    servico.clearInitFuture();
    await servico.initialize();
    expect(vm.exigeBloqueioDuro, isTrue);

    expect(
      VerificadorVersaoAppViewModel.obterUrlLojaDeFonte(servico, isIOS: true),
      equals('https://apps.apple.com/app/aresta/id123'),
    );
    expect(
      VerificadorVersaoAppViewModel.obterUrlLojaDeFonte(servico, isIOS: false),
      equals(ResolvedorUrlLoja.urlPlayStoreMarketAndroid),
    );
    expect(
      vm.urlLojaPlataformaAtual,
      equals(ResolvedorUrlLoja.urlPlayStoreMarketAndroid),
    );

    // Fallback HTTPS no Android quando market:// retorna false
    launcher.aoAbrirUrl = (url, _) async =>
        url == ResolvedorUrlLoja.urlPlayStoreHttpsAndroid;
    await vm.abrirLoja();
    expect(launcher.urlsAbertas, [
      ResolvedorUrlLoja.urlPlayStoreMarketAndroid,
      ResolvedorUrlLoja.urlPlayStoreHttpsAndroid,
    ]);

    RemoteConfigService.instance.debugRemoteConfig = FirebaseRemoteConfigFake();
    vm.atualizarFonteRemota(null);

    final vmPadrao = VerificadorVersaoAppViewModel();
    addTearDown(vmPadrao.dispose);
    expect(
      VerificadorVersaoAppViewModel.obterUrlLojaDeFonte(null, isIOS: false),
      equals(ResolvedorUrlLoja.urlPlayStoreMarketAndroid),
    );
    expect(
      VerificadorVersaoAppViewModel.obterUrlLojaDeFonte(null, isIOS: true),
      equals(ResolvedorUrlLoja.urlAppStoreIosPadrao),
    );
  });

  test('registra logAviso quando PackageInfo retorna MissingPluginException e logError em falha inesperada', () async {
    final logger = AppLoggerFake();
    AppLogger.instance = logger;
    addTearDown(AppLogger.resetForTesting);

    final rc = criarRemoteConfigRealTeste();
    final vmSemPlugin = VerificadorVersaoAppViewModel(
      remoteConfigService: rc.servico,
      carregarPackageInfo: () => throw MissingPluginException('sem_plugin'),
    );
    addTearDown(vmSemPlugin.dispose);
    await pumpEventQueue();
    expect(logger.recordedWarnings, isNotEmpty);
    expect(logger.recordedErrors, isEmpty);

    final vmErro = VerificadorVersaoAppViewModel(
      remoteConfigService: rc.servico,
      carregarPackageInfo: () => throw StateError('erro_inesperado'),
    );
    addTearDown(vmErro.dispose);
    await pumpEventQueue();
    expect(logger.recordedErrors, hasLength(1));
  });

  test('não ativa bloqueios nem emite telemetria quando build é zero ou já atende aos mínimos configurados', () async {
    final rcAtendido = criarRemoteConfigRealTeste(
      hardMinVersion: 5,
      softMinVersion: 8,
      recommendedVersion: 10,
    );
    final vmAtendido = VerificadorVersaoAppViewModel(
      remoteConfigService: rcAtendido.servico,
    );
    addTearDown(vmAtendido.dispose);
    await pumpEventQueue();

    expect(vmAtendido.exigeBloqueioDuro, isFalse);
    expect(vmAtendido.exibirBannerSuave, isFalse);
    expect(vmAtendido.exibirBannerRecomendado, isFalse);
    expect(telemetria.recordedEvents, isEmpty);

    PackageInfo.setMockInitialValues(
      appName: 'Aresta',
      packageName: 'app.escalada.croquis',
      version: '0.3.0',
      buildNumber: '0',
      buildSignature: '',
    );
    final rcAlto = criarRemoteConfigRealTeste(
      hardMinVersion: 20,
      softMinVersion: 30,
      recommendedVersion: 40,
    );
    final vmBuildZero = VerificadorVersaoAppViewModel(
      remoteConfigService: rcAlto.servico,
    );
    addTearDown(vmBuildZero.dispose);
    await pumpEventQueue();

    expect(vmBuildZero.exigeBloqueioDuro, isFalse);
    expect(vmBuildZero.exibirBannerSuave, isFalse);
    expect(vmBuildZero.exibirBannerRecomendado, isFalse);
    expect(telemetria.recordedEvents, isEmpty);
  });

  test('emite eventos de telemetria correspondentes a cada faixa de versão desatualizada', () async {
    final rcRec = criarRemoteConfigRealTeste(recommendedVersion: 15);
    final vmRec = VerificadorVersaoAppViewModel(remoteConfigService: rcRec.servico);
    addTearDown(vmRec.dispose);
    await pumpEventQueue();
    expect(
      telemetria.recordedParams['migracao_db']?['acao'],
      equals('banner_versao_recomendada_mostrado'),
    );

    telemetria.clear();
    rcRec.sdkFake.valoresRemotos['soft_min_version'] = 12;
    rcRec.servico.clearInitFuture();
    await rcRec.servico.initialize();
    expect(
      telemetria.recordedParams['migracao_db']?['acao'],
      equals('banner_soft_block_mostrado'),
    );

    telemetria.clear();
    rcRec.sdkFake.valoresRemotos['hard_min_version'] = 20;
    rcRec.servico.clearInitFuture();
    await rcRec.servico.initialize();
    expect(
      telemetria.recordedParams['migracao_db']?['acao'],
      equals('tela_hard_block_mostrada'),
    );
  });

  test('sincroniza estado de aviso de versão ativo no OrquestradorAvaliacaoLoja ao exibir, fechar banner e descartar', () async {
    OrquestradorAvaliacaoLoja.redefinirParaTestes();
    expect(OrquestradorAvaliacaoLoja.existeAvisoVersaoAtivo, isFalse);

    final rc = criarRemoteConfigRealTeste(recommendedVersion: 15);
    final vm = VerificadorVersaoAppViewModel(remoteConfigService: rc.servico);
    await pumpEventQueue();
    expect(vm.exibirBannerRecomendado, isTrue);
    expect(OrquestradorAvaliacaoLoja.existeAvisoVersaoAtivo, isTrue);

    vm.fecharBannerRecomendado();
    expect(vm.exibirBannerRecomendado, isFalse);
    expect(OrquestradorAvaliacaoLoja.existeAvisoVersaoAtivo, isFalse);

    rc.sdkFake.valoresRemotos['soft_min_version'] = 12;
    rc.servico.clearInitFuture();
    await rc.servico.initialize();
    expect(vm.exibirBannerSuave, isTrue);
    expect(OrquestradorAvaliacaoLoja.existeAvisoVersaoAtivo, isTrue);

    vm.dispose();
    expect(OrquestradorAvaliacaoLoja.existeAvisoVersaoAtivo, isFalse);
  });
}
