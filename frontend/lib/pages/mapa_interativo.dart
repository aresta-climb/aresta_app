// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:math' as math;
import 'package:frontend/navigation/arvore_navegacao.dart';
import 'package:flutter/material.dart';
import '../services/firebase/performance_telemetria.dart';
import '../services/firebase/telemetria.dart';
import '../services/firebase/app_logger.dart';
import '../services/repositorio_dataset.dart';
import '../services/feedback/feedback_metadata_collector.dart';
import '../aresta_api/proto/generated/croqui.pb.dart';
import '../data/modelos/traducao_croqui.dart';
import '../idioma/controlador_idioma_app.dart';
import '../view/function_library/biblioteca_funcoes_comuns.dart';
import '../view/function_library/via_functions.dart';
import '../utils/consulta_dataset.dart';
import '../services/dataset/normalizador_croqui.dart';
import '../navigation/funcoes_navegacao.dart';
import '../navigation/hierarquia_mapas.dart';
import '../theme/cores_app.dart';
import '../widgets/provedor_imagem_aresta.dart';
import '../widgets/badges_modalidades.dart';
import '../utils/construtor_caminho_trajeto.dart';
import '../utils/consolidador_modalidades.dart';
import '../utils/pincel_destaque_mapa.dart';
import '../utils/extrator_rotulos_referencia.dart';
import '../view/view_models/alertas_mapa_interativo_view_model.dart';
import '../widgets/navegacao/botao_voltar_com_retorno_inicio.dart';
import '../widgets/via/camada_bolhas_alerta_mapa.dart';

/// A página principal para visualização e interação com croquis topográficos (mapas) offline.
///
/// Esta página fornece um `InteractiveViewer` permitindo pan e zoom fluidos sobre as imagens de mapa.
/// Ela desenha marcadores dinâmicos mapeando coordenadas geométricas (polígonos, caixas, pontos)
/// extraídas dos dados Protobuf (`Mapa_PontoDeInteresse`) para proporções relativas da imagem.
///
/// **Principais Funcionalidades:**
/// - **Resolução Dinâmica Offline**: Localiza e carrega autonomamente a imagem de fundo dentro do diretório do pico local.
/// - **Auto-Zoom (Foco Automático)**: Se acessado através de uma `ViaPage` com a intenção de visualizar um ponto
///   específico (`initialSelectedId`), o mapa usará uma animação com matriz de transformação (`Matrix4Tween`)
///   para focar e dar zoom exatamente na rota desejada assim que for renderizado.
/// - **Navegação Circular Segura**: O cartão flutuante exibido na seleção de um marcador permite ir diretamente
///   para a `ViaPage` dele. O mapa repassa o `setorContext` para garantir que a navegação do botão
///   "Ver no mapa" continue funcionando e inteligentemente executa um `Navigator.pop` caso a via clicada
///   seja a mesma que abriu o mapa, prevenindo um loop infinito na pilha de telas.
/// Contrato de delegação entre [MapaInterativoPage] e um carrossel pai
/// (`MapasCarrosselPage`) para coordenar o swipe horizontal de 1 dedo em visão
/// panorâmica (`scale <= 1.01`) sem conflitar com o pan e zoom do [InteractiveViewer].
class DelegadoArrastoCarrossel {
  /// Inicia o arrasto horizontal encaminhado a partir de um gesto de 1 dedo.
  final void Function(ScaleStartDetails details) aoIniciarArrasto;

  /// Propaga incrementos horizontais do gesto de 1 dedo enquanto em visão panorâmica.
  final void Function(ScaleUpdateDetails details) aoAtualizarArrasto;

  /// Encerra o arrasto horizontal aplicando a velocidade final do gesto.
  final void Function(ScaleEndDetails details) aoFinalizarArrasto;

  /// Cancela um arrasto horizontal em andamento (ex.: ao iniciar pinça com 2 dedos
  /// ou ao descartar a página durante o gesto).
  final VoidCallback aoCancelarArrasto;

  const DelegadoArrastoCarrossel({
    required this.aoIniciarArrasto,
    required this.aoAtualizarArrasto,
    required this.aoFinalizarArrasto,
    required this.aoCancelarArrasto,
  });
}

class MapaInterativoPage extends StatefulWidget {
  final Pico pico;
  final Mapa mapa;
  final String cragId;
  final bool autoZoomEnabled;
  final ImageProvider? imageProviderOverride;
  final Future<ImageProvider?>? imageProviderFutureOverride;
  final String? initialSelectedId;
  final Setor? setorContext;
  final Grupo? grupoContext;
  final String? escaladaContextNome;

  /// Quando `true`, esta página não desenhará o seu próprio `Scaffold` com `AppBar`.
  /// Isso é essencial quando o mapa é embutido dentro de um Carrossel (`MapasCarrosselPage`),
  /// onde a navegação superior (AppBar) é delegada ao container pai para evitar "clipping" visual
  /// e garantir que a barra fique fixa durante a animação de swipe. Padrão é `false`.
  final bool hideAppBar;

  /// Define se a ação principal do cartão flutuante ("Mais Info") deve realizar
  /// um `Navigator.pop` quando o mapa foi aberto inicialmente para focar neste exato item.
  ///
  /// Por padrão (`true`), se o usuário abre o mapa a partir da tela de Detalhes da Via
  /// (passando `initialSelectedId`), ao clicar "Mais Info", o app apenas volta
  /// para a tela anterior (para não empilhar telas duplicadas).
  ///
  /// Quando `false`, a ação sempre forçará um `push` (ex: `AppNav.toVia`), ignorando
  /// se foi o item originalmente focado. Isso é essencial quando o mapa está embutido
  /// em um carrossel que foi aberto a partir de *outro* mapa, onde um `pop`
  /// fecharia o carrossel indevidamente em vez de abrir os detalhes da via.
  final bool popOnActionIfOriginal;

  /// Delegado opcional fornecido pelo carrossel pai (`MapasCarrosselPage`) para
  /// encaminhar arrastos horizontais de 1 dedo quando o mapa está em visão panorâmica.
  final DelegadoArrastoCarrossel? delegadoArrastoCarrossel;

  const MapaInterativoPage({
    super.key,
    required this.pico,
    required this.mapa,
    required this.cragId,
    this.autoZoomEnabled = true,
    this.imageProviderOverride,
    this.imageProviderFutureOverride,
    this.initialSelectedId,
    this.setorContext,
    this.grupoContext,
    this.escaladaContextNome,
    this.hideAppBar = false,
    this.popOnActionIfOriginal = true,
    this.delegadoArrastoCarrossel,
  });

  @override
  State<MapaInterativoPage> createState() => _MapaInterativoPageState();
}

