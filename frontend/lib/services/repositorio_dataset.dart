// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import '../aresta_api/proto/generated/croqui.pb.dart';
import '../aresta_api/proto/generated/indice.pb.dart';
import '../idioma/controlador_idioma_app.dart';
import '../utils/calculadora_distancia_estrada.dart';
import '../utils/construtor_caminho_trajeto.dart';
import 'catalogo/repositorio_catalogo.dart';
import 'dataset/armazenamento/extrator_assets_preload.dart';
import 'dataset/armazenamento/gerenciador_arquivos_locais.dart';
import 'dataset/armazenamento/gerenciador_prioridade_picos.dart';
import 'dataset/metadados/extrator_metadados_croqui.dart';
import 'dataset/modelos/conjunto_dados_croqui.dart';
import 'dataset/modelos/metadados_indice.dart';
import 'dataset/modelos/resumo_pico.dart';
import 'dataset/resolvedor_hierarquico_croqui.dart';
import 'dataset/sessao_online/gerenciador_sessao_online.dart';
import 'editor_croqui.dart';
import 'firebase/app_logger.dart';
import 'http/servico_croqui_online.dart';
import 'http/sync_dinamico_service.dart';
import 'http/sync_service.dart';
import 'traducao/gerenciador_traducao_croqui.dart';

export '../utils/calculadora_distancia_estrada.dart';
export 'catalogo/repositorio_catalogo.dart';
export 'dataset/armazenamento/extrator_assets_preload.dart';
export 'dataset/armazenamento/gerenciador_arquivos_locais.dart';
export 'dataset/armazenamento/gerenciador_prioridade_picos.dart';
export 'dataset/metadados/extrator_metadados_croqui.dart';
export 'dataset/modelos/conjunto_dados_croqui.dart';
export 'dataset/modelos/estatisticas_pico.dart';
export 'dataset/modelos/resumo_pico.dart';
export 'dataset/sessao_online/gerenciador_sessao_online.dart';
export 'http/servico_croqui_online.dart';
export 'traducao/gerenciador_traducao_croqui.dart';

/// Gerenciador central e repositório de dados de escalada do aplicativo.
class DatasetRepository {
  final EditorDeCroqui editorDeCroqui;
  AssetBundle? assetBundle;

  final GerenciadorPrioridadePicos gerenciadorPrioridade;
  final GerenciadorArquivosLocais gerenciadorArquivosLocais;
  final ExtratorAssetsPreload extratorAssets;
  final ExtratorMetadadosCroqui extratorMetadados;
  final GerenciadorSessaoOnline gerenciadorSessaoOnline;
  final ServicoCroquiOnline servicoCroquiOnline;
  final RepositorioCatalogo repositorioCatalogo;
  final SyncDinamicoService? syncDinamicoService;
  late final GerenciadorTraducaoCroqui gerenciadorTraducao;
  final _indexadorMidias = IndexadorSha256MidiaCroqui();
  final _resolvedorCroqui = ResolvedorHierarquicoCroqui();
  Future<void>? _filaAtualizacaoDataset;

  Future<T> _enfileirarAtualizacaoDataset<T>(Future<T> Function() operacao) async {
    final anterior = _filaAtualizacaoDataset;
    final concluido = Completer<void>();
    _filaAtualizacaoDataset = concluido.future;
    try {
      if (anterior != null) await anterior;
      return await operacao();
    } finally {
      if (identical(_filaAtualizacaoDataset, concluido.future)) _filaAtualizacaoDataset = null;
      concluido.complete();
    }
  }

  static DatasetRepository? _instance;
  static DatasetRepository? get instance => _instance;

