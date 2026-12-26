// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/view/view_models/portao_conta_exclusao_agendada_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../fakes/app_logger_fake.dart';
import '../../services/autenticacao/servico_autenticacao_fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppLoggerFake logger;

  setUp(() {
    logger = AppLoggerFake();
    AppLogger.instance = logger;
  });

  tearDown(AppLogger.resetForTesting);

  Future<({ServicoAutenticacaoFake servico, RepositorioCadernetaLocal repo})>
  criarCenario({DateTime? carencia}) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repo = RepositorioCadernetaLocal(preferencias: prefs);
    await repo.inicializar();
    final servico = ServicoAutenticacaoFake(
      repositorio: repo,
      exclusaoAgendadaEmSimulada: carencia,
    );
    return (servico: servico, repo: repo);
  }

  test('dispara aoEntrarEmCarencia na transição para carência e aplica rate-limit na retomada', () async {
    final cenario = await criarCenario();
    final servico = cenario.servico;
    var chamadasReconciliacao = 0;
    servico.aoGarantirSessao = ({required forcarRenovacaoToken}) async {
      chamadasReconciliacao++;
      return servico.obterPerfil();
    };
    await servico.entrarComGoogle();

    var entradasCarencia = 0;
    var agora = DateTime.utc(2026, 12, 25, 10, 0, 0);
    final vm = PortaoContaExclusaoAgendadaViewModel(
      servicoAutenticacao: servico,
      intervaloMinimoReconciliacaoResume: const Duration(seconds: 20),
      relogio: () => agora,
      aoEntrarEmCarencia: () => entradasCarencia++,
    );
    addTearDown(vm.dispose);

    await Future<void>.delayed(Duration.zero);
    expect(vm.estaEmCarencia, isFalse);
    expect(vm.fonteServicoAutenticacao, same(servico));
    expect(vm.perfilListenable, same(servico.perfilListenable));

    // Dentro da janela de 20s: não dispara nova reconciliação
    final chamadasAntes = chamadasReconciliacao;
    agora = agora.add(const Duration(seconds: 5));
    vm.aoRetomarAplicativo();
    expect(chamadasReconciliacao, equals(chamadasAntes));

    // Após 25s: dispara nova reconciliação
    agora = agora.add(const Duration(seconds: 25));
    vm.aoRetomarAplicativo();
    await Future<void>.delayed(Duration.zero);
    expect(chamadasReconciliacao, equals(chamadasAntes + 1));

    await cenario.repo.salvarPerfil(
      servico.obterPerfil().copyWith(
        exclusaoAgendadaEm: DateTime.utc(2027, 1, 1),
      ),
    );
    expect(vm.estaEmCarencia, isTrue);
    expect(entradasCarencia, equals(1));
  });

  test('classifica falhas de reconciliação offline como aviso e inesperadas como erro, permitindo trocar fonte', () async {
    final servico1 = (await criarCenario(
      carencia: DateTime.utc(2026, 12, 31),
    )).servico;
    await servico1.entrarComGoogle();
    servico1.erroAoGarantirSessao = const SocketException('Sem rede');

    var entrouInicial = 0;
    final vm = PortaoContaExclusaoAgendadaViewModel(
      servicoAutenticacao: servico1,
      reconciliarAutomaticamente: false,
      aoEntrarEmCarencia: () => entrouInicial++,
    );
    addTearDown(vm.dispose);
    expect(entrouInicial, equals(1));

    await vm.reconciliarSilenciosamente();
    expect(logger.recordedWarnings, isNotEmpty);
    expect(logger.recordedErrors, isEmpty);

    servico1.erroAoGarantirSessao = StateError('Invariante quebrada');
    await vm.reconciliarSilenciosamente();
    expect(logger.recordedErrors, hasLength(1));

    final servico2 = (await criarCenario()).servico;
    vm.atualizarConfiguracao(
      servicoAutenticacao: servico2,
      novoIntervaloMinimo: const Duration(seconds: 10),
      novoRelogio: DateTime.now,
      novaReconciliacaoAutomatica: true,
    );
    expect(vm.fonteServicoAutenticacao, same(servico2));
    vm.aoRetomarAplicativo();
  });
}
