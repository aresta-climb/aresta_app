// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../i18n/generated/strings.g.dart';
import '../idioma/controlador_idioma_app.dart';
import '../theme/cores_app.dart';
import '../view/function_library/biblioteca_funcoes_comuns.dart';
import '../view/function_library/funcoes_home.dart';
import '../view/function_library/mapa/funcoes_mapa_global.dart';
import '../view/function_library/mapa/marcador_mapa.dart';
import '../view/view_models/mapa_global_view_model.dart';
import '../view/view_models/mapa_pico_view_model.dart';

/// Assinatura da função de carregamento do bitmap do pino de mapa para injeção em testes.
typedef CarregadorIconePinoMapa = Future<BitmapDescriptor> Function(
  String caminhoImagem, {
  int tamanho,
  CallbackErroAssetMarcador? aoFalharAsset,
});

/// Assinatura da função de carregamento do bitmap do rótulo flutuante para injeção em testes.
typedef CarregadorIconeRotuloMapa = Future<BitmapDescriptor> Function(
  String texto,
);

/// Tela do Mapa Global clássico baseada no Google Maps (Dumb UI).
///
/// Exibida exclusivamente quando a preferência experimental do Mapa 3D (`globoClimaBetaAtivo`)
/// está desativada. Renderiza marcadores em 3 faixas de zoom (`macro`, `regional`, `local` com
/// rótulo flutuante desacoplado) e delega dados, GPS, downloads e observabilidade ao
/// [MapaGlobalViewModel].
class MapaGlobalPage extends StatefulWidget {
  final MapaGlobalViewModel? viewModel;
  final MapaGlobalViewModel Function()? construtorViewModel;
  final CarregadorIconePinoMapa? carregadorIconePino;
  final CarregadorIconeRotuloMapa? carregadorIconeRotulo;

  const MapaGlobalPage({
    super.key,
    this.viewModel,
    this.construtorViewModel,
    this.carregadorIconePino,
    this.carregadorIconeRotulo,
  }) : assert(
         viewModel != null || construtorViewModel != null,
         'Informe viewModel ou construtorViewModel em MapaGlobalPage.',
       );

  @override
  State<MapaGlobalPage> createState() => _MapaGlobalPageState();
}

class _MapaGlobalPageState extends State<MapaGlobalPage> {
  static const String _caminhoLogoPino = 'assets/logo_app.png';

  late MapaGlobalViewModel _viewModel;
  bool _gerenciaCicloVida = false;
  BitmapDescriptor? _iconeMacro;
  BitmapDescriptor? _iconeRegional;
  BitmapDescriptor? _iconeLocal;
  final Map<String, BitmapDescriptor> _iconesRotulo = {};
  double _zoomAtual = 4.0;
  FaixaZoomMapa _faixaZoomAtual = FaixaZoomMapa.macro;
  GoogleMapController? _controladorMapa;

  CarregadorIconePinoMapa get _carregarPino =>
      widget.carregadorIconePino ?? _carregarPinoPadrao;

  CarregadorIconeRotuloMapa get _carregarRotulo =>
      widget.carregadorIconeRotulo ?? criarBitmapRotuloMarcador;

  static Future<BitmapDescriptor> _carregarPinoPadrao(
    String caminhoImagem, {
    int tamanho = 85,
    CallbackErroAssetMarcador? aoFalharAsset,
  }) {
    return criarBitmapMarcadorPino(
      caminhoImagem,
      tamanho: tamanho,
      aoFalharAsset: aoFalharAsset,
    );
  }

  @override
  void initState() {
    super.initState();
    if (widget.viewModel != null) {
      _viewModel = widget.viewModel!;
    } else {
      _viewModel = widget.construtorViewModel!();
      _gerenciaCicloVida = true;
    }
    _faixaZoomAtual = obterFaixaZoom(_zoomAtual);
    _viewModel.addListener(_aoAtualizarViewModel);
    unawaited(_carregarIconesCustomizados());
    unawaited(_centralizarNoUsuario(solicitadoPeloBotao: false));
  }

