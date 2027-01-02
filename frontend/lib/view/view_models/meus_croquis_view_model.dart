// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../aresta_api/proto/generated/croqui.pb.dart';
import '../../data/modelos/ordenacao_meus_croquis.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../services/firebase/registro_primeira_visita.dart';
import '../../services/http/sync_service.dart';
import '../../services/repositorio_dataset.dart';
import '../../utils/formatador_tamanho.dart';
import 'card_croqui_view_model.dart';
import 'orquestrador_sincronizacao_abertura_view_model.dart';

/// Desfecho consolidado de uma limpeza em lote para apresentação na View (PMA-0063).
class ResultadoLimpezaLoteViewModel {
  /// Resultado detalhado do repositório com IDs excluídos, ignorados e com falha.
  final ResultadoExclusaoLoteCroquis resultado;

  /// Total real de bytes efetivamente liberados (apenas dos itens cujo diretório foi removido).
  final int? bytesEfetivamenteLiberados;

  /// Representação localizada de [bytesEfetivamenteLiberados] (`KB`, `MB` ou `GB`), ou `null` quando desconhecido.
  final String? bytesEfetivamenteLiberadosFormatado;

  /// Cria o desfecho imutável da operação de exclusão múltipla.
  const ResultadoLimpezaLoteViewModel({
    required this.resultado,
    required this.bytesEfetivamenteLiberados,
    required this.bytesEfetivamenteLiberadosFormatado,
  });

  /// Quantidade de guias efetivamente removidos na operação.
  int get quantidadeExcluida => resultado.idsExcluidos.length;

  /// Quantidade de guias que falharam por erro real de sistema de arquivos.
  int get quantidadeFalhas => resultado.idsComFalha.length;
}

/// Modelo de apresentação puro para a tela `MeusCroquisPage` (MVVM / PMA-0063).
///
/// Observa as atualizações do [DatasetRepository], [ControladorIdiomaApp] e
/// [SyncService.downloadingCrags], expondo espaço ocupado (`O(1)` no 1º quadro +
/// traduções locais assíncronas), ordenação em memória e modo de seleção múltipla
/// com bloqueio reativo de downloads em voo e exclusão em lote coalescida.
class MeusCroquisViewModel extends ChangeNotifier {
  /// Repositório de dados locais e catálogo de croquis.
  final DatasetRepository datasetRepo;

  /// Serviço de sincronização e download de dados.
  final SyncService syncService;

  /// Origem analítica de entrada na lista (`'perfil_meus_croquis'`, `'login_offline'`,
  /// `'home_salvos_offline'` ou `'meus_croquis'`).
  final String origemAbertura;

  OrdenacaoMeusCroquis _ordenacaoAtual = OrdenacaoMeusCroquis.recentes;
  bool _modoSelecaoAtivo = false;
  bool _excluindoEmLote = false;
  bool _descartado = false;
  int _geracaoMedicao = 0;
  final Set<String> _idsSelecionados = <String>{};
  Map<String, int?> _tamanhosMedidosPorId = const <String, int?>{};
  Set<String> _idsBaixandoAnteriores = const <String>{};

  /// Cria uma instância de [MeusCroquisViewModel].
  MeusCroquisViewModel({
    required this.datasetRepo,
    required this.syncService,
    this.origemAbertura = 'meus_croquis',
  }) {
    _idsBaixandoAnteriores = syncService.downloadingCrags.value.keys.toSet();
    datasetRepo.activeDataset.addListener(_aoAtualizarDataset);
    ControladorIdiomaApp.instancia.notificadorIdioma.addListener(
      _aoAtualizarIdioma,
    );
    syncService.downloadingCrags.addListener(_aoAtualizarDownloadsEmVoo);
    unawaited(_atualizarMedicaoArmazenamento());
  }

  void _aoAtualizarIdioma() {
    notifyListeners();
  }

