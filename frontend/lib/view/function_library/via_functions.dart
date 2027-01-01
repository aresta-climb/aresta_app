// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../../aresta_api/proto/generated/croqui.pb.dart';
import '../../data/modelos/dados_cartao_compartilhamento.dart';
import '../../data/modelos/interacao_via.dart';
import '../../data/modelos/traducao_croqui.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../i18n/generated/strings.g.dart';
import '../../navigation/construtor_reativo_pagina.dart';
import '../../navigation/funcoes_navegacao.dart';
import '../../theme/cores_app.dart';
import '../../widgets/caderneta/modal_registro_cadena.dart';
import '../../widgets/compartilhamento/modal_compartilhamento_entidade.dart';
import '../../widgets/traducao/selo_transparencia_traducao.dart';
import '../../widgets/via/barra_inferior_acoes_via.dart';
import '../../widgets/via/bolha_alerta_seguranca_via.dart';
import '../../widgets/via/cabecalho_e_heroi_via.dart';
import '../../widgets/via/cartao_resumo_ascensao_via.dart';
import '../../widgets/via/secoes_detalhes_via.dart';
import '../../widgets/via/snackbar_flutuante_seguro.dart';
import '../view_models/secao_caderneta_via_view_model.dart';
import '../view_models/via_view_model.dart';

export '../../utils/formatador_escalada.dart'
    show
        formatGradeString,
        getEscaladaNome,
        getGradeSortWeight,
        getGrauString,
        getGrauValue,
        getProtecoesString,
        getProtecoesValue,
        obterCodigoGrauOficial;

/// Retorna o rótulo da modalidade da escalada (`'Esportiva'`, `'Mista'`, `'Móvel'`, `'Boulder'`, `'Multienfiada'`, `'Highline'`).
String getModalidadeEscalada(Escalada escalada) =>
    ExtratorDetalhesTecnicosVia.extrairModalidade(escalada);

/// Constrói o corpo declarativo da página de detalhes da Via.
Widget buildViaBody(
  BuildContext context,
  Escalada escalada,
  String cragId, {
  Pico? pico,
  Setor? setor,
  Grupo? grupo,
  bool fromSetorPage = false,
  bool fromMapaPage = false,
  ViaViewModel? viewModel,
  SecaoCadernetaViaViewModel? cadernetaViewModel,
}) {
  return CorpoDetalhesVia(
    escalada: escalada,
    cragId: cragId,
    pico: pico,
    setor: setor,
    grupo: grupo,
    fromMapaPage: fromMapaPage,
    viewModel: viewModel,
    cadernetaViewModel: cadernetaViewModel,
  );
}

/// Corpo reativo (Dumb UI) no estilo *Passaporte da Via + Barra no Polegar*, compondo
/// o cartão unificado superior, as seções modulares abaixo da dobra e o dock inferior.
class CorpoDetalhesVia extends StatefulWidget {
  final Escalada escalada;
  final String cragId;
  final Pico? pico;
  final Setor? setor;
  final Grupo? grupo;
  final Croqui? croqui;
  final bool fromMapaPage;
  final ViaViewModel? viewModel;
  final SecaoCadernetaViaViewModel? cadernetaViewModel;

  const CorpoDetalhesVia({
    super.key,
    required this.escalada,
    required this.cragId,
    this.pico,
    this.setor,
    this.grupo,
    this.croqui,
    this.fromMapaPage = false,
    this.viewModel,
    this.cadernetaViewModel,
  });

  @override
  State<CorpoDetalhesVia> createState() => _CorpoDetalhesViaState();
}

class _CorpoDetalhesViaState extends State<CorpoDetalhesVia> {
  late ViaViewModel _viewModel;
  late SecaoCadernetaViaViewModel _cadernetaViewModel;
  bool _gerenciaViaVm = false;
  bool _gerenciaCadernetaVm = false;

  @override
  void initState() {
    super.initState();
    _vincularViewModels();
  }

  @override
  void didUpdateWidget(covariant CorpoDetalhesVia oldWidget) {
    super.didUpdateWidget(oldWidget);
    final mudouEscaladas = widget.escalada != oldWidget.escalada;
    if (widget.viewModel != oldWidget.viewModel ||
        (_gerenciaViaVm && mudouEscaladas) ||
        widget.cadernetaViewModel != oldWidget.cadernetaViewModel ||
        (_gerenciaCadernetaVm && mudouEscaladas)) {
      _descartarProprios();
      _vincularViewModels();
    }
  }

