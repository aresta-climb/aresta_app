// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:feedback/feedback.dart';
import 'package:flutter/material.dart';

import 'package:frontend/application_managers/feedback/caso_uso_enviar_feedback.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/navigation/localizador_destino_uid.dart';
import 'package:frontend/navigation/servico_navegacao_deep_link.dart';
import 'package:frontend/navigation/gerenciador_deep_links.dart';
import 'package:frontend/navigation/arvore_navegacao.dart';
import 'package:frontend/navigation/construtor_view_arvore.dart';
import 'package:frontend/navigation/funcoes_navegacao.dart';
import 'package:frontend/pages/explorar.dart';
import 'package:frontend/pages/comunidade.dart';
import 'package:frontend/pages/home.dart';
import 'package:frontend/pages/meus_croquis.dart';
import 'package:frontend/pages/perfil.dart';
import 'package:frontend/data/modelos/perfil_escalador.dart';
import 'package:frontend/services/autenticacao/servico_autenticacao.dart';
import 'package:frontend/services/caderneta/repositorio_caderneta.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/idioma/tradutor_app.dart';
import 'package:frontend/theme/cores_app.dart';
import 'package:frontend/view/function_library/biblioteca_funcoes_comuns.dart';
import 'package:frontend/view/view_models/explorar_view_model.dart';
import 'package:frontend/view/view_models/home_view_model.dart';
import 'package:frontend/view/view_models/meus_croquis_view_model.dart';
import 'package:frontend/widgets/bottom_sheets/modal_croqui_sem_conexao.dart';

/// O ponto de entrada principal para a navegação do aplicativo.
///
/// Orquestra a árvore de navegação reativa ([TreeNavigationController]), mantendo as abas
/// principais (Home, Browse, Meus Croquis, Comunidade) em um [IndexedStack] persistente
/// e empilhando telas e modais filhos de forma declarativa e resiliente a vazamentos de memória.
class TreeNavigationWrapper extends StatefulWidget {
  final DatasetRepository datasetRepo;
  final SyncService syncService;
  final TreeNavigationController? treeController;
  final GerenciadorDeepLinks? gerenciadorDeepLinks;
  final Uri? linkInicialProcessado;
  final String? mensagemAvisoInicial;
  final ItemCatalogoBusca? itemSemConexaoInicial;
  final Widget? child; // Utilizado puramente para injeção em testes

  const TreeNavigationWrapper({
    super.key,
    required this.datasetRepo,
    required this.syncService,
    this.treeController,
    this.gerenciadorDeepLinks,
    this.linkInicialProcessado,
    this.mensagemAvisoInicial,
    this.itemSemConexaoInicial,
    this.child,
  });

  static final GlobalKey<TreeNavigationWrapperState> navKey =
      GlobalKey<TreeNavigationWrapperState>();

  /// Permite que widgets filhos acessem o estado do Wrapper de forma segura.
  // ignore: unreachable_from_main
  static TreeNavigationWrapperState? maybeOf(BuildContext context) {
    return context.findAncestorStateOfType<TreeNavigationWrapperState>();
  }

  /// Permite que widgets filhos acessem o estado do Wrapper.
  // ignore: unreachable_from_main
  static TreeNavigationWrapperState of(BuildContext context) {
    return context.findAncestorStateOfType<TreeNavigationWrapperState>()!;
  }

  @override
  State<TreeNavigationWrapper> createState() => TreeNavigationWrapperState();

  /// Usado para atalhos do bottom nav
  static void switchTab(int index) {
    navKey.currentState?._onItemTapped(index);
  }

  /// Retorna o controlador de navegação atual (útil para extrair a árvore de navegação globalmente)
  // ignore: unreachable_from_main
  static TreeNavigationController? get currentTreeController =>
      navKey.currentState?.treeController;
}

