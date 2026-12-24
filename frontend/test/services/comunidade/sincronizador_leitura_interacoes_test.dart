// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/interacao_via.dart';
import 'package:frontend/data/modelos/item_fila_interacao.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';
import 'package:frontend/services/comunidade/armazenamento_fila_interacoes.dart';
import 'package:frontend/services/comunidade/cliente_fila_interacoes_supabase.dart';
import 'package:frontend/services/comunidade/despachante_fila_interacoes.dart';
import 'package:frontend/services/comunidade/sincronizador_leitura_interacoes.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../autenticacao/servico_autenticacao_fake.dart';

class _ClienteFilaLeituraFake implements ClienteFilaInteracoes {
  List<ItemFilaInteracao> itensAutor = const [];
  List<ItemFilaInteracao> itensVia = const [];
  List<ItemFilaInteracao> itensLote = const [];
  bool falharLeitura = false;

  @override
  Future<List<ItemFilaInteracao>> buscarInteracoesRelacionadasAoAutor(
    String autorIdPublico,
  ) async {
    if (falharLeitura) throw const SocketException('Sem rede');
    return itensAutor;
  }

  @override
  Future<List<ItemFilaInteracao>> buscarInteracoesPendentes(
    String escaladaUid,
  ) async {
    if (falharLeitura) throw const SocketException('Sem rede');
    return itensVia;
  }

  @override
  Future<List<ItemFilaInteracao>> buscarInteracoesPendentesEmLote(
    Iterable<String> escaladaUids,
  ) async {
    if (falharLeitura) throw const SocketException('Sem rede');
    return itensLote;
  }

  @override
  Future<void> inserirInteracao(
    ItemFilaInteracao item, {
    String? accessToken,
  }) async {}

  @override
  Future<void> atualizarComentario({
    required String comentarioId,
    required String autorIdPublico,
    required String novoTexto,
    String? accessToken,
  }) async {}

  @override
  Future<void> excluirComentario({
    required String comentarioId,
    required String autorIdPublico,
    String? accessToken,
  }) async {}

  @override
  Future<void> atualizarAlerta({
    required String alertaAlvoUid,
    required String autorIdPublico,
    required CategoriaAlertaSeguranca categoria,
    String? detalhe,
    String? accessToken,
  }) async {}

  @override
  Future<void> excluirAlerta({
    required String alertaAlvoUid,
    required String autorIdPublico,
    String? accessToken,
  }) async {}
}

void main() {
  const uidVia = 'v1a2b3c4d5e6f7';
  const uidAutor = 'a1b2c3d4e5f6g7';

  Future<
    ({
      ArmazenamentoFilaInteracoes armazenamento,
      DespachanteFilaInteracoes despachante,
      SincronizadorLeituraInteracoes sincronizador,
    })
  >
  criarCenario() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repoCad = RepositorioCadernetaLocal(preferencias: prefs);
    await repoCad.inicializar();
    final authFake = ServicoAutenticacaoFake(repositorio: repoCad);
    final armazenamento = ArmazenamentoFilaInteracoes(preferencias: prefs);
    final despachante = DespachanteFilaInteracoes(
      repositorioCaderneta: repoCad,
      servicoAutenticacao: authFake,
      armazenamentoFila: armazenamento,
    );
    final sincronizador = SincronizadorLeituraInteracoes(
      armazenamentoFila: armazenamento,
      despachante: despachante,
    );
    return (
      armazenamento: armazenamento,
      despachante: despachante,
      sincronizador: sincronizador,
    );
  }

  test('sincroniza alertas do autor e retorna false em erro de rede', () async {
    final c = await criarCenario();
    final cliente = _ClienteFilaLeituraFake()
      ..itensAutor = [
        ItemFilaInteracao.alertaSeguranca(
          autorIdPublico: uidAutor,
          autorNomePublico: 'Ana',
          escaladaUid: uidVia,
          alertaAlvoUid: 'al123456789012',
          categoriaAlerta: CategoriaAlertaSeguranca.fauna,
        ),
      ];

    expect(
      await c.sincronizador.sincronizarMeusAlertasContribuidos(
        cliente: cliente,
        autorId: uidAutor,
      ),
      isTrue,
    );
    expect(c.armazenamento.eventosAlertasPorVia[uidVia], hasLength(1));

    cliente.falharLeitura = true;
    expect(
      await c.sincronizador.sincronizarMeusAlertasContribuidos(
        cliente: cliente,
        autorId: uidAutor,
      ),
      isFalse,
    );
  });

  test('sincroniza escalada única consolidando votos e trata falha de rede', () async {
    final c = await criarCenario();
    final cliente = _ClienteFilaLeituraFake()
      ..itensVia = [
        ItemFilaInteracao.votoGrau(
          autorIdPublico: uidAutor,
          autorNomePublico: 'Ana',
          escaladaUid: uidVia,
          deltaGrau: 1,
        ),
      ];

    final res = await c.sincronizador.sincronizarEscalada(
      cliente: cliente,
      uidVia: uidVia,
      avataresPorAutor: const {},
    );
    expect(res, isNotNull);
    expect(res!.votosPorAutor[uidAutor]?.deltaGrau, 1);

    cliente.falharLeitura = true;
    expect(
      await c.sincronizador.sincronizarEscalada(
        cliente: cliente,
        uidVia: uidVia,
        avataresPorAutor: const {},
      ),
      isNull,
    );
  });

  test('sincroniza escaladas em lote preservando consenso existente e trata falha', () async {
    final c = await criarCenario();
    final cliente = _ClienteFilaLeituraFake()
      ..itensLote = [
        ItemFilaInteracao.comentario(
          id: 'c-1',
          autorIdPublico: uidAutor,
          autorNomePublico: 'Ana',
          escaladaUid: uidVia,
          textoComentario: 'Via seca',
        ),
      ];

    expect(
      await c.sincronizador.sincronizarEscaladasEmLote(
        cliente: cliente,
        escaladaUids: const ['invalido'],
        dadosAtuais: const {},
        avataresPorAutor: const {},
      ),
      isNull,
    );

    final lote = await c.sincronizador.sincronizarEscaladasEmLote(
      cliente: cliente,
      escaladaUids: const [uidVia],
      dadosAtuais: const {},
      avataresPorAutor: const {},
    );
    expect(lote?[uidVia]?.comentarios, hasLength(1));

    cliente.falharLeitura = true;
    expect(
      await c.sincronizador.sincronizarEscaladasEmLote(
        cliente: cliente,
        escaladaUids: const [uidVia],
        dadosAtuais: const {},
        avataresPorAutor: const {},
      ),
      isNull,
    );
  });

  test('hidrata dados da via a partir do cache local de alertas', () async {
    final c = await criarCenario();
    expect(
      c.sincronizador.hidratarDadosViaAPartirCacheAlertas(
        uidVia: uidVia,
        avataresPorAutor: const {},
      ),
      isNull,
    );

    await c.armazenamento.adicionarEventoAlerta(
      ItemFilaInteracao.alertaSeguranca(
        autorIdPublico: uidAutor,
        autorNomePublico: 'Ana',
        escaladaUid: uidVia,
        alertaAlvoUid: 'al123456789012',
        categoriaAlerta: CategoriaAlertaSeguranca.rochaAgarraInstavel,
      ),
    );
    final hidratado = c.sincronizador.hidratarDadosViaAPartirCacheAlertas(
      uidVia: uidVia,
      avataresPorAutor: const {},
    );
    expect(hidratado?.alertasAtivos, hasLength(1));
  });
}
