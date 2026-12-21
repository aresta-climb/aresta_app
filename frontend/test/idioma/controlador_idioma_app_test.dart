// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:frontend/i18n/generated/strings.g.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';

void main() {
  tearDown(() {
    ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
  });

  group('ControladorIdiomaApp (Detecção Cold Start, Slang e Datas)', () {
    test(
      'carregarDoDisco prioriza preferência salva, depois locale do SO suportado e fallback global en',
      () async {
        // 1. Sem preferência salva + SO japonês -> ja
        SharedPreferences.setMockInitialValues({});
        final prefsVazio = await SharedPreferences.getInstance();
        final ctrlJa = ControladorIdiomaApp.criarIsolado();
        await ctrlJa.carregarDoDisco(
          prefsInjetado: prefsVazio,
          localeSistemaInjetado: const Locale('ja', 'JP'),
        );
        expect(ctrlJa.idiomaAtual, IdiomaApp.japones);

        // 2. Sem preferência salva + SO coreano (não suportado) -> fallback en
        final ctrlEn = ControladorIdiomaApp.criarIsolado();
        await ctrlEn.carregarDoDisco(
          prefsInjetado: prefsVazio,
          localeSistemaInjetado: const Locale('ko', 'KR'),
        );
        expect(ctrlEn.idiomaAtual, IdiomaApp.ingles);

        // 3. Preferência salva prevalece sobre SO
        SharedPreferences.setMockInitialValues({
          ControladorIdiomaApp.chavePreferenciaIdioma: 'ar',
        });
        final prefsAr = await SharedPreferences.getInstance();
        final ctrlAr = ControladorIdiomaApp.criarIsolado();
        await ctrlAr.carregarDoDisco(
          prefsInjetado: prefsAr,
          localeSistemaInjetado: const Locale('pt', 'BR'),
        );
        expect(ctrlAr.idiomaAtual, IdiomaApp.arabe);

        // 4. Sem injeção explícita usa SharedPreferences.getInstance() e PlatformDispatcher
        SharedPreferences.setMockInitialValues({
          ControladorIdiomaApp.chavePreferenciaIdioma: 'ja',
        });
        final ctrlPadrao = ControladorIdiomaApp.criarIsolado();
        await ctrlPadrao.carregarDoDisco();
        expect(ctrlPadrao.idiomaAtual, IdiomaApp.japones);

        // 5. Plural cardinal em pt cobre 0, 1 e 2+
        ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
        expect(t.comum.aplicarResultados(n: 0), contains('0'));
        expect(t.comum.aplicarResultados(n: 1), contains('1'));
        expect(t.comum.aplicarResultados(n: 3), contains('3'));
      },
    );

    test(
      'definirIdioma sincroniza LocaleSettings global do slang e persiste em SharedPreferences',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();

        await ControladorIdiomaApp.instancia.definirIdioma(
          IdiomaApp.arabe,
          prefsInjetado: prefs,
        );

        expect(ControladorIdiomaApp.instancia.idiomaAtual, IdiomaApp.arabe);
        expect(LocaleSettings.currentLocale, AppLocale.ar);
        expect(
          prefs.getString(ControladorIdiomaApp.chavePreferenciaIdioma),
          'ar',
        );

        // Valida as 6 categorias plurais CLDR do Árabe no slang compilado
        final p0 = t.comum.atualizadoHaDias(n: 0);
        final p1 = t.comum.atualizadoHaDias(n: 1);
        final p2 = t.comum.atualizadoHaDias(n: 2);
        final p3 = t.comum.atualizadoHaDias(n: 3);
        final p11 = t.comum.atualizadoHaDias(n: 11);
        final p100 = t.comum.atualizadoHaDias(n: 100);
        expect({p0, p1, p2, p3, p11, p100}.length, greaterThanOrEqualTo(5));
        expect(p3, contains('3'));
        expect(p11, contains('11'));
        expect(p100, contains('100'));

        ControladorIdiomaApp.instancia.definirIdiomaEmMemoria(IdiomaApp.frances);
        expect(LocaleSettings.currentLocale, AppLocale.fr);
      },
    );

    test('formatarDataExtensoLegal formata datas ISO via DateFormat.yMMMMd em todos os scripts', () async {
      await ControladorIdiomaApp.garantirFormatacaoDatasInicializada();

      expect(
        ControladorIdiomaApp.formatarDataExtensoLegal(
          '2026-10-25',
          idioma: IdiomaApp.portugues,
        ),
        contains('2026'),
      );
      expect(
        ControladorIdiomaApp.formatarDataExtensoLegal(
          '2026-10-25',
          idioma: IdiomaApp.ingles,
        ),
        contains('October 25, 2026'),
      );
      expect(
        ControladorIdiomaApp.formatarDataExtensoLegal(
          '2026-10-25',
          idioma: IdiomaApp.japones,
        ),
        contains('2026年10月25日'),
      );
      expect(
        ControladorIdiomaApp.formatarDataExtensoLegal(
          '2026-10-25',
          idioma: IdiomaApp.arabe,
        ),
        contains('2026'),
      );
      expect(
        ControladorIdiomaApp.formatarDataExtensoLegal('invalida'),
        'invalida',
      );
    });

    testWidgets('context.textos e context.idiomaApp reagem a TranslationProvider e funcionam isoladamente', (tester) async {
      late String tituloIsolado;
      late IdiomaApp idiomaIsolado;

      // 1. Sem TranslationProvider (widget isolado)
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              tituloIsolado = context.textos.navegacao.inicio;
              idiomaIsolado = context.idiomaApp;
              return Text(tituloIsolado);
            },
          ),
        ),
      );
      expect(tituloIsolado, 'INÍCIO');
      expect(idiomaIsolado, IdiomaApp.portugues);

      // 2. Com TranslationProvider reativo
      await tester.pumpWidget(
        TranslationProvider(
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                return Text(
                  '${context.idiomaApp.siglaIso}:${context.textos.navegacao.inicio}',
                );
              },
            ),
          ),
        ),
      );
      expect(find.text('PT:INÍCIO'), findsOneWidget);

      ControladorIdiomaApp.instancia.definirIdiomaEmMemoria(IdiomaApp.ingles);
      await tester.pump();
      expect(find.text('EN:HOME'), findsOneWidget);
    });
  });
}
