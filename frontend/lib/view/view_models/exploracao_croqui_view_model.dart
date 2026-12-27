// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../aresta_api/proto/generated/croqui.pb.dart';
import '../../data/modelos/dados_cartao_compartilhamento.dart';
import '../../data/modelos/traducao_croqui.dart';
import '../../services/compartilhamento/construtor_cartao_compartilhamento.dart';
import '../../services/firebase/telemetria.dart';
import '../../services/gerenciador_filtros_croqui.dart';
import '../../services/repositorio_dataset.dart';
import '../../utils/filtro_grau_escalada.dart';

/// Modelo de apresentação (MVVM) compartilhado pelas telas de exploração interna de um croqui
/// (`SetoresPage`, `GrupoPage` e `SetorPage`).
///
/// Centraliza a sincronização reativa com [GerenciadorFiltrosCroqui], o carregamento sob demanda
/// de traduções em [DatasetRepository.gerenciadorTraducao], a montagem de cartões editoriais de
/// compartilhamento e a observabilidade analítica/erros sem expor `services/` à camada Dumb UI.
class ExploracaoCroquiViewModel extends ChangeNotifier {
  final GerenciadorFiltrosCroqui _gerenciadorFiltros;
  String _cragId;
  Croqui? _croqui;
  late EstadoFiltrosUnificado _estadoFiltros;
  bool _descartado = false;

  /// Cria uma instância de [ExploracaoCroquiViewModel] sincronizada com o croqui [cragId].
  ExploracaoCroquiViewModel({
    required String cragId,
    Croqui? croqui,
    GerenciadorFiltrosCroqui? gerenciadorFiltros,
  }) : _cragId = cragId,
       _croqui = croqui,
       _gerenciadorFiltros =
           gerenciadorFiltros ?? GerenciadorFiltrosCroqui.instance {
    _estadoFiltros = _gerenciadorFiltros.obterFiltros(_cragId);
    _gerenciadorFiltros.addListener(_aoAlterarFiltrosGlobais);
    garantirTraducaoCarregada();
  }

  /// Identificador ativo do croqui explorado.
  String get cragId => _cragId;

  /// Estado unificado atual de filtragem e ordenação do croqui.
  EstadoFiltrosUnificado get estadoFiltros => _estadoFiltros;

  /// Notificador reativo de tradução do croqui ativo, quando o repositório está inicializado.
  ValueListenable<EstadoTraducaoCroqui>? get notificadorTraducao =>
      DatasetRepository.instance?.gerenciadorTraducao.obterNotificador(
        _cragId,
        croqui: _croqui,
      );

  /// Ação opcional para alternar entre o texto traduzido e o idioma original do autor do croqui.
  VoidCallback? get alternadorIdiomaOriginal {
    final gerenciador = DatasetRepository.instance?.gerenciadorTraducao;
    if (gerenciador == null) return null;
    return () => gerenciador.alternarExibirOriginal(_cragId);
  }

  /// Garante que o pacote de tradução do croqui atual seja carregado de forma assíncrona.
  void garantirTraducaoCarregada() {
    final croqui = _croqui;
    final gerenciador = DatasetRepository.instance?.gerenciadorTraducao;
    if (croqui != null && gerenciador != null && _cragId.isNotEmpty) {
      unawaited(gerenciador.garantirCarregado(_cragId, croqui));
    }
  }

  /// Sincroniza mudanças de `cragId` ou `croqui` ocorridas em `didUpdateWidget`.
  void atualizarContexto({
    required String novoCragId,
    Croqui? novoCroqui,
  }) {
    final mudouCrag = novoCragId != _cragId;
    final mudouCroqui = novoCroqui != _croqui;
    _cragId = novoCragId;
    _croqui = novoCroqui;
    if (mudouCrag) {
      _estadoFiltros = _gerenciadorFiltros.obterFiltros(_cragId);
      garantirTraducaoCarregada();
      _notificarSeguro();
    } else if (mudouCroqui) {
      garantirTraducaoCarregada();
    }
  }

  /// Persiste um novo [EstadoFiltrosUnificado] no croqui e registra telemetria de ordenação opcional.
  void atualizarFiltros(
    EstadoFiltrosUnificado novo, {
    String? contextoOrdenacao,
  }) {
    if (contextoOrdenacao != null &&
        (novo.tipoOrdenacao != _estadoFiltros.tipoOrdenacao ||
            novo.direcaoCrescente != _estadoFiltros.direcaoCrescente)) {
      final modoStr = novo.tipoOrdenacao == TipoOrdenacaoExploracao.alfabetico
          ? (novo.direcaoCrescente ? 'alphaAsc' : 'alphaDesc')
          : novo.tipoOrdenacao.name;
      TelemetryService.instance.logAlterarOrdenacao(contextoOrdenacao, modoStr);
    }
    _estadoFiltros = novo;
    _gerenciadorFiltros.atualizarFiltros(_cragId, novo);
    _notificarSeguro();
  }

  /// Registra a troca de aba de modalidade no índice de escaladas.
  void registrarTrocaAba({
    required String novaAba,
    required String detalhe,
  }) {
    TelemetryService.instance.logAcaoIndiceEscaladas(
      _cragId,
      'trocar_aba',
      modalidade: novaAba,
      detalhe: detalhe,
    );
  }

  /// Registra o toque em uma escalada da listagem para abertura de seus detalhes.
  void registrarAberturaVia({
    required String nomeSetor,
    required String nomeVia,
    required String origem,
  }) {
    TelemetryService.instance.logAcaoEscalada(
      _cragId,
      nomeSetor,
      nomeVia,
      'abrir_detalhes',
      origem,
    );
  }

  /// Monta os metadados do cartão editorial de compartilhamento para um [Grupo].
  DadosCartaoCompartilhamento construirCompartilhamentoGrupo(Grupo grupo) {
    return ConstrutorCartaoCompartilhamento.deGrupo(
      idCroqui: _cragId,
      grupo: grupo,
      croqui: _croqui,
    );
  }

  /// Monta os metadados do cartão editorial de compartilhamento para um [Setor].
  DadosCartaoCompartilhamento construirCompartilhamentoSetor(
    Setor setor, {
    Grupo? grupoContext,
  }) {
    return ConstrutorCartaoCompartilhamento.deSetor(
      idCroqui: _cragId,
      setor: setor,
      grupoContext: grupoContext,
    );
  }

  void _aoAlterarFiltrosGlobais() {
    final atualizado = _gerenciadorFiltros.obterFiltros(_cragId);
    if (atualizado != _estadoFiltros) {
      _estadoFiltros = atualizado;
      _notificarSeguro();
    }
  }

  void _notificarSeguro() {
    if (!_descartado) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _descartado = true;
    _gerenciadorFiltros.removeListener(_aoAlterarFiltrosGlobais);
    super.dispose();
  }
}