class TreeNavigationWrapperState extends State<TreeNavigationWrapper> {
  late final TreeNavigationController treeController;
  late final DeepLinkNavigatorService deepLinkNavigator;
  late final GerenciadorDeepLinks gerenciadorDeepLinks;
  late final HomeViewModel _homeViewModel;
  late final ExplorarViewModel _explorarViewModel;
  late final MeusCroquisViewModel _meusCroquisViewModel;
  FeedbackController? _feedbackController;
  bool _ultimoFeedbackAberto = false;
  final Set<int> _abasVisitadas = {};
  final Map<String, ({NavNode node, Page page})> _paginasDaPilhaCache = {};

  /// Expõe o SyncService para páginas filhas acessarem via TreeNavigationWrapper.of(context).
  // ignore: unreachable_from_main
  SyncService get syncService => widget.syncService;

  @override
  void initState() {
    super.initState();
    _explorarViewModel = ExplorarViewModel(
      repositorioDataset: widget.datasetRepo,
      servicoSincronizacao: widget.syncService,
    );
    _homeViewModel = HomeViewModel(
      datasetRepo: widget.datasetRepo,
      syncService: widget.syncService,
      aoAtualizarLocalizacao: (lat, lon) {
        _explorarViewModel.atualizarLocalizacaoUsuario(lat, lon);
      },
      aoVerMaisProximos: () {
        _explorarViewModel.focarSetimoPicoProximo();
      },
    );
    _meusCroquisViewModel = MeusCroquisViewModel(
      datasetRepo: widget.datasetRepo,
      syncService: widget.syncService,
    );

    treeController = widget.treeController ?? TreeNavigationController();
    _sincronizarPicoAbertoId();
    treeController.addListener(_onNodeChanged);
    ControladorIdiomaApp.instancia.notificadorIdioma
        .addListener(_aoMudarIdioma);
    widget.syncService.syncStatus.addListener(_onSyncStatusChanged);
    widget.datasetRepo.notificadorCroquiAtualizado.addListener(_onCroquiOnlineAtualizado);

    deepLinkNavigator = DeepLinkNavigatorService(
      datasetRepo: widget.datasetRepo,
      treeController: treeController,
      localizadorUid: LocalizadorDestinoUid(
        datasetRepo: widget.datasetRepo,
        syncService: widget.syncService,
      ),
    );
    gerenciadorDeepLinks = widget.gerenciadorDeepLinks ??
        GerenciadorDeepLinks(navigatorService: deepLinkNavigator);
    if (widget.linkInicialProcessado != null) {
      gerenciadorDeepLinks.registrarLinkInicialJaProcessado(
        widget.linkInicialProcessado!,
      );
    }
    gerenciadorDeepLinks.inicializar(context: context);

    if (widget.itemSemConexaoInicial != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ModalCroquiSemConexao.mostrar(
            context: context,
            item: widget.itemSemConexaoInicial!,
            aoTentarNovamente: () => deepLinkNavigator.processarLink(
              widget.linkInicialProcessado,
              context: context,
              tipoStart: 'warm_start',
              notificarFalha: false,
            ),
          );
        }
      });
    } else if (widget.mensagemAvisoInicial != null &&
        widget.mensagemAvisoInicial!.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(widget.mensagemAvisoInicial!),
              backgroundColor: Theme.of(context).colorScheme.error,
              duration: const Duration(seconds: 4),
            ),
          );
        }
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    FeedbackController? controller;
    try {
      controller = BetterFeedback.of(context);
    } catch (_) {
      // Permite falha graciosa em testes onde BetterFeedback não está na árvore de widgets.
    }

    if (_feedbackController != controller) {
      _feedbackController?.removeListener(_onFeedbackChanged);
      _feedbackController = controller;
      _ultimoFeedbackAberto = controller?.isVisible ?? false;
      _feedbackController?.addListener(_onFeedbackChanged);
    }
  }

  void _onFeedbackChanged() {
    final isVisible = _feedbackController?.isVisible ?? false;
    final wasOpen = _ultimoFeedbackAberto;
    _ultimoFeedbackAberto = isVisible;

    if (wasOpen && !isVisible && !SubmitFeedbackUseCase.ultimoEnvioConcluido) {
      TelemetryService.instance.logAcaoFeedback(
        'cancelar_feedback',
        origem: 'descarte_usuario',
      );
    }
    if (isVisible) {
      SubmitFeedbackUseCase.ultimoEnvioConcluido = false;
    }

    // Posterga a atualização para evitar erro de setState durante a fase de build
    Future.microtask(() {
      SubmitFeedbackUseCase.isFeedbackOpen.value = isVisible;
    });
  }

  @override
  void dispose() {
    _homeViewModel.dispose();
    _explorarViewModel.dispose();
    _meusCroquisViewModel.dispose();
    gerenciadorDeepLinks.dispose();
    _feedbackController?.removeListener(_onFeedbackChanged);
    ControladorIdiomaApp.instancia.notificadorIdioma
        .removeListener(_aoMudarIdioma);
    widget.datasetRepo.notificadorCroquiAtualizado.removeListener(_onCroquiOnlineAtualizado);
    widget.syncService.syncStatus.removeListener(_onSyncStatusChanged);
    treeController.removeListener(_onNodeChanged);
    treeController.dispose();
    super.dispose();
  }

  void _aoMudarIdioma() {
    if (mounted) setState(() {});
  }

  void _onCroquiOnlineAtualizado() {
    final nomeOuId = widget.datasetRepo.notificadorCroquiAtualizado.value;
    if (nomeOuId == null || !mounted) return;

    final isExperimental =
        widget.datasetRepo.editorDeCroqui.isExperimentalMode.value;
    if (!isExperimental) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(ChaveTexto.comumGuiaAtualizadoToast, {'nome': nomeOuId}),
          ),
          backgroundColor: context.colors.dryMoss,
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  void _onSyncStatusChanged() {
    final status = widget.syncService.syncStatus.value;
    final isAuto = widget.syncService.lastSyncWasAuto.value;

    if (status == SyncStatus.error && isAuto) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(tr(ChaveTexto.comumErroSincronizarDadosToast)),
            backgroundColor: Theme.of(context).colorScheme.error,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } else if (status == SyncStatus.justUpdated && isAuto) {
      final isExperimental =
          widget.datasetRepo.editorDeCroqui.isExperimentalMode.value;
      if (!isExperimental) {
        final croquisAtualizados = widget
            .syncService
            .quantidadeCroquisBaixadosAtualizadosNoUltimoSync
            .value;
        if (croquisAtualizados > 0 && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                tr(ChaveTexto.comumCroquisBaixadosAtualizadosToast),
              ),
              backgroundColor: context.colors.dryMoss,
              duration: const Duration(seconds: 4),
            ),
          );
        }
      }
    }
  }

  void _sincronizarPicoAbertoId() {
    final path = treeController.currentNode.path;
    String? currentCragId;

    // Procura na ordem do mais interno (ativo) para o mais externo
    for (final node in path.reversed) {
      if (node is PicoContextNode) {
        currentCragId = node.cragId;
        break;
      }
      if (node is TextNode) {
        currentCragId = node.cragId;
        break;
      }
      if (node is MapasCarrosselNode) {
        currentCragId = node.cragId;
        break;
      }
      if (node is ControlesNode && node.cragId != null) {
        currentCragId = node.cragId;
        break;
      }
    }

    widget.syncService.picoAbertoId.value = currentCragId;
  }

  void _onNodeChanged() {
    _sincronizarPicoAbertoId();
    setState(() {});
  }

  void _onItemTapped(int index) {
    if (index == 0) {
      if (treeController.currentNode is HomeNode) {
        widget.datasetRepo.triggerHomeReset();
      } else {
        treeController.navigateTo(const HomeNode());
      }
    } else if (index == 1) {
      if (treeController.currentNode is! BrowseNode) {
        treeController.navigateTo(BrowseNode(const HomeNode()));
      }
    } else if (index == 2) {
      if (treeController.currentNode is! MeusCroquisNode) {
        treeController.navigateTo(MeusCroquisNode(const HomeNode()));
      }
    } else if (index == 3) {
      if (treeController.currentNode is! ComunidadeNode) {
        treeController.navigateTo(ComunidadeNode(const HomeNode()));
      }
    } else if (index == 4) {
      if (ServicoAutenticacaoLocal.instancia.estaAutenticado) {
        if (treeController.currentNode is! PerfilNode) {
          treeController.navigateTo(const PerfilNode(HomeNode()));
        }
      } else {
        AppNav.abrirPerfilOuLogin(context);
      }
    }
  }

  static bool _ehAbaPrimariaSemPerfil(NavNode? n) =>
      n is HomeNode ||
      n is MeusCroquisNode ||
      n is BrowseNode ||
      n is ComunidadeNode;

  static bool _ehAbaBase(NavNode n) =>
      _ehAbaPrimariaSemPerfil(n) ||
      (n is PerfilNode && _ehAbaPrimariaSemPerfil(n.parent));

  /// Constrói o alicerce principal do aplicativo (Tabs).
  /// Esta tela fica perpetuamente na base do Navigator para preservar o estado de rolagem
  /// (scroll) e navegação entre abas usando um `IndexedStack`, pausando tickers das abas
  /// inativas ou cobertas por páginas empilhadas.
  Widget _buildTabsWidget(NavNode node, {required bool cobertaPorPilha}) {
    int tabIndex = 0;
    if (node is BrowseNode) tabIndex = 1;
    if (node is MeusCroquisNode) tabIndex = 2;
    if (node is ComunidadeNode) tabIndex = 3;
    if (node is PerfilNode) tabIndex = 4;
    _abasVisitadas.add(tabIndex);

    Widget envolverAba(int indiceAba, Widget filho) {
      return TickerMode(
        enabled: tabIndex == indiceAba && !cobertaPorPilha,
        child: filho,
      );
    }

    return ValueListenableBuilder<PerfilEscalador>(
      valueListenable: RepositorioCadernetaLocal.instancia.perfilNotifier,
      builder: (context, perfil, _) {
        final estaAutenticado = perfil.estaAutenticado;
        if (tabIndex != 4 && !estaAutenticado) {
          _abasVisitadas.remove(4);
        }
        return Scaffold(
          body: IndexedStack(
            index: tabIndex,
            children: [
              _abasVisitadas.contains(0)
                  ? envolverAba(
                      0,
                      _HomePageWrapper(
                        viewModel: _homeViewModel,
                        onSwitchTab: _onItemTapped,
                      ),
                    )
                  : const SizedBox.shrink(),
              _abasVisitadas.contains(1)
                  ? envolverAba(
                      1,
                      ExplorarPage(
                        viewModel: _explorarViewModel,
                      ),
                    )
                  : const SizedBox.shrink(),
              _abasVisitadas.contains(2)
                  ? envolverAba(
                      2,
                      MeusCroquisPage(
                        viewModel: _meusCroquisViewModel,
                      ),
                    )
                  : const SizedBox.shrink(),
              _abasVisitadas.contains(3)
                  ? envolverAba(3, const ComunidadePage())
                  : const SizedBox.shrink(),
              (_abasVisitadas.contains(4) && (tabIndex == 4 || estaAutenticado))
                  ? envolverAba(4, const PerfilPage())
                  : const SizedBox.shrink(),
            ],
          ),
          bottomNavigationBar: buildPrimaryBottomNav(
            context,
            tabIndex,
            _onItemTapped,
            estaAutenticado: estaAutenticado,
            avatarPerfilUrl: perfil.fotoUrl,
            aoPressionarLongoPerfil: () => AppNav.toSettings(context),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final Widget conteudoNavegacao;
    if (widget.child != null) {
      conteudoNavegacao = widget.child!;
    } else {
      // 1. Extraímos o caminho completo da raiz até o nó atual
      final fullPath = treeController.currentNode.path;

      // 2. A página base é estritamente a nossa aba (Home, Browse, Croquis, Comunidade, Perfil).
      // Como ela contém um IndexedStack, evitamos desmontá-la para preservar scrolls infinitos e abas de usuário.
      final baseNode = fullPath.lastWhere(_ehAbaBase);

      // 3. Todo o resto dos nós (croquis, setores, mapas, modais) que vêm após a aba principal são separados...
      // Nós que representam overlays locais (como ControlesNode, gerenciado pelo modal bottom sheet de PainelFiltrosIndice)
      // não devem gerar uma rota de página isolada no Navigator declarativo.
      final pushedNodes = fullPath
          .where((n) => !_ehAbaBase(n) && n is! ControlesNode)
          .toList();

      // 4. ... e empilhados por cima da aba base de forma declarativa,
      // preservando a instância de Page quando o nó for idêntico e atualizando-a in-place
      // (mantendo o mesmo ValueKey) quando propriedades contextuais do nó mudarem.
      final chavesAtivas = <String>{};
      final paginasEmpilhadas = pushedNodes.map((node) {
        final chave = node.toString();
        chavesAtivas.add(chave);
        final emCache = _paginasDaPilhaCache[chave];
        if (emCache != null && identical(emCache.node, node)) {
          return emCache.page;
        }

        final modalPage = construirPaginaModalParaNo(node);
        final Page novaPagina = modalPage ??
            MaterialPage(
              key: ValueKey(chave),
              child: construirPaginaParaNo(
                node: node,
                datasetRepo: widget.datasetRepo,
                syncService: widget.syncService,
              ),
            );
        _paginasDaPilhaCache[chave] = (node: node, page: novaPagina);
        return novaPagina;
      }).toList();
      _paginasDaPilhaCache.removeWhere((k, _) => !chavesAtivas.contains(k));

      final pages = <Page>[
        MaterialPage(
          key: const ValueKey('TabsPage'),
          child: _buildTabsWidget(
            baseNode,
            cobertaPorPilha: paginasEmpilhadas.isNotEmpty,
          ),
        ),
        ...paginasEmpilhadas,
      ];

      conteudoNavegacao = Navigator(
        pages: pages,
        onDidRemovePage: (page) {
          treeController.goBack();
        },
      );
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;

        // Se o feedback estiver aberto, apenas feche o feedback
        if (SubmitFeedbackUseCase.isFeedbackOpen.value) {
          BetterFeedback.of(context).hide();
          return;
        }

        final canGoBack = treeController.goBack();
        if (!canGoBack) {
          // Caso já esteja na raiz da Home, move a tarefa para segundo plano preservando a Engine
          AppNav.minimizarAplicativo();
        }
      },
      child: conteudoNavegacao,
    );
  }
}

/// Envoltório reativo da página inicial para forçar recarregamento sob reset explícito.
class _HomePageWrapper extends StatelessWidget {
  final HomeViewModel viewModel;
  final Function(int) onSwitchTab;

  const _HomePageWrapper({
    required this.viewModel,
    required this.onSwitchTab,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: viewModel.datasetRepo.homeResetTrigger,
      builder: (context, counter, child) {
        return HomePage(
          key: ValueKey(counter),
          viewModel: viewModel,
          onSwitchTab: onSwitchTab,
        );
      },
    );
  }
}

/// Alias em português brasileiro para [TreeNavigationWrapper].
typedef WrapperNavegacaoArvore = TreeNavigationWrapper;
typedef WrapperNavegacaoArvoreState = TreeNavigationWrapperState;

