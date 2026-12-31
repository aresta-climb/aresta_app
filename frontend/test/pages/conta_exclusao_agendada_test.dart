// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/i18n/generated/strings.g.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/pages/conta_exclusao_agendada.dart';
import 'package:frontend/services/autenticacao/servico_autenticacao.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../fakes/backend_auth_http_fake.dart';
import '../fakes/fabrica_servicos_reais_teste.dart';

void main() {
  final dataUtc = DateTime.utc(2026, 12, 31, 4, 15);

  setUpAll(() async {
    await ControladorIdiomaApp.garantirFormatacaoDatasInicializada();
  });

  tearDown(() {
    ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
  });

  Future<({ServicoAutenticacaoLocal servico, BackendAuthHttpFake backend})>
  criarAuthEmCarencia({Completer<void>? bloqueadorCancelar}) async {
    SharedPreferences.setMockInitialValues({});
    final backend = BackendAuthHttpFake(exclusaoAgendadaEm: dataUtc)
      ..bloqueadorCancelarExclusao = bloqueadorCancelar;
    final auth = await criarAutenticacaoRealTeste(backend: backend);
    await auth.servico.entrarComGoogle();
    return (servico: auth.servico, backend: auth.backend);
  }

  Widget montar({
    required ServicoAutenticacao servico,
    IdiomaApp idioma = IdiomaApp.portugues,
    double escalaFonte = 1.0,
  }) {
    ControladorIdiomaApp.instancia.definirIdiomaEmMemoria(idioma);
    return TranslationProvider(
      child: MaterialApp(
        locale: idioma.locale,
        supportedLocales: AppLocaleUtils.supportedLocales,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(escalaFonte),
          ),
          child: child!,
        ),
        home: PaginaContaExclusaoAgendada(servicoAutenticacao: servico),
      ),
    );
  }

  testWidgets('exibe data formatada com fraseamento "a partir de"', (
    tester,
  ) async {
    final auth = await criarAuthEmCarencia();

    await tester.pumpWidget(montar(servico: auth.servico));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('pagina_conta_exclusao_agendada')),
      findsOneWidget,
    );
    expect(find.textContaining('a partir de'), findsOneWidget);
  });

  testWidgets('exibe banner inline de erro quando o cancelamento falha', (
    tester,
  ) async {
    final auth = await criarAuthEmCarencia();
    auth.backend.erroAoCancelarExclusaoConta = const SocketException(
      'Sem conexão para cancelar.',
    );

    await tester.pumpWidget(montar(servico: auth.servico));
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.byKey(const Key('btn_cancelar_exclusao_agendada')),
    );
    await tester.tap(find.byKey(const Key('btn_cancelar_exclusao_agendada')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('banner_erro_carencia_exclusao')),
      findsOneWidget,
    );
    expect(find.textContaining('conexão'), findsOneWidget);
  });

  testWidgets(
    'desabilita botão cancelar e mantém sair ativo quando servidor retorna PT404',
    (tester) async {
      final auth = await criarAuthEmCarencia();
      auth.backend.simularContaJaPurgada = true;

      await tester.pumpWidget(montar(servico: auth.servico));
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const Key('btn_cancelar_exclusao_agendada')),
      );
      await tester.tap(find.byKey(const Key('btn_cancelar_exclusao_agendada')));
      await tester.pumpAndSettle();

      final btnCancelar = tester.widget<ElevatedButton>(
        find.byKey(const Key('btn_cancelar_exclusao_agendada')),
      );
      final btnSair = tester.widget<OutlinedButton>(
        find.byKey(const Key('btn_sair_conta_exclusao_agendada')),
      );
      expect(btnCancelar.onPressed, isNull);
      expect(btnSair.onPressed, isNotNull);
    },
  );

  testWidgets('cancela exclusão ao tocar no botão principal', (tester) async {
    final auth = await criarAuthEmCarencia();

    await tester.pumpWidget(montar(servico: auth.servico));
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.byKey(const Key('btn_cancelar_exclusao_agendada')),
    );
    await tester.tap(find.byKey(const Key('btn_cancelar_exclusao_agendada')));
    await tester.pumpAndSettle();

    expect(auth.backend.totalExclusoesCanceladas, 1);
  });

  testWidgets('encerra sessão local ao tocar no botão Sair da conta', (
    tester,
  ) async {
    final auth = await criarAuthEmCarencia();

    await tester.pumpWidget(montar(servico: auth.servico));
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.byKey(const Key('btn_sair_conta_exclusao_agendada')),
    );
    await tester.tap(find.byKey(const Key('btn_sair_conta_exclusao_agendada')));
    await tester.pumpAndSettle();

    expect(auth.servico.estaAutenticado, isFalse);
  });

  testWidgets(
    'exibe indicador de carregamento durante cancelamento e permite sair enquanto aguarda',
    (tester) async {
      final completador = Completer<void>();
      final auth = await criarAuthEmCarencia(bloqueadorCancelar: completador);

      await tester.pumpWidget(montar(servico: auth.servico));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('btn_cancelar_exclusao_agendada')));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const Key('btn_sair_conta_exclusao_agendada')),
      );
      await tester.tap(
        find.byKey(const Key('btn_sair_conta_exclusao_agendada')),
      );
      await tester.pump();
      expect(auth.servico.estaAutenticado, isFalse);

      completador.complete();
      await tester.pumpAndSettle();
      expect(find.byType(CircularProgressIndicator), findsNothing);
    },
  );

  testWidgets(
    'não causa overflow em tela 320x568 com fonte 1.5x em português, alemão e árabe (RTL)',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final auth = await criarAuthEmCarencia();
      for (final idioma in const [
        IdiomaApp.portugues,
        IdiomaApp.alemao,
        IdiomaApp.arabe,
      ]) {
        await tester.pumpWidget(
          montar(servico: auth.servico, idioma: idioma, escalaFonte: 1.5),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          find.byKey(const Key('pagina_conta_exclusao_agendada')),
          findsOneWidget,
        );
      }
    },
  );

  testWidgets('exibe botão de feedback no topo da tela de exclusão agendada', (
    tester,
  ) async {
    final auth = await criarAuthEmCarencia();

    await tester.pumpWidget(montar(servico: auth.servico));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
  });
}
