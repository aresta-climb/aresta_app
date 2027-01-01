// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import '../../aresta_api/openapi/generated/dart/identidade_perfil.dart';
import '../../utils/gerador_uid.dart';

/// Representa a identidade esportiva pública unificada do escalador no ecossistema Aresta.
///
/// Espelha o esquema da tabela `public.perfis` sem fabricar defaults fictícios:
/// * [autorIdPublico]: Identificador público universal (NanoID 14c Base62) do atleta.
/// * [autorNomePublico]: Nome ou apelido público de exibição (`1..50` caracteres; vazio `''` enquanto não definido).
/// * [clubeAssociacao]: Federação, associação ou clube opcional (`<= 160` caracteres; `null` quando não associado).
/// * [userId]: Identificador UUID de autenticação do usuário (opcional em modo offline puro).
/// * [fotoUrl]: URL remota no Cloudflare R2 (`https://serving.arestaclimb.com/perfil/...`) ou `null` para avatar padrão.
/// * [accessToken]: Token JWT de sessão do Supabase Auth (quando autenticado).
/// * [refreshToken]: Token de renovação da sessão GoTrue para revalidar JWTs expirados.
/// * [perfilRemotoConfirmado]: Indica se a linha do usuário já existe/foi confirmada em `public.perfis`.
class PerfilEscalador {
  /// Identificador público estável em NanoID 14c Base62.
  final String autorIdPublico;

  /// Nome ou apelido de exibição esportivo do atleta (máximo 50 caracteres; `''` quando ainda não configurado).
  final String autorNomePublico;

  /// Federação, associação de acesso ou clube de escalada opcional (máximo 160 caracteres).
  final String? clubeAssociacao;

  /// UUID do usuário vinculado no serviço de autenticação (se logado).
  final String? userId;

  /// URL remota ou Data URI temporária da foto de perfil (`null` usa o avatar padrão do Aresta).
  final String? fotoUrl;

  /// Token de acesso JWT ativo da sessão do Supabase Auth.
  final String? accessToken;

  /// Token opaco de renovação emitido pelo GoTrue (`/auth/v1/token?grant_type=refresh_token`).
  final String? refreshToken;

  /// Indica se a linha deste usuário autenticado já foi persistida/confirmada em `public.perfis`.
  final bool perfilRemotoConfirmado;

  /// Data/hora UTC a partir da qual a conta está agendada para exclusão definitiva (`null` se ativa).
  final DateTime? exclusaoAgendadaEm;

  /// Indica se este perfil está atualmente vinculado a uma conta autenticada.
  bool get estaAutenticado => userId != null && userId!.trim().isNotEmpty;

  /// Indica se a conta autenticada está em período de carência de 7 dias para exclusão definitiva.
  bool get estaEmCarenciaExclusao =>
      estaAutenticado && exclusaoAgendadaEm != null;

  /// Indica se a conta autenticada está no primeiro login pendente de conclusão do perfil público.
  bool get precisaCompletarPerfil =>
      estaAutenticado &&
      !estaEmCarenciaExclusao &&
      (!perfilRemotoConfirmado || autorNomePublico.isEmpty);

  /// Cria uma instância imutável de [PerfilEscalador], sanitizando limites sem defaults sintéticos.
  PerfilEscalador({
    required this.autorIdPublico,
    String autorNomePublico = '',
    String? clubeAssociacao,
    this.userId,
    String? fotoUrl,
    String? accessToken,
    String? refreshToken,
    this.perfilRemotoConfirmado = false,
    DateTime? exclusaoAgendadaEm,
  }) : autorNomePublico = _sanitizarNome(autorNomePublico),
       clubeAssociacao = _sanitizarClube(clubeAssociacao),
       fotoUrl = _sanitizarOpcional(fotoUrl),
       accessToken = _sanitizarOpcional(accessToken),
       refreshToken = _sanitizarOpcional(refreshToken),
       exclusaoAgendadaEm = exclusaoAgendadaEm?.toUtc();

  /// Cria uma nova identidade local.
  ///
  /// Gera um [autorIdPublico] NanoID 14c automaticamente apenas quando [userId]
  /// autenticado é informado; perfis deslogados permanecem com [autorIdPublico] vazio (`''`).
  factory PerfilEscalador.criarPadrao({
    String? autorNomePublico,
    String? clubeAssociacao,
    String? userId,
    String? fotoUrl,
    String? accessToken,
    String? refreshToken,
    bool perfilRemotoConfirmado = false,
    DateTime? exclusaoAgendadaEm,
  }) {
    final autenticado = userId != null && userId.trim().isNotEmpty;
    return PerfilEscalador(
      autorIdPublico: autenticado ? gerarUid() : '',
      autorNomePublico: autorNomePublico ?? '',
      clubeAssociacao: clubeAssociacao,
      userId: userId,
      fotoUrl: fotoUrl,
      accessToken: accessToken,
      refreshToken: refreshToken,
      perfilRemotoConfirmado: perfilRemotoConfirmado,
      exclusaoAgendadaEm: exclusaoAgendadaEm,
    );
  }

  static String _sanitizarNome(String nome) {
    final aparado = nome.trim();
    if (aparado.isEmpty) {
      return '';
    }
    return aparado.length > limiteCaracteresNomePublico
        ? aparado.substring(0, limiteCaracteresNomePublico)
        : aparado;
  }

  static String? _sanitizarClube(String? valor) {
    if (valor == null) return null;
    final aparado = valor.trim();
    if (aparado.isEmpty || aparado == opcaoNaoAssociado) {
      return null;
    }
    return aparado.length > limiteCaracteresClubeAssociacao
        ? aparado.substring(0, limiteCaracteresClubeAssociacao)
        : aparado;
  }

