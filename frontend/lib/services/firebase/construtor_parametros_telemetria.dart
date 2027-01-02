// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'formatador_aviso_telemetria.dart';

/// Construtor puro e determinístico dos mapas de parâmetros analíticos enviados pelo `TelemetryService`.
abstract final class ConstrutorParametrosTelemetria {
  static const Set<String> _chavesUtmPermitidas = {
    'utm_source',
    'utm_medium',
    'utm_campaign',
  };

  static Map<String, Object> construirAcaoCroqui(
    String idCroqui,
    String acao, {
    String? origem,
    String? modoAcesso,
    bool? primeiraVisita,
    int? duracaoMs,
    String? detalhe,
  }) {
    return <String, Object>{
      'id_croqui': idCroqui,
      'acao': acao,
      'origem': ?origem,
      'modo_acesso': ?modoAcesso,
      if (primeiraVisita != null)
        'primeira_visita': primeiraVisita ? 'true' : 'false',
      'duracao_ms': ?duracaoMs,
      'detalhe': ?detalhe,
    };
  }

  static Map<String, Object> construirAbrirSetor(
    String idCroqui,
    String nomeSetor, {
    String? modoAcesso,
    int? duracaoMs,
  }) {
    return <String, Object>{
      'id_croqui': idCroqui,
      'nome_setor': nomeSetor,
      'modo_acesso': ?modoAcesso,
      'duracao_ms': ?duracaoMs,
    };
  }

  static Map<String, Object> construirAbrirGrupo(
    String idCroqui,
    String nomeGrupo, {
    String? modoAcesso,
    int? duracaoMs,
  }) {
    return <String, Object>{
      'id_croqui': idCroqui,
      'nome_grupo': nomeGrupo,
      'modo_acesso': ?modoAcesso,
      'duracao_ms': ?duracaoMs,
    };
  }

  static Map<String, Object> construirAbrirMapa(
    String idCroqui,
    String nomeSetor, {
    String? modoAcesso,
    String? origemImagem,
    int? duracaoMs,
  }) {
    return <String, Object>{
      'id_croqui': idCroqui,
      'nome_setor': nomeSetor,
      'modo_acesso': ?modoAcesso,
      'origem_imagem': ?origemImagem,
      'duracao_ms': ?duracaoMs,
    };
  }

  static Map<String, Object> construirAcaoEscalada(
    String idCroqui,
    String nomeSetor,
    String nomeEscalada,
    String acao,
    String origem, {
    String? modoAcesso,
    int? duracaoMs,
  }) {
    return <String, Object>{
      'id_croqui': idCroqui,
      'nome_setor': nomeSetor,
      'nome_escalada': nomeEscalada,
      'acao': acao,
      'origem': origem,
      'modo_acesso': ?modoAcesso,
      'duracao_ms': ?duracaoMs,
    };
  }

  static Map<String, Object> construirAcaoIndiceEscaladas(
    String idCroqui,
    String acao, {
    required String modalidade,
    String? detalhe,
  }) {
    final origemModalidade = modalidade.toLowerCase().startsWith('indice_')
        ? modalidade.toLowerCase()
        : 'indice_${modalidade.toLowerCase()}';
    return <String, Object>{
      'id_croqui': idCroqui,
      'acao': acao,
      'origem': origemModalidade,
      'detalhe': ?detalhe,
    };
  }

  static Map<String, Object> construirDeepLinkAberto({
    required String idCroqui,
    required String destino,
    required bool sucesso,
    String? tipoStart,
    String? origemLink,
    bool? abrirMapa,
    String? motivoErro,
    String? modoAcesso,
    int? duracaoMs,
    Map<String, String>? parametrosUtm,
  }) {
    final params = <String, Object>{
      'id_croqui': idCroqui,
      'acao': destino,
      'destino': destino,
      'sucesso': sucesso ? 'true' : 'false',
      if (tipoStart != null) ...{'tipo_start': tipoStart, 'origem': tipoStart},
      'origem_link': ?origemLink,
      if (abrirMapa != null) 'abrir_mapa': abrirMapa ? 'true' : 'false',
      'motivo_erro': ?motivoErro,
      'modo_acesso': ?modoAcesso,
      'duracao_ms': ?duracaoMs,
    };
    if (parametrosUtm != null) {
      for (final entrada in parametrosUtm.entries) {
        if (_chavesUtmPermitidas.contains(entrada.key)) {
          params[entrada.key] = entrada.value;
        }
      }
    }
    return params;
  }

