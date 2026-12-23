// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../aresta_api/proto/generated/croqui.pb.dart';
import '../../utils/formatador_escalada.dart' as formatador_escalada;
import '../firebase/app_logger.dart';
import '../repositorio_dataset.dart';
import 'repositorio_caderneta.dart';

class _DadosEscaladaCatalogo {
  final String nome;
  final String? grau;
  final String croquiUid;

  const _DadosEscaladaCatalogo({
    required this.nome,
    required this.grau,
    required this.croquiUid,
  });

  bool equivalenteA(_DadosEscaladaCatalogo outro) =>
      nome == outro.nome &&
      grau == outro.grau &&
      croquiUid == outro.croquiUid;
}

/// Ponte reativa entre a [RepositorioCaderneta] e o catálogo local de escaladas.
///
/// Hidrata assincronamente nomes de vias, graduações normalizadas para a pirâmide
/// esportiva e contagem de picos distintos a partir do `catalogo.db` ([RepositorioCatalogo]),
/// utilizando os croquis carregados em memória no [DatasetRepository] como fallback
/// síncrono imediato para funcionamento offline e em sessões online sob demanda.
class CatalogoViasCaderneta extends ChangeNotifier {
  final RepositorioCaderneta _repositorioCaderneta;
  final DatasetRepository? _datasetRepo;
  final RepositorioCatalogo? _catalogo;

  final Map<String, _DadosEscaladaCatalogo> _cacheCatalogo = {};
  int? _versaoCatalogoHidratada;
  Future<void>? _atualizacaoEmVoo;
  bool _reexecutarAposVoo = false;
  bool _descartado = false;

  /// Cria o índice reativo de vias e inicia a escuta da caderneta e do catálogo local.
  CatalogoViasCaderneta({
    required RepositorioCaderneta repositorioCaderneta,
    RepositorioCatalogo? repositorioCatalogo,
    DatasetRepository? datasetRepo,
  }) : _repositorioCaderneta = repositorioCaderneta,
       _datasetRepo = datasetRepo,
       _catalogo = repositorioCatalogo ?? datasetRepo?.repositorioCatalogo {
    _repositorioCaderneta.cadenasNotifier.addListener(_aoMudarFonteDeDados);
    _catalogo?.versaoNotificador.addListener(_aoMudarFonteDeDados);
    _datasetRepo?.activeDataset.addListener(_aoMudarFonteDeDados);
    AppLogger.instance.supervisionar(
      atualizar(),
      '[CatalogoViasCaderneta] Falha ao hidratar vias do catálogo',
    );
  }

  /// Normaliza strings brutas de graduação vindas do catálogo SQLite ou de Protobufs
  /// delegando ao utilitário [formatador_escalada.normalizarGrauEscalada].
  static String? normalizarGrauEscalada(
    String? grauBruto, {
    String? tipoEscalada,
  }) => formatador_escalada.normalizarGrauEscalada(
    grauBruto,
    tipoEscalada: tipoEscalada,
  );

  void _aoMudarFonteDeDados() {
    if (_descartado) return;
    notifyListeners();
    AppLogger.instance.supervisionar(
      atualizar(),
      '[CatalogoViasCaderneta] Falha ao atualizar vias do catálogo',
    );
  }

  /// Sincroniza o cache em memória com os registros do SQLite (`catalogo.db`)
  /// para todos os `escaladaUid` presentes na caderneta do usuário, coalescendo chamadas concorrentes.
  Future<void> atualizar() {
    if (_catalogo == null || _descartado) return Future<void>.value();
    if (_atualizacaoEmVoo != null) {
      _reexecutarAposVoo = true;
      return _atualizacaoEmVoo!;
    }
    return _atualizacaoEmVoo = _executarCicloAtualizacao();
  }

  Future<void> _executarCicloAtualizacao() async {
    try {
      do {
        _reexecutarAposVoo = false;
        await _atualizarUmaPassada();
      } while (_reexecutarAposVoo && !_descartado);
    } finally {
      _atualizacaoEmVoo = null;
    }
  }

