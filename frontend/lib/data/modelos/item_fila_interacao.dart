// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../../aresta_api/openapi/generated/dart/interacoes_comunidade.dart';
import '../../utils/gerador_uid.dart';
import 'interacao_via.dart';
import 'tipo_ascensao.dart';

export 'consolidador_interacoes_fila.dart';

/// Tipos canônicos de eventos na tabela `public.interacoes_comunidade` do Supabase.
enum TipoFilaInteracao {
  /// Sugestão democrática de grau (`delta_grau` `-2..+2` e/ou `grau_sugerido`).
  votoGrau('VOTO_GRAU'),

  /// Comentário público de beta ou dica de equipamento (`<= 280` caracteres).
  comentario('COMENTARIO'),

  /// Novo alerta rápido de segurança estilo Waze (`<= 100` caracteres opcionais).
  alertaSeguranca('ALERTA_SEGURANCA'),

  /// Confirmação *"Ainda está lá?"* (`alerta_ativo = true` ou `false`).
  confirmacaoAlerta('CONFIRMACAO_ALERTA');

  /// Valor textual persistido na coluna `tipo` de `public.interacoes_comunidade`.
  final String codigoBanco;

  const TipoFilaInteracao(this.codigoBanco);

  /// Indica se a política RLS (`interacoes_comunidade_insercao_autenticada`) exige JWT autenticado
  /// e vínculo válido em `public.perfis` (obrigatório para todos os tipos de escrita comunitária).
  bool get exigeContaAutenticada => true;

  /// Resolve [codigo] proveniente do PostgREST/JSON para [TipoFilaInteracao].
  static TipoFilaInteracao deCodigoBanco(String codigo) {
    for (final item in TipoFilaInteracao.values) {
      if (item.codigoBanco == codigo) {
        return item;
      }
    }
    throw ArgumentError.value(
      codigo,
      'codigo',
      'Tipo de interação na fila desconhecido.',
    );
  }
}

/// Representação imutável e validada de uma linha em `public.interacoes_comunidade`.
///
/// Projetada tanto para o tráfego PostgREST (`SELECT`/`INSERT`) quanto para a fila
/// persistente local (*offline outbox*) quando o escalador está sem sinal na rocha.
@immutable
class ItemFilaInteracao {
  /// Identificador local ou remoto do registro.
  final String id;

  /// Identificador canônico (`id_slug`) do pico ao qual a escalada pertence (`^[A-Za-z0-9_-]{1,128}$`).
  final String picoId;

  /// NanoID 14c público do autor (sem expor `user_id` privado).
  final String autorIdPublico;

  /// Apelido público exibido junto à contribuição.
  final String autorNomePublico;

  /// URL pública opcional da foto de perfil do autor quando disponível.
  final String? autorAvatarUrl;

  /// NanoID 14c da escalada alvo.
  final String escaladaUid;

  /// Discriminador semântico da interação.
  final TipoFilaInteracao tipo;

  /// Categoria de risco quando [tipo] é [TipoFilaInteracao.alertaSeguranca].
  final CategoriaAlertaSeguranca? categoriaAlerta;

  /// NanoID 14c do alerta criado ou confirmado (*"Ainda está lá?"*).
  final String? alertaAlvoUid;

  /// Resposta de confirmação (`true` = ainda está lá, `false` = resolvido).
  final bool? alertaAtivo;

  /// Código numérico Protobuf do grau sugerido.
  final int? grauSugerido;

  /// Deslocamento relativo ao grau oficial (`-2` a `+2`).
  final int? deltaGrau;

  /// Estilo esportivo da ascensão associada ao voto ou comentário.
  final TipoAscensao? tipoAscensao;

  /// Comentário público de beta (`<= 280` chars) ou detalhe do alerta (`<= 100` chars).
  final String? textoComentario;

  /// Instante UTC de criação do registro.
  final DateTime criadoEm;

  const ItemFilaInteracao._({
    required this.id,
    required this.picoId,
    required this.autorIdPublico,
    required this.autorNomePublico,
    this.autorAvatarUrl,
    required this.escaladaUid,
    required this.tipo,
    this.categoriaAlerta,
    this.alertaAlvoUid,
    this.alertaAtivo,
    this.grauSugerido,
    this.deltaGrau,
    this.tipoAscensao,
    this.textoComentario,
    required this.criadoEm,
  });

