// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:frontend/constants/legal_version.g.dart';
import 'package:frontend/i18n/generated/strings.g.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/pages/termos_de_uso.dart';
import 'package:frontend/services/smoke_ci/etapas_conta_e_catalogo_smoke.dart';
import 'package:frontend/services/smoke_ci/piloto_arvore_ui_smoke.dart';
import 'package:frontend/theme/temas.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'accepted_legal_version': kLegalVersion > 1 ? kLegalVersion - 1 : 0,
    });
    await ControladorIdiomaApp.garantirFormatacaoDatasInicializada();
    ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
  });

  tearDown(() {
    ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
  });

  testWidgets(
    'aceitarTermosLegaisSeMontados registra versão legal em modo headless quando TermsOfUsePage não está montada',
    (WidgetTester tester) async {
      final prefs = await SharedPreferences.getInstance();
      final etapas = <String>[];
      await tester.runAsync(() async {
        await EtapasContaECatalogoSmoke.aceitarTermosLegaisSeMontados(
          pilotoUi: PilotoArvoreUiSmoke(),
          prefs: prefs,
          etapas: etapas,
        );
      });

      expect(prefs.getInt('accepted_legal_version'), equals(kLegalVersion));
      expect(prefs.getString('accepted_legal_timestamp'), isNotEmpty);
      expect(etapas, isEmpty);
    },
  );

  testWidgets(
    'aceitarTermosLegaisSeMontados alterna idioma e aceita TermsOfUsePage pela UI real',
    (WidgetTester tester) async {
      final prefs = await SharedPreferences.getInstance();
      final etapas = <String>[];
      final aceito = ValueNotifier<bool>(false);
      addTearDown(aceito.dispose);

      await tester.pumpWidget(
        TranslationProvider(
          child: ValueListenableBuilder<IdiomaApp>(
            valueListenable: ControladorIdiomaApp.instancia.notificadorIdioma,
            builder: (context, idioma, _) => MaterialApp(
              locale: idioma.locale,
              supportedLocales: AppLocaleUtils.supportedLocales,
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              themeMode: ThemeMode.dark,
              darkTheme: construirTemaEscuro(),
              home: ValueListenableBuilder<bool>(
                valueListenable: aceito,
                builder: (context, foiAceito, _) {
                  if (!foiAceito) {
                    return TermsOfUsePage(
                      isUpdatingTerms: true,
                      onAccepted: () async {
                        await prefs.setInt(
                          'accepted_legal_version',
                          kLegalVersion,
                        );
                        aceito.value = true;
                      },
                    );
                  }
                  return const Scaffold(
                    body: SizedBox(
                      key: Key('btn_nav_perfil'),
                      width: 24,
                      height: 24,
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      await tester.runAsync(() async {
        await EtapasContaECatalogoSmoke.aceitarTermosLegaisSeMontados(
          pilotoUi: PilotoArvoreUiSmoke(),
          prefs: prefs,
          etapas: etapas,
        );
      });

      expect(prefs.getInt('accepted_legal_version'), equals(kLegalVersion));
      expect(ControladorIdiomaApp.instancia.idiomaAtual, IdiomaApp.portugues);
      expect(etapas, contains('termos_legais_aceitos_ui'));
    },
  );
}