  DatasetRepository({
    required this.editorDeCroqui,
    this.assetBundle,
    GerenciadorPrioridadePicos? gerenciadorPrioridade,
    GerenciadorArquivosLocais? gerenciadorArquivosLocais,
    ExtratorAssetsPreload? extratorAssets,
    ExtratorMetadadosCroqui? extratorMetadados,
    GerenciadorSessaoOnline? gerenciadorSessaoOnline,
    ServicoCroquiOnline? servicoCroquiOnline,
    RepositorioCatalogo? repositorioCatalogo,
    GerenciadorTraducaoCroqui? gerenciadorTraducao,
    this.syncDinamicoService,
  }) : gerenciadorPrioridade =
           gerenciadorPrioridade ?? GerenciadorPrioridadePicos(),
       gerenciadorArquivosLocais =
           gerenciadorArquivosLocais ?? GerenciadorArquivosLocais(),
       extratorAssets = extratorAssets ?? ExtratorAssetsPreload(),
       extratorMetadados = extratorMetadados ?? ExtratorMetadadosCroqui(),
       gerenciadorSessaoOnline =
           gerenciadorSessaoOnline ??= GerenciadorSessaoOnline(),
       servicoCroquiOnline =
           servicoCroquiOnline ??
           ServicoCroquiOnline(
             sessaoOnline: gerenciadorSessaoOnline,
             verificarPicoBaixado: (id) =>
                 _instance?.isPicoDownloaded(id) ?? false,
             verificarLiveReloadAtivo: () =>
                 editorDeCroqui.isLiveReloadConectado,
           ),
       repositorioCatalogo =
           repositorioCatalogo ??
           RepositorioCatalogo(
             provedorCaminhoBanco: () async {
               final directory = await getApplicationDocumentsDirectory();
               return editorDeCroqui.catalogoPath(directory.path);
             },
           ) {
    _instance = this;
    this.gerenciadorTraducao =
        gerenciadorTraducao ??
        GerenciadorTraducaoCroqui(
          obterIdiomaAtivo: () =>
              ControladorIdiomaApp.instancia.idiomaAtual.codigoBcp47,
          notificadorIdioma: ControladorIdiomaApp.instancia.notificadorIdioma,
          resolverDiretorioOffline: (picoId) async {
            if (!isPicoDownloaded(picoId)) return null;
            final directory = await getApplicationDocumentsDirectory();
            return '${editorDeCroqui.downloadsPath(directory.path)}/$picoId';
          },
          resolverUrlDiretorioOnline: (picoId) {
            final (caminhoRelativo, _) =
                ResolvedorHierarquicoCroqui.obterCaminhoEChecksumDoIndice(
                  id: picoId,
                  indiceAtual: indiceData.value,
                  datasetAtivo: activeDataset.value,
                );
            if (caminhoRelativo == null || caminhoRelativo.isEmpty) {
              return null;
            }
            final baseUrl =
                SyncService.baseUrlOverride ?? editorDeCroqui.activeBaseUrl;
            return ServicoCroquiOnline.derivarUrlDiretorioCroqui(
              baseUrl: baseUrl,
              caminhoRelativo: caminhoRelativo,
            );
          },
          servicoCroquiOnline: this.servicoCroquiOnline,
        );
    editorDeCroqui.aoAntesDeLimparDadosExperimentais =
        this.repositorioCatalogo.fechar;
    this.repositorioCatalogo.versaoNotificador.addListener(
      _recarregarMalhaEstrada,
    );
    editorDeCroqui.isExperimentalMode.addListener(_handleModeChange);
    editorDeCroqui.editorUrl.addListener(_handleModeChange);
  }

  Future<void> _recarregarMalhaEstrada() async {
    try {
      calculadoraDistanciaEstrada.value =
          await repositorioCatalogo.carregarMalhaEstrada();
    } catch (_) {
      calculadoraDistanciaEstrada.value =
          const CalculadoraDistanciaEstrada.vazia();
    }
  }

  void _handleModeChange() {
    AppLogger.instance.logInfo(
      '[DatasetRepo] Modo alterado detectado. Recarregando índice...',
    );
    gerenciadorSessaoOnline.limparTudo();
    gerenciadorTraducao.limparTudo();
    _indexadorMidias.limpar();
    repositorioCatalogo.fechar();
    init();
  }

  final ValueNotifier<ConjuntoDadosCroqui?> activeDataset = ValueNotifier(null);
  final ValueNotifier<Indice?> indiceData = ValueNotifier(null);
  final ValueNotifier<int> homeResetTrigger = ValueNotifier(0);
  final ValueNotifier<String?> notificadorCroquiAtualizado = ValueNotifier(
    null,
  );
  final ValueNotifier<CalculadoraDistanciaEstrada> calculadoraDistanciaEstrada =
      ValueNotifier<CalculadoraDistanciaEstrada>(
        const CalculadoraDistanciaEstrada.vazia(),
      );

  void notificarCroquiOnlineAtualizadoNaUI(String nomeOuId) {
    notificadorCroquiAtualizado.value = nomeOuId;
  }

