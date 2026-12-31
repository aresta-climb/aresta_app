// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../i18n/generated/strings.g.dart';
import '../idioma/controlador_idioma_app.dart';
import '../navigation/funcoes_navegacao.dart';
import '../theme/cores_app.dart';
import '../utils/formatador_data_exclusao.dart';
import '../view/function_library/biblioteca_funcoes_comuns.dart';
import '../view/function_library/funcoes_hub_perfil_caderneta.dart';
import '../view/view_models/comunidade_view_model.dart';
import '../view/view_models/hub_perfil_caderneta_view_model.dart';
import '../widgets/bottom_sheets/cabecalho_modal_aresta.dart';
import '../widgets/navegacao/botao_voltar_com_retorno_inicio.dart';
import '../widgets/perfil/dialogos_hub_perfil.dart';
import 'excluir_conta.dart';

/// Página central do Hub de Perfil do Escalador, Caderneta e Comunidade (`PMA-0014`).
///
/// Implementada como interface gráfica declarativa (Dumb UI) organizada em duas seções
/// (`Conta e Escaladas` e `Aplicativo e Comunidade`), operando 100% offline com ou sem login
/// e delegando estado e comandos a [HubPerfilCadernetaViewModel] e [ComunidadeViewModel].
class HubPerfilCadernetaPage extends StatefulWidget {
  /// ViewModel de perfil/caderneta injetado externamente (ciclo de vida do chamador).
  final HubPerfilCadernetaViewModel? viewModel;

  /// Fábrica opcional para criação tardia de [HubPerfilCadernetaViewModel] em [State.initState],
  /// cujo ciclo de vida passa a ser gerenciado e descartado por esta página.
  final HubPerfilCadernetaViewModel Function()? construtorViewModel;

  /// ViewModel de links da comunidade injetado externamente (ciclo de vida do chamador).
  final ComunidadeViewModel? comunidadeViewModel;

  /// Fábrica opcional para criação tardia de [ComunidadeViewModel] em [State.initState],
  /// cujo ciclo de vida passa a ser gerenciado e descartado por esta página.
  final ComunidadeViewModel Function()? construtorComunidadeViewModel;

  const HubPerfilCadernetaPage({
    super.key,
    this.viewModel,
    this.construtorViewModel,
    this.comunidadeViewModel,
    this.construtorComunidadeViewModel,
  });

  @override
  State<HubPerfilCadernetaPage> createState() => _HubPerfilCadernetaPageState();
}

class _HubPerfilCadernetaPageState extends State<HubPerfilCadernetaPage> {
  late HubPerfilCadernetaViewModel _viewModel;
  bool _gerenciaCicloVidaPerfil = false;
  late ComunidadeViewModel _comunidadeViewModel;
  bool _gerenciaCicloVidaComunidade = false;
  bool _onboardingEmAndamento = false;

