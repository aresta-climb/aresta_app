// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/autenticacao/servico_autenticacao.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/view/view_models/portao_conta_exclusao_agendada_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../fakes/app_logger_fake.dart';
import '../../fakes/backend_auth_http_fake.dart';
import '../../fakes/fabrica_servicos_reais_teste.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppLoggerFake logger;

  setUp(() {
    logger = AppLoggerFake();
    AppLogger.instance = logger;
  });

  tearDown(AppLogger.resetForTesting);

  Future<
    ({
      ServicoAutenticacaoLocal servico,
      RepositorioCadernetaLocal repo,
      BackendAuthHttpFake backend,
    })
  >
  criarCenario({DateTime? carencia}) async {
    SharedPreferences.setMockInitialValues({});
    final backend = BackendAuthHttpFake(exclusaoAgendadaEm: carencia);
    final auth = await criarAutenticacaoRealTeste(backend: backend);
    return (
      servico: auth.servico,
      repo: auth.repositorio,
      backend: auth.backend,
    );
  }

  test('dispara aoEntrarEmCarencia na transição para carência e aplica rate-limit na retomada', () async {
    final cenario = await criarCenario();
    final servico = cenario.servico;
    await servico.entrarComGoogle();
    final consultasAposLogin = cenario.backend.totalConsultasPerfis;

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
    expect(cenario.backend.totalConsultasPerfis, equals(consultasAposLogin + 1));

    // Dentro da janela de 20s: não dispara nova reconciliação
    final chamadasAntes = cenario.backend.totalConsultasPerfis;
    agora = agora.add(const Duration(seconds: 5));
    vm.aoRetomarAplicativo();
    expect(cenario.backend.totalConsultasPerfis, equals(chamadasAntes));

    // Após 25s: dispara nova reconciliação
    agora = agora.add(const Duration(seconds: 25));
    vm.aoRetomarAplicativo();
    await Future<void>.delayed(Duration.zero);
    expect(cenario.backend.totalConsultasPerfis, equals(chamadasAntes + 1));

    await cenario.repo.salvarPerfil(
      servico.obterPerfil().copyWith(
        exclusaoAgendadaEm: DateTime.utc(2027, 1, 1),
      ),
    );
    expect(vm.estaEmCarencia, isTrue);
    expect(entradasCarencia, equals(1));
  });

  test('classifica falhas de reconciliação offline como aviso e inesperadas como erro, permitindo trocar fonte', () async {
    final cenario1 = await criarCenario(carencia: DateTime.utc(2026, 12, 31));
    await cenario1.servico.entrarComGoogle();
    await cenario1.repo.salvarPerfil(
      cenario1.repo.obterPerfil().copyWith(limparAccessToken: true),
    );
    cenario1.backend.erroAoRenovarToken = const SocketException('Sem rede');

    var entrouInicial = 0;
    final vm = PortaoContaExclusaoAgendadaViewModel(
      servicoAutenticacao: cenario1.servico,
      reconciliarAutomaticamente: false,
      aoEntrarEmCarencia: () => entrouInicial++,
    );
    addTearDown(vm.dispose);
    expect(entrouInicial, equals(1));

    await vm.reconciliarSilenciosamente();
    expect(logger.recordedWarnings, isNotEmpty);
    expect(logger.recordedErrors, isEmpty);

    cenario1.backend.erroAoRenovarToken = StateError('Invariante quebrada');
    await vm.reconciliarSilenciosamente();
    expect(logger.recordedErrors, isNotEmpty);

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
