// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../i18n/generated/strings.g.dart';
import '../idioma/controlador_idioma_app.dart';
import '../services/firebase/app_logger.dart';
import '../theme/cores_app.dart';
import '../view/view_models/home_view_model.dart';
import '../view/view_models/pico_proximo_view_model.dart';
import '../view/view_models/card_croqui_view_model.dart';
import '../view/function_library/funcoes_home.dart' as home_functions;
import 'card_pico.dart';

/// Representa um pico de escalada com distância e duração opcional calculadas para exibição no carrossel.
class PicoProximo {
  final dynamic pico;
  final double distanciaKm;
  final int? duracaoMinutos;

  const PicoProximo({
    required this.pico,
    required this.distanciaKm,
    this.duracaoMinutos,
  });

  String get id {
    if (pico is PicoProximoViewModel) return (pico as PicoProximoViewModel).id;
    if (pico is CardCroquiViewModel) return (pico as CardCroquiViewModel).id;
    if (pico is Map) return pico['id']?.toString() ?? '';
    try {
      return (pico.id as String?) ?? '';
    } catch (_) {
      return '';
    }
  }

  String get nome {
    if (pico is PicoProximoViewModel) return (pico as PicoProximoViewModel).nome;
    if (pico is CardCroquiViewModel) return (pico as CardCroquiViewModel).nome;
    if (pico is Map) return pico['nome']?.toString() ?? '';
    try {
      return (pico.nome as String?) ?? '';
    } catch (_) {
      return '';
    }
  }

  double? get latitude {
    if (pico is Map) return (pico['latitude'] as num?)?.toDouble();
    try {
      return (pico.latitude as num?)?.toDouble();
    } catch (_) {
      return null;
    }
  }

  double? get longitude {
    if (pico is Map) return (pico['longitude'] as num?)?.toDouble();
    try {
      return (pico.longitude as num?)?.toDouble();
    } catch (_) {
      return null;
    }
  }

  PicoProximo copyWith({
    dynamic pico,
    double? distanciaKm,
    int? duracaoMinutos,
  }) {
    return PicoProximo(
      pico: pico ?? this.pico,
      distanciaKm: distanciaKm ?? this.distanciaKm,
      duracaoMinutos: duracaoMinutos ?? this.duracaoMinutos,
    );
  }
}

/// Carrossel horizontal que exibe os picos mais próximos da localização atual do usuário (Dumb UI).
///
/// Obtém permissão de GPS e coordenadas, informando ao [HomeViewModel] para que este
/// processe as distâncias e forneça a lista reativa de [PicoProximoViewModel].
class NearbyCragsCarousel extends StatefulWidget {
  /// Limite padrão de picos exibidos no carrossel de mais próximos.
  static const int kLimitePicosProximos = 6;

  /// ViewModel que fornece dados calculados e gerencia ações da Home.
  final HomeViewModel viewModel;

  /// Callback opcional invocado quando o usuário toca no card "VER MAIS ->".
  final VoidCallback? onVerMais;

  const NearbyCragsCarousel({
    super.key,
    required this.viewModel,
    this.onVerMais,
  });

  /// Calcula as distâncias geodésicas entre o usuário e uma lista de picos,
  /// retornando os [limite] picos mais próximos ordenados por distância crescente.
  static List<PicoProximo> calcularPicosMaisProximos({
    required double userLat,
    required double userLon,
    required List<dynamic> picosDisponiveis,
    int? limite = kLimitePicosProximos,
  }) {
    return home_functions.calcularPicosMaisProximos(
      userLat: userLat,
      userLon: userLon,
      picosDisponiveis: picosDisponiveis,
      limite: limite,
    );
  }

  /// Formata uma distância em metros para uma string amigável ao usuário (ex: '350m' ou '12.4km').
  static String formatarDistancia(double metros) {
    if (metros < 1000) {
      return '${metros.round()}m';
    } else {
      final double km = metros / 1000;
      return '${km.toStringAsFixed(1)}km';
    }
  }

  @override
  State<NearbyCragsCarousel> createState() => _NearbyCragsCarouselState();
}

class _NearbyCragsCarouselState extends State<NearbyCragsCarousel> {
  static const String _kLastKnownLatKey = 'last_known_latitude';
  static const String _kLastKnownLonKey = 'last_known_longitude';

  bool _isLoading = true;
  bool _permissionDenied = false;
  double? _lastUserLat;
  double? _lastUserLon;
  StreamSubscription<Position>? _positionSubscription;

  @override
  void initState() {
    super.initState();
    widget.viewModel.addListener(_aoAtualizarViewModel);
    ControladorIdiomaApp.instancia.notificadorIdioma.addListener(
      _aoAtualizarViewModel,
    );
    _initLocation();
  }

