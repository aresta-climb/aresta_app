// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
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
import '../main.dart';

/// Página "Sobre o Time": todas as pessoas que já contribuíram com o Aresta, lado a lado,
/// sobre o mesmo céu estrelado do globo. Tocar em uma foto abre a linha do tempo real
/// de contribuições daquela pessoa.
class SobreTimePage extends StatefulWidget {
  const SobreTimePage({super.key});

  @override
  State<SobreTimePage> createState() => _SobreTimePageState();
}

class _SobreTimePageState extends State<SobreTimePage> {
  final SobreTimeViewModel _viewModel = SobreTimeViewModel();

  @override
  void initState() {
    super.initState();
    _viewModel.carregar();
    TreeNavigationWrapper.currentTreeController?.onBackInterceptor =
        _viewModel.fecharLinhaTempo;
  }

  @override
  void dispose() {
    final tree = TreeNavigationWrapper.currentTreeController;
    if (tree?.onBackInterceptor == _viewModel.fecharLinhaTempo) {
      tree?.onBackInterceptor = null;
    }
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
        listenable: _viewModel,
        builder: (context, _) {
          final selecionado = _viewModel.membroSelecionado;
          return Stack(
            children: [
              const Positioned.fill(child: FundoCampoEstrelas()),
              SafeArea(child: _construirConteudo(context)),
              if (selecionado != null) ...[
                Positioned.fill(
                  child: GestureDetector(
                    key: const Key('fundo_escurecido_linha_tempo'),
                    onTap: _viewModel.fecharLinhaTempo,
                    child: const ColoredBox(color: Color(0x99000000)),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  top: MediaQuery.sizeOf(context).height * 0.12,
                  child: PainelLinhaTempoContribuidor(
                    membro: selecionado,
                    aoFechar: _viewModel.fecharLinhaTempo,
                    aoAbrirLink: abrirLinkSobreTime,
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
    return Column(
      children: [
        const SizedBox(height: 20),
        Text(
          tr(ChaveTexto.timeConhecaSubtitulo),
          textAlign: TextAlign.center,
          style: TextStyle(
            color: cores.ashGrey,
            fontSize: 12,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          tr(ChaveTexto.timeToqueFotoLinhaTempo),
          textAlign: TextAlign.center,
          style: TextStyle(color: cores.ashGrey, fontSize: 11.5),
        ),
        Expanded(
          child: _viewModel.carregando
              ? Center(child: CircularProgressIndicator(color: cores.dryMoss))
              : Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 24,
                    ),
                    child: GradeContribuidores(
                      membros: _viewModel.membros,
                      aoTocarMembro: _viewModel.selecionarMembro,
                    ),
                  ),
                ),
        ),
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
              color: cores.darkPine,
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
        const SizedBox(height: 24),
      ],
    );
  }
}
