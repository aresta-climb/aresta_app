// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/view/view_models/termos_de_uso_view_model.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';
import '../../fakes/app_logger_fake.dart';
import '../../fakes/asset_bundle_fake.dart';
import '../../fakes/telemetria_service_fake.dart';

class _LauncherTermosFake extends Fake
    with MockPlatformInterfaceMixin
    implements UrlLauncherPlatform {
  int chamadas = 0;
  bool falharPrimeira = false;
  bool lancarErro = false;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    chamadas++;
    if (lancarErro) throw Exception('Falha URL');
    if (falharPrimeira && chamadas == 1) return false;
    return true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppLoggerFake logger;
  late TelemetriaServiceFake telemetria;
  late _LauncherTermosFake launcher;

  setUp(() {
    logger = AppLoggerFake();
    telemetria = TelemetriaServiceFake();
    launcher = _LauncherTermosFake();
    AppLogger.instance = logger;
    TelemetryService.instance = telemetria;
    UrlLauncherPlatform.instance = launcher;
  });

  tearDown(() {
    AppLogger.resetForTesting();
    TelemetryService.resetForTesting();
  });

  test('carrega documentos por idioma, recupera carimbo de aceite, trata falha de asset e abre links', () async {
    SharedPreferences.setMockInitialValues({
      'accepted_legal_timestamp': '2026-10-15T14:30:00Z',
    });
    final bundleOk = AssetBundleFake(
      textosIniciais: const {
        'legal/repo/public/docs/termos-de-uso.md': '# Termos PT',
        'legal/repo/public/docs/politica-de-privacidade.md': '# Privacidade PT',
        'legal/repo/public/docs/en/termos-de-uso.md': '# Terms EN',
        'legal/repo/public/docs/en/politica-de-privacidade.md': '# Privacy EN',
      },
    );

    final vm = TermosDeUsoViewModel();
    addTearDown(vm.dispose);

    expect(vm.aceitoMarcado, isFalse);
    vm.definirAceitoMarcado(true);
    expect(vm.aceitoMarcado, isTrue);

    await vm.carregarDocumentos(
      bundle: bundleOk,
      exibirBotaoAceite: false,
      idiomaOverride: IdiomaApp.portugues,
    );
    expect(vm.falhaCarregamento, isFalse);
    expect(vm.termosMarkdown, '# Termos PT');
    expect(vm.politicaMarkdown, '# Privacidade PT');
    expect(vm.carimboAceite, '2026-10-15T14:30:00Z');

    await vm.carregarDocumentos(
      bundle: bundleOk,
      exibirBotaoAceite: true,
      idiomaOverride: IdiomaApp.ingles,
    );
    expect(vm.termosMarkdown, '# Terms EN');

    final bundleFalho = AssetBundleFake(
      chavesComErroIniciais: const {'legal/repo/public/docs/termos-de-uso.md'},
    );
    await vm.carregarDocumentos(
      bundle: bundleFalho,
      exibirBotaoAceite: true,
      idiomaOverride: IdiomaApp.portugues,
    );
    expect(vm.falhaCarregamento, isTrue);
    expect(vm.termosMarkdown, isNotEmpty);
    expect(vm.politicaMarkdown, isNotEmpty);

    expect(await vm.processarToqueLink(null), isFalse);
    expect(await vm.processarToqueLink('#privacy-policy'), isTrue);
    expect(await vm.processarToqueLink('politica-de-privacidade.md'), isTrue);

    launcher.falharPrimeira = true;
    expect(await vm.processarToqueLink('https://arestaclimb.com'), isFalse);
    expect(launcher.chamadas, equals(2));

    launcher.lancarErro = true;
    expect(await vm.processarToqueLink('https://arestaclimb.com'), isFalse);

    vm.registrarAberturaPoliticaPrivacidade();
    vm.registrarAceiteTermos();
    expect(telemetria.recordedEvents, contains('acao_configuracoes'));
    expect(logger.recordedErrors.length, greaterThanOrEqualTo(2));
  });
}
