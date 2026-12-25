// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:fuzzy/fuzzy.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import '../aresta_api/proto/generated/croqui.pb.dart';
import '../aresta_api/proto/generated/indice.pb.dart';
import '../idioma/controlador_idioma_app.dart';
import '../i18n/generated/strings.g.dart';
import '../main.dart';
import '../navigation/arvore_navegacao.dart';
import '../navigation/localizador_destino_uid.dart';
import '../services/firebase/app_logger.dart';
import '../services/firebase/registro_primeira_visita.dart';
import '../services/repositorio_dataset.dart';
import '../theme/cores_app.dart';
import '../view/function_library/biblioteca_funcoes_comuns.dart';
import '../view/function_library/funcoes_home.dart';
import '../view/function_library/via_functions.dart';
import 'bottom_sheets/modal_croqui_sem_conexao.dart';

/// Item unificado exibido na lista de resultados da Busca Global.
class GlobalSearchResult {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;
  final Object? originalItem;
  final bool isDownloaded;
  final bool isPico;
  final String categoriaFiltro;
  final String tituloNormalizado;
  final String subtituloNormalizado;

  GlobalSearchResult({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
    required this.originalItem,
    this.isDownloaded = true,
    this.isPico = false,
    this.categoriaFiltro = 'Todos',
  })  : tituloNormalizado = normalizeSearchString(title),
        subtituloNormalizado = normalizeSearchString(subtitle);
}

/// Barra e tela de Busca Global alimentada pelo catálogo SQLite (`catalogo.db`)
/// mesclado com o estado em memória e offline do repositório.
class GlobalSearch extends StatefulWidget {
  final DatasetRepository datasetRepo;
  final List<ResumoPico> downloadedPicos;
  final bool autoFocus;
  final TreeNavigationController? treeController;

  const GlobalSearch({
    super.key,
    required this.datasetRepo,
    required this.downloadedPicos,
    this.autoFocus = true,
    this.treeController,
  });

  @override
  State<GlobalSearch> createState() => _GlobalSearchState();
}

class _GlobalSearchState extends State<GlobalSearch> {
  bool _isExpanded = false;
  bool _isLoading = false;
  bool _hasLoadedData = false;
  bool _abrindoDestino = false;
  String _searchQuery = '';
  String _selectedFilter = 'Todos';
  Timer? _debounceTimer;
  Timer? _timerCarregamento;

  List<GlobalSearchResult> _allData = [];
  List<GlobalSearchResult> _filteredResults = [];
  final Map<String, Fuzzy<GlobalSearchResult>> _indicesFuzzyPorFiltro = {};

  final List<String> _filters = const [
    'Todos',
    'Picos',
    'Setores',
    'Esportivas',
    'Móveis',
    'Boulders',
    'Highlines',
  ];

