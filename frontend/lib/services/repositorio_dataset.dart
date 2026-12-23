// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/services.dart';
import '../aresta_api/proto/generated/indice.pb.dart';
import '../aresta_api/proto/generated/croqui.pb.dart';
import '../idioma/controlador_idioma_app.dart';
import 'editor_croqui.dart';
import 'firebase/app_logger.dart';
import '../utils/calculadora_distancia_estrada.dart';
import '../utils/construtor_caminho_trajeto.dart';

import 'dataset/modelos/conjunto_dados_croqui.dart';
import 'dataset/modelos/metadados_indice.dart';
import 'dataset/modelos/resumo_pico.dart';
import 'dataset/armazenamento/gerenciador_prioridade_picos.dart';
import 'dataset/armazenamento/gerenciador_arquivos_locais.dart';
import 'dataset/armazenamento/extrator_assets_preload.dart';
import 'dataset/metadados/extrator_metadados_croqui.dart';
import 'dataset/sessao_online/gerenciador_sessao_online.dart';
import 'catalogo/repositorio_catalogo.dart';
import 'dataset/normalizador_croqui.dart';
import 'http/servico_croqui_online.dart';
import 'http/sync_dinamico_service.dart';
import 'http/sync_service.dart';
import 'traducao/gerenciador_traducao_croqui.dart';

export 'catalogo/repositorio_catalogo.dart';
export '../utils/calculadora_distancia_estrada.dart';
export 'dataset/modelos/conjunto_dados_croqui.dart';
export 'dataset/modelos/resumo_pico.dart';
export 'dataset/modelos/estatisticas_pico.dart';
export 'dataset/armazenamento/gerenciador_prioridade_picos.dart';
export 'dataset/armazenamento/gerenciador_arquivos_locais.dart';
export 'dataset/armazenamento/extrator_assets_preload.dart';
export 'dataset/metadados/extrator_metadados_croqui.dart';
export 'dataset/sessao_online/gerenciador_sessao_online.dart';
export 'http/servico_croqui_online.dart';
export 'traducao/gerenciador_traducao_croqui.dart';

