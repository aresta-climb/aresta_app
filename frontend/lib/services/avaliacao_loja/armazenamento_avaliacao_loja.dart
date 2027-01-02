// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../firebase/app_logger.dart';

/// Instantâneo imutável do histórico local de elegibilidade e proteções para avaliação nas lojas.
@immutable
class EstadoAvaliacaoLoja {
  /// Datas locais distintas (`AAAA-MM-DD`) em que o aplicativo foi usado (máximo de 30).
  final List<String> diasUsoApp;

  /// Datas locais distintas (`AAAA-MM-DD`) em que ao menos um croqui foi aberto (máximo de 30).
  final List<String> diasUsoCroqui;

  /// Quantidade acumulada de novas cadenas concluídas (`isCadena`).
  final int totalCadenas;

  /// Timestamp UTC em milissegundos do último disparo do diálogo nativo da loja.
  final int? ultimoPedidoMs;

  /// Versão do aplicativo (`PackageInfo.version`) do último disparo nativo.
  final String? ultimaVersaoPedida;

  /// Timestamp UTC em milissegundos do último atrito registrado (feedback ou falha definitiva).
  final int? ultimoAtritoMs;

  /// Timestamp UTC em milissegundos do último toque no atalho manual da Camada 1.
  final int? ultimoCliqueManualMs;

  /// Cria um instantâneo imutável de [EstadoAvaliacaoLoja].
  const EstadoAvaliacaoLoja({
    this.diasUsoApp = const <String>[],
    this.diasUsoCroqui = const <String>[],
    this.totalCadenas = 0,
    this.ultimoPedidoMs,
    this.ultimaVersaoPedida,
    this.ultimoAtritoMs,
    this.ultimoCliqueManualMs,
  });
}

/// Serviço de persistência estritamente local em [SharedPreferences] para a `PMA-0056`.
///
/// Utiliza datas calendário locais (`AAAA-MM-DD`) com relógio injetável para preservar
/// a contagem correta entre dias mesmo quando `MainActivity.moveTaskToBack(true)` mantém
/// a `FlutterEngine` viva em RAM no Android.
class ArmazenamentoAvaliacaoLoja {
  /// Teto máximo de datas locais distintas retidas por conjunto para manter I/O mínimo.
  static const int limiteDiasRetidos = 30;

  /// Chave `SharedPreferences` das datas locais de uso do aplicativo.
  static const String chaveDiasApp = 'avaliacao_loja_dias_app';

  /// Chave `SharedPreferences` das datas locais de abertura de croquis.
  static const String chaveDiasCroqui = 'avaliacao_loja_dias_croqui';

  /// Chave `SharedPreferences` da contagem acumulada de novas cadenas concluídas.
  static const String chaveTotalCadenas = 'avaliacao_loja_total_cadenas';

  /// Chave `SharedPreferences` do instante UTC (ms) do último pedido nativo.
  static const String chaveUltimoPedidoMs = 'avaliacao_loja_ultimo_pedido_ms';

  /// Chave `SharedPreferences` da versão do aplicativo do último pedido nativo.
  static const String chaveUltimaVersaoPedida =
      'avaliacao_loja_ultima_versao_pedida';

  /// Chave `SharedPreferences` do instante UTC (ms) do último atrito.
  static const String chaveUltimoAtritoMs = 'avaliacao_loja_ultimo_atrito_ms';

  /// Chave `SharedPreferences` do instante UTC (ms) do último clique manual na loja.
  static const String chaveUltimoCliqueManualMs =
      'avaliacao_loja_ultimo_clique_manual_ms';

  final SharedPreferences? _preferenciasInjetadas;
  final Future<SharedPreferences> Function()? _obterPreferencias;
  final DateTime Function() _relogioLocal;

  /// Cria um [ArmazenamentoAvaliacaoLoja] com preferências e relógio local opcionais para TDD.
  ArmazenamentoAvaliacaoLoja({
    SharedPreferences? preferencias,
    Future<SharedPreferences> Function()? obterPreferencias,
    DateTime Function()? relogioLocal,
  }) : _preferenciasInjetadas = preferencias,
       _obterPreferencias = obterPreferencias,
       _relogioLocal = relogioLocal ?? DateTime.now;

  Future<SharedPreferences> _resolverPreferencias() async {
    if (_preferenciasInjetadas != null) {
      return _preferenciasInjetadas;
    }
    if (_obterPreferencias != null) {
      return _obterPreferencias();
    }
    return SharedPreferences.getInstance();
  }

  /// Formata [dataLocal] no padrão ISO calendário `AAAA-MM-DD`.
  static String formatarDataLocal(DateTime dataLocal) {
    final local = dataLocal.isUtc ? dataLocal.toLocal() : dataLocal;
    final ano = local.year.toString().padLeft(4, '0');
    final mes = local.month.toString().padLeft(2, '0');
    final dia = local.day.toString().padLeft(2, '0');
    return '$ano-$mes-$dia';
  }

