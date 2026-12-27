// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/autenticacao/servico_autenticacao.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/view/view_models/conta_exclusao_agendada_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../fakes/backend_auth_http_fake.dart';
import '../../fakes/fabrica_servicos_reais_teste.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final dataUtc = DateTime.utc(2026, 12, 31, 4, 15);

  tearDown(AppLogger.resetForTesting);

  Future<
    ({
      ServicoAutenticacaoLocal servico,
      BackendAuthHttpFake backend,
      ContaExclusaoAgendadaViewModel vm,
    })
  >
  criarCenario({
    Completer<void>? bloqueadorCancelar,
    Future<void> Function()? aoLimparInteracoesLocais,
  }) async {
    SharedPreferences.setMockInitialValues({});
    final backend = BackendAuthHttpFake(exclusaoAgendadaEm: dataUtc)
      ..bloqueadorCancelarExclusao = bloqueadorCancelar;
    final auth = await criarAutenticacaoRealTeste(
      backend: backend,
      aoLimparInteracoesLocais: aoLimparInteracoesLocais,
    );
    await auth.servico.entrarComGoogle();
    final vm = ContaExclusaoAgendadaViewModel(
      servicoAutenticacao: auth.servico,
    );
    addTearDown(vm.dispose);
    return (servico: auth.servico, backend: auth.backend, vm: vm);
  }

  test('expõe data agendada e habilita cancelamento e saída em carência', () async {
    final cenario = await criarCenario();

    expect(cenario.vm.estaEmCarencia, isTrue);
    expect(cenario.vm.exclusaoAgendadaEm, equals(dataUtc));
    expect(cenario.vm.podeCancelarExclusao, isTrue);
    expect(cenario.vm.podeSair, isTrue);
    expect(cenario.vm.cancelando, isFalse);
    expect(cenario.vm.saindo, isFalse);

    final viaFonte = ContaExclusaoAgendadaViewModel.deFonte(cenario.servico);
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
      cenario.backend.erroAoCancelarExclusaoConta = const SocketException(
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
      cenario.backend.erroAoCancelarExclusaoConta = StateError('Bug');

      expect(await cenario.vm.cancelarExclusao(), isFalse);
      expect(cenario.vm.mensagemErro, isNotNull);
      expect(errosSentry, isNotEmpty);
    },
  );

  test(
    'marca conta como já excluída e bloqueia novas tentativas ao receber PT404',
    () async {
      final cenario = await criarCenario();
      cenario.backend.simularContaJaPurgada = true;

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
      final completadorCancelar = Completer<void>();
      final cenario = await criarCenario(
        bloqueadorCancelar: completadorCancelar,
      );

      final futCancelar = cenario.vm.cancelarExclusao();
      expect(cenario.vm.cancelando, isTrue);
      expect(cenario.vm.podeCancelarExclusao, isFalse);
      expect(cenario.vm.podeSair, isTrue);

      await cenario.vm.sairDaConta();
      expect(cenario.servico.estaAutenticado, isFalse);

      completadorCancelar.complete();
      await futCancelar;
      expect(cenario.vm.cancelando, isFalse);
    },
  );

  test('ignora chamada concorrente duplicada de sairDaConta', () async {
    final completadorSair = Completer<void>();
    var totalSaidas = 0;
    final cenario = await criarCenario(
      aoLimparInteracoesLocais: () async {
        totalSaidas++;
        await completadorSair.future;
      },
    );

    final fut1 = cenario.vm.sairDaConta();
    final fut2 = cenario.vm.sairDaConta();
    expect(cenario.vm.saindo, isTrue);
    expect(cenario.vm.podeSair, isFalse);

    completadorSair.complete();
    await Future.wait([fut1, fut2]);
    expect(totalSaidas, 1);
    expect(cenario.vm.saindo, isFalse);
  });
}
