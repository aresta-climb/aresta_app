// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/view/view_models/migracao_banco_view_model.dart';
import '../../fakes/app_logger_fake.dart';
import '../../fakes/telemetria_service_fake.dart';

class _SyncMigracaoControlado extends SyncService {
  bool resultado = false;
  bool lancarErro = false;

  _SyncMigracaoControlado()
      : super(
          datasetRepository: DatasetRepository(
            editorDeCroqui: EditorDeCroqui(),
          ),
        );

  @override
  Future<bool> executarMigracao({bool rebaixarCroquisSalvos = true}) async {
    if (lancarErro) {
      throw StateError('Falha inesperada na migração');
    }
    return resultado;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppLoggerFake logger;
  late TelemetriaServiceFake telemetria;

  setUp(() {
    logger = AppLoggerFake();
    telemetria = TelemetriaServiceFake();
    AppLogger.instance = logger;
    TelemetryService.instance = telemetria;
  });

  tearDown(() {
    AppLogger.resetForTesting();
    TelemetryService.resetForTesting();
  });

  test('executa migração inicial, registra erro/telemetria e retenta automaticamente ao reconectar', () async {
    final sync = _SyncMigracaoControlado()..lancarErro = true;
    final controladorRede = StreamController<List<ConnectivityResult>>.broadcast();
    addTearDown(controladorRede.close);
    var concluiu = 0;

    final vm = MigracaoBancoViewModel(
      syncService: sync,
      aoConcluirMigracao: () => concluiu++,
      connectivityStream: controladorRede.stream,
    );
    addTearDown(vm.dispose);

    await Future<void>.delayed(Duration.zero);
    expect(vm.etapa, EtapaMigracao.erro);
    expect(vm.temErro, isTrue);
    expect(vm.carregando, isFalse);
    expect(logger.recordedErrors, hasLength(1));

    sync.lancarErro = false;
    sync.resultado = false;
    await vm.iniciarMigracao();
    expect(vm.etapa, EtapaMigracao.erro);
    expect(
      telemetria.recordedParams['migracao_db']?['acao'],
      equals('tentar_novamente_clicado_tela_migracao'),
    );

    sync.resultado = true;
    controladorRede.add(const [ConnectivityResult.wifi]);
    await Future<void>.delayed(Duration.zero);
    expect(vm.etapa, EtapaMigracao.concluido);
    expect(concluiu, equals(1));
  });
}
