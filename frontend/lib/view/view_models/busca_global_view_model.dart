// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:fuzzy/fuzzy.dart';
import '../../idioma/controlador_idioma_app.dart';
import '../../navigation/localizador_destino_uid.dart';
import '../../services/firebase/app_logger.dart';
import '../../services/firebase/registro_primeira_visita.dart';
import '../../services/firebase/telemetria.dart';
import '../../services/repositorio_dataset.dart';
import 'coletor_itens_busca_global.dart';

export 'coletor_itens_busca_global.dart'
    show
        ItemResultadoBuscaDominio,
        TipoIconeBuscaGlobal,
        normalizarTextoBuscaGlobal;

/// Modelo de apresentação (MVVM) da Busca Global.
///
/// Orquestra a coleta relacional via [ColetorItensBuscaGlobal], mantém índices `Fuzzy`
/// memoizados por categoria, supervisiona aberturas assíncronas e emite eventos analíticos
/// sem acoplar a camada de widgets aos serviços de infraestrutura.
class BuscaGlobalViewModel extends ChangeNotifier {
  static const List<String> filtrosDisponiveis = <String>[
    'Todos',
    'Picos',
    'Setores',
    'Esportivas',
    'Móveis',
    'Boulders',
    'Highlines',
  ];

  DatasetRepository _datasetRepo;
  List<ResumoPico> _picosBaixados;
  bool _expandido;
  bool _carregando = false;
  bool _dadosCarregados = false;
  String _consulta = '';
  String _filtroSelecionado = 'Todos';
  Timer? _timerDebounce;
  bool _descartado = false;

  List<ItemResultadoBuscaDominio> _todosDados = <ItemResultadoBuscaDominio>[];
  List<ItemResultadoBuscaDominio> _resultadosFiltrados =
      <ItemResultadoBuscaDominio>[];
  final Map<String, Fuzzy<ItemResultadoBuscaDominio>> _indicesFuzzyPorFiltro =
      <String, Fuzzy<ItemResultadoBuscaDominio>>{};

  /// Cria uma instância de [BuscaGlobalViewModel] observando o repositório e o idioma ativo.
  BuscaGlobalViewModel({
    required Object datasetRepo,
    required List<Object> downloadedPicos,
    required bool expandirInicialmente,
  }) : _datasetRepo = datasetRepo as DatasetRepository,
       _picosBaixados = downloadedPicos.cast<ResumoPico>(),
       _expandido = expandirInicialmente {
    _registrarOuvintes(_datasetRepo);
    ControladorIdiomaApp.instancia.notificadorIdioma.addListener(
      _aoMudarIdioma,
    );
    if (_expandido) {
      unawaited(carregarTodosDados());
    }
  }

  /// Fonte opaca do repositório para encaminhamento a fluxos de seleção de pico.
  Object get fonteDatasetRepo => _datasetRepo;

  bool get expandido => _expandido;
  bool get carregando => _carregando;
  bool get dadosCarregados => _dadosCarregados;
  String get consulta => _consulta;
  String get filtroSelecionado => _filtroSelecionado;
  List<ItemResultadoBuscaDominio> get resultadosFiltrados =>
      _resultadosFiltrados;

  /// Sincroniza alterações nas propriedades do widget hospedeiro (`didUpdateWidget`).
  void atualizarFontes({
    required Object datasetRepo,
    required List<Object> downloadedPicos,
  }) {
    final novoRepo = datasetRepo as DatasetRepository;
    final novosBaixados = downloadedPicos.cast<ResumoPico>();
    if (!identical(novoRepo, _datasetRepo)) {
      _removerOuvintes(_datasetRepo);
      _datasetRepo = novoRepo;
      _picosBaixados = novosBaixados;
      _registrarOuvintes(_datasetRepo);
      _invalidarERecarregarSeExpandido();
    } else if (!identical(novosBaixados, _picosBaixados) &&
        !listEquals(novosBaixados, _picosBaixados)) {
      _picosBaixados = novosBaixados;
      _invalidarERecarregarSeExpandido();
    }
  }

  /// Alterna entre o estado expandido e recolhido quando não há rota modal para desempilhar.
  void alternarExpansao() {
    _expandido = !_expandido;
    if (_expandido) {
      if (!_dadosCarregados && !_carregando) {
        unawaited(carregarTodosDados());
      }
    } else {
      _consulta = '';
      _resultadosFiltrados = <ItemResultadoBuscaDominio>[];
    }
    _notificarSeguro();
  }

  /// Atualiza o texto pesquisado, recalcula os resultados e agenda telemetria com *debounce* de 1s.
  void atualizarConsulta(String novaConsulta) {
    _consulta = novaConsulta;
    _aplicarFiltrosInterno();
    _notificarSeguro();

    _timerDebounce?.cancel();
    _timerDebounce = Timer(const Duration(milliseconds: 1000), () {
      if (!_descartado && _consulta.isNotEmpty) {
        TelemetryService.instance.logBuscaEscaladas(
          _consulta,
          _resultadosFiltrados.length,
          'global',
        );
      }
    });
  }

  /// Limpa a consulta textual atual e esvazia os resultados filtrados.
  void limparConsulta() {
    _consulta = '';
    _resultadosFiltrados = <ItemResultadoBuscaDominio>[];
    _notificarSeguro();
  }

  /// Altera a categoria ativa de filtragem (`Todos`, `Picos`, `Setores`, etc.).
  void atualizarFiltro(String novoFiltro) {
    _filtroSelecionado = novoFiltro;
    _aplicarFiltrosInterno();
    _notificarSeguro();
  }

  /// Registra o toque em um item da lista de resultados da Busca Global.
  void registrarToqueResultado(String titulo) {
    TelemetryService.instance.logAcaoEscalada(
      'global_search',
      'global',
      titulo,
      'abrir_detalhes',
      'busca_global',
    );
  }