  void _vincularViewModels() {
    if (widget.viewModel != null) {
      _viewModel = widget.viewModel!;
      _gerenciaViaVm = false;
    } else {
      _viewModel = ViaViewModel(
        escalada: widget.escalada,
        cragId: widget.cragId,
        croqui: widget.croqui,
      );
      _gerenciaViaVm = true;
    }

    if (widget.cadernetaViewModel != null) {
      _cadernetaViewModel = widget.cadernetaViewModel!;
      _gerenciaCadernetaVm = false;
    } else {
      _cadernetaViewModel = SecaoCadernetaViaViewModel(
        escalada: widget.escalada,
        cragId: widget.cragId,
        repositorioInteracoes: _viewModel.repositorioInteracoes,
      );
      _gerenciaCadernetaVm = true;
    }
  }

  void _descartarProprios() {
    if (_gerenciaViaVm) {
      _viewModel.dispose();
    }
    if (_gerenciaCadernetaVm) {
      _cadernetaViewModel.dispose();
    }
  }

  @override
  void dispose() {
    _descartarProprios();
    super.dispose();
  }

  static const double _recuoDockInferior = 72.0;

  void _abrirCompartilhamentoEscalada(
    BuildContext context, {
    EstadoCroquiVia? estadoCroqui,
  }) {
    final resumo = _cadernetaViewModel.resumoAscensao;
    final seloPessoal = _cadernetaViewModel.possuiAscensao && resumo != null
        ? SeloPessoalCompartilhamento(
            ehCadena: _cadernetaViewModel.isCadena,
            textoResumo: resumo,
          )
        : null;
    exibirModalCompartilhamentoEntidade(
      context,
      dados: _viewModel.construirDadosCompartilhamento(
        cragId: widget.cragId,
        pico: widget.pico,
        setor: widget.setor,
        grupo: widget.grupo,
        estadoCroqui: estadoCroqui,
        resolvedorExterno: PageListenableBuilder.resolverOf(context),
        seloPessoal: seloPessoal,
      ),
      servicoCompartilhamento: _viewModel.servicoCompartilhamento,
      recuoExtraSnackBar: _recuoDockInferior,
    );
  }

  void _abrirRegistroCadena(BuildContext context) {
    if (!_cadernetaViewModel.usuarioEstaAutenticado) {
      AppNav.toLogin(context);
      return;
    }
    final despachanteSnack = capturarDespachanteSnackBarSeguro(
      context,
      recuoExtraInferior: _recuoDockInferior,
    );
    exibirModalRegistroCadena(
      context,
      construtorViewModel: _cadernetaViewModel.criarViewModelRegistro,
      onSalvo: (cadenaSalva) {
        final mensagem = cadenaSalva.isCadena
            ? t.caderneta.cadenaSalvaToast
            : t.caderneta.tentativaSalvaToast;
        despachanteSnack.exibir(
          texto: mensagem,
          duracao: _viewModel.possuiUid
              ? const Duration(seconds: 4)
              : const Duration(seconds: 2),
          rotuloAcao: _viewModel.possuiUid
              ? t.compartilhamento.acaoToastCaderneta
              : null,
          aoAcionar: _viewModel.possuiUid
              ? () {
                  if (mounted) {
                    _abrirCompartilhamentoEscalada(this.context);
                  }
                }
              : null,
        );
      },
    );
  }