  void _aoAtualizarDataset() {
    final cardsBase = projetarCroquisSalvosOffline(
      datasetRepo.activeDataset.value,
    );
    final idsAtuais = <String>{for (final c in cardsBase) c.id};
    _idsSelecionados.removeWhere(
      (id) => !idsAtuais.contains(id) || estaBaixando(id),
    );
    if (idsAtuais.isEmpty) {
      _modoSelecaoAtivo = false;
    }
    _tamanhosMedidosPorId = <String, int?>{
      for (final e in _tamanhosMedidosPorId.entries)
        if (idsAtuais.contains(e.key)) e.key: e.value,
    };
    notifyListeners();
    unawaited(_atualizarMedicaoArmazenamento());
  }

  void _aoAtualizarDownloadsEmVoo() {
    final novosIdsBaixando = syncService.downloadingCrags.value.keys.toSet();
    final tamanhoSelecaoAntes = _idsSelecionados.length;
    _idsSelecionados.removeWhere(novosIdsBaixando.contains);
    final desmarcouItem = _idsSelecionados.length != tamanhoSelecaoAntes;
    if (!setEquals(novosIdsBaixando, _idsBaixandoAnteriores) || desmarcouItem) {
      _idsBaixandoAnteriores = novosIdsBaixando;
      notifyListeners();
    }
  }

