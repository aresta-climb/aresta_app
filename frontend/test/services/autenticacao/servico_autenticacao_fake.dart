// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:frontend/aresta_api/openapi/generated/dart/identidade_perfil.dart';
import 'package:frontend/data/modelos/perfil_escalador.dart';
import 'package:frontend/services/autenticacao/servico_autenticacao.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';

/// Biblioteca `test-only` de Fake determinístico em memória para [ServicoAutenticacao].
///
/// Substitui chamadas de rede/canais nativos em testes de UI, navegação e Robô Caótico
/// sem exigir fallbacks sintéticos no código de produção.
class ServicoAutenticacaoFake implements ServicoAutenticacao {
  final RepositorioCaderneta _repositorio;
  final ValueNotifier<bool> _contaJaExcluida = ValueNotifier<bool>(false);

  /// Código OTP numérico de 6 a 8 dígitos aceito como válido neste Fake.
  String codigoOtpEsperado;

  /// Quando `true`, simula uma conta recém-criada sem linha em `public.perfis`
  /// (`perfilRemotoConfirmado = false`, exigindo onboarding no 1º login).
  bool simularPrimeiroLoginSemPerfil;

  /// Nome sugerido opcionalmente por provedores OAuth (Google/Apple) no 1º login.
  String? nomeSugeridoOAuth;

  /// URL de foto sugerida opcionalmente por provedores OAuth (Google/Apple) no 1º login.
  String? fotoSugeridaOAuth;

  /// Quando preenchido, simula conta agendada para exclusão retornada no login.
  DateTime? exclusaoAgendadaEmSimulada;

  /// Quando `true`, lança [ExcecaoAutenticacaoCancelada] na próxima chamada a Google ou Apple.
  bool cancelarProximoLoginSocial;

  /// Quando `true`, consome [cancelarProximoLoginSocial] após o primeiro cancelamento simulado.
  final bool cancelarApenasUmaVez;

  /// Exceção determinística opcional lançada em [solicitarCodigoOtpEmail].
  Object? erroAoSolicitarOtp;

  /// Exceção determinística opcional lançada em [verificarCodigoOtpEmail].
  Object? erroAoVerificarOtp;

  /// Exceção determinística opcional lançada em [entrarComGoogle] e [entrarComApple].
  Object? erroNoLoginSocial;

  /// Exceção determinística opcional lançada em [garantirSessaoEPerfilSincronizados].
  Object? erroAoGarantirSessao;

  /// Callback opcional para personalizar o resultado de [garantirSessaoEPerfilSincronizados].
  Future<PerfilEscalador> Function({required bool forcarRenovacaoToken})?
  aoGarantirSessao;

  /// Exceção determinística opcional lançada em [agendarExclusaoConta].
  Object? erroAoAgendarExclusaoConta;

  /// Exceção determinística opcional lançada em [cancelarExclusaoConta].
  Object? erroAoCancelarExclusaoConta;

  /// Identificador público canônico opcional devolvido ao reconciliar `public.perfis`.
  String? autorIdPublicoRemotoReconciliado;

  /// Último e-mail validado com sucesso em [solicitarCodigoOtpEmail].
  String? ultimoEmailOtpSolicitado;

  /// Contador de envios de código OTP realizados com sucesso.
  int totalEnviosOtp = 0;

  /// Contador de renovações de token realizadas em [garantirSessaoEPerfilSincronizados].
  int totalRenovacoesToken = 0;

  /// Contador de agendamentos de exclusão concluídos com sucesso.
  int totalContasAgendadasExclusao = 0;

  /// Contador de cancelamentos de exclusão concluídos com sucesso.
  int totalExclusoesCanceladas = 0;

  /// Histórico de códigos de idioma enviados a [sincronizarIdiomaPreferido].
  final List<String> idiomasSincronizados = <String>[];

  /// Cria uma instância configurável de [ServicoAutenticacaoFake].
  ServicoAutenticacaoFake({
    RepositorioCaderneta? repositorio,
    this.codigoOtpEsperado = '123456',
    this.simularPrimeiroLoginSemPerfil = false,
    this.nomeSugeridoOAuth,
    this.fotoSugeridaOAuth,
    this.exclusaoAgendadaEmSimulada,
    this.cancelarProximoLoginSocial = false,
    this.cancelarApenasUmaVez = false,
    this.erroAoSolicitarOtp,
    this.erroAoVerificarOtp,
    this.erroNoLoginSocial,
    this.erroAoGarantirSessao,
    this.aoGarantirSessao,
    this.erroAoAgendarExclusaoConta,
    this.erroAoCancelarExclusaoConta,
    this.autorIdPublicoRemotoReconciliado,
  }) : _repositorio = repositorio ?? RepositorioCadernetaLocal.instancia;