  void _abrirConfirmacaoAlerta(
    BuildContext context,
    AlertaSegurancaVia alerta,
  ) {
    final despachanteSnack = capturarDespachanteSnackBarSeguro(
      context,
      recuoExtraInferior: _recuoDockInferior,
    );

    exibirModalConfirmacaoAlertaVia(
      context,
      alerta: alerta,
      estadoUsuario: _viewModel.estadoInteracaoDoAlerta(alerta),
      aoResponder: (aindaEstaLa) async {
        if (aindaEstaLa) {
          await _viewModel.confirmarAlerta(alerta.uid, aindaEstaLa: true);
          return;
        }

        _viewModel.iniciarResolucaoAlertaComDesfazer(alerta.uid);
        despachanteSnack.exibir(
          texto: t.alerta.resolvidoToast,
          duracao: const Duration(seconds: 4),
          rotuloAcao: t.comum.desfazer,
          aoAcionar: () => _viewModel.desfazerResolucaoAlerta(alerta.uid),
        );
      },
      aoSolicitarEdicao: () {
        if (!mounted) return;
        exibirModalReportarAlertaVia(
          context,
          alertaInicial: alerta,
          aoReportar: (novaCategoria, detalhe) async {
            final ok = await _viewModel.editarAlerta(
              alerta.uid,
              novaCategoria,
              detalhe: detalhe,
            );
            despachanteSnack.exibir(
              texto: ok
                  ? t.alerta.atualizadoToast
                  : t.alerta.falhaAtualizarToast,
              duracao: const Duration(seconds: 2),
            );
          },
        );
      },
      aoSolicitarExclusao: () async {
        if (!mounted) return;
        final confirmado = await exibirDialogoConfirmarExclusaoInteracao(
          context,
          ehAlerta: true,
        );
        if (confirmado == true) {
          final ok = await _viewModel.excluirAlerta(alerta.uid);
          if (ok) {
            despachanteSnack.exibir(
              texto: t.alerta.excluidoToast,
              duracao: const Duration(seconds: 2),
            );
          }
        }
      },
      aoSolicitarLogin: () => AppNav.toLogin(context),
    );
  }

  void _abrirEdicaoComentario(
    BuildContext context,
    NotaComunidadeApresentacao nota,
  ) {
    final despachanteSnack = capturarDespachanteSnackBarSeguro(
      context,
      recuoExtraInferior: _recuoDockInferior,
    );
    exibirModalEditarComentarioVia(
      context,
      textoInicial: nota.texto,
      aoSalvar: (novoTexto) async {
        final ok = await _viewModel.editarComentario(nota.uid, novoTexto);
        if (ok) {
          despachanteSnack.exibir(
            texto: t.via.comentarioAtualizadoToast,
            duracao: const Duration(seconds: 2),
          );
        }
      },
    );
  }

  Future<void> _confirmarExclusaoComentario(
    BuildContext context,
    NotaComunidadeApresentacao nota,
  ) async {
    final despachanteSnack = capturarDespachanteSnackBarSeguro(
      context,
      recuoExtraInferior: _recuoDockInferior,
    );
    final confirmado = await exibirDialogoConfirmarExclusaoInteracao(
      context,
      ehAlerta: false,
    );
    if (confirmado == true) {
      final ok = await _viewModel.excluirComentario(nota.uid);
      if (ok) {
        despachanteSnack.exibir(
          texto: t.via.comentarioExcluidoToast,
          duracao: const Duration(seconds: 2),
        );
      }
    }
  }

  void _abrirCroquiInterativo(
    BuildContext context,
    EstadoCroquiVia estadoCroqui,
  ) {
    _viewModel.registrarVisualizacaoCroqui(
      cragId: widget.cragId,
      nomeSetor: widget.setor?.nome,
    );
    if (widget.fromMapaPage) {
      AppNav.back(context);
      return;
    }
    AppNav.toMapas(
      context,
      cragId: widget.cragId,
      mapas: estadoCroqui.itensNavegacaoCroqui,
    );
  }

