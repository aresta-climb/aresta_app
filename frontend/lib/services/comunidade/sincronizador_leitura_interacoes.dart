// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import '../../data/modelos/interacao_via.dart';
import '../../data/modelos/item_fila_interacao.dart';
import '../../data/modelos/mutacao_fila_interacao.dart';
import '../../utils/gerador_uid.dart';
import 'armazenamento_fila_interacoes.dart';
import 'cliente_fila_interacoes_supabase.dart';
import 'despachante_fila_interacoes.dart';

/// Resultado consolidado da sincronização remota de uma via.
typedef ResultadoSyncEscalada = ({
  DadosComunidadeVia dados,
  Map<String, ({int? deltaGrau, int? grauSugerido})> votosPorAutor,
});

/// Coordena consultas remotas e hidratação de interações comunitárias combinando
/// a resposta do servidor com itens e mutações ainda pendentes na fila offline.
class SincronizadorLeituraInteracoes {
  final ArmazenamentoFilaInteracoes _armazenamentoFila;
  final DespachanteFilaInteracoes _despachante;

  /// Cria uma instância de [SincronizadorLeituraInteracoes].
  SincronizadorLeituraInteracoes({
    required ArmazenamentoFilaInteracoes armazenamentoFila,
    required DespachanteFilaInteracoes despachante,
  }) : _armazenamentoFila = armazenamentoFila,
       _despachante = despachante;

  /// Aplica mutações locais pendentes sobre [eventos] da via e ordena cronologicamente.
  List<ItemFilaInteracao> ordenarComMutacoesDaVia(
    String uidVia,
    Iterable<ItemFilaInteracao> eventos,
  ) => aplicarMutacoesSobreItens(
    eventos,
    _despachante.mutacoesPendentes.where((m) => m.escaladaUid == uidVia),
  )..sort((a, b) => a.criadoEm.compareTo(b.criadoEm));

  /// Sincroniza com o servidor todos os alertas criados ou confirmados por [autorId].
  Future<bool> sincronizarMeusAlertasContribuidos({
    required ClienteFilaInteracoes cliente,
    required String autorId,
  }) async {
    await _despachante.drenar(cliente);
    try {
      final remotos = await cliente.buscarInteracoesRelacionadasAoAutor(
        autorId,
      );
      await _armazenamentoFila.substituirTodosEventosAlertas(
        aplicarMutacoesSobreItens(remotos, _despachante.mutacoesPendentes),
      );
      return true;
    } catch (e, stackTrace) {
      DespachanteFilaInteracoes.registrarFalhaRede(
        'Falha ao sincronizar alertas contribuídos da Caderneta',
        e,
        stackTrace,
      );
      return false;
    }
  }

  /// Sincroniza a via [uidVia], retornando os dados comunitários e mapa de votos consolidados.
  Future<ResultadoSyncEscalada?> sincronizarEscalada({
    required ClienteFilaInteracoes cliente,
    required String uidVia,
    required Map<String, String> avataresPorAutor,
    int? codigoGrauOficial,
    bool ehBoulder = false,
  }) async {
    await _despachante.drenar(cliente);
    try {
      final remotos = await cliente.buscarInteracoesPendentes(uidVia);
      final combinados = ordenarComMutacoesDaVia(uidVia, [
        ...remotos,
        ..._despachante.itensPendentes.where((i) => i.escaladaUid == uidVia),
      ]);
      final votos = <String, ({int? deltaGrau, int? grauSugerido})>{
        for (final i in combinados)
          if (i.tipo == TipoFilaInteracao.votoGrau &&
              (i.tipoAscensao == null || i.tipoAscensao!.isCadena))
            i.autorIdPublico: (
              deltaGrau: i.deltaGrau,
              grauSugerido: i.grauSugerido,
            ),
      };
      _armazenamentoFila.atualizarEventosDaVia(uidVia, combinados);
      await _armazenamentoFila.persistirMemoriaAlertas();
      final dados = consolidarItensFilaEmDadosComunidade(
        combinados,
        codigoGrauOficial: codigoGrauOficial,
        ehBoulder: ehBoulder,
        avataresPorAutor: avataresPorAutor,
      );
      return (dados: dados, votosPorAutor: votos);
    } catch (e, stackTrace) {
      DespachanteFilaInteracoes.registrarFalhaRede(
        'Falha ao consultar fila_interacoes para $uidVia',
        e,
        stackTrace,
      );
      return null;
    }
  }

  /// Sincroniza em lote múltiplas vias válidas e devolve o mapa consolidado por UID.
  Future<Map<String, DadosComunidadeVia>?> sincronizarEscaladasEmLote({
    required ClienteFilaInteracoes cliente,
    required Iterable<String> escaladaUids,
    required Map<String, DadosComunidadeVia> dadosAtuais,
    required Map<String, String> avataresPorAutor,
  }) async {
    final uidsValidos = escaladaUids
        .map((u) => u.trim())
        .where(validarUid)
        .toSet()
        .toList(growable: false);
    if (uidsValidos.isEmpty) return null;

    await _despachante.drenar(cliente);
    try {
      final remotos = await cliente.buscarInteracoesPendentesEmLote(
        uidsValidos,
      );
      final porVia = <String, List<ItemFilaInteracao>>{
        for (final uid in uidsValidos) uid: <ItemFilaInteracao>[],
      };
      for (final i in remotos) {
        porVia[i.escaladaUid]?.add(i);
      }
      for (final p in _despachante.itensPendentes) {
        porVia[p.escaladaUid]?.add(p);
      }
      final resultado = <String, DadosComunidadeVia>{};
      for (final e in porVia.entries) {
        final itens = ordenarComMutacoesDaVia(e.key, e.value);
        _armazenamentoFila.atualizarEventosDaVia(e.key, itens);
        final cons = consolidarItensFilaEmDadosComunidade(
          itens,
          ehBoulder: false,
          avataresPorAutor: avataresPorAutor,
        );
        final ant = dadosAtuais[e.key];
        resultado[e.key] = DadosComunidadeVia(
          consensoGrau: ant != null && ant.consensoGrau.possuiVotos
              ? ant.consensoGrau
              : cons.consensoGrau,
          alertasAtivos: cons.alertasAtivos,
          comentarios: cons.comentarios,
        );
      }
      await _armazenamentoFila.persistirMemoriaAlertas();
      return resultado;
    } catch (e, stackTrace) {
      DespachanteFilaInteracoes.registrarFalhaRede(
        'Falha ao consultar fila_interacoes em lote (${uidsValidos.length} vias)',
        e,
        stackTrace,
      );
      return null;
    }
  }

  /// Reconstrói [DadosComunidadeVia] de uma via a partir do cache local de alertas e fila pendente.
  DadosComunidadeVia? hidratarDadosViaAPartirCacheAlertas({
    required String uidVia,
    required Map<String, String> avataresPorAutor,
  }) {
    final evs = [
      ...?_armazenamentoFila.eventosAlertasPorVia[uidVia],
      ..._despachante.itensPendentes.where((i) => i.escaladaUid == uidVia),
    ];
    if (evs.isEmpty) return null;
    return consolidarItensFilaEmDadosComunidade(
      aplicarMutacoesSobreItens(evs, _despachante.mutacoesPendentes),
      ehBoulder: false,
      avataresPorAutor: avataresPorAutor,
    );
  }
}