  /// Permite configurar o estado de conta já purgada em testes do portão bloqueante.
  void definirContaJaExcluida(bool valor) {
    _contaJaExcluida.value = valor;
  }

  @override
  ValueListenable<PerfilEscalador> get perfilListenable =>
      _repositorio.perfilNotifier;

  @override
  ValueListenable<bool> get contaJaExcluidaListenable => _contaJaExcluida;

  @override
  PerfilEscalador obterPerfil() => _repositorio.obterPerfil();

  @override
  bool get estaAutenticado => _repositorio.obterPerfil().estaAutenticado;

  @override
  Future<void> solicitarCodigoOtpEmail({required String email}) async {
    final emailLimpo = ServicoAutenticacaoLocal.validarFormatoEmail(email);
    if (erroAoSolicitarOtp != null) {
      Error.throwWithStackTrace(erroAoSolicitarOtp!, StackTrace.current);
    }
    ultimoEmailOtpSolicitado = emailLimpo;
    totalEnviosOtp++;
  }

  @override
  Future<PerfilEscalador> verificarCodigoOtpEmail({
    required String email,
    required String codigo,
  }) async {
    final emailLimpo = ServicoAutenticacaoLocal.validarFormatoEmail(email);
    final codigoLimpo = ServicoAutenticacaoLocal.validarFormatoCodigoOtp(
      codigo,
    );
    if (erroAoVerificarOtp != null) {
      Error.throwWithStackTrace(erroAoVerificarOtp!, StackTrace.current);
    }
    if (codigoLimpo != codigoOtpEsperado) {
      throw const ExcecaoAutenticacao(
        'O código de acesso expirou ou é inválido.',
        ehErroUsuario: true,
      );
    }
    final atual = _repositorio.obterPerfil();
    final nomeFinal = simularPrimeiroLoginSemPerfil
        ? ''
        : (atual.autorNomePublico.isEmpty
              ? emailLimpo.split('@').first
              : atual.autorNomePublico);
    await _repositorio.salvarPerfil(
      atual.copyWith(
        userId: 'usr_fake_otp',
        autorNomePublico: nomeFinal,
        accessToken: 'jwt_fake_otp',
        refreshToken: 'refresh_fake_otp',
        perfilRemotoConfirmado: !simularPrimeiroLoginSemPerfil,
        exclusaoAgendadaEm: exclusaoAgendadaEmSimulada,
        limparExclusaoAgendadaEm: exclusaoAgendadaEmSimulada == null,
      ),
    );
    return _repositorio.obterPerfil();
  }

  @override
  Future<PerfilEscalador> entrarComGoogle() => _entrarSocial(
    userId: 'usr_fake_google',
    nomePadrao: 'Escalador Google',
  );

  @override
  Future<PerfilEscalador> entrarComApple() => _entrarSocial(
    userId: 'usr_fake_apple',
    nomePadrao: 'Escalador Apple',
  );

  Future<PerfilEscalador> _entrarSocial({
    required String userId,
    required String nomePadrao,
  }) async {
    if (cancelarProximoLoginSocial) {
      if (cancelarApenasUmaVez) {
        cancelarProximoLoginSocial = false;
      }
      throw const ExcecaoAutenticacaoCancelada();
    }
    if (erroNoLoginSocial != null) {
      Error.throwWithStackTrace(erroNoLoginSocial!, StackTrace.current);
    }
    final atual = _repositorio.obterPerfil();
    final nomeResolvido = simularPrimeiroLoginSemPerfil
        ? (nomeSugeridoOAuth ?? nomePadrao)
        : (atual.autorNomePublico.isEmpty
              ? (nomeSugeridoOAuth ?? nomePadrao)
              : atual.autorNomePublico);
    final fotoResolvida = fotoSugeridaOAuth ?? atual.fotoUrl;
    await _repositorio.salvarPerfil(
      atual.copyWith(
        userId: userId,
        autorNomePublico: nomeResolvido,
        fotoUrl: fotoResolvida,
        limparFotoUrl: fotoResolvida == null,
        accessToken: 'jwt_$userId',
        refreshToken: 'refresh_$userId',
        perfilRemotoConfirmado: !simularPrimeiroLoginSemPerfil,
        exclusaoAgendadaEm: exclusaoAgendadaEmSimulada,
        limparExclusaoAgendadaEm: exclusaoAgendadaEmSimulada == null,
      ),
    );
    return _repositorio.obterPerfil();
  }

