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
      'carregarDoDisco prioriza preferência salva (BCP 47 ou legada), depois lista completa de locales do SO e fallback global en',
      () async {
        // 1. Sem preferência salva + lista SO com idioma não suportado seguido de japonês -> ja
        SharedPreferences.setMockInitialValues({});
        final prefsVazio = await SharedPreferences.getInstance();
        final ctrlJa = ControladorIdiomaApp.criarIsolado();
        await ctrlJa.carregarDoDisco(
          prefsInjetado: prefsVazio,
          localesSistemaInjetados: const [Locale('ko', 'KR'), Locale('ja', 'JP')],
        );
        expect(ctrlJa.idiomaAtual, IdiomaApp.japones);

        // 2. Sem preferência salva + lista SO com pt-PT -> negociação hierárquica resolve pt-BR
        final ctrlPtPt = ControladorIdiomaApp.criarIsolado();
        await ctrlPtPt.carregarDoDisco(
          prefsInjetado: prefsVazio,
          localesSistemaInjetados: const [Locale('pt', 'PT')],
        );
        expect(ctrlPtPt.idiomaAtual, IdiomaApp.portugues);

        // 3. Sem preferência salva + apenas idiomas não suportados -> fallback en
        final ctrlEn = ControladorIdiomaApp.criarIsolado();
        await ctrlEn.carregarDoDisco(
          prefsInjetado: prefsVazio,
          localesSistemaInjetados: const [Locale('ko', 'KR'), Locale('ru', 'RU')],
        );
        expect(ctrlEn.idiomaAtual, IdiomaApp.ingles);

        // 4. Preferência salva prevalece sobre SO (incluindo código legado 'pt')
        SharedPreferences.setMockInitialValues({
          ControladorIdiomaApp.chavePreferenciaIdioma: 'pt',
        });
        final prefsLegadoPt = await SharedPreferences.getInstance();
        final ctrlLegado = ControladorIdiomaApp.criarIsolado();
        await ctrlLegado.carregarDoDisco(
          prefsInjetado: prefsLegadoPt,
          localesSistemaInjetados: const [Locale('en', 'US')],
        );
        expect(ctrlLegado.idiomaAtual, IdiomaApp.portugues);

        SharedPreferences.setMockInitialValues({
          ControladorIdiomaApp.chavePreferenciaIdioma: 'ar',
        });
        final prefsAr = await SharedPreferences.getInstance();
        final ctrlAr = ControladorIdiomaApp.criarIsolado();
        await ctrlAr.carregarDoDisco(
          prefsInjetado: prefsAr,
          localesSistemaInjetados: const [Locale('pt', 'BR')],
        );
        expect(ctrlAr.idiomaAtual, IdiomaApp.arabe);

        // 5. Sem injeção explícita usa SharedPreferences.getInstance() e PlatformDispatcher
        SharedPreferences.setMockInitialValues({
          ControladorIdiomaApp.chavePreferenciaIdioma: 'ja',
        });
        final ctrlPadrao = ControladorIdiomaApp.criarIsolado();
        await ctrlPadrao.carregarDoDisco();
        expect(ctrlPadrao.idiomaAtual, IdiomaApp.japones);

        // 6. Plural cardinal em pt-BR cobre 0, 1 (singular) e 2+ (plural)
        ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
        expect(LocaleSettings.currentLocale, AppLocale.ptBr);
        expect(t.comum.aplicarResultados(n: 0), equals('Aplicar (0 resultados)'));
        expect(t.comum.aplicarResultados(n: 1), equals('Aplicar (1 resultado)'));
        expect(t.comum.aplicarResultados(n: 3), equals('Aplicar (3 resultados)'));
      },
    );

    test(
      'definirIdioma sincroniza LocaleSettings global do slang e persiste tag BCP 47 em SharedPreferences',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();

        await ControladorIdiomaApp.instancia.definirIdioma(
          IdiomaApp.portugues,
          prefsInjetado: prefs,
        );
        expect(
          prefs.getString(ControladorIdiomaApp.chavePreferenciaIdioma),
          'pt-BR',
        );
        expect(LocaleSettings.currentLocale, AppLocale.ptBr);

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

    test(
      'sincronizarComLocalesSistema atualiza o idioma em O(1) quando sem preferência manual e preserva escolha explícita salva',
      () async {
        // 1. Sem preferência salva no disco -> adota mudanças de locale do SO (Android 13+ per-app language)
        SharedPreferences.setMockInitialValues({});
        final prefsVazio = await SharedPreferences.getInstance();
        final ctrlSemPreferencia = ControladorIdiomaApp.criarIsolado();
        await ctrlSemPreferencia.carregarDoDisco(
          prefsInjetado: prefsVazio,
          localesSistemaInjetados: const [Locale('en', 'US')],
        );
        expect(ctrlSemPreferencia.idiomaAtual, IdiomaApp.ingles);

        ctrlSemPreferencia.sincronizarComLocalesSistema(
          const [Locale('it', 'IT')],
        );
        expect(ctrlSemPreferencia.idiomaAtual, IdiomaApp.italiano);

        ctrlSemPreferencia.sincronizarComLocalesSistema(
          const [Locale('ar', 'SA')],
        );
        expect(ctrlSemPreferencia.idiomaAtual, IdiomaApp.arabe);

        // Lista nula ou sem idioma suportado cai no fallback global en
        ctrlSemPreferencia.sincronizarComLocalesSistema(null);
        expect(ctrlSemPreferencia.idiomaAtual, IdiomaApp.ingles);

        // 2. Com preferência explícita carregada do disco -> ignora mudanças do SO
        SharedPreferences.setMockInitialValues({
          ControladorIdiomaApp.chavePreferenciaIdioma: 'fr',
        });
        final prefsComPreferencia = await SharedPreferences.getInstance();
        final ctrlComPreferencia = ControladorIdiomaApp.criarIsolado();
        await ctrlComPreferencia.carregarDoDisco(
          prefsInjetado: prefsComPreferencia,
          localesSistemaInjetados: const [Locale('en', 'US')],
        );
        expect(ctrlComPreferencia.idiomaAtual, IdiomaApp.frances);

        ctrlComPreferencia.sincronizarComLocalesSistema(
          const [Locale('ja', 'JP')],
        );
        expect(ctrlComPreferencia.idiomaAtual, IdiomaApp.frances);

        // 3. Após definirIdioma explícito em runtime -> também preserva escolha manual
        await ctrlSemPreferencia.definirIdioma(
          IdiomaApp.holandes,
          prefsInjetado: prefsVazio,
        );
        ctrlSemPreferencia.sincronizarComLocalesSistema(
          const [Locale('de', 'DE')],
        );
        expect(ctrlSemPreferencia.idiomaAtual, IdiomaApp.holandes);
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

    test('expõe nos 9 idiomas os cabeçalhos das 2 seções do Perfil e o convite de login (PMA-0014)', () {
      for (final idioma in IdiomaApp.values) {
        ControladorIdiomaApp.instancia.definirIdiomaEmMemoria(idioma);
        expect(t.perfil.secaoContaEscaladas.trim(), isNotEmpty);
        expect(t.perfil.secaoAplicativoComunidade.trim(), isNotEmpty);
        expect(t.perfil.conviteLoginSubtitulo.trim(), isNotEmpty);
      }
    });
  });
}
