// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../../aresta_api/proto/generated/croqui.pb.dart';
import '../../data/modelos/traducao_croqui.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../navigation/funcoes_navegacao.dart';
import '../../theme/cores_app.dart';
import '../../view/function_library/biblioteca_funcoes_comuns.dart';
import '../../view/function_library/markdown_offline.dart';
import '../../view/view_models/subpaginas_pico_view_model.dart';
import '../../widgets/pico_menu_card.dart';
import '../../widgets/traducao/selo_transparencia_traducao.dart';

/// Subpágina declarativa (Dumb UI) que exibe o conteúdo base opcional de
/// `Croqui.paginas.regras.conteudo` inline no topo seguido pelas subpáginas de
/// `Croqui.paginas.regras.subpaginas` gerenciando o ciclo de vida de [SubpaginasPicoViewModel].
class RegrasPicoPage extends StatefulWidget {
  /// Dados gerais do pico.
  final Pico pico;

  /// Identificador do croqui/crag.
  final String cragId;

  /// Objeto completo do croqui com `Croqui.paginas`.
  final Croqui croqui;

  /// ViewModel opcional injetado externamente.
  final SubpaginasPicoViewModel? viewModel;

  const RegrasPicoPage({
    super.key,
    required this.pico,
    required this.cragId,
    required this.croqui,
    this.viewModel,
  });

  @override
  State<RegrasPicoPage> createState() => _RegrasPicoPageState();
}

class _RegrasPicoPageState extends State<RegrasPicoPage> {
  late SubpaginasPicoViewModel _viewModel;
  bool _gerenciaViewModel = false;

  @override
  void initState() {
    super.initState();
    _vincularViewModel();
  }

  @override
  void didUpdateWidget(covariant RegrasPicoPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final mudouDependenciasProprias = _gerenciaViewModel &&
        (widget.cragId != oldWidget.cragId ||
            widget.pico != oldWidget.pico ||
            widget.croqui != oldWidget.croqui);
    if (widget.viewModel != oldWidget.viewModel || mudouDependenciasProprias) {
      if (_gerenciaViewModel) {
        _viewModel.dispose();
      }
      _vincularViewModel();
    }
  }

  void _vincularViewModel() {
    if (widget.viewModel != null) {
      _viewModel = widget.viewModel!;
      _gerenciaViewModel = false;
    } else {
      _viewModel = SubpaginasPicoViewModel(
        pico: widget.pico,
        cragId: widget.cragId,
        croqui: widget.croqui,
      );
      _gerenciaViewModel = true;
    }
    _viewModel.garantirTraducaoCarregada();
  }

  @override
  void dispose() {
    if (_gerenciaViewModel) {
      _viewModel.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = _viewModel;

    return ListenableBuilder(
      listenable: Listenable.merge([
        ControladorIdiomaApp.instancia.notificadorIdioma,
        if (vm.notificadorTraducao != null) vm.notificadorTraducao!,
      ]),
      builder: (context, _) {
        final statusSelo = vm.statusTraducaoRegras;
        return Scaffold(
          backgroundColor: context.colors.deepBasalt,
          appBar: buildCommonAppBar(
            context,
            context.textos.pico.regrasTitulo,
            subtitle: widget.pico.nome,
            backgroundColor: context.colors.deepBasalt,
            foregroundColor: context.colors.chalkWhite,
          ),
          body: SingleChildScrollView(
            padding: EdgeInsetsDirectional.fromSTEB(
              20,
              20,
              20,
              20 + MediaQuery.of(context).padding.bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (statusSelo != StatusTransparenciaTraducao.nenhum) ...[
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: SeloTransparenciaTraducao(
                      status: statusSelo,
                      siglaIdiomaOriginal: vm.siglaIdiomaOriginal,
                      aoAlternarOriginal: vm.alternarExibirOriginal,
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                if (vm.exibirConteudoBaseRegras) ...[
                  OfflineMarkdown(
                    data: vm.conteudoBaseRegras,
                    cragId: widget.cragId,
                  ),
                  const SizedBox(height: 24),
                ],
                for (final pagina in vm.paginasRegras)
                  PicoMenuCard(
                    title: vm.traduzirTituloPagina(pagina),
                    subtitle: vm.traduzirSubtituloPagina(pagina),
                    icon: Icons.warning_amber_rounded,
                    iconColor: context.colors.dryMoss,
                    backgroundColor: context.colors.caveShadow,
                    titleColor: context.colors.chalkWhite,
                    subtitleColor: context.colors.fishBone,
                    onTap: () => AppNav.toTextoModal(
                      context,
                      titulo: pagina.titulo,
                      conteudo: pagina.conteudo.conteudo,
                      cragId: widget.cragId,
                      icone: Icons.warning_amber_rounded,
                      croqui: widget.croqui,
                      entidadeUid: pagina.uid,
                      campoTitulo: CamposTraducaoCroqui.titulo,
                      campoConteudo: CamposTraducaoCroqui.conteudo,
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
