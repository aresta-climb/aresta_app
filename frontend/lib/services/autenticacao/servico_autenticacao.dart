// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../aresta_api/openapi/generated/dart/identidade_perfil.dart';
import '../../data/modelos/perfil_escalador.dart';
import '../../i18n/generated/strings.g.dart';
import '../../utils/gerador_uid.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../caderneta/repositorio_caderneta.dart';
import '../comunidade/armazenamento_fila_interacoes.dart';
import '../firebase/app_logger.dart';
import '../firebase/remote_config.dart';
import '../http/cliente_http_aresta.dart';
import 'cliente_supabase_autenticacao.dart';
import 'contrato_servico_autenticacao.dart';
import 'coordenador_exclusao_conta.dart';
import 'sincronizador_perfil_supabase.dart';

export 'contrato_servico_autenticacao.dart';

/// Implementação de produção de [ServicoAutenticacao] integrada ao [RepositorioCaderneta], Supabase e Cloudflare R2.
class ServicoAutenticacaoLocal implements ServicoAutenticacao {
  static final RegExp _regexCodigoOtp = RegExp(r'^\d{6,8}$');

  static ServicoAutenticacaoLocal? _instanciaCompartilhada;

  /// Instância compartilhada padrão do serviço de autenticação.
  static ServicoAutenticacaoLocal get instancia =>
      _instanciaCompartilhada ??= ServicoAutenticacaoLocal();

  /// Permite substituir a instância compartilhada em testes de integração.
  static set instancia(ServicoAutenticacaoLocal? valor) {
    _instanciaCompartilhada = valor;
  }

  /// Redefine a instância compartilhada para o estado inicial em testes.
  static void redefinirParaTestes() {
    _instanciaCompartilhada = null;
  }

  final RepositorioCaderneta _repositorio;
  final ClienteSupabaseAutenticacao _clienteSupabase;
  final String Function() _obterAnonKeySupabase;
  final String Function() _obterCodigoIdiomaAtual;
  final Future<void> Function(String autorIdPublico)? _aoLimparSessaoAutor;
  Future<void> Function()? _aoLimparInteracoesLocais;

  final ValueNotifier<bool> _contaJaExcluidaNotifier = ValueNotifier<bool>(
    false,
  );
  int _geracaoSessao = 0;
  Future<PerfilEscalador>? _reconciliacaoEmAndamento;
  bool _reconciliacaoForcaRenovacao = false;

