// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../idioma/controlador_idioma_app.dart';
import '../navigation/funcoes_navegacao.dart';
import '../theme/cores_app.dart';
import '../view/function_library/biblioteca_funcoes_comuns.dart';
import '../view/function_library/meus_croquis_functions.dart';
import '../view/view_models/card_croqui_view_model.dart';
import '../view/view_models/meus_croquis_view_model.dart';
import '../widgets/navegacao/botao_voltar_com_retorno_inicio.dart';

/// Página de apresentação dos croquis armazenados offline (Dumb UI / MVVM).
///
/// Renderiza a interface a partir do estado gerenciado por [MeusCroquisViewModel],
/// operando como página empilhada na árvore declarativa com controle de retorno
/// ([BotaoVoltarComRetornoInicio]) e ação de descoberta no estado vazio.
class MeusCroquisPage extends StatefulWidget {
  /// ViewModel opcional injetado externamente (ex.: em testes).
  final MeusCroquisViewModel? viewModel;

  /// Construtor preguiçoso opcional do ViewModel (gerenciado e descartado por esta página).
  final MeusCroquisViewModel Function()? construtorViewModel;

  /// Cria uma instância de [MeusCroquisPage].
  const MeusCroquisPage({
    super.key,
    this.viewModel,
    this.construtorViewModel,
  }) : assert(viewModel != null || construtorViewModel != null);

  @override
  State<MeusCroquisPage> createState() => _MeusCroquisPageState();
}

class _MeusCroquisPageState extends State<MeusCroquisPage> {
  late final MeusCroquisViewModel _viewModel;
  late final bool _possuiViewModelProprio;

  @override
  void initState() {
    super.initState();
    _possuiViewModelProprio = widget.viewModel == null;
    _viewModel = widget.viewModel ?? widget.construtorViewModel!();
  }

  @override
  void dispose() {
    if (_possuiViewModelProprio) {
      _viewModel.dispose();
    }
    super.dispose();
  }

  /// Confirma com o escalador, delega a exclusão ao ViewModel e exibe o resultado.
  ///
  /// Usa o contexto da página (e não o do item da lista), pois o cartão excluído é
  /// desmontado assim que o dataset é atualizado e o feedback precisa sobreviver a isso.
  Future<void> _confirmarEExcluir(String cragId, String nome) async {
    if (!await exibirDialogoConfirmarExclusaoCroqui(context, nome)) return;
    final sucesso = await _viewModel.excluirCroqui(cragId);
    if (mounted) {
      exibirResultadoExclusaoCroqui(context, sucesso: sucesso);
    }
  }

  Future<void> _abrirCroquiSalvo(String cragId) async {
    final resultado = await _viewModel.abrirCroqui(cragId);
    if (!mounted) return;
    if (resultado.sucesso) {
      AppNav.toPico(
        context,
        pico: resultado.pico!,
        croqui: resultado.croqui!,
        cragId: resultado.cragId,
      );
      await resultado.concluirTelemetriaPosNavegacao?.call();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.textos.meus_croquis.croquisErroAbrir)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<IdiomaApp>(
      valueListenable: ControladorIdiomaApp.instancia.notificadorIdioma,
      builder: (context, _, _) {
        final cores = context.colors;
        return Scaffold(
          backgroundColor: cores.deepBasalt,
          body: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(12, 16, 16, 20),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      BotaoVoltarComRetornoInicio(
                        key: const Key('btn_voltar_meus_croquis'),
                        corIcone: cores.chalkWhite,
                        dica: context.textos.comum.voltar,
                        aoVoltar: () => AppNav.back(context),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.textos.meus_croquis.croquisTitulo,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              context.textos.meus_croquis.croquisSubtitulo,
                              style: TextStyle(
                                color: cores.dryMoss,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          Icons.sync,
                          color: cores.ashGrey,
                        ),
                        onPressed: () => executarSincronizacaoManualNaView(
                          context,
                          _viewModel.sincronizarManual,
                        ),
                      ),
                      buildFeedbackButton(
                        context,
                        color: cores.ashGrey,
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListenableBuilder(
                    listenable: _viewModel,
                    builder: (context, _) {
                      final List<CardCroquiViewModel> croquis =
                          _viewModel.croquisSalvos;

                      if (croquis.isEmpty) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  context.textos.meus_croquis.croquisVazio,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: cores.ashGrey),
                                ),
                                const SizedBox(height: 16),
                                OutlinedButton.icon(
                                  key: const Key('btn_meus_croquis_ir_explorar'),
                                  onPressed: () => AppNav.toBrowse(
                                    context,
                                    naRaiz: true,
                                  ),
                                  icon: const Icon(
                                    Icons.explore_outlined,
                                    size: 18,
                                  ),
                                  label: Text(
                                    context.textos.meus_croquis.croquisExplorarBtn,
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: cores.chalkWhite,
                                    side: BorderSide(color: cores.graniteEdge),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 18,
                                      vertical: 12,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      return ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        itemCount: croquis.length,
                        itemBuilder: (context, index) {
                          final CardCroquiViewModel dados = croquis[index];
                          return OfflineCragCard(
                            dados: dados,
                            onAbrir: () => _abrirCroquiSalvo(dados.id),
                            onExcluir: () => _confirmarEExcluir(
                              dados.id,
                              dados.titulo,
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