  void notificarAtualizacaoSessaoOnline(String picoId) {
    final croquiOnline = gerenciadorSessaoOnline.obterCroquiOnline(picoId);
    if (croquiOnline != null) {
      indexarMidiasDoCroqui(picoId, croquiOnline);
    }
    gerenciadorTraducao.invalidarPico(picoId);
    if (activeDataset.value != null) {
      activeDataset.value = ConjuntoDadosCroqui(
        metadadosDisponiveis: activeDataset.value!.metadadosDisponiveis,
        croquisBaixados: activeDataset.value!.croquisBaixados,
        picosDisponiveis: activeDataset.value!.picosDisponiveis,
        picosBaixados: activeDataset.value!.picosBaixados,
      );
    }
  }

  void indexarMidiasDoCroqui(String picoId, Croqui croqui) =>
      _indexadorMidias.indexarMidiasDoCroqui(picoId, croqui);

  String? obterSha256DaMidia(String picoId, String caminho) =>
      _indexadorMidias.obterSha256DaMidia(
        picoId: picoId,
        caminho: caminho,
        indiceAtual: indiceData.value,
        gerenciadorSessaoOnline: gerenciadorSessaoOnline,
        datasetAtivo: activeDataset.value,
      );

  Future<void>? _currentInitFuture;

  Future<void> init() async {
    if (_currentInitFuture != null) {
      return _currentInitFuture;
    }
    _currentInitFuture = _executarInit();
    try {
      await _currentInitFuture;
    } finally {
      _currentInitFuture = null;
    }
  }

  Future<void> _executarInit() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final localIndiceFile = File(editorDeCroqui.indicePath(directory.path));
      final localCatalogoPath = editorDeCroqui.catalogoPath(directory.path);

      if (!await localIndiceFile.exists()) {
        if (!editorDeCroqui.isExperimentalMode.value) {
          await extratorAssets.desempacotarAssetsPreload(
            docsPath: directory.path,
            indicePath: localIndiceFile.path,
            catalogoPath: localCatalogoPath,
            bundle: assetBundle,
          );
        }
      } else if (!editorDeCroqui.isExperimentalMode.value) {
        await extratorAssets.extrairCatalogoPreload(
          docsPath: directory.path,
          catalogoPath: localCatalogoPath,
          bundle: assetBundle,
        );
      }

