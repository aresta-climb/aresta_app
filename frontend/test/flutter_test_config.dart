// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:io';
import 'package:app_links_platform_interface/app_links_platform_interface.dart';
import 'package:flutter_secure_storage/test/test_flutter_secure_storage_platform.dart';
import 'package:flutter_secure_storage_platform_interface/flutter_secure_storage_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/services/autenticacao/servico_autenticacao.dart';
import 'package:frontend/services/avaliacao_loja/canal_avaliacao_loja.dart';
import 'package:frontend/services/avaliacao_loja/orquestrador_avaliacao_loja.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';
import 'package:frontend/services/clima/servico_clima_altimetria.dart';
import 'package:frontend/services/comunidade/repositorio_interacoes_via.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/firebase/remote_config.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/services/notificacoes/gerenciador_notificacao_download.dart';
import 'package:frontend/services/preferencias/controlador_exploracao_clima_beta.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';
import 'fakes/app_links_platform_fake.dart';

/// Configuração global executada pelo executor de testes do Flutter antes de cada arquivo de teste.
///
/// Fixa o ambiente de testes em Português Brasileiro (`pt_BR`), isola o armazenamento seguro e o
/// `SharedPreferences` em memória, inicializa as tabelas de data do `intl` e restaura
/// automaticamente plataformas e singletons compartilhados ao final de cada teste para eliminar
/// vazamento de estado.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  AppLinksPlatform.instance = AppLinksPlatformFake();
  FlutterSecureStoragePlatform.instance = TestFlutterSecureStoragePlatform(
    <String, String>{},
  );
  SharedPreferences.setMockInitialValues(<String, Object>{});
  await ControladorIdiomaApp.garantirFormatacaoDatasInicializada();
  ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
  ControladorExploracaoClimaBeta.instancia.restaurarPadraoEmMemoria();

  late PathProviderPlatform pathProviderAntes;
  late UrlLauncherPlatform urlLauncherAntes;
  late SharedPreferencesStorePlatform sharedPrefsAntes;
  HttpOverrides? httpOverridesAntes;
  late AppLogger appLoggerAntes;
  late TelemetryService telemetryAntes;
  late RemoteConfigService remoteConfigAntes;

  setUp(() {
    pathProviderAntes = PathProviderPlatform.instance;
    urlLauncherAntes = UrlLauncherPlatform.instance;
    sharedPrefsAntes = SharedPreferencesStorePlatform.instance;
    httpOverridesAntes = HttpOverrides.current;
    appLoggerAntes = AppLogger.instance;
    telemetryAntes = TelemetryService.instance;
    remoteConfigAntes = RemoteConfigService.instance;

    FlutterSecureStoragePlatform.instance = TestFlutterSecureStoragePlatform(
      <String, String>{},
    );
  });

  tearDown(() {
    PathProviderPlatform.instance = pathProviderAntes;
    UrlLauncherPlatform.instance = urlLauncherAntes;
    SharedPreferencesStorePlatform.instance = sharedPrefsAntes;
    HttpOverrides.global = httpOverridesAntes;
    AppLogger.resetForTesting();
    AppLogger.instance = appLoggerAntes;
    TelemetryService.resetForTesting();
    TelemetryService.instance = telemetryAntes;
    RemoteConfigService.instance = remoteConfigAntes;
    RepositorioCadernetaLocal.instancia = null;
    ServicoAutenticacaoLocal.instancia = null;
    RepositorioInteracoesViaMemoria.instancia = null;
    ServicoClimaAltimetria.instancia = null;
    GerenciadorNotificacaoDownload.instancia = null;
    OrquestradorAvaliacaoLoja.redefinirParaTestes();
    CanalAvaliacaoLojaMetodo.redefinirParaTestes();
    ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
    ControladorExploracaoClimaBeta.instancia.restaurarPadraoEmMemoria();
  });

  await testMain();
}
