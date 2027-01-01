// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../idioma/controlador_idioma_app.dart';
import '../navigation/funcoes_navegacao.dart';
import '../theme/cores_app.dart';
import '../view/view_models/login_view_model.dart';
import '../widgets/autenticacao/componentes_login.dart';
import '../widgets/perfil/dialogos_hub_perfil.dart';
import 'recorte_foto_perfil.dart';

/// Página de autenticação sem senha do escalador (Dumb UI / MVVM).
///
/// Apresenta as opções de entrada com peso visual igual (Google em Android e iOS;
/// Apple exclusivamente em iOS; e E-mail via código OTP de 6 dígitos revelado sob demanda),
/// delegando o estado ao [LoginViewModel].
class LoginPage extends StatefulWidget {
  /// ViewModel opcional injetado para testes ou controle externo.
  final LoginViewModel? viewModel;

  /// Construtor preguiçoso opcional do ViewModel (acionado apenas em `initState`).
  final LoginViewModel Function()? construtorViewModel;

  /// Cria uma instância da página de autenticação [LoginPage].
  const LoginPage({
    super.key,
    this.viewModel,
    this.construtorViewModel,
  });

  @override
  State<LoginPage> createState() => _LoginPageState();
}

/// Sinônimo em português para [LoginPage].
typedef PaginaLogin = LoginPage;

class _LoginPageState extends State<LoginPage> {
  late final LoginViewModel _vm;
  late final bool _possuiViewModelProprio;
  late final TextEditingController _emailController;
  late final TextEditingController _codigoOtpController;

  @override
  void initState() {
    super.initState();
    _possuiViewModelProprio = widget.viewModel == null;
    _vm =
        widget.viewModel ?? (widget.construtorViewModel?.call() ?? LoginViewModel());
    _emailController = TextEditingController(text: _vm.email);
    _codigoOtpController = TextEditingController(text: _vm.codigoOtp);
  }

  @override
  void dispose() {
    _emailController.dispose();
    _codigoOtpController.dispose();
    if (_possuiViewModelProprio) {
      _vm.dispose();
    }
    super.dispose();
  }

  Future<String?> _selecionarERecortarFotoOnboarding() =>
      selecionarERecortarFotoPerfil(
        context,
        capturarImagem: _vm.capturarImagemFotoOnboarding,
        converterParaDataUri: _vm.converterFotoRecortadaParaDataUri,
      );

  Future<void> _concluirFluxoPosAutenticacao() async {
    if (!mounted) return;
    if (_vm.precisaCompletarPerfil) {
      final perfilSugerido = _vm.obterPerfilSugerido();
      final resultado = await exibirDialogoEditarPerfil(
        context,
        nomeAtual: perfilSugerido.autorNomePublico,
        fotoUrlAtual: perfilSugerido.fotoUrl,
        clubeAtual: perfilSugerido.clubeAssociacao,
        modoOnboardingPrimeiroLogin: true,
        aoSelecionarNovaFoto: _selecionarERecortarFotoOnboarding,
      );
      if (resultado == null) {
        await _vm.cancelarOnboardingPerfil();
        return;
      }
      final concluido = await _vm.concluirOnboardingPerfil(resultado);
      if (!concluido || !mounted) return;
    }
    if (mounted && _vm.aoAutenticarComSucesso == null) {
      AppNav.concluirPosAutenticacao(context);
    }
  }

  Future<void> _executarLoginGoogle() async {
    final autenticado = await _vm.entrarComGoogle();
    if (autenticado) {
      await _concluirFluxoPosAutenticacao();
    }
  }

  Future<void> _executarLoginApple() async {
    final autenticado = await _vm.entrarComApple();
    if (autenticado) {
      await _concluirFluxoPosAutenticacao();
    }
  }

  Future<void> _executarEnvioCodigoOtp() async {
    final enviado = await _vm.solicitarCodigoEmail();
    if (enviado && mounted) {
      _codigoOtpController.clear();
    }
  }

  Future<void> _executarReenvioCodigoOtp() async {
    final enviado = await _vm.reenviarCodigoEmail();
    if (enviado && mounted) {
      _codigoOtpController.clear();
    }
  }

  Future<void> _executarConfirmacaoCodigoOtp() async {
    final autenticado = await _vm.confirmarCodigoEmail();
    if (autenticado) {
      await _concluirFluxoPosAutenticacao();
    }
  }

