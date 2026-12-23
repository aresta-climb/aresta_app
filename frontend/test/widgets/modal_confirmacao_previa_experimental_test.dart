// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/i18n/generated/strings.g.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/widgets/modal_confirmacao_previa_experimental.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ModalConfirmacaoPreviaExperimental.resetarParaTestes();
    ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
  });

  tearDown(() {
    ModalConfirmacaoPreviaExperimental.resetarParaTestes();
    ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
  });

  testWidgets(
    'ModalConfirmacaoPreviaExperimental exibe identificador alvo, retorna true ao confirmar e false ao cancelar',
    (WidgetTester tester) async {
      bool? resultadoConfirmacao;
      bool? resultadoDuplicado;

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: Scaffold(
            body: Builder(
              builder: (context) => Column(
                children: [
                  ElevatedButton(
                    key: const Key('abrir_confirmacao'),
                    onPressed: () async {
                      final f1 = ModalConfirmacaoPreviaExperimental.confirmar(
                        context,
                        identificadorAlvo: 'K9X2-P83A',
                      );
                      final f2 = ModalConfirmacaoPreviaExperimental.confirmar(
                        context,
                        identificadorAlvo: 'DUPLICADO',
                      );
                      resultadoDuplicado = await f2;
                      resultadoConfirmacao = await f1;
                    },
                    child: const Text('Abrir'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      // 1. Confirmação aceita (e bloqueio de abertura duplicada concorrente)
      await tester.tap(find.byKey(const Key('abrir_confirmacao')));
      await tester.pumpAndSettle();

      expect(find.textContaining('K9X2-P83A'), findsOneWidget);
      expect(resultadoDuplicado, isFalse);

      await tester.tap(
        find.byKey(const Key('btn_confirmar_previa_experimental')),
      );
      await tester.pumpAndSettle();
      expect(resultadoConfirmacao, isTrue);

      // 2. Confirmação recusada
      resultadoConfirmacao = null;
      await tester.tap(find.byKey(const Key('abrir_confirmacao')));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const Key('btn_cancelar_previa_experimental')),
      );
      await tester.pumpAndSettle();
      expect(resultadoConfirmacao, isFalse);
    },
  );

  testWidgets(
    'ModalConfirmacaoPreviaExperimental formata rótulo amigável para códigos de prévia e URLs de servidor nos 5 idiomas',
    (WidgetTester tester) async {
      expect(
        ModalConfirmacaoPreviaExperimental.extrairIdentificadorLegivel(
          'k9x2p83a',
        ),
        equals('K9X2-P83A'),
      );
      expect(
        ModalConfirmacaoPreviaExperimental.extrairIdentificadorLegivel(
          'https://previa.arestaclimb.com/pr00-0042',
        ),
        equals('PR00-0042'),
      );
      expect(
        ModalConfirmacaoPreviaExperimental.extrairIdentificadorLegivel(
          'aresta://previa/k9x2-p83a',
        ),
        equals('K9X2-P83A'),
      );
      expect(
        ModalConfirmacaoPreviaExperimental.extrairIdentificadorLegivel(
          ':::alvo-sem-uri:::',
        ),
        equals(':::alvo-sem-uri:::'),
      );
      expect(
        ModalConfirmacaoPreviaExperimental.extrairIdentificadorLegivel(
          'http://192.168.1.45:8156/',
        ),
        equals('192.168.1.45:8156'),
      );
      expect(
        ModalConfirmacaoPreviaExperimental.extrairIdentificadorLegivel('   '),
        equals(''),
      );

      for (final idioma in IdiomaApp.values) {
        await ControladorIdiomaApp.instancia.definirIdioma(idioma);
        await tester.pumpWidget(
          TranslationProvider(
            child: MaterialApp(
              locale: idioma.locale,
              theme: ThemeData.dark().copyWith(
                extensions: const [AppColors.dark],
              ),
              home: const Scaffold(
                body: ModalConfirmacaoPreviaExperimental(
                  identificadorAlvo: '192.168.0.10:8000',
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('192.168.0.10:8000'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    },
  );
}
