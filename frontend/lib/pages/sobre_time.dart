// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../data/modelos/modelos_contribuicoes_time.dart';
import '../idioma/tradutor_app.dart';
import '../main.dart';
import '../navigation/arvore_navegacao.dart';
import '../services/firebase/remote_config.dart';
import '../theme/cores_app.dart';
import '../view/function_library/biblioteca_funcoes_comuns.dart';
import '../view/function_library/sobre_time_functions.dart';
import '../view/view_models/sobre_time_view_model.dart';
import '../widgets/fundo_campo_estrelas.dart';
import '../widgets/navegacao/botao_voltar_com_retorno_inicio.dart';
import '../widgets/sobre_time/grade_contribuidores.dart';
import '../widgets/sobre_time/painel_linha_tempo_contribuidor.dart';
import '../widgets/sobre_time/secao_creditos_mantenedores_croqui.dart';

/// Página "Sobre o Time": todas as pessoas que já contribuíram com o Aresta e os
/// mantenedores/autores de croquis, sobre o campo de estrelas com paralaxe e deriva lenta.
///
/// Orquestra entrada em cascata das seções, flutuação sutil dos avatares e abertura,
/// fechamento e arrasto vertical interativo da linha do tempo.
class SobreTimePage extends StatefulWidget {
  const SobreTimePage({super.key});

  @override
  State<SobreTimePage> createState() => _SobreTimePageState();
}

class _SobreTimePageState extends State<SobreTimePage>
    with TickerProviderStateMixin {
  final SobreTimeViewModel _viewModel = SobreTimeViewModel();
  final ScrollController _controladorRolagem = ScrollController();
  final ValueNotifier<double> _deslocamentoScrollPx = ValueNotifier<double>(0.0);
  final ValueNotifier<double> _faseFlutuacao = ValueNotifier<double>(0.0);

  late final AnimationController _controladorPainel = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
    reverseDuration: const Duration(milliseconds: 280),
  )..addStatusListener(_aoMudarStatusAnimacao);

  late final AnimationController _controladorEntradaPagina = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 680),
  );

  late final Ticker _tickerFlutuacao = createTicker(
    (decorrido) => _faseFlutuacao.value = decorrido.inMicroseconds / 1e6,
  );

  MembroContribuidor? _membroEmExibicao;
  bool _entradaDisparada = false;
  bool _discordPressionado = false;
  NavegadorArvore? _controladorArvoreRegistrado;
  bool Function()? _interceptorAnterior;

  @override
  void initState() {
    super.initState();
    _controladorRolagem.addListener(
      () => _deslocamentoScrollPx.value = _controladorRolagem.offset,
    );
    _viewModel.addListener(_sincronizarEstadoViewModel);
    _viewModel.carregar();
    _controladorArvoreRegistrado =
        TreeNavigationWrapper.maybeOf(context)?.treeController ??
        TreeNavigationWrapper.currentTreeController;
    _interceptorAnterior = _controladorArvoreRegistrado?.onBackInterceptor;
    _controladorArvoreRegistrado?.onBackInterceptor =
        _viewModel.fecharLinhaTempo;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final movimentoReduzido = MediaQuery.disableAnimationsOf(context);
    if (movimentoReduzido && _tickerFlutuacao.isActive) {
      _tickerFlutuacao.stop();
    } else if (!movimentoReduzido && !_tickerFlutuacao.isActive) {
      _tickerFlutuacao.start();
    }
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

    if (!_entradaDisparada && !_viewModel.carregando) {
      _entradaDisparada = true;
      if (semAnimacao) {
        _controladorEntradaPagina.value = 1.0;
      } else {
        _controladorEntradaPagina.forward(from: 0.0);
      }
    }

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
    _tickerFlutuacao.dispose();
    _controladorPainel.dispose();
    _controladorEntradaPagina.dispose();
    _controladorRolagem.dispose();
    _deslocamentoScrollPx.dispose();
    _faseFlutuacao.dispose();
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
          tr(ChaveTexto.comunidadeSobreTimeTitulo),
          style: TextStyle(
            color: cores.dryMoss,
            fontSize: 16,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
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
              Positioned.fill(
                child: FundoCampoEstrelas(
                  deslocamentoScrollPx: _deslocamentoScrollPx,
                ),
              ),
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
      controller: _controladorRolagem,
      padding: const EdgeInsets.only(top: 20, bottom: 28),
      child: Column(
        children: [
          _EntradaSecaoPagina(
            animacao: _controladorEntradaPagina,
            inicio: 0.0,
            fim: 0.45,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    tr(ChaveTexto.timeConhecaSubtitulo),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: cores.ashGrey,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.5,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    tr(ChaveTexto.timeToqueFotoLinhaTempo),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: cores.ashGrey, fontSize: 11.5),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: GradeContribuidores(
              membros: _viewModel.membros,
              membroSelecionadoId: _viewModel.membroSelecionado?.id,
              animacaoEntrada: _controladorEntradaPagina,
              faseFlutuacao: _faseFlutuacao,
              aoTocarMembro: _viewModel.selecionarMembro,
            ),
          ),
          const SizedBox(height: 32),
          _EntradaSecaoPagina(
            animacao: _controladorEntradaPagina,
            inicio: 0.26,
            fim: 0.82,
            child: SecaoCreditosMantenedoresCroqui(
              creditos: _viewModel.creditosCroquis,
              aoAbrirLink: abrirLinkSobreTime,
            ),
          ),
          const SizedBox(height: 20),
          _EntradaSecaoPagina(
            animacao: _controladorEntradaPagina,
            inicio: 0.42,
            fim: 1.0,
            child: AnimatedScale(
              scale: _discordPressionado ? 0.97 : 1.0,
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOutBack,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Material(
                  color: cores.darkPine.withValues(alpha: 0.90),
                  borderRadius: BorderRadius.circular(24),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(24),
                    onHighlightChanged: (ativo) =>
                        setState(() => _discordPressionado = ativo),
                    onTap: () => abrirLinkSobreTime(
                      RemoteConfigService.instance.discordCommunityUrl,
                      'Discord',
                    ),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: cores.graniteEdge),
                      ),
                      child: Column(
                        children: [
                          Text(
                            tr(ChaveTexto.timeOpenSourceTitulo),
                            style: TextStyle(
                              color: cores.dryMoss,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.0,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            tr(ChaveTexto.timeOpenSourceCorpo),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: cores.ashGrey,
                              fontSize: 12,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EntradaSecaoPagina extends StatelessWidget {
  final Animation<double> animacao;
  final double inicio;
  final double fim;
  final Widget child;

  const _EntradaSecaoPagina({
    required this.animacao,
    required this.inicio,
    required this.fim,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animacao,
      child: child,
      builder: (context, filho) {
        final t = Interval(
          inicio,
          fim,
          curve: Curves.easeOutCubic,
        ).transform(animacao.value.clamp(0.0, 1.0));
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, (1.0 - t) * 20.0),
            child: filho,
          ),
        );
      },
    );
  }
}