  void _executarAlterarEmailOtp() {
    _codigoOtpController.clear();
    _vm.alterarEmailOtp();
  }

  void _executarVoltarOpcoesLogin() {
    _codigoOtpController.clear();
    _vm.fecharFluxoEmail();
  }

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;
    final exibirBotaoApple = Theme.of(context).platform == TargetPlatform.iOS;

    return Scaffold(
      backgroundColor: cores.deepBasalt,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([
            _vm,
            ControladorIdiomaApp.instancia.notificadorIdioma,
          ]),
          builder: (context, _) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                BarraTopoLogin(
                  aoVoltar: () => AppNav.back(context),
                  aoIrParaInicio: () => AppNav.home(context),
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, restricoes) {
                      return SingleChildScrollView(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          20,
                          16,
                          20,
                          24,
                        ),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: (restricoes.maxHeight - 40).clamp(
                              0.0,
                              double.infinity,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              CabecalhoTelaLogin(
                                titulo: _vm.tituloCabecalho,
                                subtitulo: _vm.subtituloCabecalho,
                              ),
                              if (_vm.mensagemErro != null) ...[
                                const SizedBox(height: 16),
                                BannerAvisoLogin(
                                  key: const Key('banner_erro_login'),
                                  mensagem: _vm.mensagemErro!,
                                  icone: Icons.error_outline,
                                  corDestaque: cores.rustIron,
                                ),
                              ],
                              const SizedBox(height: 24),
                              if (!_vm.exibirFormularioEmail) ...[
                                BotaoProvedorOAuthLogin(
                                  key: const Key('btn_login_google'),
                                  rotulo: context.textos.auth.continuarGoogle,
                                  aoPressionar: _vm.carregando
                                      ? null
                                      : _executarLoginGoogle,
                                  distintivo: const Text(
                                    'G',
                                    style: TextStyle(
                                      color: Color(0xFF4285F4),
                                      fontSize: 15,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                                if (exibirBotaoApple) ...[
                                  const SizedBox(height: 12),
                                  BotaoProvedorOAuthLogin(
                                    key: const Key('btn_login_apple'),
                                    rotulo: context.textos.auth.continuarApple,
                                    aoPressionar: _vm.carregando
                                        ? null
                                        : _executarLoginApple,
                                    distintivo: const Icon(
                                      Icons.apple,
                                      color: Colors.black,
                                      size: 18,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 12),
                                BotaoProvedorOAuthLogin(
                                  key: const Key('btn_continuar_email'),
                                  rotulo: context.textos.auth.continuarEmail,
                                  aoPressionar: _vm.carregando
                                      ? null
                                      : _vm.abrirFluxoEmail,
                                  distintivo: Icon(
                                    Icons.mail_outline_rounded,
                                    color: cores.deepBasalt,
                                    size: 16,
                                  ),
                                ),
                              ] else ...[
                                CartaoCodigoEmailLogin(
                                  aguardandoCodigoOtp: _vm.aguardandoCodigoOtp,
                                  carregando: _vm.carregando,
                                  segundosRestantesReenvio:
                                      _vm.segundosRestantesReenvio,
                                  mensagemInfoOtp: _vm.mensagemInfoOtp,
                                  emailController: _emailController,
                                  codigoController: _codigoOtpController,
                                  aoAlterarEmail: _vm.definirEmail,
                                  aoAlterarCodigo: _vm.definirCodigoOtp,
                                  aoSolicitarCodigo: _executarEnvioCodigoOtp,
                                  aoConfirmarCodigo:
                                      _executarConfirmacaoCodigoOtp,
                                  aoReenviarCodigo: _executarReenvioCodigoOtp,
                                  aoAlterarEmailOtp: _executarAlterarEmailOtp,
                                ),
                                const SizedBox(height: 12),
                                TextButton.icon(
                                  key: const Key('btn_voltar_opcoes_login'),
                                  onPressed: _vm.carregando
                                      ? null
                                      : _executarVoltarOpcoesLogin,
                                  icon: Icon(
                                    Icons.arrow_back_rounded,
                                    size: 16,
                                    color: cores.ashGrey,
                                  ),
                                  label: Text(
                                    context.textos.auth.voltarOpcoesLogin,
                                    style: TextStyle(
                                      color: cores.ashGrey,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