  static List<String> _normalizarEPodarDatas(List<String>? brutas) {
    if (brutas == null || brutas.isEmpty) return const <String>[];
    final unicas = <String>{};
    for (final item in brutas) {
      final limpo = item.trim();
      if (limpo.isNotEmpty) {
        unicas.add(limpo);
      }
    }
    final ordenadas = unicas.toList()..sort();
    if (ordenadas.length > limiteDiasRetidos) {
      return List<String>.unmodifiable(
        ordenadas.sublist(ordenadas.length - limiteDiasRetidos),
      );
    }
    return List<String>.unmodifiable(ordenadas);
  }

  /// Carrega o estado atual persistido no dispositivo.
  Future<EstadoAvaliacaoLoja> carregarEstado() async {
    try {
      final prefs = await _resolverPreferencias();
      final totalBruto = prefs.getInt(chaveTotalCadenas) ?? 0;
      final versaoBruta = prefs.getString(chaveUltimaVersaoPedida)?.trim();
      return EstadoAvaliacaoLoja(
        diasUsoApp: _normalizarEPodarDatas(prefs.getStringList(chaveDiasApp)),
        diasUsoCroqui: _normalizarEPodarDatas(
          prefs.getStringList(chaveDiasCroqui),
        ),
        totalCadenas: totalBruto < 0 ? 0 : totalBruto,
        ultimoPedidoMs: prefs.getInt(chaveUltimoPedidoMs),
        ultimaVersaoPedida:
            (versaoBruta == null || versaoBruta.isEmpty) ? null : versaoBruta,
        ultimoAtritoMs: prefs.getInt(chaveUltimoAtritoMs),
        ultimoCliqueManualMs: prefs.getInt(chaveUltimoCliqueManualMs),
      );
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        'Falha ao carregar estado local de avaliação nas lojas',
        error: e,
        stackTrace: stackTrace,
      );
      return const EstadoAvaliacaoLoja();
    }
  }

  Future<void> _registrarDataNaLista(String chave, String rotulo) async {
    try {
      final prefs = await _resolverPreferencias();
      final hoje = formatarDataLocal(_relogioLocal());
      final atuais = _normalizarEPodarDatas(prefs.getStringList(chave));
      if (atuais.contains(hoje)) return;
      final atualizadas = _normalizarEPodarDatas(<String>[...atuais, hoje]);
      await prefs.setStringList(chave, atualizadas);
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        'Falha ao registrar data local de $rotulo para avaliação nas lojas',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Registra a data calendário local atual como dia distinto de uso do aplicativo.
  Future<void> registrarDiaUsoApp() =>
      _registrarDataNaLista(chaveDiasApp, 'uso do aplicativo');

  /// Registra a data calendário local atual como dia distinto de abertura de croqui.
  Future<void> registrarDiaUsoCroqui() =>
      _registrarDataNaLista(chaveDiasCroqui, 'abertura de croqui');

  /// Incrementa em 1 a contagem acumulada de novas cadenas concluídas e retorna o novo total.
  Future<int> incrementarCadenasConcluidas() async {
    try {
      final prefs = await _resolverPreferencias();
      final atualBruto = prefs.getInt(chaveTotalCadenas) ?? 0;
      final novoTotal = (atualBruto < 0 ? 0 : atualBruto) + 1;
      await prefs.setInt(chaveTotalCadenas, novoTotal);
      return novoTotal;
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        'Falha ao incrementar contador local de cadenas para avaliação nas lojas',
        error: e,
        stackTrace: stackTrace,
      );
      return 0;
    }
  }

  /// Persiste o instante UTC e a versão instalada do aplicativo do disparo nativo.
  Future<void> registrarPedidoNativo({
    required DateTime instanteUtc,
    required String versaoApp,
  }) async {
    try {
      final prefs = await _resolverPreferencias();
      await prefs.setInt(
        chaveUltimoPedidoMs,
        instanteUtc.toUtc().millisecondsSinceEpoch,
      );
      await prefs.setString(chaveUltimaVersaoPedida, versaoApp.trim());
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        'Falha ao persistir metadados do pedido nativo de avaliação nas lojas',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Persiste o instante UTC do último atrito elegível (feedback ou falha definitiva de croqui).
  Future<void> registrarAtrito({required DateTime instanteUtc}) async {
    try {
      final prefs = await _resolverPreferencias();
      await prefs.setInt(
        chaveUltimoAtritoMs,
        instanteUtc.toUtc().millisecondsSinceEpoch,
      );
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        'Falha ao persistir instante de atrito para avaliação nas lojas',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Persiste o instante UTC do último clique no atalho manual da loja (Camada 1).
  Future<void> registrarCliqueManual({required DateTime instanteUtc}) async {
    try {
      final prefs = await _resolverPreferencias();
      await prefs.setInt(
        chaveUltimoCliqueManualMs,
        instanteUtc.toUtc().millisecondsSinceEpoch,
      );
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        'Falha ao persistir instante de clique manual na loja',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }
}
