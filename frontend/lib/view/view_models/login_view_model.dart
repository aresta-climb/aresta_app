// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import '../../data/modelos/origem_foto_perfil.dart';
import '../../data/modelos/perfil_escalador.dart';
import '../../i18n/generated/strings.g.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../services/autenticacao/servico_autenticacao.dart';
import '../../services/firebase/app_logger.dart';
import '../../services/midia/seletor_foto_perfil.dart';
import 'edicao_perfil_view_model.dart';

/// ViewModel responsável pelo estado e regras de negócio da tela de Login sem senha (MVVM).
///
/// Orquestra o fluxo em duas etapas de Magic Code (OTP numérico de 6 dígitos por e-mail)
/// com controle de frequência por janela deslizante (6 envios a cada 60s), autenticação
/// in-app com Google e Apple, tratamento silencioso de cancelamento voluntário, roteamento
/// de falhas reais para o [AppLogger] e proteção contra uso após [dispose].
class LoginViewModel extends ChangeNotifier {
  /// Quantidade máxima de solicitações de código OTP permitidas por janela móvel.
  static const int limiteEnviosPorJanela = 6;

  /// Duração da janela móvel de controle de frequência para reenvio de código OTP.
  static const Duration duracaoJanelaOtp = Duration(seconds: 60);

  /// Cooldown mínimo anti-duplo-toque aplicado imediatamente após enviar código OTP.
  static const Duration duracaoCooldownMinimoOtp = Duration(seconds: 3);

  /// Serviço de autenticação subjacente.
  final ServicoAutenticacao servicoAutenticacao;

  /// Seletor de foto de perfil utilizado durante o onboarding do 1º login.
  final SeletorFotoPerfil seletorFotoPerfil;

  /// Callback opcional invocado após autenticação bem-sucedida.
  final VoidCallback? aoAutenticarComSucesso;

  /// Callback opcional invocado quando o escalador abre as configurações do aplicativo sem conta.
  final VoidCallback? aoAbrirConfiguracoes;

  /// Callback opcional invocado quando o escalador abre os croquis salvos offline sem conta.
  final VoidCallback? aoAbrirCroquisOffline;

  final DateTime Function() _obterAgora;
  final Future<List<ConnectivityResult>> Function() _consultarConectividade;
  final List<DateTime> _historicoEnviosOtp = <DateTime>[];
  DateTime? _cooldownMinimoAte;
  DateTime? _bloqueioServidorAte;
  Timer? _timerContagemRegressiva;

  bool _descartado = false;
  String _email = '';
  String _codigoOtp = '';
  bool _aguardandoCodigoOtp = false;
  bool _carregando = false;
  String? _mensagemErro;
  bool _erroEhCooldownServidor = false;
  String? _mensagemInfoOtp;

  static Future<List<ConnectivityResult>> _consultarConectividadePadrao() =>
      Connectivity().checkConnectivity();

  /// Cria uma instância de [LoginViewModel].
  LoginViewModel({
    ServicoAutenticacao? servicoAutenticacao,
    SeletorFotoPerfil? seletorFotoPerfil,
    this.aoAutenticarComSucesso,
    this.aoAbrirConfiguracoes,
    this.aoAbrirCroquisOffline,
    DateTime Function()? obterAgora,
    Future<List<ConnectivityResult>> Function()? consultarConectividade,
  }) : servicoAutenticacao =
           servicoAutenticacao ?? ServicoAutenticacaoLocal.instancia,
       seletorFotoPerfil =
           seletorFotoPerfil ?? SeletorFotoPerfilNativo.instancia,
       _obterAgora = obterAgora ?? DateTime.now,
       _consultarConectividade =
           consultarConectividade ?? _consultarConectividadePadrao {
    ControladorIdiomaApp.instancia.notificadorIdioma.addListener(
      _notificarOuvintes,
    );
  }

  /// Endereço de e-mail informado pelo escalador.
  String get email => _email;

  /// Código OTP numérico de 6 dígitos digitado pelo escalador.
  String get codigoOtp => _codigoOtp;

  /// Indica se a interface está na Etapa 2 aguardando a digitação do código de 6 dígitos.
  bool get aguardandoCodigoOtp => _aguardandoCodigoOtp;

  /// Indica se uma operação de rede/autenticação está em andamento.
  bool get carregando => _carregando;

  int get _segundosRestantesBloqueioServidor {
    final limite = _bloqueioServidorAte;
    if (limite == null) return 0;
    final diffMs = limite.difference(_obterAgora()).inMilliseconds;
    return diffMs <= 0 ? 0 : (diffMs / 1000).ceil();
  }

