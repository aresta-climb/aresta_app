// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:flutter/material.dart';
import '../data/modelos/cadena.dart';
import '../data/modelos/filtro_caderneta.dart';
import '../data/modelos/interacao_via.dart';
import '../i18n/generated/strings.g.dart';
import '../idioma/controlador_idioma_app.dart';
import '../navigation/funcoes_navegacao.dart';
import '../navigation/localizador_destino_uid.dart';
import '../view/function_library/biblioteca_funcoes_comuns.dart';
import '../view/function_library/funcoes_caderneta.dart';
import '../view/view_models/perfil_view_model.dart';
import '../widgets/bottom_sheets/modal_croqui_sem_conexao.dart';
import '../widgets/caderneta/barra_filtros_busca_caderneta.dart';
import '../widgets/caderneta/card_estatistica.dart';
import '../widgets/caderneta/grafico_piramide_graus.dart';
import '../widgets/caderneta/modal_registro_cadena.dart';
import '../widgets/caderneta/secao_meus_alertas_caderneta.dart';
import '../widgets/via/modais_edicao_interacao_via.dart';
import '../widgets/via/snackbar_flutuante_seguro.dart';

/// Página dedicada à exibição da Caderneta Esportiva pessoal do atleta (Dumb UI).
///
/// Apresenta o painel de resumo estatístico, o gráfico da pirâmide de graduação,
/// a seção de acesso rápido aos alertas criados/confirmados pelo usuário e o histórico
/// cronológico detalhado de ascensões, delegando todo o estado ao [PerfilViewModel].
class CadernetaPage extends StatefulWidget {
  /// ViewModel injetado externamente (cujo ciclo de vida pertence ao chamador).
  final PerfilViewModel? viewModel;

  /// Fábrica opcional para criação tardia do ViewModel em [State.initState],
  /// cujo ciclo de vida passa a ser gerenciado e descartado por esta página.
  final PerfilViewModel Function()? construtorViewModel;

  const CadernetaPage({
    super.key,
    this.viewModel,
    this.construtorViewModel,
  });

  @override
  State<CadernetaPage> createState() => _CadernetaPageState();
}

class _CadernetaPageState extends State<CadernetaPage> {
  late final PerfilViewModel _viewModel;
  bool _gerenciaCicloVida = false;
  bool _abrindoVia = false;

  @override
  void initState() {
    super.initState();
    if (widget.viewModel != null) {
      _viewModel = widget.viewModel!;
    } else {
      _viewModel =
          widget.construtorViewModel?.call() ??
          PerfilViewModel.comCatalogo();
      _gerenciaCicloVida = true;
    }
  }

  @override
  void dispose() {
    if (_gerenciaCicloVida) {
      _viewModel.dispose();
    }
    super.dispose();
  }

  Future<void> _aoSolicitarExclusao(Cadena cadena) async {
    if (_viewModel.possuiCallbackExcluir) {
      _viewModel.solicitarExclusaoCadena(cadena);
      return;
    }
    final confirmado = await exibirDialogoConfirmarExclusao(context);
    if (confirmado == true) {
      await _viewModel.excluirCadena(cadena.id);
    }
  }

  void _aoSolicitarEdicao(Cadena cadena) {
    if (_viewModel.possuiCallbackEditar) {
      _viewModel.editarCadena(cadena);
      return;
    }
    final despachanteSnack = capturarDespachanteSnackBarSeguro(context);
    exibirModalRegistroCadena(
      context,
      construtorViewModel: () => _viewModel.criarViewModelEdicao(cadena),
      onSalvo: (_) {
        despachanteSnack.exibir(
          texto: t.caderneta.ascensaoAtualizadaToast,
          duracao: const Duration(seconds: 2),
        );
      },
    );
  }

  Future<void> _navegarParaEscaladaUid(String escaladaUid) async {
    if (_abrindoVia) return;
    _abrindoVia = true;
    final despachanteSnack = capturarDespachanteSnackBarSeguro(context);
    late final ResultadoBuscaDestinoUid diagnostico;
    try {
      diagnostico = await AppNav.toViaPorUid(context, escaladaUid);
    } finally {
      _abrindoVia = false;
    }
    if (!mounted || diagnostico.encontrado) return;

    final itemSemConexao = diagnostico.itemSemConexao;
    if (itemSemConexao != null) {
      await ModalCroquiSemConexao.mostrar(
        context: context,
        item: itemSemConexao,
        aoTentarNovamente: () async {
          final retentativa = await AppNav.toViaPorUid(context, escaladaUid);
          return retentativa.encontrado;
        },
      );
      return;
    }

    despachanteSnack.exibir(
      texto: diagnostico.semConexaoSemItemLocal
          ? t.comum.semConexao
          : t.caderneta.viaIndisponivelOffline,
    );
  }

  void _aoTocarVia(Cadena cadena) {
    if (_viewModel.possuiCallbackTocarVia) {
      _viewModel.tocarVia(cadena);
      return;
    }
    unawaited(_navegarParaEscaladaUid(cadena.escaladaUid));
  }

  void _aoResolverMeuAlerta(AlertaContribuidoCaderneta item) {
    final uidAlerta = item.alerta.uid;
    _viewModel.iniciarResolucaoMeuAlertaComDesfazer(item.alerta);
    exibirSnackBarFlutuanteSeguro(
      context,
      texto: t.alerta.resolvidoToast,
      duracao: const Duration(seconds: 4),
      rotuloAcao: t.comum.desfazer,
      aoAcionar: () => _viewModel.desfazerResolucaoMeuAlerta(uidAlerta),
    );
  }

