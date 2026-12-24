// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/services/autenticacao/servico_autenticacao.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/widgets/portao_conta_exclusao_agendada.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/autenticacao/servico_autenticacao_fake.dart';

void main() {
  setUpAll(() async {
    await ControladorIdiomaApp.garantirFormatacaoDatasInicializada();
  });

  tearDown(() {
    ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria();
    AppLogger.resetForTesting();
  });

  Future<RepositorioCadernetaLocal> criarRepositorio() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repo = RepositorioCadernetaLocal(preferencias: prefs);
    await repo.inicializar();
    return repo;
  }

  testWidgets(
    'mantém árvore filha viva sob Offstage sem dispose durante bloqueio e desbloqueio',
    (tester) async {
      final repo = await criarRepositorio();
      final authFake = ServicoAutenticacaoFake(repositorio: repo);
      await authFake.entrarComGoogle();
      var filhoDescartado = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: PortaoContaExclusaoAgendada(
            servicoAutenticacao: authFake,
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

      await repo.salvarPerfil(
        repo.obterPerfil().copyWith(
          exclusaoAgendadaEm: DateTime.utc(2026, 12, 31, 4, 15),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('pagina_conta_exclusao_agendada')),
        findsOneWidget,
      );
      expect(filhoDescartado, isFalse);

      await authFake.cancelarExclusaoConta();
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
    final repo = await criarRepositorio();
    final authFake = ServicoAutenticacaoFake(repositorio: repo);
    await authFake.entrarComGoogle();
    final navKey = GlobalKey<NavigatorState>();

    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navKey,
        theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
        home: PortaoContaExclusaoAgendada(
          servicoAutenticacao: authFake,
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

    await repo.salvarPerfil(
      repo.obterPerfil().copyWith(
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
      final repo = await criarRepositorio();
      final authFake = ServicoAutenticacaoFake(
        repositorio: repo,
        exclusaoAgendadaEmSimulada: DateTime.utc(2026, 12, 31, 4, 15),
      );
      await authFake.entrarComGoogle();
      var popFilhoDisparado = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: PortaoContaExclusaoAgendada(
            servicoAutenticacao: authFake,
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
      final repo = await criarRepositorio();
      var reconciliacoes = 0;
      final authFake = ServicoAutenticacaoFake(
        repositorio: repo,
        aoGarantirSessao: ({required bool forcarRenovacaoToken}) async {
          reconciliacoes++;
          return repo.obterPerfil();
        },
      );
      await authFake.entrarComGoogle();
      var relogioAtual = DateTime.utc(2026, 12, 24, 10, 0, 0);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: PortaoContaExclusaoAgendada(
            servicoAutenticacao: authFake,
            intervaloMinimoReconciliacaoResume: const Duration(seconds: 15),
            relogio: () => relogioAtual,
            child: const Scaffold(body: Text('App')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(reconciliacoes, 1);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(reconciliacoes, 1);

      relogioAtual = relogioAtual.add(const Duration(seconds: 16));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(reconciliacoes, 2);
    },
  );

  testWidgets(
    'reconecta ouvintes ao trocar servicoAutenticacao em didUpdateWidget',
    (tester) async {
      final repo = await criarRepositorio();
      final authFake1 = ServicoAutenticacaoFake(repositorio: repo);
      final authFake2 = ServicoAutenticacaoFake(
        repositorio: repo,
        exclusaoAgendadaEmSimulada: DateTime.utc(2026, 12, 31, 4, 15),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: PortaoContaExclusaoAgendada(
            servicoAutenticacao: authFake1,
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
            servicoAutenticacao: authFake2,
            reconciliarAutomaticamente: false,
            child: const Scaffold(body: Text('App')),
          ),
        ),
      );
      await authFake2.entrarComGoogle();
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
      final repo = await criarRepositorio();
      final errosSentry = <String>[];
      AppLogger.instance.aoRegistrarErroOuCrash =
          (erro, st, msg, {required fatal}) => errosSentry.add(msg);

      final authFake = ServicoAutenticacaoFake(
        repositorio: repo,
        aoGarantirSessao: ({required bool forcarRenovacaoToken}) async {
          throw const SocketException('Sem rede');
        },
      );
      await authFake.entrarComGoogle();

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: PortaoContaExclusaoAgendada(
            servicoAutenticacao: authFake,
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
      final repo = await criarRepositorio();
      final errosSentry = <String>[];
      AppLogger.instance.aoRegistrarErroOuCrash =
          (erro, st, msg, {required fatal}) => errosSentry.add(msg);

      final authFake = ServicoAutenticacaoFake(
        repositorio: repo,
        aoGarantirSessao: ({required bool forcarRenovacaoToken}) async {
          throw const ExcecaoAutenticacao(
            'Erro 500 no refresh',
            codigoStatusHttp: 500,
            ehErroUsuario: false,
          );
        },
      );
      await authFake.entrarComGoogle();

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: const [AppColors.dark]),
          home: PortaoContaExclusaoAgendada(
            servicoAutenticacao: authFake,
            child: const Scaffold(body: Text('App')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(errosSentry, hasLength(1));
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
