// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import '../../aresta_api/openapi/generated/dart/identidade_perfil.dart';
import '../../data/modelos/perfil_escalador.dart';
import '../../i18n/generated/strings.g.dart';
import '../caderneta/repositorio_caderneta.dart';
import '../firebase/app_logger.dart';
import 'cliente_supabase_autenticacao.dart';
import 'contrato_servico_autenticacao.dart';

/// Orquestra o ciclo de vida da carência de exclusão de conta (7 dias) e revogação remota de sessões.
///
/// Concentra as chamadas às RPCs `agendar_exclusao_minha_conta` e `cancelar_exclusao_minha_conta`,
/// verificação somente-leitura pós-timeout/payload malformado, revogação via `/auth/v1/logout`
/// (`scope=local` e `scope=global`) e limpeza isolada de dados locais da conta.
class CoordenadorExclusaoConta {
  final RepositorioCaderneta _repositorio;
  final ClienteSupabaseAutenticacao _clienteSupabase;
  final String Function() _exigirAnonKey;
  final String Function() _obterAnonKeyOpcional;
  final Future<PerfilEscalador> Function({bool forcarRenovacaoToken})
  _garantirSessaoSincronizada;
  final int Function() _obterGeracaoSessao;
  final void Function() _avancarGeracaoSessao;
  final void Function(bool) _definirContaJaExcluida;
  final Future<void> Function()? Function() _obterLimpadorInteracoesLocais;
  final String Function() _obterCodigoIdiomaAtual;

  /// Cria uma instância de [CoordenadorExclusaoConta].
  CoordenadorExclusaoConta({
    required RepositorioCaderneta repositorio,
    required ClienteSupabaseAutenticacao clienteSupabase,
    required String Function() exigirAnonKey,
    required String Function() obterAnonKeyOpcional,
    required Future<PerfilEscalador> Function({bool forcarRenovacaoToken})
    garantirSessaoSincronizada,
    required int Function() obterGeracaoSessao,
    required void Function() avancarGeracaoSessao,
    required void Function(bool) definirContaJaExcluida,
    required Future<void> Function()? Function() obterLimpadorInteracoesLocais,
    required String Function() obterCodigoIdiomaAtual,
  }) : _repositorio = repositorio,
       _clienteSupabase = clienteSupabase,
       _exigirAnonKey = exigirAnonKey,
       _obterAnonKeyOpcional = obterAnonKeyOpcional,
       _garantirSessaoSincronizada = garantirSessaoSincronizada,
       _obterGeracaoSessao = obterGeracaoSessao,
       _avancarGeracaoSessao = avancarGeracaoSessao,
       _definirContaJaExcluida = definirContaJaExcluida,
       _obterLimpadorInteracoesLocais = obterLimpadorInteracoesLocais,
       _obterCodigoIdiomaAtual = obterCodigoIdiomaAtual;

  /// Revoga a sessão remota em modo observável (nunca reverte exclusão já durável no servidor).
  Future<void> encerrarSessaoRemotaBestEffort({
    required String? accessToken,
    required String escopo,
  }) async {
    final anonKey = _obterAnonKeyOpcional().trim();
    if (accessToken == null || accessToken.isEmpty || anonKey.isEmpty) return;
    try {
      await _clienteSupabase.encerrarSessaoRemota(
        anonKey: anonKey,
        accessToken: accessToken,
        escopo: escopo,
      );
    } on ExcecaoAutenticacao catch (e, stackTrace) {
      if (e.codigoStatusHttp == 401 || e.codigoStatusHttp == 403) {
        AppLogger.instance.logAviso(
          'Logout remoto ($escopo) retornou HTTP ${e.codigoStatusHttp}; prosseguindo.',
          origem: 'autenticacao',
          acao: 'logout_remoto_http_ignorado',
        );
      } else {
        AppLogger.instance.logError(
          'Falha HTTP ao revogar sessão remota ($escopo)',
          error: e,
          stackTrace: stackTrace,
        );
      }
    } catch (e, stackTrace) {
      if (AppLogger.isFalhaConexaoOuTimeout(e)) {
        AppLogger.instance.logAviso(
          'Logout remoto ($escopo) indisponível offline: $e',
          origem: 'autenticacao',
          acao: 'logout_remoto_offline',
        );
      } else {
        AppLogger.instance.logError(
          'Falha inesperada ao revogar sessão remota ($escopo)',
          error: e,
          stackTrace: stackTrace,
        );
      }
    }
  }

