// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/widgets/comunidade/modais_documentos_legais.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';
import '../../fakes/telemetria_service_fake.dart';
import '../../fakes/plataforma_lancador_url_fake.dart';
import '../../fakes/asset_bundle_fake.dart';
void main() {
  late TelemetriaServiceFake telemetria;

  setUp(() {
    telemetria = TelemetriaServiceFake();
    TelemetryService.instance = telemetria;
  });

  tearDown(() {
    ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
    TelemetryService.resetForTesting();
  });

  testWidgets(
    'showTermsBottomSheet e showPrivacyPolicyBottomSheet renderizam Markdown, rolam até o rodapé e abrem links',
    (tester) async {
      final paragrafosLongos = List.generate(
        35,
        (i) => 'Parágrafo longo de cláusula jurídica número $i para habilitar rolagem.',
      ).join('\n\n');
      final bundle = AssetBundleFake(textoPadrao: '# Documento', textosIniciais: {
        'legal/repo/public/docs/termos-de-uso.md':
            '# Termos\n\n[Privacidade](PRIVACIDADE)\n\n[Site](https://arestaclimb.com)\n\n$paragrafosLongos',
        'legal/repo/public/docs/politica-de-privacidade.md':
            '# Privacidade\n\nTexto curto.',
      });

      await tester.pumpWidget(
        DefaultAssetBundle(
          bundle: bundle,
          child: MaterialApp(
            theme: ThemeData.dark().copyWith(
              extensions: const [AppColors.dark],
            ),
            home: Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  onPressed: () => showTermsBottomSheet(context),
                  child: const Text('Abrir Termos'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir Termos'));
      await tester.pumpAndSettle();

      expect(find.text('Termos'), findsOneWidget);
      expect(telemetria.recordedEvents, contains('abrir_termos_uso'));

      final btnTopo = find.byKey(
        const Key('btn_fechar_modal_documento_legal'),
      );
      expect(btnTopo, findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(SingleChildScrollView),
          matching: btnTopo,
        ),
        findsNothing,
      );
      final tamTopo = tester.getSize(btnTopo);
      expect(tamTopo.width, greaterThanOrEqualTo(48.0));
      expect(tamTopo.height, greaterThanOrEqualTo(48.0));

      // Toca na seta de avanço rápido até o fim e fecha Termos
      if (find.byIcon(Icons.keyboard_arrow_down).evaluate().isNotEmpty) {
        await tester.tap(find.byIcon(Icons.keyboard_arrow_down));
        await tester.pumpAndSettle();
      }
      await tester.drag(
        find.byType(SingleChildScrollView).last,
        const Offset(0, 1200),
      );
      await tester.pumpAndSettle();

      // Aciona link externo e link cruzado para Política de Privacidade
      final launcher = PlataformaLancadorUrlFake();
      UrlLauncherPlatform.instance = launcher;
      final markdown = tester.widget<MarkdownBody>(find.byType(MarkdownBody));
      markdown.onTapLink!('Site', 'https://arestaclimb.com', '');
      await tester.pumpAndSettle();
      expect(launcher.urlsAbertas, contains('https://arestaclimb.com'));

      markdown.onTapLink!('Privacidade', 'PRIVACIDADE', '');
      await tester.pumpAndSettle();
      expect(telemetria.recordedEvents, contains('abrir_politica_privacidade'));

      // Fecha o modal curto de Privacidade pelo botão FECHAR
      await tester.tap(find.text('FECHAR').last);
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'carrega Termos de Uso e Política de Privacidade no idioma ativo e reconhece âncora #privacy-policy',
    (tester) async {
      ControladorIdiomaApp.instancia.definirIdiomaEmMemoria(IdiomaApp.ingles);
      final bundle = AssetBundleFake(
        textoPadrao: '# Fallback',
        textosIniciais: {
          'legal/repo/public/docs/termos-de-uso.md': '# Termos em Português',
          'legal/repo/public/docs/en/termos-de-uso.md':
              '# Terms of Use (EN)\n\n[Privacy Policy](#privacy-policy)',
          'legal/repo/public/docs/politica-de-privacidade.md':
              '# Política em Português',
          'legal/repo/public/docs/en/politica-de-privacidade.md':
              '# Privacy Policy (EN)\n\nShort text.',
        },
      );

      await tester.pumpWidget(
        DefaultAssetBundle(
          bundle: bundle,
          child: MaterialApp(
            theme: ThemeData.dark().copyWith(
              extensions: const [AppColors.dark],
            ),
            home: Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  onPressed: () => showTermsBottomSheet(context),
                  child: const Text('Open Terms'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Terms'));
      await tester.pumpAndSettle();

      expect(find.text('Terms of Use (EN)'), findsOneWidget);
      expect(find.text('Termos em Português'), findsNothing);

      final markdown = tester.widget<MarkdownBody>(find.byType(MarkdownBody));
      markdown.onTapLink!('Privacy Policy', '#privacy-policy', '');
      await tester.pumpAndSettle();

      expect(find.text('Privacy Policy (EN)'), findsOneWidget);
      expect(find.text('Política em Português'), findsNothing);
    },
  );
}
