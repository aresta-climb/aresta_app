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
import '../view/view_models/hub_perfil_caderneta_view_model.dart';
import '../widgets/navegacao/botao_voltar_com_retorno_inicio.dart';
import '../widgets/perfil/dialogos_hub_perfil.dart';
import 'excluir_conta.dart';

/// Página central do Hub de Perfil do Escalador e Caderneta Esportiva.
///
/// Implementada como interface gráfica declarativa (Dumb UI), conectando as
/// interações visuais e de navegação ao estado e aos comandos do [HubPerfilCadernetaViewModel].
class HubPerfilCadernetaPage extends StatefulWidget {
  /// ViewModel injetado externamente (cujo ciclo de vida pertence ao chamador).
  final HubPerfilCadernetaViewModel? viewModel;

  /// Fábrica opcional para criação tardia do ViewModel em [State.initState],
  /// cujo ciclo de vida passa a ser gerenciado e descartado por esta página.
  final HubPerfilCadernetaViewModel Function()? construtorViewModel;

  const HubPerfilCadernetaPage({
    super.key,
    this.viewModel,
    this.construtorViewModel,
  });

  @override
  State<HubPerfilCadernetaPage> createState() => _HubPerfilCadernetaPageState();
}

class _HubPerfilCadernetaPageState extends State<HubPerfilCadernetaPage> {
  late final HubPerfilCadernetaViewModel _viewModel;
  bool _gerenciaCicloVida = false;
  bool _onboardingEmAndamento = false;

  @override
  void initState() {
    super.initState();
    if (widget.viewModel != null) {
      _viewModel = widget.viewModel!;
    } else {
      _viewModel =
          widget.construtorViewModel?.call() ??
          HubPerfilCadernetaViewModel.comCatalogo();
      _gerenciaCicloVida = true;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _viewModel.perfil.precisaCompletarPerfil) {
        _concluirOnboardingPendente();
      }
    });
  }

  @override
  void dispose() {
    if (_gerenciaCicloVida) {
      _viewModel.dispose();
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

  Future<void> _abrirDadosPrivacidade(BuildContext context) async {
    var copiou = false;
    var solicitouExclusao = false;
    await exibirModalDadosPrivacidade(
      context,
      autorIdPublico: _viewModel.autorIdPublico,
      aoCopiarId: () async {
        await _viewModel.copiarIdPublico();
        copiou = true;
      },
      aoSolicitarExclusaoConta: _viewModel.estaAutenticado
          ? () => solicitouExclusao = true
          : null,
    );
    if (!context.mounted) return;
    if (copiou) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.perfil.idCopiadoToast),
          duration: const Duration(seconds: 2),
        ),
      );
    }
    if (solicitouExclusao) {
      await _confirmarExclusaoConta(context);
    }
  }

  Future<void> _confirmarSaida(BuildContext context) async {
    final confirmou = await exibirDialogoConfirmarSaida(context);
    if (confirmou == true) {
      await _viewModel.encerrarSessao();
      if (context.mounted) {
        AppNav.back(context);
      }
    }
  }

  Future<void> _confirmarExclusaoConta(BuildContext context) async {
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
    if (agendou == true && context.mounted) {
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

  Future<void> _editarPerfil(BuildContext context) async {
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

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        final cores = context.colors;

        return Scaffold(
          backgroundColor: cores.deepBasalt,
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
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
                  const SizedBox(height: 8),
                  buildCabecalhoHubPerfil(
                    nome: _viewModel.nomeAtleta,
                    funcao: _viewModel.funcaoAtleta,
                    avatarUrl: _viewModel.fotoUrl,
                    onEditarPerfil: () => _editarPerfil(context),
                    onAlterarFoto: _viewModel.selecionarEAtualizarFoto,
                  ),
                  const SizedBox(height: 24),
                  buildBarraMetricasHub(
                    totalCadenas: _viewModel.totalCadenas,
                    totalTentativas: _viewModel.totalTentativas,
                    totalPicos: _viewModel.totalPicos,
                    totalVias: _viewModel.totalVias,
                  ),
                  const SizedBox(height: 28),
                  buildMenuOpcoesHub(
                    onEntrarNaConta: _viewModel.estaAutenticado
                        ? null
                        : () => AppNav.toLogin(context),
                    onAbrirCaderneta: () => AppNav.toCaderneta(context),
                    atalhoCroquisOffline: (
                      rotulo: _viewModel.rotuloMenuCroquisOffline,
                      aoAbrir: () => AppNav.toMeusCroquis(context),
                    ),
                    onAbrirConfiguracoes: () => AppNav.toSettings(context),
                    onAbrirDadosPrivacidade: () =>
                        _abrirDadosPrivacidade(context),
                    onConfirmarSaida: () => _confirmarSaida(context),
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
