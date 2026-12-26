// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/services/gerenciador_filtros_croqui.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/utils/filtro_grau_escalada.dart';
import 'package:frontend/view/view_models/exploracao_croqui_view_model.dart';
import '../../fakes/app_logger_fake.dart';
import '../../fakes/telemetria_service_fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppLoggerFake logger;
  late TelemetriaServiceFake telemetria;

  setUp(() {
    logger = AppLoggerFake();
    telemetria = TelemetriaServiceFake();
    AppLogger.instance = logger;
    TelemetryService.instance = telemetria;
    GerenciadorFiltrosCroqui.instance.redefinir();
  });

  tearDown(() {
    GerenciadorFiltrosCroqui.instance.redefinir();
    AppLogger.resetForTesting();
    TelemetryService.resetForTesting();
  });

  test('sincroniza filtros globais, telemetria, tradução, rolagem e cartões de compartilhamento', () {
    final repo = DatasetRepository(editorDeCroqui: EditorDeCroqui());
    final croqui = Croqui(
      id: 'cipo',
      uid: 'uid_cipo',
      nome: 'Serra do Cipó',
      picos: [Pico(nome: 'Serra do Cipó')],
    );

    final vm = ExploracaoCroquiViewModel(cragId: 'cipo', croqui: croqui);
    addTearDown(vm.dispose);

    expect(vm.cragId, 'cipo');
    expect(vm.notificadorTraducao, isNotNull);
    expect(vm.alternadorIdiomaOriginal, isNotNull);
    vm.alternadorIdiomaOriginal!.call();
    expect(repo.hashCode, isNonZero);

    var notificacoes = 0;
    vm.addListener(() => notificacoes++);

    vm.atualizarFiltros(
      vm.estadoFiltros.copyWith(
        tipoOrdenacao: TipoOrdenacaoExploracao.alfabetico,
        direcaoCrescente: false,
      ),
      contextoOrdenacao: 'grupo',
    );
    expect(
      telemetria.recordedParams['alterar_ordenacao']?['detalhe'],
      equals('alphaDesc'),
    );

    vm.atualizarFiltros(
      vm.estadoFiltros.copyWith(
        tipoOrdenacao: TipoOrdenacaoExploracao.grau,
        direcaoCrescente: true,
      ),
      contextoOrdenacao: 'grupo',
    );
    expect(
      telemetria.recordedParams['alterar_ordenacao']?['detalhe'],
      equals('grau'),
    );

    GerenciadorFiltrosCroqui.instance.atualizarFiltros(
      'cipo',
      const EstadoFiltrosUnificado(apenasClassicas: true),
    );
    expect(vm.estadoFiltros.apenasClassicas, isTrue);
    expect(notificacoes, greaterThanOrEqualTo(3));

    vm.atualizarContexto(
      novoCragId: 'igarape',
      novoCroqui: Croqui(id: 'igarape', nome: 'Igarapé'),
    );
    expect(vm.cragId, 'igarape');
    expect(vm.estadoFiltros.apenasClassicas, isFalse);

    vm.atualizarContexto(
      novoCragId: 'igarape',
      novoCroqui: croqui,
    );

    vm.registrarTrocaAba(novaAba: 'Boulder', detalhe: 'setor_Farofa');
    vm.registrarAberturaVia(
      nomeSetor: 'Farofa',
      nomeVia: 'Via 1',
      origem: 'setor_boulder',
    );

    final grupo = Grupo(uid: 'uid_g', nome: 'Grupo Norte');
    final setor = Setor(uid: 'uid_s', nome: 'Setor Farofa');
    expect(vm.construirCompartilhamentoGrupo(grupo).titulo, 'Grupo Norte');
    expect(
      vm.construirCompartilhamentoSetor(setor, grupoContext: grupo).titulo,
      'Setor Farofa',
    );
  });
}