  final FocusNode _searchFocusNode = FocusNode();
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _registrarOuvintesDados(widget.datasetRepo);
    ControladorIdiomaApp.instancia.notificadorIdioma.addListener(
      _aoMudarIdiomaBusca,
    );
    if (widget.autoFocus) {
      _isExpanded = true;
      _loadAllData();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _searchFocusNode.requestFocus();
        }
      });
    }
  }

  void _aoMudarIdiomaBusca() {
    _aoAtualizarFonteDados();
    if (mounted) {
      setState(() {});
    }
  }

  String _rotuloCategoriaFiltro(BuildContext context, String chaveFiltro) {
    switch (chaveFiltro) {
      case 'Todos':
        return context.textos.home.buscaTodos;
      case 'Picos':
        return context.textos.home.buscaPicos;
      case 'Setores':
        return context.textos.home.buscaSetores;
      case 'Esportivas':
        return context.textos.modalidades.esportivas;
      case 'Móveis':
        return context.textos.modalidades.moveis;
      case 'Boulders':
        return context.textos.modalidades.boulders;
      case 'Highlines':
        return context.textos.modalidades.highlines;
      default:
        return chaveFiltro;
    }
  }

  @override
  void didUpdateWidget(GlobalSearch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.datasetRepo != oldWidget.datasetRepo) {
      _removerOuvintesDados(oldWidget.datasetRepo);
      _registrarOuvintesDados(widget.datasetRepo);
      _aoAtualizarFonteDados();
    } else if (widget.downloadedPicos != oldWidget.downloadedPicos) {
      _aoAtualizarFonteDados();
    }
  }

  @override
  void dispose() {
    ControladorIdiomaApp.instancia.notificadorIdioma.removeListener(
      _aoMudarIdiomaBusca,
    );
    _removerOuvintesDados(widget.datasetRepo);
    _debounceTimer?.cancel();
    _timerCarregamento?.cancel();
    _searchFocusNode.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _registrarOuvintesDados(DatasetRepository repo) {
    repo.repositorioCatalogo.versaoNotificador.addListener(
      _aoAtualizarFonteDados,
    );
    repo.activeDataset.addListener(_aoAtualizarFonteDados);
  }

  void _removerOuvintesDados(DatasetRepository repo) {
    repo.repositorioCatalogo.versaoNotificador.removeListener(
      _aoAtualizarFonteDados,
    );
    repo.activeDataset.removeListener(_aoAtualizarFonteDados);
  }

  void _aoAtualizarFonteDados() {
    _hasLoadedData = false;
    if (_isExpanded) {
      _loadAllData();
    }
  }

  void _fecharModalSePossivel() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  void _navegarParaDestino(NavNode destino) {
    _fecharModalSePossivel();
    final controlador =
        widget.treeController ?? TreeNavigationWrapper.currentTreeController;
    controlador?.navigateTo(destino);
  }

  void _toggleExpand() {
    if (Navigator.of(context).canPop() && _isExpanded) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _isExpanded = !_isExpanded;
      if (_isExpanded) {
        if (!_hasLoadedData && !_isLoading) {
          _loadAllData();
        }
        _searchFocusNode.requestFocus();
      } else {
        _searchFocusNode.unfocus();
        _searchQuery = '';
        _searchController.clear();
        _filteredResults.clear();
      }
    });
  }

  GlobalSearchResult _criarResultadoPorUid({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool isDownloaded,
    required bool isPico,
    required String categoriaFiltro,
    required Object originalItem,
    required String uid,
    required String idSlug,
    required bool ehEscalada,
  }) {
    return GlobalSearchResult(
      title: title,
      subtitle: subtitle,
      icon: icon,
      isDownloaded: isDownloaded,
      isPico: isPico,
      categoriaFiltro: categoriaFiltro,
      originalItem: originalItem,
      onTap: () => _abrirDestinoPorUid(
        uid: uid,
        idSlug: idSlug,
        titulo: title,
        isDownloaded: isDownloaded,
        ehEscalada: ehEscalada,
      ),
    );
  }

  GlobalSearchResult _criarResultadoResumoPico(
    ResumoPico crag, {
    required bool isDownloaded,
  }) {
    final partes = [
      t.comum.pico,
      if (crag.local.isNotEmpty) crag.local,
      isDownloaded
          ? t.comum.salvoOffline
          : t.comum.catalogo,
    ];
    return GlobalSearchResult(
      title: crag.nome,
      subtitle: partes.join(' • '),
      icon: isDownloaded ? Icons.landscape : Icons.travel_explore,
      isDownloaded: isDownloaded,
      isPico: true,
      categoriaFiltro: 'Picos',
      originalItem: crag,
      onTap: () {
        final contextoEstavel =
            TreeNavigationWrapper.navKey.currentContext ??
            Navigator.of(context, rootNavigator: true).context;
        _fecharModalSePossivel();
        AppLogger.instance.supervisionar(
          handlePicoSelection(
            contextoEstavel,
            widget.datasetRepo,
            crag,
            source: 'busca_global',
          ),
          '[GlobalSearch] Falha ao abrir croqui selecionado na busca',
          classificarRede: true,
        );
      },
    );
  }

  Future<void> _abrirDestinoPorUid({
    required String uid,
    required String idSlug,
    required String titulo,
    required bool isDownloaded,
    required bool ehEscalada,
  }) async {
    if (_abrindoDestino) return;
    _abrindoDestino = true;

    final navegadorRaiz = Navigator.of(context, rootNavigator: true);
    final coresDialogo = context.colors;
    RawDialogRoute<void>? rotaCarregamento;
    _timerCarregamento?.cancel();
    _timerCarregamento = Timer(const Duration(milliseconds: 150), () {
      if (!mounted || !navegadorRaiz.mounted) return;
      _searchFocusNode.unfocus();
      rotaCarregamento = RawDialogRoute<void>(
        barrierDismissible: false,
        barrierColor: Colors.black54,
        pageBuilder: (dialogContext, _, _) => PopScope(
          canPop: false,
          child: Center(
            child: Card(
              color: coresDialogo.caveShadow,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: coresDialogo.graniteEdge),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 20,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(color: Color(0xFFC04F34)),
                    const SizedBox(height: 16),
                    Text(
                      dialogContext.textos.comum.abrindo(titulo: titulo),
                      style: TextStyle(
                        color: coresDialogo.chalkWhite,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      unawaited(navegadorRaiz.push<void>(rotaCarregamento!));
    });

    final localizador = LocalizadorDestinoUid(datasetRepo: widget.datasetRepo);
    final ResultadoBuscaDestinoUid diagnostico;
    try {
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
        final statusDownload = isDownloaded ? 'offline' : 'online';
        TelemetryService.instance.logAcaoCroqui(
          idSlug,
          'abrir_croqui',
          origem: 'busca_global',
          modoAcesso: statusDownload,
          primeiraVisita: primeiraVisita,
          detalhe: statusDownload,
        );
      }

      diagnostico = await localizador.localizarComDiagnostico(uid);
    } finally {
      _timerCarregamento?.cancel();
      _timerCarregamento = null;
      if (rotaCarregamento != null &&
          rotaCarregamento!.isActive &&
          navegadorRaiz.mounted) {
        navegadorRaiz.removeRoute(rotaCarregamento!);
      }
      _abrindoDestino = false;
    }

    if (!mounted) return;

    final resultado = diagnostico.destino;
    if (resultado != null) {
      _navegarParaDestino(resultado.noNavegacao);
      return;
    }

    final itemSemConexao = diagnostico.itemSemConexao;
    if (itemSemConexao != null) {
      _searchFocusNode.unfocus();
      AppLogger.instance.logAviso(
        'Busca Global bloqueada por falta de conexão: ${itemSemConexao.nome} (UID: $uid, Croqui: ${itemSemConexao.picoNome} [${itemSemConexao.idSlug}])',
      );
      DestinoUidLocalizado? destinoRecuperado;
      final abriuNaTentativa = await ModalCroquiSemConexao.mostrar(
        context: context,
        item: itemSemConexao,
        aoTentarNovamente: () async {
          destinoRecuperado = await localizador.localizar(uid);
          return destinoRecuperado != null;
        },
      );
      if (abriuNaTentativa == true && destinoRecuperado != null && mounted) {
        _navegarParaDestino(destinoRecuperado!.noNavegacao);
      }
    }
  }

  Future<void> _loadAllData() async {
    if (_allData.isEmpty) {
      setState(() {
        _isLoading = true;
      });
    }

    List<GlobalSearchResult> aggregatedData = [];
    try {
      aggregatedData = await _coletarDadosBusca();
    } finally {
      if (mounted) {
        setState(() {
          _allData = aggregatedData;
          _indicesFuzzyPorFiltro.clear();
          _isLoading = false;
          _hasLoadedData = true;
        });
        _applyFilters();
      }
    }
  }

  Future<List<GlobalSearchResult>> _coletarDadosBusca() async {
    // 1. Dados do catálogo SQLite (catalogo.db)
    final croquisCatalogo =
        await widget.datasetRepo.repositorioCatalogo.listarCroquis();
    final entidadesCatalogo = await widget.datasetRepo.repositorioCatalogo
        .listarEntidadesDetalhadas();

    final List<GlobalSearchResult> aggregatedData = [];
    final Set<String> processedCragIds = {};
    final Set<String> idsBaixados = widget.downloadedPicos
        .map((p) => p.id)
        .where((id) => id.isNotEmpty)
        .toSet();
    final Set<String> idsIndice =
        (widget.datasetRepo.indiceData.value?.croquis ?? const <ResumoCroqui>[])
            .map((c) => c.id)
            .where((id) => id.isNotEmpty)
            .toSet();
    final Set<String> idsPermitidos = <String>{
      ...idsIndice,
      ...idsBaixados,
      ...(widget.datasetRepo.activeDataset.value?.availablePicos ??
              const <ResumoPico>[])
          .map((p) => p.id)
          .where((id) => id.isNotEmpty),
      ...widget.datasetRepo.gerenciadorSessaoOnline.croquisEmMemoria.keys,
    };
    final bool restringirAoIndice = idsIndice.isNotEmpty;

    for (final croquiCat in croquisCatalogo) {
      if (restringirAoIndice && !idsPermitidos.contains(croquiCat.idSlug)) {
        continue;
      }
      processedCragIds.add(croquiCat.idSlug);
      final baixado = idsBaixados.contains(croquiCat.idSlug);
      final partesLocal = [
        if ((croquiCat.cidade ?? '').isNotEmpty) croquiCat.cidade!,
        if ((croquiCat.estado ?? '').isNotEmpty) croquiCat.estado!,
      ];
      final localStr = partesLocal.join(', ');
      final rotuloPico = t.comum.pico;
      final rotuloOffline = t.comum.salvoOffline;
      final subtitulo = baixado
          ? (localStr.isNotEmpty
                ? '$rotuloPico • $localStr • $rotuloOffline'
                : '$rotuloPico • $rotuloOffline')
          : (localStr.isNotEmpty ? '$rotuloPico • $localStr' : rotuloPico);

      aggregatedData.add(
        _criarResultadoPorUid(
          title: croquiCat.nome,
          subtitle: subtitulo,
          icon: baixado ? Icons.landscape : Icons.travel_explore,
          isDownloaded: baixado,
          isPico: true,
          categoriaFiltro: 'Picos',
          originalItem: croquiCat,
          uid: croquiCat.croquiUid,
          idSlug: croquiCat.idSlug,
          ehEscalada: false,
        ),
      );
    }

    for (final ent in entidadesCatalogo) {
      if (restringirAoIndice && !idsPermitidos.contains(ent.idSlug)) {
        continue;
      }
      final baixado = idsBaixados.contains(ent.idSlug);
      if (ent.tipo == 'grupo') {
        aggregatedData.add(
          _criarResultadoPorUid(
            title: ent.nome,
            subtitle: '${t.comum.grupo} • ${ent.picoNome}',
            icon: Icons.terrain,
            isDownloaded: baixado,
            isPico: false,
            categoriaFiltro: 'Setores',
            originalItem: ent,
            uid: ent.uid,
            idSlug: ent.idSlug,
            ehEscalada: false,
          ),
        );
      } else if (ent.tipo == 'setor') {
        final temGrupo =
            ent.grupoNome != null && ent.grupoNome!.trim().isNotEmpty;
        final rotuloSetor = t.comum.setor;
        final rotuloGrupo = t.comum.grupo;
        final subtitulo = temGrupo
            ? '$rotuloSetor ($rotuloGrupo: ${ent.grupoNome}) • ${ent.picoNome}'
            : '$rotuloSetor • ${ent.picoNome}';
        aggregatedData.add(
          _criarResultadoPorUid(
            title: ent.nome,
            subtitle: subtitulo,
            icon: Icons.terrain,
            isDownloaded: baixado,
            isPico: false,
            categoriaFiltro: 'Setores',
            originalItem: ent,
            uid: ent.uid,
            idSlug: ent.idSlug,
            ehEscalada: false,
          ),
        );
      } else if (ent.tipo == 'escalada') {
        _adicionarEscaladaCatalogo(aggregatedData, ent, baixado);
      }
    }

    // 2. Croquis baixados que ainda não constam no catalogo.db
    for (final cragData in widget.downloadedPicos) {
      final cragIdStr = cragData.id;
      if (cragIdStr.isEmpty || processedCragIds.contains(cragIdStr)) {
        continue;
      }
      processedCragIds.add(cragIdStr);
      aggregatedData.add(
        _criarResultadoResumoPico(cragData, isDownloaded: true),
      );
    }

    // 3. Croquis da sessão online em memória não presentes no catalogo.db
    for (final entry in widget
        .datasetRepo
        .gerenciadorSessaoOnline
        .croquisEmMemoria
        .entries) {
      final cragId = entry.key;
      final croqui = entry.value;
      if (processedCragIds.contains(cragId) || croqui.picos.isEmpty) {
        continue;
      }
      processedCragIds.add(cragId);
      _adicionarCroquiProtobuf(
        aggregatedData,
        croqui,
        cragId,
        isDownloaded: idsBaixados.contains(cragId),
      );
    }

    // 4. Croquis disponíveis no índice que ainda não constam no catalogo.db
    final availablePicos =
        widget.datasetRepo.activeDataset.value?.availablePicos ?? const [];
    for (final crag in availablePicos) {
      final cragId = crag.id;
      if (cragId.isEmpty || processedCragIds.contains(cragId)) {
        continue;
      }
      processedCragIds.add(cragId);
      aggregatedData.add(
        _criarResultadoResumoPico(crag, isDownloaded: false),
      );
    }

    return aggregatedData;
  }

  void _adicionarEscaladaCatalogo(
    List<GlobalSearchResult> lista,
    ItemCatalogoBusca ent,
    bool baixado,
  ) {
    String rotuloTipo = t.modalidades.esportiva;
    String categoriaFiltro = 'Esportivas';
    IconData icon = Icons.trending_up;

    switch (ent.escaladaTipo) {
      case 'tradicional':
        rotuloTipo = t.modalidades.movel;
        categoriaFiltro = 'Móveis';
        break;
      case 'boulder':
        rotuloTipo = t.modalidades.boulder;
        categoriaFiltro = 'Boulders';
        icon = Icons.landscape;
        break;
      case 'highline':
        rotuloTipo = t.modalidades.highline;
        categoriaFiltro = 'Highlines';
        icon = Icons.straighten;
        break;
      case 'multienfiada':
        rotuloTipo = t.modalidades.multienfiada;
        categoriaFiltro = 'Outros';
        break;
      default:
        break;
    }

    final grauBruto = (ent.escaladaGrau ?? '').trim();
    String grauFormatado = '';
    if (grauBruto.isNotEmpty) {
      grauFormatado =
          (grauBruto.startsWith('V') || grauBruto.endsWith('m'))
          ? grauBruto
          : formatGradeString(grauBruto);
    }
    final grauDisplay = grauFormatado.isNotEmpty ? ' | $grauFormatado' : '';
    final partesContexto = [
      if ((ent.setorNome ?? '').isNotEmpty) ent.setorNome!,
      ent.picoNome,
    ];

    lista.add(
      _criarResultadoPorUid(
        title: ent.nome,
        subtitle: '$rotuloTipo$grauDisplay • ${partesContexto.join(' • ')}',
        icon: icon,
        isDownloaded: baixado,
        isPico: false,
        categoriaFiltro: categoriaFiltro,
        originalItem: ent,
        uid: ent.uid,
        idSlug: ent.idSlug,
        ehEscalada: true,
      ),
    );
  }

  void _adicionarCroquiProtobuf(
    List<GlobalSearchResult> aggregatedData,
    Croqui croqui,
    String cragId, {
    required bool isDownloaded,
  }) {
    final pico = croqui.picos.first;
    final picoNome = pico.nome;
    final picoLocal = pico.estado;
    final rotuloPico = t.comum.pico;
    final picoSubtitle =
        picoLocal.isNotEmpty ? '$rotuloPico • $picoLocal' : rotuloPico;

    aggregatedData.add(
      _criarResultadoPorUid(
        title: picoNome,
        subtitle: picoSubtitle,
        icon: Icons.landscape,
        isDownloaded: isDownloaded,
        isPico: true,
        categoriaFiltro: 'Picos',
        originalItem: pico,
        uid: croqui.uid,
        idSlug: cragId,
        ehEscalada: false,
      ),
    );

    for (final sg in pico.setoresOuGrupos) {
      if (sg.whichTipo() == SetorOuGrupo_Tipo.setor && sg.setor.hasConteudo()) {
        _adicionarSetorProtobuf(
          aggregatedData,
          sg.setor.conteudo,
          cragId: cragId,
          picoNome: picoNome,
          grupoNome: null,
          isDownloaded: isDownloaded,
        );
      } else if (sg.whichTipo() == SetorOuGrupo_Tipo.grupo &&
          sg.grupo.hasConteudo()) {
        final grupo = sg.grupo.conteudo;
        for (final arqSetor in grupo.setores) {
          if (arqSetor.hasConteudo()) {
            _adicionarSetorProtobuf(
              aggregatedData,
              arqSetor.conteudo,
              cragId: cragId,
              picoNome: picoNome,
              grupoNome: grupo.nome,
              isDownloaded: isDownloaded,
            );
          }
        }
      }
    }
  }

  void _adicionarSetorProtobuf(
    List<GlobalSearchResult> aggregatedData,
    Setor setor, {
    required String cragId,
    required String picoNome,
    required String? grupoNome,
    required bool isDownloaded,
  }) {
    final rotuloSetor = t.comum.setor;
    final rotuloGrupo = t.comum.grupo;
    final subtitulo = (grupoNome != null && grupoNome.isNotEmpty)
        ? '$rotuloSetor ($rotuloGrupo: $grupoNome) • $picoNome'
        : '$rotuloSetor • $picoNome';

    aggregatedData.add(
      _criarResultadoPorUid(
        title: setor.nome,
        subtitle: subtitulo,
        icon: Icons.terrain,
        isDownloaded: isDownloaded,
        isPico: false,
        categoriaFiltro: 'Setores',
        originalItem: setor,
        uid: setor.uid,
        idSlug: cragId,
        ehEscalada: false,
      ),
    );

    for (final escalada in setor.escaladas) {
      _adicionarEscaladaProtobuf(
        aggregatedData,
        escalada,
        cragId: cragId,
        picoNome: picoNome,
        setorNome: setor.nome,
        isDownloaded: isDownloaded,
      );
    }
  }

  void _adicionarEscaladaProtobuf(
    List<GlobalSearchResult> list,
    Escalada escalada, {
    required String cragId,
    required String picoNome,
    required String setorNome,
    required bool isDownloaded,
  }) {
    final escaladaNome = getEscaladaNome(escalada);
    String tipoStr = getModalidadeEscalada(escalada);
    String categoriaFiltro = 'Esportivas';
    IconData icon = Icons.trending_up;

    switch (escalada.whichTipo()) {
      case Escalada_Tipo.viaMovel:
        categoriaFiltro = 'Móveis';
        break;
      case Escalada_Tipo.boulder:
        icon = Icons.landscape;
        categoriaFiltro = 'Boulders';
        break;
      case Escalada_Tipo.highline:
        icon = Icons.straighten;
        categoriaFiltro = 'Highlines';
        break;
      case Escalada_Tipo.notSet:
        tipoStr = t.modalidades.outro;
        categoriaFiltro = 'Outros';
        break;
      default:
        break;
    }

    final grauStr = getGrauString(escalada);
    final grauDisplay = grauStr.isNotEmpty ? ' | $grauStr' : '';

    list.add(
      _criarResultadoPorUid(
        title: escaladaNome,
        subtitle: '$tipoStr$grauDisplay • $setorNome • $picoNome',
        icon: icon,
        isDownloaded: isDownloaded,
        isPico: false,
        categoriaFiltro: categoriaFiltro,
        originalItem: escalada,
        uid: escalada.uid,
        idSlug: cragId,
        ehEscalada: true,
      ),
    );
  }

  void _onSearchChanged(String query) {
    setState(() {
      _searchQuery = query;
    });
    _applyFilters();

    if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 1000), () {
      if (_searchQuery.isNotEmpty) {
        TelemetryService.instance.logBuscaEscaladas(
          _searchQuery,
          _filteredResults.length,
          'global',
        );
      }
    });
  }

  void _onFilterChanged(String filter) {
    setState(() {
      _selectedFilter = filter;
    });
    _applyFilters();
  }

  Fuzzy<GlobalSearchResult> _obterIndiceFuzzyAtivo() {
    return _indicesFuzzyPorFiltro.putIfAbsent(_selectedFilter, () {
      final dadosFiltrados = _selectedFilter == 'Todos'
          ? _allData
          : _allData
              .where((item) => item.categoriaFiltro == _selectedFilter)
              .toList(growable: false);
      return Fuzzy<GlobalSearchResult>(
        dadosFiltrados,
        options: FuzzyOptions(
          keys: [
            WeightedKey(
              name: 'title',
              getter: (GlobalSearchResult i) => i.tituloNormalizado,
              weight: 1.0,
            ),
            WeightedKey(
              name: 'subtitle',
              getter: (GlobalSearchResult i) => i.subtituloNormalizado,
              weight: 0.5,
            ),
          ],
          threshold: 0.4,
        ),
      );
    });
  }

  void _applyFilters() {
    if (_searchQuery.isEmpty) {
      setState(() {
        _filteredResults = [];
      });
      return;
    }

    final fuse = _obterIndiceFuzzyAtivo();
    final queryLower = normalizeSearchString(_searchQuery);
    final results = fuse.search(queryLower).toList();

    // Prioriza itens já baixados offline aplicando boost determinístico no score
    results.sort((a, b) {
      final scoreA = a.item.isDownloaded ? (a.score * 0.5) - 0.15 : a.score;
      final scoreB = b.item.isDownloaded ? (b.score * 0.5) - 0.15 : b.score;
      return scoreA.compareTo(scoreB);
    });

    setState(() {
      _filteredResults = results.map((r) => r.item).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    final caveShadowColor = context.colors.caveShadow;
    final searchTextColor = context.colors.chalkWhite;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            height: 50,
            decoration: BoxDecoration(
              color: caveShadowColor,
              border: Border.all(color: context.colors.graniteEdge),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(
                    _isExpanded ? Icons.arrow_back : Icons.search,
                    color: searchTextColor,
                  ),
                  onPressed: _toggleExpand,
                ),
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    focusNode: _searchFocusNode,
                    onChanged: _onSearchChanged,
                    style: TextStyle(color: searchTextColor),
                    cursorColor: const Color(0xFFC04F34),
                    decoration: InputDecoration(
                      hintText: context.textos.home.buscaHint,
                      hintStyle: TextStyle(
                        color: searchTextColor.withValues(alpha: 0.6),
                      ),
                      border: InputBorder.none,
                    ),
                    readOnly: false,
                    onTap: () {
                      if (!_isExpanded) _toggleExpand();
                    },
                  ),
                ),
                if (_searchQuery.isNotEmpty)
                  IconButton(
                    icon: Icon(Icons.clear, color: searchTextColor),
                    onPressed: () {
                      _searchController.clear();
                      _onSearchChanged('');
                    },
                  ),
              ],
            ),
          ),
          if (_isExpanded) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                PopupMenuButton<String>(
                  onSelected: _onFilterChanged,
                  color: caveShadowColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: context.colors.graniteEdge),
                  ),
                  itemBuilder: (BuildContext context) {
                    return _filters.map((String filter) {
                      final isSelected = _selectedFilter == filter;
                      return PopupMenuItem<String>(
                        value: filter,
                        child: Text(
                          _rotuloCategoriaFiltro(context, filter),
                          style: TextStyle(
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                            color: isSelected
                                ? const Color(0xFFC04F34)
                                : context.colors.chalkWhite,
                          ),
                        ),
                      );
                    }).toList();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: caveShadowColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: context.colors.graniteEdge),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.filter_list,
                          size: 16,
                          color: context.colors.ashGrey,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          context.textos.home.buscaFiltroPrefixo(filtro: _rotuloCategoriaFiltro(
                                context,
                                _selectedFilter,
                              )),
                          style: TextStyle(
                            color: context.colors.ashGrey,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    context.textos.home.buscaDica,
                    style: TextStyle(
                      color: context.colors.ashGrey,
                      fontSize: 11,
                      fontStyle: FontStyle.italic,
                    ),
                    textAlign: TextAlign.end,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_isLoading)
              const Expanded(
                child: Center(
                  child: CircularProgressIndicator(
                    color: Color(0xFFC04F34),
                  ),
                ),
              )
            else if (_searchQuery.isNotEmpty && _filteredResults.isEmpty)
              Expanded(
                child: Center(
                  child: Text(
                    context.textos.home.buscaNenhumResultado,
                    style: TextStyle(color: context.colors.ashGrey),
                  ),
                ),
              )
            else if (_searchQuery.isNotEmpty && _filteredResults.isNotEmpty)
              Expanded(
                child: Material(
                  color: caveShadowColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: context.colors.graniteEdge),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ListView.separated(
                    itemCount: _filteredResults.length,
                    separatorBuilder: (context, index) => Divider(
                      color: context.colors.graniteEdge.withValues(alpha: 0.5),
                      height: 1,
                    ),
                    itemBuilder: (context, index) {
                      final item = _filteredResults[index];
                      return ListTile(
                        leading: Icon(
                          item.icon,
                          color: item.isDownloaded
                              ? context.colors.dryMoss
                              : const Color(0xFFC04F34),
                        ),
                        title: Text(
                          item.title,
                          style: TextStyle(
                            color: context.colors.chalkWhite,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Text(
                          item.subtitle,
                          style: TextStyle(
                            color: context.colors.ashGrey,
                            fontSize: 12,
                          ),
                        ),
                        trailing: item.isDownloaded
                            ? Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: context.colors.dryMoss.withValues(
                                    alpha: 0.15,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.check_circle_outline,
                                      size: 14,
                                      color: context.colors.dryMoss,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      context.textos.comum.offline,
                                      style: TextStyle(
                                        color: context.colors.dryMoss,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : Icon(
                                Icons.cloud_outlined,
                                size: 16,
                                color: context.colors.ashGrey,
                              ),
                        onTap: () {
                          TelemetryService.instance.logAcaoEscalada(
                            'global_search',
                            'global',
                            item.title,
                            'abrir_detalhes',
                            'busca_global',
                          );
                          item.onTap();
                        },
                      );
                    },
                  ),
                ),
              ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}