/// Gerenciador central e repositório de dados de escalada do aplicativo.
///
/// Atua como fachada orquestradora para armazenamento local, pré-carregamento,
/// metadados, sessões de exploração online e priorização de picos.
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
  })  : gerenciadorPrioridade =
            gerenciadorPrioridade ?? GerenciadorPrioridadePicos(),
        gerenciadorArquivosLocais =
            gerenciadorArquivosLocais ?? GerenciadorArquivosLocais(),
        extratorAssets = extratorAssets ?? ExtratorAssetsPreload(),
        extratorMetadados = extratorMetadados ?? ExtratorMetadadosCroqui(),
        gerenciadorSessaoOnline =
            gerenciadorSessaoOnline ??= GerenciadorSessaoOnline(),
        servicoCroquiOnline = servicoCroquiOnline ??
            ServicoCroquiOnline(
              sessaoOnline: gerenciadorSessaoOnline,
              verificarPicoBaixado: (id) => _instance?.isPicoDownloaded(id) ?? false,
              verificarLiveReloadAtivo: () => editorDeCroqui.isLiveReloadConectado,
            ),
        repositorioCatalogo = repositorioCatalogo ??
            RepositorioCatalogo(
              provedorCaminhoBanco: () async {
                final directory = await getApplicationDocumentsDirectory();
                return editorDeCroqui.catalogoPath(directory.path);
              },
            ) {
    _instance = this;
    this.gerenciadorTraducao = gerenciadorTraducao ??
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
            final (caminhoRelativo, _) = _obterCaminhoEChecksumDoIndice(picoId);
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
    AppLogger.instance.logInfo('[DatasetRepo] Modo alterado detectado. Recarregando índice...');
    gerenciadorSessaoOnline.limparTudo();
    gerenciadorTraducao.limparTudo();
    _tabelaSha256PorPico.clear();
    repositorioCatalogo.fechar();
    init();
  }

  // ===========================================================================
  // SECTION: Estado e Notificadores
  // ===========================================================================

  /// Notifica a interface do usuário sobre mudanças nos picos disponíveis e baixados.
  final ValueNotifier<ConjuntoDadosCroqui?> activeDataset = ValueNotifier(null);

  /// Armazena a estrutura completa do [Indice] em memória.
  final ValueNotifier<Indice?> indiceData = ValueNotifier(null);

  /// Disparo para reiniciar a visualização do carrossel da Home.
  final ValueNotifier<int> homeResetTrigger = ValueNotifier(0);

  /// Notificador reativo emitindo o nome ou identificador de um croqui online que acabou de ser atualizado para exibição na UI.
  final ValueNotifier<String?> notificadorCroquiAtualizado = ValueNotifier(null);

  /// Calculadora reativa de distância rodoviária carregada a partir da malha do `catalogo.db`.
  final ValueNotifier<CalculadoraDistanciaEstrada> calculadoraDistanciaEstrada =
      ValueNotifier<CalculadoraDistanciaEstrada>(
    const CalculadoraDistanciaEstrada.vazia(),
  );

  /// Emite notificação para a interface exibir aviso amigável de que um croqui online foi atualizado.
  void notificarCroquiOnlineAtualizadoNaUI(String nomeOuId) {
    notificadorCroquiAtualizado.value = nomeOuId;
  }

  /// Notifica a interface do usuário e re-indexa mídias quando um croqui em sessão online é atualizado.
  ///
  /// Garante que novos hashes SHA-256 sejam conhecidos pelo provedor de imagem e que o
  /// [PageListenableBuilder] reconstrua as páginas ativas com a versão mais recente em memória.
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

  /// Tabela de dispersão interna indexando caminhos de mídias por pico: [picoId] -> {[caminho] -> [checksumSha256]}.
  final Map<String, Map<String, String>> _tabelaSha256PorPico = {};

  /// Indexa os arquivos externos de um [Croqui] para consultas O(1) de checksum SHA-256.
  void indexarMidiasDoCroqui(String picoId, Croqui croqui) {
    if (picoId.isEmpty) return;
    final mapaPico = _tabelaSha256PorPico.putIfAbsent(picoId, () => {});
    for (final ext in croqui.arquivosExternos) {
      if (ext.hasChecksumSha256() && ext.checksumSha256.isNotEmpty) {
        String limpo = ext.caminho.trim().replaceAll(r'\', '/');
        while (limpo.startsWith('./')) {
          limpo = limpo.substring(2);
        }
        while (limpo.startsWith('/')) {
          limpo = limpo.substring(1);
        }
        mapaPico[limpo] = ext.checksumSha256;
        mapaPico[ext.caminho] = ext.checksumSha256;
        mapaPico['./$limpo'] = ext.checksumSha256;
        mapaPico['/$limpo'] = ext.checksumSha256;
        final barraInvertida = limpo.replaceAll('/', r'\');
        mapaPico[barraInvertida] = ext.checksumSha256;
        mapaPico[r'.\' + barraInvertida] = ext.checksumSha256;

        final nomeArquivo = limpo.split('/').last;
        if (nomeArquivo.isNotEmpty) {
          mapaPico[nomeArquivo] = ext.checksumSha256;
        }
      }
    }
  }

  static String? _buscarEmMapaMidia(
    Map<String, String>? mapa,
    String caminhoLimpo,
  ) {
    if (mapa == null) return null;
    if (mapa.containsKey(caminhoLimpo)) return mapa[caminhoLimpo];
    final nomeArquivo = caminhoLimpo.split('/').last;
    return nomeArquivo.isNotEmpty ? mapa[nomeArquivo] : null;
  }

  /// Retorna o checksum SHA-256 pré-indexado O(1) para uma mídia de croqui ou thumbnail.
  ///
  /// Caso o pico esteja em uma sessão online ativa e ainda não indexado,
  /// o croqui online é consultado e indexado dinamicamente.
  String? obterSha256DaMidia(String picoId, String caminho) {
    if (picoId.isEmpty || caminho.isEmpty) return null;

    String caminhoLimpo = caminho.trim().replaceAll(r'\', '/');
    while (caminhoLimpo.startsWith('./')) {
      caminhoLimpo = caminhoLimpo.substring(2);
    }
    while (caminhoLimpo.startsWith('/')) {
      caminhoLimpo = caminhoLimpo.substring(1);
    }

    final hashPreIndexado =
        _buscarEmMapaMidia(_tabelaSha256PorPico[picoId], caminhoLimpo);
    if (hashPreIndexado != null) {
      return hashPreIndexado;
    }

    // Fallback: Consulta o índice em memória para thumbnails globais do catálogo
    final indice = indiceData.value;
    if (indice != null) {
      for (final r in indice.croquis) {
        if (r.id == picoId &&
            r.hasChecksumSha256Thumbnail() &&
            r.checksumSha256Thumbnail.isNotEmpty) {
          final thumbHash = r.checksumSha256Thumbnail;
          final mapa = _tabelaSha256PorPico.putIfAbsent(picoId, () => {});
          mapa['thumbnails/$picoId.webp'] = thumbHash;
          mapa['$picoId.webp'] = thumbHash;

          if (caminhoLimpo.startsWith('thumbnails/') ||
              caminhoLimpo.contains('/thumbnails/') ||
              caminhoLimpo == '$picoId.webp' ||
              caminhoLimpo.endsWith('/$picoId.webp')) {
            return thumbHash;
          }
        }
      }
    }

    // Fallback: Sessão online ativa
    final croquiOnline = gerenciadorSessaoOnline.obterCroquiOnline(picoId);
    if (croquiOnline != null) {
      indexarMidiasDoCroqui(picoId, croquiOnline);
      final hashOnline =
          _buscarEmMapaMidia(_tabelaSha256PorPico[picoId], caminhoLimpo);
      if (hashOnline != null) return hashOnline;
    }

    // Fallback: Croqui baixado presente no activeDataset
    final picosBaixados = activeDataset.value?.picosBaixados;
    if (picosBaixados != null) {
      for (final picoData in picosBaixados) {
        if (picoData.id == picoId && picoData.croqui != null) {
          indexarMidiasDoCroqui(picoId, picoData.croqui!);
          return _buscarEmMapaMidia(_tabelaSha256PorPico[picoId], caminhoLimpo);
        }
      }
    }

    return null;
  }

  // ===========================================================================
  // SECTION: Inicialização e Carregamento
  // ===========================================================================

  Future<void>? _currentInitFuture;

  /// Inicializa o repositório carregando o índice a partir do armazenamento local ou preload.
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

  /// Converte os resumos de [Indice] em estruturas mapeadas para a interface.
  Future<void> loadIndiceToMemory(Indice indice) async {
    indiceData.value = indice;
    for (var resumo in indice.croquis) {
      if (resumo.hasChecksumSha256Thumbnail() &&
          resumo.checksumSha256Thumbnail.isNotEmpty) {
        final mapaPico = _tabelaSha256PorPico.putIfAbsent(resumo.id, () => {});
        final thumbHash = resumo.checksumSha256Thumbnail;
        mapaPico['thumbnails/${resumo.id}.webp'] = thumbHash;
        mapaPico['${resumo.id}.webp'] = thumbHash;
      }
    }
    try {
      final directory = await getApplicationDocumentsDirectory();
      final docsPath = directory.path;
      final downloadsPath = editorDeCroqui.downloadsPath(docsPath);
      final List<String> priorityList =
          await gerenciadorPrioridade.obterListaPrioridade(docsPath);

      final mapaBaixadosAtuais = <String, ResumoPico>{
        for (final p in activeDataset.value?.picosBaixados ?? const <ResumoPico>[])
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

      final List<ResumoPico> parsedPicos = [];
      final List<ResumoPico> downloaded = [];

      for (int i = 0; i < indice.croquis.length; i++) {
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

      final ordenados =
          gerenciadorPrioridade.ordenarPorPrioridade(downloaded, priorityList);

      final List<ResumoPico> ordenadosCarregados = ordenados.map((picoItem) {
        final existente = mapaBaixadosAtuais[picoItem.id];
        final Croqui? croquiReaproveitado = existente?.croqui;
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

  /// Limpa os dados em memória definindo listas vazias.
  void loadEmpty() {
    ConstrutorCaminhoTrajeto.limparCache();
    calculadoraDistanciaEstrada.value =
        const CalculadoraDistanciaEstrada.vazia();
    activeDataset.value = ConjuntoDadosCroqui.vazio();
  }

  /// Atualiza o conjunto de dados após a conclusão de um download permanente.
  ///
  /// Preserva a navegação ativa carregando o croqui recém-baixado do armazenamento local
  /// e atualizando-o no [gerenciadorSessaoOnline], garantindo que o usuário permaneça
  /// no croqui sem interrupções ou fechamento inesperado da tela.
  Future<void> updateDatasetAfterDownload(String id) async {
    ConstrutorCaminhoTrajeto.limparCache();
    final directory = await getApplicationDocumentsDirectory();
    final downloadsPath = editorDeCroqui.downloadsPath(directory.path);
    final croquiBaixado =
        await gerenciadorArquivosLocais.carregarCroqui(downloadsPath, id);
    if (croquiBaixado != null) {
      gerenciadorSessaoOnline.registrarCroquiOnline(id, croquiBaixado);
      indexarMidiasDoCroqui(id, croquiBaixado);
    }
    gerenciadorTraducao.invalidarPico(id);
    await _refreshActiveDataset(
      croquisRecemCarregados: {
        id: ?croquiBaixado,
      },
    );
  }

  /// Invalida caches em memória de traçados gráficos e expurga croquis da sessão online
  /// que estejam obsoletos em relação ao [novoIndice] ou à lista de [picosAtualizados].
  ///
  /// Executa três ações defensivas essenciais:
  /// 1. Limpa o cache estático de [Path] e traçados de viewport em [ConstrutorCaminhoTrajeto].
  /// 2. Identifica e expurga instâncias defasadas de [Croqui] mantidas no [gerenciadorSessaoOnline].
  /// 3. Preserva a sessão de qualquer pico cujo identificador seja igual a [picoAbertoId],
  ///    garantindo que o usuário não tenha sua navegação ativa interrompida abruptamente.
  void invalidarCroquisObsoletos({
    Indice? oldIndice,
    Indice? novoIndice,
    List<String>? picosAtualizados,
    String? picoAbertoId,
  }) {
    ConstrutorCaminhoTrajeto.limparCache();

    final idsParaRemover = <String>{};

    if (picosAtualizados != null) {
      idsParaRemover.addAll(picosAtualizados);
    }

    if (novoIndice != null) {
      final mapaNovosChecksums = {
        for (final r in novoIndice.croquis) r.id: r.checksumSha256Croqui,
      };

      for (final id in gerenciadorSessaoOnline.croquisEmMemoria.keys) {
        final novoChecksum = mapaNovosChecksums[id];
        if (novoChecksum == null) {
          // Pico removido do catálogo
          idsParaRemover.add(id);
        } else {
          final checksumMemoria = gerenciadorSessaoOnline.obterChecksum(id);
          if (checksumMemoria != null && checksumMemoria.isNotEmpty) {
            if (checksumMemoria != novoChecksum) {
              idsParaRemover.add(id);
            }
          } else if (oldIndice != null) {
            final oldResumo = oldIndice.croquis.where((c) => c.id == id).firstOrNull;
            if (oldResumo != null && oldResumo.checksumSha256Croqui != novoChecksum) {
              idsParaRemover.add(id);
            }
          }
        }
      }
    }

    for (final id in idsParaRemover) {
      if (id != picoAbertoId) {
        gerenciadorSessaoOnline.removerSessao(id);
      }
    }
  }

  /// Retorna se o pico com [picoId] está baixado no armazenamento local.
  bool isPicoDownloaded(String picoId) {
    return activeDataset.value?.picosBaixados.any((p) => p.id == picoId) ?? false;
  }

  /// Retorna a data e hora ([DateTime]) da última atualização do croqui [cragId]
  /// com base nos dados do índice (indice.binarypb) ou do dataset ativo.
  DateTime? obterDataAtualizacaoCroqui(String cragId) {
    // 1. Tenta obter diretamente do Indice Protobuf em memória
    final croquis = indiceData.value?.croquis;
    if (croquis != null) {
      for (final resumo in croquis) {
        if (resumo.id == cragId && resumo.hasTimestampUpdate()) {
          return resumo.timestampUpdate.toDateTime().toLocal();
        }
      }
    }

    // 2. Fallback para activeDataset (picosDisponiveis / picosBaixados)
    final dataset = activeDataset.value;
    if (dataset != null) {
      for (final p in [...dataset.picosDisponiveis, ...dataset.picosBaixados]) {
        if (p.id == cragId && p.dataUpdate != null) {
          final dt = DateTime.tryParse(p.dataUpdate.toString());
          if (dt != null) return dt.toLocal();
        }
      }
    }

    return null;
  }


  // ===========================================================================
  // SECTION: Prioridade e Navegação
  // ===========================================================================

  /// Atualiza a prioridade do [id] após a navegação do usuário, reordenando em memória
  /// as coleções de croquis baixados caso a posição do pico tenha sido alterada.
  Future<void> updatePriorityAfterNavigation(String id) async {
    final directory = await getApplicationDocumentsDirectory();
    await gerenciadorPrioridade.atualizarPrioridade(directory.path, id);

    final atual = activeDataset.value;
    if (atual == null) return;

    final picosBaixadosAtuais = atual.picosBaixados;
    final indiceAtual = picosBaixadosAtuais.indexWhere((p) => p.id == id);
    if (indiceAtual <= 0) {
      return;
    }

    final priorityList =
        await gerenciadorPrioridade.obterListaPrioridade(directory.path);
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

  // ===========================================================================
  // SECTION: Consulta de Croqui (Hierarquia Estrita de 4 Etapas)
  // ===========================================================================

  /// Registro da camada da hierarquia que atendeu a última chamada a [getCroqui] por pico
  /// (`'memoria'`, `'offline'`, `'temp_cache'` ou `'cdn_online'`).
  final Map<String, String> _ultimaOrigemResolucaoPorPico = {};

  /// Retorna a camada que serviu o croqui na última chamada a [getCroqui] para [id].
  String? obterUltimaOrigemResolucao(String id) =>
      _ultimaOrigemResolucaoPorPico[id];

  /// Localiza o caminho relativo e o checksum SHA-256 de [id] no índice em memória
  /// ou nos metadados disponíveis do dataset ativo.
  (String?, String?) _obterCaminhoEChecksumDoIndice(String id) {
    String? caminhoRelativo;
    String? checksum;

    final indice = indiceData.value;
    if (indice != null) {
      for (final r in indice.croquis) {
        if (r.id == id) {
          caminhoRelativo = r.caminhoRelativo;
          checksum = r.checksumSha256Croqui;
          break;
        }
      }
    }

    if (caminhoRelativo == null || caminhoRelativo.isEmpty) {
      try {
        final meta = activeDataset.value?.metadadosDisponiveis
            .firstWhere((m) => m.id == id);
        if (meta != null) {
          caminhoRelativo = meta.caminhoRelativo;
          checksum = meta.checksumSha256Croqui.isNotEmpty
              ? meta.checksumSha256Croqui
              : checksum;
        }
      } catch (_) {}
    }

    return (caminhoRelativo, checksum);
  }

  /// Recupera o [Croqui] completo de um pico seguindo a hierarquia estrita de quatro etapas:
  /// 1. Memória RAM (Sessão Online ativa)
  /// 2. Armazenamento permanente (`/downloads/<picoId>/compilado.binarypb`)
  /// 3. Cache volátil (`/temp_cache/<picoId>/compilado.binarypb.<sha256>`)
  /// 4. Rede remota (Sincroniza o índice via [SyncService.syncIndex] se [indiceJaSincronizado]
  ///    for `false` e baixa da CDN com `?v=<sha256>`)
  Future<Croqui?> getCroqui(
    String id, {
    bool indiceJaSincronizado = false,
  }) async {
    // 1. Memória RAM (Sessão Online ativa ou já carregado em picosBaixados)
    final emMemoria = gerenciadorSessaoOnline.obterCroquiOnline(id);
    if (emMemoria != null) {
      _ultimaOrigemResolucaoPorPico[id] = 'memoria';
      indexarMidiasDoCroqui(id, emMemoria);
      return emMemoria;
    }

    final baixadoEmMemoria = activeDataset.value?.picosBaixados
        .where((p) => p.id == id && p.croqui != null)
        .firstOrNull
        ?.croqui;
    if (baixadoEmMemoria != null) {
      _ultimaOrigemResolucaoPorPico[id] = 'offline';
      indexarMidiasDoCroqui(id, baixadoEmMemoria);
      return baixadoEmMemoria;
    }

    final directory = await getApplicationDocumentsDirectory();
    final downloadsPath = editorDeCroqui.downloadsPath(directory.path);

    // 2. Disco permanente (/downloads)
    final localCroqui =
        await gerenciadorArquivosLocais.carregarCroqui(downloadsPath, id);
    if (localCroqui != null) {
      _ultimaOrigemResolucaoPorPico[id] = 'offline';
      indexarMidiasDoCroqui(id, localCroqui);
      _vincularCroquiBaixadoEmMemoria(id, localCroqui);
      return localCroqui;
    }

    // Localiza o resumo correspondente no índice para obter o checksum cadastrado
    var (caminhoRelativo, checksum) = _obterCaminhoEChecksumDoIndice(id);

    // 3. Cache volátil (/temp_cache/<picoId>/compilado.binarypb.<sha256>)
    if (checksum != null && checksum.isNotEmpty) {
      final caminhoCache = await servicoCroquiOnline.obterDiretorioCache();
      final arquivoCache =
          File('$caminhoCache/$id/compilado.binarypb.$checksum');
      if (await arquivoCache.exists()) {
        try {
          final bytes = await arquivoCache.readAsBytes();
          final croquiCache = NormalizadorCroqui.deBuffer(bytes);
          _ultimaOrigemResolucaoPorPico[id] = 'temp_cache';
          gerenciadorSessaoOnline.registrarCroquiOnline(
            id,
            croquiCache,
            checksumSha256: checksum,
          );
          indexarMidiasDoCroqui(id, croquiCache);
          return croquiCache;
        } catch (e, stackTrace) {
          AppLogger.instance.logError(
            '[DatasetRepo] Erro ao carregar croqui do cache volátil para $id',
            error: e,
            stackTrace: stackTrace,
          );
        }
      }
    }

    // 4. Rede remota (CDN com ?v=<sha256> em 1 RTT + syncIndex em background)
    final syncAtivo = SyncService.instance;
    final podeSincronizarIndice = !indiceJaSincronizado &&
        syncAtivo != null &&
        identical(syncAtivo.datasetRepository, this);

    // Fallback: se o índice já estiver carregado em memória mas o pico ainda não constar nele,
    // sincroniza o índice antes de tentar o download remoto.
    if ((caminhoRelativo == null || caminhoRelativo.isEmpty) &&
        indiceData.value != null &&
        podeSincronizarIndice) {
      await syncAtivo.syncIndex();
      if (syncAtivo.syncStatus.value == SyncStatus.offline) {
        return null;
      }
      indiceJaSincronizado = true;
      (caminhoRelativo, checksum) = _obterCaminhoEChecksumDoIndice(id);
    }

    if (caminhoRelativo != null && caminhoRelativo.isNotEmpty) {
      final queryParam =
          (checksum != null && checksum.isNotEmpty) ? '?v=$checksum' : '';
      final baseUrl =
          SyncService.baseUrlOverride ?? editorDeCroqui.activeBaseUrl;
      final url = '$baseUrl/$caminhoRelativo$queryParam';
      final croquiRemoto = await servicoCroquiOnline.carregarCroquiRemoto(
        url,
        picoId: id,
        checksumSha256: checksum,
      );
      if (croquiRemoto != null) {
        if (!indiceJaSincronizado && podeSincronizarIndice) {
          unawaited(syncAtivo.syncIndex());
        }
        _ultimaOrigemResolucaoPorPico[id] = 'cdn_online';
        gerenciadorSessaoOnline.registrarCroquiOnline(
          id,
          croquiRemoto,
          etag: gerenciadorSessaoOnline.obterEtag(id),
          checksumSha256: gerenciadorSessaoOnline.obterChecksum(id) ?? checksum,
        );
        indexarMidiasDoCroqui(id, croquiRemoto);
        return croquiRemoto;
      }
    }

    return null;
  }


  /// Exclui um pico do armazenamento permanente e atualiza a interface.
  Future<bool> deleteCrag(String id) async {
    final directory = await getApplicationDocumentsDirectory();
    final downloadsPath = editorDeCroqui.downloadsPath(directory.path);

    // Se o croqui existia localmente, preserva em memória na sessão online
    // para permitir transição suave caso o usuário esteja navegando nele.
    final existenteEmMemoria = activeDataset.value?.picosBaixados
        .where((p) => p.id == id && p.croqui != null)
        .firstOrNull
        ?.croqui;
    final localCroqui = existenteEmMemoria ??
        await gerenciadorArquivosLocais.carregarCroqui(downloadsPath, id);
    if (localCroqui != null) {
      gerenciadorSessaoOnline.registrarCroquiOnline(id, localCroqui);
    }

    final sucesso =
        await gerenciadorArquivosLocais.excluirPico(downloadsPath, id);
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

  /// Reavalia o estado de download dos picos e emite novo estado para a UI,
  /// preservando instâncias de [Croqui] já carregadas em memória.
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
        (pico) => gerenciadorArquivosLocais.verificarPicoBaixado(
          downloadsPath,
          pico.id,
        ),
      ),
    );

    final List<ResumoPico> updatedAvailable = [];
    final List<ResumoPico> updatedDownloaded = [];
    for (int i = 0; i < currentAvailable.length; i++) {
      final pico = currentAvailable[i];
      final bool isStored = resultadosBaixados[i];

      final atualizado = pico.copyWith(isDownloaded: isStored);
      updatedAvailable.add(atualizado);
      if (isStored) {
        updatedDownloaded.add(atualizado);
      }
    }

    final List<String> priorityList =
        await gerenciadorPrioridade.obterListaPrioridade(docsPath);
    final ordenados = gerenciadorPrioridade.ordenarPorPrioridade(
        updatedDownloaded, priorityList);

    final List<ResumoPico> ordenadosCarregados = ordenados.map((p) {
      final croquiMemoria = mapaCroquisEmMemoria[p.id];
      if (croquiMemoria == null) {
        return p;
      }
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

  /// Vincula em memória o [croqui] recém-carregado sob demanda ao [ResumoPico]
  /// correspondente em [activeDataset], evitando releituras de disco subsequentes.
  void _vincularCroquiBaixadoEmMemoria(String id, Croqui croqui) {
    final atual = activeDataset.value;
    if (atual == null) return;
    if (!atual.picosBaixados.any((p) => p.id == id)) return;

    final picoExtraido =
        croqui.picos.isNotEmpty ? croqui.picos.first : null;
    final novosBaixados = atual.picosBaixados.map((p) {
      if (p.id != id) return p;
      return p.copyWith(croqui: croqui, pico: picoExtraido);
    }).toList();
    final novosDisponiveis = atual.picosDisponiveis.map((p) {
      if (p.id != id) return p;
      return p.copyWith(croqui: croqui, pico: picoExtraido);
    }).toList();
    final novosCroquisBaixados = novosBaixados
        .where((p) => p.croqui != null)
        .map((p) => p.croqui!)
        .toList();

    activeDataset.value = ConjuntoDadosCroqui(
      metadadosDisponiveis: atual.metadadosDisponiveis,
      croquisBaixados: novosCroquisBaixados,
      picosDisponiveis: novosDisponiveis,
      picosBaixados: novosBaixados,
    );
  }

  /// Auxiliar para carregar e atualizar metadados locais de um [ResumoPico].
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
    }

    final atual = activeDataset.value;
    if (atual != null) {
      final novosDisponiveis =
          atual.availablePicos.map((p) => p.id == id ? atualizado : p).toList();
      final novosBaixados =
          atual.downloadedPicos.map((p) => p.id == id ? atualizado : p).toList();
      if (!novosBaixados.any((p) => p.id == id) &&
          (atualizado.isDownloaded || parsedPico != null)) {
        novosBaixados.add(atualizado);
      }

      final novosCroquisBaixados = [...atual.croquisBaixados];
      final croquiFinal = atualizado.croqui ?? parsedPico;
      if (croquiFinal != null && !novosCroquisBaixados.any((c) => c.id == id)) {
        novosCroquisBaixados.add(croquiFinal);
      }

      activeDataset.value = atual.copyWith(
        croquisBaixados: novosCroquisBaixados,
        picosDisponiveis: novosDisponiveis,
        picosBaixados: novosBaixados,
      );
    }
  }

  /// Dispara a notificação de reset visual na página Home.
  void triggerHomeReset() {
    homeResetTrigger.value++;
  }
}

/// Alias em português brasileiro para [DatasetRepository].
typedef RepositorioDataset = DatasetRepository;