      if (await localIndiceFile.exists()) {
        final bytes = await localIndiceFile.readAsBytes();
        final localIndice = Indice.fromBuffer(bytes);
        indiceData.value = localIndice;
        await loadIndiceToMemory(localIndice);
      } else {
        loadEmpty();
      }
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        '[DatasetRepo] Erro na inicialização',
        error: e,
        stackTrace: stackTrace,
      );
      loadEmpty();
    }
  }

  Future<void> loadIndiceToMemory(Indice indice) =>
      _enfileirarAtualizacaoDataset(() => _carregarIndiceEmMemoria(indice));

  Future<void> _carregarIndiceEmMemoria(Indice indice) async {
    indiceData.value = indice;
    _indexadorMidias.indexarThumbnailsDoIndice(indice);
    if (!editorDeCroqui.isExperimentalMode.value) {
      _resolvedorCroqui.registrarUidsOficiaisDoIndice(indice);
    }
    try {
      final directory = await getApplicationDocumentsDirectory();
      final docsPath = directory.path;
      final downloadsPath = editorDeCroqui.downloadsPath(docsPath);
      final priorityList = await gerenciadorPrioridade.obterListaPrioridade(
        docsPath,
      );

      final mapaBaixadosAtuais = <String, ResumoPico>{
        for (final p
            in activeDataset.value?.picosBaixados ?? const <ResumoPico>[])
          if (p.croqui != null) p.id: p,
      };

      final baseUrl = editorDeCroqui.activeBaseUrl;
      final resultadosBaixados = await Future.wait(
        indice.croquis.map(
          (resumo) => gerenciadorArquivosLocais.verificarPicoBaixado(
            downloadsPath,
            resumo.id,
          ),
        ),
      );

      final parsedPicos = <ResumoPico>[];
      final downloaded = <ResumoPico>[];

      for (var i = 0; i < indice.croquis.length; i++) {
        final resumo = indice.croquis[i];
        final isStored = resultadosBaixados[i];
        final picoItem = resumo.paraResumoPico(
          baseUrl: baseUrl,
          isDownloaded: isStored,
        );
        parsedPicos.add(picoItem);
        if (isStored) {
          downloaded.add(picoItem);
        }
      }

      final ordenados = gerenciadorPrioridade.ordenarPorPrioridade(
        downloaded,
        priorityList,
      );

      final ordenadosCarregados = ordenados.map((picoItem) {
        final croquiReaproveitado = mapaBaixadosAtuais[picoItem.id]?.croqui;
        if (croquiReaproveitado == null) {
          return picoItem;
        }
        return picoItem.copyWith(
          croqui: croquiReaproveitado,
          pico: croquiReaproveitado.picos.isNotEmpty
              ? croquiReaproveitado.picos.first
              : null,
        );
      }).toList();

      for (final picoItem in ordenadosCarregados) {
        if (picoItem.croqui != null) {
          indexarMidiasDoCroqui(picoItem.id, picoItem.croqui!);
        }
      }

      await _recarregarMalhaEstrada();

      activeDataset.value = ConjuntoDadosCroqui(
        metadadosDisponiveis: indice.croquis,
        croquisBaixados: ordenadosCarregados
            .where((p) => p.croqui != null)
            .map((p) => p.croqui!)
            .toList(),
        picosDisponiveis: parsedPicos,
        picosBaixados: ordenadosCarregados,
      );
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        'Erro crítico em loadIndiceToMemory',
        error: e,
        stackTrace: stackTrace,
      );
      if (activeDataset.value == null) {
        loadEmpty();
      }
    }
  }

  void loadEmpty() {
    ConstrutorCaminhoTrajeto.limparCache();
    calculadoraDistanciaEstrada.value =
        const CalculadoraDistanciaEstrada.vazia();
    activeDataset.value = ConjuntoDadosCroqui.vazio();
  }

  Future<void> updateDatasetAfterDownload(String id) =>
      _enfileirarAtualizacaoDataset(() => _atualizarDatasetAposDownload(id));

  Future<void> _atualizarDatasetAposDownload(String id) async {
    ConstrutorCaminhoTrajeto.limparCache();
    final directory = await getApplicationDocumentsDirectory();
    final downloadsPath = editorDeCroqui.downloadsPath(directory.path);
    final croquiBaixado = await gerenciadorArquivosLocais.carregarCroqui(downloadsPath, id);
    if (croquiBaixado != null) {
      gerenciadorSessaoOnline.registrarCroquiOnline(id, croquiBaixado);
      indexarMidiasDoCroqui(id, croquiBaixado);
      if (!editorDeCroqui.isExperimentalMode.value) {
        _resolvedorCroqui.registrarUidOficialCroqui(id, croquiBaixado);
      }
    }
    gerenciadorTraducao.invalidarPico(id);
    await _refreshActiveDataset(croquisRecemCarregados: {id: ?croquiBaixado});
  }

  void invalidarCroquisObsoletos({
    Indice? oldIndice,
    Indice? novoIndice,
    List<String>? picosAtualizados,
    String? picoAbertoId,
  }) => ResolvedorHierarquicoCroqui.invalidarSessoesOnlineObsoletas(
    gerenciadorSessaoOnline: gerenciadorSessaoOnline,
    oldIndice: oldIndice,
    novoIndice: novoIndice,
    picosAtualizados: picosAtualizados,
    picoAbertoId: picoAbertoId,
  );

  bool isPicoDownloaded(String picoId) =>
      activeDataset.value?.picosBaixados.any((p) => p.id == picoId) ?? false;

  DateTime? obterDataAtualizacaoCroqui(String cragId) =>
      ResolvedorHierarquicoCroqui.obterDataAtualizacaoCroqui(
        cragId: cragId,
        indiceAtual: indiceData.value,
        datasetAtivo: activeDataset.value,
      );

  Future<void> updatePriorityAfterNavigation(String id) async {
    final directory = await getApplicationDocumentsDirectory();
    await gerenciadorPrioridade.atualizarPrioridade(directory.path, id);

    final atual = activeDataset.value;
    if (atual == null) return;

    final picosBaixadosAtuais = atual.picosBaixados;
    if (picosBaixadosAtuais.indexWhere((p) => p.id == id) <= 0) {
      return;
    }

    final priorityList = await gerenciadorPrioridade.obterListaPrioridade(
      directory.path,
    );
    final ordenados = gerenciadorPrioridade.ordenarPorPrioridade(
      picosBaixadosAtuais,
      priorityList,
    );

    activeDataset.value = ConjuntoDadosCroqui(
      metadadosDisponiveis: atual.metadadosDisponiveis,
      croquisBaixados: ordenados
          .where((p) => p.croqui != null)
          .map((p) => p.croqui!)
          .toList(),
      picosDisponiveis: atual.picosDisponiveis,
      picosBaixados: ordenados,
    );
  }

  String? obterUltimaOrigemResolucao(String id) =>
      _resolvedorCroqui.obterUltimaOrigemResolucao(id);

  /// Consulta em O(1) o `croqui_uid` (NanoID 14c) oficial associado a [picoId], isolado do Modo Experimental.
  String? obterCroquiUidPorPicoId(String picoId) =>
      _resolvedorCroqui.obterCroquiUidOficialPorPicoId(picoId);

  Future<Croqui?> getCroqui(String id, {bool indiceJaSincronizado = false}) {
    return _resolvedorCroqui.obterCroqui(
      id: id,
      indiceJaSincronizado: indiceJaSincronizado,
      proprietarioRepo: this,
      editorDeCroqui: editorDeCroqui,
      gerenciadorSessaoOnline: gerenciadorSessaoOnline,
      gerenciadorArquivosLocais: gerenciadorArquivosLocais,
      servicoCroquiOnline: servicoCroquiOnline,
      indexadorMidias: _indexadorMidias,
      obterIndiceAtual: () => indiceData.value,
      obterDatasetAtivo: () => activeDataset.value,
      aoVincularCroquiBaixadoEmMemoria: _vincularCroquiBaixadoEmMemoria,
    );
  }

  Future<bool> deleteCrag(String id) =>
      _enfileirarAtualizacaoDataset(() => _excluirCroquiLocal(id));

  Future<bool> _excluirCroquiLocal(String id) async {
    final directory = await getApplicationDocumentsDirectory();
    final downloadsPath = editorDeCroqui.downloadsPath(directory.path);
    final existenteEmMemoria = activeDataset.value?.picosBaixados
        .where((p) => p.id == id && p.croqui != null)
        .firstOrNull
        ?.croqui;
    final localCroqui =
        existenteEmMemoria ??
        await gerenciadorArquivosLocais.carregarCroqui(downloadsPath, id);
    if (localCroqui != null) {
      gerenciadorSessaoOnline.registrarCroquiOnline(id, localCroqui);
    }
    final sucesso = await gerenciadorArquivosLocais.excluirPico(downloadsPath, id);
    if (sucesso) {
      final dinamico = syncDinamicoService;
      if (dinamico != null && !editorDeCroqui.isExperimentalMode.value) {
        try {
          await dinamico.removerArtefatosOfflinePico(id);
        } catch (e, stackTrace) {
          AppLogger.instance.logError(
            '[DatasetRepo] Falha ao remover artefatos dinâmicos offline do pico $id',
            error: e,
            stackTrace: stackTrace,
          );
        }
      }
      await _refreshActiveDataset();
    }
    return sucesso;
  }

  Future<void> _refreshActiveDataset({
    Map<String, Croqui>? croquisRecemCarregados,
  }) async {
    final atual = activeDataset.value;
    if (atual == null) return;

    final currentAvailable = atual.picosDisponiveis;
    final directory = await getApplicationDocumentsDirectory();
    final docsPath = directory.path;
    final downloadsPath = editorDeCroqui.downloadsPath(docsPath);

    final mapaCroquisEmMemoria = <String, Croqui>{
      for (final p in atual.picosBaixados)
        if (p.croqui != null) p.id: p.croqui!,
      ...?croquisRecemCarregados,
    };

    final resultadosBaixados = await Future.wait(
      currentAvailable.map(
        (pico) => gerenciadorArquivosLocais.verificarPicoBaixado(downloadsPath, pico.id),
      ),
    );
    final updatedAvailable = <ResumoPico>[];
    final updatedDownloaded = <ResumoPico>[];
    for (var i = 0; i < currentAvailable.length; i++) {
      final isStored = resultadosBaixados[i];
      final atualizado = currentAvailable[i].copyWith(isDownloaded: isStored);
      updatedAvailable.add(atualizado);
      if (isStored) updatedDownloaded.add(atualizado);
    }
    if (croquisRecemCarregados != null) {
      final idsPresentes = updatedAvailable.map((p) => p.id).toSet();
      for (final entry in croquisRecemCarregados.entries) {
        if (!idsPresentes.contains(entry.key)) {
          final sintetico = entry.value.paraResumoPico();
          updatedAvailable.add(sintetico);
          updatedDownloaded.add(sintetico);
        }
      }
    }
    final priorityList = await gerenciadorPrioridade.obterListaPrioridade(docsPath);
    final ordenados = gerenciadorPrioridade.ordenarPorPrioridade(updatedDownloaded, priorityList);

    final ordenadosCarregados = ordenados.map((p) {
      final croquiMemoria = mapaCroquisEmMemoria[p.id];
      if (croquiMemoria == null) return p;
      return p.copyWith(
        croqui: croquiMemoria,
        pico: croquiMemoria.picos.isNotEmpty ? croquiMemoria.picos.first : null,
      );
    }).toList();

    activeDataset.value = ConjuntoDadosCroqui(
      metadadosDisponiveis: atual.metadadosDisponiveis,
      croquisBaixados: ordenadosCarregados
          .where((p) => p.croqui != null)
          .map((p) => p.croqui!)
          .toList(),
      picosDisponiveis: updatedAvailable,
      picosBaixados: ordenadosCarregados,
    );
  }

  void _vincularCroquiBaixadoEmMemoria(String id, Croqui croqui) {
    if (!editorDeCroqui.isExperimentalMode.value) {
      _resolvedorCroqui.registrarUidOficialCroqui(id, croqui);
    }
    final atual = activeDataset.value;
    if (atual == null || !atual.picosBaixados.any((p) => p.id == id)) return;

    final picoExtraido = croqui.picos.isNotEmpty ? croqui.picos.first : null;
    final novosBaixados = atual.picosBaixados
        .map((p) => p.id != id ? p : p.copyWith(croqui: croqui, pico: picoExtraido))
        .toList();
    final novosDisponiveis = atual.picosDisponiveis
        .map((p) => p.id != id ? p : p.copyWith(croqui: croqui, pico: picoExtraido))
        .toList();

    activeDataset.value = ConjuntoDadosCroqui(
      metadadosDisponiveis: atual.metadadosDisponiveis,
      croquisBaixados: novosBaixados.where((p) => p.croqui != null).map((p) => p.croqui!).toList(),
      picosDisponiveis: novosDisponiveis,
      picosBaixados: novosBaixados,
    );
  }

  Future<void> updatePicoMetadata(
    String id,
    ResumoPico picoData,
    String docsPath, {
    Croqui? parsedPico,
  }) async {
    final downloadsPath = editorDeCroqui.downloadsPath(docsPath);
    final atualizado = await extratorMetadados.carregarMetadadosLocais(
      pico: picoData,
      downloadsPath: downloadsPath,
      baseUrl: editorDeCroqui.activeBaseUrl,
      parsedCroqui: parsedPico,
    );

    if (parsedPico != null) {
      gerenciadorSessaoOnline.registrarCroquiOnline(id, parsedPico);
      indexarMidiasDoCroqui(id, parsedPico);
      if (!editorDeCroqui.isExperimentalMode.value) {
        _resolvedorCroqui.registrarUidOficialCroqui(id, parsedPico);
      }
    }

    final atual = activeDataset.value;
    if (atual != null) {
      final novosDisponiveis = atual.availablePicos
          .map((p) => p.id == id ? atualizado : p)
          .toList();
      final novosBaixados = atual.downloadedPicos
          .map((p) => p.id == id ? atualizado : p)
          .toList();
      if (!novosBaixados.any((p) => p.id == id) &&
          (atualizado.isDownloaded || parsedPico != null)) {
        novosBaixados.add(atualizado);
      }

      final novosCroquisBaixados = [...atual.croquisBaixados];
      final croquiFinal = atualizado.croqui ?? parsedPico;
      if (croquiFinal != null &&
          !novosCroquisBaixados.any((c) => c.id == id)) {
        novosCroquisBaixados.add(croquiFinal);
      }

      activeDataset.value = atual.copyWith(
        croquisBaixados: novosCroquisBaixados,
        picosDisponiveis: novosDisponiveis,
        picosBaixados: novosBaixados,
      );
    }
  }

  void triggerHomeReset() => homeResetTrigger.value++;
}

typedef RepositorioDataset = DatasetRepository;
