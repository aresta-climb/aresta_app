// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'dart:io';

import '../../aresta_api/openapi/generated/dart/clima.dart';
import '../../aresta_api/openapi/generated/dart/clima_dinamico.dart';
import '../../constants/constantes_rede.dart';
import '../../data/modelos/modelos_clima_pico.dart';
import '../firebase/app_logger.dart';
import '../http/buscador_indice_etag.dart';
import '../http/cliente_http_aresta.dart';
import 'decodificador_indice_dinamico.dart';

/// Resultado da sincronização remota do índice dinâmico (`v1/indice.binarypb`)
/// e, opcionalmente, das cotas altimétricas (`snapshots_altimetria_picos`).
class ResultadoSnapshotRemoto {
  /// Snapshot completo em respostas `HTTP 200`; nulo quando [naoModificado] é verdadeiro.
  final SnapshotClimaAltimetria? snapshot;

  /// `ETag` efetivo retornado pelo servidor (ou preservado do `etagAnterior` em `HTTP 304`
  /// sem cabeçalho `ETag`), aparado apenas com `.trim()` conforme RFC 9110.
  final String? etag;

  /// Verdadeiro quando o índice dinâmico não mudou (`HTTP 304 Not Modified`).
  final bool naoModificado;

  /// Altimetria atualizada do Supabase quando `incluirAltimetria` foi solicitado em `HTTP 304`.
  final Map<String, CotaAltimetricaPico> altimetriaAtualizada;

  /// Constrói resultado com novo snapshot decodificado (`HTTP 200`).
  const ResultadoSnapshotRemoto.atualizado({
    required SnapshotClimaAltimetria this.snapshot,
    this.etag,
  })  : naoModificado = false,
        altimetriaAtualizada = const {};

  /// Constrói resultado de revalidação condicional (`HTTP 304 Not Modified`).
  const ResultadoSnapshotRemoto.naoModificado({
    this.etag,
    this.altimetriaAtualizada = const {},
  })  : snapshot = null,
        naoModificado = true;
}

/// Fronteira abstrata de rede para busca do índice dinâmico em borda (R2),
/// da altimetria SRTM e do histórico de chuva observada (Supabase).
abstract interface class FonteRemotaClimaAltimetria {
  /// Obtém o índice dinâmico em Protobuf (`dinamico.arestaclimb.com/v1/indice.binarypb`)
  /// com validação condicional via [etagAnterior] (`If-None-Match` → `HTTP 304`) e,
  /// somente quando [incluirAltimetria] for verdadeiro, consulta `snapshots_altimetria_picos`
  /// no Supabase (recorrendo ao slot `copia_seguranca` quando necessário).
  Future<ResultadoSnapshotRemoto> buscarSnapshotRemoto({
    bool incluirAltimetria = false,
    String? etagAnterior,
  });

  /// Consulta apenas as cotas altimétricas SRTM (`snapshots_altimetria_picos`, com
  /// fallback `atual` → `copia_seguranca`), sem requisitar o índice dinâmico R2.
  Future<Map<String, CotaAltimetricaPico>> buscarAltimetriaRemota();

  /// Obtém os registros diários de chuva medida (`historico_chuva_picos`) com data civil
  /// a partir de [dataMinima], para todos os picos.
  Future<List<RegistroHistoricoChuvaPico>> buscarHistoricoChuva({
    required DateTime dataMinima,
  });
}

/// Cliente híbrido de clima e altimetria:
/// - Lê o clima ao vivo em Protobuf na borda Cloudflare R2 (`v1/indice.binarypb`)
///   com `ETag`/`If-None-Match` e decodificação em `Isolate.run`, sem enviar credenciais Supabase.
/// - Mantém as consultas de `public.snapshots_altimetria_picos` (com fallback `atual` →
///   `copia_seguranca`) e `public.historico_chuva_picos` (PEA-0015) no Supabase PostgREST.
class ClienteClimaAltimetria implements FonteRemotaClimaAltimetria {
  final String urlBaseSupabase;
  final String urlBaseClimaDinamico;
  final String chaveAnonima;
  final ClienteHttpAresta _clienteHttp;
  final BuscadorIndiceEtag _buscadorIndiceEtag;
  final Duration timeoutRequisicao;

