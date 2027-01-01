// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:feedback/feedback.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/openapi/generated/dart/idiomas_oficiais.dart';
import 'package:frontend/idioma/catalogo_idiomas_app.dart';
import 'package:frontend/idioma/delegado_localizacao_feedback.dart';

void main() {
  group('DelegadoLocalizacaoFeedback (9 idiomas oficiais via slang O(1))', () {
    test(
      'cobre todos os 9 idiomas de catalogoIdiomasOficiaisAresta com traduções nativas incluindo it e nl e fallback en',
      () async {
        const delegado = DelegadoLocalizacaoFeedback.instancia;
        expect(delegado.shouldReload(delegado), isFalse);

        final locEn = await delegado.load(const Locale('en'));
        for (final meta in catalogoIdiomasOficiaisAresta) {
          final idioma = IdiomaApp.tentarDeCodigoIso(meta.codigoBcp47)!;
          expect(delegado.isSupported(idioma.locale), isTrue);

          final futuro = delegado.load(idioma.locale);
          expect(futuro, isA<SynchronousFuture<FeedbackLocalizations>>());
          final loc = await futuro;

          final esperado = idioma.appLocale.translations.feedback;
          expect(loc.submitButtonText, equals(esperado.enviarBtn));
          expect(loc.feedbackDescriptionText, equals(esperado.perguntaTipo));
          expect(loc.navigate, equals(esperado.navegar));
          expect(loc.draw, equals(esperado.desenhar));
          expect(loc.submitButtonText.trim(), isNotEmpty);
          expect(loc.feedbackDescriptionText.trim(), isNotEmpty);
          expect(loc.navigate.trim(), isNotEmpty);
          expect(loc.draw.trim(), isNotEmpty);
        }

        // Italiano e Holandês possuem rótulos próprios distintos do inglês
        final locIt = await delegado.load(const Locale('it', 'IT'));
        expect(locIt.navigate, equals('Naviga'));
        expect(locIt.draw, equals('Disegna'));
        expect(locIt.navigate, isNot(equals(locEn.navigate)));
        expect(locIt.draw, isNot(equals(locEn.draw)));

        final locNl = await delegado.load(const Locale('nl', 'NL'));
        expect(locNl.navigate, equals('Navigeren'));
        expect(locNl.draw, equals('Tekenen'));
        expect(locNl.navigate, isNot(equals(locEn.navigate)));
        expect(locNl.draw, isNot(equals(locEn.draw)));

        // Locale desconhecido faz fallback explícito para inglês (en)
        final locDesconhecido = await delegado.load(const Locale('ko', 'KR'));
        expect(locDesconhecido.navigate, equals(locEn.navigate));
        expect(locDesconhecido.draw, equals(locEn.draw));
        expect(locDesconhecido.submitButtonText, equals(locEn.submitButtonText));
      },
    );

    testWidgets(
      'renderiza overlay real do BetterFeedback em it, nl e ar (RTL) exibindo rótulos nativos em navigate_button e draw_button',
      (tester) async {
        for (final caso in const <(IdiomaApp, String, String, TextDirection)>[
          (IdiomaApp.italiano, 'Naviga', 'Disegna', TextDirection.ltr),
          (IdiomaApp.holandes, 'Navigeren', 'Tekenen', TextDirection.ltr),
          (IdiomaApp.arabe, 'تصفّح', 'رسم', TextDirection.rtl),
        ]) {
          final (idioma, textoNavegar, textoDesenhar, direcaoEsperada) = caso;

          await tester.pumpWidget(
            BetterFeedback(
              key: ValueKey<String>('fb_${idioma.codigoBcp47}'),
              localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
                DelegadoLocalizacaoFeedback.instancia,
              ],
              localeOverride: idioma.locale,
              child: MaterialApp(
                locale: idioma.locale,
                supportedLocales: IdiomaApp.values
                    .map((i) => i.locale)
                    .toList(growable: false),
                localizationsDelegates: GlobalMaterialLocalizations.delegates,
                home: Builder(
                  builder: (ctx) => Scaffold(
                    body: ElevatedButton(
                      key: const Key('btn_abrir_feedback_teste'),
                      onPressed: () => BetterFeedback.of(ctx).show((_) {}),
                      child: const Text('Abrir'),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          await tester.tap(find.byKey(const Key('btn_abrir_feedback_teste')));
          await tester.pumpAndSettle();

          final btnNavegar = find.byKey(const Key('navigate_button'));
          final btnDesenhar = find.byKey(const Key('draw_button'));
          expect(btnNavegar, findsOneWidget);
          expect(btnDesenhar, findsOneWidget);
          expect(
            find.descendant(of: btnNavegar, matching: find.text(textoNavegar)),
            findsOneWidget,
          );
          expect(
            find.descendant(of: btnDesenhar, matching: find.text(textoDesenhar)),
            findsOneWidget,
          );
          expect(
            Directionality.of(tester.element(btnNavegar)),
            equals(direcaoEsperada),
          );
        }
      },
    );
  });
}
