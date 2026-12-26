// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/pages/pico_subpages/apoie_pico_page.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/view/view_models/subpaginas_pico_view_model.dart';
import '../../fakes/telemetria_service_fake.dart';

void main() {
  late TelemetriaServiceFake mockTelemetria;

  setUp(() {
    mockTelemetria = TelemetriaServiceFake();
    TelemetryService.instance = mockTelemetria;
  });

  Widget criarWidgetTeste({
    required Pico pico,
    required String cragId,
  }) {
    return MaterialApp(
      theme: ThemeData(
        extensions: const [AppColors.dark],
      ),
      home: ApoiePicoPage(
        pico: pico,
        cragId: cragId,
      ),
    );
  }

  group('ApoiePicoPage - Telemetria e Interações', () {
    testWidgets('exibe card do PIX quando pico possui chavePixManutencao e dispara telemetria ao tocar', (tester) async {
      final pico = Pico()
        ..nome = 'Falésia dos Olhos'
        ..chavePixManutencao = 'pix@falesia.org';

      await tester.pumpWidget(criarWidgetTeste(pico: pico, cragId: 'falesia_olhos'));
      await tester.pumpAndSettle();

      expect(find.text('Doação via Pix'), findsOneWidget);
      expect(find.textContaining('pix@falesia.org'), findsOneWidget);

      await tester.tap(find.text('Doação via Pix'));
      await tester.pumpAndSettle();

      expect(find.text('Chave PIX copiada para a área de transferência!'), findsOneWidget);

      expect(mockTelemetria.recordedEvents, contains('apoio_pico'));
      final parametros = mockTelemetria.recordedParams['apoio_pico']!;
      expect(parametros['id_croqui'], equals('falesia_olhos'));
      expect(parametros['acao'], equals('copiar_pix'));
      expect(parametros['origem'], equals('apoie_pico'));
    });

    testWidgets('exibe e aciona cards de patrocinador e envio de informações delegando ao ViewModel', (tester) async {
      final urisAbertas = <Uri>[];
      final pico = Pico()
        ..nome = 'Falésia dos Olhos'
        ..patrocinadores.add(Patrocinador()..nome = 'Apoiador');
      final vm = SubpaginasPicoViewModel(
        pico: pico,
        cragId: 'falesia_olhos',
        aoAbrirUri: (uri) async {
          urisAbertas.add(uri);
          return true;
        },
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: const [AppColors.dark]),
          home: ApoiePicoPage(
            pico: pico,
            cragId: 'falesia_olhos',
            viewModel: vm,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.star_border));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.camera_alt_outlined));
      await tester.pumpAndSettle();

      expect(urisAbertas.length, equals(2));

      // Reconfigura widget em didUpdateWidget (próprio -> muda pico -> muda apenas croqui -> desmontagem)
      final picoEstavel = Pico()..nome = 'Outro1';
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: const [AppColors.dark]),
          home: ApoiePicoPage(
            pico: picoEstavel,
            cragId: 'o1',
            croqui: Croqui(id: 'o1'),
          ),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: const [AppColors.dark]),
          home: ApoiePicoPage(
            pico: picoEstavel,
            cragId: 'o1',
            croqui: Croqui(id: 'o1_v2'),
          ),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: const [AppColors.dark]),
          home: ApoiePicoPage(pico: Pico()..nome = 'Outro2', cragId: 'o2'),
        ),
      );
      expect(find.text('Outro2'), findsOneWidget);
      await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
      expect(vm.descartado, isFalse);
    });
  });
}
