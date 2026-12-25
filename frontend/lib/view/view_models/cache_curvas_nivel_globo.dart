// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:collection';
import 'dart:isolate';
import 'dart:ui' as ui;

import '../../data/modelos/modelos_relevo_topografico.dart';
import '../../services/clima/servico_elevacao_offline.dart';
import '../../services/firebase/app_logger.dart';
import '../../utils/construtor_rede_viaria_aresta.dart';
import '../../utils/extrator_curvas_nivel_mundo.dart';
import '../../utils/geometria_clipping_mapa.dart';
import '../../widgets/explorar/controlador_camera_globo.dart';
import '../../widgets/explorar/malha_relevo_lod.dart';

typedef _EspecificacaoTileCurva = ({
  int chave,
  int tx,
  int ty,
  bool camadaFina,
});

class _RequisicaoCurvasNivel {
  final int chaveConjunto;
  final int nivelDetalhe;
  final int versaoDadosElevacao;
  final List<_EspecificacaoTileCurva> todosTiles;
  final List<_EspecificacaoTileCurva> faltantes;
  final List<PicoRelevoReferencia> picosReferencia;
  final SnapshotElevacaoOffline snapshotElevacao;

  const _RequisicaoCurvasNivel({
    required this.chaveConjunto,
    required this.nivelDetalhe,
    required this.versaoDadosElevacao,
    required this.todosTiles,
    required this.faltantes,
    required this.picosReferencia,
    required this.snapshotElevacao,
  });

  _RequisicaoCurvasNivel comFaltantes(
    List<_EspecificacaoTileCurva> novosFaltantes,
  ) =>
      _RequisicaoCurvasNivel(
        chaveConjunto: chaveConjunto,
        nivelDetalhe: nivelDetalhe,
        versaoDadosElevacao: versaoDadosElevacao,
        todosTiles: todosTiles,
        faltantes: novosFaltantes,
        picosReferencia: picosReferencia,
        snapshotElevacao: snapshotElevacao,
      );
}

/// Coordenador assíncrono e cache LRU de isolinhas em coordenadas fixas do mundo (Princípio IX).
///
/// Garante que o cálculo pesado de `Marching Squares` e suavização `Chaikin` em
/// [ExtratorCurvasNivelMundo] jamais bloqueie o Isolate de UI durante `build()` ou `paint()`:
/// - Hits de cache retornam sincronamente em `O(1)`;
/// - Cache misses despacham um único `Isolate.run` por vez com coalescência *latest-wins* e
///   retornam imediatamente um [ConjuntoCurvasNivelMundo] não nulo para evitar fallback síncrono.
class CacheCurvasNivelGlobo {
  final int limiteCacheTiles;
  final ui.VoidCallback _aoConcluirExtracao;

  final LinkedHashMap<int, List<CurvaNivelMundo>> _cacheTilesCurvas =
      LinkedHashMap<int, List<CurvaNivelMundo>>();
  ConjuntoCurvasNivelMundo? _curvasMemoizadas;
  ConjuntoCurvasNivelMundo? _placeholderVazio;
  int _chaveConjuntoCurvasMemoizado = 0;

  bool _extracaoEmVoo = false;
  int _chaveEmVoo = 0;
  _RequisicaoCurvasNivel? _requisicaoPendente;
  bool _descartado = false;

  CacheCurvasNivelGlobo({
    this.limiteCacheTiles = 64,
    required ui.VoidCallback aoConcluirExtracao,
  }) : _aoConcluirExtracao = aoConcluirExtracao;

  /// Indica se há extração topográfica em execução em background no instante atual.
  bool get temExtracaoEmVoo => _extracaoEmVoo;

  /// Quantidade atual de ladrilhos canônicos armazenados no cache LRU.
  int get totalTilesCacheados => _cacheTilesCurvas.length;