  Future<void> _copiarPix(BuildContext context) async {
    final despachanteSnack = capturarDespachanteSnackBarSeguro(
      context,
      recuoExtraInferior: _recuoDockInferior,
    );
    final copiou = await _viewModel.copiarChavePix();
    if (copiou) {
      despachanteSnack.exibir(
        texto: t.via.pixManutencaoCopiadoToast,
        duracao: const Duration(seconds: 2),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cores = context.colors;

    return ListenableBuilder(
      listenable: Listenable.merge([
        _viewModel,
        _cadernetaViewModel,
        ControladorIdiomaApp.instancia.notificadorIdioma,
      ]),
      builder: (context, _) {
        final estadoCroqui = _viewModel.resolverEstadoCroqui(
          pico: widget.pico,
          setor: widget.setor,
          grupo: widget.grupo,
          resolvedorExterno: PageListenableBuilder.resolverOf(context),
        );
        final resumoAscensao = _cadernetaViewModel.resumoAscensao;
        final citacaoNotas = _cadernetaViewModel.citacaoNotasPrivadas;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: cores.caveShadow,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: cores.graniteEdge),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          CabecalhoIdentidadeVia(
                            nomeEscalada: _viewModel.nomeEscalada,
                            modalidade: _viewModel.modalidade,
                            ehDestaque: _viewModel.ehDestaque,
                            cragId: widget.cragId,
                            escalada: widget.escalada,
                            setor: widget.setor,
                            grupo: widget.grupo,
                          ),
                          if (resumoAscensao != null) ...[
                            const SizedBox(height: 12),
                            CartaoResumoAscensaoVia(
                              resumoAscensao: resumoAscensao,
                              citacaoNotas: citacaoNotas,
                              isCadena: _cadernetaViewModel.isCadena,
                              possuiUidCompartilhavel: _viewModel.possuiUid,
                              aoEditarRegistro: () =>
                                  _abrirRegistroCadena(context),
                              aoCompartilharSelo: () =>
                                  _abrirCompartilhamentoEscalada(
                                    context,
                                    estadoCroqui: estadoCroqui,
                                  ),
                              aoAbrirCaderneta: () =>
                                  AppNav.toCaderneta(context),
                            ),
                          ],
                          if (estadoCroqui.possuiCroqui ||
                              _viewModel.exibirCartaoGrau ||
                              _viewModel.alertasAtivos.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            AreaHeroiTopoGrauVia(
                              estadoCroqui: estadoCroqui,
                              cragId: widget.cragId,
                              nomeEscalada: _viewModel.nomeEscalada,
                              setor: widget.setor,
                              grupo: widget.grupo,
                              aoAbrirCroquiInterativo: () =>
                                  _abrirCroquiInterativo(context, estadoCroqui),
                              exibirCartaoGrau: _viewModel.exibirCartaoGrau,
                              rotuloGrauOficial: _viewModel.rotuloGrauOficial,
                              grauOficial: _viewModel.grauOficialExibicao,
                              complementoGrauOficial:
                                  _viewModel.complementoGrauOficial,
                              atributoProtecoes: _viewModel.atributoProtecoes,
                              apresentacaoConsenso:
                                  _viewModel.apresentacaoConsenso,
                              alertasAtivos: _viewModel.alertasAtivos,
                              aoTocarAlerta: (alerta) =>
                                  _abrirConfirmacaoAlerta(context, alerta),
                            ),
                          ],
                          if (_viewModel
                                  .atributosTecnicosComplementares
                                  .isNotEmpty ||
                              _viewModel.tipoAncoragem != null) ...[
                            const SizedBox(height: 12),
                            GradeAtributosTecnicosVia(
                              atributos:
                                  _viewModel.atributosTecnicosComplementares,
                              tipoAncoragem: _viewModel.tipoAncoragem,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    if (_viewModel.statusTransparenciaTraducao !=
                        StatusTransparenciaTraducao.nenhum) ...[
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: SeloTransparenciaTraducao(
                          status: _viewModel.statusTransparenciaTraducao,
                          siglaIdiomaOriginal:
                              _viewModel.siglaIdiomaOriginalCroqui,
                          aoAlternarOriginal:
                              _viewModel.alternarExibirOriginalTraducao,
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    SecaoTextosETecnicasVia(
                      cragId: widget.cragId,
                      secoes: _viewModel.secoesTexto,
                    ),
                    SecaoEnfiadasVia(enfiadas: _viewModel.enfiadas),
                    SecaoBetasMidiaVia(
                      midias: _viewModel.midiasBeta,
                      aoAbrirMidia: _viewModel.abrirMidiaBeta,
                    ),
                    SecaoNotasComunidadeVia(
                      notas: _viewModel.notasComunidadeApresentacao,
                      aoEditarNota: (nota) =>
                          _abrirEdicaoComentario(context, nota),
                      aoExcluirNota: (nota) =>
                          _confirmarExclusaoComentario(context, nota),
                    ),
                    SecaoHistoricoEPixVia(
                      conquistadoresTexto: _viewModel.conquistadoresTexto,
                      dataAbertura: _viewModel.dataAbertura,
                      dataManutencao: _viewModel.dataManutencao,
                      chavePixManutencao: _viewModel.chavePixManutencao,
                      aoCopiarPix: () => _copiarPix(context),
                    ),
                  ],
                ),
              ),
            ),
            BarraInferiorAcoesVia(
              possuiCadena: _cadernetaViewModel.isCadena,
              rotuloBotaoCaderneta: _cadernetaViewModel.rotuloBotao,
              aoRegistrarCadena: () => _abrirRegistroCadena(context),
            ),
          ],
        );
      },
    );
  }
}