  /// Constrói um evento validado de `VOTO_GRAU`.
  factory ItemFilaInteracao.votoGrau({
    String? id,
    required String picoId,
    required String autorIdPublico,
    required String autorNomePublico,
    required String escaladaUid,
    required int deltaGrau,
    int? grauSugerido,
    TipoAscensao? tipoAscensao,
    DateTime? criadoEm,
  }) {
    validarPicoIdSeguro(picoId);
    _exigirUidValido(autorIdPublico, 'autorIdPublico');
    _exigirUidValido(escaladaUid, 'escaladaUid');
    if (deltaGrau < -2 || deltaGrau > 2) {
      throw ArgumentError.value(
        deltaGrau,
        'deltaGrau',
        'O delta de grau deve estar entre -2 e +2.',
      );
    }
    return ItemFilaInteracao._(
      id: id ?? gerarUid(),
      picoId: picoId,
      autorIdPublico: autorIdPublico,
      autorNomePublico: _normalizarNome(autorNomePublico),
      escaladaUid: escaladaUid,
      tipo: TipoFilaInteracao.votoGrau,
      deltaGrau: deltaGrau,
      grauSugerido: grauSugerido,
      tipoAscensao: tipoAscensao,
      criadoEm: (criadoEm ?? DateTime.now()).toUtc(),
    );
  }

  /// Constrói um evento validado de `COMENTARIO` público (`1..280` caracteres).
  factory ItemFilaInteracao.comentario({
    String? id,
    required String picoId,
    required String autorIdPublico,
    required String autorNomePublico,
    String? autorAvatarUrl,
    required String escaladaUid,
    required String textoComentario,
    TipoAscensao? tipoAscensao,
    DateTime? criadoEm,
  }) {
    validarPicoIdSeguro(picoId);
    _exigirUidValido(autorIdPublico, 'autorIdPublico');
    _exigirUidValido(escaladaUid, 'escaladaUid');
    final limpo = textoComentario.trim();
    if (limpo.isEmpty || limpo.length > ComentarioComunidadeVia.limiteCaracteres) {
      throw ArgumentError.value(
        textoComentario,
        'textoComentario',
        'O comentário deve ter entre 1 e ${ComentarioComunidadeVia.limiteCaracteres} caracteres.',
      );
    }
    return ItemFilaInteracao._(
      id: id ?? const Uuid().v4(),
      picoId: picoId,
      autorIdPublico: autorIdPublico,
      autorNomePublico: _normalizarNome(autorNomePublico),
      autorAvatarUrl: _normalizarAvatar(autorAvatarUrl),
      escaladaUid: escaladaUid,
      tipo: TipoFilaInteracao.comentario,
      textoComentario: limpo,
      tipoAscensao: tipoAscensao,
      criadoEm: (criadoEm ?? DateTime.now()).toUtc(),
    );
  }

  /// Constrói um evento validado de `ALERTA_SEGURANCA` estilo Waze.
  factory ItemFilaInteracao.alertaSeguranca({
    String? id,
    required String picoId,
    required String autorIdPublico,
    required String autorNomePublico,
    required String escaladaUid,
    required String alertaAlvoUid,
    required CategoriaAlertaSeguranca categoriaAlerta,
    String? detalhe,
    DateTime? criadoEm,
  }) {
    validarPicoIdSeguro(picoId);
    _exigirUidValido(autorIdPublico, 'autorIdPublico');
    _exigirUidValido(escaladaUid, 'escaladaUid');
    _exigirUidValido(alertaAlvoUid, 'alertaAlvoUid');
    final detalheLimpo = detalhe?.trim();
    if (detalheLimpo != null &&
        detalheLimpo.length > AlertaSegurancaVia.limiteCaracteresDetalhe) {
      throw ArgumentError.value(
        detalheLimpo.length,
        'detalhe',
        'O detalhe do alerta deve ter no máximo ${AlertaSegurancaVia.limiteCaracteresDetalhe} caracteres.',
      );
    }
    return ItemFilaInteracao._(
      id: id ?? alertaAlvoUid,
      picoId: picoId,
      autorIdPublico: autorIdPublico,
      autorNomePublico: _normalizarNome(autorNomePublico),
      escaladaUid: escaladaUid,
      tipo: TipoFilaInteracao.alertaSeguranca,
      categoriaAlerta: categoriaAlerta,
      alertaAlvoUid: alertaAlvoUid,
      textoComentario: (detalheLimpo != null && detalheLimpo.isNotEmpty)
          ? detalheLimpo
          : null,
      criadoEm: (criadoEm ?? DateTime.now()).toUtc(),
    );
  }