  @override
  Future<PerfilEscalador> garantirSessaoEPerfilSincronizados({
    bool forcarRenovacaoToken = false,
  }) async {
    final atual = _repositorio.obterPerfil();
    if (!atual.estaAutenticado) return atual;
    if (aoGarantirSessao != null) {
      return aoGarantirSessao!(forcarRenovacaoToken: forcarRenovacaoToken);
    }
    if (erroAoGarantirSessao != null) {
      Error.throwWithStackTrace(erroAoGarantirSessao!, StackTrace.current);
    }

    var tokenFinal = atual.accessToken;
    if ((forcarRenovacaoToken || tokenFinal == null) &&
        atual.refreshToken != null) {
      totalRenovacoesToken++;
      tokenFinal = 'jwt_renovado_$totalRenovacoesToken';
    }

    await _repositorio.salvarPerfil(
      atual.copyWith(
        autorIdPublico:
            autorIdPublicoRemotoReconciliado ?? atual.autorIdPublico,
        accessToken: tokenFinal,
      ),
    );
    return _repositorio.obterPerfil();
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

    String? fotoFinal;
    if (removerFoto) {
      fotoFinal = null;
    } else if (novosBytesFotoWebp != null && novosBytesFotoWebp.isNotEmpty) {
      final hashHex = sha256.convert(novosBytesFotoWebp).toString();
      fotoFinal = construirUrlPublicaMidiaPerfil(
        atual.autorIdPublico,
        hashHex,
      );
    } else if (novaFotoUrl != null && novaFotoUrl.trim().isNotEmpty) {
      fotoFinal = novaFotoUrl.trim();
    } else {
      fotoFinal = atual.fotoUrl;
    }

    final confirmouRemoto = atual.estaAutenticado && nomeFinal.isNotEmpty
        ? true
        : atual.perfilRemotoConfirmado;

    await _repositorio.salvarPerfil(
      atual.copyWith(
        autorNomePublico: nomeFinal,
        fotoUrl: fotoFinal,
        limparFotoUrl: fotoFinal == null,
        clubeAssociacao: clubeFinal,
        limparClubeAssociacao: clubeFinal == null,
        perfilRemotoConfirmado: confirmouRemoto,
      ),
    );
    return _repositorio.obterPerfil();
  }

  @override
  Future<void> encerrarSessao() async {
    final atual = _repositorio.obterPerfil();
    if (!atual.estaAutenticado) return;
    _contaJaExcluida.value = false;
    await _repositorio.salvarPerfil(atual.copyWith(limparUserId: true));
  }

  @override
  Future<DateTime> agendarExclusaoConta() async {
    if (!estaAutenticado) {
      throw const ExcecaoAutenticacao(
        'Nenhuma conta autenticada ativa para excluir.',
        ehErroUsuario: true,
      );
    }
    if (erroAoAgendarExclusaoConta != null) {
      Error.throwWithStackTrace(
        erroAoAgendarExclusaoConta!,
        StackTrace.current,
      );
    }
    totalContasAgendadasExclusao++;
    final dataPrevista =
        exclusaoAgendadaEmSimulada ??
        DateTime.now().toUtc().add(const Duration(days: 7));
    await _repositorio.limparDadosContaExcluida();
    return dataPrevista;
  }

  @override
  Future<void> cancelarExclusaoConta() async {
    if (!estaAutenticado) {
      throw const ExcecaoAutenticacao(
        'Sua sessão expirou.',
        codigoStatusHttp: 401,
        ehErroUsuario: true,
      );
    }
    if (erroAoCancelarExclusaoConta != null) {
      final erro = erroAoCancelarExclusaoConta!;
      if (erro is ExcecaoAutenticacao &&
          erro.codigoStatusHttp == 404 &&
          erro.codigoErroServidor == 'PT404') {
        _contaJaExcluida.value = true;
      }
      Error.throwWithStackTrace(erro, StackTrace.current);
    }
    totalExclusoesCanceladas++;
    exclusaoAgendadaEmSimulada = null;
    _contaJaExcluida.value = false;
    await _repositorio.salvarPerfil(
      _repositorio.obterPerfil().copyWith(limparExclusaoAgendadaEm: true),
    );
  }

  @override
  Future<void> sincronizarIdiomaPreferido(String codigoIdioma) async {
    final normalizado = normalizarIdiomaPreferido(codigoIdioma);
    if (normalizado != null) {
      idiomasSincronizados.add(normalizado);
    }
  }
}