  /// Cria uma instância de [ServicoAutenticacaoLocal].
  ServicoAutenticacaoLocal({
    RepositorioCaderneta? repositorio,
    ClienteSupabaseAutenticacao? clienteSupabase,
    ClienteHttpAresta? clienteHttp,
    String Function()? obterUrlSupabase,
    String Function()? obterUrlMidiaPerfil,
    String Function()? obterAnonKeySupabase,
    Future<void> Function(String autorIdPublico)? aoLimparSessaoAutor,
    Future<void> Function()? aoLimparInteracoesLocais,
    String Function()? obterCodigoIdiomaAtual,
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
           aoLimparSessaoAutor ?? _expurgarFilaComunidadeDoAutor,
       _aoLimparInteracoesLocais = aoLimparInteracoesLocais,
       _obterCodigoIdiomaAtual =
           obterCodigoIdiomaAtual ??
           (() => ControladorIdiomaApp.instancia.idiomaAtual.codigoBcp47);

  static Future<void> _expurgarFilaComunidadeDoAutor(String autorIdPublico) =>
      ArmazenamentoFilaInteracoes().expurgarDadosDoAutor(autorIdPublico);

  /// Configura na raiz de composição o callback responsável por limpar fila, overlay otimista
  /// e cache de interações ao encerrar sessão, revogar acesso ou agendar exclusão de conta,
  /// evitando ciclo de importação entre autenticação e comunidade.
  void configurarLimpadorInteracoesLocais(Future<void> Function()? limpador) {
    _aoLimparInteracoesLocais = limpador;
  }

  @override
  ValueListenable<PerfilEscalador> get perfilListenable =>
      _repositorio.perfilNotifier;

  @override
  ValueListenable<bool> get contaJaExcluidaListenable =>
      _contaJaExcluidaNotifier;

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
        t.auth.srvEmailInvalido,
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
        t.auth.validacaoCodigo6Digitos,
        ehErroUsuario: true,
      );
    }
    return normalizado;
  }

  String _exigirAnonKey() {
    final anonKey = _obterAnonKeySupabase().trim();
    if (anonKey.isEmpty) {
      throw ExcecaoAutenticacao(
        t.auth.servicoIndisponivel,
        ehErroUsuario: false,
        causaTecnica: 'supabaseAnonKey vazia em ServicoAutenticacaoLocal',
      );
    }
    return anonKey;
  }

  String? _codigoIdiomaNormalizadoAtual() =>
      normalizarIdiomaPreferido(_obterCodigoIdiomaAtual());

  Future<PerfilEscalador> _encerrarSessaoLocalPorRevogacao(
    String motivo,
  ) async {
    _geracaoSessao++;
    _contaJaExcluidaNotifier.value = false;
    AppLogger.instance.logAviso(
      'Sessão encerrada localmente após revogação no servidor ($motivo).',
      origem: 'autenticacao',
      acao: 'sessao_revogada_servidor',
    );
    final atual = _repositorio.obterPerfil();
    if (atual.estaAutenticado) {
      await _aoLimparSessaoAutor?.call(atual.autorIdPublico);
      await _aoLimparInteracoesLocais?.call();
      await _repositorio.salvarPerfil(atual.copyWith(limparUserId: true));
    }
    return _repositorio.obterPerfil();
  }

  Future<PerfilEscalador> _salvarPerfilAutenticado({
    required PerfilEscalador perfilAtual,
    required ResultadoProvedorAutenticacao resultado,
    required String anonKey,
    bool sincronizarCaderneta = true,
    int? geracaoEsperada,
    String? userIdEsperado,
  }) async {
    if (geracaoEsperada != null &&
        (geracaoEsperada != _geracaoSessao ||
            _repositorio.obterPerfil().userId != userIdEsperado)) {
      return _repositorio.obterPerfil();
    }

    final baseAtual = geracaoEsperada != null
        ? _repositorio.obterPerfil()
        : perfilAtual;

    // Conta já em carência cujo registro sumiu em resposta fresca do servidor -> purgada!
    if (baseAtual.estaEmCarenciaExclusao &&
        resultado.respondeuDoServidor &&
        !resultado.perfilExisteNoServidor &&
        resultado.exclusaoAgendadaEm == null) {
      _contaJaExcluidaNotifier.value = true;
      return baseAtual;
    }

    if (geracaoEsperada == null) {
      _geracaoSessao++;
    }
    _contaJaExcluidaNotifier.value = false;

    final nomeResolvido =
        (resultado.nomeExibicao != null &&
            resultado.nomeExibicao!.trim().isNotEmpty)
        ? resultado.nomeExibicao!.trim()
        : baseAtual.autorNomePublico;
    final fotoResolvida = resultado.perfilExisteNoServidor
        ? resultado.fotoUrl
        : (resultado.fotoUrl ?? baseAtual.fotoUrl);
    final clubeResolvido = resultado.perfilExisteNoServidor
        ? resultado.clubeAssociacao
        : (resultado.clubeAssociacao ?? baseAtual.clubeAssociacao);
    final exclusaoFinal = resultado.respondeuDoServidor
        ? resultado.exclusaoAgendadaEm
        : (resultado.exclusaoAgendadaEm ?? baseAtual.exclusaoAgendadaEm);

    final novoPerfil = baseAtual.copyWith(
      autorIdPublico: resultado.autorIdPublicoRemoto ?? gerarUid(),
      userId: resultado.userId,
      autorNomePublico: nomeResolvido,
      fotoUrl: fotoResolvida,
      limparFotoUrl: fotoResolvida == null,
      clubeAssociacao: clubeResolvido,
      limparClubeAssociacao: clubeResolvido == null,
      accessToken: resultado.accessToken,
      refreshToken: resultado.refreshToken ?? baseAtual.refreshToken,
      perfilRemotoConfirmado: resultado.perfilExisteNoServidor,
      exclusaoAgendadaEm: exclusaoFinal,
      limparExclusaoAgendadaEm: exclusaoFinal == null,
    );
    await _repositorio.salvarPerfil(novoPerfil);
    if (!novoPerfil.estaEmCarenciaExclusao) {
      if (resultado.respondeuDoServidor &&
          resultado.perfilExisteNoServidor &&
          novoPerfil.accessToken != null) {
        unawaited(
          _coordenadorExclusao.sincronizarIdiomaSeDivergente(
            anonKey: anonKey,
            accessToken: novoPerfil.accessToken!,
            userId: novoPerfil.userId!,
            autorIdPublico: novoPerfil.autorIdPublico,
            nomePublico: novoPerfil.autorNomePublico,
            fotoUrl: novoPerfil.fotoUrl,
            clubeAssociacao: novoPerfil.clubeAssociacao,
            idiomaServidor: resultado.idiomaPreferido,
            idiomaDesejado: _codigoIdiomaNormalizadoAtual(),
          ),
        );
      }
      if (sincronizarCaderneta) {
        await _repositorio.sincronizarComNuvem();
      }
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
      idiomaPreferido: _codigoIdiomaNormalizadoAtual()!,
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

    return _salvarPerfilAutenticado(
      perfilAtual: atual,
      resultado: resultado,
      anonKey: anonKey,
    );
  }

  @override
  Future<PerfilEscalador> entrarComGoogle() async {
    final anonKey = _exigirAnonKey();
    final atual = _repositorio.obterPerfil();
    final resultado = await _clienteSupabase.autenticarGoogleOAuth(
      autorIdPublicoLocal: atual.autorIdPublico,
      anonKey: anonKey,
    );
    return _salvarPerfilAutenticado(
      perfilAtual: atual,
      resultado: resultado,
      anonKey: anonKey,
    );
  }

  @override
  Future<PerfilEscalador> entrarComApple() async {
    final anonKey = _exigirAnonKey();
    final atual = _repositorio.obterPerfil();
    final resultado = await _clienteSupabase.autenticarAppleOAuth(
      autorIdPublicoLocal: atual.autorIdPublico,
      anonKey: anonKey,
    );
    return _salvarPerfilAutenticado(
      perfilAtual: atual,
      resultado: resultado,
      anonKey: anonKey,
    );
  }

  @override
  Future<PerfilEscalador> garantirSessaoEPerfilSincronizados({
    bool forcarRenovacaoToken = false,
  }) async {
    final emVoo = _reconciliacaoEmAndamento;
    if (emVoo != null) {
      if (!forcarRenovacaoToken || _reconciliacaoForcaRenovacao) {
        return emVoo;
      }
      // Pedido com forcarRenovacaoToken: true aguarda a reconciliação anterior e renova em seguida.
      try {
        await emVoo;
      } catch (e, stackTrace) {
        if (AppLogger.isFalhaConexaoOuTimeout(e) ||
            (e is ExcecaoAutenticacao && e.codigoStatusHttp == 401)) {
          AppLogger.instance.logAviso(
            'Reconciliação anterior encerrada antes da renovação forçada: $e',
            origem: 'autenticacao',
            acao: 'reconciliacao_encerrada_antes_renovacao',
          );
        } else {
          AppLogger.instance.logError(
            'Falha na reconciliação anterior antes da renovação forçada',
            error: e,
            stackTrace: stackTrace,
          );
        }
      }
    }

    _reconciliacaoForcaRenovacao = forcarRenovacaoToken;
    final tarefa = _executarReconciliacao(
      forcarRenovacaoToken: forcarRenovacaoToken,
    );
    _reconciliacaoEmAndamento = tarefa;
    try {
      return await tarefa;
    } finally {
      if (identical(_reconciliacaoEmAndamento, tarefa)) {
        _reconciliacaoEmAndamento = null;
        _reconciliacaoForcaRenovacao = false;
      }
    }
  }

  Future<PerfilEscalador> _executarReconciliacao({
    required bool forcarRenovacaoToken,
  }) async {
    final atual = _repositorio.obterPerfil();
    if (!atual.estaAutenticado) {
      return atual;
    }

    final geracaoInicial = _geracaoSessao;
    final userIdInicial = atual.userId;
    final anonKey = _exigirAnonKey();
    final precisaRenovar = forcarRenovacaoToken || atual.accessToken == null;

    if (precisaRenovar && atual.refreshToken != null) {
      return _renovarComRefreshTokenSeguro(
        atual: atual,
        anonKey: anonKey,
        geracaoInicial: geracaoInicial,
        userIdInicial: userIdInicial,
      );
    }

    if (atual.accessToken != null) {
      try {
        final sincronizado = await _clienteSupabase
            .garantirLinhaPerfisSincronizada(
              anonKey: anonKey,
              accessToken: atual.accessToken!,
              userId: atual.userId!,
              autorIdPublico: atual.autorIdPublico,
              nomePublico: atual.autorNomePublico,
              fotoUrl: atual.fotoUrl,
              clubeAssociacao: atual.clubeAssociacao,
              exclusaoAgendadaEmSugerida: atual.exclusaoAgendadaEm,
            );
        return await _aplicarLinhaReconciliada(
          sincronizado: sincronizado,
          anonKey: anonKey,
          geracaoInicial: geracaoInicial,
          userIdInicial: userIdInicial,
        );
      } on ExcecaoAutenticacao catch (e) {
        if (e.codigoStatusHttp == 401 && atual.refreshToken != null) {
          return _renovarComRefreshTokenSeguro(
            atual: atual,
            anonKey: anonKey,
            geracaoInicial: geracaoInicial,
            userIdInicial: userIdInicial,
          );
        }
        rethrow;
      }
    }

    return atual;
  }

  Future<PerfilEscalador> _renovarComRefreshTokenSeguro({
    required PerfilEscalador atual,
    required String anonKey,
    required int geracaoInicial,
    required String? userIdInicial,
  }) async {
    try {
      final renovado = await _clienteSupabase.renovarSessaoComRefreshToken(
        refreshToken: atual.refreshToken!,
        autorIdPublicoLocal: atual.autorIdPublico,
        nomeFallback: atual.autorNomePublico,
        anonKey: anonKey,
        exclusaoAgendadaEmLocal: atual.exclusaoAgendadaEm,
      );
      return await _salvarPerfilAutenticado(
        perfilAtual: atual,
        resultado: renovado,
        anonKey: anonKey,
        sincronizarCaderneta: false,
        geracaoEsperada: geracaoInicial,
        userIdEsperado: userIdInicial,
      );
    } on ExcecaoAutenticacao catch (e) {
      if (e.sessaoRevogada) {
        if (geracaoInicial == _geracaoSessao &&
            _repositorio.obterPerfil().userId == userIdInicial) {
          return _encerrarSessaoLocalPorRevogacao(
            e.codigoErroServidor ?? 'sessao_revogada',
          );
        }
        return _repositorio.obterPerfil();
      }
      rethrow;
    }
  }

  Future<PerfilEscalador> _aplicarLinhaReconciliada({
    required DadosLinhaPerfilRemoto sincronizado,
    required String anonKey,
    required int geracaoInicial,
    required String? userIdInicial,
  }) async {
    if (geracaoInicial != _geracaoSessao ||
        _repositorio.obterPerfil().userId != userIdInicial) {
      return _repositorio.obterPerfil();
    }

    final baseAtual = _repositorio.obterPerfil();
    if (baseAtual.estaEmCarenciaExclusao &&
        sincronizado.respondeuDoServidor &&
        !sincronizado.existeNoServidor &&
        sincronizado.exclusaoAgendadaEm == null) {
      _contaJaExcluidaNotifier.value = true;
      return baseAtual;
    }

    final exclusaoFinal = sincronizado.respondeuDoServidor
        ? sincronizado.exclusaoAgendadaEm
        : baseAtual.exclusaoAgendadaEm;
    if (exclusaoFinal == null) {
      _contaJaExcluidaNotifier.value = false;
    }

    final atualizado = baseAtual.copyWith(
      autorIdPublico: sincronizado.autorIdPublico,
      autorNomePublico: sincronizado.nomePublico,
      fotoUrl: sincronizado.fotoUrl,
      limparFotoUrl: sincronizado.fotoUrl == null,
      clubeAssociacao: sincronizado.clubeAssociacao,
      limparClubeAssociacao: sincronizado.clubeAssociacao == null,
      perfilRemotoConfirmado:
          sincronizado.existeNoServidor || baseAtual.perfilRemotoConfirmado,
      exclusaoAgendadaEm: exclusaoFinal,
      limparExclusaoAgendadaEm: exclusaoFinal == null,
    );
    await _repositorio.salvarPerfil(atualizado);

    if (sincronizado.respondeuDoServidor &&
        sincronizado.existeNoServidor &&
        exclusaoFinal == null &&
        atualizado.accessToken != null) {
      unawaited(
        _coordenadorExclusao.sincronizarIdiomaSeDivergente(
          anonKey: anonKey,
          accessToken: atualizado.accessToken!,
          userId: atualizado.userId!,
          autorIdPublico: atualizado.autorIdPublico,
          nomePublico: atualizado.autorNomePublico,
          fotoUrl: atualizado.fotoUrl,
          clubeAssociacao: atualizado.clubeAssociacao,
          idiomaServidor: sincronizado.idiomaPreferido,
          idiomaDesejado: _codigoIdiomaNormalizadoAtual(),
        ),
      );
    }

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
      // No onboarding inicial (perfil ainda não confirmado), envia idioma_preferido ativo;
      // em edições posteriores omite (null) preservando o idioma já salvo no servidor.
      final idiomaParaEnvio = atual.perfilRemotoConfirmado
          ? null
          : _codigoIdiomaNormalizadoAtual();
      fotoFinal = await _clienteSupabase.sincronizarPerfilAtualizado(
        anonKey: anonKey,
        accessToken: accessToken,
        userId: atual.userId!,
        autorIdPublico: atual.autorIdPublico,
        nomeFinal: nomeFinal,
        fotoFinal: fotoFinal,
        bytesFotoWebp: novosBytesFotoWebp,
        removerFoto: removerFoto,
        clubeFinal: clubeFinal,
        idiomaPreferido: idiomaParaEnvio,
      );
      confirmouRemoto = true;
    }

    _geracaoSessao++;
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

  late final CoordenadorExclusaoConta _coordenadorExclusao =
      CoordenadorExclusaoConta(
        repositorio: _repositorio,
        clienteSupabase: _clienteSupabase,
        exigirAnonKey: _exigirAnonKey,
        obterAnonKeyOpcional: _obterAnonKeySupabase,
        garantirSessaoSincronizada: garantirSessaoEPerfilSincronizados,
        obterGeracaoSessao: () => _geracaoSessao,
        avancarGeracaoSessao: () => _geracaoSessao++,
        definirContaJaExcluida: (v) => _contaJaExcluidaNotifier.value = v,
        obterLimpadorInteracoesLocais: () => _aoLimparInteracoesLocais,
        obterCodigoIdiomaAtual: _obterCodigoIdiomaAtual,
      );

  @override
  Future<void> encerrarSessao() async {
    final atual = _repositorio.obterPerfil();
    if (!atual.estaAutenticado) {
      return;
    }
    final tokenAnterior = atual.accessToken;
    _geracaoSessao++;
    _contaJaExcluidaNotifier.value = false;
    await _aoLimparSessaoAutor?.call(atual.autorIdPublico);
    await _aoLimparInteracoesLocais?.call();
    await _repositorio.salvarPerfil(atual.copyWith(limparUserId: true));
    unawaited(
      _coordenadorExclusao.encerrarSessaoRemotaBestEffort(
        accessToken: tokenAnterior,
        escopo: 'local',
      ),
    );
  }

  @override
  Future<DateTime> agendarExclusaoConta() =>
      _coordenadorExclusao.agendarExclusaoConta();

  @override
  Future<void> cancelarExclusaoConta() =>
      _coordenadorExclusao.cancelarExclusaoConta();

  @override
  Future<void> sincronizarIdiomaPreferido(String codigoIdioma) =>
      _coordenadorExclusao.sincronizarIdiomaPreferido(codigoIdioma);
}
