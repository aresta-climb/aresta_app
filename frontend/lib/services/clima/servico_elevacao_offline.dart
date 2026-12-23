// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:isolate';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../data/modelos/modelos_clima_pico.dart';
import '../../data/modelos/modelos_relevo_topografico.dart';
import '../../utils/codificador_malha_binaria.dart';
import '../firebase/app_logger.dart';
import 'servico_clima_altimetria.dart';

/// Snapshot imutável e enviável entre Isolates (`Isolate.run`) da altimetria regional e malhas DEM `30m`.
///
/// Desacopla a amostragem matemática `O(1)` de [ChangeNotifier] e [AssetBundle], permitindo que
/// a extração de isolinhas (`Marching Squares` + `Chaikin`) execute inteiramente fora do UI Isolate.
class SnapshotElevacaoOffline {
  final GradeElevacaoRegionalOffline? gradeRegional;
  final List<({double lat, double lon, CotaAltimetricaPico cota})> malhasLocais;

  const SnapshotElevacaoOffline({
    required this.gradeRegional,
    required this.malhasLocais,
  });

  /// Amostra em `O(1)` a cota SRTM real combinando grade regional e malha local `30m`.
  double? amostrarElevacaoReal({
    required double latitude,
    required double longitude,
  }) {
    final cotaRegional = gradeRegional?.amostrarBilinear(latitude, longitude);
    final cotaLocal = _amostrarMalhaLocalPico(latitude, longitude);
    if (cotaLocal == null) return cotaRegional;
    if (cotaRegional == null) return cotaLocal.cota;
    return cotaRegional * (1.0 - cotaLocal.peso) +
        cotaLocal.cota * cotaLocal.peso;
  }

  ({double cota, double peso})? _amostrarMalhaLocalPico(
    double lat,
    double lon,
  ) {
    for (final item in malhasLocais) {
      final cotaPico = item.cota;
      final raio = cotaPico.raioGradeDemGraus;
      final dLat = lat - item.lat;
      final dLon = lon - item.lon;
      if (dLat.abs() > raio || dLon.abs() > raio) continue;

      final n = cotaPico.dimensaoGradeDem;
      final u = ((dLon / raio) + 1.0) * 0.5 * (n - 1);
      final v = ((dLat / raio) + 1.0) * 0.5 * (n - 1);
      final i0 = u.floor().clamp(0, n - 1);
      final j0 = v.floor().clamp(0, n - 1);
      final i1 = math.min(n - 1, i0 + 1);
      final j1 = math.min(n - 1, j0 + 1);
      final tx = (u - i0).clamp(0.0, 1.0);
      final ty = (v - j0).clamp(0.0, 1.0);

      final g = cotaPico.gradeDemMetros;
      final z00 = g[j0 * n + i0].toDouble();
      final z10 = g[j0 * n + i1].toDouble();
      final z01 = g[j1 * n + i0].toDouble();
      final z11 = g[j1 * n + i1].toDouble();
      final topo = z00 + (z10 - z00) * tx;
      final base = z01 + (z11 - z01) * tx;
      final valor = topo + (base - topo) * ty;

      final fracRadial = (math.sqrt(dLat * dLat + dLon * dLon) / raio).clamp(
        0.0,
        1.0,
      );
      final cosseno = math.cos(fracRadial * math.pi * 0.5);
      return (cota: valor, peso: cosseno * cosseno);
    }
    return null;
  }
}

/// Serviço de altimetria 100% offline-first + Supabase (zero chamadas diretas a provedores externos).
///
/// Decodifica fora do UI Isolate (`Isolate.run`) a grade regional SRTM pré-processada em
/// `altimetria_picos_inicial.bin` e incorpora dinamicamente as malhas locais `30m` de novos picos
/// sincronizadas pelo nosso Supabase via [ServicoClimaAltimetria].
class ServicoElevacaoOffline extends ChangeNotifier {
  static const String caminhoAssetAltimetria =
      'assets/dados/altimetria_picos_inicial.bin';

  static ServicoElevacaoOffline? _instanciaCompartilhada;

  /// Instância compartilhada padrão para uso em produção.
  static ServicoElevacaoOffline get instancia =>
      _instanciaCompartilhada ??= ServicoElevacaoOffline();

  /// Restaura a instância compartilhada entre suítes de teste.
  @visibleForTesting
  static void redefinirParaTestes() {
    _instanciaCompartilhada?.dispose();
    _instanciaCompartilhada = null;
  }

  final AssetBundle _assetBundle;
  final ServicoClimaAltimetria _servicoClima;
  final Map<String, CotaAltimetricaPico> _cotasLocaisPorPico = {};
  final Map<String, ({double lat, double lon})> _coordenadasPorPico = {};

  GradeElevacaoRegionalOffline? _gradeRegionalOffline;
  SnapshotElevacaoOffline? _snapshotCacheado;
  int _versaoSnapshotCacheado = -1;
  bool _inicializado = false;
  bool _descartado = false;
  int _versaoDados = 0;

  ServicoElevacaoOffline({
    AssetBundle? assetBundle,
    ServicoClimaAltimetria? servicoClima,
  })  : _assetBundle = assetBundle ?? rootBundle,
        _servicoClima = servicoClima ?? ServicoClimaAltimetria.instancia {
    _servicoClima.addListener(_aoAtualizarClimaSupabase);
  }

  bool get inicializado => _inicializado;
  int get versaoDados => _versaoDados;
  GradeElevacaoRegionalOffline? get gradeRegionalOffline =>
      _gradeRegionalOffline;