  static Map<String, Object> construirPerformanceSyncIndex({
    required String fase,
    required int duracaoMs,
    String? statusHttp,
    String? origem,
    String? modo,
    bool? teveAtualizacao,
    int? qtdPicosAtualizados,
    int? qtdThumbs,
  }) {
    return <String, Object>{
      'fase': fase,
      'acao': fase,
      'duracao_ms': duracaoMs,
      'status_http': ?statusHttp,
      'origem': ?origem,
      'modo': ?modo,
      if (teveAtualizacao != null)
        'teve_atualizacao': teveAtualizacao ? 'true' : 'false',
      'qtd_picos_atualizados': ?qtdPicosAtualizados,
      'qtd_thumbs': ?qtdThumbs,
    };
  }

  static Map<String, Object> construirAcaoBetaAberto(
    String acao, {
    String? origem,
    String? canal,
    String? detalhe,
  }) {
    final infoDetalhe = detalhe ?? canal;
    return <String, Object>{
      'acao': acao,
      'origem': origem ?? 'modal_beta',
      'canal': ?canal,
      'detalhe': ?infoDetalhe,
    };
  }

  static Map<String, Object> construirAvisoOperacional({
    required String origem,
    required String acao,
    required String mensagem,
  }) {
    final detalhe = FormatadorAvisoTelemetria.higienizarDetalhe(mensagem);
    return <String, Object>{
      'origem': origem,
      'acao': acao,
      if (detalhe.isNotEmpty) 'detalhe': detalhe,
    };
  }

  static Map<String, Object> construirAcaoFeedback(
    String acao, {
    String? origem,
    String? tipoFeedback,
    String? idCroqui,
    bool? temCroqui,
    int? qtdCaracteres,
    String? dispatcher,
    String? status,
    String? motivoErro,
    String? detalhe,
    int? qtdPendentes,
  }) {
    final motivoSanitizado = motivoErro != null
        ? FormatadorAvisoTelemetria.higienizarDetalhe(motivoErro)
        : null;
    return <String, Object>{
      'acao': acao,
      'origem': ?origem,
      'tipo_feedback': ?tipoFeedback,
      'id_croqui': ?idCroqui,
      if (temCroqui != null) 'tem_croqui': temCroqui.toString(),
      'qtd_caracteres': ?qtdCaracteres,
      'dispatcher': ?dispatcher,
      'status': ?status,
      if (motivoSanitizado != null && motivoSanitizado.isNotEmpty)
        'motivo_erro': motivoSanitizado,
      'detalhe': ?detalhe,
      'qtd_pendentes': ?qtdPendentes,
    };
  }

  static Map<String, Object> construirCompartilharEntidade({
    required String idCroqui,
    required String tipoEntidade,
    required String uid,
    bool abrirMapa = false,
    String formato = 'link',
  }) {
    return <String, Object>{
      'id_croqui': idCroqui,
      'tipo_entidade': tipoEntidade,
      'uid': uid,
      'abrir_mapa': abrirMapa ? 'true' : 'false',
      'origem': abrirMapa ? 'mapa_interativo' : 'pagina_detalhe',
      'formato': formato,
    };
  }

  static Map<String, Object> construirFluidezSessaoTela({
    required String tela,
    String? idCroqui,
    required int duracaoMs,
    required int totalFrames,
    required int framesJank,
    required int taxaJankPct,
    required int p95UiMs,
    required int p95RasterMs,
  }) {
    return <String, Object>{
      'tela': tela,
      'acao': tela,
      'duracao_ms': duracaoMs,
      'total_frames': totalFrames,
      'frames_jank': framesJank,
      'taxa_jank_pct': taxaJankPct,
      'p95_ui_ms': p95UiMs,
      'p95_raster_ms': p95RasterMs,
      'id_croqui': ?idCroqui,
    };
  }

  /// Monta o mapa de parâmetros do evento `acao_avaliacao_loja` conforme `PMA-0056`.
  static Map<String, Object> construirAcaoAvaliacaoLoja({
    required String acao,
    required String plataforma,
    String? gatilho,
    String? trilhaAcoes,
    int? diasUsoApp,
    int? diasCroqui,
    int? totalCadenas,
    String? versaoApp,
    String? origem,
    bool? sucesso,
    String? codigoErro,
    String? motivo,
  }) {
    return <String, Object>{
      'acao': acao,
      'plataforma': plataforma,
      'gatilho': ?gatilho,
      'trilha_acoes': ?trilhaAcoes,
      'dias_uso_app': ?diasUsoApp,
      'dias_croqui': ?diasCroqui,
      'total_cadenas': ?totalCadenas,
      'versao_app': ?versaoApp,
      'origem': ?origem,
      if (sucesso != null) 'sucesso': sucesso ? 'true' : 'false',
      'codigo_erro': ?codigoErro,
      'motivo': ?motivo,
    };
  }
}
