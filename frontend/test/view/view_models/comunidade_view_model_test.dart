// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/avaliacao_loja/armazenamento_avaliacao_loja.dart';
import 'package:frontend/services/avaliacao_loja/orquestrador_avaliacao_loja.dart';
import 'package:frontend/services/avaliacao_loja/resolvedor_url_loja.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/firebase/remote_config.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/view/view_models/comunidade_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';
import '../../fakes/app_logger_fake.dart';
import '../../fakes/fabrica_servicos_reais_teste.dart';
import '../../fakes/plataforma_lancador_url_fake.dart';
import '../../fakes/telemetria_service_fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late PlataformaLancadorUrlFake mockLauncher;
  late RemoteConfigService remoteConfig;

  setUp(() {
    mockLauncher = PlataformaLancadorUrlFake();
    UrlLauncherPlatform.instance = mockLauncher;
    TelemetryService.instance = TelemetriaServiceFake();
    AppLogger.instance = AppLoggerFake();
    remoteConfig = criarRemoteConfigRealTeste(
      whatsappCommunityUrl: 'https://chat.whatsapp.com/JmxWeLSmGTT66AREtrKyjA',
    ).servico;
  });

  group('ComunidadeViewModel', () {
    test('instanciação direta com valores customizados', () {
      final vm = ComunidadeViewModel(
        whatsapp: const ItemCanalComunidade(
          titulo: 'WHATSAPP TESTE',
          subtitulo: 'Sub Whatsapp',
          url: 'https://chat.whatsapp.com/teste',
          rotulo: 'WhatsApp',
        ),
        instagram: const ItemCanalComunidade(
          titulo: 'INSTAGRAM TESTE',
          subtitulo: 'Sub Insta',
          url: 'https://instagram.com/teste',
          rotulo: 'Instagram',
        ),
        github: const ItemCanalComunidade(
          titulo: 'GITHUB TESTE',
          subtitulo: 'Sub Github',
          url: 'https://github.com/teste',
          rotulo: 'GitHub',
        ),
      );

      expect(vm.whatsapp.titulo, 'WHATSAPP TESTE');
      expect(vm.whatsapp.url, 'https://chat.whatsapp.com/teste');
      expect(vm.instagram.url, 'https://instagram.com/teste');
      expect(vm.github.url, 'https://github.com/teste');
    });

    test('ComunidadeViewModel.doServico carrega URLs do RemoteConfigService', () {
      final vm = ComunidadeViewModel.doServico(servico: remoteConfig);

      expect(vm.whatsapp.url, remoteConfig.whatsappCommunityUrl);
      expect(vm.instagram.url, contains('instagram.com/arestaclimb'));
      expect(vm.github.url, contains('github.com/aresta-climb'));
    });

    test('executar em cada canal dispara a URL esperada via launcher e retorna Future<bool>', () async {
      final vm = ComunidadeViewModel.doServico(servico: remoteConfig);

      expect(await vm.whatsapp.executar(), isTrue);
      expect(mockLauncher.ultimaUrl, remoteConfig.whatsappCommunityUrl);

      expect(await vm.instagram.executar(), isTrue);
      expect(mockLauncher.ultimaUrl, 'https://www.instagram.com/arestaclimb/');

      expect(await vm.github.executar(), isTrue);
      expect(mockLauncher.ultimaUrl, 'https://github.com/aresta-climb');

      mockLauncher.resultadoSimulado = false;
      expect(await vm.instagram.executar(), isFalse);

      var notificacoes = 0;
      vm.addListener(() => notificacoes++);
      remoteConfig.clearInitFuture();
      await remoteConfig.initialize();
      expect(notificacoes, equals(1));

      vm.dispose();
      expect(vm.descartado, isTrue);
    });

    test('avaliarAplicativoNaLoja delega ao OrquestradorAvaliacaoLoja com origem comunidade e fallback HTTPS', () async {
      SharedPreferences.setMockInitialValues({});
      final telemetria = TelemetriaServiceFake();
      TelemetryService.instance = telemetria;
      mockLauncher.aoAbrirUrl = (url, _) async =>
          url == ResolvedorUrlLoja.urlPlayStoreHttpsAndroid;
      final orquestrador = OrquestradorAvaliacaoLoja(
        armazenamento: ArmazenamentoAvaliacaoLoja(),
        remoteConfig: remoteConfig,
        telemetria: telemetria,
        ehIosOverride: false,
      );
      final vm = ComunidadeViewModel.doServico(
        servico: remoteConfig,
        orquestradorAvaliacao: orquestrador,
      );
      addTearDown(vm.dispose);

      expect(await vm.avaliarAplicativoNaLoja(), isTrue);
      expect(mockLauncher.urlsAbertas, [
        ResolvedorUrlLoja.urlPlayStoreMarketAndroid,
        ResolvedorUrlLoja.urlPlayStoreHttpsAndroid,
      ]);
      expect(
        telemetria.recordedParams['acao_avaliacao_loja'],
        {
          'acao': 'abrir_loja_manual',
          'origem': 'comunidade',
          'plataforma': 'android',
          'sucesso': 'true',
        },
      );

      mockLauncher.aoAbrirUrl = null;
      mockLauncher.resultadoSimulado = false;
      expect(await vm.avaliarAplicativoNaLoja(), isFalse);
    });
  });
}
