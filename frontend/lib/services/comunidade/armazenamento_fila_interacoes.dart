// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/modelos/item_fila_interacao.dart';
import '../../data/modelos/mutacao_fila_interacao.dart';
import '../firebase/app_logger.dart';

/// Registro persistido de um [ItemFilaInteracao] já aceito pelo PostgREST (`2xx`)
/// mantido em overlay otimista local até que o snapshot público do R2 (`gerado_em >= enviadoEm`)
/// reflita a contribuição no pacote do pico.
@immutable
class ItemOtimistaConfirmado {
  /// Interação original confirmada no Supabase.
  final ItemFilaInteracao item;

  /// Instante UTC em que o PostgREST confirmou o envio (`2xx`).
  final DateTime enviadoEm;

  /// Cria uma instância imutável de [ItemOtimistaConfirmado].
  ItemOtimistaConfirmado({
    required this.item,
    required DateTime enviadoEm,
  }) : enviadoEm = enviadoEm.toUtc();

  /// Reconstrói [ItemOtimistaConfirmado] a partir de JSON persistido em disco.
  factory ItemOtimistaConfirmado.fromJson(Map<String, dynamic> json) {
    final brutoItem = json['item'];
    final brutoEnviadoEm = json['enviado_em'];
    if (brutoItem is! Map<String, dynamic> || brutoEnviadoEm is! String) {
      throw const FormatException(
        'Estrutura inválida em ItemOtimistaConfirmado.',
      );
    }
    return ItemOtimistaConfirmado(
      item: ItemFilaInteracao.fromJson(brutoItem),
      enviadoEm: DateTime.parse(brutoEnviadoEm).toUtc(),
    );
  }

  /// Serializa a entrada para persistência local no `SharedPreferences`.
  Map<String, dynamic> toJson() => <String, dynamic>{
    'item': item.toJson(incluirAvatarLocal: true),
    'enviado_em': enviadoEm.toUtc().toIso8601String(),
  };
}

/// Registro persistido de uma [MutacaoFilaInteracao] (`PATCH`/`DELETE`) já confirmada pelo
/// PostgREST (`2xx`), mantida em overlay otimista com seu próprio [enviadoEm] para impedir
/// ressurreição de conteúdo caso um snapshot intermediário do R2 ainda não contenha a mutação.
@immutable
class MutacaoOtimistaConfirmada {
  /// Mutação de edição ou exclusão já efetivada no Supabase.
  final MutacaoFilaInteracao mutacao;

  /// Instante UTC em que o PostgREST confirmou a mutação (`2xx`).
  final DateTime enviadoEm;

  /// Cria uma instância imutável de [MutacaoOtimistaConfirmada].
  MutacaoOtimistaConfirmada({
    required this.mutacao,
    required DateTime enviadoEm,
  }) : enviadoEm = enviadoEm.toUtc();

  /// Reconstrói [MutacaoOtimistaConfirmada] a partir de JSON persistido em disco.
  factory MutacaoOtimistaConfirmada.fromJson(Map<String, dynamic> json) {
    final brutoMutacao = json['mutacao'];
    final brutoEnviadoEm = json['enviado_em'];
    if (brutoMutacao is! Map<String, dynamic> || brutoEnviadoEm is! String) {
      throw const FormatException(
        'Estrutura inválida em MutacaoOtimistaConfirmada.',
      );
    }
    return MutacaoOtimistaConfirmada(
      mutacao: MutacaoFilaInteracao.fromJson(brutoMutacao),
      enviadoEm: DateTime.parse(brutoEnviadoEm).toUtc(),
    );
  }

  /// Serializa a entrada para persistência local no `SharedPreferences`.
  Map<String, dynamic> toJson() => <String, dynamic>{
    'mutacao': mutacao.toJson(),
    'enviado_em': enviadoEm.toUtc().toIso8601String(),
  };
}

/// Adaptador dedicado à persistência local da fila de envio offline (*outbox*),
/// do overlay otimista confirmado (janela de publicação no R2) e do cache local
/// de alertas da Caderneta via [SharedPreferences].
class ArmazenamentoFilaInteracoes {
  /// Chave de armazenamento persistente da fila de interações pendentes.
  static const String chaveFilaPendente = 'fila_pendente_interacoes_via_v1';

  /// Chave de armazenamento persistente das edições e exclusões pendentes de envio.
  static const String chaveMutacoesPendentes =
      'fila_mutacoes_interacoes_via_v1';

