// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:flutter/material.dart';
import '../aresta_api/proto/generated/croqui.pb.dart';
import '../services/repositorio_dataset.dart';
import '../utils/consulta_dataset.dart';
import '../services/firebase/app_logger.dart';
import 'funcoes_navegacao.dart';
import 'wrapper_navegacao_arvore.dart';

/// Provedor em árvore de widgets que compartilha a instância indexada de
/// [DatasetResolver] para todas as páginas e sub-componentes de um mesmo croqui.
class _ProvedorResolverCroqui extends InheritedWidget {
  final DatasetResolver consultaCroqui;

  const _ProvedorResolverCroqui({
    required this.consultaCroqui,
    required super.child,
  });

  @override
  bool updateShouldNotify(_ProvedorResolverCroqui oldWidget) =>
      !identical(consultaCroqui, oldWidget.consultaCroqui);
}

/// Um builder reativo que escuta as atualizações do `DatasetRepository` e
/// redesenha a página atual com os dados mais recentes do croqui.
/// Ideal para o Hot Reload do modo experimental.
class PageListenableBuilder extends StatefulWidget {
  final String cragId;
  final String? setorNome;
  final String? grupoNome;
  final String? escaladaNome;
  final DatasetRepository datasetRepo;
  final Widget Function(
    BuildContext context,
    Pico pico,
    Croqui croqui,
    Setor? setor,
    Grupo? grupo,
    Escalada? escalada,
  )
  builder;

  const PageListenableBuilder({
    super.key,
    required this.cragId,
    required this.datasetRepo,
    this.setorNome,
    this.grupoNome,
    this.escaladaNome,
    required this.builder,
  });

  /// Recupera a instância compartilhada de [DatasetResolver] associada à
  /// hierarquia de página do croqui atual, se disponível no [context].
  static DatasetResolver? resolverOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<_ProvedorResolverCroqui>()
        ?.consultaCroqui;
  }

  @override
  State<PageListenableBuilder> createState() => _PageListenableBuilderState();
}

class _PageListenableBuilderState extends State<PageListenableBuilder> {
  static final Expando<Map<String, Future<Croqui?>>>
  _carregamentosEmVooPorRepositorio = Expando<Map<String, Future<Croqui?>>>(
    'carregamentosCroquiEmVoo',
  );

  Pico? _ultimoPicoIndexado;
  Croqui? _ultimoCroquiIndexado;
  DatasetResolver? _resolverMemoizado;

  static Future<Croqui?> _carregarCroquiDeduplicado(
    DatasetRepository datasetRepo,
    String cragId,
  ) {
    final mapa =
        _carregamentosEmVooPorRepositorio[datasetRepo] ??=
            <String, Future<Croqui?>>{};
    final existente = mapa[cragId];
    if (existente != null) {
      return existente;
    }
    late final Future<Croqui?> futuro;
    futuro = datasetRepo
        .getCroqui(cragId, indiceJaSincronizado: true)
        .whenComplete(() {
          if (identical(mapa[cragId], futuro)) {
            mapa.remove(cragId);
          }
        });
    mapa[cragId] = futuro;
    return futuro;
  }

  void _podarOuVoltar({bool podarPicoInteiro = false}) {
    if (!mounted) return;
    final controladorArvore = TreeNavigationWrapper.maybeOf(
      context,
    )?.treeController;
    if (controladorArvore != null) {
      controladorArvore.podarNoInvalido(
        cragId: widget.cragId,
        grupoNome: podarPicoInteiro ? null : widget.grupoNome,
        setorNome: podarPicoInteiro ? null : widget.setorNome,
        escaladaNome: podarPicoInteiro ? null : widget.escaladaNome,
      );
      return;
    }
    if (AppNav.canGoBack(context)) {
      AppNav.back(context);
    }
  }

