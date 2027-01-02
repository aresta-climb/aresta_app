// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/avaliacao_loja/armazenamento_avaliacao_loja.dart';
import 'package:frontend/services/avaliacao_loja/canal_avaliacao_loja.dart';
import 'package:frontend/services/avaliacao_loja/orquestrador_avaliacao_loja.dart';
import 'package:frontend/services/avaliacao_loja/resolvedor_url_loja.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/feedback/gravador_breadcrumbs.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/firebase/remote_config.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import '../../fakes/app_logger_fake.dart';
import '../../fakes/canal_avaliacao_loja_fake.dart';
import '../../fakes/fabrica_servicos_reais_teste.dart';
import '../../fakes/firebase_analytics_fake.dart';
import '../../fakes/firebase_remote_config_fake.dart';
import '../../fakes/plataforma_lancador_url_fake.dart';
import '../../fakes/telemetria_service_fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppLoggerFake loggerFake;
  late PlataformaLancadorUrlFake lancadorFake;
  late CanalAvaliacaoLojaFake canalFake;
  late TelemetriaServiceFake telemetriaFake;
  late RemoteConfigService remoteConfig;
  late FirebaseRemoteConfigFake remoteSdkFake;
  late DateTime agoraAtual;

  OrquestradorAvaliacaoLoja criarOrquestrador({
    bool online = true,
    String versaoApp = '0.7.5',
    bool isIOS = false,
    bool? emAmbienteTesteOverride,
    TelemetryService? telemetria,
    GravadorBreadcrumbs? breadcrumbs,
  }) {
    final armazenamento = ArmazenamentoAvaliacaoLoja(
      relogioLocal: () => agoraAtual,
    );
    return OrquestradorAvaliacaoLoja(
      armazenamento: armazenamento,
      remoteConfig: remoteConfig,
      telemetria: telemetria ?? telemetriaFake,
      canal: canalFake,
      breadcrumbs: breadcrumbs ?? GravadorBreadcrumbs.instance,
      verificarOnline: () async => online,
      obterVersaoApp: () async => versaoApp,
      relogioLocal: () => agoraAtual,
      relogioUtc: () => agoraAtual.toUtc(),
      ehIosOverride: isIOS,
      emAmbienteTesteOverride: emAmbienteTesteOverride,
    );
  }

  Future<void> prepararUsuarioElegivelViaCadenas(
    OrquestradorAvaliacaoLoja orq,
  ) async {
    agoraAtual = DateTime(2026, 12, 1, 10, 0);
    await orq.registrarDiaUsoApp();
    await orq.registrarNovaCadenaConcluida();

    agoraAtual = DateTime(2026, 12, 2, 11, 0);
    await orq.registrarDiaUsoApp();
    await orq.registrarNovaCadenaConcluida();
  }

  setUp(() {
    agoraAtual = DateTime(2026, 12, 1, 10, 0);
    loggerFake = AppLoggerFake();
    AppLogger.instance = loggerFake;
    SharedPreferences.setMockInitialValues({});
    lancadorFake = PlataformaLancadorUrlFake();
    UrlLauncherPlatform.instance = lancadorFake;
    canalFake = CanalAvaliacaoLojaFake();
    telemetriaFake = TelemetriaServiceFake();
    TelemetryService.instance = telemetriaFake;
    GravadorBreadcrumbs.resetForTesting();

    final rc = criarRemoteConfigRealTeste();
    remoteConfig = rc.servico;
    remoteSdkFake = rc.sdkFake;
    OrquestradorAvaliacaoLoja.redefinirParaTestes();
  });

  tearDown(() {
    OrquestradorAvaliacaoLoja.redefinirParaTestes();
    TelemetryService.resetForTesting();
    AppLogger.resetForTesting();
  });

  group('OrquestradorAvaliacaoLoja - Elegibilidade (regra OU)', () {
    test('usuário ainda não elegível não aciona canal nem emite suprimido_elegivel', () async {
      final orq = criarOrquestrador();

      // Dia 1 com 2 cadenas -> ainda falta o 2º dia de app
      await orq.registrarDiaUsoApp();
      await orq.registrarNovaCadenaConcluida();
      await orq.registrarNovaCadenaConcluida();

      final disparouDia1 = await orq.avaliarEDispararSeElegivel(
        gatilho: GatilhoAvaliacaoLoja.cadena,
      );
      expect(disparouDia1, isFalse);
      expect(canalFake.chamadasSolicitar, 0);
      expect(telemetriaFake.recordedEvents, isEmpty);

      // Dia 2 com apenas 1 cadena e 2 dias de croqui -> ainda abaixo de 2 cadenas e 3 dias de croqui
      SharedPreferences.setMockInitialValues({});
      final orq2 = criarOrquestrador();
      agoraAtual = DateTime(2026, 12, 1, 10);
      await orq2.registrarDiaUsoApp();
      await orq2.registrarDiaUsoCroqui();
      await orq2.registrarNovaCadenaConcluida();
      agoraAtual = DateTime(2026, 12, 2, 10);
      await orq2.registrarDiaUsoApp();
      await orq2.registrarDiaUsoCroqui();

      final disparouIncompleto = await orq2.avaliarEDispararSeElegivel(
        gatilho: GatilhoAvaliacaoLoja.retornoCroqui,
      );
      expect(disparouIncompleto, isFalse);
      expect(canalFake.chamadasSolicitar, 0);
      expect(telemetriaFake.recordedEvents, isEmpty);
    });

    test('dispara pela trilha de croquis ao atingir 3 dias distintos de croqui (mesmo com 0 cadenas)', () async {
      final orq = criarOrquestrador();
      GravadorBreadcrumbs.instance.registrar(
        evento: 'acao_croqui',
        parametros: {'acao': 'abrir_croqui'},
      );

      for (final dia in [1, 2, 3]) {
        agoraAtual = DateTime(2026, 12, dia, 15, 0);
        await orq.registrarDiaUsoApp();
        await orq.registrarDiaUsoCroqui();
      }

      final disparou = await orq.avaliarEDispararSeElegivel(
        gatilho: GatilhoAvaliacaoLoja.retornoCroqui,
      );

      expect(disparou, isTrue);
      expect(canalFake.chamadasSolicitar, 1);
      final params = telemetriaFake.recordedParams['acao_avaliacao_loja']!;
      expect(params['acao'], 'solicitar_nativo');
      expect(params['gatilho'], 'retorno_croqui');
      expect(params['trilha_acoes'], 'acao_croqui:abrir_croqui');
      expect(params['dias_uso_app'], 3);
      expect(params['dias_croqui'], 3);
      expect(params['total_cadenas'], 0);
      expect(params['versao_app'], '0.7.5');
      expect(params['plataforma'], 'android');
    });
  });

  group('OrquestradorAvaliacaoLoja - Ordem Determinística das 9 Guardas', () {
    test('Guarda 1: ambiente de teste aborta silenciosamente sem telemetria nem persistência', () async {
      canalFake.ambienteTeste = true;
      final orq = criarOrquestrador();
      await prepararUsuarioElegivelViaCadenas(orq);

      final disparou = await orq.avaliarEDispararSeElegivel(
        gatilho: GatilhoAvaliacaoLoja.cadena,
      );

      expect(disparou, isFalse);
      expect(canalFake.chamadasAmbienteTeste, 1);
      expect(canalFake.chamadasSolicitar, 0);
      expect(telemetriaFake.recordedEvents, isEmpty);
      final estado = await ArmazenamentoAvaliacaoLoja().carregarEstado();
      expect(estado.ultimoPedidoMs, isNull);
    });

    test('Guarda 2: flag remota desligada emite suprimido_elegivel com motivo flag_desligada', () async {
      remoteSdkFake.valoresRemotos['avaliacao_loja_ativa'] = false;
      final orq = criarOrquestrador();
      await prepararUsuarioElegivelViaCadenas(orq);

      final disparou = await orq.avaliarEDispararSeElegivel(
        gatilho: GatilhoAvaliacaoLoja.cadena,
      );

      expect(disparou, isFalse);
      expect(canalFake.chamadasSolicitar, 0);
      expect(
        telemetriaFake.recordedParams['acao_avaliacao_loja'],
        {'acao': 'suprimido_elegivel', 'gatilho': 'cadena', 'motivo': 'flag_desligada', 'plataforma': 'android'},
      );
    });

    test('Guarda 3: Guardião de Saída e modo especial emitem suprimido_elegivel correspondentes', () async {
      final orq = criarOrquestrador();
      await prepararUsuarioElegivelViaCadenas(orq);

      expect(
        await orq.avaliarEDispararSeElegivel(
          gatilho: GatilhoAvaliacaoLoja.retornoCroqui,
          contexto: const ContextoAvaliacaoLoja(guardiaoSaidaExibido: true),
        ),
        isFalse,
      );
      expect(
        telemetriaFake.recordedParams['acao_avaliacao_loja']?['motivo'],
        'guardiao_saida',
      );

      expect(
        await orq.avaliarEDispararSeElegivel(
          gatilho: GatilhoAvaliacaoLoja.cadena,
          contexto: const ContextoAvaliacaoLoja(modoEspecialAtivo: true),
        ),
        isFalse,
      );
      expect(
        telemetriaFake.recordedParams['acao_avaliacao_loja']?['motivo'],
        'modo_especial',
      );
    });

    test('Guarda 4: clique manual silencia pedidos automáticos por 365 dias e libera no dia 365', () async {
      final orq = criarOrquestrador(isIOS: true);
      await prepararUsuarioElegivelViaCadenas(orq);

      final abriu = await orq.abrirLojaManualmente(
        origem: OrigemAvaliacaoManual.comunidade,
      );
      expect(abriu, isTrue);
      expect(
        lancadorFake.ultimaUrl,
        'https://apps.apple.com/app/id6776467893?action=write-review',
      );
      expect(
        telemetriaFake.recordedParams['acao_avaliacao_loja'],
        {
          'acao': 'abrir_loja_manual',
          'origem': 'comunidade',
          'plataforma': 'ios',
          'sucesso': 'true',
        },
      );

      // 364 dias depois -> ainda suprimido
      agoraAtual = agoraAtual.add(const Duration(days: 364));
      expect(
        await orq.avaliarEDispararSeElegivel(gatilho: GatilhoAvaliacaoLoja.cadena),
        isFalse,
      );
      expect(
        telemetriaFake.recordedParams['acao_avaliacao_loja']?['motivo'],
        'pos_clique_manual',
      );

      // 365 dias depois -> liberado
      agoraAtual = agoraAtual.add(const Duration(days: 1));
      expect(
        await orq.avaliarEDispararSeElegivel(gatilho: GatilhoAvaliacaoLoja.cadena),
        isTrue,
      );
      expect(canalFake.chamadasSolicitar, 1);
    });

    test('Guardas 5 e 6: trava de mesma versão e cooldown de 120 dias entre pedidos', () async {
      final orqV1 = criarOrquestrador(versaoApp: '0.7.5');
      await prepararUsuarioElegivelViaCadenas(orqV1);

      // 1º disparo com sucesso na versão 0.7.5
      expect(
        await orqV1.avaliarEDispararSeElegivel(gatilho: GatilhoAvaliacaoLoja.cadena),
        isTrue,
      );

      // Mesmo 200 dias depois na MESMA versão -> bloqueado por mesma_versao
      agoraAtual = agoraAtual.add(const Duration(days: 200));
      expect(
        await orqV1.avaliarEDispararSeElegivel(gatilho: GatilhoAvaliacaoLoja.cadena),
        isFalse,
      );
      expect(
        telemetriaFake.recordedParams['acao_avaliacao_loja']?['motivo'],
        'mesma_versao',
      );

      // Volta para 119 dias depois em NOVA versão 0.8.0 -> bloqueado por cooldown
      agoraAtual = agoraAtual.subtract(const Duration(days: 81));
      final orqV2 = criarOrquestrador(versaoApp: '0.8.0');
      expect(
        await orqV2.avaliarEDispararSeElegivel(gatilho: GatilhoAvaliacaoLoja.cadena),
        isFalse,
      );
      expect(
        telemetriaFake.recordedParams['acao_avaliacao_loja']?['motivo'],
        'cooldown',
      );

      // No 120º dia em nova versão -> liberado
      agoraAtual = agoraAtual.add(const Duration(days: 1));
      expect(
        await orqV2.avaliarEDispararSeElegivel(gatilho: GatilhoAvaliacaoLoja.cadena),
        isTrue,
      );
      expect(canalFake.chamadasSolicitar, 2);
    });

    test('Guardas 7 e 8: pausa de atrito de 14 dias e supressão offline na pedra', () async {
      final orqOffline = criarOrquestrador(online: false);
      await prepararUsuarioElegivelViaCadenas(orqOffline);

      await orqOffline.registrarAtrito();
      // Dia 13 após atrito -> atrito_recente tem precedência sobre offline
      agoraAtual = agoraAtual.add(const Duration(days: 13));
      expect(
        await orqOffline.avaliarEDispararSeElegivel(gatilho: GatilhoAvaliacaoLoja.cadena),
        isFalse,
      );
      expect(
        telemetriaFake.recordedParams['acao_avaliacao_loja']?['motivo'],
        'atrito_recente',
      );

      // Dia 14 após atrito, mas ainda offline -> suprimido por offline
      agoraAtual = agoraAtual.add(const Duration(days: 1));
      expect(
        await orqOffline.avaliarEDispararSeElegivel(gatilho: GatilhoAvaliacaoLoja.cadena),
        isFalse,
      );
      expect(
        telemetriaFake.recordedParams['acao_avaliacao_loja']?['motivo'],
        'offline',
      );
    });
  });

  group('OrquestradorAvaliacaoLoja - Respostas Nativas, Reentrância e Jornada E2E', () {
    test('indisponivel (sem Play Store) emite logAviso + indisponivel_loja sem logError; ambiente_teste silencia', () async {
      canalFake.resultadoSolicitacao = const ResultadoAvaliacaoLojaNativa.indisponivel(
        codigoErro: 'play_store_indisponivel',
        mensagemErro: 'ROM customizada',
      );
      final orq = criarOrquestrador();
      await prepararUsuarioElegivelViaCadenas(orq);

      final disparou = await orq.avaliarEDispararSeElegivel(
        gatilho: GatilhoAvaliacaoLoja.cadena,
      );

      expect(disparou, isFalse);
      expect(loggerFake.recordedErrors, isEmpty);
      expect(loggerFake.recordedWarnings, hasLength(1));
      expect(
        telemetriaFake.recordedParams['acao_avaliacao_loja'],
        {
          'acao': 'indisponivel_loja',
          'gatilho': 'cadena',
          'codigo_erro': 'play_store_indisponivel',
          'plataforma': 'android',
        },
      );

      // Defesa em profundidade: retorno ambiente_teste não emite indisponivel_loja nem logAviso
      SharedPreferences.setMockInitialValues({});
      loggerFake = AppLoggerFake();
      AppLogger.instance = loggerFake;
      telemetriaFake.clear();
      canalFake.resultadoSolicitacao = const ResultadoAvaliacaoLojaNativa.indisponivel(
        codigoErro: 'ambiente_teste',
      );
      final orqAmb = criarOrquestrador();
      await prepararUsuarioElegivelViaCadenas(orqAmb);
      expect(
        await orqAmb.avaliarEDispararSeElegivel(gatilho: GatilhoAvaliacaoLoja.cadena),
        isFalse,
      );
      expect(loggerFake.recordedWarnings, isEmpty);
      expect(
        telemetriaFake.recordedEventEntries
            .where((e) => e['parametros']?['acao'] == 'indisponivel_loja'),
        isEmpty,
      );
    });

    test('erro nativo reporta ao Sentry Fail-Fast e persistência prévia impede loop em nova tentativa', () async {
      canalFake.resultadoSolicitacao = const ResultadoAvaliacaoLojaNativa.erro(
        codigoErro: 'review_internal',
        mensagemErro: 'Erro persistente',
      );
      final orq = criarOrquestrador();
      await prepararUsuarioElegivelViaCadenas(orq);

      final primeira = await orq.avaliarEDispararSeElegivel(
        gatilho: GatilhoAvaliacaoLoja.cadena,
      );
      expect(primeira, isFalse);
      expect(loggerFake.recordedErrors, hasLength(1));
      expect(canalFake.chamadasSolicitar, 1);

      // 2ª tentativa imediata -> bloqueada por mesma_versao (persistida antes do canal)
      final segunda = await orq.avaliarEDispararSeElegivel(
        gatilho: GatilhoAvaliacaoLoja.cadena,
      );
      expect(segunda, isFalse);
      expect(canalFake.chamadasSolicitar, 1);
      expect(loggerFake.recordedErrors, hasLength(1));

      // Erro nativo sem código/mensagem ainda reporta erro_desconhecido ao Sentry
      SharedPreferences.setMockInitialValues({});
      canalFake.resultadoSolicitacao = const ResultadoAvaliacaoLojaNativa.erro();
      final orqSemDetalhes = criarOrquestrador();
      await prepararUsuarioElegivelViaCadenas(orqSemDetalhes);
      expect(
        await orqSemDetalhes.avaliarEDispararSeElegivel(
          gatilho: GatilhoAvaliacaoLoja.cadena,
        ),
        isFalse,
      );
      expect(loggerFake.recordedErrors, hasLength(2));
      expect(
        loggerFake.recordedErrors.last['contextMessage'],
        contains('erro_desconhecido'),
      );
    });

    test('guarda de reentrância ignora chamada concorrente enquanto disparo está em voo e libera no finally', () async {
      final completer = Completer<ResultadoAvaliacaoLojaNativa>();
      canalFake.aoSolicitar = () => completer.future;
      final orq = criarOrquestrador();
      await prepararUsuarioElegivelViaCadenas(orq);

      final futuro1 = orq.avaliarEDispararSeElegivel(
        gatilho: GatilhoAvaliacaoLoja.cadena,
      );
      final futuro2 = orq.avaliarEDispararSeElegivel(
        gatilho: GatilhoAvaliacaoLoja.cadena,
      );
      expect(await futuro2, isFalse);

      completer.complete(const ResultadoAvaliacaoLojaNativa.solicitado());
      expect(await futuro1, isTrue);
      expect(canalFake.chamadasSolicitar, 1);
    });

    test('jornada ponta a ponta integrada com TelemetryService real, FirebaseAnalyticsFake, GravadorBreadcrumbs real e adaptadores padrão', () async {
      final analyticsFake = FirebaseAnalyticsFake();
      TelemetryService.resetForTesting();
      TelemetryService.instance.debugAnalytics = analyticsFake;

      PackageInfo.setMockInitialValues(
        appName: 'Aresta',
        packageName: 'app.escalada.croquis',
        version: '0.7.5',
        buildNumber: '120',
        buildSignature: '',
      );
      const canalConectividade = MethodChannel('dev.fluttercommunity.plus/connectivity');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(canalConectividade, (chamada) async {
            if (chamada.method == 'check') return <String>['wifi'];
            return null;
          });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(canalConectividade, null);
      });

      final orq = OrquestradorAvaliacaoLoja(
        armazenamento: ArmazenamentoAvaliacaoLoja(relogioLocal: () => agoraAtual),
        remoteConfig: remoteConfig,
        telemetria: TelemetryService.instance,
        canal: canalFake,
        relogioLocal: () => agoraAtual,
        relogioUtc: () => agoraAtual.toUtc(),
      );

      // Dia 1: navega, abre croqui e salva 1ª cadena
      agoraAtual = DateTime(2026, 12, 10, 9, 0);
      await TelemetryService.instance.logNavegarAba('explorar');
      await TelemetryService.instance.logAcaoCroqui('cipo', 'abrir_croqui');
      await orq.registrarDiaUsoApp();
      await orq.registrarDiaUsoCroqui();
      await orq.registrarNovaCadenaConcluida();

      // Dia 2: salva 2ª cadena -> dispara com trilha real de breadcrumbs e PackageInfo real
      agoraAtual = DateTime(2026, 12, 11, 18, 30);
      await orq.registrarDiaUsoApp();
      await orq.registrarNovaCadenaConcluida();
      final disparou = await orq.avaliarEDispararSeElegivel(
        gatilho: GatilhoAvaliacaoLoja.cadena,
      );

      expect(disparou, isTrue);
      expect(analyticsFake.eventosRegistrados, contains('acao_avaliacao_loja'));
      final params = analyticsFake.parametrosPorEvento['acao_avaliacao_loja']!;
      expect(params['acao'], 'solicitar_nativo');
      expect(params['versao_app'], '0.7.5');
      expect(
        params['trilha_acoes'],
        'navegar_aba:explorar>acao_croqui:abrir_croqui',
      );

      // Exercita abertura manual via modal_beta (Android -> fallback HTTPS se market falhar)
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      lancadorFake.aoAbrirUrl = (url, _) async =>
          url == ResolvedorUrlLoja.urlPlayStoreHttpsAndroid;
      final abriuManual = await orq.abrirLojaManualmente(
        origem: OrigemAvaliacaoManual.modalBeta,
      );
      expect(abriuManual, isTrue);
      expect(
        lancadorFake.urlsAbertas,
        [
          ResolvedorUrlLoja.urlPlayStoreMarketAndroid,
          ResolvedorUrlLoja.urlPlayStoreHttpsAndroid,
        ],
      );

      // Exercita instancia singleton compartilhada com adaptadores padrão (relógio UTC padrão, canal padrão)
      final instanciaPadrao = OrquestradorAvaliacaoLoja.instancia;
      expect(instanciaPadrao, isA<OrquestradorAvaliacaoLoja>());
      await instanciaPadrao.registrarAtrito();
      OrquestradorAvaliacaoLoja.instancia = orq;
      expect(OrquestradorAvaliacaoLoja.instancia, same(orq));
    });

    test('MissingPluginException em fronteira de versão ou conectividade aborta sem logError e sem travar reentrância', () async {
      final orqSemPluginVersao = OrquestradorAvaliacaoLoja(
        armazenamento: ArmazenamentoAvaliacaoLoja(relogioLocal: () => agoraAtual),
        remoteConfig: remoteConfig,
        telemetria: telemetriaFake,
        canal: canalFake,
        verificarOnline: () async => true,
        obterVersaoApp: () async => throw MissingPluginException('package_info'),
        relogioLocal: () => agoraAtual,
        relogioUtc: () => agoraAtual.toUtc(),
        ehIosOverride: false,
        emAmbienteTesteOverride: false,
      );
      await prepararUsuarioElegivelViaCadenas(orqSemPluginVersao);

      expect(
        await orqSemPluginVersao.avaliarEDispararSeElegivel(
          gatilho: GatilhoAvaliacaoLoja.cadena,
        ),
        isFalse,
      );
      expect(loggerFake.recordedErrors, isEmpty);
      expect(canalFake.chamadasSolicitar, 0);

      final orqSemPluginRede = OrquestradorAvaliacaoLoja(
        armazenamento: ArmazenamentoAvaliacaoLoja(relogioLocal: () => agoraAtual),
        remoteConfig: remoteConfig,
        telemetria: telemetriaFake,
        canal: canalFake,
        verificarOnline: () async => throw MissingPluginException('connectivity'),
        obterVersaoApp: () async => '0.7.5',
        relogioLocal: () => agoraAtual,
        relogioUtc: () => agoraAtual.toUtc(),
        ehIosOverride: false,
        emAmbienteTesteOverride: false,
      );
      expect(
        await orqSemPluginRede.avaliarEDispararSeElegivel(
          gatilho: GatilhoAvaliacaoLoja.cadena,
        ),
        isFalse,
      );
      expect(loggerFake.recordedErrors, isEmpty);
      expect(canalFake.chamadasSolicitar, 0);
    });

    test('exceção inesperada em PackageInfo ou conectividade reporta ao Sentry Fail-Fast sem propagar erro à UI', () async {
      var deveFalhar = true;
      final orqFalhaRede = OrquestradorAvaliacaoLoja(
        armazenamento: ArmazenamentoAvaliacaoLoja(relogioLocal: () => agoraAtual),
        remoteConfig: remoteConfig,
        telemetria: telemetriaFake,
        canal: canalFake,
        verificarOnline: () async {
          if (deveFalhar) {
            throw PlatformException(
              code: 'security_exception',
              message: 'OEM SecurityException',
            );
          }
          return true;
        },
        obterVersaoApp: () async => '0.7.5',
        relogioLocal: () => agoraAtual,
        relogioUtc: () => agoraAtual.toUtc(),
        ehIosOverride: false,
        emAmbienteTesteOverride: false,
      );
      await prepararUsuarioElegivelViaCadenas(orqFalhaRede);

      expect(
        await orqFalhaRede.avaliarEDispararSeElegivel(
          gatilho: GatilhoAvaliacaoLoja.cadena,
        ),
        isFalse,
      );
      expect(loggerFake.recordedErrors, hasLength(1));
      expect(canalFake.chamadasSolicitar, 0);

      // Reentrância foi liberada no finally: próxima avaliação após recuperação funciona
      deveFalhar = false;
      expect(
        await orqFalhaRede.avaliarEDispararSeElegivel(
          gatilho: GatilhoAvaliacaoLoja.cadena,
        ),
        isTrue,
      );
      expect(canalFake.chamadasSolicitar, 1);
    });

    test('recuo de relógio do dispositivo (decorrido negativo) não trava janelas de proteção indefinidamente', () async {
      final orq = criarOrquestrador();
      await prepararUsuarioElegivelViaCadenas(orq);

      // Simula clique manual gravado com relógio adiantado no futuro (ex.: +30 dias)
      final presente = agoraAtual;
      agoraAtual = presente.add(const Duration(days: 30));
      await orq.abrirLojaManualmente(origem: OrigemAvaliacaoManual.comunidade);

      // No exato mesmo instante (decorridoMs == 0) permanece dentro da janela (suprimido)
      expect(
        await orq.avaliarEDispararSeElegivel(gatilho: GatilhoAvaliacaoLoja.cadena),
        isFalse,
      );
      expect(
        telemetriaFake.recordedParams['acao_avaliacao_loja']?['motivo'],
        'pos_clique_manual',
      );

      // Relógio corrigido para o presente (decorridoMs < 0) -> janela não bloqueia indefinidamente
      agoraAtual = presente;
      expect(
        await orq.avaliarEDispararSeElegivel(gatilho: GatilhoAvaliacaoLoja.cadena),
        isTrue,
      );
      expect(canalFake.chamadasSolicitar, 1);
    });

    test('construirContextoAtual agrega modo experimental, carência de exclusão, aviso de versão estático e guardião de saída', () async {
      final orq = criarOrquestrador();
      final editor = EditorDeCroqui();
      editor.isExperimentalMode.value = false;
      RepositorioCadernetaLocal.instancia = null;

      final limpo = orq.construirContextoAtual();
      expect(limpo.modoEspecialAtivo, isFalse);
      expect(limpo.guardiaoSaidaExibido, isFalse);

      // Aviso de versão estático visível em qualquer instância injetada
      final fonteVersao = Object();
      OrquestradorAvaliacaoLoja.registrarAvisoVersaoAtivo(
        fonteVersao,
        ativo: true,
      );
      expect(OrquestradorAvaliacaoLoja.existeAvisoVersaoAtivo, isTrue);
      expect(orq.construirContextoAtual().modoEspecialAtivo, isTrue);
      OrquestradorAvaliacaoLoja.registrarAvisoVersaoAtivo(
        fonteVersao,
        ativo: false,
      );
      expect(OrquestradorAvaliacaoLoja.existeAvisoVersaoAtivo, isFalse);
      expect(orq.construirContextoAtual().modoEspecialAtivo, isFalse);

      // Modo experimental ativo
      editor.isExperimentalMode.value = true;
      expect(orq.construirContextoAtual().modoEspecialAtivo, isTrue);
      editor.isExperimentalMode.value = false;

      // Conta em carência de exclusão agendada
      final prefs = await SharedPreferences.getInstance();
      final caderneta = RepositorioCadernetaLocal(preferencias: prefs);
      await caderneta.inicializar();
      await caderneta.salvarPerfil(
        caderneta.obterPerfil().copyWith(
          userId: 'usr-exclusao',
          exclusaoAgendadaEm: DateTime.utc(2027, 1, 10),
        ),
      );
      RepositorioCadernetaLocal.instancia = caderneta;
      addTearDown(() => RepositorioCadernetaLocal.instancia = null);
      expect(
        orq.construirContextoAtual(guardiaoSaidaExibido: true).modoEspecialAtivo,
        isTrue,
      );
      expect(
        orq
            .construirContextoAtual(guardiaoSaidaExibido: true)
            .guardiaoSaidaExibido,
        isTrue,
      );
    });

    test('em Modo Experimental não contamina diasUsoCroqui, totalCadenas nem ultimoAtritoMs do armazenamento oficial', () async {
      final orq = criarOrquestrador();
      final editor = EditorDeCroqui();
      editor.isExperimentalMode.value = true;
      addTearDown(() => editor.isExperimentalMode.value = false);

      await orq.registrarDiaUsoCroqui();
      final totalDuranteExp = await orq.registrarNovaCadenaConcluida();
      await orq.registrarAtrito();

      expect(totalDuranteExp, 0);
      final estadoDurante = await ArmazenamentoAvaliacaoLoja(
        relogioLocal: () => agoraAtual,
      ).carregarEstado();
      expect(estadoDurante.diasUsoCroqui, isEmpty);
      expect(estadoDurante.totalCadenas, 0);
      expect(estadoDurante.ultimoAtritoMs, isNull);

      // Ao sair do Modo Experimental, os registros oficiais voltam a persistir normalmente
      editor.isExperimentalMode.value = false;
      await orq.registrarDiaUsoCroqui();
      final totalOficial = await orq.registrarNovaCadenaConcluida();
      await orq.registrarAtrito();

      expect(totalOficial, 1);
      final estadoOficial = await ArmazenamentoAvaliacaoLoja(
        relogioLocal: () => agoraAtual,
      ).carregarEstado();
      expect(estadoOficial.diasUsoCroqui, hasLength(1));
      expect(estadoOficial.totalCadenas, 1);
      expect(estadoOficial.ultimoAtritoMs, isNotNull);
    });
  });
}
