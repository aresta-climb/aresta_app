// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/i18n/generated/strings.g.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/widgets/perfil/modal_dados_privacidade.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Widget envolverComTema(Widget filho) {
    return MaterialApp(
      theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
      home: Scaffold(body: filho),
    );
  }

  group('ModalDadosPrivacidade', () {
    testWidgets(
      'mantém cabeçalho fixo fora do scroll com botão fechar >= 48x48 no iOS, copia ID público e oculta exclusão quando deslogado',
      (tester) async {
        var copiou = false;

        await tester.pumpWidget(
          envolverComTema(
            Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  exibirModalDadosPrivacidade(
                    context,
                    autorIdPublico: 'abc123xyz78901',
                    aoCopiarId: () => copiou = true,
                  );
                },
                child: const Text('Abrir Privacidade'),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Abrir Privacidade'));
        await tester.pumpAndSettle();

        expect(find.text('Dados e Privacidade'), findsOneWidget);
        expect(find.text('abc123xyz78901'), findsOneWidget);
        expect(find.byKey(const Key('btn_abrir_exclusao_conta')), findsNothing);

        final btnFechar = find.byKey(
          const Key('btn_fechar_modal_dados_privacidade'),
        );
        expect(btnFechar, findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(SingleChildScrollView),
            matching: btnFechar,
          ),
          findsNothing,
        );
        final tam = tester.getSize(btnFechar);
        expect(tam.width, greaterThanOrEqualTo(48.0));
        expect(tam.height, greaterThanOrEqualTo(48.0));

        // Fechar pelo botão explícito encerra o modal sem acionar aoCopiarId
        await tester.tap(btnFechar);
        await tester.pumpAndSettle();
        expect(copiou, isFalse);
        expect(find.text('Dados e Privacidade'), findsNothing);

        // Reabre e copia o ID público
        await tester.tap(find.text('Abrir Privacidade'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('btn_copiar_id_privacidade')));
        await tester.pumpAndSettle();
        expect(copiou, isTrue);
        expect(find.text('Dados e Privacidade'), findsNothing);
      },
    );

    testWidgets(
      'exibe opção discreta de excluir conta quando autenticado sem overflow em 320x568 com escala 1.5x',
      (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        var solicitouExclusao = false;

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(1.5)),
              child: child!,
            ),
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () {
                    exibirModalDadosPrivacidade(
                      context,
                      autorIdPublico: 'abc123xyz78901',
                      aoCopiarId: () {},
                      aoSolicitarExclusaoConta: () => solicitouExclusao = true,
                    );
                  },
                  child: const Text('Abrir'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Abrir'));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text(t.perfil.privacidadeCorpo), findsOneWidget);
        expect(find.text(t.perfil.privacidadeZonaPerigo), findsNothing);

        final btnExcluir = find.byKey(const Key('btn_abrir_exclusao_conta'));
        expect(btnExcluir, findsOneWidget);
        await tester.ensureVisible(btnExcluir);
        await tester.tap(btnExcluir);
        await tester.pumpAndSettle();

        expect(solicitouExclusao, isTrue);
        expect(find.text('Dados e Privacidade'), findsNothing);
      },
    );
  });
}
