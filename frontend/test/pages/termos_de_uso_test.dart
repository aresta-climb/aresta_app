// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/i18n/generated/strings.g.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/pages/termos_de_uso.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher_platform_interface/link.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';
import '../fakes/telemetria_service_fake.dart';

class _FakeUrlLauncherTermos extends UrlLauncherPlatform {
  bool retornarFalso = false;
  bool lancarErro = false;
  int chamadas = 0;

  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    chamadas++;
    if (lancarErro) throw StateError('falha simulada');
    return !retornarFalso;
  }
}

class MockAssetBundle extends Fake implements AssetBundle {
  final Map<String, String> mockFiles;

  MockAssetBundle(this.mockFiles);

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    if (mockFiles.containsKey(key)) {
      return mockFiles[key]!;
    }
    throw FlutterError('Unable to load asset: $key');
  }
}

class _BundleAssincrono extends Fake implements AssetBundle {
  final Completer<String> completer = Completer<String>();

  @override
  Future<String> loadString(String key, {bool cache = true}) =>
      completer.future;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
    TelemetryService.instance = TelemetriaServiceFake();
  });

  tearDown(() {
    ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
  });

  Widget createTestWidget({
    required bool isUpdatingTerms,
    required Map<String, String> files,
    bool showAcceptButton = true,
  }) {
    return TranslationProvider(
      child: MaterialApp(
        theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
        home: TermsOfUsePage(
          onAccepted: () {},
          isUpdatingTerms: isUpdatingTerms,
          showAcceptButton: showAcceptButton,
          assetBundle: MockAssetBundle(files),
        ),
      ),
    );
  }

  final defaultFiles = {
    'legal/repo/public/docs/termos-de-uso.md':
        '### TERMOS DE USO E ACEITAÇÃO DE RISCOS\nConsulte a [Política de Privacidade](/politica-de-privacidade).',
    'legal/repo/public/docs/politica-de-privacidade.md':
        'Política de privacidade em português.',
    'legal/repo/public/docs/ja/termos-de-uso.md':
        '### 利用規約\n[プライバシーポリシー](#privacy-policy)をご確認ください。',
    'legal/repo/public/docs/ja/politica-de-privacidade.md':
        '日本語のプライバシーポリシー。',
    'legal/repo/public/docs/ar/termos-de-uso.md':
        '### شروط الاستخدام\nراجع [سياسة الخصوصية](#privacy-policy).',
    'legal/repo/public/docs/ar/politica-de-privacidade.md':
        'سياسة الخصوصية بالعربية.',
  };

  testWidgets(
    'TermsOfUsePage displays terms and requires checkbox to enable accept button',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        createTestWidget(isUpdatingTerms: false, files: defaultFiles),
      );
      await tester.pumpAndSettle(); // Wait for async load

      expect(
        find.byType(MarkdownBody),
        findsOneWidget,
      ); // Finds the terms markdown

      final acceptButtonFinder = find.widgetWithText(
        FilledButton,
        'Aceitar Termos e Continuar',
      );
      expect(acceptButtonFinder, findsOneWidget);

      final FilledButton acceptButton = tester.widget(acceptButtonFinder);
      expect(acceptButton.enabled, isFalse);

      // No banner should be displayed because isUpdatingTerms is false
      expect(
        find.textContaining('Atualizamos nossos documentos legais'),
        findsNothing,
      );

      // Tap checkbox
      await tester.ensureVisible(find.byType(CheckboxListTile));
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pumpAndSettle();

      final FilledButton acceptButtonEnabled = tester.widget(
        acceptButtonFinder,
      );
      expect(acceptButtonEnabled.enabled, isTrue);

      await tester.ensureVisible(acceptButtonFinder);
      await tester.tap(acceptButtonFinder);
      await tester.pumpAndSettle();
    },
  );

  testWidgets('TermsOfUsePage shows generic banner for any updates', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      createTestWidget(isUpdatingTerms: true, files: defaultFiles),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Atualizamos nossos documentos legais'),
      findsOneWidget,
    );
  });

  testWidgets('TermsOfUsePage displays last updated date in the banner', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      createTestWidget(isUpdatingTerms: true, files: defaultFiles),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Data da atualização:'), findsOneWidget);
  });

  testWidgets(
    'TermsOfUsePage logs telemetry and opens modal on privacy policy link tap',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        createTestWidget(isUpdatingTerms: false, files: defaultFiles),
      );
      await tester.pumpAndSettle();

      final telemetry = TelemetryService.instance as TelemetriaServiceFake;
      telemetry.clear();

      final markdownWidget = tester.widget<MarkdownBody>(
        find.byType(MarkdownBody).first,
      );

      // Simula o clique no link âncora canônica (#privacy-policy) da política no Markdown
      markdownWidget.onTapLink!(
        'Política de Privacidade',
        '#privacy-policy',
        'title',
      );
      await tester.pumpAndSettle();

      // Verifica se o modal abriu
      expect(
        find.text('Política de Privacidade', skipOffstage: false),
        findsWidgets,
      );

      // Verifica se a telemetria foi logada corretamente
      expect(telemetry.recordedEvents.contains('acao_configuracoes'), isTrue);
      expect(
        telemetry.recordedParams['acao_configuracoes']?['acao'],
        'abrir_politica_privacidade',
      );
    },
  );

  test('formatLegalDate correctly formats ISO dates across supported languages', () async {
    SharedPreferences.setMockInitialValues({});
    addTearDown(ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria);

    expect(formatLegalDate('2026-06-04'), '4 de junho de 2026');
    expect(formatLegalDate('2025-12-31'), '31 de dezembro de 2025');
    expect(formatLegalDate('invalid-date'), 'invalid-date'); // fallback

    await ControladorIdiomaApp.instancia.definirIdioma(IdiomaApp.ingles);
    expect(formatLegalDate('2026-06-04'), 'June 4, 2026');

    await ControladorIdiomaApp.instancia.definirIdioma(IdiomaApp.holandes);
    expect(formatLegalDate('2026-06-04'), '4 juni 2026');

    await ControladorIdiomaApp.instancia.definirIdioma(IdiomaApp.japones);
    expect(formatLegalDate('2026-06-04'), contains('2026'));

    await ControladorIdiomaApp.instancia.definirIdioma(IdiomaApp.arabe);
    expect(formatLegalDate('2026-06-04'), contains('2026'));
  });

  testWidgets(
    'TermsOfUsePage exibe seletor compacto de idioma no 1o acesso e recarrega termos no idioma escolhido',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        createTestWidget(
          isUpdatingTerms: false,
          files: defaultFiles,
          showAcceptButton: true,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('seletor_idioma_termos')), findsOneWidget);
      expect(find.textContaining('TERMOS DE USO E ACEITAÇÃO'), findsOneWidget);

      await tester.tap(find.byKey(const Key('seletor_idioma_termos')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('item_idioma_termos_ja')));
      await tester.pumpAndSettle();

      expect(ControladorIdiomaApp.instancia.idiomaAtual, IdiomaApp.japones);
      expect(find.textContaining('利用規約'), findsWidgets);
      expect(find.textContaining('プライバシーポリシーをご確認ください'), findsOneWidget);
    },
  );

  testWidgets(
    'TermsOfUsePage exibe erro localizado quando asset do idioma falha ao carregar',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        createTestWidget(isUpdatingTerms: false, files: const {}),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Erro ao carregar os termos'), findsOneWidget);
    },
  );

  testWidgets(
    'TermsOfUsePage displays accepted timestamp banner when in read-only mode',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({
        'accepted_legal_timestamp': '2026-06-07T21:50:00.000',
      });

      await tester.pumpWidget(
        createTestWidget(
          isUpdatingTerms: false,
          files: defaultFiles,
          showAcceptButton: false,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Aceito em 7 de junho de 2026 às 21:50'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'TermsOfUsePage displays feedback button in the AppBar when in read-only mode',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        createTestWidget(
          isUpdatingTerms: false,
          files: defaultFiles,
          showAcceptButton: false,
        ),
      );
      await tester.pumpAndSettle();

      // Verifica se o ícone do botão de feedback existe na tela
      expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
    },
  );

  testWidgets(
    'TermsOfUsePage displays feedback button in the Privacy Policy bottom sheet',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        createTestWidget(isUpdatingTerms: false, files: defaultFiles),
      );
      await tester.pumpAndSettle();

      final markdownWidget = tester.widget<MarkdownBody>(
        find.byType(MarkdownBody).first,
      );
      markdownWidget.onTapLink!(
        'Política de Privacidade',
        '/politica-de-privacidade',
        'title',
      );
      await tester.pumpAndSettle();

      // Verifica se o modal abriu
      expect(
        find.text('Política de Privacidade', skipOffstage: false),
        findsWidgets,
      );

      // Verifica se o ícone do botão de feedback existe na AppBar do modal
      expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);

      // Fecha o modal pelo botão de fechar
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.close), findsNothing);
    },
  );

  testWidgets(
    'TermsOfUsePage aciona voltar no modo somente leitura, trata erro na política e abre links externos',
    (WidgetTester tester) async {
      // 1. Voltar no modo somente leitura (showAcceptButton: false)
      var voltou = false;
      await tester.pumpWidget(
        TranslationProvider(
          child: MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            home: Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => TermsOfUsePage(
                          onAccepted: () {},
                          showAcceptButton: false,
                          assetBundle: MockAssetBundle(defaultFiles),
                        ),
                      ),
                    ).then((_) => voltou = true);
                  },
                  child: const Text('Abrir'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();
      expect(voltou, isTrue);

      // 2. Link externo + modal de privacidade com padding inferior e erro de carga
      await tester.pumpWidget(
        TranslationProvider(
          child: MediaQuery(
            data: const MediaQueryData(
              size: Size(400, 800),
              padding: EdgeInsets.only(bottom: 24),
            ),
            child: MaterialApp(
              theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
              home: TermsOfUsePage(
                onAccepted: () {},
                showAcceptButton: false,
                assetBundle: MockAssetBundle(const {}),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final md = tester.widget<MarkdownBody>(find.byType(MarkdownBody).first);
      final launcherOriginal = UrlLauncherPlatform.instance;
      final fakeLauncher = _FakeUrlLauncherTermos()..retornarFalso = true;
      UrlLauncherPlatform.instance = fakeLauncher;
      addTearDown(() => UrlLauncherPlatform.instance = launcherOriginal);

      // Link externo com fallback para externalApplication (launchUrl retorna false)
      md.onTapLink!('Site', 'https://arestaclimb.com', 'site');
      await tester.pumpAndSettle();
      expect(fakeLauncher.chamadas, 2);

      // Link externo com exceção capturada e registrada via AppLogger
      fakeLauncher.lancarErro = true;
      md.onTapLink!('Site', 'https://arestaclimb.com/erro', 'site');
      await tester.pumpAndSettle();
      expect(fakeLauncher.chamadas, 3);
      // Modal de privacidade quando carga falhou e fechamento explícito >= 48x48
      md.onTapLink!('Privacidade', '#privacy-policy', 'priv');
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Erro ao carregar a política'),
        findsOneWidget,
      );
      final btnFecharPolitica = find.byKey(
        const Key('btn_fechar_politica_termos'),
      );
      expect(btnFecharPolitica, findsOneWidget);
      final tamPolitica = tester.getSize(btnFecharPolitica);
      expect(tamPolitica.width, greaterThanOrEqualTo(48.0));
      expect(tamPolitica.height, greaterThanOrEqualTo(48.0));
      await tester.tap(btnFecharPolitica);
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Erro ao carregar a política'),
        findsNothing,
      );
    },
  );

  testWidgets(
    'não chama setState após dispose quando carregamento assíncrono dos termos conclui com sucesso ou erro depois da desmontagem',
    (WidgetTester tester) async {
      final bundleSucesso = _BundleAssincrono();
      await tester.pumpWidget(
        MaterialApp(
          home: TermsOfUsePage(
            onAccepted: () {},
            assetBundle: bundleSucesso,
          ),
        ),
      );
      await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
      bundleSucesso.completer.complete('# Termos tardios');
      await tester.pump();
      expect(tester.takeException(), isNull);

      final bundleFalha = _BundleAssincrono();
      await tester.pumpWidget(
        MaterialApp(
          home: TermsOfUsePage(
            onAccepted: () {},
            assetBundle: bundleFalha,
          ),
        ),
      );
      await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
      bundleFalha.completer.completeError(FlutterError('Falha tardia'));
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );
}
