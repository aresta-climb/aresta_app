// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/widgets/comunidade/modais_documentos_legais.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';
import '../../fakes/telemetria_service_fake.dart';

class _UrlLauncherDocFake extends Fake
    with MockPlatformInterfaceMixin
    implements UrlLauncherPlatform {
  final List<String> abertas = [];
  @override
  Future<bool> canLaunch(String url) async => true;
  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    abertas.add(url);
    return true;
  }
}

class _AssetBundleTeste extends CachingAssetBundle {
  final Map<String, String> textos;
  _AssetBundleTeste(this.textos);

  @override
  Future<ByteData> load(String key) async {
    final bytes = utf8.encode(textos[key] ?? '# Documento');
    return ByteData.sublistView(Uint8List.fromList(bytes));
  }
}

void main() {
  late TelemetriaServiceFake telemetria;

  setUp(() {
    telemetria = TelemetriaServiceFake();
    TelemetryService.instance = telemetria;
  });

  tearDown(() {
    TelemetryService.resetForTesting();
  });

  testWidgets(
    'showTermsBottomSheet e showPrivacyPolicyBottomSheet renderizam Markdown, rolam até o rodapé e abrem links',
    (tester) async {
      final paragrafosLongos = List.generate(
        35,
        (i) => 'Parágrafo longo de cláusula jurídica número $i para habilitar rolagem.',
      ).join('\n\n');
      final bundle = _AssetBundleTeste({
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
      final launcher = _UrlLauncherDocFake();
      UrlLauncherPlatform.instance = launcher;
      final markdown = tester.widget<MarkdownBody>(find.byType(MarkdownBody));
      markdown.onTapLink!('Site', 'https://arestaclimb.com', '');
      await tester.pumpAndSettle();
      expect(launcher.abertas, contains('https://arestaclimb.com'));

      markdown.onTapLink!('Privacidade', 'PRIVACIDADE', '');
      await tester.pumpAndSettle();
      expect(telemetria.recordedEvents, contains('abrir_politica_privacidade'));

      // Fecha o modal curto de Privacidade pelo botão FECHAR
      await tester.tap(find.text('FECHAR').last);
      await tester.pumpAndSettle();
    },
  );
}