  void _aoEditarMeuAlerta(AlertaContribuidoCaderneta item) {
    final despachanteSnack = capturarDespachanteSnackBarSeguro(context);
    exibirModalFormularioAlertaVia(
      context,
      alertaInicial: item.alerta,
      aoSubmeter: (novaCategoria, detalhe) async {
        final ok = await _viewModel.editarMeuAlerta(
          item.alerta,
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
  }

  Future<void> _aoExcluirMeuAlerta(AlertaContribuidoCaderneta item) async {
    final despachanteSnack = capturarDespachanteSnackBarSeguro(context);
    final confirmado = await exibirDialogoConfirmarExclusaoInteracao(
      context,
      ehAlerta: true,
    );
    if (confirmado == true) {
      final ok = await _viewModel.excluirMeuAlerta(item.alerta);
      if (ok) {
        despachanteSnack.exibir(
          texto: t.alerta.excluidoToast,
          duracao: const Duration(seconds: 2),
        );
      }
    }
  }

  Future<void> _aoSolicitarExportacaoCsv() async {
    final despachanteSnack = capturarDespachanteSnackBarSeguro(context);
    if (_viewModel.totalCadenasBruto == 0) {
      despachanteSnack.exibir(texto: t.caderneta.exportarCsvVaziaToast);
      return;
    }

    var escopo = EscopoExportacaoCsvCaderneta.todaCaderneta;
    if (_viewModel.possuiFiltroAtivo) {
      final escolhido = await exibirDialogoEscopoExportacaoCsv(
        context,
        totalFiltrado: _viewModel.historicoCadenas.length,
        totalBruto: _viewModel.totalCadenasBruto,
      );
      if (escolhido == null || !mounted) return;
      escopo = escolhido;
    }

    final status = await _viewModel.exportarCsvCaderneta(escopo: escopo);
    if (status == StatusExportacaoCsvCaderneta.cadernetaVazia) {
      despachanteSnack.exibir(texto: t.caderneta.exportarCsvVaziaToast);
    } else if (status == StatusExportacaoCsvCaderneta.falha) {
      despachanteSnack.exibir(texto: t.caderneta.exportarCsvFalhaToast);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: buildCommonAppBar(
            context,
            context.textos.caderneta.tituloPagina,
            onBack: () => AppNav.back(context),
            actions: [
              IconButton(
                key: const Key('btn_exportar_csv_caderneta'),
                tooltip: context.textos.caderneta.exportarCsvTooltip,
                icon: const Icon(Icons.download_outlined),
                onPressed: _aoSolicitarExportacaoCsv,
              ),
            ],
          ),
          body: SafeArea(
            bottom: true,
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PainelResumoEstatisticasCaderneta(
                    estatisticas: _viewModel.estatisticas,
                  ),
                  const SizedBox(height: 20),
                  GraficoPiramideGraus(
                    piramide: _viewModel.piramideAtiva,
                    modoVias: _viewModel.modoVias,
                    onAlternarModo: _viewModel.alternarModoModalidade,
                  ),
                  const SizedBox(height: 20),
                  BarraFiltrosBuscaCaderneta(
                    filtro: _viewModel.filtro,
                    picosDisponiveis: _viewModel.picosDisponiveisFiltro,
                    anosDisponiveis: _viewModel.anosDisponiveisFiltro,
                    textoBannerFiltroAtivo: _viewModel.textoBannerFiltroAtivo,
                    aoAlterarBusca: _viewModel.definirTermoBusca,
                    aoAlternarPico: _viewModel.alternarPicoFiltro,
                    aoAlternarEstilo: _viewModel.alternarEstiloFiltro,
                    aoAlternarModalidade: _viewModel.alternarModalidadeFiltro,
                    aoAlternarAno: _viewModel.alternarAnoFiltro,
                    aoLimparFiltros: _viewModel.limparFiltros,
                  ),
                  const SizedBox(height: 24),
                  SecaoMeusAlertasCaderneta(
                    tituloSecao: _viewModel.tituloSecaoMeusAlertas,
                    alertas: _viewModel.meusAlertas,
                    obterNomeVia: _viewModel.obterNomeEscalada,
                    obterGrauVia: _viewModel.obterGrauEscalada,
                    formatarData: _viewModel.formatarDataAscensao,
                    aoTocarVia: _navegarParaEscaladaUid,
                    aoResolverAlerta: _aoResolverMeuAlerta,
                    aoEditarAlerta: _aoEditarMeuAlerta,
                    aoExcluirAlerta: _aoExcluirMeuAlerta,
                  ),
                  SecaoHistoricoCadenas(
                    tituloSecao: _viewModel.tituloSecaoHistorico,
                    historico: _viewModel.historicoCadenas,
                    obterNomeVia: _viewModel.obterNomeEscalada,
                    obterGrauVia: _viewModel.obterGrauEscalada,
                    formatarSubtitulo: _viewModel.formatarSubtituloAscensao,
                    formatarCitacaoNotas: _viewModel.formatarCitacaoNotas,
                    onExcluirCadena: _aoSolicitarExclusao,
                    onEditarCadena: _aoSolicitarEdicao,
                    onTocarVia: _aoTocarVia,
                    possuiFiltroAtivo: _viewModel.possuiFiltroAtivo,
                    onLimparFiltros: _viewModel.limparFiltros,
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
