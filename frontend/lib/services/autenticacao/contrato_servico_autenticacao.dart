// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/foundation.dart';
import '../../data/modelos/perfil_escalador.dart';
import '../firebase/app_logger.dart';

/// Exceção lançada quando o escalador fecha ou cancela voluntariamente o modal de autenticação.
class ExcecaoAutenticacaoCancelada implements Exception {
  /// Cria uma instância constante de [ExcecaoAutenticacaoCancelada].
  const ExcecaoAutenticacaoCancelada();

  @override
  String toString() =>
      'ExcecaoAutenticacaoCancelada: Operação cancelada voluntariamente pelo escalador.';
}

/// Exceção de domínio lançada quando uma operação de autenticação ou validação falha.
class ExcecaoAutenticacao implements Exception, ExcecaoComStatusHttp {
  /// Mensagem descritiva amigável destinada à exibição ao escalador.
  final String mensagem;

  /// Código de status HTTP retornado pelo servidor, quando aplicável.
  @override
  final int? codigoStatusHttp;

  /// Código estruturado retornado por GoTrue (`error_code`/`error`) ou PostgREST (`code` string, ex.: `PT404`, `PGRST202`).
  final String? codigoErroServidor;

  /// Indica se a sessão foi definitivamente revogada ou purgada no servidor (evitando alertas no Sentry).
  final bool sessaoRevogada;

  /// Indica se a falha decorre de entrada inválida do usuário (formato de e-mail,
  /// código OTP incorreto/expirado ou limite de frequência) e não deve abrir erro no Sentry.
  final bool ehErroUsuario;

  /// Segundos exatos de bloqueio informados pelo servidor em rate-limit de OTP, quando disponível.
  final int? segundosCooldownServidor;

  /// Indica se a falha decorre da ausência de conta Google cadastrada no dispositivo Android (`NoCredentialException`).
  final bool semCredencialDispositivo;

  /// Indica que uma resposta HTTP 2xx do servidor violou o contrato JSON esperado.
  final bool payloadMalformado;

  /// Detalhe técnico interno para diagnóstico em observabilidade.
  final String? causaTecnica;

  /// Cria uma instância imutável de [ExcecaoAutenticacao].
  const ExcecaoAutenticacao(
    this.mensagem, {
    this.codigoStatusHttp,
    this.codigoErroServidor,
    this.sessaoRevogada = false,
    this.ehErroUsuario = true,
    this.segundosCooldownServidor,
    this.semCredencialDispositivo = false,
    this.payloadMalformado = false,
    this.causaTecnica,
  });

  @override
  String toString() => causaTecnica != null
      ? 'ExcecaoAutenticacao($causaTecnica): $mensagem'
      : 'ExcecaoAutenticacao: $mensagem';
}

/// Representa a resposta validada de um provedor de autenticação (OTP de e-mail, Google ou Apple).
class ResultadoProvedorAutenticacao {
  /// Identificador único do usuário retornado pelo Supabase Auth.
  final String userId;

  /// Nome de exibição retornado por `public.perfis` ou sugerido por provedor OAuth, quando disponível.
  final String? nomeExibicao;

  /// URL da foto de perfil retornada por `public.perfis` ou sugerida por provedor OAuth, quando disponível.
  final String? fotoUrl;

  /// Clube ou associação recuperado de `public.perfis`, quando disponível.
  final String? clubeAssociacao;

  /// Token JWT de sessão do Supabase Auth, quando disponível.
  final String? accessToken;

  /// Token de renovação da sessão GoTrue, quando disponível.
  final String? refreshToken;

  /// Identificador público NanoID 14c recuperado do banco remoto, quando existente.
  final String? autorIdPublicoRemoto;

  /// Indica se o usuário já possui registro persistido em `public.perfis` (`false` no 1º login).
  final bool perfilExisteNoServidor;

