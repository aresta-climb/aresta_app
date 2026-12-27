// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/indice.pb.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/view/view_models/migracao_banco_view_model.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import '../../fakes/app_logger_fake.dart';
import '../../fakes/cliente_http_fake.dart';
import '../../fakes/fabrica_servicos_reais_teste.dart';
import '../../fakes/shared_preferences_platform_fake.dart';
import '../../fakes/telemetria_service_fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppLoggerFake logger;
  late TelemetriaServiceFake telemetria;
  late SharedPreferencesPlatformFake prefsFake;

  setUp(() {
    logger = AppLoggerFake();
    telemetria = TelemetriaServiceFake();
    prefsFake = SharedPreferencesPlatformFake();
    SharedPreferencesStorePlatform.instance = prefsFake;
    AppLogger.instance = logger;
    TelemetryService.instance = telemetria;
  });

  tearDown(() {
    AppLogger.resetForTesting();
    TelemetryService.resetForTesting();
  });

  test('executa migração inicial, registra erro/telemetria e retenta automaticamente ao reconectar', () async {
    var falharServidor = false;
    final bundle = await criarSyncEDatasetReaisTeste(
      prefixoDir: 'migracao_vm_test_',
      clienteHttp: ClienteHttpFake.comRequisicao((req) async {
        if (req.url.path.endsWith('indice.binarypb')) {
          if (falharServidor) {
            return http.Response('Erro interno', 500);
          }
          return http.Response.bytes(Indice(croquis: const []).writeToBuffer(), 200);
        }
        return http.Response('Não encontrado', 404);
      }),
    );
    addTearDown(bundle.limpar);

    prefsFake.erroAoGravar = StateError('Falha inesperada na migração');
    final controladorRede =
        StreamController<List<ConnectivityResult>>.broadcast();
    addTearDown(controladorRede.close);
    var concluiu = 0;

    final vm = MigracaoBancoViewModel(
      syncService: bundle.syncService,
      aoConcluirMigracao: () => concluiu++,
      connectivityStream: controladorRede.stream,
    );
    addTearDown(vm.dispose);

    for (var i = 0; i < 60 && vm.carregando; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(vm.etapa, EtapaMigracao.erro);
    expect(vm.temErro, isTrue);
    expect(vm.carregando, isFalse);
    expect(logger.recordedErrors, isNotEmpty);

    prefsFake.erroAoGravar = null;
    falharServidor = true;
    await vm.iniciarMigracao();
    expect(vm.etapa, EtapaMigracao.erro);
    expect(
      telemetria.recordedParams['migracao_db']?['acao'],
      equals('tentar_novamente_clicado_tela_migracao'),
    );

    falharServidor = false;
    controladorRede.add(const [ConnectivityResult.wifi]);
    for (var i = 0; i < 60 && concluiu == 0; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(vm.etapa, EtapaMigracao.concluido);
    expect(concluiu, equals(1));
  });
}
