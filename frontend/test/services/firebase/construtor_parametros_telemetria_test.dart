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
      expect(
        ConstrutorParametrosTelemetria.construirAcaoFeedback(
          'enviar',
          temCroqui: true,
          qtdCaracteres: 80,
        )['tem_croqui'],
        equals('true'),
      );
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
    },
  );
}