  @override
  void initState() {
    super.initState();
    _vincularViewModelPerfil();
    _vincularViewModelComunidade();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _viewModel.perfil.precisaCompletarPerfil) {
        _concluirOnboardingPendente();
      }
    });
  }

  void _vincularViewModelPerfil() {
    if (widget.viewModel != null) {
      _viewModel = widget.viewModel!;
      _gerenciaCicloVidaPerfil = false;
    } else {
      _viewModel =
          widget.construtorViewModel?.call() ??
          HubPerfilCadernetaViewModel.comCatalogo();
      _gerenciaCicloVidaPerfil = true;
    }
  }

  void _vincularViewModelComunidade() {
    if (widget.comunidadeViewModel != null) {
      _comunidadeViewModel = widget.comunidadeViewModel!;
      _gerenciaCicloVidaComunidade = false;
    } else {
      _comunidadeViewModel =
          widget.construtorComunidadeViewModel?.call() ??
          ComunidadeViewModel.doServico();
      _gerenciaCicloVidaComunidade = true;
    }
  }

  @override
  void didUpdateWidget(covariant HubPerfilCadernetaPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.viewModel != oldWidget.viewModel) {
      if (_gerenciaCicloVidaPerfil) {
        _viewModel.dispose();
      }
      _vincularViewModelPerfil();
    }
    if (widget.comunidadeViewModel != oldWidget.comunidadeViewModel) {
      if (_gerenciaCicloVidaComunidade) {
        _comunidadeViewModel.dispose();
      }
      _vincularViewModelComunidade();
    }
  }

  @override
  void dispose() {
    if (_gerenciaCicloVidaPerfil) {
      _viewModel.dispose();
    }
    if (_gerenciaCicloVidaComunidade) {
      _comunidadeViewModel.dispose();
    }
    super.dispose();
  }

  Future<void> _concluirOnboardingPendente() async {
    if (_onboardingEmAndamento || !mounted) return;
    _onboardingEmAndamento = true;
    try {
      final atual = _viewModel.perfil;
      final resultado = await exibirDialogoEditarPerfil(
        context,
        nomeAtual: atual.autorNomePublico,
        fotoUrlAtual: atual.fotoUrl,
        clubeAtual: atual.clubeAssociacao,
        modoOnboardingPrimeiroLogin: true,
        aoSelecionarNovaFoto: _viewModel.selecionarFotoParaPrevia,
      );
      if (resultado != null) {
        await _viewModel.salvarEdicaoPerfil(resultado);
      } else {
        await _viewModel.encerrarSessao();
        if (mounted) {
          AppNav.back(context);
        }
      }
    } finally {
      _onboardingEmAndamento = false;
    }
  }

  Future<void> _abrirDadosPrivacidade() async {
    var copiou = false;
    var solicitouExclusao = false;
    await exibirModalDadosPrivacidade(
      context,
      autorIdPublico: _viewModel.autorIdPublico,
      aoCopiarId: () async {
        await _viewModel.copiarIdPublico();
        copiou = true;
      },
      aoSolicitarExclusaoConta: () => solicitouExclusao = true,
    );
    if (!mounted) return;
    if (copiou) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.perfil.idCopiadoToast),
          duration: const Duration(seconds: 2),
        ),
      );
    }
    if (solicitouExclusao) {
      await _confirmarExclusaoConta();
    }
  }

  Future<void> _confirmarSaida() async {
    final confirmou = await exibirDialogoConfirmarSaida(context);
    if (confirmou == true) {
      await _viewModel.encerrarSessao();
      if (mounted) {
        AppNav.back(context);
      }
    }
  }

  Future<void> _confirmarExclusaoConta() async {
    DateTime? dataConfirmada;
    final agendou = await abrirPaginaExcluirConta(
      context,
      nomePublico: _viewModel.perfil.autorNomePublico,
      totalCadenas: _viewModel.totalCadenas,
      totalTentativas: _viewModel.totalTentativas,
      totalVias: _viewModel.totalVias,
      aoExecutarExclusao: () async {
        dataConfirmada = await _viewModel.agendarExclusaoConta();
        if (dataConfirmada != null) return null;
        return _viewModel.mensagemErroExclusao ?? t.perfil.erroExcluirConta;
      },
    );
    if (agendou == true && mounted) {
      final messenger = ScaffoldMessenger.maybeOf(context);
      final idioma = context.idiomaApp;
      if (dataConfirmada != null && messenger != null) {
        final dataFormatada = formatarDataHoraExclusaoLocal(
          dataConfirmada!,
          idioma: idioma,
        );
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              t.perfil.excluirAgendamentoConfirmado(data: dataFormatada),
            ),
            duration: const Duration(seconds: 6),
          ),
        );
      }
      AppNav.back(context);
    }
  }

  Future<void> _editarPerfil() async {
    final atual = _viewModel.perfil;
    final resultado = await exibirDialogoEditarPerfil(
      context,
      nomeAtual: atual.autorNomePublico,
      fotoUrlAtual: atual.fotoUrl,
      clubeAtual: atual.clubeAssociacao,
      aoSelecionarNovaFoto: _viewModel.selecionarFotoParaPrevia,
    );

    if (resultado != null) {
      await _viewModel.salvarEdicaoPerfil(resultado);
    }
  }

  Future<void> _acionarFotoPerfil() async {
    final possuiFotoPersonalizada =
        _viewModel.fotoUrl != null && _viewModel.fotoUrl!.trim().isNotEmpty;
    if (!possuiFotoPersonalizada) {
      await _viewModel.selecionarEAtualizarFoto();
      return;
    }

    final acao = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      backgroundColor: context.colors.deepBasalt,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        final coresSheet = sheetCtx.colors;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(0, 0, 0, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CabecalhoModalAresta(
                  titulo: sheetCtx.textos.perfil.alterarFoto,
                ),
                ListTile(
                  key: const Key('opcao_alterar_foto_hub'),
                  leading: Icon(
                    Icons.camera_alt_rounded,
                    color: coresSheet.rustIron,
                  ),
                  title: Text(
                    sheetCtx.textos.perfil.alterarFoto,
                    style: TextStyle(
                      color: coresSheet.chalkWhite,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onTap: () => Navigator.of(sheetCtx).pop('alterar'),
                ),
                ListTile(
                  key: const Key('opcao_remover_foto_hub'),
                  leading: Icon(
                    Icons.person_outline_rounded,
                    color: coresSheet.ashGrey,
                  ),
                  title: Text(
                    sheetCtx.textos.perfil.usarAvatarPadrao,
                    style: TextStyle(
                      color: coresSheet.ashGrey,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onTap: () => Navigator.of(sheetCtx).pop('remover'),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (acao == 'alterar') {
      await _viewModel.selecionarEAtualizarFoto();
    } else if (acao == 'remover') {
      await _viewModel.removerFotoPerfil();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        _viewModel,
        _comunidadeViewModel,
        ControladorIdiomaApp.instancia.notificadorIdioma,
      ]),
      builder: (context, _) {
        final cores = context.colors;
        final autenticado = _viewModel.estaAutenticado;

        return Scaffold(
          backgroundColor: cores.deepBasalt,
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 20,
                vertical: 16,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      BotaoVoltarComRetornoInicio(
                        key: const Key('btn_voltar_hub_perfil'),
                        corIcone: cores.chalkWhite,
                        dica: context.textos.comum.voltar,
                        aoVoltar: () => AppNav.back(context),
                      ),
                      buildFeedbackButton(context, color: cores.chalkWhite),
                    ],
                  ),
                  const SizedBox(height: 12),
                  buildRotuloSecaoHubPerfil(
                    context.textos.perfil.secaoContaEscaladas,
                    key: const Key('cabecalho_secao_conta_escaladas'),
                  ),
                  if (autenticado) ...[
                    const SizedBox(height: 4),
                    buildCabecalhoHubPerfil(
                      nome: _viewModel.nomeAtleta,
                      funcao: _viewModel.funcaoAtleta,
                      avatarUrl: _viewModel.fotoUrl,
                      onEditarPerfil: _editarPerfil,
                      onAlterarFoto: _acionarFotoPerfil,
                    ),
                    const SizedBox(height: 24),
                    buildBarraMetricasHub(
                      totalCadenas: _viewModel.totalCadenas,
                      totalTentativas: _viewModel.totalTentativas,
                      totalPicos: _viewModel.totalPicos,
                      totalVias: _viewModel.totalVias,
                    ),
                    const SizedBox(height: 24),
                  ] else ...[
                    buildCartaoConviteLoginPerfil(
                      onEntrarNaConta: () => AppNav.toLogin(context),
                    ),
                    const SizedBox(height: 12),
                  ],
                  buildSecaoContaEscaladasHub(
                    onAbrirCaderneta: autenticado
                        ? () => AppNav.toCaderneta(context)
                        : null,
                    atalhoCroquisOffline: (
                      rotulo: _viewModel.rotuloMenuCroquisOffline,
                      aoAbrir: () => AppNav.toMeusCroquis(context),
                    ),
                    onAbrirDadosPrivacidade: autenticado
                        ? _abrirDadosPrivacidade
                        : null,
                    onConfirmarSaida: autenticado ? _confirmarSaida : null,
                  ),
                  const SizedBox(height: 28),
                  buildRotuloSecaoHubPerfil(
                    context.textos.perfil.secaoAplicativoComunidade,
                    key: const Key('cabecalho_secao_aplicativo_comunidade'),
                  ),
                  buildSecaoAplicativoComunidadeHub(
                    comunidadeViewModel: _comunidadeViewModel,
                    onAbrirConfiguracoes: () => AppNav.toSettings(context),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Sinônimo em português para [HubPerfilCadernetaPage].
typedef PaginaHubPerfilCaderneta = HubPerfilCadernetaPage;
