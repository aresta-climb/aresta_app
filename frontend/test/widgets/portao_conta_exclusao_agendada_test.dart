// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/services/autenticacao/servico_autenticacao.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/widgets/portao_conta_exclusao_agendada.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../fakes/backend_auth_http_fake.dart';
import '../fakes/fabrica_servicos_reais_teste.dart';

void main() {
  setUpAll(() async {
    await ControladorIdiomaApp.garantirFormatacaoDatasInicializada();
  });

  tearDown(() {
    ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
    AppLogger.resetForTesting();
  });

  testWidgets(
    'mantém árvore filha viva sob Offstage sem dispose durante bloqueio e desbloqueio',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final auth = await criarAutenticacaoRealTeste();
      await auth.servico.entrarComGoogle();
      var filhoDescartado = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: PortaoContaExclusaoAgendada(
            servicoAutenticacao: auth.servico,
            reconciliarAutomaticamente: false,
            child: _FilhoRastreado(
              aoDescartar: () => filhoDescartado = true,
              aoPopPermitido: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('pagina_conta_exclusao_agendada')),
        findsNothing,
      );

      await auth.repositorio.salvarPerfil(
        auth.repositorio.obterPerfil().copyWith(
          exclusaoAgendadaEm: DateTime.utc(2026, 12, 31, 4, 15),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('pagina_conta_exclusao_agendada')),
        findsOneWidget,
      );
      expect(filhoDescartado, isFalse);

      await auth.servico.cancelarExclusaoConta();
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('pagina_conta_exclusao_agendada')),
        findsNothing,
      );
      expect(filhoDescartado, isFalse);
    },
  );

  testWidgets('fecha modais raiz com popUntil ao entrar em carência', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final auth = await criarAutenticacaoRealTeste();
    await auth.servico.entrarComGoogle();
    final navKey = GlobalKey<NavigatorState>();

    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navKey,
        theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
        home: PortaoContaExclusaoAgendada(
          servicoAutenticacao: auth.servico,
          navigatorKey: navKey,
          reconciliarAutomaticamente: false,
          child: const Scaffold(body: Text('App')),
        ),
      ),
    );
    await tester.pumpAndSettle();

    showDialog<void>(
      context: navKey.currentContext!,
      builder: (_) => const AlertDialog(
        key: Key('modal_raiz_teste'),
        content: Text('Modal aberto'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('modal_raiz_teste')), findsOneWidget);

    await auth.repositorio.salvarPerfil(
      auth.repositorio.obterPerfil().copyWith(
        exclusaoAgendadaEm: DateTime.utc(2026, 12, 31, 4, 15),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('modal_raiz_teste')), findsNothing);
    expect(
      find.byKey(const Key('pagina_conta_exclusao_agendada')),
      findsOneWidget,
    );
  });

  testWidgets(
    'bloqueia botão voltar do sistema enquanto portão está ativo',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final auth = await criarAutenticacaoRealTeste(
        backend: BackendAuthHttpFake(
          exclusaoAgendadaEm: DateTime.utc(2026, 12, 31, 4, 15),
        ),
      );
      await auth.servico.entrarComGoogle();
      var popFilhoDisparado = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: PortaoContaExclusaoAgendada(
            servicoAutenticacao: auth.servico,
            reconciliarAutomaticamente: false,
            child: _FilhoRastreado(
              aoDescartar: () {},
              aoPopPermitido: () => popFilhoDisparado = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.binding.handlePopRoute();
      await tester.pump();

      expect(
        find.byKey(const Key('pagina_conta_exclusao_agendada')),
        findsOneWidget,
      );
      expect(popFilhoDisparado, isFalse);
    },
  );

  testWidgets(
    'respeita intervalo mínimo entre reconciliações automáticas em AppLifecycleState.resumed',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final auth = await criarAutenticacaoRealTeste();
      await auth.servico.entrarComGoogle();
      final consultasAposLogin = auth.backend.totalConsultasPerfis;
      var relogioAtual = DateTime.utc(2026, 12, 24, 10, 0, 0);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: PortaoContaExclusaoAgendada(
            servicoAutenticacao: auth.servico,
            intervaloMinimoReconciliacaoResume: const Duration(seconds: 15),
            relogio: () => relogioAtual,
            child: const Scaffold(body: Text('App')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(auth.backend.totalConsultasPerfis, consultasAposLogin + 1);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(auth.backend.totalConsultasPerfis, consultasAposLogin + 1);

      relogioAtual = relogioAtual.add(const Duration(seconds: 16));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(auth.backend.totalConsultasPerfis, consultasAposLogin + 2);
    },
  );

  testWidgets(
    'reconecta ouvintes ao trocar servicoAutenticacao em didUpdateWidget',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final auth1 = await criarAutenticacaoRealTeste();
      final auth2 = await criarAutenticacaoRealTeste(
        repositorio: auth1.repositorio,
        backend: BackendAuthHttpFake(
          exclusaoAgendadaEm: DateTime.utc(2026, 12, 31, 4, 15),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: PortaoContaExclusaoAgendada(
            servicoAutenticacao: auth1.servico,
            reconciliarAutomaticamente: false,
            child: const Scaffold(body: Text('App')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: PortaoContaExclusaoAgendada(
            servicoAutenticacao: auth2.servico,
            reconciliarAutomaticamente: false,
            child: const Scaffold(body: Text('App')),
          ),
        ),
      );
      await auth2.servico.entrarComGoogle();
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('pagina_conta_exclusao_agendada')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'registra aviso sem Sentry quando reconciliação falha por falta de conexão',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final errosSentry = <String>[];
      AppLogger.instance.aoRegistrarErroOuCrash =
          (erro, st, msg, {required fatal}) => errosSentry.add(msg);

      final auth = await criarAutenticacaoRealTeste();
      await auth.servico.entrarComGoogle();
      await auth.repositorio.salvarPerfil(
        auth.repositorio.obterPerfil().copyWith(limparAccessToken: true),
      );
      auth.backend.erroAoRenovarToken = const SocketException('Sem rede');

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: PortaoContaExclusaoAgendada(
            servicoAutenticacao: auth.servico,
            child: const Scaffold(body: Text('App')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(errosSentry, isEmpty);
    },
  );

  testWidgets(
    'registra erro no Sentry quando reconciliação falha por erro técnico inesperado',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final errosSentry = <String>[];
      AppLogger.instance.aoRegistrarErroOuCrash =
          (erro, st, msg, {required fatal}) => errosSentry.add(msg);

      final auth = await criarAutenticacaoRealTeste();
      await auth.servico.entrarComGoogle();
      await auth.repositorio.salvarPerfil(
        auth.repositorio.obterPerfil().copyWith(limparAccessToken: true),
      );
      auth.backend.erroAoRenovarToken = const ExcecaoAutenticacao(
        'Erro 500 no refresh',
        codigoStatusHttp: 500,
        ehErroUsuario: false,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: PortaoContaExclusaoAgendada(
            servicoAutenticacao: auth.servico,
            child: const Scaffold(body: Text('App')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(errosSentry, isNotEmpty);
    },
  );
}

class _FilhoRastreado extends StatefulWidget {
  final VoidCallback aoDescartar;
  final VoidCallback aoPopPermitido;

  const _FilhoRastreado({
    required this.aoDescartar,
    required this.aoPopPermitido,
  });

  @override
  State<_FilhoRastreado> createState() => _FilhoRastreadoState();
}

class _FilhoRastreadoState extends State<_FilhoRastreado> {
  @override
  void dispose() {
    widget.aoDescartar();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || PortaoContaExclusaoAgendada.estaBloqueado(context)) {
          return;
        }
        widget.aoPopPermitido();
      },
      child: const Scaffold(body: Center(child: Text('App Ativo'))),
    );
  }
}