  /// Constrói um evento validado de `CONFIRMACAO_ALERTA` (*"Ainda está lá?"*).
  factory ItemFilaInteracao.confirmacaoAlerta({
    String? id,
    required String picoId,
    required String autorIdPublico,
    required String autorNomePublico,
    required String escaladaUid,
    required String alertaAlvoUid,
    required bool alertaAtivo,
    DateTime? criadoEm,
  }) {
    validarPicoIdSeguro(picoId);
    _exigirUidValido(autorIdPublico, 'autorIdPublico');
    _exigirUidValido(escaladaUid, 'escaladaUid');
    _exigirUidValido(alertaAlvoUid, 'alertaAlvoUid');
    return ItemFilaInteracao._(
      id: id ?? gerarUid(),
      picoId: picoId,
      autorIdPublico: autorIdPublico,
      autorNomePublico: _normalizarNome(autorNomePublico),
      escaladaUid: escaladaUid,
      tipo: TipoFilaInteracao.confirmacaoAlerta,
      alertaAlvoUid: alertaAlvoUid,
      alertaAtivo: alertaAtivo,
      criadoEm: (criadoEm ?? DateTime.now()).toUtc(),
    );
  }

  /// Reconstrói [ItemFilaInteracao] a partir do DTO canônico [LinhaInteracaoComunidadePostgrest].
  factory ItemFilaInteracao.deContrato(
    LinhaInteracaoComunidadePostgrest contrato,
  ) => ItemFilaInteracao.fromJson(contrato.toJson());

  /// Converte para o DTO canônico [LinhaInteracaoComunidadePostgrest] do `aresta_api`.
  LinhaInteracaoComunidadePostgrest paraContrato({
    bool incluirId = true,
    bool incluirAvatarLocal = false,
  }) => LinhaInteracaoComunidadePostgrest.fromJson(
    toJson(incluirId: incluirId, incluirAvatarLocal: incluirAvatarLocal),
  );

  /// Reconstrói [ItemFilaInteracao] a partir de JSON PostgREST ou cache local.
  factory ItemFilaInteracao.fromJson(Map<String, dynamic> json) {
    final picoIdBruto = json['pico_id'];
    if (picoIdBruto is! String) {
      throw const FormatException(
        'Campo obrigatório pico_id ausente ou inválido em ItemFilaInteracao.',
      );
    }
    validarPicoIdSeguro(picoIdBruto);
    final tipo = TipoFilaInteracao.deCodigoBanco(json['tipo'] as String);
    final catTexto = json['categoria_alerta'] as String?;
    final codAscensao = json['tipo_ascensao'] as int?;
    final criadoTexto = json['criado_em'] as String?;
    final idBruto = json['id']?.toString();

    return ItemFilaInteracao._(
      id: (idBruto != null && idBruto.isNotEmpty) ? idBruto : gerarUid(),
      picoId: picoIdBruto,
      autorIdPublico: json['autor_id_publico'] as String,
      autorNomePublico: _normalizarNome(json['autor_nome_publico'] as String?),
      autorAvatarUrl: _normalizarAvatar(json['autor_avatar_url'] as String?),
      escaladaUid: json['escalada_uid'] as String,
      tipo: tipo,
      categoriaAlerta: catTexto != null
          ? CategoriaAlertaSeguranca.deCodigoBanco(catTexto)
          : null,
      alertaAlvoUid: json['alerta_alvo_uid'] as String?,
      alertaAtivo: json['alerta_ativo'] as bool?,
      grauSugerido: json['grau_sugerido'] as int?,
      deltaGrau: json['delta_grau'] as int?,
      tipoAscensao: codAscensao != null
          ? TipoAscensao.fromCodigo(codAscensao)
          : null,
      textoComentario: json['texto_comentario'] as String?,
      criadoEm: criadoTexto != null
          ? DateTime.parse(criadoTexto).toUtc()
          : DateTime.now().toUtc(),
    );
  }

  /// Converte para o payload exato aceito por `INSERT INTO public.interacoes_comunidade`.
  ///
  /// Quando [incluirAvatarLocal] é `true` (cache offline em disco), preserva `autor_avatar_url`
  /// sem enviá-lo em inserções PostgREST que não exijam a coluna no schema remoto.
  Map<String, dynamic> toJson({
    bool incluirId = true,
    bool incluirAvatarLocal = false,
  }) {
    return <String, dynamic>{
      if (incluirId) 'id': id,
      'pico_id': picoId,
      'autor_id_publico': autorIdPublico,
      'autor_nome_publico': autorNomePublico,
      if (incluirAvatarLocal && autorAvatarUrl != null)
        'autor_avatar_url': autorAvatarUrl,
      'escalada_uid': escaladaUid,
      'tipo': tipo.codigoBanco,
      if (categoriaAlerta != null)
        'categoria_alerta': categoriaAlerta!.codigoBanco,
      if (alertaAlvoUid != null) 'alerta_alvo_uid': alertaAlvoUid,
      if (alertaAtivo != null) 'alerta_ativo': alertaAtivo,
      if (grauSugerido != null) 'grau_sugerido': grauSugerido,
      if (deltaGrau != null) 'delta_grau': deltaGrau,
      if (tipoAscensao != null) 'tipo_ascensao': tipoAscensao!.codigo,
      if (textoComentario != null) 'texto_comentario': textoComentario,
      'criado_em': criadoEm.toUtc().toIso8601String(),
    };
  }