  void _registrarErroObservavel(
    String contexto,
    Object erro,
    StackTrace stackTrace,
  ) {
    if (AppLogger.isFalhaConexaoOuTimeout(erro)) {
      AppLogger.instance.logAviso(
        '$contexto ($erro)',
        origem: 'exclusao_conta',
        acao: 'falha_conexao_ou_timeout',
      );
    } else {
      AppLogger.instance.logError(
        contexto,
        error: erro,
        stackTrace: stackTrace,
      );
    }
  }

  Future<DateTime?> _verificarAgendamentoSomenteLeitura({
    required String anonKey,
    required PerfilEscalador perfil,
    required String accessToken,
  }) async {
    try {
      final linha = await _clienteSupabase.garantirLinhaPerfisSincronizada(
        anonKey: anonKey,
        accessToken: accessToken,
        userId: perfil.userId!,
        autorIdPublico: perfil.autorIdPublico,
        nomePublico: perfil.autorNomePublico,
        fotoUrl: perfil.fotoUrl,
        clubeAssociacao: perfil.clubeAssociacao,
        exigirRespostaRemota: true,
      );
      return linha.exclusaoAgendadaEm;
    } catch (e, stackTrace) {
      _registrarErroObservavel(
        'Falha na verificação somente-leitura após agendar_exclusao_minha_conta',
        e,
        stackTrace,
      );
      return null;
    }
  }

  Future<String> _renovarTokenObrigatorio(String mensagemSessaoExpirada) async {
    final renovado = await _garantirSessaoSincronizada(
      forcarRenovacaoToken: true,
    );
    if (!renovado.estaAutenticado || renovado.accessToken == null) {
      throw ExcecaoAutenticacao(
        mensagemSessaoExpirada,
        codigoStatusHttp: 401,
        sessaoRevogada: true,
        ehErroUsuario: true,
      );
    }
    return renovado.accessToken!;
  }

  Future<String> _obterTokenAtivo({
    required PerfilEscalador perfil,
    required String mensagemSessaoExpirada,
  }) async {
    final tokenAtual = perfil.accessToken;
    if (tokenAtual != null) return tokenAtual;
    if (perfil.refreshToken == null) {
      throw ExcecaoAutenticacao(
        mensagemSessaoExpirada,
        codigoStatusHttp: 401,
        ehErroUsuario: true,
      );
    }
    return _renovarTokenObrigatorio(mensagemSessaoExpirada);
  }