  ClienteClimaAltimetria({
    String? urlBaseSupabase,
    String? urlBaseClimaDinamico,
    String? chaveAnonima,
    ClienteHttpAresta? clienteHttp,
    BuscadorIndiceEtag? buscadorIndiceEtag,
    this.timeoutRequisicao = const Duration(seconds: 4),
  })  : urlBaseSupabase =
            (urlBaseSupabase ?? NetworkConstants.kDefaultSupabaseUrl)
                .replaceAll(RegExp(r'/+$'), ''),
        urlBaseClimaDinamico = (urlBaseClimaDinamico ??
                NetworkConstants.urlPadraoClimaDinamico)
            .replaceAll(RegExp(r'/+$'), ''),
        chaveAnonima = chaveAnonima ?? NetworkConstants.kDefaultSupabaseAnonKey,
        _clienteHttp = clienteHttp ?? ClienteHttpAresta.instancia,
        _buscadorIndiceEtag = buscadorIndiceEtag ??
            BuscadorIndiceEtag(
              client: clienteHttp ?? ClienteHttpAresta.instancia,
            );

  Map<String, String> get _cabecalhosSupabase {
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
  Future<ResultadoSnapshotRemoto> buscarSnapshotRemoto({
    bool incluirAltimetria = false,
    String? etagAnterior,
  }) async {
    final uriIndice = Uri.parse('$urlBaseClimaDinamico$rotaObterIndiceDinamico');
    final resultado = await _buscadorIndiceEtag.buscarBinarioComEtag(
      uriIndice,
      etagLocal: etagAnterior,
      retries: 1,
      timeoutPorTentativa: timeoutRequisicao,
      cabecalhosExtras: const <String, String>{
        'Accept': 'application/x-protobuf',
      },
      tratarErrosComoExperimental: false,
      rejeitar304SemEtag: true,
      registrarErroNoLogger: false,
    );

    switch (resultado) {
      case IndiceEtagOffline(:final erro, :final stackTrace):
        Error.throwWithStackTrace(erro, stackTrace);
      case IndiceEtagErroServidor(:final mensagem, :final uri):
        throw HttpException(mensagem, uri: uri);
      case IndiceEtagNaoModificado(:final etagEfetivo):
        final altimetria = incluirAltimetria
            ? await buscarAltimetriaRemota()
            : const <String, CotaAltimetricaPico>{};
        return ResultadoSnapshotRemoto.naoModificado(
          etag: etagEfetivo,
          altimetriaAtualizada: altimetria,
        );
      case IndiceEtagAtualizado(:final bytes, :final novoEtag):
        final snapshotBase =
            await DecodificadorIndiceDinamico.decodificarEmSegundoPlano(
          bytes,
          etagIndiceDinamico: novoEtag,
        );
        if (!incluirAltimetria) {
          return ResultadoSnapshotRemoto.atualizado(
            snapshot: snapshotBase,
            etag: novoEtag,
          );
        }
        final altimetria = await buscarAltimetriaRemota();
        return ResultadoSnapshotRemoto.atualizado(
          snapshot: SnapshotClimaAltimetria(
            geradoEm: snapshotBase.geradoEm,
            bolhasChuva: snapshotBase.bolhasChuva,
            bolhasIncendio: snapshotBase.bolhasIncendio,
            chuva24hPorPico: snapshotBase.chuva24hPorPico,
            picosSobRadar: snapshotBase.picosSobRadar,
            altimetriaPorPico: altimetria,
            saudeFontes: snapshotBase.saudeFontes,
            etagIndiceDinamico: novoEtag,
          ),
          etag: novoEtag,
        );
    }
  }

  /// Consulta as cotas altimétricas SRTM em `public.snapshots_altimetria_picos`
  /// (com fallback `atual` → `copia_seguranca`), sem consultar o índice dinâmico R2.
  @override
  Future<Map<String, CotaAltimetricaPico>> buscarAltimetriaRemota() async {
    final mapaAlt = await _consultarComFallbackSlot(
      rotaConsultarSnapshotsAltimetriaPicos,
    );
    final linhaAlt = LinhaSnapshotAltimetriaPicos.fromJson(mapaAlt);
    final bruto = linhaAlt.altimetriaPorPico ?? const <String, CotaAltimetricaDem>{};
    return Map<String, CotaAltimetricaPico>.unmodifiable(
      bruto.map(
        (picoId, cota) => MapEntry(picoId, CotaAltimetricaPico.deContrato(cota)),
      ),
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
        .get(uri, headers: _cabecalhosSupabase)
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
        '[ClienteClimaAltimetria] Slot atual vazio em $rotaTabela; utilizando slot copia_seguranca.',
        origem: 'clima',
        acao: 'fallback_slot_copia_seguranca',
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
        .get(uri, headers: _cabecalhosSupabase)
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
