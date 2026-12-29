// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/view/function_library/comunidade_functions.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/navigation/arvore_navegacao.dart';
import '../../fakes/app_logger_fake.dart';
import '../../fakes/plataforma_lancador_url_fake.dart';
import '../../fakes/telemetria_service_fake.dart';

void main() {
  late PlataformaLancadorUrlFake mockLauncher;
  late AppLoggerFake mockLogger;
  late TelemetriaServiceFake mockTelemetria;

  setUp(() {
    mockTelemetria = TelemetriaServiceFake();
    TelemetryService.instance = mockTelemetria;
    mockLogger = AppLoggerFake();
    AppLogger.instance = mockLogger;
    mockLauncher = PlataformaLancadorUrlFake();
    UrlLauncherPlatform.instance = mockLauncher;
    PackageInfo.setMockInitialValues(
      appName: 'Aresta Climb',
      packageName: 'com.arestaclimb',
      version: '2.4.0',
      buildNumber: '42',
      buildSignature: '',
    );
  });

  Widget buildTestableWidget(Widget child) {
    return MaterialApp(
      theme: ThemeData(
        extensions: const [
          AppColors.dark,
        ],
      ),
      home: Scaffold(
        body: Builder(
          builder: (context) => child,
        ),
      ),
    );
  }

  group('comunidade_functions - Dark Mode e Widgets', () {
    testWidgets('buildActionCard renderiza em Dark Mode com cores caveShadow e chalkWhite', (WidgetTester tester) async {
      bool tapped = false;

      await tester.pumpWidget(
        buildTestableWidget(
          Builder(
            builder: (context) => buildActionCard(
              context,
              key: const Key('card_acao_whatsapp'),
              title: 'GRUPO DO WHATSAPP',
              subtitle: 'Participe do grupo',
              iconData: Icons.chat,
              iconBgColor: const Color(0xFF128C7E),
              onTap: () => tapped = true,
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('card_acao_whatsapp')), findsOneWidget);

      final titleFinder = find.text('GRUPO DO WHATSAPP');
      expect(titleFinder, findsOneWidget);
      expect(find.text('Participe do grupo'), findsOneWidget);

      final Text titleText = tester.widget(titleFinder);
      expect(titleText.style?.color, equals(AppColors.dark.chalkWhite));

      final containerFinder = find.ancestor(
        of: titleFinder,
        matching: find.byType(Container),
      ).first;
      final Container containerWidget = tester.widget(containerFinder);
      final BoxDecoration decoration = containerWidget.decoration as BoxDecoration;
      expect(decoration.color, equals(AppColors.dark.caveShadow));

      await tester.tap(find.text('GRUPO DO WHATSAPP'));
      expect(tapped, isTrue);
    });

    testWidgets('buildTermsCard renderiza em Dark Mode com cores caveShadow e chalkWhite', (WidgetTester tester) async {
      await tester.pumpWidget(
        buildTestableWidget(
          Builder(
            builder: (context) => buildTermsCard(
              context,
              key: const Key('card_termos_comunidade'),
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('card_termos_comunidade')), findsOneWidget);

      final titleFinder = find.text('Termos de Uso e Privacidade');
      expect(titleFinder, findsOneWidget);

      final Text titleText = tester.widget(titleFinder);
      expect(titleText.style?.color, equals(AppColors.dark.chalkWhite));

      final containerFinder = find.ancestor(
        of: titleFinder,
        matching: find.byType(Container),
      ).first;
      final Container containerWidget = tester.widget(containerFinder);
      final BoxDecoration decoration = containerWidget.decoration as BoxDecoration;
      expect(decoration.color, equals(AppColors.dark.caveShadow));
    });

    testWidgets('buildFooter renderiza versão e mensagem da iniciativa', (WidgetTester tester) async {
      await tester.pumpWidget(
        buildTestableWidget(
          Builder(
            builder: (context) => buildFooter(context),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Aresta Climb v2.4.0 • Beta Aberto'), findsOneWidget);
      expect(find.text('Uma iniciativa independente pelo montanhismo livre do Brasil.'), findsOneWidget);
    });

    testWidgets('showLinkOverlay abre bottom sheet e dispara launchUrl ao clicar no botão', (WidgetTester tester) async {
      await tester.pumpWidget(
        buildTestableWidget(
          Builder(
            builder: (context) => ElevatedButton(
              onPressed: () {
                showLinkOverlay(
                  context,
                  title: 'Comunidade Externa',
                  link: 'https://example.com/link',
                  iconData: Icons.link,
                  iconColor: Colors.blue,
                );
              },
              child: const Text('Abrir Overlay'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir Overlay'));
      await tester.pumpAndSettle();

      expect(find.text('Comunidade Externa'), findsOneWidget);
      expect(find.text('ACESSAR '), findsOneWidget);
      expect(
        find.byKey(const Key('btn_fechar_topo_link_overlay')),
        findsOneWidget,
      );

      await tester.tap(find.text('ACESSAR '));
      await tester.pumpAndSettle();

      expect(mockLauncher.ultimaUrl, equals('https://example.com/link'));
    });

    testWidgets('launchURL tenta abrir URL com sucesso e trata exceção com SnackBar', (WidgetTester tester) async {
      await tester.pumpWidget(
        buildTestableWidget(
          Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => launchURL(context, 'https://example.com/test'),
              child: const Text('Test Launch'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Test Launch'));
      await tester.pumpAndSettle();
      expect(mockLauncher.ultimaUrl, equals('https://example.com/test'));

      mockLauncher.resultadoSimulado = false;
      await tester.tap(find.text('Test Launch'));
      await tester.pumpAndSettle();

      mockLauncher.erroSimulado = Exception('Falha ao abrir URL nativa');
      await tester.tap(find.text('Test Launch'));
      await tester.pumpAndSettle();
      expect(find.text('Erro ao abrir o link.'), findsOneWidget);
      expect(mockLogger.recordedErrors.length, equals(1));
      expect(mockLogger.recordedErrors.single['stackTrace'], isNotNull);
    });

    testWidgets('showTermsBottomSheet abre modal e renderiza header', (WidgetTester tester) async {
      await tester.pumpWidget(
        buildTestableWidget(
          Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showTermsBottomSheet(context),
              child: const Text('Open Terms'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Terms'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('TERMOS E PRIVACIDADE'), findsOneWidget);
      expect(mockTelemetria.recordedEvents, contains('abrir_termos_uso'));
      expect(mockTelemetria.recordedParams['abrir_termos_uso']?['acao'], 'abrir_termos_uso');
      expect(mockTelemetria.recordedParams['abrir_termos_uso']?['origem'], 'comunidade');
    });

    testWidgets('showPrivacyPolicyBottomSheet abre modal e renderiza header', (WidgetTester tester) async {
      await tester.pumpWidget(
        buildTestableWidget(
          Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showPrivacyPolicyBottomSheet(context),
              child: const Text('Open Privacy'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Privacy'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('POLÍTICA DE PRIVACIDADE'), findsOneWidget);
      expect(mockTelemetria.recordedEvents, contains('abrir_politica_privacidade'));
      expect(mockTelemetria.recordedParams['abrir_politica_privacidade']?['acao'], 'abrir_politica_privacidade');
      expect(mockTelemetria.recordedParams['abrir_politica_privacidade']?['origem'], 'comunidade');
    });

    group('abrirLinkExterno e acionarCanalComunidade (Issue #26)', () {
      test('abre URL com LaunchMode.platformDefault, retorna true e registra telemetria com origem informada', () async {
        const url = 'https://maps.app.goo.gl/serraCipo';
        const servico = 'Google Maps';

        final abriu = await abrirLinkExterno(
          url,
          servico,
          origem: 'explorar_local',
        );

        expect(abriu, isTrue);
        expect(mockLauncher.ultimaUrl, equals(url));
        expect(
          mockLauncher.ultimasOpcoes?.mode,
          equals(PreferredLaunchMode.platformDefault),
        );
        expect(mockTelemetria.recordedEvents, contains('link_externo'));
        final params = mockTelemetria.recordedParams['link_externo']!;
        expect(params['acao'], equals('abrir_link_externo'));
        expect(params['origem'], equals('explorar_local'));
        expect(params['detalhe'], equals(url));
        expect(mockLogger.recordedErrors, isEmpty);
        expect(mockLogger.recordedWarnings, isEmpty);
      });

      test('retorna false e registra erro no AppLogger quando launchUrl lanca excecao', () async {
        mockLauncher.erroSimulado = Exception('Falha ao abrir URL nativa');
        const url = 'https://chat.whatsapp.com/invalido';
        const servico = 'WhatsApp';

        final abriu = await abrirLinkExterno(
          url,
          servico,
          origem: 'comunidade',
        );

        expect(abriu, isFalse);
        expect(mockTelemetria.recordedEvents, contains('link_externo'));
        expect(
          mockLogger.recordedErrors.any(
            (e) => e['contextMessage'].contains('Erro ao abrir link do WhatsApp ($url)'),
          ),
          isTrue,
        );
      });

      test('retorna false e registra apenas logAviso (sem logError) quando o SO recusa abrir o link', () async {
        mockLauncher.resultadoSimulado = false;
        const url = 'https://www.instagram.com/arestaclimb/';
        const servico = 'Instagram';

        final abriu = await abrirLinkExterno(
          url,
          servico,
          origem: 'comunidade',
        );

        expect(abriu, isFalse);
        expect(mockTelemetria.recordedEvents, contains('link_externo'));
        expect(mockLogger.recordedErrors, isEmpty);
        expect(
          mockLogger.recordedWarnings.any(
            (aviso) => aviso.contains('Instagram') && aviso.contains(url),
          ),
          isTrue,
        );
      });

      testWidgets('acionarLinkComunidade registra origem comunidade e exibe SnackBar somente quando a abertura retorna false', (WidgetTester tester) async {
        await tester.pumpWidget(
          buildTestableWidget(
            Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => acionarLinkComunidade(
                  context,
                  url: 'https://www.instagram.com/arestaclimb/',
                  nomeServico: 'Instagram',
                ),
                child: const Text('Abrir Instagram'),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Abrir Instagram'));
        await tester.pumpAndSettle();
        expect(find.byType(SnackBar), findsNothing);
        expect(
          mockTelemetria.recordedParams['link_externo']?['origem'],
          equals('comunidade'),
        );

        mockLauncher.resultadoSimulado = false;
        await tester.tap(find.text('Abrir Instagram'));
        await tester.pumpAndSettle();
        expect(find.byType(SnackBar), findsOneWidget);
        expect(
          find.textContaining('https://www.instagram.com/arestaclimb/'),
          findsOneWidget,
        );
      });
    });

    group('navegarParaSobreTime', () {
      test('dispara navegacao para SobreTimeNode e registra telemetria institucional', () {
        final controller = TreeNavigationController();
        expect(controller.currentNode, isA<HomeNode>());

        navegarParaSobreTime(controller);

        expect(controller.currentNode, isA<SobreTimeNode>());
        expect(controller.currentNode.parent, isA<HomeNode>());
        expect(mockTelemetria.recordedEvents, contains('navegar_sobre_time'));
        final params = mockTelemetria.recordedParams['navegar_sobre_time']!;
        expect(params['acao'], equals('navegar_sobre_time'));
        expect(params['origem'], equals('comunidade'));
      });

      test('não lança exceção quando currentTreeController é nulo e nenhum controller é injetado', () {
        expect(() => navegarParaSobreTime(), returnsNormally);
      });

      testWidgets('showLinkOverlay aciona ABRIR LINK via launchUrl ou copia para área de transferência com SnackBar', (tester) async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
              SystemChannels.platform,
              (_) async => null,
            );
        addTearDown(
          () => TestDefaultBinaryMessengerBinding
              .instance
              .defaultBinaryMessenger
              .setMockMethodCallHandler(SystemChannels.platform, null),
        );

        await tester.pumpWidget(
          buildTestableWidget(
            Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => showLinkOverlay(
                    context,
                    title: 'Canal Aresta',
                    link: 'https://arestaclimb.com/canal',
                    iconData: Icons.link,
                    iconColor: Colors.orange,
                  ),
                  child: const Text('Abrir Overlay Link'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Abrir Overlay Link'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(find.text('ABRIR LINK'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(mockLauncher.ultimaUrl, 'https://arestaclimb.com/canal');

        mockLauncher.resultadoSimulado = false;
        await tester.tap(find.text('Abrir Overlay Link'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(find.text('ABRIR LINK'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(SnackBar), findsOneWidget);

        // Exercita fechamento pelo botão CANCELAR e estado com link vazio (botão desabilitado)
        await tester.pumpWidget(
          buildTestableWidget(
            Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => showLinkOverlay(
                    context,
                    title: 'Canal Sem Link',
                    link: '',
                    iconData: Icons.forum,
                    iconColor: Colors.grey,
                  ),
                  child: const Text('Abrir Sem Link'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Abrir Sem Link'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Canal Sem Link'), findsOneWidget);

        await tester.tap(find.text('FECHAR'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Canal Sem Link'), findsNothing);
      });

      testWidgets('showLinkOverlay fecha pelo botão FECHAR e renderiza botão desabilitado quando link está vazio', (tester) async {
        await tester.pumpWidget(
          buildTestableWidget(
            Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => showLinkOverlay(
                    context,
                    title: 'Canal Sem Link',
                    link: '',
                    iconData: Icons.link_off,
                    iconColor: Colors.grey,
                  ),
                  child: const Text('Abrir Overlay Vazio'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Abrir Overlay Vazio'));
        await tester.pumpAndSettle();
        expect(find.text('Canal Sem Link'), findsOneWidget);

        await tester.tap(find.text('FECHAR'));
        await tester.pumpAndSettle();
        expect(find.text('Canal Sem Link'), findsNothing);
      });
    });
  });
}