  /// Chave de cache local dos eventos de alerta ligados ao perfil para leitura offline na Caderneta.
  static const String chaveCacheAlertasUsuario =
      'cache_alertas_usuario_caderneta_v1';

  /// Chave do overlay otimista de inserções já confirmadas no Supabase aguardando snapshot R2.
  static const String chaveItensOtimistasConfirmados =
      'overlay_otimista_itens_comunidade_v1';

  /// Chave do overlay otimista de mutações (`PATCH`/`DELETE`) já confirmadas aguardando snapshot R2.
  static const String chaveMutacoesOtimistasConfirmadas =
      'overlay_otimista_mutacoes_comunidade_v1';

  SharedPreferences? _preferencias;
  final Map<String, List<ItemFilaInteracao>> _eventosAlertasPorVia = {};

  /// Cria uma instância de [ArmazenamentoFilaInteracoes].
  ArmazenamentoFilaInteracoes({SharedPreferences? preferencias})
    : _preferencias = preferencias;

  /// Eventos de alertas de segurança cacheados localmente por `escaladaUid`.
  Map<String, List<ItemFilaInteracao>> get eventosAlertasPorVia =>
      _eventosAlertasPorVia;

  Future<SharedPreferences> _obterPrefs() async =>
      _preferencias ??= await SharedPreferences.getInstance();

  Future<List<T>> _carregarListaJson<T>(
    String chave,
    T Function(Map<String, dynamic>) decodificador, {
    bool permitirDescarteLegadoSemPicoId = false,
  }) async {
    final prefs = await _obterPrefs();
    final bruto = prefs.getString(chave);
    if (bruto == null || bruto.isEmpty) {
      return const [];
    }

    final Object? decodificado;
    try {
      decodificado = jsonDecode(bruto);
    } catch (erro, stackTrace) {
      AppLogger.instance.logError(
        'JSON raiz corrompido ao carregar $chave',
        error: erro,
        stackTrace: stackTrace,
      );
      return const [];
    }

    if (decodificado is! List<dynamic>) {
      AppLogger.instance.logError(
        'Formato raiz inesperado ao carregar $chave (esperada lista JSON)',
        error: FormatException(
          'Esperada List<dynamic> em $chave, recebido ${decodificado.runtimeType}.',
        ),
        stackTrace: StackTrace.current,
      );
      return const [];
    }

    final resultado = <T>[];
    for (final entrada in decodificado) {
      if (entrada is! Map<String, dynamic>) {
        AppLogger.instance.logError(
          'Entrada não-objeto descartada ao carregar $chave',
          error: FormatException(
            'Esperado Map<String, dynamic> em $chave, recebido ${entrada.runtimeType}.',
          ),
          stackTrace: StackTrace.current,
        );
        continue;
      }
      try {
        resultado.add(decodificador(entrada));
      } on FormatException catch (erro, stackTrace) {
        if (permitirDescarteLegadoSemPicoId && entrada['pico_id'] == null) {
          AppLogger.instance.logAviso(
            'Entrada legada pré-PEA-0037 sem pico_id descartada em $chave: ${erro.message}',
            origem: 'comunidade',
            acao: 'entrada_legada_descartada',
          );
        } else {
          AppLogger.instance.logError(
            'Entrada malformada descartada ao carregar $chave',
            error: erro,
            stackTrace: stackTrace,
          );
        }
      } catch (erro, stackTrace) {
        AppLogger.instance.logError(
          'Falha ao desserializar entrada em $chave',
          error: erro,
          stackTrace: stackTrace,
        );
      }
    }
    return List.unmodifiable(resultado);
  }

  Future<void> _salvarListaJson<T>(
    String chave,
    List<T> itens,
    Map<String, dynamic> Function(T) serializador,
  ) async {
    final prefs = await _obterPrefs();
    if (itens.isEmpty) {
      await prefs.remove(chave);
      return;
    }
    final serializado = jsonEncode(
      itens.map(serializador).toList(growable: false),
    );
    await prefs.setString(chave, serializado);
  }

  /// Carrega os itens pendentes salvos em disco, isolando entradas legadas ou corrompidas.
  Future<List<ItemFilaInteracao>> carregarItensPendentes() =>
      _carregarListaJson(
        chaveFilaPendente,
        ItemFilaInteracao.fromJson,
        permitirDescarteLegadoSemPicoId: true,
      );

  /// Salva a lista atualizada de [itens] pendentes em disco (removendo a chave quando vazia).
  Future<void> salvarItensPendentes(List<ItemFilaInteracao> itens) =>
      _salvarListaJson(
        chaveFilaPendente,
        itens,
        (i) => i.toJson(incluirAvatarLocal: true),
      );