  DatasetResolver _obterResolverMemoizado(Pico pico, Croqui croqui) {
    if (_resolverMemoizado != null &&
        identical(_ultimoPicoIndexado, pico) &&
        identical(_ultimoCroquiIndexado, croqui)) {
      return _resolverMemoizado!;
    }
    _ultimoPicoIndexado = pico;
    _ultimoCroquiIndexado = croqui;
    _resolverMemoizado = DatasetResolver(pico: pico, croqui: croqui);
    return _resolverMemoizado!;
  }

  @override
  Widget build(BuildContext context) {
    final cragId = widget.cragId;
    final datasetRepo = widget.datasetRepo;
    final setorNome = widget.setorNome;
    final grupoNome = widget.grupoNome;
    final escaladaNome = widget.escaladaNome;
    final builder = widget.builder;

    return ValueListenableBuilder<TopoDataset?>(
      valueListenable: datasetRepo.activeDataset,
      builder: (context, topoDataset, child) {
        if (topoDataset == null) {
          // Fallback se o dataset for zerado repentinamente
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // 1. Tenta encontrar o pico nos picos baixados
        Pico? pico;
        Croqui? croqui;
        bool estaMarcadoBaixado = false;
        try {
          final crag = topoDataset.downloadedPicos.firstWhere(
            (p) => p.id == cragId,
          );
          estaMarcadoBaixado = true;
          pico = crag.pico;
          croqui = crag.croqui;
        } catch (_) {}

        // 1.1 Se não encontrou pico ou croqui em downloadedPicos, tenta em croquisBaixados
        if (pico == null || croqui == null) {
          try {
            final croquiBaixado = topoDataset.croquisBaixados.firstWhere(
              (c) => c.id == cragId,
            );
            if (croquiBaixado.picos.isNotEmpty) {
              pico = croquiBaixado.picos.first;
              croqui = croquiBaixado;
            }
          } catch (_) {}
        }

        // 2. Se não estiver baixado, tenta resolver da sessão online ativa
        if (pico == null || croqui == null) {
          final croquiOnline =
              datasetRepo.gerenciadorSessaoOnline.obterCroquiOnline(cragId);
          if (croquiOnline != null && croquiOnline.picos.isNotEmpty) {
            pico = croquiOnline.picos.first;
            croqui = croquiOnline;
          }
        }

        // 2.1 Se o pico consta como baixado mas ainda não foi carregado em memória (lazy loading),
        // dispara o carregamento sob demanda via getCroqui deduplicado por cragId.
        if ((pico == null || croqui == null) && estaMarcadoBaixado) {
          WidgetsBinding.instance.addPostFrameCallback((_) async {
            final carregado = await _carregarCroquiDeduplicado(
              datasetRepo,
              cragId,
            );
            if (carregado == null || carregado.picos.isEmpty) {
              _podarOuVoltar(podarPicoInteiro: true);
            }
          });
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (pico == null || croqui == null) {
          // O pico foi apagado do dataset
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _podarOuVoltar(podarPicoInteiro: true);
          });
          return const Scaffold();
        }

        try {
          final picoResolvido = pico;
          final croquiResolvido = croqui;
          final consultaCroqui = _obterResolverMemoizado(
            picoResolvido,
            croquiResolvido,
          );
          final res = DatasetResolver.resolve(
            pico: picoResolvido,
            grupoNome: grupoNome,
            setorNome: setorNome,
            escaladaNome: escaladaNome,
          );

          return _ProvedorResolverCroqui(
            consultaCroqui: consultaCroqui,
            child: Builder(
              builder: (innerContext) => builder(
                innerContext,
                picoResolvido,
                croquiResolvido,
                res.setor,
                res.grupo,
                res.escalada,
              ),
            ),
          );
        } catch (e, st) {
          AppLogger.instance.logError(
            'Exception while resolving node in PageListenableBuilder',
            error: e,
            stackTrace: st,
          );
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _podarOuVoltar();
          });
          return const Scaffold();
        }
      },
    );
  }
}
