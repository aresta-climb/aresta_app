// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../aresta_api/openapi/generated/dart/identidade_perfil.dart';
import '../../data/modelos/perfil_escalador.dart';
import '../../idioma/tradutor_app.dart';
import '../caderneta/repositorio_caderneta.dart';
import '../comunidade/armazenamento_fila_interacoes.dart';
import '../firebase/app_logger.dart';
import '../firebase/remote_config.dart';
import '../http/cliente_http_aresta.dart';
import 'cliente_supabase_autenticacao.dart';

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
  /// Mensagem descritiva amigável em português destinada à exibição ao escalador.
  final String mensagem;

  /// Código de status HTTP retornado pelo servidor, quando aplicável.
  @override
  final int? codigoStatusHttp;

  /// Indica se a falha decorre de entrada inválida do usuário (formato de e-mail,
  /// código OTP incorreto/expirado ou limite de frequência) e não deve abrir erro no Sentry.
  final bool ehErroUsuario;

  /// Segundos exatos de bloqueio informados pelo servidor em rate-limit de OTP, quando disponível.
  final int? segundosCooldownServidor;

  /// Indica se a falha decorre da ausência de conta Google cadastrada no dispositivo Android (`NoCredentialException`).
  final bool semCredencialDispositivo;

  /// Detalhe técnico interno para diagnóstico em observabilidade.
  final String? causaTecnica;

  /// Cria uma instância imutável de [ExcecaoAutenticacao].
  const ExcecaoAutenticacao(
    this.mensagem, {
    this.codigoStatusHttp,
    this.ehErroUsuario = true,
    this.segundosCooldownServidor,
    this.semCredencialDispositivo = false,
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
  });
}

/// Contrato da camada de serviço responsável pela autenticação sem senha e vínculo do [PerfilEscalador].
abstract class ServicoAutenticacao {
  /// Notificador reativo do perfil atual do escalador.
  ValueListenable<PerfilEscalador> get perfilListenable;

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

  /// Encerra a sessão autenticada, limpando o `userId` e preservando os dados offline locais.
  Future<void> encerrarSessao();

  /// Limpa os avatares no Cloudflare R2 (*Fail-Fast*), exclui irreversivelmente a conta
  /// autenticada no Supabase (`auth.users`, `perfis`, `cadenas`) e limpa os dados locais.
  Future<void> excluirConta();
}

/// Implementação de produção de [ServicoAutenticacao] integrada ao [RepositorioCaderneta], Supabase e Cloudflare R2.
class ServicoAutenticacaoLocal implements ServicoAutenticacao {
  static final RegExp _regexCodigoOtp = RegExp(r'^\d{6,8}$');

  static ServicoAutenticacao? _instanciaCompartilhada;

  /// Instância compartilhada padrão do serviço de autenticação.
  static ServicoAutenticacao get instancia =>
      _instanciaCompartilhada ??= ServicoAutenticacaoLocal();

  /// Permite substituir a instância compartilhada em testes de integração.
  static set instancia(ServicoAutenticacao? valor) {
    _instanciaCompartilhada = valor;
  }

  /// Redefine a instância compartilhada para o estado inicial em testes.
  static void redefinirParaTestes() {
    _instanciaCompartilhada = null;
  }

  final RepositorioCaderneta _repositorio;
  final ClienteSupabaseAutenticacao _clienteSupabase;
  final String Function() _obterAnonKeySupabase;
  final Future<void> Function(String autorIdPublico)? _aoLimparSessaoAutor;
  Future<PerfilEscalador>? _renovacaoEmAndamento;

  /// Cria uma instância de [ServicoAutenticacaoLocal].
  ServicoAutenticacaoLocal({
    RepositorioCaderneta? repositorio,
    ClienteSupabaseAutenticacao? clienteSupabase,
    ClienteHttpAresta? clienteHttp,
    String Function()? obterUrlSupabase,
    String Function()? obterUrlMidiaPerfil,
    String Function()? obterAnonKeySupabase,
    Future<void> Function(String autorIdPublico)? aoLimparSessaoAutor,
  }) : _repositorio = repositorio ?? RepositorioCadernetaLocal.instancia,
       _clienteSupabase =
           clienteSupabase ??
           ClienteSupabaseAutenticacao(
             clienteHttp: clienteHttp,
             obterUrlSupabase: obterUrlSupabase,
             obterUrlMidiaPerfil: obterUrlMidiaPerfil,
           ),
       _obterAnonKeySupabase =
           obterAnonKeySupabase ??
           (() => RemoteConfigService.instance.supabaseAnonKey),
       _aoLimparSessaoAutor =
           aoLimparSessaoAutor ?? _expurgarFilaComunidadeDoAutor;

