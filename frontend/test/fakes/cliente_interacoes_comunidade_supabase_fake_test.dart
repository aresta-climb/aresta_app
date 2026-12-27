// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/interacao_via.dart';
import 'package:frontend/data/modelos/item_fila_interacao.dart';
import 'package:frontend/services/comunidade/cliente_interacoes_comunidade_supabase.dart';
import 'cliente_interacoes_comunidade_supabase_fake.dart';

void main() {
  group('ClienteInteracoesComunidadeFake', () {
    const pico = 'serra_cipo';
    const via = 'x8siJek3FiG3aB';
    const alice = 'c3Lk9P1x4Vw8Mn';
    const bruno = 'd4Ml0Q2y5Wx9No';

    test(
      'armazena, edita e exclui interações respeitando autoria e filtra RLS na leitura autenticada',
      () async {
        final fake = ClienteInteracoesComunidadeFake()
          ..autorAutenticadoRls = alice;

        final comentarioAlice = ItemFilaInteracao.comentario(
          id: 'f47ac10b-58cc-4372-a567-0e02b2c3d479',
          picoId: pico,
          autorIdPublico: alice,
          autorNomePublico: 'Alice',
          escaladaUid: via,
          textoComentario: 'Crux inicial',
        );
        final alertaAlice = ItemFilaInteracao.alertaSeguranca(
          picoId: pico,
          autorIdPublico: alice,
          autorNomePublico: 'Alice',
          escaladaUid: via,
          alertaAlvoUid: 'alertaAlice001',
          categoriaAlerta: CategoriaAlertaSeguranca.fauna,
        );
        final confirmacaoBruno = ItemFilaInteracao.confirmacaoAlerta(
          picoId: pico,
          autorIdPublico: bruno,
          autorNomePublico: 'Bruno',
          escaladaUid: via,
          alertaAlvoUid: 'alertaAlice001',
          alertaAtivo: true,
        );
        final comentarioBruno = ItemFilaInteracao.comentario(
          picoId: pico,
          autorIdPublico: bruno,
          autorNomePublico: 'Bruno',
          escaladaUid: via,
          textoComentario: 'Beta de Bruno',
        );

        fake.semearItens([confirmacaoBruno, comentarioBruno]);
        await fake.inserirInteracao(comentarioAlice, accessToken: 'jwt-alice');
        await fake.inserirInteracao(alertaAlice, accessToken: 'jwt-alice');
        expect(fake.ultimoAccessTokenInsercao, 'jwt-alice');
        expect(fake.itensInseridos, hasLength(4));

        // Leitura autenticada sob RLS: devolve linhas próprias + confirmação de Bruno no alerta de Alice,
        // omitindo o comentário de Bruno.
        final visiveis = await fake.buscarInteracoesRelacionadasAoAutor(
          accessToken: 'jwt-alice',
        );
        expect(visiveis, hasLength(3));
        expect(visiveis.any((i) => i.textoComentario == 'Beta de Bruno'), isFalse);

        // Sem RLS configurada devolve todas as linhas
        fake.autorAutenticadoRls = null;
        expect(
          await fake.buscarInteracoesRelacionadasAoAutor(accessToken: 'jwt-ok'),
          hasLength(4),
        );

        // Edição e exclusão de comentário e alerta respeitando autoria
        await fake.atualizarComentario(
          comentarioId: comentarioAlice.id,
          autorIdPublico: alice,
          novoTexto: 'Crux editado',
          accessToken: 'jwt-alice',
        );
        expect(
          fake.itensInseridos.any((i) => i.textoComentario == 'Crux editado'),
          isTrue,
        );
        await fake.excluirComentario(
          comentarioId: comentarioAlice.id,
          autorIdPublico: alice,
          accessToken: 'jwt-alice',
        );
        expect(
          fake.itensInseridos.any((i) => i.id == comentarioAlice.id),
          isFalse,
        );

        await fake.atualizarAlerta(
          alertaAlvoUid: 'alertaAlice001',
          autorIdPublico: alice,
          categoria: CategoriaAlertaSeguranca.protecaoPrecaria,
          detalhe: 'Chapeleta solta',
          accessToken: 'jwt-alice',
        );
        expect(
          fake.itensInseridos
              .firstWhere((i) => i.alertaAlvoUid == 'alertaAlice001' && i.tipo == TipoFilaInteracao.alertaSeguranca)
              .categoriaAlerta,
          CategoriaAlertaSeguranca.protecaoPrecaria,
        );
        await fake.excluirAlerta(
          alertaAlvoUid: 'alertaAlice001',
          autorIdPublico: alice,
          accessToken: 'jwt-alice',
        );
        expect(
          fake.itensInseridos.any(
            (i) =>
                i.tipo == TipoFilaInteracao.alertaSeguranca &&
                i.alertaAlvoUid == 'alertaAlice001',
          ),
          isFalse,
        );
      },
    );

    test(
      'rejeita leitura sem accessToken com 401 e consome filas determinísticas de erro',
      () async {
        final fake = ClienteInteracoesComunidadeFake();
        await expectLater(
          () => fake.buscarInteracoesRelacionadasAoAutor(accessToken: '   '),
          throwsA(
            isA<ExcecaoHttpInteracoesComunidade>()
                .having((e) => e.codigoStatusHttp, 'codigoStatusHttp', 401),
          ),
        );

        fake.filaErrosLeitura.add(StateError('erro leitura 1'));
        await expectLater(
          () => fake.buscarInteracoesRelacionadasAoAutor(accessToken: 'jwt'),
          throwsStateError,
        );

        fake.filaErrosInsercao.add(StateError('erro escrita 1'));
        await expectLater(
          () => fake.inserirInteracao(
            ItemFilaInteracao.votoGrau(
              picoId: pico,
              autorIdPublico: alice,
              autorNomePublico: 'Alice',
              escaladaUid: via,
              deltaGrau: 0,
            ),
          ),
          throwsStateError,
        );

        fake.erroSimulado = StateError('erro global');
        await expectLater(
          () => fake.buscarInteracoesRelacionadasAoAutor(accessToken: 'jwt'),
          throwsStateError,
        );
        await expectLater(
          () => fake.excluirComentario(
            comentarioId: 'c1',
            autorIdPublico: alice,
          ),
          throwsStateError,
        );
      },
    );
  });
}
