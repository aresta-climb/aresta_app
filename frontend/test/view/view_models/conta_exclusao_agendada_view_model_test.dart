// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/autenticacao/servico_autenticacao.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/view/view_models/conta_exclusao_agendada_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/autenticacao/servico_autenticacao_fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final dataUtc = DateTime.utc(2026, 12, 31, 4, 15);

  tearDown(AppLogger.resetForTesting);

  Future<
    ({
      ServicoAutenticacaoFake authFake,
      ContaExclusaoAgendadaViewModel vm,
    })
  >
  criarCenario({ServicoAutenticacaoFake? authCustom}) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repo = RepositorioCadernetaLocal(preferencias: prefs);
    await repo.inicializar();

    final authFake =
        authCustom ??
        ServicoAutenticacaoFake(
          repositorio: repo,
          exclusaoAgendadaEmSimulada: dataUtc,
        );
    await authFake.entrarComGoogle();
    final vm = ContaExclusaoAgendadaViewModel(servicoAutenticacao: authFake);
    addTearDown(vm.dispose);
    return (authFake: authFake, vm: vm);
  }

  test('expõe data agendada e habilita cancelamento e saída em carência', () async {
    final cenario = await criarCenario();

    expect(cenario.vm.estaEmCarencia, isTrue);
    expect(cenario.vm.exclusaoAgendadaEm, equals(dataUtc));
    expect(cenario.vm.podeCancelarExclusao, isTrue);
    expect(cenario.vm.podeSair, isTrue);
    expect(cenario.vm.cancelando, isFalse);
    expect(cenario.vm.saindo, isFalse);

    final viaFonte = ContaExclusaoAgendadaViewModel.deFonte(cenario.authFake);
    addTearDown(viaFonte.dispose);
    expect(viaFonte.estaEmCarencia, isTrue);

    final viaPadrao = ContaExclusaoAgendadaViewModel.deFonte(null);
    addTearDown(viaPadrao.dispose);
    expect(viaPadrao.podeSair, isTrue);
  });

  test(
    'exibe erro amigável de conexão sem acionar Sentry quando cancelamento falha offline',
    () async {
      final cenario = await criarCenario();
      final errosSentry = <String>[];
      AppLogger.instance.aoRegistrarErroOuCrash =
          (erro, st, msg, {required fatal}) => errosSentry.add(msg);
      cenario.authFake.erroAoCancelarExclusaoConta = const SocketException(
        'Sem rede',
      );

      expect(await cenario.vm.cancelarExclusao(), isFalse);
      expect(cenario.vm.mensagemErro, contains('conexão'));
      expect(errosSentry, isEmpty);
    },
  );

  test(
    'reporta ao Sentry e exibe erro técnico quando cancelamento falha inesperadamente',
    () async {
      final cenario = await criarCenario();
      final errosSentry = <String>[];
      AppLogger.instance.aoRegistrarErroOuCrash =
          (erro, st, msg, {required fatal}) => errosSentry.add(msg);
      cenario.authFake.erroAoCancelarExclusaoConta = StateError('Bug');

      expect(await cenario.vm.cancelarExclusao(), isFalse);
      expect(cenario.vm.mensagemErro, isNotNull);
      expect(errosSentry, hasLength(1));
    },
  );

  test(
    'marca conta como já excluída e bloqueia novas tentativas ao receber PT404',
    () async {
      final cenario = await criarCenario();
      cenario.authFake.erroAoCancelarExclusaoConta = const ExcecaoAutenticacao(
        'Conta já excluída',
        codigoStatusHttp: 404,
        codigoErroServidor: 'PT404',
        ehErroUsuario: true,
      );

      expect(await cenario.vm.cancelarExclusao(), isFalse);
      expect(cenario.vm.contaJaExcluida, isTrue);
      expect(cenario.vm.podeCancelarExclusao, isFalse);
      expect(await cenario.vm.cancelarExclusao(), isFalse);
    },
  );

  test('restaura acesso ao concluir cancelamento com sucesso', () async {
    final cenario = await criarCenario();

    expect(await cenario.vm.cancelarExclusao(), isTrue);
    expect(cenario.vm.estaEmCarencia, isFalse);
    expect(cenario.vm.mensagemErro, isNull);
  });

  test(
    'permite sair da conta mesmo enquanto um cancelamento lento ainda está pendente',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = RepositorioCadernetaLocal(preferencias: prefs);
      await repo.inicializar();

      final completadorCancelar = Completer<void>();
      final authLento = _AuthCancelarESairLentoFake(
        repositorio: repo,
        exclusaoAgendadaEmSimulada: dataUtc,
        completadorCancelar: completadorCancelar,
      );
      final cenario = await criarCenario(authCustom: authLento);

      final futCancelar = cenario.vm.cancelarExclusao();
      expect(cenario.vm.cancelando, isTrue);
      expect(cenario.vm.podeCancelarExclusao, isFalse);
      expect(cenario.vm.podeSair, isTrue);

      await cenario.vm.sairDaConta();
      expect(cenario.authFake.estaAutenticado, isFalse);

      completadorCancelar.complete();
      await futCancelar;
      expect(cenario.vm.cancelando, isFalse);
    },
  );

  test('ignora chamada concorrente duplicada de sairDaConta', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repo = RepositorioCadernetaLocal(preferencias: prefs);
    await repo.inicializar();

    final completadorSair = Completer<void>();
    final authLento = _AuthCancelarESairLentoFake(
      repositorio: repo,
      exclusaoAgendadaEmSimulada: dataUtc,
      completadorSair: completadorSair,
    );
    final cenario = await criarCenario(authCustom: authLento);

    final fut1 = cenario.vm.sairDaConta();
    final fut2 = cenario.vm.sairDaConta();
    expect(cenario.vm.saindo, isTrue);
    expect(cenario.vm.podeSair, isFalse);

    completadorSair.complete();
    await Future.wait([fut1, fut2]);
    expect(authLento.totalSaidas, 1);
    expect(cenario.vm.saindo, isFalse);
  });
}

class _AuthCancelarESairLentoFake extends ServicoAutenticacaoFake {
  final Completer<void>? completadorCancelar;
  final Completer<void>? completadorSair;
  int totalSaidas = 0;

  _AuthCancelarESairLentoFake({
    required super.repositorio,
    required super.exclusaoAgendadaEmSimulada,
    this.completadorCancelar,
    this.completadorSair,
  });

  @override
  Future<void> cancelarExclusaoConta() async {
    if (completadorCancelar != null) {
      await completadorCancelar!.future;
    }
    await super.cancelarExclusaoConta();
  }

  @override
  Future<void> encerrarSessao() async {
    totalSaidas++;
    if (completadorSair != null) {
      await completadorSair!.future;
    }
    await super.encerrarSessao();
  }
}