  /// Carrega o histórico local de alertas criados/confirmados pelo usuário para a Caderneta offline.
  Future<List<ItemFilaInteracao>> carregarCacheAlertasUsuario() =>
      _carregarListaJson(
        chaveCacheAlertasUsuario,
        ItemFilaInteracao.fromJson,
        permitirDescarteLegadoSemPicoId: true,
      );

  /// Persiste em disco os eventos de alertas criados/confirmados pelo usuário para acesso offline.
  Future<void> salvarCacheAlertasUsuario(List<ItemFilaInteracao> itens) =>
      _salvarListaJson(
        chaveCacheAlertasUsuario,
        itens,
        (i) => i.toJson(incluirAvatarLocal: true),
      );

  /// Carrega o overlay otimista de inserções já confirmadas no Supabase.
  Future<List<ItemOtimistaConfirmado>> carregarItensOtimistasConfirmados() =>
      _carregarListaJson(
        chaveItensOtimistasConfirmados,
        ItemOtimistaConfirmado.fromJson,
      );

  /// Persiste o overlay otimista de inserções confirmadas em disco.
  Future<void> salvarItensOtimistasConfirmados(
    List<ItemOtimistaConfirmado> itens,
  ) => _salvarListaJson(
    chaveItensOtimistasConfirmados,
    itens,
    (i) => i.toJson(),
  );

  /// Carrega o overlay otimista de mutações (`PATCH`/`DELETE`) já confirmadas no Supabase.
  Future<List<MutacaoOtimistaConfirmada>>
  carregarMutacoesOtimistasConfirmadas() => _carregarListaJson(
    chaveMutacoesOtimistasConfirmadas,
    MutacaoOtimistaConfirmada.fromJson,
  );

  /// Persiste o overlay otimista de mutações confirmadas em disco.
  Future<void> salvarMutacoesOtimistasConfirmadas(
    List<MutacaoOtimistaConfirmada> mutacoes,
  ) => _salvarListaJson(
    chaveMutacoesOtimistasConfirmadas,
    mutacoes,
    (m) => m.toJson(),
  );

  /// Expurga entradas do overlay otimista de [picoId] cujo `enviadoEm <= corteUtc`
  /// (`!enviadoEm.isAfter(corteUtc)`), preservando demais picos e ações posteriores ao snapshot.
  Future<
    ({
      List<ItemOtimistaConfirmado> itens,
      List<MutacaoOtimistaConfirmada> mutacoes,
    })
  >
  expurgarOtimismoAte(String picoId, DateTime corteUtc) async {
    final corte = corteUtc.toUtc();
    final itensAtuais = await carregarItensOtimistasConfirmados();
    final mutacoesAtuais = await carregarMutacoesOtimistasConfirmadas();

    final itensRestantes = itensAtuais
        .where((e) => e.item.picoId != picoId || e.enviadoEm.isAfter(corte))
        .toList(growable: false);
    final mutacoesRestantes = mutacoesAtuais
        .where((e) => e.mutacao.picoId != picoId || e.enviadoEm.isAfter(corte))
        .toList(growable: false);

    if (itensRestantes.length != itensAtuais.length) {
      await salvarItensOtimistasConfirmados(itensRestantes);
    }
    if (mutacoesRestantes.length != mutacoesAtuais.length) {
      await salvarMutacoesOtimistasConfirmadas(mutacoesRestantes);
    }
    return (itens: itensRestantes, mutacoes: mutacoesRestantes);
  }

  /// Hidrata em memória [_eventosAlertasPorVia] a partir do disco.
  Future<void> hidratarMemoriaAlertas() async {
    for (final ev in await carregarCacheAlertasUsuario()) {
      _eventosAlertasPorVia
          .putIfAbsent(ev.escaladaUid, () => <ItemFilaInteracao>[])
          .add(ev);
    }
  }

  /// Substitui todos os eventos de alertas em memória e persiste em disco.
  Future<void> substituirTodosEventosAlertas(
    Iterable<ItemFilaInteracao> itens,
  ) async {
    _eventosAlertasPorVia.clear();
    for (final item in itens) {
      _eventosAlertasPorVia
          .putIfAbsent(item.escaladaUid, () => <ItemFilaInteracao>[])
          .add(item);
    }
    await persistirMemoriaAlertas();
  }

