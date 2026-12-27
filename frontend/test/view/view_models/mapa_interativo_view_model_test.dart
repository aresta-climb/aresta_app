// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/feedback/feedback_metadata_collector.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/firebase/performance_telemetria.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/view/view_models/mapa_interativo_view_model.dart';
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
    ServicoPerformance.resetarParaTestes();
    FeedbackMetadataCollector.globalActiveNodeOverride = null;
  });

  tearDown(() {
    FeedbackMetadataCollector.globalActiveNodeOverride = null;
    AppLogger.resetForTesting();
    TelemetryService.resetForTesting();
  });

  test('normaliza e resolve referências do mapa, gerencia nó de feedback, telemetria e performance', () async {
    final repo = DatasetRepository(editorDeCroqui: EditorDeCroqui());
    addTearDown(() async => repo.repositorioCatalogo.fechar());

    final via = Escalada(
      uid: 'uid_via_1',
      viaEsportiva: ViaEsportiva(nome: 'Aresta Norte'),
    );
    final setor = Setor(uid: 'uid_setor_1', nome: 'Farofa', escaladas: [via]);
    final pico = Pico(
      nome: 'Serra do Cipó',
      setoresOuGrupos: [
        SetorOuGrupo(setor: ArquivoSetor(conteudo: setor)),
      ],
    );
    final mapa = Mapa(
      caminhoImagemMapa: 'mapas/farofa.webp',
      pontosDeInteresse: [Mapa_PontoDeInteresse(uid: 'poi_1')],
      referencias: [
        Mapa_Referencia(alvoUid: 'uid_via_1', pontosUids: ['poi_1']),
        Mapa_Referencia(alvoUid: 'uid_inexistente', pontosUids: ['poi_erro']),
      ],
    );

    const vm = MapaInterativoViewModel(cragId: 'cipo');
    vm.iniciarMonitoramentoFluidez();
    final resolvidos = vm.construirMapasReferencia(
      pico: pico,
      mapa: mapa,
      setorContext: setor,
    );

    expect(resolvidos.poiParaReferencias['poi_1'], hasLength(1));
    expect(logger.recordedErrors, hasLength(1));

    vm.atualizarNoFeedbackAtivo(
      selectedId: 'poi_1',
      focusedItemIndex: 0,
      mapa: mapa,
      poiToRefs: resolvidos.poiParaReferencias,
      refToResolved: resolvidos.referenciaParaResolvido,
    );
    expect(
      FeedbackMetadataCollector.globalActiveNodeOverride,
      equals('MapaInterativoNode(farofa.webp, Ref: Aresta Norte)'),
    );

    vm.atualizarNoFeedbackAtivo(
      selectedId: 'poi_1',
      focusedItemIndex: 9,
      mapa: mapa,
      poiToRefs: resolvidos.poiParaReferencias,
      refToResolved: resolvidos.referenciaParaResolvido,
    );
    expect(
      FeedbackMetadataCollector.globalActiveNodeOverride,
      equals('MapaInterativoNode(farofa.webp, Ref: Aresta Norte)'),
    );

    vm.atualizarNoFeedbackAtivo(
      selectedId: null,
      focusedItemIndex: 0,
      mapa: mapa,
      poiToRefs: resolvidos.poiParaReferencias,
      refToResolved: resolvidos.referenciaParaResolvido,
    );
    expect(FeedbackMetadataCollector.globalActiveNodeOverride, isNull);

    expect(await vm.resolverProvedorImagemMapa(''), isNull);
    expect(vm.obterNotificadorTraducao(), isNotNull);

    vm.registrarAberturaPrimeiroQuadro(
      caminhoImagemMapa: 'mapas/farofa.webp',
      nomeContexto: 'Farofa',
      duracaoMs: 42,
    );
    vm.registrarAcaoEscalada(
      nomeSetor: 'Farofa',
      nomeVia: 'Aresta Norte',
      acao: 'selecionar_no_mapa',
    );
    vm.registrarNavegacaoHierarquica('Mapa Geral');
    vm.encerrarSessaoMapa();

    expect(telemetria.recordedEvents, contains('acao_escalada'));
    expect(telemetria.recordedEvents, contains('navegacao_hierarquica_mapa'));
  });
}
