// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/avaliacao_loja/resolvedor_url_loja.dart';
import 'package:frontend/widgets/verificador_versao_app.dart';
import 'package:frontend/services/firebase/remote_config.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import '../fakes/fabrica_servicos_reais_teste.dart';
import '../fakes/firebase_remote_config_fake.dart';
import '../fakes/telemetria_service_fake.dart';

Future<void> _atualizarVersoesRemotas(
  RemoteConfigService servico,
  FirebaseRemoteConfigFake sdkFake, {
  int? hard,
  int? soft,
  int? recommended,
  String? storeUrlIos,
}) async {
  if (hard != null) sdkFake.valoresRemotos['hard_min_version'] = hard;
  if (soft != null) sdkFake.valoresRemotos['soft_min_version'] = soft;
  if (recommended != null) {
    sdkFake.valoresRemotos['recommended_version'] = recommended;
  }
  if (storeUrlIos != null) {
    sdkFake.valoresRemotos['store_url_ios'] = storeUrlIos;
  }
  servico.clearInitFuture();
  await servico.initialize();
}

void main() {
  group('VerificadorVersaoApp - Verificação de Versão', () {
    late RemoteConfigService remoteConfig;
    late FirebaseRemoteConfigFake remoteSdkFake;

    setUp(() {
      PackageInfo.setMockInitialValues(
        appName: 'Aresta',
        packageName: 'com.aresta.climb',
        version: '1.0.0',
        buildNumber: '10', // Versão atual: 10
        buildSignature: '',
      );
      final rc = criarRemoteConfigRealTeste();
      remoteConfig = rc.servico;
      remoteSdkFake = rc.sdkFake;
      TelemetryService.instance = TelemetriaServiceFake();
    });

    testWidgets('Deve exibir o filho imediatamente no primeiro frame sem tela preta', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: AppVersionChecker(
            remoteConfigService: remoteConfig,
            child: const Text('App Normal'),
          ),
        ),
      );

      // No PRIMEIRO frame (sem pumpAndSettle / sem aguardar futures de rede), a tela deve renderizar o filho
      expect(find.text('App Normal'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) => w is ColoredBox && w.color == Colors.black,
        ),
        findsNothing,
      );
    });

    testWidgets(
      'Deve manter a UI visível mesmo se a inicialização do Remote Config demorar (simulação de rede lenta)',
      (WidgetTester tester) async {
        // Simula um future de rede travado/pendurado no Remote Config
        final completer = Completer<void>();
        remoteSdkFake.aoBuscarEAtivar = () async {
          await completer.future;
          return true;
        };

        await tester.pumpWidget(
          MaterialApp(
            home: AppVersionChecker(
              remoteConfigService: remoteConfig,
              child: const Text('App Offline Funcional'),
            ),
          ),
        );

        // A interface deve estar imediatamente visível e utilizável
        expect(find.text('App Offline Funcional'), findsOneWidget);
        expect(
          find.byWidgetPredicate(
            (w) => w is ColoredBox && w.color == Colors.black,
          ),
          findsNothing,
        );

        // Agora a resposta da rede finalmente chega
        completer.complete();
        await tester.pump();

        expect(find.text('App Offline Funcional'), findsOneWidget);
      },
    );

    testWidgets(
      'Deve atualizar a UI de forma reativa quando o Remote Config notificar uma nova versão mínima em segundo plano',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: AppVersionChecker(
              remoteConfigService: remoteConfig,
              child: const Text('App Normal'),
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(find.text('App Normal'), findsOneWidget);
        expect(find.text('ATUALIZAÇÃO\nNECESSÁRIA'), findsNothing);

        // Simula a chegada assíncrona de uma versão de bloqueio vinda do Remote Config em background
        await _atualizarVersoesRemotas(remoteConfig, remoteSdkFake, hard: 15);
        await tester.pump();

        // A tela de bloqueio deve surgir reativamente sem reiniciar o app
        expect(find.text('App Normal'), findsNothing);
        expect(find.text('ATUALIZAÇÃO\nNECESSÁRIA'), findsOneWidget);
      },
    );

    testWidgets(
      'didUpdateWidget deve trocar de instância do RemoteConfigService e atualizar listeners',
      (WidgetTester tester) async {
        final configA = criarRemoteConfigRealTeste();
        final configB = criarRemoteConfigRealTeste();

        await tester.pumpWidget(
          MaterialApp(
            home: AppVersionChecker(
              remoteConfigService: configA.servico,
              child: const Text('App Normal'),
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(find.text('App Normal'), findsOneWidget);

        // Troca para configB
        await tester.pumpWidget(
          MaterialApp(
            home: AppVersionChecker(
              remoteConfigService: configB.servico,
              child: const Text('App Normal'),
            ),
          ),
        );
        await tester.pump();

        // configB dispara nova versão hard
        await _atualizarVersoesRemotas(
          configB.servico,
          configB.sdkFake,
          hard: 20,
        );
        await tester.pump();

        expect(find.text('ATUALIZAÇÃO\nNECESSÁRIA'), findsOneWidget);
      },
    );

    testWidgets('Deve exibir o filho quando não houver problemas de versão', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: AppVersionChecker(
            remoteConfigService: remoteConfig,
            child: const Text('App Normal'),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('App Normal'), findsOneWidget);
      expect(
        find.text('Atualização Recomendada: uma nova versão está disponível.'),
        findsNothing,
      );
      expect(find.text('Atualização Necessária'), findsNothing);
    });

    testWidgets(
      'Deve exibir erro crítico quando hardMinVersion for maior que buildNumber e disparar clique no botão',
      (WidgetTester tester) async {
        remoteSdkFake.valoresRemotos['hard_min_version'] = 11;

        await tester.pumpWidget(
          MaterialApp(
            home: AppVersionChecker(
              remoteConfigService: remoteConfig,
              child: const Text('App Normal'),
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(find.text('App Normal'), findsNothing);
        expect(find.text('ATUALIZAÇÃO\nNECESSÁRIA'), findsOneWidget);

        final mockTelemetry = TelemetryService.instance as TelemetriaServiceFake;
        expect(mockTelemetry.recordedEvents.contains('migracao_db'), isTrue);
        expect(
          mockTelemetry.recordedParams['migracao_db']?['acao'],
          'tela_hard_block_mostrada',
        );

        // Clica no botão de atualizar da tela crítica
        await tester.tap(find.widgetWithText(FilledButton, 'ATUALIZAR AGORA'));
        await tester.pump();
      },
    );

    testWidgets(
      'Deve exibir banner soft quando softMinVersion for maior que buildNumber e disparar clique no botão',
      (WidgetTester tester) async {
        remoteSdkFake.valoresRemotos['soft_min_version'] = 11;

        await tester.pumpWidget(
          MaterialApp(
            home: AppVersionChecker(
              remoteConfigService: remoteConfig,
              child: const Text('App Normal'),
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(find.text('App Normal'), findsOneWidget);
        expect(
          find.text(
            'Atualize o Aresta para voltar a baixar e sincronizar croquis.',
          ),
          findsOneWidget,
        );

        final mockTelemetry = TelemetryService.instance as TelemetriaServiceFake;
        expect(mockTelemetry.recordedEvents.contains('migracao_db'), isTrue);
        expect(
          mockTelemetry.recordedParams['migracao_db']?['acao'],
          'banner_soft_block_mostrado',
        );

        // Clica no botão ATUALIZAR do banner
        await tester.tap(find.widgetWithText(TextButton, 'ATUALIZAR'));
        await tester.pump();
      },
    );

    testWidgets(
      'Deve exibir banner recommended quando recommendedVersion for maior',
      (WidgetTester tester) async {
        remoteSdkFake.valoresRemotos['recommended_version'] = 11;

        await tester.pumpWidget(
          MaterialApp(
            home: AppVersionChecker(
              remoteConfigService: remoteConfig,
              child: const Text('App Normal'),
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(find.text('App Normal'), findsOneWidget);
        expect(
          find.text(
            'Atualização Recomendada: uma nova versão está disponível.',
          ),
          findsOneWidget,
        );

        final mockTelemetry = TelemetryService.instance as TelemetriaServiceFake;
        expect(mockTelemetry.recordedEvents.contains('migracao_db'), isTrue);
        expect(
          mockTelemetry.recordedParams['migracao_db']?['acao'],
          'banner_versao_recomendada_mostrado',
        );
      },
    );

    testWidgets(
      'Deve permitir fechar o banner de atualização recomendada ao clicar no X',
      (WidgetTester tester) async {
        remoteSdkFake.valoresRemotos['recommended_version'] = 11;

        await tester.pumpWidget(
          MaterialApp(
            home: AppVersionChecker(
              remoteConfigService: remoteConfig,
              child: const Text('App Normal'),
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(
          find.text(
            'Atualização Recomendada: uma nova versão está disponível.',
          ),
          findsOneWidget,
        );
        expect(find.byIcon(Icons.close), findsOneWidget);

        // Toca no ícone de fechar (Icons.close)
        await tester.tap(find.byIcon(Icons.close));
        await tester.pumpAndSettle();

        // Verifica se o banner sumiu
        expect(
          find.text(
            'Atualização Recomendada: uma nova versão está disponível.',
          ),
          findsNothing,
        );
        expect(find.byIcon(Icons.close), findsNothing);
        // Mas o app normal continua visível
        expect(find.text('App Normal'), findsOneWidget);
      },
    );
    test(
      'getStoreUrl retorna URL canônica oficial da App Store no iOS sem storeUrlIos configurado e respeita sobrescrita remota válida',
      () {
        final rc = criarRemoteConfigRealTeste(storeUrlIos: '');

        expect(
          AppVersionChecker.getStoreUrl(rc.servico, isIOS: false),
          ResolvedorUrlLoja.urlPlayStoreMarketAndroid,
        );
        expect(
          AppVersionChecker.getStoreUrl(rc.servico, isIOS: true),
          ResolvedorUrlLoja.urlAppStoreIosPadrao,
        );

        rc.sdkFake.valoresRemotos['store_url_ios'] =
            'https://testflight.apple.com/test';
        expect(
          AppVersionChecker.getStoreUrl(rc.servico, isIOS: false),
          ResolvedorUrlLoja.urlPlayStoreMarketAndroid,
        );
        expect(
          AppVersionChecker.getStoreUrl(rc.servico, isIOS: true),
          'https://testflight.apple.com/test',
        );
      },
    );

    testWidgets(
      'exibe botão de loja no banner suave e na AppVersionHardBlockScreen no iOS usando URL canônica da App Store mesmo offline',
      (WidgetTester tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);

        PackageInfo.setMockInitialValues(
          appName: 'Aresta',
          packageName: 'app.escalada.croquis',
          version: '0.2.8',
          buildNumber: '10',
          buildSignature: '',
        );

        final rc = criarRemoteConfigRealTeste(
          softMinVersion: 100,
          storeUrlIos: '   ',
        );
        await tester.pumpWidget(
          MaterialApp(
            home: AppVersionChecker(
              remoteConfigService: rc.servico,
              child: const Scaffold(body: Text('Conteudo')),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(TextButton), findsOneWidget);

        await _atualizarVersoesRemotas(rc.servico, rc.sdkFake, hard: 200);
        await tester.pumpAndSettle();
        expect(find.byType(AppVersionHardBlockScreen), findsOneWidget);
        expect(find.byType(FilledButton), findsOneWidget);
      },
    );
  });
}
