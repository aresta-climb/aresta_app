// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'dart:io';

import '../../aresta_api/openapi/generated/dart/clima.dart';
import '../../constants/constantes_rede.dart';
import '../../data/modelos/modelos_clima_pico.dart';
import '../firebase/app_logger.dart';
import '../http/cliente_http_aresta.dart';

/// Fronteira abstrata de rede para busca dos snapshots públicos de clima e altimetria.
abstract interface class FonteRemotaClimaAltimetria {
  /// Obtém o snapshot remoto de chuva regional (`estado_clima_picos`, ~3 KB) e,
  /// somente quando [incluirAltimetria] for verdadeiro, consulta `snapshots_altimetria_picos`
  /// (recorrendo ao slot `copia_seguranca` quando necessário).
  Future<SnapshotClimaAltimetria> buscarSnapshotRemoto({
    bool incluirAltimetria = false,
  });

  /// Obtém os registros diários de chuva medida (`historico_chuva_picos`) com data civil
  /// a partir de [dataMinima], para todos os picos.
  Future<List<RegistroHistoricoChuvaPico>> buscarHistoricoChuva({
    required DateTime dataMinima,
  });
}

/// Cliente PostgREST que lê `public.estado_clima_picos` e `public.snapshots_altimetria_picos`
/// no Supabase com suporte transparente aos slots `atual` e `copia_seguranca`.
class ClienteClimaAltimetriaSupabase implements FonteRemotaClimaAltimetria {
  final String urlBaseSupabase;
  final String chaveAnonima;
  final ClienteHttpAresta _clienteHttp;
  final Duration timeoutRequisicao;

  ClienteClimaAltimetriaSupabase({
    String? urlBaseSupabase,
    String? chaveAnonima,
    ClienteHttpAresta? clienteHttp,
    this.timeoutRequisicao = const Duration(seconds: 4),
  })  : urlBaseSupabase =
            (urlBaseSupabase ?? NetworkConstants.kDefaultSupabaseUrl)
                .replaceAll(RegExp(r'/+$'), ''),
        chaveAnonima = chaveAnonima ?? NetworkConstants.kDefaultSupabaseAnonKey,
        _clienteHttp = clienteHttp ?? ClienteHttpAresta.instancia;

  Map<String, String> get _cabecalhos {
    final headers = <String, String>{
      'apikey': chaveAnonima,
      'Accept': 'application/json',
    };
    if (chaveAnonima.startsWith('eyJ')) {
      headers['Authorization'] = 'Bearer $chaveAnonima';
    }
    return headers;
  }

  @override
  Future<SnapshotClimaAltimetria> buscarSnapshotRemoto({
    bool incluirAltimetria = false,
  }) async {
    final mapaClima = await _consultarComFallbackSlot(
      rotaConsultarEstadoClimaPicos,
    );
    final linhaClima = LinhaEstadoClimaPicos.fromJson(mapaClima);
    final linhaAlt = incluirAltimetria
        ? LinhaSnapshotAltimetriaPicos.fromJson(
            await _consultarComFallbackSlot(
              rotaConsultarSnapshotsAltimetriaPicos,
            ),
          )
        : null;

    return SnapshotClimaAltimetria.deContratos(
      estadoClima: linhaClima,
      altimetria: linhaAlt,
    );
  }

  @override
  Future<List<RegistroHistoricoChuvaPico>> buscarHistoricoChuva({
    required DateTime dataMinima,
  }) async {
    final data = '${dataMinima.year.toString().padLeft(4, '0')}-'
        '${dataMinima.month.toString().padLeft(2, '0')}-'
        '${dataMinima.day.toString().padLeft(2, '0')}';
    final uri = Uri.parse(
      '$urlBaseSupabase$rotaConsultarHistoricoChuvaPicos?data=gte.$data&order=data.asc',
    );
    final resp = await _clienteHttp
        .get(uri, headers: _cabecalhos)
        .timeout(timeoutRequisicao);
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw HttpException(
        'Erro HTTP ${resp.statusCode} ao consultar $rotaConsultarHistoricoChuvaPicos.',
        uri: uri,
      );
    }
    final lista = jsonDecode(resp.body);
    if (lista is! List) {
      throw FormatException(
        'Resposta inválida de $rotaConsultarHistoricoChuvaPicos: esperado array JSON.',
      );
    }
    return lista
        .map(
          (item) => RegistroHistoricoChuvaPico.deContrato(
            LinhaHistoricoChuvaPico.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          ),
        )
        .toList(growable: false);
  }

  Future<Map<String, dynamic>> _consultarComFallbackSlot(
    String rotaTabela,
  ) async {
    final atual = await _consultarSlot(rotaTabela, 'atual');
    if (atual != null) return atual;

    final seguranca = await _consultarSlot(rotaTabela, 'copia_seguranca');
    if (seguranca != null) {
      AppLogger.instance.logAviso(
        '[ClienteClimaAltimetriaSupabase] Slot atual vazio em $rotaTabela; utilizando slot copia_seguranca.',
      );
      return seguranca;
    }

    throw HttpException(
      'Nenhum registro encontrado em $rotaTabela (atual/copia_seguranca).',
    );
  }

  Future<Map<String, dynamic>?> _consultarSlot(
    String rotaTabela,
    String slot,
  ) async {
    final uri = Uri.parse(
      '$urlBaseSupabase$rotaTabela?slot=eq.$slot&limit=1',
    );
    final resp = await _clienteHttp
        .get(uri, headers: _cabecalhos)
        .timeout(timeoutRequisicao);
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw HttpException(
        'Erro HTTP ${resp.statusCode} ao consultar $rotaTabela ($slot).',
        uri: uri,
      );
    }
    final lista = jsonDecode(resp.body);
    if (lista is List && lista.isNotEmpty && lista.first is Map) {
      return Map<String, dynamic>.from(lista.first as Map);
    }
    return null;
  }
}