  @override
  void didUpdateWidget(covariant MapaGlobalPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.viewModel != null && widget.viewModel != _viewModel) {
      _viewModel.removeListener(_aoAtualizarViewModel);
      if (_gerenciaCicloVida) {
        _viewModel.dispose();
        _gerenciaCicloVida = false;
      }
      _viewModel = widget.viewModel!;
      _viewModel.addListener(_aoAtualizarViewModel);
      unawaited(_carregarRotulosPendentes());
    }
  }

  @override
  void dispose() {
    _viewModel.removeListener(_aoAtualizarViewModel);
    if (_gerenciaCicloVida) {
      _viewModel.dispose();
    }
    _controladorMapa?.dispose();
    super.dispose();
  }

  void _aoAtualizarViewModel() {
    unawaited(_carregarRotulosPendentes());
  }

  Future<void> _centralizarNoUsuario({required bool solicitadoPeloBotao}) async {
    try {
      final resultado = await _viewModel.consultarLocalizacaoUsuario(
        solicitadoPeloBotao: solicitadoPeloBotao,
      );
      if (!mounted) return;

      final coord = resultado.coordenada;
      if (coord != null && _controladorMapa != null) {
        await _controladorMapa!.animateCamera(
          CameraUpdate.newCameraPosition(
            CameraPosition(
              target: LatLng(coord.latitude, coord.longitude),
              zoom: 7.0,
            ),
          ),
        );
        return;
      }

      final aviso = resultado.aviso;
      if (aviso != null) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(
              content: Text(aviso),
              duration: const Duration(seconds: 3),
            ),
          );
      }
    } catch (erro, stackTrace) {
      _viewModel.registrarErro(
        'Falha ao centralizar câmera no usuário no Mapa Global',
        erro: erro,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> _carregarIconesCustomizados() async {
    try {
      void encaminharErroAsset(String msg, Object erro, StackTrace stack) {
        _viewModel.registrarErro(msg, erro: erro, stackTrace: stack);
      }

      final macro = await _carregarPino(
        _caminhoLogoPino,
        tamanho: 40,
        aoFalharAsset: encaminharErroAsset,
      );
      final regional = await _carregarPino(
        _caminhoLogoPino,
        tamanho: 65,
        aoFalharAsset: encaminharErroAsset,
      );
      final local = await _carregarPino(
        _caminhoLogoPino,
        tamanho: 85,
        aoFalharAsset: encaminharErroAsset,
      );
      if (mounted) {
        setState(() {
          _iconeMacro = macro;
          _iconeRegional = regional;
          _iconeLocal = local;
        });
      }

      await _carregarRotulosPendentes();
    } catch (erro, stackTrace) {
      _viewModel.registrarErro(
        'Falha ao carregar ícones customizados no Mapa Global',
        erro: erro,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> _carregarRotulosPendentes() async {
    try {
      for (final pico in _viewModel.picosNoMapa) {
        if (_iconesRotulo.containsKey(pico.id)) continue;
        final nome = pico.nome.isEmpty ? t.comum.pico : pico.nome;
        final iconeRotulo = await _carregarRotulo(nome);
        if (!mounted) return;
        setState(() {
          _iconesRotulo[pico.id] = iconeRotulo;
        });
      }
    } catch (erro, stackTrace) {
      _viewModel.registrarErro(
        'Falha ao carregar rótulos customizados no Mapa Global',
        erro: erro,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> _lidarDownload(MapaPicoViewModel pico) async {
    final nome = pico.nome.isEmpty ? t.comum.pico : pico.nome;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(content: Text(t.comum.baixando(nome: nome))),
      );

    final sucesso = await _viewModel.baixarPico(pico.id);
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(
            sucesso
                ? t.comum.baixadoSucesso(nome: nome)
                : t.comum.falhaBaixar(nome: nome),
          ),
          backgroundColor: sucesso ? Colors.green : Colors.red,
        ),
      );
  }

  void _lidarAbrirPico(MapaPicoViewModel pico) {
    handlePicoSelection(
      context,
      _viewModel.repositorioDataset,
      pico.id,
      source: 'mapa',
    );
  }

  @override
  Widget build(BuildContext context) {
    final coordInicial = _viewModel.coordenadaInicialCamera;
    final alvoInicial = LatLng(coordInicial.latitude, coordInicial.longitude);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: buildCommonAppBar(
        context,
        context.textos.navegacao.mapaGlobalTitulo,
      ),
      floatingActionButton: FloatingActionButton(
        key: const Key('btn_minha_localizacao_mapa_global'),
        heroTag: null,
        backgroundColor: context.colors.caveShadow,
        foregroundColor: AppColors.brandColor,
        mini: true,
        onPressed: () => _centralizarNoUsuario(solicitadoPeloBotao: true),
        child: const Icon(Icons.my_location),
      ),
      body: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) {
          final picosAtuais = _viewModel.picosNoMapa;
          final recuoInferior = MediaQuery.paddingOf(context).bottom;

          return GoogleMap(
            padding: EdgeInsets.only(bottom: recuoInferior),
            initialCameraPosition: CameraPosition(
              target: alvoInicial,
              zoom: _zoomAtual,
            ),
            markers: construirMarcadoresMapaGlobal(
              context: context,
              picos: picosAtuais,
              picosEmDownload: _viewModel.picosEmDownload,
              aoBaixar: _lidarDownload,
              aoAbrir: _lidarAbrirPico,
              iconeMacro: _iconeMacro,
              iconeRegional: _iconeRegional,
              iconeLocal: _iconeLocal,
              iconesRotulo: _iconesRotulo,
              zoomAtual: _zoomAtual,
              faixaZoom: _faixaZoomAtual,
            ),
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            mapToolbarEnabled: false,
            zoomControlsEnabled: false,
            onMapCreated: (controlador) {
              _controladorMapa = controlador;
            },
            onCameraMove: (CameraPosition posicao) {
              if (!mounted) return;
              final novaFaixa = obterFaixaZoom(posicao.zoom);
              _zoomAtual = posicao.zoom;
              if (_faixaZoomAtual != novaFaixa) {
                setState(() {
                  _faixaZoomAtual = novaFaixa;
                });
              }
            },
          );
        },
      ),
    );
  }
}