  /// Mensagem de erro amigável a ser exibida na interface, quando presente.
  ///
  /// Quando o erro atual decorre do rate-limit de reenvio retornado pelo servidor,
  /// recalcula o contador de segundos ao vivo até zerar automaticamente.
  String? get mensagemErro {
    if (_erroEhCooldownServidor) {
      final restante = _segundosRestantesBloqueioServidor;
      if (restante > 0) {
        return t.auth.srvCooldownApos(n: restante);
      }
      return null;
    }
    return _mensagemErro;
  }

  /// Mensagem informativa indicando o envio do código de 6 dígitos para o e-mail.
  String? get mensagemInfoOtp => _mensagemInfoOtp;

  /// Título principal exibido no cabeçalho da tela de login.
  String get tituloCabecalho => t.auth.entrarTitulo;

  /// Subtítulo explicativo exibido abaixo do título principal.
  String get subtituloCabecalho => t.auth.entrarSubtitulo;

  /// Indica se a sessão recém-autenticada ainda não possui perfil confirmado em `public.perfis`.
  bool get precisaCompletarPerfil =>
      servicoAutenticacao.obterPerfil().precisaCompletarPerfil;

  /// Segundos restantes até liberar um novo envio de código OTP quando o limite de
  /// [limiteEnviosPorJanela] em [duracaoJanelaOtp] foi atingido (`0` quando liberado).
  int get segundosRestantesReenvio {
    final agora = _obterAgora();
    _podarHistoricoJanelaOtp(agora);
    var restanteMs = 0;

    if (_cooldownMinimoAte != null) {
      final diff = _cooldownMinimoAte!.difference(agora).inMilliseconds;
      if (diff > restanteMs) {
        restanteMs = diff;
      }
    }

    if (_bloqueioServidorAte != null) {
      final diff = _bloqueioServidorAte!.difference(agora).inMilliseconds;
      if (diff > restanteMs) {
        restanteMs = diff;
      }
    }

    if (_historicoEnviosOtp.length >= limiteEnviosPorJanela) {
      final liberacao = _historicoEnviosOtp.first.add(duracaoJanelaOtp);
      final diff = liberacao.difference(agora).inMilliseconds;
      if (diff > restanteMs) {
        restanteMs = diff;
      }
    }

    if (restanteMs <= 0) {
      return 0;
    }
    return (restanteMs / 1000).ceil();
  }

  /// Indica se o escalador pode disparar uma nova solicitação de código OTP neste instante.
  bool get podeSolicitarCodigoOtp =>
      !_carregando && segundosRestantesReenvio == 0;

  void _podarHistoricoJanelaOtp(DateTime agora) {
    final limiteAntigo = agora.subtract(duracaoJanelaOtp);
    _historicoEnviosOtp.removeWhere((instante) => !instante.isAfter(limiteAntigo));
  }

  void _iniciarMonitoramentoContagemSeNecessario() {
    if (segundosRestantesReenvio <= 0) {
      _timerContagemRegressiva?.cancel();
      _timerContagemRegressiva = null;
      return;
    }
    _timerContagemRegressiva ??= Timer.periodic(
      const Duration(seconds: 1),
      (_) {
        if (segundosRestantesReenvio <= 0) {
          _timerContagemRegressiva?.cancel();
          _timerContagemRegressiva = null;
          if (_erroEhCooldownServidor) {
            _erroEhCooldownServidor = false;
            _mensagemErro = null;
          }
        }
        _notificarOuvintes();
      },
    );
  }

  void _notificarOuvintes() {
    if (!_descartado) {
      notifyListeners();
    }
  }

  void _limparErroAoEditar() {
    if (_mensagemErro != null || _erroEhCooldownServidor) {
      _mensagemErro = null;
      _erroEhCooldownServidor = false;
      _notificarOuvintes();
    }
  }

  /// Atualiza o e-mail digitado e limpa alertas de erro anteriores.
  void definirEmail(String valor) {
    _email = valor;
    _limparErroAoEditar();
  }

  /// Atualiza o código OTP de 6 dígitos digitado e limpa alertas de erro anteriores.
  void definirCodigoOtp(String valor) {
    _codigoOtp = valor;
    _limparErroAoEditar();
  }

  /// Retorna à Etapa 1 permitindo corrigir ou trocar o endereço de e-mail informado.
  void alterarEmailOtp() {
    _aguardandoCodigoOtp = false;
    _codigoOtp = '';
    _cooldownMinimoAte = null;
    _mensagemErro = null;
    _erroEhCooldownServidor = false;
    _mensagemInfoOtp = null;
    _iniciarMonitoramentoContagemSeNecessario();
    _notificarOuvintes();
  }

