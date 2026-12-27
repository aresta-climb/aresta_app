// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/firebase/remote_config.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/view/view_models/verificador_versao_app_view_model.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';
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

    await Future<void>.delayed(Duration.zero);
    expect(vm.exigeBloqueioDuro, isFalse);
    expect(vm.exibirBannerSuave, isFalse);
    expect(vm.exibirBannerRecomendado, isTrue);
    expect(vm.temUrlLoja, isTrue);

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
      contains('market://details'),
    );

    await vm.abrirLoja();
    expect(launcher.ultimaUrl, isNotEmpty);

    RemoteConfigService.instance.debugRemoteConfig = FirebaseRemoteConfigFake();
    vm.atualizarFonteRemota(null);

    final vmPadrao = VerificadorVersaoAppViewModel();
    addTearDown(vmPadrao.dispose);
    expect(
      VerificadorVersaoAppViewModel.obterUrlLojaDeFonte(null, isIOS: false),
      contains('market://details'),
    );
  });
}
