// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../data/modelos/modelos_contribuicoes_time.dart';
import '../idioma/tradutor_app.dart';
import '../theme/cores_app.dart';
import '../view/function_library/biblioteca_funcoes_comuns.dart';
import '../view/function_library/sobre_time_functions.dart';
import '../view/view_models/sobre_time_view_model.dart';
import '../services/firebase/remote_config.dart';
import '../widgets/fundo_campo_estrelas.dart';
import '../widgets/navegacao/botao_voltar_com_retorno_inicio.dart';
import '../widgets/sobre_time/grade_contribuidores.dart';
import '../widgets/sobre_time/painel_linha_tempo_contribuidor.dart';
import '../widgets/sobre_time/secao_creditos_mantenedores_croqui.dart';
import '../main.dart';

/// Página "Sobre o Time": todas as pessoas que já contribuíram com o Aresta e os
/// mantenedores/autores de croquis, sobre o campo de estrelas em deriva lenta.
/// Tocar em uma foto anima a abertura e o fechamento da linha do tempo vertical.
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
    reverseDuration: const Duration(milliseconds: 260),
  )..addStatusListener(_aoMudarStatusAnimacao);

  MembroContribuidor? _membroEmExibicao;

  @override
  void initState() {
    super.initState();
    _viewModel.addListener(_sincronizarTransicaoPainel);
    _viewModel.carregar();
    TreeNavigationWrapper.currentTreeController?.onBackInterceptor =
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

  void _sincronizarTransicaoPainel() {
    if (!mounted) return;
    final selecionado = _viewModel.membroSelecionado;
    final semAnimacao = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    if (selecionado != null) {
      setState(() => _membroEmExibicao = selecionado);
      if (semAnimacao) {
        _controladorPainel.value = 1.0;
      } else {
        _controladorPainel.forward(from: 0.0);
      }
    } else if (_membroEmExibicao != null) {
      if (semAnimacao) {
        _controladorPainel.value = 0.0;
        setState(() => _membroEmExibicao = null);
      } else {
        _controladorPainel.reverse();
      }
    }
  }

  @override
  void dispose() {
    final tree = TreeNavigationWrapper.currentTreeController;
    if (tree?.onBackInterceptor == _viewModel.fecharLinhaTempo) {
      tree?.onBackInterceptor = null;
    }
    _viewModel.removeListener(_sincronizarTransicaoPainel);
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
              const Positioned.fill(child: FundoCampoEstrelas()),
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
      padding: const EdgeInsets.only(top: 20, bottom: 28),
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
          const SizedBox(height: 28),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: GradeContribuidores(
              membros: _viewModel.membros,
              membroSelecionadoId: _viewModel.membroSelecionado?.id,
              aoTocarMembro: _viewModel.selecionarMembro,
            ),
          ),
          const SizedBox(height: 32),
          SecaoCreditosMantenedoresCroqui(
            creditos: _viewModel.creditosCroquis,
            aoAbrirLink: abrirLinkSobreTime,
          ),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: () => abrirLinkSobreTime(
              RemoteConfigService.instance.discordCommunityUrl,
              'Discord',
            ),
            child: Container(
              width: double.infinity,
              margin: const EdgeInsets.symmetric(horizontal: 24),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: cores.darkPine.withValues(alpha: 0.90),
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
        ],
      ),
    );
  }
}
