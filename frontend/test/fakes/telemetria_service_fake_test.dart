// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'telemetria_service_fake.dart';

void main() {
  group('TelemetriaServiceFake', () {
    test('registra eventos e parâmetros de telemetria em memória e permite limpeza', () async {
      final fake = TelemetriaServiceFake();
      await fake.initialize();

      expect(await fake.getAppInstanceId(), 'fake_app_instance_id');

      await fake.logAcaoExplorar('cipo', 'filtrar');
      await fake.logAtualizarCroqui('cipo', 'v2', '2026-12-25T00:00:00Z');
      await fake.logAcaoCroqui(
        'cipo',
        'abrir_croqui',
        origem: 'home',
        modoAcesso: 'offline',
        primeiraVisita: true,
        duracaoMs: 18,
        detalhe: 'offline',
      );
      await fake.logAbrirSetor('cipo', 'Vale', modoAcesso: 'offline', duracaoMs: 9);
      await fake.logAbrirGrupo('cipo', 'Norte', modoAcesso: 'online', duracaoMs: 11);
      await fake.logAbrirMapa(
        'cipo',
        'Vale',
        modoAcesso: 'offline',
        origemImagem: 'disco',
        duracaoMs: 14,
      );
      await fake.logAcaoEscalada(
        'cipo',
        'Vale',
        'Aresta',
        'abrir_detalhes',
        'setor',
        modoAcesso: 'offline',
        duracaoMs: 7,
      );
      await fake.logNavegarAba('explorar');
      await fake.logBuscaCroquis('cipo', 3);
      await fake.logBuscaEscaladas('aresta', 2, 'cipo');
      await fake.logSincronizarApp(acao: 'manual');
      await fake.logResultadoSincronizacao('sucesso');
      await fake.logNavegacaoHierarquica('cipo', 'setor');
      await fake.logLinkExterno('https://arestaclimb.com', 'sobre');
      await fake.logAcaoIndiceEscaladas(
        'cipo',
        'filtrar_grau',
        modalidade: 'Esportiva',
        detalhe: '7a',
      );
      await fake.logDeepLinkAberto(
        idCroqui: 'cipo',
        destino: 'pico',
        sucesso: true,
        tipoStart: 'cold',
        origemLink: 'qr',
        abrirMapa: false,
        modoAcesso: 'offline',
        duracaoMs: 25,
        parametrosUtm: const {'utm_source': 'placa'},
      );
      await fake.logPerformanceAberturaApp(
        tipoStart: 'cold',
        destino: 'home',
        duracaoMs: 120,
      );
      await fake.logPerformanceSyncIndex(
        fase: 'indice',
        duracaoMs: 40,
        statusHttp: '200',
        origem: 'boot',
        modo: 'auto',
        teveAtualizacao: true,
        qtdPicosAtualizados: 1,
        qtdThumbs: 2,
      );
      await fake.logAcaoBetaAberto('fechar', canal: 'whatsapp');
      await fake.logApoioPix('cipo');
      await fake.logAcaoGuardiaoSaida('cipo', 'salvar');
      await fake.logSalvarOfflineBanner('cipo');
      await fake.logNavegacaoPicoHub('cipo', 'regras');
      await fake.logAlterarOrdenacao('setores', 'grau_asc');
      await fake.logAcaoConfiguracoes('trocar_idioma');
      await fake.logAcaoFeedback(
        'enviar',
        origem: 'app_bar',
        tipoFeedback: 'bug',
        idCroqui: 'cipo',
        temCroqui: true,
        qtdCaracteres: 20,
        dispatcher: 'edge',
        status: '200',
        motivoErro: 'detalhe_teste',
        detalhe: '1',
        qtdPendentes: 1,
      );
      await fake.logDatabaseMigrationScreenOpened();
      await fake.logDatabaseMigrationTryAgain();
      await fake.logAppVersionHardBlock();
      await fake.logAppVersionSoftBlock();
      await fake.logAppVersionRecommendedUpdate();
      await fake.logCompartilharEntidade(
        idCroqui: 'cipo',
        tipoEntidade: 'via',
        uid: 'via1',
        abrirMapa: true,
      );
      await fake.logFluidezSessaoTela(
        tela: 'explorar',
        idCroqui: 'cipo',
        duracaoMs: 5000,
        totalFrames: 300,
        framesJank: 1,
        taxaJankPct: 0,
        p95UiMs: 3,
        p95RasterMs: 4,
      );
      await fake.logEvento('custom_evt', parametros: {'k': 'v'});
      await fake.logAcaoAvaliacaoLoja(
        acao: 'solicitar_nativo',
        plataforma: 'ios',
        gatilho: 'retorno_croqui',
        trilhaAcoes: 'acao_croqui:abrir',
        diasUsoApp: 4,
        diasCroqui: 3,
        totalCadenas: 0,
        versaoApp: '0.7.5',
      );

      expect(fake.recordedEvents, isNotEmpty);
      expect(fake.recordedParams['acao_croqui']?['id_croqui'], 'cipo');
      expect(fake.recordedParams['deep_link_aberto']?['utm_source'], 'placa');
      expect(fake.recordedParams['custom_evt']?['k'], 'v');
      expect(fake.recordedParams['acao_avaliacao_loja']?['gatilho'], 'retorno_croqui');
      expect(fake.recordedParams['acao_avaliacao_loja']?['trilha_acoes'], 'acao_croqui:abrir');

      expect(fake.recordedParams['acao_feedback']?['motivo_erro'], 'detalhe_teste');
      expect(fake.recordedParams['acao_feedback']?['qtd_pendentes'], 1);
      expect(fake.recordedEventEntries, hasLength(2));

      fake.clear();
      expect(fake.recordedEvents, isEmpty);
      expect(fake.recordedParams, isEmpty);
      expect(fake.recordedEventEntries, isEmpty);
    });
  });
}