/// O estado da página [MapaInterativoPage].
///
/// Utiliza o [AutomaticKeepAliveClientMixin] para preservar o estado visual
/// (nível de zoom, posição de pan, e status de animações já tocadas) quando
/// este widget é embutido dentro de listas sob demanda como o [PageView]
/// (usado na `MapasCarrosselPage`). Isso evita o recarregamento do zero da
/// imagem do mapa e das animações.
class _MapaInterativoPageState extends State<MapaInterativoPage>
    with TickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  String? _selectedId;
  late TransformationController _transformationController;
  late AnimationController _animationController;
  Animation<Matrix4>? _zoomAnimation;

  late AnimationController _highlightController;
  late Animation<double> _highlightAnimation;

  final Map<String, List<Mapa_Referencia>> _poiToRefs = {};
  final Map<Mapa_Referencia, ResolvedDataset> _refToResolved = {};
  late final AlertasMapaInterativoViewModel _alertasViewModel;
  Future<ImageProvider?>? _imageProviderFuture;
  late bool _autoZoomEnabled;
  bool _initialZoom = false;
  Size? _imageSize;
  Size? _viewportSize;
  int _focusedItemIndex = 0;
  static const double _limiarEscalaAmpliada = 1.01;

  bool _usuarioAjustouZoomManualmente = false;
  bool _estaAmpliado = false;
  double _escalaNoInicioDoGesto = 1.0;
  DateTime? _ultimoToqueTimestamp;
  Offset? _ultimaPosicaoToque;
  late Stopwatch _cronometroAberturaMapa;
  bool _medicaoMapaConcluida = false;

  @override
  void initState() {
    super.initState();
    _cronometroAberturaMapa = Stopwatch()..start();
    _medicaoMapaConcluida = false;
    ServicoPerformance.instancia.iniciarMonitoramentoFluidez('mapa_interativo');
    _autoZoomEnabled = widget.autoZoomEnabled;
    _transformationController = TransformationController();
    _transformationController.addListener(_aoAlterarTransformacao);
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _animationController.addListener(() {
      if (_zoomAnimation != null) {
        _transformationController.value = _zoomAnimation!.value;
      }
    });

    _highlightController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _highlightAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _highlightController,
        curve: Curves.elasticOut,
      ),
    );

    _buildReferenceMaps();
    _alertasViewModel = AlertasMapaInterativoViewModel(
      picoId: widget.cragId,
      mapa: widget.mapa,
      referenciasResolvidas: _refToResolved,
    );

    if (widget.initialSelectedId != null) {
      _selectedId = widget.initialSelectedId;

      // Se um contexto de escalada foi fornecido, tentamos focar automaticamente
      // na aba do carrossel correspondente a essa escalada.
      // Isso previne o bug onde múltiplos pontos (ex: 2-A e 2-B) compartilham o mesmo
      // ID no mapa (o mesmo "pin"), fazendo com que o pin abra na primeira aba (2-A)
      // mesmo quando o usuário clicou em "Ver no mapa" a partir da via 2-B.
      if (widget.escaladaContextNome != null) {
        final refs = _poiToRefs[_selectedId!];
        if (refs != null) {
          for (int i = 0; i < refs.length; i++) {
            final resolved = _refToResolved[refs[i]];
            if (resolved?.escalada != null &&
                getEscaladaNome(resolved!.escalada!) ==
                    widget.escaladaContextNome) {
              _focusedItemIndex = i;
              break;
            }
          }
        }
      }
    }
    _updateFeedbackNode();

    _imageProviderFuture = widget.imageProviderFutureOverride ??
        (widget.imageProviderOverride != null
            ? Future.value(widget.imageProviderOverride)
            : _resolveImageProvider());
  }

  @override
  void didUpdateWidget(MapaInterativoPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    _buildReferenceMaps();
    _alertasViewModel.atualizarContextoMapa(
      mapa: widget.mapa,
      referenciasResolvidas: _refToResolved,
    );

    // 1. Apenas re-resolve a imagem se o caminho físico ou overrides realmente mudaram
    final imageChanged = widget.mapa.caminhoImagemMapa != oldWidget.mapa.caminhoImagemMapa ||
        widget.imageProviderOverride != oldWidget.imageProviderOverride ||
        widget.imageProviderFutureOverride != oldWidget.imageProviderFutureOverride;

    if (imageChanged) {
      _cronometroAberturaMapa = Stopwatch()..start();
      _medicaoMapaConcluida = false;
      _imageProviderFuture = widget.imageProviderFutureOverride ??
          (widget.imageProviderOverride != null
              ? Future.value(widget.imageProviderOverride)
              : _resolveImageProvider());
    }

    // 2. Se a via ou o POI inicial mudaram, atualiza o foco e a seleção de forma reativa
    final selectionChanged = widget.initialSelectedId != oldWidget.initialSelectedId ||
        widget.escaladaContextNome != oldWidget.escaladaContextNome;

    if (selectionChanged) {
      _selectedId = widget.initialSelectedId;
      int targetIndex = 0;

      if (widget.escaladaContextNome != null && _selectedId != null) {
        final refs = _poiToRefs[_selectedId!];
        if (refs != null) {
          for (int i = 0; i < refs.length; i++) {
            final resolved = _refToResolved[refs[i]];
            if (resolved?.escalada != null &&
                getEscaladaNome(resolved!.escalada!) ==
                    widget.escaladaContextNome) {
              targetIndex = i;
              break;
            }
          }
        }
      }

      _focusedItemIndex = targetIndex;
      _usuarioAjustouZoomManualmente = false;
      _updateFeedbackNode();

      // 3. Translada e anima o zoom para os pontos da nova via selecionada
      if (_autoZoomEnabled && _selectedId != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          Mapa_PontoDeInteresse? targetMarker;
          for (var p in widget.mapa.pontosDeInteresse) {
            if (p.uid == _selectedId) {
              targetMarker = p;
              break;
            }
          }
          if (targetMarker != null && _imageSize != null && _viewportSize != null) {
            final refs = _poiToRefs[targetMarker.uid];
            if (refs != null && refs.isNotEmpty && _focusedItemIndex < refs.length) {
              final ref = refs[_focusedItemIndex];
              final pontos = _getPontosForRef(ref);
              _zoomToPoints(pontos, _imageSize!, _viewportSize!, ref: ref);
            } else {
              _zoomToPoints([targetMarker], _imageSize!, _viewportSize!);
            }
          }
        });
      }
    }

    setState(() {});
  }


  void _buildReferenceMaps() {
    final consultaCroqui = DatasetResolver(pico: widget.pico);
    NormalizadorCroqui.normalizarMapa(
      widget.mapa,
      grupoNomeContexto: widget.grupoContext?.nome,
      setorNomeContexto: widget.setorContext?.nome,
    );
    _poiToRefs.clear();
    _refToResolved.clear();

    String? defaultSetorNome = widget.setorContext?.nome;
    String? defaultGrupoNome = widget.grupoContext?.nome;

    for (var ref in widget.mapa.referencias) {
      try {
        final resolved =
            (ref.alvoUid.isNotEmpty
                ? consultaCroqui.obterPorUid(ref.alvoUid)
                : null) ??
            DatasetResolver.resolveReferencia(
              pico: widget.pico,
              referencia: ref,
              defaultGrupoNome: defaultGrupoNome,
              defaultSetorNome: defaultSetorNome,
            );

        _refToResolved[ref] = resolved;

        for (var uid in ref.pontosUids) {
          if (uid.isNotEmpty) {
            _poiToRefs.putIfAbsent(uid, () => []).add(ref);
          }
        }
      } catch (e, stackTrace) {
        AppLogger.instance.logError(
          'Unresolved reference in map',
          error: e,
          stackTrace: stackTrace,
        );
      }
    }
  }

  void _updateFeedbackNode() {
    if (_selectedId == null) {
      FeedbackMetadataCollector.globalActiveNodeOverride = null;
    } else {
      final refs = _poiToRefs[_selectedId];
      final ref = (refs != null && refs.isNotEmpty && _focusedItemIndex < refs.length)
          ? refs[_focusedItemIndex]
          : (refs != null && refs.isNotEmpty ? refs.first : null);
      final viaName = (ref != null ? _refToResolved[ref]?.nome : null) ?? _selectedId;
      final fileName = widget.mapa.caminhoImagemMapa.split('/').last;
      FeedbackMetadataCollector.globalActiveNodeOverride =
          'MapaInterativoNode($fileName, Ref: $viaName)';
    }
  }

  Future<ImageProvider?> _resolveImageProvider() async {
    return ProvedorImagemAresta.resolver(
      picoId: widget.cragId,
      caminho: widget.mapa.caminhoImagemMapa,
    );
  }

  /// Atualiza o estado de ampliação somente quando a escala cruza o limiar
  /// panorâmico (`_limiarEscalaAmpliada`), evitando reconstruções a cada quadro
  /// durante animações ou gestos de pinça.
  void _aoAlterarTransformacao() {
    final ampliado =
        _transformationController.value.getMaxScaleOnAxis() >
        _limiarEscalaAmpliada;
    if (ampliado == _estaAmpliado) return;
    setState(() {
      _estaAmpliado = ampliado;
    });
  }

  @override
  void dispose() {
    ServicoPerformance.instancia.encerrarMonitoramentoFluidez(
      'mapa_interativo',
      idCroqui: widget.cragId,
    );
    FeedbackMetadataCollector.globalActiveNodeOverride = null;
    widget.delegadoArrastoCarrossel?.aoCancelarArrasto();
    _transformationController.removeListener(_aoAlterarTransformacao);
    _animationController.dispose();
    _highlightController.dispose();
    _transformationController.dispose();
    _alertasViewModel.dispose();
    super.dispose();
  }

  List<Mapa_PontoDeInteresse> _getPontosForRef(Mapa_Referencia? ref) {
    if (ref == null) return [];
    final uids = ref.pontosUids.where((uid) => uid.isNotEmpty).toSet();
    return widget.mapa.pontosDeInteresse
        .where((p) => uids.contains(p.uid))
        .toList();
  }

  void _onMarkerTap(
    Mapa_PontoDeInteresse marker,
    BoxConstraints constraints,
    Size viewportSize, {
    bool isUserInteraction = true,
  }) {
    setState(() {
      _selectedId = marker.uid;

      int targetIndex = 0;

      // Durante o carregamento inicial (isUserInteraction = false), se houver um
      // contexto de escalada, localizamos a aba correta deste ponto de interesse.
      // Evita focar erroneamente no primeiro item do carrossel caso vários itens
      // compartilhem o mesmo marcador no croqui.
      if (!isUserInteraction && widget.escaladaContextNome != null) {
        final refs = _poiToRefs[marker.uid];
        if (refs != null) {
          for (int i = 0; i < refs.length; i++) {
            final resolved = _refToResolved[refs[i]];
            if (resolved?.escalada != null &&
                getEscaladaNome(resolved!.escalada!) ==
                    widget.escaladaContextNome) {
              targetIndex = i;
              break;
            }
          }
        }
      }

      _focusedItemIndex = targetIndex;
      _updateFeedbackNode();
    });

    final refs = _poiToRefs[marker.uid];
    if (refs != null && refs.isNotEmpty) {
      final ref = refs[_focusedItemIndex]; // Use correct ref!
      final resolved = _refToResolved[ref];
      if (isUserInteraction && resolved?.escalada != null) {
        TelemetryService.instance.logAcaoEscalada(
          widget.cragId,
          widget.setorContext?.nome ?? 'Geral',
          getEscaladaNome(resolved!.escalada!),
          'selecionar_no_mapa',
          'mapa',
        );
      }

      if (_autoZoomEnabled) {
        final pontos = _getPontosForRef(ref);
        _zoomToPoints(
          pontos,
          Size(constraints.maxWidth, constraints.maxHeight),
          viewportSize,
          ref: ref,
        );
      }
    } else if (marker.whichTipoArea() == Mapa_PontoDeInteresse_TipoArea.linha && _autoZoomEnabled) {
      _zoomToPoints(
        [marker],
        Size(constraints.maxWidth, constraints.maxHeight),
        viewportSize,
      );
    }
  }

  /// Calcula e anima a matriz de transformação da câmera para focar nos [pontos] selecionados.
  ///
  /// **Regra de Zoom Monotônico (Ponto Único):**
  /// Para pontos individuais (ou rotas sem múltiplos marcadores espalhados), o zoom automático
  /// nunca reduzirá a escala atual caso o usuário já esteja com um nível de zoom elevado (ex: > 2.5x).
  /// Nesses casos, a câmera apenas transladará suavemente para centralizar o ponto, preservando
  /// a ampliação e os detalhes que o usuário escolheu.
  ///
  /// **Zoom Dinâmico Adaptativo (~20dp):**
  /// Para elementos com dimensões físicas muito reduzidas em mapas de alta resolução, calcula
  /// uma escala proporcional para que o marcador atinja um tamanho confortável de visualização
  /// e toque na tela física (~20dp), com piso mínimo de 2.5x e teto de 10.0x.
  ///
  /// **Enquadramento de Múltiplos Pontos:**
  /// Para vias com múltiplos marcadores (início, meio e fim), utiliza a caixa delimitadora
  /// (bounding box) para enquadrar todo o traçado da via confortavelmente na tela visível.
  void _zoomToPoints(
    List<Mapa_PontoDeInteresse> pontos,
    Size childSize,
    Size viewportSize, {
    Mapa_Referencia? ref,
  }) {
    if (pontos.isEmpty) return;

    double minX = double.infinity;
    double minY = double.infinity;
    double maxX = double.negativeInfinity;
    double maxY = double.negativeInfinity;

    for (var p in pontos) {
      final chaveCanonica = '${widget.mapa.caminhoImagemMapa}#${p.uid}';
      final areaInfo = AreaHelper.getAreaInfo(p, chaveCache: chaveCanonica);
      if (areaInfo != null) {
        if (areaInfo.bounds.left < minX) minX = areaInfo.bounds.left;
        if (areaInfo.bounds.top < minY) minY = areaInfo.bounds.top;
        if (areaInfo.bounds.right > maxX) maxX = areaInfo.bounds.right;
        if (areaInfo.bounds.bottom > maxY) maxY = areaInfo.bounds.bottom;
      }
    }

    if (minX == double.infinity) return;

    final double relMinX = minX / widget.mapa.larguraMapa;
    final double relMinY = minY / widget.mapa.alturaMapa;
    final double relMaxX = maxX / widget.mapa.larguraMapa;
    final double relMaxY = maxY / widget.mapa.alturaMapa;

    final double relCenterX = relMinX + (relMaxX - relMinX) / 2;
    final double relCenterY = relMinY + (relMaxY - relMinY) / 2;

    final double escalaAtual =
        _transformationController.value.getMaxScaleOnAxis();

    final boxWidthRel = relMaxX - relMinX;
    final boxHeightRel = relMaxY - relMinY;

    // Calcula a dimensão física/lógica do marcador na tela em escala 1.0 (em dp)
    final double larguraMarcadorDp = boxWidthRel * childSize.width;
    final double alturaMarcadorDp = boxHeightRel * childSize.height;
    final double maiorDimensaoMarcadorDp =
        math.max(larguraMarcadorDp, alturaMarcadorDp);

    // Zoom dinâmico: busca garantir um tamanho confortável (~20dp) para visualização e toque,
    // com um piso mínimo padrão de 2.5x e teto de 10.0x
    const double tamanhoConfortavelAlvoDp = 20.0;
    final double escalaDinamicaConfortavel = maiorDimensaoMarcadorDp > 0
        ? (tamanhoConfortavelAlvoDp / maiorDimensaoMarcadorDp).clamp(2.5, 10.0)
        : 2.5;

    double escalaAlvoPadrao = escalaDinamicaConfortavel;

    final bool hasMultiplePoints = pontos.length > 1;
    final bool hasLinha = pontos.any((p) => p.whichTipoArea() == Mapa_PontoDeInteresse_TipoArea.linha);
    double targetScale = escalaAlvoPadrao;

    if (ref != null &&
        ref.hasAjusteDeCamera() &&
        ref.ajusteDeCamera.hasZoom()) {
      escalaAlvoPadrao = ref.ajusteDeCamera.zoom;
      targetScale = math.max(escalaAtual, escalaAlvoPadrao);
    } else if ((hasMultiplePoints || hasLinha) && (boxWidthRel > 0 || boxHeightRel > 0)) {
      // Usa lógica de Bounding Box para rotas com múltiplos pontos ou traçados vetoriais em linha
      final double availableHeight = viewportSize.height * 0.55;
      final double availableWidth = viewportSize.width * 0.85;

      final double scaleX = availableWidth / (boxWidthRel * childSize.width);
      final double scaleY = availableHeight / (boxHeightRel * childSize.height);

      if (scaleX.isFinite && scaleY.isFinite) {
        final calculatedScale = math.min(scaleX, scaleY);
        double maxAutoZoom = 2.5;
        targetScale = math.min(math.max(calculatedScale, 1.0), maxAutoZoom);
      } else {
        targetScale = math.max(escalaAtual, escalaAlvoPadrao);
      }
    } else if (_usuarioAjustouZoomManualmente) {
      // Se o usuário ajustou o zoom manualmente por pinça ou toque duplo,
      // preservamos estritamente a escala escolhida pelo usuário
      targetScale = escalaAtual;
    } else {
      // Ponto único: aplica a regra de zoom monotônico (nunca reduz o zoom atual)
      targetScale = math.max(escalaAtual, escalaAlvoPadrao);
    }

    final double markerX = relCenterX * childSize.width;
    final double markerY = relCenterY * childSize.height;

    final double offsetX = (viewportSize.width - childSize.width) / 2;
    final double offsetY = (viewportSize.height - childSize.height) / 2;

    final double actualMarkerX = markerX + offsetX;
    final double actualMarkerY = markerY + offsetY;

    // Centro visual do mapa padrão é 35% do topo (área livre acima do card)
    double visualCenterY = viewportSize.height * 0.35;

    if (pontos.length == 1 &&
        !hasLinha &&
        ref != null &&
        _refToResolved[ref]?.escalada != null) {
      final pontosUids = ref.pontosUids;
      bool hasInicio = pontosUids.isNotEmpty && pontosUids[0].isNotEmpty;
      bool hasMeio = pontosUids.length > 1 && pontosUids[1].isNotEmpty;
      bool hasFim = pontosUids.length > 2 && pontosUids[2].isNotEmpty;

      if (hasInicio && !hasMeio && !hasFim) {
        // Só início: joga o ponto mais pra baixo (perto do card) para ver a parede pra cima
        visualCenterY = viewportSize.height * 0.60;
      } else if (!hasInicio && hasMeio && !hasFim) {
        // Só meio: centro da área visível
        visualCenterY = viewportSize.height * 0.35;
      } else if (!hasInicio && !hasMeio && hasFim) {
        // Só fim: joga o ponto mais pra cima (perto do topo) para ver a parede pra baixo
        visualCenterY = viewportSize.height * 0.15;
      }
    }

    final double targetX =
        (viewportSize.width / 2) - (actualMarkerX * targetScale);
    final double targetY = visualCenterY - (actualMarkerY * targetScale);

    final Matrix4 targetMatrix = Matrix4.identity()
      ..translateByDouble(targetX, targetY, 0.0, 1.0)
      ..scaleByDouble(targetScale, targetScale, 1.0, 1.0);

    _zoomAnimation =
        Matrix4Tween(
          begin: _transformationController.value,
          end: targetMatrix,
        ).animate(
          CurvedAnimation(
            parent: _animationController,
            curve: Curves.easeInOut,
          ),
        );

    _animationController.forward(from: 0);
  }

  /// Alterna suavemente o zoom do mapa via duplo toque entre a visão panorâmica (1.0x) e o zoom detalhado (~3.5x).
  void _aoExecutarDuploToque(TapDownDetails details, Size viewportSize) {
    final double escalaAtual =
        _transformationController.value.getMaxScaleOnAxis();

    final Matrix4 targetMatrix;
    if (escalaAtual > 1.8) {
      // Se já está ampliado, reseta para a visão panorâmica geral (1.0x)
      targetMatrix = Matrix4.identity();
      _usuarioAjustouZoomManualmente = false;
    } else {
      // Se está na visão geral, aproxima para 3.5x com foco no ponto tocado
      const double escalaAlvo = 3.5;
      _usuarioAjustouZoomManualmente = true;

      final Offset posicaoToqueNaTela = details.localPosition;
      final Matrix4 matrizInversa =
          Matrix4.inverted(_transformationController.value);
      final Offset pontoNoConteudo =
          MatrixUtils.transformPoint(matrizInversa, posicaoToqueNaTela);

      final double targetX =
          (viewportSize.width / 2) - (pontoNoConteudo.dx * escalaAlvo);
      final double targetY =
          (viewportSize.height / 2) - (pontoNoConteudo.dy * escalaAlvo);

      targetMatrix = Matrix4.identity()
        ..translateByDouble(targetX, targetY, 0.0, 1.0)
        ..scaleByDouble(escalaAlvo, escalaAlvo, 1.0, 1.0);
    }

    _zoomAnimation =
        Matrix4Tween(
          begin: _transformationController.value,
          end: targetMatrix,
        ).animate(
          CurvedAnimation(
            parent: _animationController,
            curve: Curves.easeInOut,
          ),
        );

    _animationController.forward(from: 0);
  }

  /// Recentraliza a imagem do mapa suavemente para a visão panorâmica inicial (1.0x).
  void _recentralizarImagem() {
    _usuarioAjustouZoomManualmente = false;
    _zoomAnimation = Matrix4Tween(
      begin: _transformationController.value,
      end: Matrix4.identity(),
    ).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeInOut,
      ),
    );
    _animationController.forward(from: 0);
  }

  List<Widget> _buildMarkers(BoxConstraints constraints, Size viewportSize) {
    if (widget.mapa.larguraMapa == 0 || widget.mapa.alturaMapa == 0) return [];

    return widget.mapa.pontosDeInteresse.map((ponto) {
      final chaveCanonica = '${widget.mapa.caminhoImagemMapa}#${ponto.uid}';
      final areaInfo = AreaHelper.getAreaInfo(ponto, chaveCache: chaveCanonica);
      if (areaInfo == null) return const SizedBox.shrink();

      final minX = areaInfo.bounds.left;
      final maxX = areaInfo.bounds.right;
      final minY = areaInfo.bounds.top;
      final maxY = areaInfo.bounds.bottom;
      final polygon = areaInfo.polygon;

      final relLeft = minX / widget.mapa.larguraMapa;
      final relTop = minY / widget.mapa.alturaMapa;
      final relWidth = (maxX - minX) / widget.mapa.larguraMapa;
      final relHeight = (maxY - minY) / widget.mapa.alturaMapa;

      final isLinha = ponto.whichTipoArea() == Mapa_PontoDeInteresse_TipoArea.linha;
      // Pontos de interesse que não possuem referências não devem ser desenhados, conforme fase 4.5.
      // Exceção: traçados vetoriais (linhas de vias ou caminhadas) são elementos topográficos
      // da rocha e devem sempre ser exibidos, mesmo se ainda não possuírem referência associada.
      if (!isLinha && !_poiToRefs.containsKey(ponto.uid)) {
        return const SizedBox.shrink();
      }

      bool isSelected = false;
      if (_selectedId != null) {
        if (_selectedId == ponto.uid) {
          isSelected = true;
        } else {
          final refs = _poiToRefs[_selectedId!];
          if (refs != null &&
              refs.isNotEmpty &&
              _focusedItemIndex < refs.length) {
            final focusedRef = refs[_focusedItemIndex];
            isSelected = focusedRef.pontosUids.contains(ponto.uid);
          }
        }
      }

      final double hitBoxPadding = 4.0;

      return Positioned(
        left: (relLeft * constraints.maxWidth) - hitBoxPadding,
        top: (relTop * constraints.maxHeight) - hitBoxPadding,
        width: (relWidth * constraints.maxWidth) + (hitBoxPadding * 2),
        height: (relHeight * constraints.maxHeight) + (hitBoxPadding * 2),
        child: GestureDetector(
          key: Key('marker_${ponto.uid}'),
          // HitTestBehavior default is deferToChild, which forwards the hit test down to CustomPainter.
          // This ensures accurate clicks on rotated polygons rather than their larger AABBs.
          onTap: () => _onMarkerTap(ponto, constraints, viewportSize),
          child: CustomPaint(
            painter: MarkerPainter(
              polygon: polygon,
              minX: minX,
              minY: minY,
              mapWidth: widget.mapa.larguraMapa.toDouble(),
              mapHeight: widget.mapa.alturaMapa.toDouble(),
              constraints: constraints,
              isSelected: isSelected,
              highlightIntensity: _highlightAnimation.value,
              highlightAnimation: _highlightAnimation,
              padding: hitBoxPadding,
              isLinha: ponto.whichTipoArea() == Mapa_PontoDeInteresse_TipoArea.linha,
              linha: ponto.whichTipoArea() == Mapa_PontoDeInteresse_TipoArea.linha ? ponto.linha : null,
              corHex: ponto.cor.isNotEmpty ? ponto.cor : null,
              chaveCache: chaveCanonica,
              zoomAtual: _transformationController.value.getMaxScaleOnAxis(),
              transformationController: _transformationController,
            ),
          ),
        ),
      );
    }).toList();
  }

  Widget _buildCardContentForResolved(
    Mapa_Referencia ref,
    ResolvedDataset resolved,
  ) {
    if (resolved.escalada != null) {
      return _buildEscaladaCard(ref, resolved.escalada!);
    } else if (resolved.setor != null) {
      return _buildSetorCard(ref, resolved.setor!);
    } else if (resolved.grupo != null) {
      return _buildGrupoCard(ref, resolved.grupo!);
    } else {
      return const SizedBox.shrink();
    }
  }

  /// Constrói o cartão flutuante para uma [Escalada], enriquecendo o subtítulo com modalidade,
  /// grau e proteções intermediárias e de parada (`X+Y`), além de incluir prévia higienizada da descrição.
  Widget _buildEscaladaCard(Mapa_Referencia ref, Escalada escalada) {
    String title = '';
    String subtitle = '';
    String? descricao;

    final modalidade = getModalidadeEscalada(escalada);
    final protecoes = getProtecoesString(escalada);

    switch (escalada.whichTipo()) {
      case Escalada_Tipo.viaEsportiva:
        title = escalada.viaEsportiva.nome;
        final grau = formatGradeString(escalada.viaEsportiva.dificuldade.name);
        final partes = [
          modalidade,
          if (grau.isNotEmpty) grau,
          if (protecoes.isNotEmpty) protecoes,
        ];
        subtitle = partes.join(' | ');
        descricao = escalada.viaEsportiva.descricao;
        break;
      case Escalada_Tipo.boulder:
        title = escalada.boulder.nome;
        final grau = formatGradeString(escalada.boulder.dificuldade.name);
        final partes = [
          modalidade,
          if (grau.isNotEmpty) grau,
        ];
        subtitle = partes.join(' | ');
        descricao = escalada.boulder.descricao;
        break;
      case Escalada_Tipo.viaMovel:
        title = escalada.viaMovel.nome;
        final grau = formatGradeString(escalada.viaMovel.dificuldade.name);
        final partes = [
          modalidade,
          if (grau.isNotEmpty) grau,
          if (protecoes.isNotEmpty) protecoes,
        ];
        subtitle = partes.join(' | ');
        descricao = escalada.viaMovel.descricao;
        break;
      case Escalada_Tipo.viaMultiplasEnfiadas:
        title = escalada.viaMultiplasEnfiadas.nome;
        final grau = formatGradeString(escalada.viaMultiplasEnfiadas.dificuldadeMaxima.name);
        final partes = [
          modalidade,
          if (grau.isNotEmpty) grau,
          if (protecoes.isNotEmpty) protecoes,
        ];
        subtitle = partes.join(' | ');
        descricao = escalada.viaMultiplasEnfiadas.descricao;
        break;
      case Escalada_Tipo.highline:
        title = escalada.highline.nome;
        subtitle = '$modalidade | ${escalada.highline.distancia}m';
        descricao = escalada.highline.descricao;
        break;
      default:
        break;
    }

    String getLabelsForRef(Mapa_Referencia ref) {
      return extrairRotuloReferencia(widget.mapa, ref);
    }

    final resolved = _refToResolved[ref];
    Widget construirCartao(EstadoTraducaoCroqui? estadoTraducao) {
      String previewDescricao = '';
      if (descricao != null && descricao.isNotEmpty) {
        final textoTraduzido =
            estadoTraducao
                ?.resolver(
                  escalada.uid,
                  CamposTraducaoCroqui.descricao,
                  descricao,
                )
                .texto ??
            descricao;
        previewDescricao = stripMarkdownForSubtitle(textoTraduzido);
      }

      return _buildBaseCard(
        title: title,
        subtitle: subtitle,
        description: previewDescricao.isNotEmpty ? previewDescricao : null,
        resolvedLabel: getLabelsForRef(ref),
        onClose: () {
          setState(() {
            _selectedId = null;
            _updateFeedbackNode();
          });
        },
        actionLabel: context.textos.pico.croquiMaisInfo,
        onAction: () {
          bool isOriginal = false;
          if (widget.initialSelectedId != null &&
              ref.pontosUids.contains(widget.initialSelectedId)) {
            isOriginal = true;
          }

          // Se isOriginal for true (foi a rota focada inicialmente),
          // SÓ faz pop se popOnActionIfOriginal for true.
          // Se estivermos dentro do carrossel (que passa false), queremos abrir a tela de via (push).
          if (isOriginal && widget.popOnActionIfOriginal) {
            AppNav.back(context);
          } else {
            TelemetryService.instance.logAcaoEscalada(
              widget.cragId,
              widget.setorContext?.nome ?? 'Geral',
              title,
              'abrir_detalhes',
              'mapa',
            );
            AppNav.toVia(
              context,
              cragId: widget.cragId,
              escalada: escalada,
              setor: resolved?.setor,
              grupo: resolved?.grupo,
            );
          }
        },
        secondaryActionLabel: escalada.mapas.isNotEmpty
            ? context.textos.pico.croquiVerMapas
            : null,
        onSecondaryAction: escalada.mapas.isNotEmpty
            ? () {
                TelemetryService.instance.logAcaoEscalada(
                  widget.cragId,
                  widget.setorContext?.nome ?? 'Geral',
                  title,
                  'abrir_mapas_escalada',
                  'mapa',
                );

                List<CarrosselItemData> mapasData;
                if (resolved != null) {
                  mapasData = resolved.resolverCarrosselUnificado();
                } else {
                  mapasData = escalada.mapas
                      .where((m) => m.caminhoImagemMapa.isNotEmpty)
                      .map(
                        (m) => CarrosselItemData(
                          mapaCaminhoImagem: m.caminhoImagemMapa,
                          setorContextNome: widget.setorContext?.nome,
                          grupoContextNome: widget.grupoContext?.nome,
                          escaladaContextNome: title,
                        ),
                      )
                      .toList();
                }

                AppNav.toMapas(
                  context,
                  cragId: widget.cragId,
                  mapas: mapasData,
                );
              }
            : null,
      );
    }

    final notificadorTraducao = DatasetRepository.instance?.gerenciadorTraducao
        .obterNotificador(widget.cragId);
    if (notificadorTraducao == null) {
      return construirCartao(null);
    }
    return ValueListenableBuilder<EstadoTraducaoCroqui>(
      valueListenable: notificadorTraducao,
      builder: (context, estadoTraducao, _) => construirCartao(estadoTraducao),
    );
  }

  /// Constrói o cartão flutuante de visualização rápida para um setor selecionado no mapa,
  /// exibindo as badges consolidadas de modalidades de escalada disponíveis.
  Widget _buildSetorCard(Mapa_Referencia ref, Setor setor) {
    final itens = ConsolidadorModalidades.consolidarSetor(setor);
    final rotuloRef = extrairRotuloReferencia(widget.mapa, ref);

    return _buildBaseCard(
      title: setor.nome,
      badges: itens.isNotEmpty ? BadgesModalidades(itens: itens) : null,
      resolvedLabel: rotuloRef,
      onClose: () {
        setState(() {
          _selectedId = null;
          _updateFeedbackNode();
        });
      },
      actionLabel: context.textos.pico.croquiIrParaSetor,
      onAction: () => AppNav.toSetor(context, setor: setor),
      secondaryActionLabel: setor.mapas.isNotEmpty
          ? context.textos.pico.croquiVerMapas
          : null,
      onSecondaryAction: setor.mapas.isNotEmpty
          ? () {
              const int indiceMapa = 0;

              final resolved = _refToResolved[ref];
              if (setor.mapas.length > 1) {
                final mapasData = setor.mapas
                    .map(
                      (m) => CarrosselItemData(
                        mapaCaminhoImagem: m.caminhoImagemMapa,
                        setorContextNome: setor.nome,
                        // Mantém contexto hierárquico se estiver aninhado
                        grupoContextNome: resolved?.grupo?.nome,
                      ),
                    )
                    .toList();

                AppNav.toMapas(
                  context,
                  cragId: widget.cragId,
                  mapas: mapasData,
                  initialIndex: indiceMapa,
                );
              } else {
                AppNav.toMapas(
                  context,
                  cragId: widget.cragId,
                  mapas: [
                    CarrosselItemData(
                      mapaCaminhoImagem: setor.mapas[0].caminhoImagemMapa,
                      setorContextNome: setor.nome,
                      grupoContextNome: resolved?.grupo?.nome,
                    ),
                  ],
                );
              }
            }
          : null,
    );
  }

  /// Constrói o cartão flutuante de visualização rápida para um grupo selecionado no mapa,
  /// exibindo uma linha de resumo quantitativo ('X setores • Y escaladas') e os badges de modalidades.
  Widget _buildGrupoCard(Mapa_Referencia ref, Grupo grupo) {
    final itens = ConsolidadorModalidades.consolidarGrupo(grupo);
    int totalEscaladas = 0;
    for (final s in grupo.setores) {
      if (s.hasConteudo()) {
        totalEscaladas += s.conteudo.escaladas.length;
      }
    }
    if (totalEscaladas == 0 && grupo.hasPrecomputados()) {
      totalEscaladas = grupo.precomputados.totalEscaladas;
    }
    final totalSetores = grupo.setores.length;
    final resumoTexto = ConsolidadorModalidades.formatarResumoGrupo(
      totalSetores: totalSetores,
      totalEscaladas: totalEscaladas,
    );
    final rotuloRef = extrairRotuloReferencia(widget.mapa, ref);

    return _buildBaseCard(
      title: grupo.nome,
      subtitle: resumoTexto,
      badges: itens.isNotEmpty ? BadgesModalidades(itens: itens) : null,
      resolvedLabel: rotuloRef,
      onClose: () {
        setState(() {
          _selectedId = null;
          _updateFeedbackNode();
        });
      },
      actionLabel: context.textos.pico.croquiIrParaGrupo,
      onAction: () => AppNav.toGrupo(context, grupo: grupo),
      secondaryActionLabel: grupo.mapas.isNotEmpty
          ? context.textos.pico.croquiVerMapas
          : null,
      onSecondaryAction: grupo.mapas.isNotEmpty
          ? () {
              const int indiceMapa = 0;

              if (grupo.mapas.length > 1) {
                final mapasData = grupo.mapas
                    .map(
                      (m) => CarrosselItemData(
                        mapaCaminhoImagem: m.caminhoImagemMapa,
                        grupoContextNome: grupo.nome,
                      ),
                    )
                    .toList();

                AppNav.toMapas(
                  context,
                  cragId: widget.cragId,
                  mapas: mapasData,
                  initialIndex: indiceMapa,
                );
              } else {
                AppNav.toMapas(
                  context,
                  cragId: widget.cragId,
                  mapas: [
                    CarrosselItemData(
                      mapaCaminhoImagem: grupo.mapas[0].caminhoImagemMapa,
                      grupoContextNome: grupo.nome,
                    ),
                  ],
                );
              }
            }
          : null,
    );
  }

  /// Constrói o cartão base flutuante para itens selecionados no mapa (vias, setores e grupos).
  ///
  /// Quando [description] for fornecido, exibe uma prévia textual de até 2 linhas com reticências
  /// sem comprometer a visibilidade do mapa.
  Widget _buildBaseCard({
    required String title,
    String? subtitle,
    Widget? badges,
    String? description,
    required String resolvedLabel,
    required VoidCallback onClose,
    required String actionLabel,
    required VoidCallback onAction,
    String? secondaryActionLabel,
    VoidCallback? onSecondaryAction,
  }) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          if (resolvedLabel.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: rustIron.withValues(alpha: 0.5),
                                ),
                              ),
                              child: Text(
                                resolvedLabel,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          if (title.toUpperCase() !=
                              resolvedLabel.toUpperCase())
                            Text(
                              title,
                              style: TextStyle(
                                color: rustIron,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                        ],
                      ),
                      if (subtitle != null && subtitle.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          style: TextStyle(
                            color: context.colors.ashGrey,
                            fontSize: 14,
                          ),
                        ),
                      ],
                      if (badges != null) ...[
                        const SizedBox(height: 6),
                        badges,
                      ],
                      if (description != null && description.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.close, color: Colors.white),
                  onPressed: onClose,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: Row(
                children: [
                  if (secondaryActionLabel != null && onSecondaryAction != null) ...[
                    Expanded(
                      child: TextButton.icon(
                        onPressed: onSecondaryAction,
                        icon: Icon(Icons.map, color: Colors.white, size: 16),
                        label: Text(
                          secondaryActionLabel,
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: TextButton.icon(
                      onPressed: onAction,
                      icon: Icon(
                        Icons.open_in_new,
                        color: AppColors.brandColor,
                        size: 16,
                      ),
                      label: Text(
                        actionLabel,
                        style: TextStyle(
                          color: AppColors.brandColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFloatingCard(BoxConstraints constraints, Size viewportSize) {
    if (_selectedId == null) return const SizedBox.shrink();

    final refs = _poiToRefs[_selectedId!];
    if (refs == null || refs.isEmpty) return const SizedBox.shrink();

    Widget content;
    if (refs.length > 1) {
      void changeItem(int newIndex) {
        if (newIndex < 0 || newIndex >= refs.length) return;

        setState(() {
          _focusedItemIndex = newIndex;
        });

        final newRef = refs[newIndex];
        final newResolved = _refToResolved[newRef];
        if (newResolved?.escalada != null) {
          TelemetryService.instance.logAcaoEscalada(
            widget.cragId,
            widget.setorContext?.nome ?? 'Geral',
            getEscaladaNome(newResolved!.escalada!),
            'selecionar_no_mapa',
            'mapa_swipe',
          );
        }

        if (_autoZoomEnabled && _imageSize != null) {
          final pontos = _getPontosForRef(newRef);
          _zoomToPoints(pontos, _imageSize!, viewportSize, ref: newRef);
        }
      }

      content = GestureDetector(
        onHorizontalDragEnd: (details) {
          final velocity = details.primaryVelocity ?? 0.0;
          if (velocity > 0) {
            if (_focusedItemIndex > 0) changeItem(_focusedItemIndex - 1);
          } else if (velocity < 0) {
            if (_focusedItemIndex < refs.length - 1) {
              changeItem(_focusedItemIndex + 1);
            }
          }
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 8.0, bottom: 0.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left),
                    color: _focusedItemIndex > 0
                        ? rustIron
                        : fishBone.withValues(alpha: 0.3),
                    onPressed: _focusedItemIndex > 0
                        ? () => changeItem(_focusedItemIndex - 1)
                        : null,
                  ),
                  ...List.generate(refs.length, (index) {
                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: index == _focusedItemIndex
                            ? rustIron
                            : fishBone.withValues(alpha: 0.3),
                      ),
                    );
                  }),
                  IconButton(
                    icon: const Icon(Icons.chevron_right),
                    color: _focusedItemIndex < refs.length - 1
                        ? rustIron
                        : fishBone.withValues(alpha: 0.3),
                    onPressed: _focusedItemIndex < refs.length - 1
                        ? () => changeItem(_focusedItemIndex + 1)
                        : null,
                  ),
                ],
              ),
            ),
            Flexible(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: KeyedSubtree(
                  key: ValueKey(_focusedItemIndex),
                  child: _buildCardContentForResolved(
                    refs[_focusedItemIndex],
                    _refToResolved[refs[_focusedItemIndex]]!,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    } else {
      content = _buildCardContentForResolved(
        refs.first,
        _refToResolved[refs.first]!,
      );
    }

    return GestureDetector(
      onTap: () {}, // Consome toques para não fechar o overlay
      child: Card(
        color: context.colors.caveShadow,
        elevation: 8,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: context.colors.graniteEdge, width: 1),
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.5,
          ),
          child: content,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    if (widget.mapa.larguraMapa == 0 || widget.mapa.alturaMapa == 0) {
      return const SizedBox.shrink(); // Mapa inválido
    }

    final bodyContent = LayoutBuilder(
      builder: (context, viewportConstraints) {
        final viewportSize = Size(
          viewportConstraints.maxWidth,
          viewportConstraints.maxHeight,
        );
        _viewportSize = viewportSize;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (details) {
            final agora = DateTime.now();
            if (_ultimoToqueTimestamp != null &&
                agora.difference(_ultimoToqueTimestamp!) <
                    const Duration(milliseconds: 300) &&
                _ultimaPosicaoToque != null &&
                (details.localPosition - _ultimaPosicaoToque!).distance <
                    40.0) {
              _ultimoToqueTimestamp = null;
              _ultimaPosicaoToque = null;
              _aoExecutarDuploToque(details, viewportSize);
              return;
            }
            _ultimoToqueTimestamp = agora;
            _ultimaPosicaoToque = details.localPosition;
          },
          onTap: () {
            if (_selectedId != null) {
              setState(() {
                _selectedId = null;
                _updateFeedbackNode();
              });
            } else {
              _highlightController.forward(from: 0.0).then((_) {
                _highlightController.reverse();
              });
            }
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Camada 1: Canvas do Mapa com revelação coordenada após carregamento
              FutureBuilder<ImageProvider?>(
                future: _imageProviderFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Center(
                      child: CircularProgressIndicator(color: rustIron),
                    );
                  }

                  if (!snapshot.hasData || snapshot.data == null) {
                    return const SizedBox.shrink();
                  }

                  return AnimatedOpacity(
                    opacity: 1.0,
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeIn,
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: InteractiveViewer(
                      transformationController: _transformationController,
                      boundaryMargin: EdgeInsets.zero,
                      minScale: 1.0,
                      maxScale: 10.0,
                      constrained: true,
                      panEnabled:
                          widget.delegadoArrastoCarrossel == null ||
                          _estaAmpliado,
                      onInteractionStart: (details) {
                        _escalaNoInicioDoGesto =
                            _transformationController.value.getMaxScaleOnAxis();
                        final delegado = widget.delegadoArrastoCarrossel;
                        if (delegado != null &&
                            !_estaAmpliado &&
                            details.pointerCount == 1) {
                          delegado.aoIniciarArrasto(details);
                        }
                      },
                      onInteractionUpdate: (details) {
                        final delegado = widget.delegadoArrastoCarrossel;
                        if (delegado == null) return;
                        if (_estaAmpliado || details.pointerCount != 1) {
                          delegado.aoCancelarArrasto();
                        } else {
                          delegado.aoAtualizarArrasto(details);
                        }
                      },
                      onInteractionEnd: (details) {
                        final double escalaFinal =
                            _transformationController.value.getMaxScaleOnAxis();
                        if ((escalaFinal - _escalaNoInicioDoGesto).abs() > 0.05) {
                          _usuarioAjustouZoomManualmente = true;
                        }
                        final delegado = widget.delegadoArrastoCarrossel;
                        if (delegado != null) {
                          if (details.pointerCount > 0) {
                            delegado.aoCancelarArrasto();
                          } else {
                            delegado.aoFinalizarArrasto(details);
                          }
                        }
                      },
                      child: Center(
                        child: AspectRatio(
                          aspectRatio:
                              widget.mapa.larguraMapa / widget.mapa.alturaMapa,
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              _imageSize = Size(
                                constraints.maxWidth,
                                constraints.maxHeight,
                              );
                              if (!_initialZoom &&
                                  _selectedId != null &&
                                  _autoZoomEnabled) {
                                _initialZoom = true;
                                Mapa_PontoDeInteresse? targetMarker;
                                for (var p in widget.mapa.pontosDeInteresse) {
                                  if (p.uid == _selectedId) {
                                    targetMarker = p;
                                    break;
                                  }
                                }
                                if (targetMarker != null) {
                                  WidgetsBinding.instance.addPostFrameCallback((
                                    _,
                                  ) {
                                    if (mounted) {
                                      _onMarkerTap(
                                        targetMarker!,
                                        constraints,
                                        viewportSize,
                                        isUserInteraction: false,
                                      );
                                    }
                                  });
                                }
                              }
                              return RepaintBoundary(
                                child: Stack(
                                  children: [
                                    Image(
                                      image: snapshot.data!,
                                      fit: BoxFit.contain,
                                      width: constraints.maxWidth,
                                      height: constraints.maxHeight,
                                      frameBuilder: (
                                        context,
                                        child,
                                        frame,
                                        wasSynchronouslyLoaded,
                                      ) {
                                        if (!_medicaoMapaConcluida &&
                                            (frame != null ||
                                                wasSynchronouslyLoaded)) {
                                          _medicaoMapaConcluida = true;
                                          _cronometroAberturaMapa.stop();
                                          final isBaixado = DatasetRepository
                                                  .instance
                                                  ?.isPicoDownloaded(
                                                    widget.cragId,
                                                  ) ??
                                              false;
                                          final modoAcesso =
                                              isBaixado ? 'offline' : 'online';
                                          final origemImagem =
                                              ProvedorImagemAresta
                                                      .obterUltimaOrigemImagem(
                                                    widget
                                                        .mapa.caminhoImagemMapa,
                                                    picoId: widget.cragId,
                                                  ) ??
                                                  (isBaixado
                                                      ? 'downloads'
                                                      : 'cdn_remoto');
                                          final nomeContexto =
                                              widget.setorContext?.nome ??
                                                  widget.grupoContext?.nome ??
                                                  'Geral';
                                          ServicoPerformance.instancia
                                              .registrarAbrirMapaInterativo(
                                            idCroqui: widget.cragId,
                                            nomeSetor: nomeContexto,
                                            modoAcesso: modoAcesso,
                                            origemImagem: origemImagem,
                                            duracaoMs: _cronometroAberturaMapa
                                                .elapsedMilliseconds,
                                          );
                                        }
                                        return child;
                                      },
                                      errorBuilder: (context, error, stackTrace) =>
                                          const Center(
                                            child: Icon(
                                              Icons.broken_image,
                                              color: Colors.grey,
                                              size: 50,
                                            ),
                                          ),
                                    ),
                                    ..._buildMarkers(constraints, viewportSize),
                                    CamadaBolhasAlertaMapa(
                                      viewModel: _alertasViewModel,
                                      transformationController:
                                          _transformationController,
                                      larguraCanvas: constraints.maxWidth,
                                      alturaCanvas: constraints.maxHeight,
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                    ),
                  );
                },
              ),

              // Camada 2: Controles Flutuantes Inferiores (Botão de Recentralizar e Card Flutuante)
              //
              // Estruturados em uma única Column alinhada na base da tela para que o botão de
              // recentralizar/GPS seja automaticamente empurrado para cima do card flutuante com
              // espaçamento responsivo, prevenindo qualquer sobreposição visual independentemente
              // da altura dinâmica do card (títulos multi-linha, badges, descrições longas ou
              // controles de paginação de múltiplos itens).
              Positioned(
                bottom: 20 + MediaQuery.of(context).padding.bottom,
                left: 20,
                right: 20,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: FloatingActionButton(
                        heroTag: 'recentralizar_mapa_interativo',
                        backgroundColor:
                            Theme.of(context).brightness == Brightness.dark
                                ? context.colors.caveShadow
                                : context.colors.chalkWhite,
                        foregroundColor: AppColors.brandColor,
                        mini: true,
                        onPressed: _recentralizarImagem,
                        tooltip: context.textos.pico.croquiCentralizarTooltip,
                        child: const Icon(Icons.my_location),
                      ),
                    ),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeInOut,
                      child: _selectedId != null
                          ? Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: _buildFloatingCard(
                                viewportConstraints,
                                viewportSize,
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
              // Camada 4: Botão de Navegação "Subir" (Up)
              // Um botão dinâmico exibido apenas quando existe um mapa
              // de nível hierárquico superior (ex: Setor -> Grupo, ou Grupo -> Geral).
              Builder(
                builder: (context) {
                  final upDest = MapHierarchyResolver.resolveUpDestination(
                    pico: widget.pico,
                    setorContext: widget.setorContext,
                    grupoContext: widget.grupoContext,
                  );

                  if (upDest == null) {
                    return const SizedBox.shrink();
                  }

                  return Positioned(
                    top: 10,
                    left: 10,
                    child: SafeArea(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth:
                              MediaQuery.of(context).size.width * 0.45,
                        ),
                        child: ActionChip(
                          side: BorderSide.none,
                          backgroundColor: AppColors.brandColor,
                          avatar: Icon(
                            Icons.turn_left_outlined,
                            color: Colors.white,
                            size: 18,
                          ),
                          label: Text(
                            upDest.label,
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          onPressed: () {
                            TelemetryService.instance
                                .logNavegacaoHierarquica(
                                  widget.cragId,
                                  upDest.label,
                                );
                            AppNav.toMapas(
                              context,
                              cragId: widget.cragId,
                              mapas: upDest.mapasData,
                            );
                          },
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );

    // Se hideAppBar for true, retornamos apenas o corpo embrulhado em um SafeArea
    // para garantir que os botões absolutos não fiquem escondidos na status bar.
    if (widget.hideAppBar) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(child: bodyContent),
      );
    }

    // Comportamento padrão (Standalone)
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black.withValues(alpha: 0.5),
        elevation: 0,
        leading: BotaoVoltarComRetornoInicio(
          corIcone: Colors.white,
          aoVoltar: () => AppNav.back(context),
        ),
        title: Text(
          context.textos.pico.croquiTituloPagina,
          style: const TextStyle(color: Colors.white),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          buildFeedbackButton(context, color: Colors.white),
          const SizedBox(width: 12),
        ],
      ),
      body: bodyContent,
    );
  }
}

class AreaInfo {
  final List<Offset> polygon;
  final Rect bounds;

  AreaInfo({required this.polygon, required this.bounds});
}

/// Helper class that converts Protobuf marker bounds (`Mapa_PontoDeInteresse`)
/// into a polygon of relative/absolute coordinates and calculates its enclosing
/// Axis-Aligned Bounding Box (AABB). This is used to create a `Positioned` widget
/// and to power the precise `MarkerPainter` hit-testing.
class AreaHelper {
  /// Computes a list of vertices forming the polygon for a given marker,
  /// along with its encompassing AABB. Returns `null` if the shape is not supported.
  static AreaInfo? getAreaInfo(
    Mapa_PontoDeInteresse ponto, {
    required String chaveCache,
  }) {
    List<Offset> polygon = [];
    double minX, minY, maxX, maxY;

    switch (ponto.whichTipoArea()) {
      case Mapa_PontoDeInteresse_TipoArea.circulo:
        final c = ponto.circulo;
        final int points = 32;
        for (int i = 0; i < points; i++) {
          final double theta = 2.0 * math.pi * i / points;
          polygon.add(
            Offset(
              c.x + c.raio * math.cos(theta),
              c.y + c.raio * math.sin(theta),
            ),
          );
        }
        minX = (c.x - c.raio).toDouble();
        maxX = (c.x + c.raio).toDouble();
        minY = (c.y - c.raio).toDouble();
        maxY = (c.y + c.raio).toDouble();
        break;

      case Mapa_PontoDeInteresse_TipoArea.quadrado:
        final q = ponto.quadrado;
        final double l2 = q.lado / 2.0;
        final List<Offset> corners = [
          Offset(-l2, -l2),
          Offset(l2, -l2),
          Offset(l2, l2),
          Offset(-l2, l2),
        ];
        for (var corner in corners) {
          polygon.add(Offset(q.x + corner.dx, q.y + corner.dy));
        }
        minX = polygon.map((p) => p.dx).reduce(math.min);
        maxX = polygon.map((p) => p.dx).reduce(math.max);
        minY = polygon.map((p) => p.dy).reduce(math.min);
        maxY = polygon.map((p) => p.dy).reduce(math.max);
        break;

      case Mapa_PontoDeInteresse_TipoArea.retangulo:
        final b = ponto.retangulo;
        final double w2 = b.comprimento / 2.0;
        final double h2 = b.largura / 2.0;
        final double angle = (b.anguloGrausX100 / 100.0) * math.pi / 180.0;

        final List<Offset> corners = [
          Offset(-w2, -h2),
          Offset(w2, -h2),
          Offset(w2, h2),
          Offset(-w2, h2),
        ];

        for (var corner in corners) {
          final double rotatedX =
              b.x + corner.dx * math.cos(angle) - corner.dy * math.sin(angle);
          final double rotatedY =
              b.y + corner.dx * math.sin(angle) + corner.dy * math.cos(angle);
          polygon.add(Offset(rotatedX, rotatedY));
        }

        minX = polygon.map((p) => p.dx).reduce(math.min);
        maxX = polygon.map((p) => p.dx).reduce(math.max);
        minY = polygon.map((p) => p.dy).reduce(math.min);
        maxY = polygon.map((p) => p.dy).reduce(math.max);
        break;

      case Mapa_PontoDeInteresse_TipoArea.poligono:
        final al = ponto.poligono;
        if (al.coordenadas.length < 2) return null;
        for (int i = 0; i < al.coordenadas.length; i += 2) {
          polygon.add(
            Offset(
              al.coordenadas[i].toDouble(),
              al.coordenadas[i + 1].toDouble(),
            ),
          );
        }
        minX = polygon.map((p) => p.dx).reduce(math.min);
        maxX = polygon.map((p) => p.dx).reduce(math.max);
        minY = polygon.map((p) => p.dy).reduce(math.min);
        maxY = polygon.map((p) => p.dy).reduce(math.max);
        break;

      case Mapa_PontoDeInteresse_TipoArea.linha:
        final linha = ponto.linha;
        if (linha.hasCompilado() && linha.compilado.caminhoSvg.isNotEmpty) {
          final comp = linha.compilado;
          final caminho = ConstrutorCaminhoTrajeto.obterCaminho(
            chaveCache: chaveCache,
            caminhoSvg: comp.caminhoSvg,
            estilo: linha.estilo,
          );

          polygon = ConstrutorCaminhoTrajeto.amostrarSegmentos(caminho);

          final pathBounds = caminho.getBounds();
          double calcMinX = pathBounds.left;
          double calcMaxX = pathBounds.right;
          double calcMinY = pathBounds.top;
          double calcMaxY = pathBounds.bottom;

          if (comp.hasCaixaDelimitadora()) {
            final caixa = comp.caixaDelimitadora;
            final double w2 = caixa.comprimento / 2.0;
            final double h2 = caixa.largura / 2.0;
            final caixaMinX = caixa.x - w2;
            final caixaMaxX = caixa.x + w2;
            final caixaMinY = caixa.y - h2;
            final caixaMaxY = caixa.y + h2;

            calcMinX = math.min(calcMinX, caixaMinX);
            calcMaxX = math.max(calcMaxX, caixaMaxX);
            calcMinY = math.min(calcMinY, caixaMinY);
            calcMaxY = math.max(calcMaxY, caixaMaxY);
          }

          minX = calcMinX;
          maxX = calcMaxX;
          minY = calcMinY;
          maxY = calcMaxY;
        } else if (linha.hasConteudo() && linha.conteudo.nos.isNotEmpty) {
          for (var no in linha.conteudo.nos) {
            polygon.add(Offset(no.x.toDouble(), no.y.toDouble()));
          }
          minX = polygon.map((p) => p.dx).reduce(math.min);
          maxX = polygon.map((p) => p.dx).reduce(math.max);
          minY = polygon.map((p) => p.dy).reduce(math.min);
          maxY = polygon.map((p) => p.dy).reduce(math.max);
        } else {
          return null;
        }
        break;

      default:
        return null;
    }

    return AreaInfo(
      polygon: polygon,
      bounds: Rect.fromLTRB(minX, minY, maxX, maxY),
    );
  }
}

class MapaResolutionResult {
  final Mapa mapa;
  final List<Escalada> escaladas;
  final List<ArquivoSetor> setores;

  MapaResolutionResult({
    required this.mapa,
    required this.escaladas,
    required this.setores,
  });
}

class MapHelper {
  static MapaResolutionResult resolveMapaAndContext({
    required Pico pico,
    required String mapaCaminhoImagem,
    String? setorContextNome,
    String? grupoContextNome,
  }) {
    Mapa? mapa;

    // Busca o mapa nas diferentes estruturas do Pico
    if (pico.hasMapasGerais() && pico.mapasGerais.hasConteudo()) {
      for (var m in pico.mapasGerais.conteudo.mapas) {
        if (m.caminhoImagemMapa == mapaCaminhoImagem) {
          mapa = m;
          break;
        }
      }
    }

    if (mapa == null) {
      for (var sg in pico.setoresOuGrupos) {
        if (sg.whichTipo() == SetorOuGrupo_Tipo.setor &&
            sg.setor.hasConteudo()) {
          for (var m in sg.setor.conteudo.mapas) {
            if (m.caminhoImagemMapa == mapaCaminhoImagem) {
              mapa = m;
              break;
            }
          }
        } else if (sg.whichTipo() == SetorOuGrupo_Tipo.grupo &&
            sg.grupo.hasConteudo()) {
          for (var m in sg.grupo.conteudo.mapas) {
            if (m.caminhoImagemMapa == mapaCaminhoImagem) {
              mapa = m;
              break;
            }
          }
          if (mapa != null) break;

          // Busca nos sub-setores do grupo
          for (var s in sg.grupo.conteudo.setores) {
            if (s.hasConteudo()) {
              for (var m in s.conteudo.mapas) {
                if (m.caminhoImagemMapa == mapaCaminhoImagem) {
                  mapa = m;
                  break;
                }
              }
            }
            if (mapa != null) break;
          }
        }
        if (mapa != null) break;
      }
    }

    if (mapa == null) {
      // Map might be in a via (Multipitch etc)
      for (var sg in pico.setoresOuGrupos) {
        if (sg.whichTipo() == SetorOuGrupo_Tipo.setor &&
            sg.setor.hasConteudo()) {
          for (var esc in sg.setor.conteudo.escaladas) {
            for (var m in esc.mapas) {
              if (m.caminhoImagemMapa == mapaCaminhoImagem) {
                mapa = m;
                break;
              }
            }
            if (mapa != null) break;
          }
        } else if (sg.whichTipo() == SetorOuGrupo_Tipo.grupo &&
            sg.grupo.hasConteudo()) {
          for (var s in sg.grupo.conteudo.setores) {
            if (s.hasConteudo()) {
              for (var esc in s.conteudo.escaladas) {
                for (var m in esc.mapas) {
                  if (m.caminhoImagemMapa == mapaCaminhoImagem) {
                    mapa = m;
                    break;
                  }
                }
                if (mapa != null) break;
              }
            }
            if (mapa != null) break;
          }
        }
        if (mapa != null) break;
      }
    }

    // Identifica os contextos
    Setor? matchedSetor;
    Grupo? matchedGrupo;

    if (setorContextNome != null) {
      for (var sg in pico.setoresOuGrupos) {
        if (sg.whichTipo() == SetorOuGrupo_Tipo.setor &&
            sg.setor.hasConteudo()) {
          if (sg.setor.conteudo.nome == setorContextNome) {
            matchedSetor = sg.setor.conteudo;
            break;
          }
        } else if (sg.whichTipo() == SetorOuGrupo_Tipo.grupo &&
            sg.grupo.hasConteudo()) {
          for (var s in sg.grupo.conteudo.setores) {
            if (s.hasConteudo() && s.conteudo.nome == setorContextNome) {
              matchedSetor = s.conteudo;
              break;
            }
          }
          if (matchedSetor != null) break;
        }
      }
    }

    if (grupoContextNome != null) {
      for (var sg in pico.setoresOuGrupos) {
        if (sg.whichTipo() == SetorOuGrupo_Tipo.grupo &&
            sg.grupo.hasConteudo()) {
          if (sg.grupo.conteudo.nome == grupoContextNome) {
            matchedGrupo = sg.grupo.conteudo;
            break;
          }
        }
      }
    }

    List<Escalada> escaladas = [];
    List<ArquivoSetor> setores = [];

    if (matchedSetor != null) {
      escaladas = matchedSetor.escaladas;
    } else if (matchedGrupo != null) {
      for (var s in matchedGrupo.setores) {
        if (s.hasConteudo()) {
          // Se o setor não tem mapa próprio, suas escaladas devem estar no mapa do grupo.
          if (s.conteudo.mapas.isEmpty) {
            escaladas.addAll(s.conteudo.escaladas);
          }
        }
      }
      setores = matchedGrupo.setores;
    } else {
      for (var sg in pico.setoresOuGrupos) {
        if (sg.whichTipo() == SetorOuGrupo_Tipo.setor &&
            sg.setor.hasConteudo()) {
          if (sg.setor.conteudo.mapas.isEmpty) {
            escaladas.addAll(sg.setor.conteudo.escaladas);
          }
          setores.add(sg.setor);
        } else if (sg.whichTipo() == SetorOuGrupo_Tipo.grupo &&
            sg.grupo.hasConteudo()) {
          if (sg.grupo.conteudo.mapas.isEmpty) {
            for (var s in sg.grupo.conteudo.setores) {
              if (s.hasConteudo() && s.conteudo.mapas.isEmpty) {
                escaladas.addAll(s.conteudo.escaladas);
              }
            }
          }
        }
      }
    }

    return MapaResolutionResult(
      mapa: mapa ?? Mapa(),
      escaladas: escaladas,
      setores: setores,
    );
  }
}

/// Pintor customizado (`CustomPainter`) responsável por desenhar marcadores e traçados vetoriais do mapa,
/// além de realizar detecção precisa de toques (`hitTest`).
///
/// Opera no espaço de coordenadas local delimitado pelo widget `Positioned`, que atua como
/// uma caixa delimitadora alinhada aos eixos (AABB) ao redor do marcador. As coordenadas absolutas
/// do mapa são transladadas por `minX`/`minY` e escaladas para as restrições da interface (`constraints`)
/// proporcionalmente com base nas dimensões originais da imagem (`mapWidth`/`mapHeight`).
class MarkerPainter extends CustomPainter {
  final List<Offset> polygon;
  final double minX;
  final double minY;
  final double mapWidth;
  final double mapHeight;
  final BoxConstraints constraints;
  final bool isSelected;
  final double _highlightIntensityFixo;
  final Animation<double>? highlightAnimation;
  final double padding;
  final bool isLinha;
  final LinhaTrajeto? linha;
  final String? corHex;
  final String? chaveCache;
  final double zoomAtual;
  final TransformationController? transformationController;

  MarkerPainter({
    required this.polygon,
    required this.minX,
    required this.minY,
    required this.mapWidth,
    required this.mapHeight,
    required this.constraints,
    required this.isSelected,
    double highlightIntensity = 0.0,
    this.highlightAnimation,
    required this.padding,
    this.isLinha = false,
    this.linha,
    this.corHex,
    this.chaveCache,
    this.zoomAtual = 1.0,
    this.transformationController,
  }) : _highlightIntensityFixo = highlightIntensity,
       super(
         repaint:
             (highlightAnimation != null && transformationController != null)
                 ? Listenable.merge([
                     highlightAnimation,
                     transformationController,
                   ])
                 : (highlightAnimation ?? transformationController),
       );

  /// Intensidade atual do pulso de destaque (0.0 a 1.0).
  ///
  /// Prioriza o valor dinâmico de [highlightAnimation] quando vinculado ao controlador,
  /// caindo para o valor estático informado no construtor em testes isolados.
  double get highlightIntensity =>
      highlightAnimation?.value ?? _highlightIntensityFixo;

  double get _intensidadePulsoEfetiva => highlightIntensity;

  /// Fator de zoom efetivo da visualização atual.
  ///
  /// Prioriza o valor extraído diretamente da matriz do [transformationController] se
  /// fornecido, ou o [zoomAtual] informado manualmente (ex: em testes unitários).
  double get _zoomEfetivo {
    if (transformationController != null) {
      final double scale = transformationController!.value.getMaxScaleOnAxis();
      if (scale > 0) return scale;
    }
    return zoomAtual > 0 ? zoomAtual : 1.0;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (isLinha) {
      _paintLinha(canvas, size);
      return;
    }

    _paintAreaFechada(canvas, size);
  }

  /// Renderiza a linha vetorial em múltiplas camadas no espaço do viewport local da tela.
  ///
  /// **Racional de Design e Fidelidade 1:1 com o Editor:**
  /// - Aplica o estilo de traço (tracejado, pontilhado) diretamente após projetar o caminho para a
  ///   tela, garantindo intervalos nítidos e consistentes em qualquer resolução de imagem.
  /// - A espessura do traço e dos halos é escalada proporcionalmente com [scaleX], evitando
  ///   traços massivos em telas móveis e mantendo a delicadeza visual do croqui.
  /// - As camadas incluem: halo de seleção, pulso luminoso ao tocar fora, casing de contraste escuro,
  ///   traço principal colorido e marcadores de base/proteção pré-compilados.
  void _paintLinha(Canvas canvas, Size size) {
    if (polygon.isEmpty) return;

    final scaleX = constraints.maxWidth / mapWidth;
    final scaleY = constraints.maxHeight / mapHeight;

    Path localPath;
    if (linha != null && linha!.hasCompilado() && linha!.compilado.caminhoSvg.isNotEmpty) {
      // 1. Obtém o caminho contínuo (SOLIDO) da base SVG para transformar sem distorcer o tracejado
      final baseContinuous = ConstrutorCaminhoTrajeto.obterCaminho(
        chaveCache: '${chaveCache ?? "linha"}_base_continuo',
        caminhoSvg: linha!.compilado.caminhoSvg,
        estilo: LinhaTrajeto_EstiloTraco.SOLIDO,
      );

      final matrix = Matrix4.identity()
        ..translateByDouble(padding, padding, 0.0, 1.0)
        ..scaleByDouble(scaleX, scaleY, 1.0, 1.0)
        ..translateByDouble(-minX, -minY, 0.0, 1.0);

      final transformedPath = baseContinuous.transform(matrix.storage);

      // 2. Aplica o estilo de traço diretamente no espaço do viewport de tela
      final cacheKeyViewport = '${chaveCache ?? "linha"}_${constraints.maxWidth.toInt()}x${constraints.maxHeight.toInt()}';
      localPath = ConstrutorCaminhoTrajeto.aplicarEstiloNoViewport(
        transformedPath,
        linha!.estilo,
        chaveCache: cacheKeyViewport,
      );
    } else {
      final basePolyPath = Path();
      for (int i = 0; i < polygon.length; i++) {
        final p = polygon[i];
        final lx = ((p.dx - minX) * scaleX) + padding;
        final ly = ((p.dy - minY) * scaleY) + padding;
        if (i == 0) {
          basePolyPath.moveTo(lx, ly);
        } else {
          basePolyPath.lineTo(lx, ly);
        }
      }
      final estilo = linha != null ? linha!.estilo : LinhaTrajeto_EstiloTraco.SOLIDO;
      localPath = ConstrutorCaminhoTrajeto.aplicarEstiloNoViewport(
        basePolyPath,
        estilo,
      );
    }

    final double espessuraNominal = (linha?.hasEspessura() == true && linha!.espessura > 0)
        ? linha!.espessura.toDouble()
        : 3.0;
    // Projeção estritamente proporcional 1:1 baseada na escala dos pixels da imagem no viewport,
    // sem multiplicadores arbitrários ou limites mínimos artificiais (clamps).
    final double espessuraVisual = espessuraNominal * scaleX;
    final Color corBase = ConstrutorCaminhoTrajeto.converterCorHex(
      corHex,
      fallback: ConstrutorCaminhoTrajeto.corPadraoAmarelo,
    );

    // Quando selecionado, a cor do traçado muda ativamente para alto contraste (ex: amarelo -> laranja)
    final Color corLinha = isSelected ? PincelDestaqueMapa.obterCorDestaque(corBase) : corBase;

    // Camada 1: Halo de Seleção (justo e bem pertinho do traçado para não dificultar a visualização da rocha)
    if (isSelected) {
      final haloPaint = Paint()
        ..color = corLinha.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = espessuraVisual + 2.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5);
      canvas.drawPath(localPath, haloPaint);
    }

    // Camada 2: Halo de Pulso (ao tocar fora de área clicável)
    final double pulso = _intensidadePulsoEfetiva;
    if (!isSelected && pulso > 0.0) {
      final pulsePaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.8 * pulso)
        ..style = PaintingStyle.stroke
        ..strokeWidth = espessuraVisual + (4.0 * pulso)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 2.0);
      canvas.drawPath(localPath, pulsePaint);
    }

    // Camada 3: Casing de Contraste para leitura sobre qualquer rocha
    final casingPaint = Paint()
      ..color = Colors.black.withValues(alpha: isSelected ? 0.6 : 0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = espessuraVisual + 1.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(localPath, casingPaint);

    // Camada 4: Traço Principal
    final corePaint = Paint()
      ..color = isSelected ? corLinha : corLinha.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = espessuraVisual
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(localPath, corePaint);

    // Camada 5: Marcadores Compilados
    if (linha != null && linha!.hasCompilado() && linha!.compilado.marcadores.isNotEmpty) {
      _paintMarcadores(canvas, scaleX, scaleY, corLinha);
    }
  }

  /// Desenha os marcadores pré-posicionados ao longo da linha com fidelidade estética 1:1 ao editor (padrão Ouroboulder).
  ///
  /// Para círculos identificadores (`CIRCULO_IDENTIFICADOR` e `INICIO_AGACHADO`), aplica:
  /// 1. Repouso: Fundo preto neutro (#1A1A1A), texto branco e contorno escuro sutil (1.0px a 1.2px).
  /// 2. Selecionado: Fundo sempre preto neutro (#1A1A1A), borda colorida com a cor de destaque ([corLinha]) e halo sutil e justo.
  /// 3. Borda branca intermediária eliminada.
  /// 4. Rótulo ampliado para preencher 75-80% do diâmetro útil do círculo.
  ///
  /// Para setas direcionais (`SETA_DIRECIONAL`), renderiza a geometria triangular orientada pelo ângulo da tangente.
  void _paintMarcadores(Canvas canvas, double scaleX, double scaleY, Color corLinha) {
    for (final m in linha!.compilado.marcadores) {
      final lx = ((m.x - minX) * scaleX) + padding;
      final ly = ((m.y - minY) * scaleY) + padding;
      final center = Offset(lx, ly);

      switch (m.tipo) {
        case NoTrajeto_TipoNo.CIRCULO_IDENTIFICADOR:
        case NoTrajeto_TipoNo.INICIO_AGACHADO:
        case NoTrajeto_TipoNo.FIM_TOP:
          final double baseR = m.hasRaio() && m.raio > 0 ? m.raio.toDouble() : 19.0;
          // Escala estritamente proporcional 1:1 baseada nos pixels da imagem do editor
          final double r = baseR * scaleX;

          // 1. Fundo do círculo: SEMPRE preto neutro (#1A1A1A), não muda para preenchimento colorido
          final fillPaint = Paint()
            ..color = const Color(0xFF1A1A1A)
            ..style = PaintingStyle.fill;
          canvas.drawCircle(center, r, fillPaint);

          // 2. Borda do círculo:
          // - Quando selecionado: utiliza exatamente o mesmo pincel de borda luminosa dos círculos avulsos
          // - Em repouso: contorno preto sutil (1.2px) para alto contraste com qualquer rocha
          if (isSelected) {
            final borderPaint = PincelDestaqueMapa.obterPincelBordaDestaque(corLinha);
            canvas.drawCircle(center, r, borderPaint);
          } else {
            final borderCirclePaint = Paint()
              ..color = Colors.black.withValues(alpha: 0.85)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.2;
            canvas.drawCircle(center, r, borderCirclePaint);

            // Pulso de highlight branco ao tocar fora de qualquer área do mapa
            final double pulso = _intensidadePulsoEfetiva;
            if (pulso > 0.0) {
              final pulseBorder = PincelDestaqueMapa.obterPincelBordaPulso(
                pulso,
                espessuraBase: math.max(2.0, 2.5 * scaleX),
              );
              canvas.drawCircle(center, r, pulseBorder);
            }
          }

          // 4. Texto em negrito centralizado com dimensionamento proporcional (~80% do diâmetro)
          // Como o fundo é sempre #1A1A1A, a cor do texto é sempre branca!
          if (m.rotulo.isNotEmpty) {
            final double fallbackFonte = m.rotulo.length <= 1
                ? baseR * 1.50
                : (m.rotulo.length == 2 ? baseR * 1.30 : baseR * 1.15);
            final double baseFonte = m.hasTamanhoFonte() && m.tamanhoFonte > 0
                ? m.tamanhoFonte.toDouble()
                : math.max(9.0, fallbackFonte);
            final double fontSize = baseFonte * scaleX;

            final tp = ConstrutorCaminhoTrajeto.obterTextPainterMarcador(
              rotulo: m.rotulo,
              tamanhoFonte: fontSize,
            );
            tp.paint(canvas, Offset(lx - tp.width / 2.0, ly - tp.height / 2.0));
          }
          break;

        case NoTrajeto_TipoNo.SETA_DIRECIONAL:
          final double baseR = m.hasRaio() && m.raio > 0 ? m.raio.toDouble() : 12.0;
          final double r = baseR * scaleX;
          final double angDeg = m.anguloGrausX100 / 100.0;
          final double angRad = angDeg * (math.pi / 180.0);

          canvas.save();
          canvas.translate(lx, ly);
          canvas.rotate(angRad);

          final double factor = r / 12.0;
          final setaPath = Path()
            ..moveTo(8.0 * factor, 0.0)
            ..lineTo(-6.0 * factor, -6.0 * factor)
            ..lineTo(-3.0 * factor, 0.0)
            ..lineTo(-6.0 * factor, 6.0 * factor)
            ..close();

          final fillSeta = Paint()
            ..color = corLinha
            ..style = PaintingStyle.fill;
          canvas.drawPath(setaPath, fillSeta);

          final strokeSeta = Paint()
            ..color = Colors.black.withValues(alpha: 0.85)
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(1.0, 1.8 * factor)
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round;
          canvas.drawPath(setaPath, strokeSeta);

          // Pulso de highlight branco ao tocar fora de qualquer área do mapa
          final double pulsoSeta = _intensidadePulsoEfetiva;
          if (!isSelected && pulsoSeta > 0.0) {
            final pulseSeta = PincelDestaqueMapa.obterPincelBordaPulso(
              pulsoSeta,
              espessuraBase: math.max(1.5, 2.0 * factor),
            );
            canvas.drawPath(setaPath, pulseSeta);
          }

          canvas.restore();
          break;

        case NoTrajeto_TipoNo.PROTECAO_FIXA:
          // Desenha "X"
          final paintX = Paint()
            ..color = isSelected ? corLinha : Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0
            ..strokeCap = StrokeCap.round;
          const double d = 4.0;
          canvas.drawLine(Offset(lx - d, ly - d), Offset(lx + d, ly + d), paintX);
          canvas.drawLine(Offset(lx - d, ly + d), Offset(lx + d, ly - d), paintX);
          break;

        case NoTrajeto_TipoNo.PARADA_INTERMEDIARIA:
        case NoTrajeto_TipoNo.TOP_PARADA:
          // Desenha "XX"
          final paintXX = Paint()
            ..color = isSelected ? corLinha : Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0
            ..strokeCap = StrokeCap.round;
          const double d = 3.5;
          // Primeiro X
          canvas.drawLine(Offset(lx - 5 - d, ly - d), Offset(lx - 5 + d, ly + d), paintXX);
          canvas.drawLine(Offset(lx - 5 - d, ly + d), Offset(lx - 5 + d, ly - d), paintXX);
          // Segundo X
          canvas.drawLine(Offset(lx + 5 - d, ly - d), Offset(lx + 5 + d, ly + d), paintXX);
          canvas.drawLine(Offset(lx + 5 - d, ly + d), Offset(lx + 5 + d, ly - d), paintXX);
          break;

        case NoTrajeto_TipoNo.CRUX:
          // Ponto crux (diamante / losango)
          final cruxPaint = Paint()
            ..color = const Color(0xFFFF1744)
            ..style = PaintingStyle.fill;
          const double cd = 5.0;
          final cruxPath = Path()
            ..moveTo(lx, ly - cd)
            ..lineTo(lx + cd, ly)
            ..lineTo(lx, ly + cd)
            ..lineTo(lx - cd, ly)
            ..close();
          canvas.drawPath(cruxPath, cruxPaint);
          break;

        default:
          break;
      }
    }
  }

  void _paintAreaFechada(Canvas canvas, Size size) {
    final path = Path();
    for (int i = 0; i < polygon.length; i++) {
      final p = polygon[i];
      final localX =
          ((p.dx - minX) / mapWidth * constraints.maxWidth) + padding;
      final localY =
          ((p.dy - minY) / mapHeight * constraints.maxHeight) + padding;

      if (i == 0) {
        path.moveTo(localX, localY);
      } else {
        path.lineTo(localX, localY);
      }
    }
    path.close();

    final Color corBase = ConstrutorCaminhoTrajeto.converterCorHex(corHex, fallback: rustIron);

    if (isSelected) {
      final fillPaint = PincelDestaqueMapa.obterPincelPreenchimentoDestaque(corBase);
      canvas.drawPath(path, fillPaint);

      final borderPaint = PincelDestaqueMapa.obterPincelBordaDestaque(corBase);
      canvas.drawPath(path, borderPaint);
    } else {
      // Base faint glow for clickable areas (or highlighted glow if intensity > 0)
      final double pulso = _intensidadePulsoEfetiva;
      final glowPaint = PincelDestaqueMapa.obterPincelPreenchimentoPulso(pulso);
      canvas.drawPath(path, glowPaint);
      
      if (pulso > 0.0) {
        final highlightBorderPaint = PincelDestaqueMapa.obterPincelBordaPulso(pulso);
        canvas.drawPath(path, highlightBorderPaint);
      }
    }
  }

  /// Detecta toques sobre o marcador ou traçado com tolerância ergonômica adaptativa.
  ///
  /// **Racional da Hitbox Adaptativa ao Tamanho em Tela:**
  /// - Para linhas e nós, garante-se uma área de toque mínima confortável para o dedo humano
  ///   (16.0 dp para linhas e 22.0 dp para círculos/nós) quando a visualização está no panorama (zoom 1.0x).
  /// - Conforme o usuário aproxima o zoom, o elemento visual cresce na tela física. A tolerância extra
  ///   em tela colapsa progressivamente para zero assim que o tamanho visual atinge a dimensão ergonômica mínima.
  /// - Isso assegura que no panorama o clique seja fácil e tolerante, enquanto no zoom aproximado a seleção
  ///   seja cirúrgica e respeite estritamente a geometria visual do traçado.
  @override
  bool? hitTest(Offset position) {
    final double zoom = _zoomEfetivo;

    if (isLinha) {
      final scaleX = constraints.maxWidth / mapWidth;
      final scaleY = constraints.maxHeight / mapHeight;

      // 1. Verifica se o toque atingiu algum dos marcadores compilados da linha (círculos identificadores, crux, etc.)
      if (linha != null && linha!.hasCompilado() && linha!.compilado.marcadores.isNotEmpty) {
        for (final m in linha!.compilado.marcadores) {
          final lx = ((m.x - minX) * scaleX) + padding;
          final ly = ((m.y - minY) * scaleY) + padding;
          final markerPos = Offset(lx, ly);

          final double baseR = m.hasRaio() && m.raio > 0 ? m.raio.toDouble() : 12.0;
          final double rVisualLocal = baseR * scaleX;
          final double rVisualTela = rVisualLocal * zoom;

          // Área mínima de toque ergonômica para nós/círculos na tela: 22.0 dp
          const double raioMinimoTela = 22.0;
          final double tolExtraTela = math.max(0.0, raioMinimoTela - rVisualTela);
          final double distanciaMaxima = rVisualLocal + (tolExtraTela / zoom);

          if ((position - markerPos).distance <= distanciaMaxima) {
            return true;
          }
        }
      }

      if (polygon.isEmpty) return false;

      final localPolygon = <Offset>[];
      for (int i = 0; i < polygon.length; i++) {
        final p = polygon[i];
        final localX =
            ((p.dx - minX) / mapWidth * constraints.maxWidth) + padding;
        final localY =
            ((p.dy - minY) / mapHeight * constraints.maxHeight) + padding;
        localPolygon.add(Offset(localX, localY));
      }

      // 2. Verifica a distância ao traçado da linha com tolerância adaptativa:
      final double espessuraNominal = (linha?.hasEspessura() == true && linha!.espessura > 0)
          ? linha!.espessura.toDouble()
          : 3.0;
      final double espessuraVisualLocal = espessuraNominal * scaleX;
      final double raioVisualLocal = espessuraVisualLocal / 2.0;
      final double raioVisualTela = raioVisualLocal * zoom;

      // Raio mínimo ergonômico para linhas na tela: 16.0 dp
      const double raioMinimoLinhaTela = 16.0;
      final double tolExtraTela = math.max(0.0, raioMinimoLinhaTela - raioVisualTela);
      final double distanciaMaxima = raioVisualLocal + (tolExtraTela / zoom);

      final double distance = ConstrutorCaminhoTrajeto.calcularDistanciaAoCaminho(
        position,
        localPolygon,
      );
      return distance <= distanciaMaxima;
    }

    final path = Path();
    final localPolygon = <Offset>[];
    for (int i = 0; i < polygon.length; i++) {
      final p = polygon[i];
      final localX =
          ((p.dx - minX) / mapWidth * constraints.maxWidth) + padding;
      final localY =
          ((p.dy - minY) / mapHeight * constraints.maxHeight) + padding;

      final localOffset = Offset(localX, localY);
      localPolygon.add(localOffset);

      if (i == 0) {
        path.moveTo(localX, localY);
      } else {
        path.lineTo(localX, localY);
      }
    }
    path.close();

    // Primeiro, verifica se o ponto está estritamente dentro dos limites matemáticos da área.
    if (path.contains(position)) return true;

    // Se estiver fora, aplica tolerância ergonômica adaptativa para toques próximos às bordas do polígono.
    final double toleranciaLocal = 10.0 / zoom;
    final double toleranceSq = toleranciaLocal * toleranciaLocal;

    for (int i = 0; i < localPolygon.length; i++) {
      final p1 = localPolygon[i];
      final p2 = localPolygon[(i + 1) % localPolygon.length];

      final l2 =
          (p1.dx - p2.dx) * (p1.dx - p2.dx) + (p1.dy - p2.dy) * (p1.dy - p2.dy);
      double distSq;
      if (l2 == 0) {
        distSq =
            (position.dx - p1.dx) * (position.dx - p1.dx) +
            (position.dy - p1.dy) * (position.dy - p1.dy);
      } else {
        var t =
            ((position.dx - p1.dx) * (p2.dx - p1.dx) +
                (position.dy - p1.dy) * (p2.dy - p1.dy)) /
            l2;
        t = t < 0 ? 0 : (t > 1 ? 1 : t);
        final proj = Offset(
          p1.dx + t * (p2.dx - p1.dx),
          p1.dy + t * (p2.dy - p1.dy),
        );
        distSq =
            (position.dx - proj.dx) * (position.dx - proj.dx) +
            (position.dy - proj.dy) * (position.dy - proj.dy);
      }

      if (distSq <= toleranceSq) return true;
    }

    return false;
  }

  @override
  bool shouldRepaint(covariant MarkerPainter oldDelegate) {
    return oldDelegate.isSelected != isSelected ||
        oldDelegate.highlightIntensity != highlightIntensity ||
        oldDelegate.highlightAnimation != highlightAnimation ||
        oldDelegate.constraints != constraints ||
        oldDelegate.corHex != corHex ||
        oldDelegate.isLinha != isLinha ||
        oldDelegate.linha != linha ||
        oldDelegate.zoomAtual != zoomAtual ||
        oldDelegate.transformationController != transformationController;
  }
}
