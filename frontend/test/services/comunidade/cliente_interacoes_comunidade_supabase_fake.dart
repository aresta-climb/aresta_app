// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:frontend/data/modelos/interacao_via.dart';
import 'package:frontend/data/modelos/item_fila_interacao.dart';
import 'package:frontend/services/comunidade/cliente_interacoes_comunidade_supabase.dart';

/// Biblioteca `test-only` de Fake determinístico em memória para [ClienteInteracoesComunidade].
///
/// Simula a tabela `public.interacoes_comunidade` do Supabase em memória (exigindo JWT na leitura
/// autenticada, aplicando filtro opcional de RLS por autor, inspecionando `accessToken` e permitindo
/// injeção determinística de falhas).
class ClienteInteracoesComunidadeFake implements ClienteInteracoesComunidade {
  final List<ItemFilaInteracao> _tabelaRemota = [];

  /// Fila opcional de erros consumidos sequencialmente a cada escrita ou mutação.
  final List<Object> filaErrosInsercao = [];

  /// Fila opcional de erros consumidos sequencialmente em [buscarInteracoesRelacionadasAoAutor].
  final List<Object> filaErrosLeitura = [];

  /// Último `accessToken` recebido em leitura, escrita ou mutação.
  String? ultimoAccessTokenInsercao;

  /// Total de chamadas efetivas a `inserirInteracao` (após verificação de erro).
  int chamadasInsercao = 0;

  /// Barreira assíncrona opcional acionada durante `inserirInteracao` antes da persistência na tabela simulada.
  Future<void> Function(ItemFilaInteracao item)? aoAntesDeInserir;

  /// Quando definido, simula a política RLS `Meus Alertas` filtrando linhas deste autor.
  String? autorAutenticadoRls;

  /// Quando definido, lança este erro nas consultas e escritas.
  Object? erroSimulado;

  /// Lista somente-leitura de todos os itens atualmente armazenados na tabela simulada.
  List<ItemFilaInteracao> get itensInseridos => List.unmodifiable(_tabelaRemota);

  /// Semeia itens previamente existentes no banco remoto.
  void semearItens(Iterable<ItemFilaInteracao> itens) {
    _tabelaRemota.addAll(itens);
  }

  void _consumirErroEscritaSeConfigurado() {
    if (filaErrosInsercao.isNotEmpty) {
      throw filaErrosInsercao.removeAt(0);
    }
    if (erroSimulado != null) {
      throw erroSimulado!;
    }
  }

  @override
  Future<List<ItemFilaInteracao>> buscarInteracoesRelacionadasAoAutor({
    required String accessToken,
  }) async {
    if (filaErrosLeitura.isNotEmpty) {
      throw filaErrosLeitura.removeAt(0);
    }
    if (erroSimulado != null) {
      throw erroSimulado!;
    }
    final tokenLimpo = accessToken.trim();
    if (tokenLimpo.isEmpty) {
      throw const ExcecaoHttpInteracoesComunidade(
        codigoStatusHttp: 401,
        message: 'Token JWT obrigatório.',
      );
    }
    ultimoAccessTokenInsercao = tokenLimpo;

    final autorRls = autorAutenticadoRls?.trim();
    if (autorRls == null || autorRls.isEmpty) {
      return List<ItemFilaInteracao>.unmodifiable(_tabelaRemota);
    }
    final alertasCriadosPeloAutor = _tabelaRemota
        .where(
          (i) =>
              i.tipo == TipoFilaInteracao.alertaSeguranca &&
              i.autorIdPublico == autorRls &&
              i.alertaAlvoUid != null,
        )
        .map((i) => i.alertaAlvoUid!)
        .toSet();
    return _tabelaRemota
        .where(
          (i) =>
              i.autorIdPublico == autorRls ||
              (i.tipo == TipoFilaInteracao.confirmacaoAlerta &&
                  alertasCriadosPeloAutor.contains(i.alertaAlvoUid)),
        )
        .toList(growable: false);
  }

  @override
  Future<void> inserirInteracao(
    ItemFilaInteracao item, {
    String? accessToken,
  }) async {
    _consumirErroEscritaSeConfigurado();
    chamadasInsercao++;
    ultimoAccessTokenInsercao = accessToken;
    final gancho = aoAntesDeInserir;
    if (gancho != null) {
      await gancho(item);
    }
    _tabelaRemota.add(item);
  }

  @override
  Future<void> atualizarComentario({
    required String comentarioId,
    required String autorIdPublico,
    required String novoTexto,
    String? accessToken,
  }) async {
    _consumirErroEscritaSeConfigurado();
    ultimoAccessTokenInsercao = accessToken;
    for (var i = 0; i < _tabelaRemota.length; i++) {
      final atual = _tabelaRemota[i];
      if (atual.tipo == TipoFilaInteracao.comentario &&
          atual.id == comentarioId.trim() &&
          atual.autorIdPublico == autorIdPublico.trim()) {
        _tabelaRemota[i] = atual.comTextoComentario(novoTexto);
      }
    }
  }

  @override
  Future<void> excluirComentario({
    required String comentarioId,
    required String autorIdPublico,
    String? accessToken,
  }) async {
    _consumirErroEscritaSeConfigurado();
    ultimoAccessTokenInsercao = accessToken;
    _tabelaRemota.removeWhere(
      (atual) =>
          atual.tipo == TipoFilaInteracao.comentario &&
          atual.id == comentarioId.trim() &&
          atual.autorIdPublico == autorIdPublico.trim(),
    );
  }

  @override
  Future<void> atualizarAlerta({
    required String alertaAlvoUid,
    required String autorIdPublico,
    required CategoriaAlertaSeguranca categoria,
    String? detalhe,
    String? accessToken,
  }) async {
    _consumirErroEscritaSeConfigurado();
    ultimoAccessTokenInsercao = accessToken;
    for (var i = 0; i < _tabelaRemota.length; i++) {
      final atual = _tabelaRemota[i];
      if (atual.tipo == TipoFilaInteracao.alertaSeguranca &&
          atual.alertaAlvoUid == alertaAlvoUid.trim() &&
          atual.autorIdPublico == autorIdPublico.trim()) {
        _tabelaRemota[i] = atual.comEdicaoAlerta(
          categoria: categoria,
          detalhe: detalhe,
        );
      }
    }
  }

  @override
  Future<void> excluirAlerta({
    required String alertaAlvoUid,
    required String autorIdPublico,
    String? accessToken,
  }) async {
    _consumirErroEscritaSeConfigurado();
    ultimoAccessTokenInsercao = accessToken;
    _tabelaRemota.removeWhere(
      (atual) =>
          atual.tipo == TipoFilaInteracao.alertaSeguranca &&
          atual.alertaAlvoUid == alertaAlvoUid.trim() &&
          atual.autorIdPublico == autorIdPublico.trim(),
    );
  }
}