  /// Adiciona um evento local de alerta em memória e persiste em disco.
  Future<void> adicionarEventoAlerta(ItemFilaInteracao evento) async {
    _eventosAlertasPorVia
        .putIfAbsent(evento.escaladaUid, () => <ItemFilaInteracao>[])
        .add(evento);
    await persistirMemoriaAlertas();
  }

  /// Aplica uma mutação de alerta em memória para [uidVia] e persiste em disco.
  Future<void> aplicarMutacaoAlertaNaVia(
    String uidVia,
    MutacaoFilaInteracao mutacao,
  ) async {
    final existentes = _eventosAlertasPorVia[uidVia];
    if (existentes == null) return;
    final filtrados = aplicarMutacoesSobreItens(existentes, [mutacao]);
    if (filtrados.isEmpty) {
      _eventosAlertasPorVia.remove(uidVia);
    } else {
      _eventosAlertasPorVia[uidVia] = filtrados;
    }
    await persistirMemoriaAlertas();
  }

  /// Persiste em disco o mapa [_eventosAlertasPorVia] atual.
  Future<void> persistirMemoriaAlertas() => salvarCacheAlertasUsuario([
    for (final lista in _eventosAlertasPorVia.values) ...lista,
  ]);

  /// Carrega as mutações de edição/exclusão retidas offline, isolando entradas legadas ou corrompidas.
  Future<List<MutacaoFilaInteracao>> carregarMutacoesPendentes() =>
      _carregarListaJson(
        chaveMutacoesPendentes,
        MutacaoFilaInteracao.fromJson,
        permitirDescarteLegadoSemPicoId: true,
      );

  /// Salva as mutações de edição/exclusão pendentes em disco (removendo a chave quando vazia).
  Future<void> salvarMutacoesPendentes(List<MutacaoFilaInteracao> mutacoes) =>
      _salvarListaJson(chaveMutacoesPendentes, mutacoes, (m) => m.toJson());

  /// Remove integralmente a fila offline persistida em disco.
  Future<void> limparFila() async {
    final prefs = await _obterPrefs();
    await prefs.remove(chaveFilaPendente);
    await prefs.remove(chaveMutacoesPendentes);
  }

  /// Remove do disco e da memória todos os itens pendentes, mutações, overlay otimista e cache de alertas de [autorIdPublico].
  Future<void> expurgarDadosDoAutor(String autorIdPublico) async {
    final alvo = autorIdPublico.trim();
    if (alvo.isEmpty) return;

    final itensRestantes = (await carregarItensPendentes())
        .where((i) => i.autorIdPublico != alvo)
        .toList(growable: false);
    await salvarItensPendentes(itensRestantes);

    final mutacoesRestantes = (await carregarMutacoesPendentes())
        .where((m) => m.autorIdPublico != alvo)
        .toList(growable: false);
    await salvarMutacoesPendentes(mutacoesRestantes);

    final itensOtimistasRestantes = (await carregarItensOtimistasConfirmados())
        .where((e) => e.item.autorIdPublico != alvo)
        .toList(growable: false);
    await salvarItensOtimistasConfirmados(itensOtimistasRestantes);

    final mutacoesOtimistasRestantes =
        (await carregarMutacoesOtimistasConfirmadas())
            .where((e) => e.mutacao.autorIdPublico != alvo)
            .toList(growable: false);
    await salvarMutacoesOtimistasConfirmadas(mutacoesOtimistasRestantes);

    for (final uidVia in _eventosAlertasPorVia.keys.toList(growable: false)) {
      final filtrados = _eventosAlertasPorVia[uidVia]!
          .where((ev) => ev.autorIdPublico != alvo)
          .toList();
      if (filtrados.isEmpty) {
        _eventosAlertasPorVia.remove(uidVia);
      } else {
        _eventosAlertasPorVia[uidVia] = filtrados;
      }
    }
    final cacheRestante = (await carregarCacheAlertasUsuario())
        .where((ev) => ev.autorIdPublico != alvo)
        .toList(growable: false);
    await salvarCacheAlertasUsuario(cacheRestante);
  }

  /// Remove todas as chaves de fila, overlay otimista e cache comunitário da conta em disco e memória.
  Future<void> limparTodosDadosConta() async {
    _eventosAlertasPorVia.clear();
    final prefs = await _obterPrefs();
    await prefs.remove(chaveFilaPendente);
    await prefs.remove(chaveMutacoesPendentes);
    await prefs.remove(chaveCacheAlertasUsuario);
    await prefs.remove(chaveItensOtimistasConfirmados);
    await prefs.remove(chaveMutacoesOtimistasConfirmadas);
  }
}
