// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';

import '../data/modelos/modelos_contribuicoes_time.dart';
import '../i18n/generated/strings.g.dart';
import '../idioma/controlador_idioma_app.dart';
import '../main.dart';
import '../navigation/arvore_navegacao.dart';
import '../theme/cores_app.dart';
import '../view/function_library/biblioteca_funcoes_comuns.dart';
import '../view/function_library/sobre_time_functions.dart';
import '../view/view_models/sobre_time_view_model.dart';
import '../widgets/navegacao/botao_voltar_com_retorno_inicio.dart';
import '../widgets/sobre_time/grade_contribuidores.dart';
import '../widgets/sobre_time/painel_linha_tempo_contribuidor.dart';
import '../widgets/sobre_time/secao_creditos_mantenedores_croqui.dart';
import '../widgets/sobre_time/secao_outros_contribuidores.dart';

/// Página "Sobre o Time": exibição sóbria das pessoas atualmente ativas no projeto,
/// créditos reais de mantenedores/autores de croquis e seção discreta de outros
/// contribuidores ao final, com painel interativo de detalhes por pessoa.
class SobreTimePage extends StatefulWidget {
  const SobreTimePage({super.key});

  @override
  State<SobreTimePage> createState() => _SobreTimePageState();
}

class _SobreTimePageState extends State<SobreTimePage>
    with SingleTickerProviderStateMixin {
  final SobreTimeViewModel _viewModel = SobreTimeViewModel();

  late final AnimationController _controladorPainel = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
    reverseDuration: const Duration(milliseconds: 280),
  )..addStatusListener(_aoMudarStatusAnimacao);

  MembroContribuidor? _membroEmExibicao;
  NavegadorArvore? _controladorArvoreRegistrado;
  bool Function()? _interceptorAnterior;

  @override
  void initState() {
    super.initState();
    _viewModel.addListener(_sincronizarEstadoViewModel);
    _viewModel.carregar();
    _controladorArvoreRegistrado =
        TreeNavigationWrapper.maybeOf(context)?.treeController ??
        TreeNavigationWrapper.currentTreeController;
    _interceptorAnterior = _controladorArvoreRegistrado?.onBackInterceptor;
    _controladorArvoreRegistrado?.onBackInterceptor =
        _viewModel.fecharLinhaTempo;
  }

  void _aoMudarStatusAnimacao(AnimationStatus status) {
    if (status == AnimationStatus.dismissed &&
        _viewModel.membroSelecionado == null &&
        _membroEmExibicao != null &&
        mounted) {
      setState(() => _membroEmExibicao = null);
    }
  }

  void _sincronizarEstadoViewModel() {
    if (!mounted) return;
    final semAnimacao = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final selecionado = _viewModel.membroSelecionado;
    if (selecionado != null && selecionado != _membroEmExibicao) {
      setState(() => _membroEmExibicao = selecionado);
      if (semAnimacao) {
        _controladorPainel.value = 1.0;
      } else {
        _controladorPainel.forward(from: 0.0);
      }
    } else if (selecionado == null && _membroEmExibicao != null) {
      if (semAnimacao) {
        _controladorPainel.value = 0.0;
        setState(() => _membroEmExibicao = null);
      } else {
        _controladorPainel.reverse();
      }
    }
  }

  void _atualizarArrastoPainel(DragUpdateDetails detalhes, double alturaTela) {
    final delta = detalhes.primaryDelta ?? 0.0;
    _controladorPainel.value =
        (_controladorPainel.value - delta / (alturaTela * 0.75))
            .clamp(0.0, 1.0);
  }

  void _finalizarArrastoPainel(DragEndDetails detalhes) {
    final velocidade = detalhes.primaryVelocity ?? 0.0;
    if (velocidade > 620.0 || _controladorPainel.value < 0.75) {
      _viewModel.fecharLinhaTempo();
    } else {
      _controladorPainel.forward();
    }
  }

  @override
  void dispose() {
    final tree = _controladorArvoreRegistrado;
    if (tree != null && tree.onBackInterceptor == _viewModel.fecharLinhaTempo) {
      tree.onBackInterceptor = _interceptorAnterior;
    }
    _viewModel.removeListener(_sincronizarEstadoViewModel);
    _controladorPainel.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    context.idiomaApp;
    final cores = context.colors;
    return Scaffold(
      backgroundColor: cores.deepBasalt,
      appBar: AppBar(
        backgroundColor: cores.deepBasalt,
        elevation: 0,
        leading: BotaoVoltarComRetornoInicio(
          corIcone: cores.dryMoss,
          aoVoltar: () {
            if (!_viewModel.fecharLinhaTempo()) {
              TreeNavigationWrapper.currentTreeController?.goBack();
            }
          },
        ),
        title: Text(
          t.comunidade.sobreTimeTitulo,
          style: TextStyle(
            color: cores.dryMoss,
            fontSize: 16,
            fontWeight: FontWeight.w900,
          ),
        ),
        centerTitle: true,
        actions: [
          buildFeedbackButton(context, color: cores.ashGrey),
          const SizedBox(width: 8),
        ],
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([_viewModel, _controladorPainel]),
        builder: (context, _) {
          final membroPainel = _membroEmExibicao;
          final tCurva = Curves.easeOutCubic.transform(_controladorPainel.value);
          final alturaTela = MediaQuery.sizeOf(context).height;

          return Stack(
            children: [
              SafeArea(
                child: Transform.scale(
                  scale: 1.0 - 0.055 * tCurva,
                  child: Opacity(
                    opacity: (1.0 - 0.42 * tCurva).clamp(0.0, 1.0),
                    child: _construirConteudo(context),
                  ),
                ),
              ),
              if (membroPainel != null) ...[
                Positioned.fill(
                  child: GestureDetector(
                    key: const Key('fundo_escurecido_linha_tempo'),
                    onTap: _viewModel.fecharLinhaTempo,
                    child: ColoredBox(
                      color: const Color(0xAD000000)
                          .withValues(alpha: 0.68 * tCurva),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  top: alturaTela * 0.10,
                  child: Transform.translate(
                    offset: Offset(0, (1.0 - tCurva) * alturaTela * 0.24),
                    child: Transform.scale(
                      scale: 0.94 + 0.06 * tCurva,
                      alignment: Alignment.bottomCenter,
                      child: Opacity(
                        opacity: tCurva.clamp(0.0, 1.0),
                        child: PainelLinhaTempoContribuidor(
                          membro: membroPainel,
                          animacaoEntrada: _controladorPainel,
                          aoFechar: _viewModel.fecharLinhaTempo,
                          aoAbrirLink: abrirLinkSobreTime,
                          aoArrastarVertical: (d) =>
                              _atualizarArrastoPainel(d, alturaTela),
                          aoSoltarArrastoVertical: _finalizarArrastoPainel,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _construirConteudo(BuildContext context) {
    final cores = context.colors;
    if (_viewModel.carregando) {
      return Center(child: CircularProgressIndicator(color: cores.dryMoss));
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.only(top: 16, bottom: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.comunidade.timeConhecaSubtitulo,
                  style: TextStyle(
                    color: cores.dryMoss,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  t.comunidade.timeToqueFotoLinhaTempo,
                  style: TextStyle(color: cores.ashGrey, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          GradeContribuidores(
            membros: _viewModel.membrosAtivos,
            membroSelecionadoId: _viewModel.membroSelecionado?.id,
            aoTocarMembro: _viewModel.selecionarMembro,
          ),
          const SizedBox(height: 20),
          SecaoCreditosMantenedoresCroqui(
            creditos: _viewModel.creditosCroquis,
            aoAbrirLink: abrirLinkSobreTime,
          ),
          const SizedBox(height: 20),
          SecaoOutrosContribuidores(
            membros: _viewModel.outrosContribuidores,
            aoTocarMembro: _viewModel.selecionarMembro,
          ),
        ],
      ),
    );
  }
}