  /// Obtém o conjunto visível de curvas de nível sem bloquear o Isolate de UI.
  ConjuntoCurvasNivelMundo? obterCurvasVisiveis({
    required ControladorCameraGlobo controlador,
    required ui.Size tamanhoTela,
    required List<PicoRelevoReferencia> picosReferencia,
    required SnapshotElevacaoOffline snapshotElevacao,
    required int versaoDadosElevacao,
  }) {
    final lod = controlador.lod;
    if (lod < 2.70 || tamanhoTela.isEmpty) return null;

    final janela = GeometriaClippingMapa.calcularJanelaVisivelCamera(
      modo3D: controlador.modo3D,
      latitudeCentral: controlador.latitudeCentral,
      longitudeCentral: controlador.longitudeCentral,
      lod: lod,
      raioAparentePx: controlador.raioAparentePx,
      escala2D:
          controlador.modo3D ? 1.0 : controlador.calcularEscala2D(tamanhoTela),
      tamanhoTela: tamanhoTela,
      fatorMargem: 1.08,
    );

    final nivel = ExtratorCurvasNivelMundo.resolverNivelDetalhe(lod);
    final assinaturaPicos =
        ConstrutorRedeViariaAresta.calcularAssinaturaPicos(picosReferencia);

    final tilesMacro = ExtratorCurvasNivelMundo.listarTilesVisiveis(
      janela: janela,
      camadaFina: false,
    );
    final incluirFinos = lod >= 3.50;
    final tilesFinos = incluirFinos
        ? ExtratorCurvasNivelMundo.listarTilesVisiveis(
            janela: janela,
            camadaFina: true,
          )
        : const <({int tx, int ty})>[];

    var chaveConjunto = Object.hash(
      incluirFinos,
      versaoDadosElevacao,
      assinaturaPicos,
    );
    final todosTiles = <_EspecificacaoTileCurva>[];

    for (final t in tilesMacro) {
      chaveConjunto = Object.hash(chaveConjunto, t.tx, t.ty);
      todosTiles.add((
        chave: ExtratorCurvasNivelMundo.calcularChaveTileMundo(
          camadaFina: false,
          tx: t.tx,
          ty: t.ty,
          versaoDadosElevacao: versaoDadosElevacao,
          assinaturaPicos: assinaturaPicos,
        ),
        tx: t.tx,
        ty: t.ty,
        camadaFina: false,
      ));
    }
    for (final t in tilesFinos) {
      chaveConjunto = Object.hash(chaveConjunto, 100000 + t.tx, 100000 + t.ty);
      todosTiles.add((
        chave: ExtratorCurvasNivelMundo.calcularChaveTileMundo(
          camadaFina: true,
          tx: t.tx,
          ty: t.ty,
          versaoDadosElevacao: versaoDadosElevacao,
          assinaturaPicos: assinaturaPicos,
        ),
        tx: t.tx,
        ty: t.ty,
        camadaFina: true,
      ));
    }

    final existente = _curvasMemoizadas;
    if (existente != null && _chaveConjuntoCurvasMemoizado == chaveConjunto) {
      return existente;
    }

    final faltantes = <_EspecificacaoTileCurva>[];
    for (final tile in todosTiles) {
      final hit = _cacheTilesCurvas.remove(tile.chave);
      if (hit != null) {
        _cacheTilesCurvas[tile.chave] = hit;
      } else {
        faltantes.add(tile);
      }
    }

    final requisicao = _RequisicaoCurvasNivel(
      chaveConjunto: chaveConjunto,
      nivelDetalhe: nivel,
      versaoDadosElevacao: versaoDadosElevacao,
      todosTiles: todosTiles,
      faltantes: faltantes,
      picosReferencia: List<PicoRelevoReferencia>.unmodifiable(picosReferencia),
      snapshotElevacao: snapshotElevacao,
    );

    if (faltantes.isEmpty) {
      _requisicaoPendente = null;
      return _montarEMemoizarDoCache(requisicao);
    }

    _agendarExtracao(requisicao);
    return _curvasMemoizadas ??
        _obterPlaceholderInicial(nivel, versaoDadosElevacao);
  }

  ConjuntoCurvasNivelMundo _obterPlaceholderInicial(
    int nivelDetalhe,
    int versaoDadosElevacao,
  ) {
    final atual = _placeholderVazio;
    if (atual != null &&
        atual.nivelDetalhe == nivelDetalhe &&
        atual.versaoDadosElevacao == versaoDadosElevacao) {
      return atual;
    }
    return _placeholderVazio = ConjuntoCurvasNivelMundo(
      chaveBloco: 0,
      nivelDetalhe: nivelDetalhe,
      versaoDadosElevacao: versaoDadosElevacao,
      curvas: const [],
    );
  }

