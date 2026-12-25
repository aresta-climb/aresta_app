// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pbenum.dart';
import 'package:frontend/data/modelos/interacao_via.dart';
import 'package:frontend/data/modelos/perfil_escalador.dart';
import 'package:frontend/data/modelos/tipo_ascensao.dart';
import 'package:frontend/services/comunidade/estado_local_interacoes.dart';

void main() {
  group('EstadoLocalInteracoes', () {
    test('retém metadados por pico, aplica projeções em lote e limpa estado integralmente', () {
      final estado = EstadoLocalInteracoes();
      expect(estado.semConsultasRegistradas, isTrue);
      expect(estado.obterDadosEscalada('viaInexistente').alertasAtivos, isEmpty);

      estado.registrarConsultaEscalada(
        uidVia: 'viaEstado00001',
        picoId: 'serra_do_cipo',
        codigoGrauOficial: GrauVia_GrauVia.BR_7A.value,
        ehBoulder: false,
      );
      final metaLote = estado.registrarConsultaLote(
        picoId: 'serra_do_cipo',
        uidsValidos: {'viaEstado00001', 'viaEstado00002'},
      );
      expect(metaLote['viaEstado00001']?.codigoGrauOficial, GrauVia_GrauVia.BR_7A.value);
      expect(metaLote['viaEstado00002']?.codigoGrauOficial, isNull);

      final agrupado = estado.agruparConsultasPorPico();
      expect(agrupado.porPico['serra_do_cipo'], hasLength(2));

      expect(estado.aplicarProjecoesEmLote(const {}), isFalse);
      final aplicou = estado.aplicarProjecoesEmLote({
        'viaEstado00001': (
          dados: const DadosComunidadeVia.vazio(),
          votosPorAutor: {'autEstado00001': (deltaGrau: 1, grauSugerido: null)},
        ),
      });
      expect(aplicou, isTrue);
      expect(estado.possuiDadosEmMemoria('viaEstado00001'), isTrue);
      expect(estado.escaladasComEstadoEmMemoria, contains('viaEstado00001'));
      expect(
        estado.obterDeltaVotoUsuario('viaEstado00001', 'autEstado00001'),
        1,
      );

      estado.limpar();
      expect(estado.semConsultasRegistradas, isTrue);
      expect(estado.possuiDadosEmMemoria('viaEstado00001'), isFalse);
    });

    test('aplica avaliação otimista de grau e comentário notificando ouvintes', () {
      final estado = EstadoLocalInteracoes();
      final perfil = PerfilEscalador(
        autorIdPublico: 'autEstado00001',
        autorNomePublico: 'Ana',
        userId: 'usr-1',
        accessToken: 'jwt-1',
      );
      var notificacoes = 0;
      estado.alteracoesListenable.addListener(() => notificacoes++);

      final semAlteracao = estado.aplicarAvaliacaoAscensaoLocal(
        uidVia: 'viaEstado00001',
        perfil: perfil,
        registrarVoto: false,
      );
      expect(semAlteracao.houveAlteracao, isFalse);
      expect(notificacoes, 0);

      final comAlteracao = estado.aplicarAvaliacaoAscensaoLocal(
        uidVia: 'viaEstado00001',
        perfil: perfil,
        registrarVoto: true,
        deltaGrau: 1,
        codigoGrauOficial: GrauVia_GrauVia.BR_7A.value,
        estiloAscensao: TipoAscensao.aVista,
        comentarioPublico: 'Crux no lance 3',
      );
      expect(comAlteracao.houveAlteracao, isTrue);
      expect(comAlteracao.novoComentario?.texto, 'Crux no lance 3');
      expect(notificacoes, 1);
      expect(
        estado.obterDadosEscalada('viaEstado00001').comentarios.single.texto,
        'Crux no lance 3',
      );
    });
  });
}
