// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/firebase/construtor_parametros_telemetria.dart';

void main() {
  test(
    'ConstrutorParametrosTelemetria monta mapas analíticos normalizados e filtra UTMs não permitidas',
    () {
      expect(
        ConstrutorParametrosTelemetria.construirAcaoCroqui(
          'cipo',
          'abrir_croqui',
          origem: 'home',
          modoAcesso: 'offline',
          primeiraVisita: true,
          duracaoMs: 25,
          detalhe: 'offline',
        ),
        containsPair('primeira_visita', 'true'),
      );
      expect(
        ConstrutorParametrosTelemetria.construirAbrirSetor(
          'cipo',
          'Farofa',
          modoAcesso: 'offline',
          duracaoMs: 12,
        )['nome_setor'],
        equals('Farofa'),
      );
      expect(
        ConstrutorParametrosTelemetria.construirAbrirGrupo(
          'cipo',
          'Norte',
          modoAcesso: 'online',
          duracaoMs: 18,
        )['nome_grupo'],
        equals('Norte'),
      );
      expect(
        ConstrutorParametrosTelemetria.construirAbrirMapa(
          'cipo',
          'Farofa',
          modoAcesso: 'offline',
          origemImagem: 'downloads',
          duracaoMs: 9,
        )['origem_imagem'],
        equals('downloads'),
      );
      expect(
        ConstrutorParametrosTelemetria.construirAcaoEscalada(
          'cipo',
          'Farofa',
          'Via 1',
          'abrir_detalhes',
          'setor',
          modoAcesso: 'offline',
          duracaoMs: 5,
        )['nome_escalada'],
        equals('Via 1'),
      );
      expect(
        ConstrutorParametrosTelemetria.construirAcaoIndiceEscaladas(
          'cipo',
          'filtrar_grau',
          modalidade: 'Boulder',
          detalhe: 'V2_a_V5',
        )['origem'],
        equals('indice_boulder'),
      );

      final dl = ConstrutorParametrosTelemetria.construirDeepLinkAberto(
        idCroqui: 'cipo',
        destino: 'via',
        sucesso: true,
        tipoStart: 'cold_start',
        origemLink: 'qrcode',
        abrirMapa: true,
        parametrosUtm: {
          'utm_source': 'placa_setor',
          'utm_medium': 'qr',
          'token_secreto': 'ignorado',
        },
      );
      expect(dl['utm_source'], equals('placa_setor'));
      expect(dl.containsKey('token_secreto'), isFalse);

      expect(
        ConstrutorParametrosTelemetria.construirPerformanceSyncIndex(
          fase: 'fase2',
          duracaoMs: 120,
          teveAtualizacao: true,
          qtdPicosAtualizados: 1,
          qtdThumbs: 4,
        )['teve_atualizacao'],
        equals('true'),
      );
      expect(
        ConstrutorParametrosTelemetria.construirAcaoBetaAberto(
          'clique_whatsapp',
          canal: 'whatsapp',
        )['detalhe'],
        equals('whatsapp'),
      );
      final feedbackMapa = ConstrutorParametrosTelemetria.construirAcaoFeedback(
        'despacho_feedback',
        temCroqui: true,
        qtdCaracteres: 80,
        status: 'falha',
        dispatcher: 'foreground_imediato',
        motivoErro: 'Erro Bearer token123 para user@aresta.cc ${'x' * 120}',
        detalhe: '2',
        qtdPendentes: 2,
      );
      expect(feedbackMapa['tem_croqui'], equals('true'));
      expect(feedbackMapa.containsKey('erro'), isFalse);
      expect(feedbackMapa['motivo_erro'], isA<String>());
      expect((feedbackMapa['motivo_erro'] as String).length, lessThanOrEqualTo(100));
      expect(feedbackMapa['motivo_erro'], isNot(contains('token123')));
      expect(feedbackMapa['detalhe'], equals('2'));
      expect(feedbackMapa['qtd_pendentes'], equals(2));

      final avisoMapa = ConstrutorParametrosTelemetria.construirAvisoOperacional(
        origem: 'app_check',
        acao: 'indisponibilidade_transitoria',
        mensagem: 'Falha com email user@aresta.cc',
      );
      expect(avisoMapa['origem'], equals('app_check'));
      expect(avisoMapa['acao'], equals('indisponibilidade_transitoria'));
      expect(avisoMapa['detalhe'], isNot(contains('user@aresta.cc')));

      final avisoVazio = ConstrutorParametrosTelemetria.construirAvisoOperacional(
        origem: 'app_check',
        acao: 'vazio',
        mensagem: '   ',
      );
      expect(avisoVazio.containsKey('detalhe'), isFalse);
      expect(
        ConstrutorParametrosTelemetria.construirCompartilharEntidade(
          idCroqui: 'cipo',
          tipoEntidade: 'via',
          uid: 'u1',
          abrirMapa: true,
        )['origem'],
        equals('mapa_interativo'),
      );
      expect(
        ConstrutorParametrosTelemetria.construirFluidezSessaoTela(
          tela: 'explorar_globo',
          idCroqui: 'cipo',
          duracaoMs: 1000,
          totalFrames: 60,
          framesJank: 1,
          taxaJankPct: 1,
          p95UiMs: 4,
          p95RasterMs: 5,
        )['total_frames'],
        equals(60),
      );
      final avaliacao = ConstrutorParametrosTelemetria.construirAcaoAvaliacaoLoja(
        acao: 'solicitar_nativo',
        plataforma: 'android',
        gatilho: 'cadena',
        trilhaAcoes: 'abrir_croqui>salvar_cadena',
        diasUsoApp: 3,
        diasCroqui: 2,
        totalCadenas: 2,
        versaoApp: '0.7.5',
        origem: 'comunidade',
        sucesso: true,
        codigoErro: 'play_store_indisponivel',
        motivo: 'offline',
      );
      expect(avaliacao['acao'], equals('solicitar_nativo'));
      expect(avaliacao['plataforma'], equals('android'));
      expect(avaliacao['gatilho'], equals('cadena'));
      expect(avaliacao['trilha_acoes'], equals('abrir_croqui>salvar_cadena'));
      expect(avaliacao['dias_uso_app'], equals(3));
      expect(avaliacao['dias_croqui'], equals(2));
      expect(avaliacao['total_cadenas'], equals(2));
      expect(avaliacao['versao_app'], equals('0.7.5'));
      expect(avaliacao['origem'], equals('comunidade'));
      expect(avaliacao['sucesso'], equals('true'));
      expect(avaliacao['codigo_erro'], equals('play_store_indisponivel'));
      expect(avaliacao['motivo'], equals('offline'));
    },
  );
}