  static String? _sanitizarOpcional(String? valor) {
    if (valor == null) return null;
    final aparado = valor.trim();
    return aparado.isEmpty ? null : aparado;
  }

  static DateTime? _parsearExclusaoAgendadaEm(dynamic valor) {
    if (valor == null) return null;
    if (valor is! String) {
      throw const FormatException(
        'Campo exclusao_agendada_em inválido: esperado String ISO-8601.',
      );
    }
    final aparado = valor.trim();
    if (aparado.isEmpty) return null;
    return DateTime.parse(aparado).toUtc();
  }

  /// Converte a instância em um mapa compatível com persistência local de metadados públicos.
  ///
  /// Credenciais sensíveis (`access_token` e `refresh_token`) são intencionalmente omitidas
  /// para nunca residirem em texto plano em `SharedPreferences`, sendo persistidas exclusivamente
  /// no cofre criptografado por hardware (`ArmazenamentoSeguroSessao`).
  Map<String, dynamic> toMap() {
    return {
      'autor_id_publico': autorIdPublico,
      'autor_nome_publico': autorNomePublico,
      'clube_associacao': clubeAssociacao,
      'user_id': userId,
      'foto_url': fotoUrl,
      'perfil_remoto_confirmado': perfilRemotoConfirmado,
      'exclusao_agendada_em': exclusaoAgendadaEm?.toUtc().toIso8601String(),
    };
  }

  /// Reconstrói uma instância a partir de um [Map] de metadados públicos.
  factory PerfilEscalador.fromMap(Map<String, dynamic> map) {
    final userId = map['user_id'] as String?;
    final autenticado = userId != null && userId.trim().isNotEmpty;
    final idRecebido = map['autor_id_publico'] as String?;
    final idValido = autenticado
        ? (validarUid(idRecebido) ? idRecebido! : gerarUid())
        : '';
    return PerfilEscalador(
      autorIdPublico: idValido,
      autorNomePublico: map['autor_nome_publico'] as String? ?? '',
      clubeAssociacao: map['clube_associacao'] as String?,
      userId: userId,
      fotoUrl: (map['foto_url'] ?? map['avatar_url']) as String?,
      perfilRemotoConfirmado:
          (map['perfil_remoto_confirmado'] as bool?) ?? false,
      exclusaoAgendadaEm: _parsearExclusaoAgendadaEm(
        map['exclusao_agendada_em'],
      ),
    );
  }

  /// Serializa a instância em uma string JSON formatada.
  String toJson() => json.encode(toMap());

  /// Deserializa uma string JSON para uma instância de [PerfilEscalador].
  factory PerfilEscalador.fromJson(String source) =>
      PerfilEscalador.fromMap(json.decode(source) as Map<String, dynamic>);

  /// Cria uma cópia da instância permitindo a substituição seletiva de campos.
  PerfilEscalador copyWith({
    String? autorIdPublico,
    String? autorNomePublico,
    String? clubeAssociacao,
    String? userId,
    String? fotoUrl,
    String? accessToken,
    String? refreshToken,
    bool? perfilRemotoConfirmado,
    DateTime? exclusaoAgendadaEm,
    bool limparUserId = false,
    bool limparFotoUrl = false,
    bool limparClubeAssociacao = false,
    bool limparAccessToken = false,
    bool limparRefreshToken = false,
    bool limparExclusaoAgendadaEm = false,
  }) {
    return PerfilEscalador(
      autorIdPublico: limparUserId
          ? ''
          : (autorIdPublico ?? this.autorIdPublico),
      autorNomePublico: autorNomePublico ?? this.autorNomePublico,
      clubeAssociacao: limparClubeAssociacao
          ? null
          : (clubeAssociacao ?? this.clubeAssociacao),
      userId: limparUserId ? null : (userId ?? this.userId),
      fotoUrl: limparFotoUrl ? null : (fotoUrl ?? this.fotoUrl),
      accessToken: (limparUserId || limparAccessToken)
          ? null
          : (accessToken ?? this.accessToken),
      refreshToken: (limparUserId || limparRefreshToken)
          ? null
          : (refreshToken ?? this.refreshToken),
      perfilRemotoConfirmado: limparUserId
          ? false
          : (perfilRemotoConfirmado ?? this.perfilRemotoConfirmado),
      exclusaoAgendadaEm: (limparUserId || limparExclusaoAgendadaEm)
          ? null
          : (exclusaoAgendadaEm ?? this.exclusaoAgendadaEm),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PerfilEscalador &&
        other.autorIdPublico == autorIdPublico &&
        other.autorNomePublico == autorNomePublico &&
        other.clubeAssociacao == clubeAssociacao &&
        other.userId == userId &&
        other.fotoUrl == fotoUrl &&
        other.accessToken == accessToken &&
        other.refreshToken == refreshToken &&
        other.perfilRemotoConfirmado == perfilRemotoConfirmado &&
        other.exclusaoAgendadaEm == exclusaoAgendadaEm;
  }

  @override
  int get hashCode => Object.hash(
    autorIdPublico,
    autorNomePublico,
    clubeAssociacao,
    userId,
    fotoUrl,
    accessToken,
    refreshToken,
    perfilRemotoConfirmado,
    exclusaoAgendadaEm,
  );

  @override
  String toString() {
    return 'PerfilEscalador(autorIdPublico: $autorIdPublico, autorNomePublico: $autorNomePublico, clubeAssociacao: $clubeAssociacao, userId: $userId, fotoUrl: $fotoUrl)';
  }
}