  static Future<void> _expurgarFilaComunidadeDoAutor(String autorIdPublico) =>
      ArmazenamentoFilaInteracoes().expurgarDadosDoAutor(autorIdPublico);

  @override
  ValueListenable<PerfilEscalador> get perfilListenable =>
      _repositorio.perfilNotifier;

  @override
  PerfilEscalador obterPerfil() => _repositorio.obterPerfil();

  @override
  bool get estaAutenticado => _repositorio.obterPerfil().estaAutenticado;

  /// Valida sintaticamente um endereço de [email], lançando [ExcecaoAutenticacao] de entrada de usuário.
  static String validarFormatoEmail(String email) {
    final emailLimpo = email.trim();
    final partes = emailLimpo.split('@');
    if (partes.length != 2 ||
        partes[0].isEmpty ||
        !partes[1].contains('.') ||
        partes[1].startsWith('.') ||
        partes[1].endsWith('.')) {
      throw ExcecaoAutenticacao(
        tr(ChaveTexto.authSrvEmailInvalido),
        ehErroUsuario: true,
      );
    }
    return emailLimpo;
  }

  /// Normaliza e valida um [codigo] OTP numérico de 6 a 8 dígitos.
  static String validarFormatoCodigoOtp(String codigo) {
    final normalizado = codigo.replaceAll(RegExp(r'\s+'), '');
    if (!_regexCodigoOtp.hasMatch(normalizado)) {
      throw ExcecaoAutenticacao(
        tr(ChaveTexto.authValidacaoCodigo6Digitos),
        ehErroUsuario: true,
      );
    }
    return normalizado;
  }

  String _exigirAnonKey() {
    final anonKey = _obterAnonKeySupabase().trim();
    if (anonKey.isEmpty) {
      throw ExcecaoAutenticacao(
        tr(ChaveTexto.authServicoIndisponivel),
        ehErroUsuario: false,
        causaTecnica: 'supabaseAnonKey vazia em ServicoAutenticacaoLocal',
      );
    }
    return anonKey;
  }

  Future<PerfilEscalador> _salvarPerfilAutenticado({
    required PerfilEscalador perfilAtual,
    required ResultadoProvedorAutenticacao resultado,
    bool sincronizarCaderneta = true,
  }) async {
    final nomeResolvido =
        (resultado.nomeExibicao != null &&
            resultado.nomeExibicao!.trim().isNotEmpty)
        ? resultado.nomeExibicao!.trim()
        : perfilAtual.autorNomePublico;
    final fotoResolvida = resultado.perfilExisteNoServidor
        ? resultado.fotoUrl
        : (resultado.fotoUrl ?? perfilAtual.fotoUrl);
    final clubeResolvido = resultado.perfilExisteNoServidor
        ? resultado.clubeAssociacao
        : (resultado.clubeAssociacao ?? perfilAtual.clubeAssociacao);

    final novoPerfil = perfilAtual.copyWith(
      autorIdPublico:
          resultado.autorIdPublicoRemoto ?? perfilAtual.autorIdPublico,
      userId: resultado.userId,
      autorNomePublico: nomeResolvido,
      fotoUrl: fotoResolvida,
      limparFotoUrl: fotoResolvida == null,
      clubeAssociacao: clubeResolvido,
      limparClubeAssociacao: clubeResolvido == null,
      accessToken: resultado.accessToken,
      refreshToken: resultado.refreshToken ?? perfilAtual.refreshToken,
      perfilRemotoConfirmado: resultado.perfilExisteNoServidor,
    );
    await _repositorio.salvarPerfil(novoPerfil);
    if (sincronizarCaderneta) {
      await _repositorio.sincronizarComNuvem();
    }
    return _repositorio.obterPerfil();
  }

  @override
  Future<void> solicitarCodigoOtpEmail({required String email}) async {
    final emailLimpo = validarFormatoEmail(email);
    final anonKey = _exigirAnonKey();
    await _clienteSupabase.solicitarCodigoOtpEmail(
      email: emailLimpo,
      anonKey: anonKey,
    );
  }