  Future<void> _atualizarMedicaoArmazenamento() async {
    final geracao = ++_geracaoMedicao;
    final medido = await datasetRepo.obterTamanhoBytesCroquisSalvos();
    if (_descartado || geracao != _geracaoMedicao) return;
    if (!mapEquals(medido, _tamanhosMedidosPorId)) {
      _tamanhosMedidosPorId = Map<String, int?>.unmodifiable(medido);
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _descartado = true;
    syncService.downloadingCrags.removeListener(_aoAtualizarDownloadsEmVoo);
    ControladorIdiomaApp.instancia.notificadorIdioma.removeListener(
      _aoAtualizarIdioma,
    );
    datasetRepo.activeDataset.removeListener(_aoAtualizarDataset);
    super.dispose();
  }

  List<CardCroquiViewModel> _projetarCardsComTamanho() {
    final base = projetarCroquisSalvosOffline(datasetRepo.activeDataset.value);
    if (base.isEmpty) return const <CardCroquiViewModel>[];
    return base
        .map(
          (card) => _tamanhosMedidosPorId.containsKey(card.id)
              ? card.comTamanhoBytes(_tamanhosMedidosPorId[card.id])
              : card,
        )
        .toList(growable: false);
  }

  /// Modo de ordenação atualmente selecionado.
  OrdenacaoMeusCroquis get ordenacaoAtual => _ordenacaoAtual;

  /// Retorna a lista de croquis salvos offline enriquecidos com tamanho e ordenados conforme [ordenacaoAtual].
  List<CardCroquiViewModel> get croquisSalvos =>
      ordenarItensMeusCroquis<CardCroquiViewModel>(
        itens: _projetarCardsComTamanho(),
        ordenacao: _ordenacaoAtual,
        obterId: (c) => c.id,
        obterTitulo: (c) => c.titulo,
        obterTamanhoBytes: (c) => c.tamanhoBytes,
      );

  /// Quantidade total de croquis salvos offline.
  int get totalCroquisSalvos => _projetarCardsComTamanho().length;

  /// Indica se não há nenhum croqui salvo offline.
  bool get estaVazio => totalCroquisSalvos == 0;

  /// Soma total em bytes ocupados pelos croquis salvos com tamanho positivo conhecido, ou `null` quando desconhecido.
  int? get totalBytesOcupados {
    var soma = 0;
    for (final card in _projetarCardsComTamanho()) {
      final bytes = card.tamanhoBytes;
      if (bytes != null && bytes > 0) {
        soma += bytes;
      }
    }
    return soma > 0 ? soma : null;
  }

  /// Espaço total ocupado formatado no idioma ativo (`KB`, `MB` ou `GB`), ou `null` quando desconhecido.
  String? get totalBytesOcupadosFormatado =>
      FormatadorTamanho.formatarBytesArmazenamento(
        totalBytesOcupados,
        separadorDecimal: separadorDecimalArmazenamentoAtual(),
      );

  /// Indica se [cragId] está com download manual ou commit de atualização em andamento.
  bool estaBaixando(String cragId) =>
      syncService.downloadingCrags.value.containsKey(cragId);

  /// Conjunto imutável de identificadores atualmente em transferência ou atualização.
  Set<String> get idsEmDownload =>
      Set<String>.unmodifiable(syncService.downloadingCrags.value.keys);

  /// Indica se o modo de seleção múltipla está ativo.
  bool get modoSelecaoAtivo => _modoSelecaoAtivo;

  /// Indica se uma exclusão em lote está em andamento.
  bool get excluindoEmLote => _excluindoEmLote;

  /// Conjunto imutável dos identificadores selecionados para exclusão em lote.
  Set<String> get idsSelecionados =>
      Set<String>.unmodifiable(_idsSelecionados);

  /// Quantidade atual de croquis selecionados.
  int get quantidadeSelecionada => _idsSelecionados.length;

  /// Croquis salvos elegíveis para seleção (exclui aqueles em download/atualização ativa).
  List<CardCroquiViewModel> get croquisElegiveisSelecao => _projetarCardsComTamanho()
      .where((c) => !estaBaixando(c.id))
      .toList(growable: false);

  /// Indica se todos os croquis elegíveis estão atualmente marcados.
  bool get todosElegiveisSelecionados {
    final elegiveis = croquisElegiveisSelecao;
    return elegiveis.isNotEmpty &&
        elegiveis.every((c) => _idsSelecionados.contains(c.id));
  }

  /// Soma em bytes que serão liberados ao excluir [idsSelecionados], ou `null` quando nenhum item selecionado tem tamanho conhecido.
  int? get bytesSelecionadosParaLiberar {
    var soma = 0;
    for (final card in _projetarCardsComTamanho()) {
      final bytes = card.tamanhoBytes;
      if (_idsSelecionados.contains(card.id) && bytes != null && bytes > 0) {
        soma += bytes;
      }
    }
    return soma > 0 ? soma : null;
  }

  /// Soma formatada de [bytesSelecionadosParaLiberar] no idioma ativo, ou `null` quando desconhecido.
  String? get bytesSelecionadosFormatado =>
      FormatadorTamanho.formatarBytesArmazenamento(
        bytesSelecionadosParaLiberar,
        separadorDecimal: separadorDecimalArmazenamentoAtual(),
      );

  /// Altera o modo de ordenação em memória sem I/O de disco.
  void definirOrdenacao(OrdenacaoMeusCroquis novaOrdenacao) {
    if (_ordenacaoAtual == novaOrdenacao) return;
    _ordenacaoAtual = novaOrdenacao;
    notifyListeners();
  }

  /// Ativa o modo de seleção múltipla, opcionalmente pré-marcando [idInicial] se elegível.
  void entrarModoSelecao({String? idInicial}) {
    final atuais = _projetarCardsComTamanho();
    if (atuais.isEmpty) return;
    if (idInicial != null && estaBaixando(idInicial)) return;
    _modoSelecaoAtivo = true;
    if (idInicial != null && atuais.any((c) => c.id == idInicial)) {
      _idsSelecionados.add(idInicial);
    }
    notifyListeners();
  }

  /// Encerra o modo de seleção múltipla e limpa as marcações se estiver ativo, retornando `true` caso tenha interceptado.
  bool cancelarModoSelecaoSeAtivo() {
    if (!_modoSelecaoAtivo) return false;
    _idsSelecionados.clear();
    _modoSelecaoAtivo = false;
    notifyListeners();
    return true;
  }

  /// Marca ou desmarca [cragId] dentro do modo de seleção quando elegível.
  void alternarSelecaoCroqui(String cragId) {
    if (!_modoSelecaoAtivo || estaBaixando(cragId)) return;
    if (!_projetarCardsComTamanho().any((c) => c.id == cragId)) return;
    if (!_idsSelecionados.remove(cragId)) {
      _idsSelecionados.add(cragId);
    }
    notifyListeners();
  }

  /// Marca todos os croquis elegíveis ou desmarca todos caso já estejam todos marcados.
  void alternarSelecionarTodosElegiveis() {
    if (!_modoSelecaoAtivo) return;
    final elegiveis = croquisElegiveisSelecao;
    if (elegiveis.isEmpty) return;
    if (todosElegiveisSelecionados) {
      _idsSelecionados.clear();
    } else {
      _idsSelecionados
        ..clear()
        ..addAll(elegiveis.map((c) => c.id));
    }
    notifyListeners();
  }

  /// Executa a sincronização manual dos croquis salvos retornando o resultado tipado para a View.
  Future<ResultadoSincronizacaoManual> sincronizarManual({
    VoidCallback? aoIniciarVerificacao,
  }) => executarSincronizacaoManualDominio(
    datasetRepo,
    syncService,
    aoIniciarVerificacao: aoIniciarVerificacao,
  );

  /// Carrega o croqui salvo offline e retorna [ResultadoAberturaCroqui] para a View navegar ou exibir erro.
  Future<ResultadoAberturaCroqui> abrirCroqui(
    String cragId, {
    Croqui? croquiPrecarregado,
    RegistroPrimeiraVisita? registroPrimeiraVisita,
  }) => resolverAberturaCroquiDominio(
    datasetRepo,
    cragId,
    origem: origemAbertura,
    croquiPrecarregado: croquiPrecarregado,
    registroPrimeiraVisita: registroPrimeiraVisita,
    detalheModoAcessoForcado: 'offline',
  );

  /// Remove o croqui [cragId] do armazenamento local quando não está em download ativo.
  Future<bool> excluirCroqui(String cragId) async {
    if (estaBaixando(cragId)) return false;
    return datasetRepo.deleteCrag(
      cragId,
      downloadsEmAndamento: idsEmDownload,
    );
  }

  /// Remove em lote todos os croquis marcados em [idsSelecionados] com notificação única coalescida.
  Future<ResultadoLimpezaLoteViewModel> excluirSelecionados() async {
    final alvos = Set<String>.of(_idsSelecionados);
    if (alvos.isEmpty || _excluindoEmLote) {
      return const ResultadoLimpezaLoteViewModel(
        resultado: ResultadoExclusaoLoteCroquis(
          idsExcluidos: <String>{},
          idsIgnoradosEmDownload: <String>{},
          idsComFalha: <String>{},
        ),
        bytesEfetivamenteLiberados: null,
        bytesEfetivamenteLiberadosFormatado: null,
      );
    }

    final tamanhosAntesPorId = <String, int?>{
      for (final card in _projetarCardsComTamanho()) card.id: card.tamanhoBytes,
    };

    _excluindoEmLote = true;
    notifyListeners();
    try {
      final resultado = await datasetRepo.excluirCroquisEmLote(
        alvos,
        downloadsEmAndamento: idsEmDownload,
      );
      _idsSelecionados.clear();
      _modoSelecaoAtivo = false;

      var bytesLiberados = 0;
      for (final idExcluido in resultado.idsExcluidos) {
        final bytes = tamanhosAntesPorId[idExcluido];
        if (bytes != null && bytes > 0) {
          bytesLiberados += bytes;
        }
      }
      final bytesPositivos = bytesLiberados > 0 ? bytesLiberados : null;
      return ResultadoLimpezaLoteViewModel(
        resultado: resultado,
        bytesEfetivamenteLiberados: bytesPositivos,
        bytesEfetivamenteLiberadosFormatado:
            FormatadorTamanho.formatarBytesArmazenamento(
              bytesPositivos,
              separadorDecimal: separadorDecimalArmazenamentoAtual(),
            ),
      );
    } finally {
      _excluindoEmLote = false;
      notifyListeners();
    }
  }
}
