// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import '../../idioma/tradutor_app.dart';
import '../../services/dataset/modelos/metadados_indice.dart';
import 'card_croqui_view_model.dart';

/// Modelo de apresentação imutável de um pico geográfico exibido no Mapa Global clássico.
///
/// Encapsula [MetadadosIndice] ou valores explícitos para isolar os widgets do mapa
/// de detalhes do formato binário Protobuf e permitir conversão direta em [CardCroquiViewModel].
abstract class MapaPicoViewModel {
  /// Identificador único do pico/croqui no catálogo.
  String get id;

  /// Nome legível do pico para rótulos e cabeçalhos.
  String get nome;

  /// Latitude geográfica em graus decimais, quando cadastrada.
  double? get latitude;

  /// Longitude geográfica em graus decimais, quando cadastrada.
  double? get longitude;

  /// Indica se o croqui do pico já está salvo para leitura offline.
  bool get estaBaixado;

  /// Total de setores pré-computados do pico.
  int get totalSetores;

  /// Total de escaladas pré-computadas do pico.
  int get totalEscaladas;

  /// Caminho relativo da miniatura (vazio quando o pico não possui thumbnail).
  String get caminhoMiniatura;

  /// Localização formatada (cidade/região).
  String get localizacao;

  /// Descrição resumida do pico.
  String get descricao;

  /// URL ou caminho relativo para download do arquivo `.binarypb`.
  String get urlDownload;

  /// Hash SHA-256 do croqui no catálogo.
  String get checksumSha256;

  /// Indica se o pico possui par completo de latitude e longitude para plotagem no mapa.
  bool get temCoordenadasValidas => latitude != null && longitude != null;

  /// Converte este pico em [CardCroquiViewModel] para exibição no modal inferior do mapa.
  CardCroquiViewModel paraCardCroquiViewModel();

  const MapaPicoViewModel._();

  /// Constrói um [MapaPicoViewModel] diretamente sobre [MetadadosIndice] do catálogo.
  factory MapaPicoViewModel.deMetadados({
    required MetadadosIndice metadados,
    bool estaBaixado,
    String baseUrl,
  }) = _MapaPicoMetadados;

  /// Constrói um [MapaPicoViewModel] a partir de valores explícitos (útil para testes e UI isolada).
  const factory MapaPicoViewModel.deValores({
    required String id,
    required String nome,
    double? latitude,
    double? longitude,
    bool estaBaixado,
    int totalSetores,
    int totalEscaladas,
    String caminhoMiniatura,
    String localizacao,
    String descricao,
    String urlDownload,
    String checksumSha256,
  }) = _MapaPicoValores;
}

/// Implementação leve diretamente sobre [MetadadosIndice].
class _MapaPicoMetadados extends MapaPicoViewModel {
  final MetadadosIndice _metadados;

  @override
  final bool estaBaixado;

  final String _baseUrl;

  _MapaPicoMetadados({
    required MetadadosIndice metadados,
    this.estaBaixado = false,
    String baseUrl = '',
  })  : _metadados = metadados,
        _baseUrl = baseUrl,
        super._();

  @override
  String get id => _metadados.id;

  @override
  String get nome => _metadados.nome.isEmpty
      ? tr(ChaveTexto.comumPico)
      : _metadados.nome;

  @override
  double? get latitude => _metadados.latitude;

  @override
  double? get longitude => _metadados.longitude;

  @override
  int get totalSetores => _metadados.totalSetores;

  @override
  int get totalEscaladas => _metadados.totalEscaladas;

  @override
  String get caminhoMiniatura =>
      (_metadados.hasChecksumSha256Thumbnail() &&
              _metadados.checksumSha256Thumbnail.isNotEmpty)
          ? 'thumbnails/${_metadados.id}.webp'
          : '';

  @override
  String get localizacao => _metadados.localizacaoFormatada;

  @override
  String get descricao => _metadados.descricao;

  @override
  String get urlDownload => _baseUrl.isNotEmpty
      ? '$_baseUrl/${_metadados.caminhoRelativo}?v=${_metadados.checksumSha256Croqui}'
      : _metadados.caminhoRelativo;

  @override
  String get checksumSha256 => _metadados.checksumSha256Croqui;

  @override
  CardCroquiViewModel paraCardCroquiViewModel() {
    return CardCroquiViewModel.deMetadados(
      _metadados,
      salvoOffline: estaBaixado,
    );
  }
}

/// Implementação explícita com valores primitivos.
class _MapaPicoValores extends MapaPicoViewModel {
  @override
  final String id;
  @override
  final String nome;
  @override
  final double? latitude;
  @override
  final double? longitude;
  @override
  final bool estaBaixado;
  @override
  final int totalSetores;
  @override
  final int totalEscaladas;
  @override
  final String caminhoMiniatura;
  @override
  final String localizacao;
  @override
  final String descricao;
  @override
  final String urlDownload;
  @override
  final String checksumSha256;

  const _MapaPicoValores({
    required this.id,
    required this.nome,
    this.latitude,
    this.longitude,
    this.estaBaixado = false,
    this.totalSetores = 0,
    this.totalEscaladas = 0,
    this.caminhoMiniatura = '',
    this.localizacao = '',
    this.descricao = '',
    this.urlDownload = '',
    this.checksumSha256 = '',
  }) : super._();

  @override
  CardCroquiViewModel paraCardCroquiViewModel() {
    return CardCroquiViewModel.deValores(
      id: id,
      titulo: nome.toUpperCase(),
      localizacao: localizacao.toUpperCase(),
      descricao: descricao,
      textoEstatisticas:
          '$totalSetores ${tr(ChaveTexto.modSetoresMinusculo)} • $totalEscaladas ${tr(ChaveTexto.modEscaladasMinusculo)}',
      caminhoMiniatura:
          caminhoMiniatura.isNotEmpty ? caminhoMiniatura : 'thumbnails/$id.webp',
      salvoOffline: estaBaixado,
      checksumSha256: checksumSha256.isNotEmpty ? checksumSha256 : null,
    );
  }
}
