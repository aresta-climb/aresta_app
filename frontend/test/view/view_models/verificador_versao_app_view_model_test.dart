// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/firebase/remote_config.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/view/view_models/verificador_versao_app_view_model.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';
import '../../fakes/firebase_remote_config_fake.dart';
import '../../fakes/telemetria_service_fake.dart';

class _RemoteVersaoFake extends Fake
    with ChangeNotifier
    implements RemoteConfigService {
  @override
  int hardMinVersion = 0;

  @override
  int softMinVersion = 0;

  @override
  int recommendedVersion = 0;

  @override
  String storeUrlIos = 'https://apps.apple.com/app/aresta/id123';

  @override
  Future<void> initialize() async {}

  void notificar() => notifyListeners();
}

class _LauncherVersaoFake extends Fake
    with MockPlatformInterfaceMixin
    implements UrlLauncherPlatform {
  String? ultimaUrl;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    ultimaUrl = url;
    return true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late TelemetriaServiceFake telemetria;
  late _LauncherVersaoFake launcher;

  setUp(() {
    telemetria = TelemetriaServiceFake();
    launcher = _LauncherVersaoFake();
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
    final remote = _RemoteVersaoFake()..recommendedVersion = 15;
    final vm = VerificadorVersaoAppViewModel(remoteConfigService: remote);
    addTearDown(vm.dispose);

    await Future<void>.delayed(Duration.zero);
    expect(vm.exigeBloqueioDuro, isFalse);
    expect(vm.exibirBannerSuave, isFalse);
    expect(vm.exibirBannerRecomendado, isTrue);
    expect(vm.temUrlLoja, isTrue);

    vm.fecharBannerRecomendado();
    expect(vm.exibirBannerRecomendado, isFalse);

    remote.softMinVersion = 12;
    remote.notificar();
    expect(vm.exibirBannerSuave, isTrue);

    remote.hardMinVersion = 20;
    remote.notificar();
    expect(vm.exigeBloqueioDuro, isTrue);

    expect(
      VerificadorVersaoAppViewModel.obterUrlLojaDeFonte(remote, isIOS: true),
      equals('https://apps.apple.com/app/aresta/id123'),
    );
    expect(
      VerificadorVersaoAppViewModel.obterUrlLojaDeFonte(remote, isIOS: false),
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