  @override
  Future<PerfilEscalador> verificarCodigoOtpEmail({
    required String email,
    required String codigo,
  }) async {
    final emailLimpo = validarFormatoEmail(email);
    final codigoLimpo = validarFormatoCodigoOtp(codigo);
    final anonKey = _exigirAnonKey();
    final atual = _repositorio.obterPerfil();

    final resultado = await _clienteSupabase.verificarCodigoOtpEmail(
      email: emailLimpo,
      codigo: codigoLimpo,
      autorIdPublicoLocal: atual.autorIdPublico,
      anonKey: anonKey,
    );

    return _salvarPerfilAutenticado(perfilAtual: atual, resultado: resultado);
  }

  @override
  Future<PerfilEscalador> entrarComGoogle() async {
    final anonKey = _exigirAnonKey();
    final atual = _repositorio.obterPerfil();
    final resultado = await _clienteSupabase.autenticarGoogleOAuth(
      autorIdPublicoLocal: atual.autorIdPublico,
      anonKey: anonKey,
    );
    return _salvarPerfilAutenticado(perfilAtual: atual, resultado: resultado);
  }

  @override
  Future<PerfilEscalador> entrarComApple() async {
    final anonKey = _exigirAnonKey();
    final atual = _repositorio.obterPerfil();
    final resultado = await _clienteSupabase.autenticarAppleOAuth(
      autorIdPublicoLocal: atual.autorIdPublico,
      anonKey: anonKey,
    );
    return _salvarPerfilAutenticado(perfilAtual: atual, resultado: resultado);
  }

  @override
  Future<PerfilEscalador> garantirSessaoEPerfilSincronizados({
    bool forcarRenovacaoToken = false,
  }) async {
    final atual = _repositorio.obterPerfil();
    if (!atual.estaAutenticado) {
      return atual;
    }

    final anonKey = _exigirAnonKey();
    final precisaRenovar = forcarRenovacaoToken || atual.accessToken == null;
    if (precisaRenovar && atual.refreshToken != null) {
      return _renovarSessaoCompartilhada(anonKey: anonKey);
    }

    if (atual.accessToken != null) {
      final sincronizado = await _clienteSupabase
          .garantirLinhaPerfisSincronizada(
            anonKey: anonKey,
            accessToken: atual.accessToken!,
            userId: atual.userId!,
            autorIdPublico: atual.autorIdPublico,
            nomePublico: atual.autorNomePublico,
            fotoUrl: atual.fotoUrl,
            clubeAssociacao: atual.clubeAssociacao,
          );
      await _repositorio.salvarPerfil(
        atual.copyWith(
          autorIdPublico: sincronizado.autorIdPublico,
          autorNomePublico: sincronizado.nomePublico,
          fotoUrl: sincronizado.fotoUrl,
          limparFotoUrl: sincronizado.fotoUrl == null,
          clubeAssociacao: sincronizado.clubeAssociacao,
          limparClubeAssociacao: sincronizado.clubeAssociacao == null,
          perfilRemotoConfirmado:
              sincronizado.existeNoServidor || atual.perfilRemotoConfirmado,
        ),
      );
      return _repositorio.obterPerfil();
    }

    return atual;
  }

  Future<PerfilEscalador> _renovarSessaoCompartilhada({
    required String anonKey,
  }) {
    final emVoo = _renovacaoEmAndamento;
    if (emVoo != null) {
      return emVoo;
    }
    final operacao = () async {
      try {
        final atual = _repositorio.obterPerfil();
        final renovado = await _clienteSupabase.renovarSessaoComRefreshToken(
          refreshToken: atual.refreshToken!,
          autorIdPublicoLocal: atual.autorIdPublico,
          nomeFallback: atual.autorNomePublico,
          anonKey: anonKey,
        );
        return await _salvarPerfilAutenticado(
          perfilAtual: _repositorio.obterPerfil(),
          resultado: renovado,
          sincronizarCaderneta: false,
        );
      } finally {
        _renovacaoEmAndamento = null;
      }
    }();
    _renovacaoEmAndamento = operacao;
    return operacao;
  }