  /// Verifica se [valor] segue o formato padrão UUID (`8-4-4-4-12` hexadecimal) aceito pelo PostgreSQL.
  static bool ehUuidValido(String valor) =>
      _padraoUuid.hasMatch(valor.trim());

  static final RegExp _padraoUuid = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  /// Retorna uma cópia de [ItemFilaInteracao] reconciliando [autorIdPublico] e [autorNomePublico]
  /// com a identidade canônica registrada em `public.perfis`.
  ItemFilaInteracao comAutor({
    required String autorIdPublico,
    required String autorNomePublico,
  }) {
    _exigirUidValido(autorIdPublico, 'autorIdPublico');
    return ItemFilaInteracao._(
      id: id,
      picoId: picoId,
      autorIdPublico: autorIdPublico,
      autorNomePublico: _normalizarNome(autorNomePublico),
      autorAvatarUrl: autorAvatarUrl,
      escaladaUid: escaladaUid,
      tipo: tipo,
      categoriaAlerta: categoriaAlerta,
      alertaAlvoUid: alertaAlvoUid,
      alertaAtivo: alertaAtivo,
      grauSugerido: grauSugerido,
      deltaGrau: deltaGrau,
      tipoAscensao: tipoAscensao,
      textoComentario: textoComentario,
      criadoEm: criadoEm,
    );
  }

  /// Retorna uma cópia atualizando o texto de um `COMENTARIO` com validação Fail-Fast.
  ItemFilaInteracao comTextoComentario(String novoTexto) {
    final limpo = novoTexto.trim();
    if (limpo.isEmpty || limpo.length > ComentarioComunidadeVia.limiteCaracteres) {
      throw ArgumentError.value(
        novoTexto,
        'novoTexto',
        'O comentário deve ter entre 1 e ${ComentarioComunidadeVia.limiteCaracteres} caracteres.',
      );
    }
    return ItemFilaInteracao._(
      id: id,
      picoId: picoId,
      autorIdPublico: autorIdPublico,
      autorNomePublico: autorNomePublico,
      autorAvatarUrl: autorAvatarUrl,
      escaladaUid: escaladaUid,
      tipo: tipo,
      categoriaAlerta: categoriaAlerta,
      alertaAlvoUid: alertaAlvoUid,
      alertaAtivo: alertaAtivo,
      grauSugerido: grauSugerido,
      deltaGrau: deltaGrau,
      tipoAscensao: tipoAscensao,
      textoComentario: limpo,
      criadoEm: criadoEm,
    );
  }

  /// Retorna uma cópia atualizando categoria e detalhe opcional de um `ALERTA_SEGURANCA`.
  ItemFilaInteracao comEdicaoAlerta({
    required CategoriaAlertaSeguranca categoria,
    String? detalhe,
  }) {
    final detalheLimpo = detalhe?.trim();
    if (detalheLimpo != null &&
        detalheLimpo.length > AlertaSegurancaVia.limiteCaracteresDetalhe) {
      throw ArgumentError.value(
        detalheLimpo.length,
        'detalhe',
        'O detalhe do alerta deve ter no máximo ${AlertaSegurancaVia.limiteCaracteresDetalhe} caracteres.',
      );
    }
    return ItemFilaInteracao._(
      id: id,
      picoId: picoId,
      autorIdPublico: autorIdPublico,
      autorNomePublico: autorNomePublico,
      autorAvatarUrl: autorAvatarUrl,
      escaladaUid: escaladaUid,
      tipo: tipo,
      categoriaAlerta: categoria,
      alertaAlvoUid: alertaAlvoUid,
      alertaAtivo: alertaAtivo,
      grauSugerido: grauSugerido,
      deltaGrau: deltaGrau,
      tipoAscensao: tipoAscensao,
      textoComentario: (detalheLimpo != null && detalheLimpo.isNotEmpty)
          ? detalheLimpo
          : null,
      criadoEm: criadoEm,
    );
  }

  static String? _normalizarAvatar(String? bruto) {
    final limpo = bruto?.trim();
    return (limpo != null && limpo.isNotEmpty) ? limpo : null;
  }

  static void _exigirUidValido(String valor, String campo) {
    if (!validarUid(valor)) {
      throw ArgumentError.value(
        valor,
        campo,
        'Identificador deve seguir o padrão NanoID 14c Base62.',
      );
    }
  }

  static String _normalizarNome(String? bruto) {
    final limpo = bruto?.trim();
    if (limpo == null || limpo.isEmpty) {
      return '';
    }
    return limpo.length > 50 ? limpo.substring(0, 50) : limpo;
  }
}