  /// Solicita o envio do código OTP de 6 dígitos para o [email] atual.
  ///
  /// Retorna `true` quando o código foi disparado e a tela avançou para a Etapa 2.
  Future<bool> solicitarCodigoEmail() async {
    final espera = segundosRestantesReenvio;
    if (espera > 0) {
      _mensagemErro = t.auth.limiteTemporario(s: '$espera');
      _notificarOuvintes();
      return false;
    }

    return _executarOperacaoAssincrona(
      acao: () async {
        await servicoAutenticacao.solicitarCodigoOtpEmail(email: _email);
        final agora = _obterAgora();
        _historicoEnviosOtp.add(agora);
        _cooldownMinimoAte = agora.add(duracaoCooldownMinimoOtp);
        _iniciarMonitoramentoContagemSeNecessario();
        _aguardandoCodigoOtp = true;
        _codigoOtp = '';
        _mensagemInfoOtp = t.auth.codigoEnviadoPara(email: _email.trim());
        return true;
      },
      notificarAutenticacaoConcluida: false,
      contextoLogErro: 'Erro inesperado ao solicitar código OTP por e-mail',
      mensagemErroGenerico: t.auth.erroEnviarCodigo,
    );
  }

  /// Reenvia um novo código OTP de 6 dígitos para o [email] atual respeitando a janela deslizante.
  Future<bool> reenviarCodigoEmail() => solicitarCodigoEmail();

  /// Valida o [codigoOtp] de 6 dígitos informado e conclui a sessão autenticada.
  Future<bool> confirmarCodigoEmail() {
    return _executarOperacaoAssincrona(
      acao: () async {
        await servicoAutenticacao.verificarCodigoOtpEmail(
          email: _email,
          codigo: _codigoOtp,
        );
        _aguardandoCodigoOtp = false;
        _codigoOtp = '';
        _mensagemInfoOtp = null;
        _cooldownMinimoAte = null;
        _timerContagemRegressiva?.cancel();
        _timerContagemRegressiva = null;
        return true;
      },
      notificarAutenticacaoConcluida: true,
      contextoLogErro: 'Erro inesperado ao verificar código OTP por e-mail',
      mensagemErroGenerico: t.auth.erroValidarCodigo,
    );
  }

  Future<bool> _estaSemConexaoRede() async {
    try {
      final resultados = await _consultarConectividade();
      return resultados.isNotEmpty &&
          resultados.every((r) => r == ConnectivityResult.none);
    } catch (e) {
      AppLogger.instance.logAviso(
        'Não foi possível consultar a conectividade antes do login: $e',
        origem: 'login',
        acao: 'falha_consulta_conectividade',
      );
      return false;
    }
  }

  Future<void> _exigirConexaoRedeParaLoginSocial(String provedor) async {
    if (await _estaSemConexaoRede()) {
      AppLogger.instance.logAviso(
        'Login com $provedor bloqueado por ausência de conexão com a internet',
        origem: 'login',
        acao: 'sem_conexao_login_social',
      );
      throw ExcecaoAutenticacao(t.auth.semConexao, ehErroUsuario: true);
    }
  }

  /// Inicia o fluxo de autenticação in-app via conta Google (Gmail).
  Future<bool> entrarComGoogle() {
    return _executarOperacaoAssincrona(
      acao: () async {
        await _exigirConexaoRedeParaLoginSocial('Google');
        await servicoAutenticacao.entrarComGoogle();
        return true;
      },
      notificarAutenticacaoConcluida: true,
      contextoLogErro: 'Erro inesperado no login com Google',
      mensagemErroGenerico: t.auth.erroGoogle,
    );
  }

  /// Inicia o fluxo de autenticação nativa via conta Apple (Apple ID).
  Future<bool> entrarComApple() {
    return _executarOperacaoAssincrona(
      acao: () async {
        await _exigirConexaoRedeParaLoginSocial('Apple');
        await servicoAutenticacao.entrarComApple();
        return true;
      },
      notificarAutenticacaoConcluida: true,
      contextoLogErro: 'Erro inesperado no login com Apple',
      mensagemErroGenerico: t.auth.erroApple,
    );
  }

  /// Retorna o perfil sugerido pelo provedor após autenticação para pré-preenchimento do onboarding.
  PerfilEscalador obterPerfilSugerido() => servicoAutenticacao.obterPerfil();

  /// Captura os bytes brutos de uma foto da câmera ou galeria nativa durante o onboarding.
  Future<Uint8List?> capturarImagemFotoOnboarding(OrigemFotoPerfil origem) =>
      seletorFotoPerfil.capturarImagemBruta(origem: origem);