  @override
  void didUpdateWidget(covariant NearbyCragsCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.viewModel, widget.viewModel)) {
      oldWidget.viewModel.removeListener(_aoAtualizarViewModel);
      widget.viewModel.addListener(_aoAtualizarViewModel);
      if (_lastUserLat != null && _lastUserLon != null) {
        widget.viewModel.atualizarLocalizacaoUsuario(
          _lastUserLat!,
          _lastUserLon!,
        );
      }
    }
  }

  @override
  void dispose() {
    _positionSubscription?.cancel();
    ControladorIdiomaApp.instancia.notificadorIdioma.removeListener(
      _aoAtualizarViewModel,
    );
    widget.viewModel.removeListener(_aoAtualizarViewModel);
    super.dispose();
  }

  void _aoAtualizarViewModel() {
    if (mounted) setState(() {});
  }

  Future<void> _handleDownload(String id, String name) async {
    if (await widget.viewModel.syncService.isNetworkDisabled()) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              t.comum.versaoDesatualizadaToast,
            ),
          ),
        );
      }
      return;
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t.comum.baixando(nome: name))),
      );
    }

    final success = await widget.viewModel.baixarPico(id);

    if (mounted) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success
                ? t.comum.baixadoSucesso(nome: name)
                : t.comum.falhaBaixar(nome: name),
          ),
          backgroundColor: success ? Colors.green : Colors.red,
        ),
      );
    }
  }

  @visibleForTesting
  List<PicoProximo> get closestCrags {
    return widget.viewModel.picosProximos
        .map((p) => PicoProximo(pico: p, distanciaKm: p.distanciaKm ?? 0.0))
        .toList();
  }

  @visibleForTesting
  void handleDownload(dynamic crag) async {
    final String id;
    final String name;

    final padraoPico = t.comum.pico;
    if (crag is PicoProximoViewModel) {
      id = crag.id;
      name = crag.nome.isEmpty ? padraoPico : crag.nome;
    } else if (crag is PicoProximo) {
      id = crag.id;
      name = crag.nome.isEmpty ? padraoPico : crag.nome;
    } else if (crag is CardCroquiViewModel) {
      id = crag.id;
      name = crag.nome.isEmpty ? padraoPico : crag.nome;
    } else if (crag is Map) {
      id = crag['id']?.toString() ?? '';
      name = crag['nome']?.toString() ?? padraoPico;
    } else {
      try {
        id = (crag.id as String?) ?? '';
        name = (crag.nome as String?) ?? padraoPico;
      } catch (_) {
        return;
      }
    }
    await _handleDownload(id, name);
  }

  Future<void> _initLocation() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
    });

    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!mounted) return;
    if (!serviceEnabled) {
      await _fallbackToCachedLocationOrFinish();
      return;
    }

    permission = await Geolocator.checkPermission();
    if (!mounted) return;
    if (permission == LocationPermission.denied) {
      setState(() {
        _isLoading = false;
        _permissionDenied = true;
      });
      return;
    }

    if (permission == LocationPermission.deniedForever) {
      setState(() {
        _permissionDenied = true;
      });
      await _fallbackToCachedLocationOrFinish();
      return;
    }

    setState(() {
      _permissionDenied = false;
    });

    await _fetchGpsLocation();
  }

  Future<void> _requestPermission() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
    });

    LocationPermission permission = await Geolocator.requestPermission();
    if (!mounted) return;

    if (permission == LocationPermission.denied) {
      setState(() {
        _isLoading = false;
        _permissionDenied = true;
      });
      await _fallbackToCachedLocationOrFinish();
      return;
    }

    if (permission == LocationPermission.deniedForever) {
      setState(() {
        _isLoading = false;
        _permissionDenied = true;
      });
      await Geolocator.openAppSettings();
      await _fallbackToCachedLocationOrFinish();
      return;
    }

    setState(() {
      _permissionDenied = false;
    });
    await _fetchGpsLocation();
  }

  void _applyPosition(Position position) {
    if (!mounted) return;
    _lastUserLat = position.latitude;
    _lastUserLon = position.longitude;
    _saveLocationToCache(position.latitude, position.longitude);
    widget.viewModel.atualizarLocalizacaoUsuario(position.latitude, position.longitude);
    setState(() {
      _isLoading = false;
      _permissionDenied = false;
    });
  }

  void _startPositionStream() {
    _positionSubscription?.cancel();
    try {
      _positionSubscription = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 10,
        ),
      ).listen(
        (Position position) {
          _applyPosition(position);
        },
        onError: (_) {},
        cancelOnError: false,
      );
    } catch (_) {}
  }

  Future<void> _fetchGpsLocation() async {
    if (!mounted) return;

    try {
      final lastKnown = await Geolocator.getLastKnownPosition();
      if (lastKnown != null && mounted) {
        _applyPosition(lastKnown);
      }
    } catch (_) {}

    if (_lastUserLat == null) {
      await _fallbackToCachedLocationOrFinish();
    }

    if (_lastUserLat != null) {
      return;
    }

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );

      if (mounted) {
        _applyPosition(position);
        return;
      }
    } catch (_) {
      _startPositionStream();
    }

    if (mounted && _lastUserLat == null) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _saveLocationToCache(double lat, double lon) async {
    _lastUserLat = lat;
    _lastUserLon = lon;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_kLastKnownLatKey, lat);
      await prefs.setDouble(_kLastKnownLonKey, lon);
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        'Erro ao persistir localização em cache',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> _fallbackToCachedLocationOrFinish() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedLat = prefs.getDouble(_kLastKnownLatKey);
      final cachedLon = prefs.getDouble(_kLastKnownLonKey);

      if (!mounted) return;

      if (cachedLat != null && cachedLon != null) {
        _lastUserLat = cachedLat;
        _lastUserLon = cachedLon;
        widget.viewModel.atualizarLocalizacaoUsuario(cachedLat, cachedLon);
        setState(() {
          _isLoading = false;
          _permissionDenied = false;
        });
        return;
      }
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        'Erro ao ler localização do cache',
        error: e,
        stackTrace: stackTrace,
      );
    }

    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final picos = widget.viewModel.picosProximos;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Row(
            children: [
              Text(
                context.textos.home.maisProximosTitulo,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
              if (picos.isNotEmpty) ...[
                const SizedBox(width: 8),
                Icon(
                  Icons.location_on,
                  color: context.colors.ashGrey,
                  size: 14,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(height: 280, child: _buildContent()),
      ],
    );
  }

  Widget _buildContent() {
    final isDatasetLoading = widget.viewModel.carregando;

    if (_isLoading || isDatasetLoading) {
      return Center(
        child: CircularProgressIndicator(color: context.colors.rustIron),
      );
    }

    if (_permissionDenied) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 24),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: context.colors.caveShadow,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: context.colors.graniteEdge),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.location_off_outlined,
              color: context.colors.ashGrey,
              size: 48,
            ),
            const SizedBox(height: 16),
            Text(
              context.textos.home.permitaLocalizacao,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 14),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _requestPermission,
              style: ElevatedButton.styleFrom(
                backgroundColor: context.colors.rustIron,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                context.textos.home.permitirLocalizacaoBtn,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      );
    }

    if (_lastUserLat == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              context.textos.home.aguardandoGps,
              style: TextStyle(color: context.colors.ashGrey),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: _initLocation,
              icon: Icon(Icons.refresh, size: 16, color: context.colors.rustIron),
              label: Text(
                context.textos.comum.tentarNovamente,
                style: TextStyle(color: context.colors.rustIron, fontSize: 13),
              ),
            ),
          ],
        ),
      );
    }

    final picos = widget.viewModel.picosProximos;
    if (picos.isEmpty) {
      return Center(
        child: Text(
          context.textos.home.nenhumPicoLocalizado,
          style: TextStyle(color: context.colors.ashGrey),
        ),
      );
    }

    final bool exibirCardVerMais = widget.viewModel.temMaisPicosParaExplorar;
    final int totalItens = picos.length + (exibirCardVerMais ? 1 : 0);

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      scrollDirection: Axis.horizontal,
      itemCount: totalItens,
      padding: const EdgeInsetsDirectional.only(start: 24, end: 8),
      itemBuilder: (context, index) {
        if (exibirCardVerMais && index == picos.length) {
          return Padding(
            padding: const EdgeInsetsDirectional.only(end: 16.0),
            child: SizedBox(
              width: 340,
              child: _buildCardVerMais(context),
            ),
          );
        }

        final pico = picos[index];

        return Padding(
          padding: const EdgeInsetsDirectional.only(end: 16.0),
          child: SizedBox(
            width: 340,
            child: CragCard(
              dados: pico.paraCardCroquiViewModel(),
              downloadingCrags: widget.viewModel.downloadingCrags,
              onDownload: () => _handleDownload(pico.id, pico.nome),
              onOpen: () => widget.viewModel.abrirPico(
                context,
                pico.id,
                origem: 'home_picos_proximos',
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCardVerMais(BuildContext context) {
    return GestureDetector(
      onTap: () {
        widget.viewModel.acionarVerMaisProximos();
        widget.onVerMais?.call();
      },
      child: Container(
        height: 200,
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          color: context.colors.caveShadow,
          border: Border.all(color: context.colors.graniteEdge),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                context.textos.home.verMais,
                style: TextStyle(
                  color: context.colors.chalkWhite,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.arrow_forward_rounded,
                size: 20,
                color: context.colors.chalkWhite,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