  /// Supervisiona a abertura assíncrona de um pico selecionado a partir da busca.
  void supervisionarAberturaPico(Future<void> futuro) {
    AppLogger.instance.supervisionar(
      futuro,
      '[GlobalSearch] Falha ao abrir croqui selecionado na busca',
      classificarRede: true,
    );
  }

  /// Registra telemetria de destino e resolve o nó da árvore correspondente a [uid].
  Future<ResultadoBuscaDestinoUid> localizarDestinoPorUid({
    required String uid,
    required String idSlug,
    required String titulo,
    required bool estaBaixado,
    required bool ehEscalada,
  }) async {
    if (ehEscalada) {
      TelemetryService.instance.logAcaoEscalada(
        idSlug,
        'global',
        titulo,
        'abrir_detalhes',
        'busca_global',
      );
    } else {
      final primeiraVisita = await RegistroPrimeiraVisita.instancia
          .registrarEVerificarPrimeiraVisita(idSlug);
      final statusDownload = estaBaixado ? 'offline' : 'online';
      TelemetryService.instance.logAcaoCroqui(
        idSlug,
        'abrir_croqui',
        origem: 'busca_global',
        modoAcesso: statusDownload,
        primeiraVisita: primeiraVisita,
        detalhe: statusDownload,
      );
    }
    return LocalizadorDestinoUid(
      datasetRepo: _datasetRepo,
    ).localizarComDiagnostico(uid);
  }

  /// Retenta localizar diretamente um destino por [uid] após restabelecimento de conexão.
  Future<DestinoUidLocalizado?> tentarLocalizarNovamente(String uid) {
    return LocalizadorDestinoUid(datasetRepo: _datasetRepo).localizar(uid);
  }

  /// Registra aviso operacional quando a abertura de [item] é bloqueada por falta de conexão.
  void registrarBloqueioSemConexao(String uid, ItemCatalogoBusca item) {
    AppLogger.instance.logAviso(
      'Busca Global bloqueada por falta de conexão: ${item.nome} (UID: $uid, Croqui: ${item.picoNome} [${item.idSlug}])',
      origem: 'busca_global',
      acao: 'bloqueada_sem_conexao',
    );
  }

  /// Carrega e mescla entidades de `catalogo.db`, picos baixados, sessão online e índice em memória.
  Future<void> carregarTodosDados() async {
    if (_todosDados.isEmpty) {
      _carregando = true;
      _notificarSeguro();
    }

    var agregados = <ItemResultadoBuscaDominio>[];
    try {
      agregados = await ColetorItensBuscaGlobal.coletar(
        datasetRepo: _datasetRepo,
        picosBaixados: _picosBaixados,
      );
    } finally {
      if (!_descartado) {
        _todosDados = agregados;
        _indicesFuzzyPorFiltro.clear();
        _carregando = false;
        _dadosCarregados = true;
        _aplicarFiltrosInterno();
        _notificarSeguro();
      }
    }
  }

  Fuzzy<ItemResultadoBuscaDominio> _obterIndiceFuzzyAtivo() {
    return _indicesFuzzyPorFiltro.putIfAbsent(_filtroSelecionado, () {
      final base = _filtroSelecionado == 'Todos'
          ? _todosDados
          : _todosDados
                .where((item) => item.categoriaFiltro == _filtroSelecionado)
                .toList(growable: false);
      return Fuzzy<ItemResultadoBuscaDominio>(
        base,
        options: FuzzyOptions(
          keys: [
            WeightedKey(
              name: 'title',
              getter: (ItemResultadoBuscaDominio i) => i.tituloNormalizado,
              weight: 1.0,
            ),
            WeightedKey(
              name: 'subtitle',
              getter: (ItemResultadoBuscaDominio i) => i.subtituloNormalizado,
              weight: 0.5,
            ),
          ],
          threshold: 0.4,
        ),
      );
    });
  }

  void _aplicarFiltrosInterno() {
    if (_consulta.isEmpty) {
      _resultadosFiltrados = <ItemResultadoBuscaDominio>[];
      return;
    }
    final fuse = _obterIndiceFuzzyAtivo();
    final resultados = fuse
        .search(normalizarTextoBuscaGlobal(_consulta))
        .toList();
    resultados.sort((a, b) {
      final scoreA = a.item.estaBaixado ? (a.score * 0.5) - 0.15 : a.score;
      final scoreB = b.item.estaBaixado ? (b.score * 0.5) - 0.15 : b.score;
      return scoreA.compareTo(scoreB);
    });
    _resultadosFiltrados = resultados.map((r) => r.item).toList();
  }

  void _registrarOuvintes(DatasetRepository repo) {
    repo.repositorioCatalogo.versaoNotificador.addListener(
      _invalidarERecarregarSeExpandido,
    );
    repo.activeDataset.addListener(_invalidarERecarregarSeExpandido);
  }

  void _removerOuvintes(DatasetRepository repo) {
    repo.repositorioCatalogo.versaoNotificador.removeListener(
      _invalidarERecarregarSeExpandido,
    );
    repo.activeDataset.removeListener(_invalidarERecarregarSeExpandido);
  }

  void _aoMudarIdioma() {
    _invalidarERecarregarSeExpandido();
    _notificarSeguro();
  }

  void _invalidarERecarregarSeExpandido() {
    _dadosCarregados = false;
    if (_expandido) {
      unawaited(carregarTodosDados());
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
    ControladorIdiomaApp.instancia.notificadorIdioma.removeListener(
      _aoMudarIdioma,
    );
    _removerOuvintes(_datasetRepo);
    _timerDebounce?.cancel();
    super.dispose();
  }
}
