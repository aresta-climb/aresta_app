// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/i18n/generated/strings.g.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/pages/conta_exclusao_agendada.dart';
import 'package:frontend/services/autenticacao/servico_autenticacao.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/autenticacao/servico_autenticacao_fake.dart';

void main() {
  final dataUtc = DateTime.utc(2026, 12, 31, 4, 15);

  setUpAll(() async {
    await ControladorIdiomaApp.garantirFormatacaoDatasInicializada();
  });

  tearDown(() {
    ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
  });

  Future<ServicoAutenticacaoFake> criarAuthEmCarencia() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repo = RepositorioCadernetaLocal(preferencias: prefs);
    await repo.inicializar();
    final authFake = ServicoAutenticacaoFake(
      repositorio: repo,
      exclusaoAgendadaEmSimulada: dataUtc,
    );
    await authFake.entrarComGoogle();
    return authFake;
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
    final authFake = await criarAuthEmCarencia();

    await tester.pumpWidget(montar(servico: authFake));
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
    final authFake = await criarAuthEmCarencia();
    authFake.erroAoCancelarExclusaoConta = const ExcecaoAutenticacao(
      'Sem conexão para cancelar.',
      ehErroUsuario: true,
    );

    await tester.pumpWidget(montar(servico: authFake));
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
    expect(find.text('Sem conexão para cancelar.'), findsOneWidget);
  });

  testWidgets(
    'desabilita botão cancelar e mantém sair ativo quando servidor retorna PT404',
    (tester) async {
      final authFake = await criarAuthEmCarencia();
      authFake.erroAoCancelarExclusaoConta = const ExcecaoAutenticacao(
        'Conta já excluída definitivamente.',
        codigoStatusHttp: 404,
        codigoErroServidor: 'PT404',
        ehErroUsuario: true,
      );

      await tester.pumpWidget(montar(servico: authFake));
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
    final authFake = await criarAuthEmCarencia();

    await tester.pumpWidget(montar(servico: authFake));
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.byKey(const Key('btn_cancelar_exclusao_agendada')),
    );
    await tester.tap(find.byKey(const Key('btn_cancelar_exclusao_agendada')));
    await tester.pumpAndSettle();

    expect(authFake.totalExclusoesCanceladas, 1);
  });

  testWidgets('encerra sessão local ao tocar no botão Sair da conta', (
    tester,
  ) async {
    final authFake = await criarAuthEmCarencia();

    await tester.pumpWidget(montar(servico: authFake));
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.byKey(const Key('btn_sair_conta_exclusao_agendada')),
    );
    await tester.tap(find.byKey(const Key('btn_sair_conta_exclusao_agendada')));
    await tester.pumpAndSettle();

    expect(authFake.estaAutenticado, isFalse);
  });

  testWidgets(
    'exibe indicador de carregamento durante cancelamento e permite sair enquanto aguarda',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = RepositorioCadernetaLocal(preferencias: prefs);
      await repo.inicializar();
      final completador = Completer<void>();
      final authFake = _AuthLentoCancelarFake(
        repositorio: repo,
        exclusaoAgendadaEmSimulada: dataUtc,
        completadorCancelar: completador,
      );
      await authFake.entrarComGoogle();

      await tester.pumpWidget(montar(servico: authFake));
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
      expect(authFake.estaAutenticado, isFalse);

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

      final authFake = await criarAuthEmCarencia();
      for (final idioma in const [
        IdiomaApp.portugues,
        IdiomaApp.alemao,
        IdiomaApp.arabe,
      ]) {
        await tester.pumpWidget(
          montar(servico: authFake, idioma: idioma, escalaFonte: 1.5),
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
}

class _AuthLentoCancelarFake extends ServicoAutenticacaoFake {
  final Completer<void> completadorCancelar;

  _AuthLentoCancelarFake({
    required super.repositorio,
    required super.exclusaoAgendadaEmSimulada,
    required this.completadorCancelar,
  });

  @override
  Future<void> cancelarExclusaoConta() async {
    await completadorCancelar.future;
    await super.cancelarExclusaoConta();
  }
}