  @override
  Future<PerfilEscalador> atualizarPerfilRemoto({
    String? novoNome,
    String? novaFotoUrl,
    Uint8List? novosBytesFotoWebp,
    bool removerFoto = false,
    String? novoClubeAssociacao,
    bool atualizarClubeAssociacao = false,
  }) async {
    final atual = _repositorio.obterPerfil();
    final nomeFinal = (novoNome != null && novoNome.trim().isNotEmpty)
        ? novoNome.trim()
        : atual.autorNomePublico;
    final clubeFinal = atualizarClubeAssociacao
        ? normalizarClubeAssociacao(novoClubeAssociacao)
        : atual.clubeAssociacao;
    var fotoFinal = removerFoto
        ? null
        : ((novaFotoUrl != null && novaFotoUrl.trim().isNotEmpty)
              ? novaFotoUrl.trim()
              : atual.fotoUrl);

    final anonKey = _obterAnonKeySupabase().trim();
    final accessToken = atual.accessToken;
    var confirmouRemoto = atual.perfilRemotoConfirmado;

    if (atual.estaAutenticado &&
        accessToken != null &&
        accessToken.isNotEmpty &&
        anonKey.isNotEmpty &&
        nomeFinal.isNotEmpty) {
      final resultadoSync = await _clienteSupabase.sincronizarPerfilAtualizado(
        anonKey: anonKey,
        accessToken: accessToken,
        userId: atual.userId!,
        autorIdPublico: atual.autorIdPublico,
        nomeFinal: nomeFinal,
        fotoFinal: fotoFinal,
        bytesFotoWebp: novosBytesFotoWebp,
        removerFoto: removerFoto,
        clubeFinal: clubeFinal,
      );
      fotoFinal = resultadoSync.fotoUrl;
      confirmouRemoto = resultadoSync.confirmadoNoServidor;
    }

    final atualizado = atual.copyWith(
      autorNomePublico: nomeFinal,
      fotoUrl: fotoFinal,
      limparFotoUrl: fotoFinal == null,
      clubeAssociacao: clubeFinal,
      limparClubeAssociacao: clubeFinal == null,
      perfilRemotoConfirmado: confirmouRemoto,
    );
    await _repositorio.salvarPerfil(atualizado);
    return _repositorio.obterPerfil();
  }

  @override
  Future<void> encerrarSessao() async {
    final atual = _repositorio.obterPerfil();
    if (!atual.estaAutenticado) {
      return;
    }
    final accessToken = atual.accessToken;
    final anonKey = _obterAnonKeySupabase().trim();
    if (accessToken != null && accessToken.isNotEmpty && anonKey.isNotEmpty) {
      await _clienteSupabase.encerrarSessaoRemota(
        anonKey: anonKey,
        accessToken: accessToken,
      );
    }
    await _aoLimparSessaoAutor?.call(atual.autorIdPublico);
    await _repositorio.salvarPerfil(atual.copyWith(limparUserId: true));
  }

  @override
  Future<void> excluirConta() async {
    final atual = _repositorio.obterPerfil();
    if (!atual.estaAutenticado) {
      throw const ExcecaoAutenticacao(
        'Nenhuma conta autenticada ativa para excluir.',
        ehErroUsuario: true,
      );
    }

    final anonKey = _exigirAnonKey();
    final tokenInicial = atual.accessToken;
    if (tokenInicial == null && atual.refreshToken == null) {
      throw const ExcecaoAutenticacao(
        'Sessão expirada. Entre novamente para confirmar a exclusão da conta.',
        ehErroUsuario: true,
      );
    }

    final limparMidiaR2 =
        atual.perfilRemotoConfirmado || (atual.fotoUrl != null);

    try {
      if (tokenInicial == null) {
        throw const ExcecaoAutenticacao('', codigoStatusHttp: 401);
      }
      await _clienteSupabase.excluirContaAutenticada(
        anonKey: anonKey,
        accessToken: tokenInicial,
        limparMidiaR2: limparMidiaR2,
      );
    } on ExcecaoAutenticacao catch (e) {
      if (e.codigoStatusHttp == 401 && atual.refreshToken != null) {
        final renovado = await garantirSessaoEPerfilSincronizados(
          forcarRenovacaoToken: true,
        );
        final tokenRenovado = renovado.accessToken;
        if (tokenRenovado == null || tokenRenovado.isEmpty) {
          throw const ExcecaoAutenticacao(
            'Sessão expirada. Entre novamente para confirmar a exclusão da conta.',
            ehErroUsuario: true,
          );
        }
        await _clienteSupabase.excluirContaAutenticada(
          anonKey: anonKey,
          accessToken: tokenRenovado,
          limparMidiaR2: limparMidiaR2,
        );
      } else {
        rethrow;
      }
    }

    await _aoLimparSessaoAutor?.call(atual.autorIdPublico);
    await _repositorio.limparDadosContaExcluida();
  }
}