  /// Hidrata em background (`Isolate.run`) a semente binária pré-processada no pacote do aplicativo.
  Future<void> inicializar() async {
    if (_inicializado || _descartado) return;
    final carregado = await _carregarAssetAltimetria();
    if (_descartado) return;
    if (carregado != null) {
      _cotasLocaisPorPico.addAll(carregado.cotasPorPico);
      _gradeRegionalOffline = carregado.gradeRegional;
      _versaoDados++;
    }
    _sincronizarMalhasLocaisDoSupabase(notificar: false);
    _inicializado = true;
    notifyListeners();
  }

  Future<DadosAltimetriaBinariaDecodificados?> _carregarAssetAltimetria() async {
    try {
      final bd = await _assetBundle.load(caminhoAssetAltimetria);
      final copia = Uint8List.fromList(
        bd.buffer.asUint8List(bd.offsetInBytes, bd.lengthInBytes),
      );
      return await Isolate.run(
        () => CodificadorMalhaBinaria.decodificarAltimetriaInicial(copia),
      );
    } catch (e, st) {
      AppLogger.instance.logError(
        '[ServicoElevacaoOffline] Falha ao carregar altimetria offline ($caminhoAssetAltimetria)',
        error: e,
        stackTrace: st,
      );
      return null;
    }
  }

  void _aoAtualizarClimaSupabase() {
    if (_descartado) return;
    _sincronizarMalhasLocaisDoSupabase(notificar: true);
  }

  void _sincronizarMalhasLocaisDoSupabase({required bool notificar}) {
    var alterou = false;
    for (final id in _coordenadasPorPico.keys) {
      final cota = _servicoClima.obterCotaAltimetrica(id);
      if (cota != null && cota.gradeDemMetros.isNotEmpty) {
        final anterior = _cotasLocaisPorPico[id];
        if (anterior == null || anterior.gradeDemMetros.isEmpty) {
          _cotasLocaisPorPico[id] = cota;
          alterou = true;
        }
      }
    }
    if (alterou) {
      _versaoDados++;
      if (notificar && !_descartado) notifyListeners();
    }
  }

  /// Sincroniza em lote as coordenadas geográficas dos picos do catálogo para fusão da malha `30m`
  /// sincronizada via Supabase, coalescendo o incremento de [versaoDados] e a notificação opcional.
  ///
  /// Quando [notificar] é `false` (ex.: preparação ou leitura pura durante fases de ciclo de vida/build),
  /// incorpora imediatamente as cotas já disponíveis em memória sem disparar [notifyListeners] síncrono.
  void sincronizarCoordenadasPicosReferencia(
    Iterable<({String id, double latitude, double longitude})> picos, {
    bool notificar = true,
  }) {
    var alterou = false;
    for (final p in picos) {
      if (_registrarCoordenadaInterna(
        id: p.id,
        latitude: p.latitude,
        longitude: p.longitude,
      )) {
        alterou = true;
      }
    }
    if (alterou) {
      _versaoDados++;
      if (notificar && !_descartado) notifyListeners();
    }
  }

  /// Registra a coordenada geográfica de um pico do catálogo para fusão da malha `30m` sincronizada via Supabase.
  void registrarCoordenadaPicoReferencia({
    required String id,
    required double latitude,
    required double longitude,
    bool notificar = true,
  }) {
    sincronizarCoordenadasPicosReferencia(
      [(id: id, latitude: latitude, longitude: longitude)],
      notificar: notificar,
    );
  }

  bool _registrarCoordenadaInterna({
    required String id,
    required double latitude,
    required double longitude,
  }) {
    if (id.isEmpty) return false;
    final atual = _coordenadasPorPico[id];
    if (atual != null &&
        (atual.lat - latitude).abs() < 1e-6 &&
        (atual.lon - longitude).abs() < 1e-6) {
      return false;
    }
    _coordenadasPorPico[id] = (lat: latitude, lon: longitude);
    final cotaRemota = _servicoClima.obterCotaAltimetrica(id);
    if (cotaRemota != null && cotaRemota.gradeDemMetros.isNotEmpty) {
      _cotasLocaisPorPico[id] = cotaRemota;
      return true;
    }
    return false;
  }

  /// Constrói (ou reutiliza por [versaoDados]) um snapshot imutável enviável via `Isolate.run`.
  SnapshotElevacaoOffline obterSnapshotEnviavel() {
    final cacheado = _snapshotCacheado;
    if (cacheado != null && _versaoSnapshotCacheado == _versaoDados) {
      return cacheado;
    }
    final malhas = <({double lat, double lon, CotaAltimetricaPico cota})>[];
    for (final entry in _coordenadasPorPico.entries) {
      final coord = entry.value;
      final cotaPico = _cotasLocaisPorPico[entry.key];
      if (cotaPico == null ||
          cotaPico.dimensaoGradeDem < 2 ||
          cotaPico.gradeDemMetros.length !=
              cotaPico.dimensaoGradeDem * cotaPico.dimensaoGradeDem) {
        continue;
      }
      malhas.add((lat: coord.lat, lon: coord.lon, cota: cotaPico));
    }
    final novo = SnapshotElevacaoOffline(
      gradeRegional: _gradeRegionalOffline,
      malhasLocais: List<({double lat, double lon, CotaAltimetricaPico cota})>.unmodifiable(malhas),
    );
    _snapshotCacheado = novo;
    _versaoSnapshotCacheado = _versaoDados;
    return novo;
  }

  /// Amostra sincronamente em `O(1)` a cota SRTM real (100% offline e invariante ao `LOD`).
  double? amostrarElevacaoReal({
    required double latitude,
    required double longitude,
  }) =>
      obterSnapshotEnviavel().amostrarElevacaoReal(
        latitude: latitude,
        longitude: longitude,
      );

  @override
  void dispose() {
    _descartado = true;
    _servicoClima.removeListener(_aoAtualizarClimaSupabase);
    super.dispose();
  }
}