  Future<({DateTime dataAgendadaUtc, String tokenUsado})>
  _executarAgendamentoComClassificacao({
    required String anonKey,
    required PerfilEscalador perfil,
    required String accessToken,
    required bool podeRenovarToken,
  }) async {
    try {
      final dataUtc = await _clienteSupabase.agendarExclusaoContaAutenticada(
        anonKey: anonKey,
        accessToken: accessToken,
      );
      return (dataAgendadaUtc: dataUtc, tokenUsado: accessToken);
    } on ExcecaoAutenticacao catch (e, stackTrace) {
      if (e.codigoStatusHttp == 401 &&
          podeRenovarToken &&
          perfil.refreshToken != null) {
        final novoToken = await _renovarTokenObrigatorio(
          t.auth.srvSessaoExpirada,
        );
        return _executarAgendamentoComClassificacao(
          anonKey: anonKey,
          perfil: perfil,
          accessToken: novoToken,
          podeRenovarToken: false,
        );
      }
      if (e.payloadMalformado) {
        AppLogger.instance.logError(
          'Resposta 2xx malformada em agendar_exclusao_minha_conta',
          error: e,
          stackTrace: stackTrace,
        );
        final confirmado = await _verificarAgendamentoSomenteLeitura(
          anonKey: anonKey,
          perfil: perfil,
          accessToken: accessToken,
        );
        if (confirmado == null) rethrow;
        return (dataAgendadaUtc: confirmado, tokenUsado: accessToken);
      }
      if (!e.ehErroUsuario) {
        AppLogger.instance.logError(
          'Falha técnica ao agendar exclusão de conta',
          error: e,
          stackTrace: stackTrace,
        );
      }
      rethrow;
    } catch (e, stackTrace) {
      if (AppLogger.isFalhaConexaoOuTimeout(e)) {
        final confirmado = await _verificarAgendamentoSomenteLeitura(
          anonKey: anonKey,
          perfil: perfil,
          accessToken: accessToken,
        );
        if (confirmado == null) {
          AppLogger.instance.logAviso(
            'Agendamento de exclusão interrompido sem confirmação remota: $e',
            origem: 'exclusao_conta',
            acao: 'agendamento_sem_confirmacao',
          );
          rethrow;
        }
        return (dataAgendadaUtc: confirmado, tokenUsado: accessToken);
      }
      AppLogger.instance.logError(
        'Erro inesperado ao agendar exclusão de conta',
        error: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  /// Agenda a exclusão definitiva com carência de 7 dias, revoga sessões globalmente e limpa dados da conta local.
  Future<DateTime> agendarExclusaoConta() async {
    final atual = _repositorio.obterPerfil();
    if (!atual.estaAutenticado) {
      throw ExcecaoAutenticacao(
        t.perfil.excluirSemContaAtiva,
        ehErroUsuario: true,
      );
    }

    final limpadorInteracoes = _obterLimpadorInteracoesLocais();
    if (limpadorInteracoes == null) {
      final erro = StateError(
        'Limpador de interações locais não configurado antes de agendar exclusão de conta.',
      );
      AppLogger.instance.logError(
        'Configuração ausente de limpador de interações locais ao agendar exclusão',
        error: erro,
        stackTrace: StackTrace.current,
      );
      throw erro;
    }

    final geracaoInicial = _obterGeracaoSessao();
    final userIdInicial = atual.userId;

    final anonKey = _exigirAnonKey();
    final tokenInicial = await _obterTokenAtivo(
      perfil: atual,
      mensagemSessaoExpirada: t.auth.srvSessaoExpirada,
    );

    final resultado = await _executarAgendamentoComClassificacao(
      anonKey: anonKey,
      perfil: atual,
      accessToken: tokenInicial,
      podeRenovarToken: true,
    );

    await encerrarSessaoRemotaBestEffort(
      accessToken: resultado.tokenUsado,
      escopo: 'global',
    );

    if (geracaoInicial != _obterGeracaoSessao() ||
        _repositorio.obterPerfil().userId != userIdInicial) {
      return resultado.dataAgendadaUtc;
    }

    _avancarGeracaoSessao();
    _definirContaJaExcluida(false);
    await _repositorio.limparDadosContaExcluida();
    await limpadorInteracoes();
    return resultado.dataAgendadaUtc;
  }

  Future<void> _executarCancelamentoComClassificacao({
    required String anonKey,
    required PerfilEscalador perfil,
    required String accessToken,
    required bool podeRenovarToken,
    required int geracaoInicial,
    required String? userIdInicial,
  }) async {
    try {
      await _clienteSupabase.cancelarExclusaoContaAutenticada(
        anonKey: anonKey,
        accessToken: accessToken,
      );
    } on ExcecaoAutenticacao catch (e, stackTrace) {
      if (e.codigoStatusHttp == 401 &&
          podeRenovarToken &&
          perfil.refreshToken != null) {
        final novoToken = await _renovarTokenObrigatorio(
          t.perfil.carenciaSessaoExpirada,
        );
        return _executarCancelamentoComClassificacao(
          anonKey: anonKey,
          perfil: perfil,
          accessToken: novoToken,
          podeRenovarToken: false,
          geracaoInicial: geracaoInicial,
          userIdInicial: userIdInicial,
        );
      }
      if (e.codigoStatusHttp == 404 && e.codigoErroServidor == 'PT404') {
        if (geracaoInicial == _obterGeracaoSessao() &&
            _repositorio.obterPerfil().userId == userIdInicial) {
          _definirContaJaExcluida(true);
        }
        rethrow;
      }
      if (!e.ehErroUsuario) {
        AppLogger.instance.logError(
          'Falha técnica ao cancelar exclusão de conta',
          error: e,
          stackTrace: stackTrace,
        );
      }
      rethrow;
    } catch (e, stackTrace) {
      if (AppLogger.isFalhaConexaoOuTimeout(e)) {
        AppLogger.instance.logAviso(
          'Cancelamento de exclusão indisponível offline: $e',
          origem: 'exclusao_conta',
          acao: 'cancelamento_offline',
        );
        throw ExcecaoAutenticacao(
          t.perfil.carenciaSemConexao,
          ehErroUsuario: true,
          causaTecnica: 'Offline em cancelar_exclusao_minha_conta: $e',
        );
      }
      AppLogger.instance.logError(
        'Erro inesperado ao cancelar exclusão de conta',
        error: e,
        stackTrace: stackTrace,
      );
      throw ExcecaoAutenticacao(
        t.perfil.carenciaErroTecnico,
        ehErroUsuario: false,
        causaTecnica: 'Erro inesperado em cancelar_exclusao_minha_conta: $e',
      );
    }
  }

  /// Cancela a carência de exclusão no servidor, restaura o perfil local e retoma a sincronização.
  Future<void> cancelarExclusaoConta() async {
    final atual = _repositorio.obterPerfil();
    if (!atual.estaAutenticado) {
      throw ExcecaoAutenticacao(
        t.perfil.carenciaSessaoExpirada,
        codigoStatusHttp: 401,
        ehErroUsuario: true,
      );
    }

    final geracaoInicial = _obterGeracaoSessao();
    final userIdInicial = atual.userId;

    final anonKey = _exigirAnonKey();
    final tokenInicial = await _obterTokenAtivo(
      perfil: atual,
      mensagemSessaoExpirada: t.perfil.carenciaSessaoExpirada,
    );

    await _executarCancelamentoComClassificacao(
      anonKey: anonKey,
      perfil: atual,
      accessToken: tokenInicial,
      podeRenovarToken: true,
      geracaoInicial: geracaoInicial,
      userIdInicial: userIdInicial,
    );

    if (geracaoInicial != _obterGeracaoSessao() ||
        _repositorio.obterPerfil().userId != userIdInicial) {
      return;
    }

    _avancarGeracaoSessao();
    _definirContaJaExcluida(false);
    final reativado = _repositorio.obterPerfil().copyWith(
      limparExclusaoAgendadaEm: true,
    );
    await _repositorio.salvarPerfil(reativado);
    unawaited(sincronizarIdiomaPreferido(_obterCodigoIdiomaAtual()));
    unawaited(_repositorio.sincronizarComNuvem());
  }

  /// Atualiza `idioma_preferido` em `public.perfis` caso divirja do valor do servidor.
  Future<void> sincronizarIdiomaSeDivergente({
    required String anonKey,
    required String accessToken,
    required String userId,
    required String autorIdPublico,
    required String nomePublico,
    required String? fotoUrl,
    required String? clubeAssociacao,
    required String? idiomaServidor,
    required String? idiomaDesejado,
  }) async {
    if (idiomaDesejado == null ||
        idiomaServidor == idiomaDesejado ||
        nomePublico.trim().isEmpty) {
      return;
    }
    try {
      await _clienteSupabase.upsertLinhaPerfis(
        anonKey: anonKey,
        accessToken: accessToken,
        userId: userId,
        autorIdPublico: autorIdPublico,
        nomePublico: nomePublico,
        fotoUrl: fotoUrl,
        clubeAssociacao: clubeAssociacao,
        idiomaPreferido: idiomaDesejado,
      );
    } catch (e, stackTrace) {
      _registrarErroObservavel(
        'Falha ao sincronizar idioma_preferido divergente em public.perfis',
        e,
        stackTrace,
      );
    }
  }

  /// Sincroniza `idioma_preferido` lendo a linha fresca de `public.perfis` antes de gravar.
  Future<void> sincronizarIdiomaPreferido(String codigoIdioma) async {
    final atual = _repositorio.obterPerfil();
    final anonKey = _obterAnonKeyOpcional().trim();
    if (!atual.estaAutenticado ||
        atual.estaEmCarenciaExclusao ||
        !atual.perfilRemotoConfirmado ||
        atual.accessToken == null ||
        anonKey.isEmpty) {
      return;
    }

    final geracaoInicial = _obterGeracaoSessao();
    final userIdInicial = atual.userId;
    final codigoNormalizado = normalizarIdiomaPreferido(codigoIdioma);
    if (codigoNormalizado == null) return;

    try {
      final linhaFresca = await _clienteSupabase
          .garantirLinhaPerfisSincronizada(
            anonKey: anonKey,
            accessToken: atual.accessToken!,
            userId: atual.userId!,
            autorIdPublico: atual.autorIdPublico,
            nomePublico: atual.autorNomePublico,
            fotoUrl: atual.fotoUrl,
            clubeAssociacao: atual.clubeAssociacao,
            exigirRespostaRemota: true,
          );
      if (geracaoInicial != _obterGeracaoSessao() ||
          _repositorio.obterPerfil().userId != userIdInicial) {
        return;
      }
      if (linhaFresca.exclusaoAgendadaEm != null) {
        await _repositorio.salvarPerfil(
          _repositorio.obterPerfil().copyWith(
            exclusaoAgendadaEm: linhaFresca.exclusaoAgendadaEm,
          ),
        );
        return;
      }
      if (!linhaFresca.existeNoServidor) return;
      await sincronizarIdiomaSeDivergente(
        anonKey: anonKey,
        accessToken: atual.accessToken!,
        userId: atual.userId!,
        autorIdPublico: linhaFresca.autorIdPublico,
        nomePublico: linhaFresca.nomePublico,
        fotoUrl: linhaFresca.fotoUrl,
        clubeAssociacao: linhaFresca.clubeAssociacao,
        idiomaServidor: linhaFresca.idiomaPreferido,
        idiomaDesejado: codigoNormalizado,
      );
    } catch (e, stackTrace) {
      _registrarErroObservavel(
        'Falha ao consultar linha fresca para sincronizar idioma_preferido',
        e,
        stackTrace,
      );
    }
  }
}