  /// Data/hora UTC agendada para exclusão definitiva da conta, quando em carência.
  final DateTime? exclusaoAgendadaEm;

  /// Código de idioma preferido retornado de `public.perfis`, quando presente.
  final String? idiomaPreferido;

  /// Indica se os dados de `public.perfis` vieram de resposta fresca do servidor (e não de cache offline).
  final bool respondeuDoServidor;

  /// Cria uma instância imutável de [ResultadoProvedorAutenticacao].
  const ResultadoProvedorAutenticacao({
    required this.userId,
    this.nomeExibicao,
    this.fotoUrl,
    this.clubeAssociacao,
    this.accessToken,
    this.refreshToken,
    this.autorIdPublicoRemoto,
    this.perfilExisteNoServidor = false,
    this.exclusaoAgendadaEm,
    this.idiomaPreferido,
    this.respondeuDoServidor = false,
  });
}

/// Contrato da camada de serviço responsável pela autenticação sem senha e vínculo do [PerfilEscalador].
abstract class ServicoAutenticacao {
  /// Notificador reativo do perfil atual do escalador.
  ValueListenable<PerfilEscalador> get perfilListenable;

  /// Notificador reativo indicando que a conta em carência já foi purgada definitivamente no servidor.
  ValueListenable<bool> get contaJaExcluidaListenable;

  /// Retorna o [PerfilEscalador] ativo no momento.
  PerfilEscalador obterPerfil();

  /// Indica se há um usuário autenticado vinculado ao perfil atual.
  bool get estaAutenticado;

  /// Solicita o envio de um código OTP numérico de 6 a 8 dígitos para o [email] informado.
  Future<void> solicitarCodigoOtpEmail({required String email});

  /// Valida o [codigo] OTP numérico de 6 a 8 dígitos enviado para [email] e vincula a sessão ao perfil local.
  Future<PerfilEscalador> verificarCodigoOtpEmail({
    required String email,
    required String codigo,
  });

  /// Autentica o escalador utilizando sua conta Google (Gmail) in-app via Supabase.
  Future<PerfilEscalador> entrarComGoogle();

  /// Autentica o escalador utilizando sua conta Apple (Apple ID) nativa via Supabase.
  Future<PerfilEscalador> entrarComApple();

  /// Garante que a sessão autenticada possua JWT válido e reconcilie `public.perfis`.
  Future<PerfilEscalador> garantirSessaoEPerfilSincronizados({
    bool forcarRenovacaoToken = false,
  });

  /// Conclui o onboarding inicial ou atualiza nome, foto (`512x512` WebP no R2 ou avatar padrão)
  /// e clube/associação em `public.perfis`, R2 e GoTrue.
  Future<PerfilEscalador> atualizarPerfilRemoto({
    String? novoNome,
    String? novaFotoUrl,
    Uint8List? novosBytesFotoWebp,
    bool removerFoto = false,
    String? novoClubeAssociacao,
    bool atualizarClubeAssociacao = false,
  });

  /// Encerra a sessão autenticada limpando apenas credenciais locais, disparando `logout?scope=local`
  /// de forma não bloqueante e preservando croquis offline.
  Future<void> encerrarSessao();

  /// Agenda a exclusão definitiva da conta com carência de 7 dias, revoga todas as sessões
  /// (`logout?scope=global`), limpa apenas dados da conta local (preservando croquis offline)
  /// e retorna o timestamp UTC confirmado pelo servidor.
  Future<DateTime> agendarExclusaoConta();

  /// Cancela o agendamento de exclusão dentro da carência de 7 dias, restaurando o acesso
  /// normal ao aplicativo e retomando a sincronização da caderneta e do idioma preferido.
  Future<void> cancelarExclusaoConta();

  /// Sincroniza `idioma_preferido` em `public.perfis` preservando os campos remotos da linha fresca.
  Future<void> sincronizarIdiomaPreferido(String codigoIdioma);
}