  Future<void> _atualizarUmaPassada() async {
    final catalogo = _catalogo;
    if (catalogo == null || _descartado) return;

    final versaoAtual = catalogo.versaoNotificador.value;
    final invalidarCache = _versaoCatalogoHidratada != versaoAtual;
    final proximoCache = invalidarCache
        ? <String, _DadosEscaladaCatalogo>{}
        : Map<String, _DadosEscaladaCatalogo>.from(_cacheCatalogo);

    final uidsDistintos = _repositorioCaderneta.cadenasNotifier.value
        .map((c) => c.escaladaUid)
        .where((uid) => uid.isNotEmpty)
        .toSet();

    var alterou = invalidarCache && _cacheCatalogo.isNotEmpty;

    final uidsFaltantes = uidsDistintos
        .where((uid) => !proximoCache.containsKey(uid))
        .toList(growable: false);
    if (uidsFaltantes.isNotEmpty) {
      final itensPorUid = await catalogo.obterItensPorUids(uidsFaltantes);
      if (_descartado) return;
      for (final uid in uidsFaltantes) {
        final item = itensPorUid[uid];
        if (item == null) continue;
        final novo = _DadosEscaladaCatalogo(
          nome: item.nome,
          grau: normalizarGrauEscalada(
            item.escaladaGrau,
            tipoEscalada: item.escaladaTipo,
          ),
          croquiUid: item.croquiUid,
        );
        final anterior = _cacheCatalogo[uid];
        if (anterior == null || !anterior.equivalenteA(novo)) {
          alterou = true;
        }
        proximoCache[uid] = novo;
      }
    }

    _cacheCatalogo
      ..clear()
      ..addAll(proximoCache);
    _versaoCatalogoHidratada = versaoAtual;

    if (alterou) {
      notifyListeners();
    }
  }

  _DadosEscaladaCatalogo? _buscarDadosEscalada(String escaladaUid) {
    return _cacheCatalogo[escaladaUid] ??
        _buscarEmCroquisCarregados(escaladaUid);
  }

  _DadosEscaladaCatalogo? _buscarEmCroquisCarregados(String escaladaUid) {
    final repo = _datasetRepo;
    if (repo == null) return null;

    final croquis = <Croqui>[
      ...repo.gerenciadorSessaoOnline.croquisEmMemoria.values,
      ...?repo.activeDataset.value?.croquisBaixados,
    ];

    final localizacao = formatador_escalada.localizarEscaladaPorUidEmCroquis(
      escaladaUid,
      croquis,
    );
    if (localizacao == null) return null;

    return _DadosEscaladaCatalogo(
      nome: formatador_escalada.obterNomeEscalada(localizacao.escalada),
      grau: normalizarGrauEscalada(
        formatador_escalada.obterTextoGrauEscalada(localizacao.escalada),
      ),
      croquiUid: localizacao.croquiUid,
    );
  }

  /// Retorna o nome legível da via ou bloco correspondente a [escaladaUid],
  /// ou `null` caso não conste no catálogo local nem nos croquis carregados.
  String? obterNomeDaVia(String escaladaUid) =>
      _buscarDadosEscalada(escaladaUid)?.nome;

  /// Retorna a graduação normalizada da via ou bloco correspondente a [escaladaUid],
  /// ou `null` quando indisponível ou pertencente à modalidade highline.
  String? obterGrauDaVia(String escaladaUid) =>
      _buscarDadosEscalada(escaladaUid)?.grau;

  /// Calcula a quantidade real de picos/croquis distintos presentes nas cadenas.
  ///
  /// Retorna `0` quando a caderneta está vazia e garante o mínimo de `1` quando
  /// existem cadenas cujo croqui ainda não foi indexado localmente.
  int obterTotalPicosDistintos() {
    final cadenas = _repositorioCaderneta.cadenasNotifier.value;
    if (cadenas.isEmpty) return 0;

    final croquisDistintos = <String>{};
    for (final cadena in cadenas) {
      final croquiUid = _buscarDadosEscalada(cadena.escaladaUid)?.croquiUid;
      if (croquiUid != null && croquiUid.isNotEmpty) {
        croquisDistintos.add(croquiUid);
      }
    }
    return croquisDistintos.isNotEmpty ? croquisDistintos.length : 1;
  }

  @override
  void dispose() {
    _descartado = true;
    _repositorioCaderneta.cadenasNotifier.removeListener(_aoMudarFonteDeDados);
    _catalogo?.versaoNotificador.removeListener(_aoMudarFonteDeDados);
    _datasetRepo?.activeDataset.removeListener(_aoMudarFonteDeDados);
    super.dispose();
  }
}
