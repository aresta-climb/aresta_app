// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/dados_cartao_compartilhamento.dart';

void main() {
  group('DadosCartaoCompartilhamento (DTO Puro)', () {
    test('TipoEntidadeCompartilhavel expõe códigos canônicos de telemetria', () {
      expect(TipoEntidadeCompartilhavel.pico.codigoTelemetria, 'pico');
      expect(TipoEntidadeCompartilhavel.grupo.codigoTelemetria, 'grupo');
      expect(TipoEntidadeCompartilhavel.setor.codigoTelemetria, 'setor');
      expect(TipoEntidadeCompartilhavel.via.codigoTelemetria, 'via');
    });

    test('armazena campos imutáveis e aplica padrões para valores opcionais', () {
      const selo = SeloPessoalCompartilhamento(
        ehCadena: true,
        textoResumo: 'Encadenada em 14/09 (Flash)',
      );
      const dados = DadosCartaoCompartilhamento(
        tipoEntidade: TipoEntidadeCompartilhavel.via,
        idCroqui: 'br_mg_igarape',
        uid: 'uidVia12345678',
        titulo: 'Aresta Clássica',
        subtituloLocalizacao: 'Pedra Grande • Setor Principal',
        etiquetaCategoria: 'ESPORTIVA',
        nomePico: 'Pedra Grande',
        grauDestaque: '6ºsup',
        ehClassica: true,
        chipsResumo: ['24m', '8+2'],
        seloPessoal: selo,
        caminhoImagemHeroi: 'mapas/topo.webp',
        rotuloLinhaNoMapa: '4',
        nomeGrupo: 'Grupo Sul',
        nomeSetor: 'Setor Principal',
        localizacaoPico: 'Igarapé, MG',
      );

      expect(dados.tipoEntidade, TipoEntidadeCompartilhavel.via);
      expect(dados.idCroqui, 'br_mg_igarape');
      expect(dados.uid, 'uidVia12345678');
      expect(dados.titulo, 'Aresta Clássica');
      expect(dados.subtituloLocalizacao, 'Pedra Grande • Setor Principal');
      expect(dados.etiquetaCategoria, 'ESPORTIVA');
      expect(dados.nomePico, 'Pedra Grande');
      expect(dados.grauDestaque, '6ºsup');
      expect(dados.ehClassica, isTrue);
      expect(dados.chipsResumo, ['24m', '8+2']);
      expect(dados.seloPessoal?.ehCadena, isTrue);
      expect(dados.seloPessoal?.textoResumo, 'Encadenada em 14/09 (Flash)');
      expect(dados.caminhoImagemHeroi, 'mapas/topo.webp');
      expect(dados.rotuloLinhaNoMapa, '4');
      expect(dados.nomeGrupo, 'Grupo Sul');
      expect(dados.nomeSetor, 'Setor Principal');
      expect(dados.localizacaoPico, 'Igarapé, MG');
    });
  });
}