  /// Converte os bytes recortados na interface em Data URI WebP (`512x512`, `q=80`).
  Future<String> converterFotoRecortadaParaDataUri(Uint8List bytesRecortados) =>
      seletorFotoPerfil.converterBytesParaDataUriWebp(bytesRecortados);

  /// Conclui o onboarding obrigatório do 1º login persistindo nome público, avatar e clube opcional.
  Future<bool> concluirOnboardingPerfil(ResultadoEdicaoPerfil resultado) {
    return _executarOperacaoAssincrona(
      acao: () async {
        await servicoAutenticacao.atualizarPerfilRemoto(
          novoNome: resultado.nome,
          novaFotoUrl: resultado.removerFoto ? null : resultado.fotoUrl,
          removerFoto: resultado.removerFoto,
          novoClubeAssociacao: resultado.clubeAssociacao,
          atualizarClubeAssociacao: true,
        );
        return true;
      },
      notificarAutenticacaoConcluida: true,
      contextoLogErro: 'Erro inesperado ao concluir cadastro de perfil público',
      mensagemErroGenerico: t.auth.servicoIndisponivel,
    );
  }

  /// Cancela o onboarding do 1º login encerrando a sessão recém-iniciada sem perfil público.
  Future<void> cancelarOnboardingPerfil() async {
    await servicoAutenticacao.encerrarSessao();
    _notificarOuvintes();
  }

  Future<bool> _executarOperacaoAssincrona({
    required Future<bool> Function() acao,
    required bool notificarAutenticacaoConcluida,
    required String contextoLogErro,
    required String mensagemErroGenerico,
  }) async {
    _carregando = true;
    _mensagemErro = null;
    _erroEhCooldownServidor = false;
    _notificarOuvintes();

    try {
      final sucesso = await acao();
      _carregando = false;
      _notificarOuvintes();
      if (sucesso &&
          notificarAutenticacaoConcluida &&
          !precisaCompletarPerfil &&
          !_descartado) {
        aoAutenticarComSucesso?.call();
      }
      return sucesso;
    } on ExcecaoAutenticacaoCancelada {
      _carregando = false;
      _notificarOuvintes();
      return false;
    } on ExcecaoAutenticacao catch (e, stackTrace) {
      _carregando = false;
      _mensagemErro = e.mensagem;
      if (e.segundosCooldownServidor != null &&
          e.segundosCooldownServidor! > 0) {
        _erroEhCooldownServidor = true;
        _bloqueioServidorAte = _obterAgora().add(
          Duration(seconds: e.segundosCooldownServidor!),
        );
        _iniciarMonitoramentoContagemSeNecessario();
      }
      if (e.semCredencialDispositivo) {
        AppLogger.instance.logAviso(
          '$contextoLogErro ($e)',
          origem: 'login',
          acao: 'sem_credencial_dispositivo',
        );
      } else if (!e.ehErroUsuario) {
        if (AppLogger.isFalhaConexaoOuTimeout(e)) {
          AppLogger.instance.logAviso(
            '$contextoLogErro ($e)',
            origem: 'login',
            acao: 'falha_conexao_ou_timeout',
          );
          _mensagemErro = t.auth.semConexao;
        } else {
          AppLogger.instance.logError(
            contextoLogErro,
            error: e,
            stackTrace: stackTrace,
          );
        }
      }
      _notificarOuvintes();
      return false;
    } catch (e, stackTrace) {
      _carregando = false;
      if (AppLogger.isFalhaConexaoOuTimeout(e)) {
        AppLogger.instance.logAviso(
          '$contextoLogErro ($e)',
          origem: 'login',
          acao: 'falha_conexao_ou_timeout',
        );
        _mensagemErro = t.auth.semConexao;
      } else {
        AppLogger.instance.logError(
          contextoLogErro,
          error: e,
          stackTrace: stackTrace,
        );
        _mensagemErro = mensagemErroGenerico;
      }
      _notificarOuvintes();
      return false;
    }
  }

  /// Limpa alertas transitórios e aciona o atalho para abrir diretamente as configurações do aplicativo.
  void abrirConfiguracoes() {
    _mensagemErro = null;
    _erroEhCooldownServidor = false;
    aoAbrirConfiguracoes?.call();
  }

  /// Limpa alertas transitórios e aciona o atalho para abrir diretamente os croquis salvos offline.
  void abrirCroquisOffline() {
    _mensagemErro = null;
    _erroEhCooldownServidor = false;
    aoAbrirCroquisOffline?.call();
  }

  @override
  void dispose() {
    _descartado = true;
    ControladorIdiomaApp.instancia.notificadorIdioma.removeListener(
      _notificarOuvintes,
    );
    _timerContagemRegressiva?.cancel();
    _timerContagemRegressiva = null;
    super.dispose();
  }
}