  ConjuntoCurvasNivelMundo _montarEMemoizarDoCache(
    _RequisicaoCurvasNivel requisicao,
  ) {
    final reunidas = <CurvaNivelMundo>[];
    for (final tile in requisicao.todosTiles) {
      final curvasTile = _cacheTilesCurvas[tile.chave];
      if (curvasTile != null) {
        reunidas.addAll(curvasTile);
      }
    }
    final lote = ConjuntoCurvasNivelMundo(
      chaveBloco: requisicao.chaveConjunto,
      nivelDetalhe: requisicao.nivelDetalhe,
      versaoDadosElevacao: requisicao.versaoDadosElevacao,
      curvas: List<CurvaNivelMundo>.unmodifiable(reunidas),
    );
    _curvasMemoizadas = lote;
    _chaveConjuntoCurvasMemoizado = requisicao.chaveConjunto;
    return lote;
  }

  void _agendarExtracao(_RequisicaoCurvasNivel requisicao) {
    if (_extracaoEmVoo) {
      if (_chaveEmVoo != requisicao.chaveConjunto) {
        _requisicaoPendente = requisicao;
      }
      return;
    }
    _iniciarIsolate(requisicao);
  }

  void _iniciarIsolate(_RequisicaoCurvasNivel requisicao) {
    _extracaoEmVoo = true;
    _chaveEmVoo = requisicao.chaveConjunto;
    _extrairTilesEmIsolate(
      faltantes: requisicao.faltantes,
      picosReferencia: requisicao.picosReferencia,
      snapshotElevacao: requisicao.snapshotElevacao,
    ).then<void>(
      (extraidos) => _aoConcluirIsolate(requisicao, extraidos),
      onError: _aoFalharIsolate,
    );
  }

  static Future<List<({int chave, List<CurvaNivelMundo> curvas})>>
      _extrairTilesEmIsolate({
    required List<_EspecificacaoTileCurva> faltantes,
    required List<PicoRelevoReferencia> picosReferencia,
    required SnapshotElevacaoOffline snapshotElevacao,
  }) =>
          Isolate.run(() {
            double amostrarTerrenoFixo(double lat, double lon) =>
                GeradorRelevoLod.amostrarTerrenoRegionalContinuo(
                  latitude: lat,
                  longitude: lon,
                  picosReferencia: picosReferencia,
                  ehTerraConfirmada: null,
                  amostradorElevacaoReal: (la, lo) => snapshotElevacao
                      .amostrarElevacaoReal(latitude: la, longitude: lo),
                );

            return [
              for (final tile in faltantes)
                (
                  chave: tile.chave,
                  curvas: ExtratorCurvasNivelMundo.extrairTileCanonicoMundo(
                    tx: tile.tx,
                    ty: tile.ty,
                    camadaFina: tile.camadaFina,
                    amostrarElevacaoMetros: amostrarTerrenoFixo,
                    picosReferencia: picosReferencia,
                  ),
                ),
            ];
          });

  void _aoConcluirIsolate(
    _RequisicaoCurvasNivel requisicao,
    List<({int chave, List<CurvaNivelMundo> curvas})> extraidos,
  ) {
    if (_descartado) {
      _extracaoEmVoo = false;
      _requisicaoPendente = null;
      return;
    }

    for (final item in extraidos) {
      _cacheTilesCurvas.remove(item.chave);
      _cacheTilesCurvas[item.chave] = item.curvas;
    }
    while (_cacheTilesCurvas.length > limiteCacheTiles) {
      _cacheTilesCurvas.remove(_cacheTilesCurvas.keys.first);
    }

    final pendente = _requisicaoPendente;
    _requisicaoPendente = null;
    if (pendente != null) {
      final novosFaltantes = pendente.todosTiles
          .where((t) => !_cacheTilesCurvas.containsKey(t.chave))
          .toList(growable: false);
      if (novosFaltantes.isNotEmpty) {
        _iniciarIsolate(pendente.comFaltantes(novosFaltantes));
        return;
      }
      _montarEMemoizarDoCache(pendente);
    } else {
      _montarEMemoizarDoCache(requisicao);
    }

    _extracaoEmVoo = false;
    _chaveEmVoo = 0;
    _aoConcluirExtracao();
  }

  void _aoFalharIsolate(Object erro, StackTrace stackTrace) {
    _extracaoEmVoo = false;
    _chaveEmVoo = 0;
    _requisicaoPendente = null;
    if (!_descartado) {
      AppLogger.instance.logError(
        '[CacheCurvasNivelGlobo] Falha ao extrair curvas de nível em Isolate',
        error: erro,
        stackTrace: stackTrace,
      );
    }
  }

  /// Cancela notificações tardias quando o ViewModel proprietário é descartado.
  void descartar() {
    _descartado = true;
    _requisicaoPendente = null;
  }
}
