// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import '../../aresta_api/proto/generated/croqui.pb.dart';
import '../../aresta_api/proto/generated/indice.pb.dart';
import '../../i18n/generated/strings.g.dart';
import '../../services/dataset/modelos/metadados_indice.dart';
import '../../services/repositorio_dataset.dart';

/// ViewModel de item para exibição de cards de croquis na interface (Dumb UI).
///
/// Encapsula diretamente a mensagem Protobuf ([ResumoCroqui] ou [Croqui]) através de
/// getters sob demanda, formatando dados para apresentação visual de forma leve.
abstract class CardCroquiViewModel {
  /// Identificador único do pico/croqui.
  String get id;

  /// Título formatado em caixa alta para apresentação visual.
  String get titulo;

  /// Nome legível da localização (ex: 'SERRA DO CIPÓ').
  String get localizacao;

  /// Descrição textual resumida do pico/croqui.
  String get descricao;

  /// Resumo textual de setores e modalidades de escalada já formatado.
  String get textoEstatisticas;

  /// Caminho relativo da miniatura visual no armazenamento local ou CDN (vazio se o croqui não possuir thumbnail).
  String get caminhoMiniatura;

  /// Indica se os dados do croqui já foram baixados para acesso offline.
  bool get salvoOffline;

  /// Texto formatado de distância relativa ou estimativa de tempo do usuário (ex: '~40 min' ou '12.4 km'), se disponível.
  String? get textoDistancia;

  /// Distância por estrada formatada em quilômetros (ex: '42.0 km') associada à estimativa de tempo, se disponível.
  String? get distanciaRotaKm;

  /// Caminho opcional da imagem de capa local ou remota.
  String? get caminhoCapa;

  /// Hash SHA-256 opcional para validação de integridade e cache de imagem.
  String? get checksumSha256;

  /// Latitude do pico em graus decimais, quando cadastrada.
  double? get latitudePico;

  /// Longitude do pico em graus decimais, quando cadastrada.
  double? get longitudePico;

  /// Nome legível do pico (alias para [titulo]).
  String get nome => titulo;

  /// Retorna uma instância atualizada com o estado [salvoOffline].
  CardCroquiViewModel comSalvoOffline(bool salvoOffline);

  /// Suporte a indexação legada para retrocompatibilidade com testes e chamadores dinâmicos.
  dynamic operator [](String key) {
    switch (key) {
      case 'id':
        return id;
      case 'nome':
      case 'titulo':
        return titulo;
      case 'local':
      case 'localizacao':
        return localizacao;
      case 'descricao':
        return descricao;
      case 'isDownloaded':
      case 'salvoOffline':
        return salvoOffline;
      case 'stats':
        return textoEstatisticas;
      case 'thumbnailUrl':
        return caminhoMiniatura;
      case 'distance':
        return textoDistancia;
      case 'distanciaRotaKm':
        return distanciaRotaKm;
      case 'checksum':
        return checksumSha256;
      default:
        return null;
    }
  }

  const CardCroquiViewModel._();

  /// Cria um [CardCroquiViewModel] com valores primitivos explícitos (útil para testes unitários ou Dumb UI).
  const factory CardCroquiViewModel({
    required String id,
    required String titulo,
    String localizacao,
    String descricao,
    required String textoEstatisticas,
    required String caminhoMiniatura,
    bool salvoOffline,
    String? textoDistancia,
    String? distanciaRotaKm,
    String? caminhoCapa,
    String? checksumSha256,
    double? latitudePico,
    double? longitudePico,
  }) = _CardCroquiValores;

  /// Cria um [CardCroquiViewModel] diretamente sobre a mensagem Protobuf [ResumoCroqui].
  factory CardCroquiViewModel.deMetadados(
    ResumoCroqui metadados, {
    bool salvoOffline,
    String? textoDistancia,
    String? distanciaRotaKm,
    bool estatisticasDetalhadas,
  }) = _CardCroquiMetadados;

  /// Cria um [CardCroquiViewModel] diretamente sobre a mensagem Protobuf [Croqui] completo.
  factory CardCroquiViewModel.deCroqui(
    Croqui croqui, {
    String? textoDistancia,
    String? distanciaRotaKm,
  }) = _CardCroquiCroqui;

  /// Cria um [CardCroquiViewModel] com valores primitivos explícitos (útil para testes unitários).
  const factory CardCroquiViewModel.deValores({
    required String id,
    required String titulo,
    String localizacao,
    String descricao,
    required String textoEstatisticas,
    required String caminhoMiniatura,
    bool salvoOffline,
    String? textoDistancia,
    String? distanciaRotaKm,
    String? caminhoCapa,
    String? checksumSha256,
    double? latitudePico,
    double? longitudePico,
  }) = _CardCroquiValores;

  /// Cria um [CardCroquiViewModel] a partir de mapas legados ou mocks de teste.
  factory CardCroquiViewModel.deMapa(
    Map<String, dynamic> mapa, {
    bool salvoOffline,
  }) = _CardCroquiMapa;
}

/// Implementação leve que referencia diretamente a mensagem Protobuf [ResumoCroqui].
class _CardCroquiMetadados extends CardCroquiViewModel {
  final ResumoCroqui _metadados;

  @override
  final bool salvoOffline;

  @override
  final String? textoDistancia;

  @override
  final String? distanciaRotaKm;

  final bool estatisticasDetalhadas;

  _CardCroquiMetadados(
    this._metadados, {
    this.salvoOffline = false,
    this.textoDistancia,
    this.distanciaRotaKm,
    this.estatisticasDetalhadas = false,
  }) : super._();

  @override
  String get id => _metadados.id;

  @override
  String get titulo => _metadados.nome.trim().isEmpty
      ? t.comum.semNomeCaixaAlta
      : _metadados.nome.trim().toUpperCase();

  @override
  String get localizacao => _metadados.localizacaoFormatada.toUpperCase();

  @override
  String get descricao => '';

  @override
  String get caminhoMiniatura =>
      (_metadados.hasChecksumSha256Thumbnail() &&
          _metadados.checksumSha256Thumbnail.isNotEmpty)
      ? 'thumbnails/${_metadados.id}.webp'
      : '';

  @override
  String? get caminhoCapa => null;

  @override
  String? get checksumSha256 => _metadados.hasChecksumSha256Thumbnail()
      ? _metadados.checksumSha256Thumbnail
      : null;

  @override
  double? get latitudePico => _metadados.latitude;

  @override
  double? get longitudePico => _metadados.longitude;

  @override
  String get textoEstatisticas {
    final sLbl = t.modalidades.setoresMinusculo;
    final eLbl = t.modalidades.escaladasMinusculo;
    if (!_metadados.hasPrecomputados()) return '0 $sLbl • 0 $eLbl';
    final p = _metadados.precomputados;
    final base = '${p.totalSetores} $sLbl • ${p.totalEscaladas} $eLbl';
    if (!estatisticasDetalhadas) return base;

    final List<String> modalidades = [];
    if (p.totalBoulders > 0) {
      modalidades.add(
        '${p.totalBoulders} ${t.modalidades.bouldersMinusculo}',
      );
    }
    if (p.totalEsportivas > 0) {
      modalidades.add(
        '${p.totalEsportivas} ${t.modalidades.esportivasMinusculo}',
      );
    }
    if (p.totalMoveis > 0) {
      modalidades.add('${p.totalMoveis} ${t.modalidades.moveisMinusculo}');
    }
    if (p.totalMultiplasEnfiadas > 0) {
      modalidades.add(
        '${p.totalMultiplasEnfiadas} ${t.modalidades.multiplasEnfiadasMinusculo}',
      );
    }
    if (p.totalHighlines > 0) {
      modalidades.add(
        '${p.totalHighlines} ${t.modalidades.highlinesMinusculo}',
      );
    }
    if (modalidades.isNotEmpty) {
      return '$base (${modalidades.join(', ')})';
    }
    return base;
  }

  @override
  CardCroquiViewModel comSalvoOffline(bool novoSalvoOffline) {
    if (salvoOffline == novoSalvoOffline) return this;
    return _CardCroquiMetadados(
      _metadados,
      salvoOffline: novoSalvoOffline,
      textoDistancia: textoDistancia,
      distanciaRotaKm: distanciaRotaKm,
      estatisticasDetalhadas: estatisticasDetalhadas,
    );
  }
}

/// Implementação leve que referencia diretamente a mensagem Protobuf [Croqui].
class _CardCroquiCroqui extends CardCroquiViewModel {
  final Croqui _croqui;

  @override
  final String? textoDistancia;

  @override
  final String? distanciaRotaKm;

  _CardCroquiCroqui(this._croqui, {this.textoDistancia, this.distanciaRotaKm})
    : super._();

  @override
  String get id => _croqui.id;

  @override
  String get titulo {
    final nomeFonte = _croqui.nome.trim().isNotEmpty
        ? _croqui.nome.trim()
        : (_croqui.picos.isNotEmpty ? _croqui.picos.first.nome.trim() : '');
    return nomeFonte.isEmpty
        ? t.comum.semNomeCaixaAlta
        : nomeFonte.toUpperCase();
  }

  @override
  String get localizacao {
    final localFonte =
        _croqui.picos.isNotEmpty && _croqui.picos.first.estado.trim().isNotEmpty
        ? _croqui.picos.first.estado.trim()
        : '';
    return localFonte.isEmpty
        ? t.comum.localDesconhecido
        : localFonte.toUpperCase();
  }

  @override
  String get descricao => _croqui.descricao;

  /// Caminho da miniatura utilizada para exibição nos cartões de catálogo.
  ///
  /// Prioriza a miniatura leve pré-gerada do catálogo (`thumbnails/<id>.webp`)
  /// quando indexada no [DatasetRepository], utilizando [Croqui.caminhoThumbnail]
  /// como alternativa de fallback.
  @override
  String get caminhoMiniatura {
    final repo = DatasetRepository.instance;
    final hashIndice = repo?.obterSha256DaMidia(
      _croqui.id,
      'thumbnails/${_croqui.id}.webp',
    );
    if (hashIndice != null && hashIndice.isNotEmpty) {
      return 'thumbnails/${_croqui.id}.webp';
    }
    if (_croqui.hasCaminhoThumbnail() &&
        _croqui.caminhoThumbnail.trim().isNotEmpty) {
      return _croqui.caminhoThumbnail.trim();
    }
    return '';
  }

  @override
  bool get salvoOffline => true;

  @override
  String? get caminhoCapa => null;

  /// Checksum SHA-256 da miniatura ou capa, resolvido a partir do [DatasetRepository].
  @override
  String? get checksumSha256 {
    final repo = DatasetRepository.instance;
    final hashIndice = repo?.obterSha256DaMidia(
      _croqui.id,
      'thumbnails/${_croqui.id}.webp',
    );
    if (hashIndice != null && hashIndice.isNotEmpty) {
      return hashIndice;
    }
    if (_croqui.hasCaminhoThumbnail() &&
        _croqui.caminhoThumbnail.trim().isNotEmpty) {
      return repo?.obterSha256DaMidia(
        _croqui.id,
        _croqui.caminhoThumbnail.trim(),
      );
    }
    return null;
  }

  @override
  double? get latitudePico =>
      _croqui.picos.isNotEmpty && _croqui.picos.first.hasLocalizacao()
      ? _croqui.picos.first.localizacao.latitude / 10000000.0
      : null;

  @override
  double? get longitudePico =>
      _croqui.picos.isNotEmpty && _croqui.picos.first.hasLocalizacao()
      ? _croqui.picos.first.localizacao.longitude / 10000000.0
      : null;

  @override
  String get textoEstatisticas {
    final sLbl = t.modalidades.setoresMinusculo;
    final eLbl = t.modalidades.escaladasMinusculo;
    if (_croqui.picos.isNotEmpty && _croqui.picos.first.hasPrecomputados()) {
      final stats = _croqui.picos.first.precomputados;
      return '${stats.totalSetores} $sLbl • ${stats.totalEscaladas} $eLbl';
    }
    return '0 $sLbl • 0 $eLbl';
  }

  @override
  CardCroquiViewModel comSalvoOffline(bool novoSalvoOffline) => this;
}

/// Implementação para valores primitivos explícitos (testes e flexibilidade).
class _CardCroquiValores extends CardCroquiViewModel {
  @override
  final String id;
  @override
  final String titulo;
  @override
  final String localizacao;
  @override
  final String descricao;
  @override
  final String textoEstatisticas;
  @override
  final String caminhoMiniatura;
  @override
  final bool salvoOffline;
  @override
  final String? textoDistancia;
  @override
  final String? distanciaRotaKm;
  @override
  final String? caminhoCapa;
  @override
  final String? checksumSha256;
  @override
  final double? latitudePico;
  @override
  final double? longitudePico;

  const _CardCroquiValores({
    required this.id,
    required this.titulo,
    this.localizacao = '',
    this.descricao = '',
    required this.textoEstatisticas,
    required this.caminhoMiniatura,
    this.salvoOffline = false,
    this.textoDistancia,
    this.distanciaRotaKm,
    this.caminhoCapa,
    this.checksumSha256,
    this.latitudePico,
    this.longitudePico,
  }) : super._();

  @override
  CardCroquiViewModel comSalvoOffline(bool novoSalvoOffline) {
    if (salvoOffline == novoSalvoOffline) return this;
    return CardCroquiViewModel.deValores(
      id: id,
      titulo: titulo,
      localizacao: localizacao,
      descricao: descricao,
      textoEstatisticas: textoEstatisticas,
      caminhoMiniatura: caminhoMiniatura,
      salvoOffline: novoSalvoOffline,
      textoDistancia: textoDistancia,
      distanciaRotaKm: distanciaRotaKm,
      caminhoCapa: caminhoCapa,
      checksumSha256: checksumSha256,
      latitudePico: latitudePico,
      longitudePico: longitudePico,
    );
  }
}

/// Implementação para mapas legados em testes.
class _CardCroquiMapa extends CardCroquiViewModel {
  final Map<String, dynamic> _mapa;

  @override
  final bool salvoOffline;

  _CardCroquiMapa(this._mapa, {bool salvoOffline = false})
    : salvoOffline =
          salvoOffline ||
          (_mapa['isDownloaded'] == true) ||
          (_mapa['salvoOffline'] == true),
      super._();

  @override
  CardCroquiViewModel comSalvoOffline(bool novoSalvoOffline) {
    if (salvoOffline == novoSalvoOffline) return this;
    return _CardCroquiMapa(_mapa, salvoOffline: novoSalvoOffline);
  }

  @override
  String get id => _mapa['id']?.toString() ?? '';

  @override
  String get titulo =>
      (_mapa['nome']?.toString() ?? t.comum.pico).toUpperCase();

  @override
  String get localizacao => (_mapa['local']?.toString() ?? '').toUpperCase();

  @override
  String get descricao => _mapa['descricao']?.toString() ?? '';

  @override
  String get textoEstatisticas =>
      _mapa['stats']?.toString() ??
      '0 ${t.modalidades.setoresMinusculo} • 0 ${t.modalidades.escaladasMinusculo}';

  @override
  String get caminhoMiniatura =>
      _mapa['thumbnailUrl']?.toString() ?? 'thumbnails/$id.webp';

  @override
  String? get textoDistancia => _mapa['distance']?.toString();

  @override
  String? get distanciaRotaKm => _mapa['distanciaRotaKm']?.toString();

  @override
  String? get caminhoCapa => _mapa['capaPath']?.toString();

  @override
  String? get checksumSha256 => _mapa['checksum']?.toString();

  @override
  double? get latitudePico => (_mapa['latitude'] as num?)?.toDouble();

  @override
  double? get longitudePico => (_mapa['longitude'] as num?)?.toDouble();
}

/// Função de compatibilidade que instancia [CardCroquiViewModel] a partir de metadados flexíveis.
CardCroquiViewModel mapearMetadadosParaCard(
  dynamic metadados, {
  bool salvoOffline = false,
  String? textoDistancia,
  String? distanciaRotaKm,
  bool estatisticasDetalhadas = false,
}) {
  if (metadados is CardCroquiViewModel) return metadados;
  if (metadados is ResumoCroqui) {
    return CardCroquiViewModel.deMetadados(
      metadados,
      salvoOffline: salvoOffline,
      textoDistancia: textoDistancia,
      distanciaRotaKm: distanciaRotaKm,
      estatisticasDetalhadas: estatisticasDetalhadas,
    );
  }
  if (metadados is Croqui) {
    return CardCroquiViewModel.deCroqui(
      metadados,
      textoDistancia: textoDistancia,
      distanciaRotaKm: distanciaRotaKm,
    );
  }
  if (metadados is Map) {
    return CardCroquiViewModel.deMapa(
      Map<String, dynamic>.from(metadados),
      salvoOffline: salvoOffline,
    );
  }
  try {
    return (metadados as dynamic).paraCardCroquiViewModel()
        as CardCroquiViewModel;
  } catch (_) {}
  return CardCroquiViewModel.deValores(
    id: metadados.toString(),
    titulo: metadados.toString(),
    textoEstatisticas: '',
    caminhoMiniatura: '',
    salvoOffline: salvoOffline,
    textoDistancia: textoDistancia,
    distanciaRotaKm: distanciaRotaKm,
  );
}

/// Função de compatibilidade que instancia [CardCroquiViewModel.deCroqui].
CardCroquiViewModel mapearCroquiParaCard(
  Croqui croqui, {
  String? textoDistancia,
  String? distanciaRotaKm,
}) {
  return CardCroquiViewModel.deCroqui(
    croqui,
    textoDistancia: textoDistancia,
    distanciaRotaKm: distanciaRotaKm,
  );
}

/// Projeta os croquis salvos offline de [dataset] como [CardCroquiViewModel].
///
/// Fonte única da regra de "o que conta como croqui salvo" compartilhada por
/// `MeusCroquisViewModel`, `HomeViewModel` e `HubPerfilCadernetaViewModel`:
/// prioriza os [Croqui] completos em disco e recorre aos resumos de
/// `picosBaixados` quando o carregamento dos binários ainda não alcançou todos
/// os picos baixados.
List<CardCroquiViewModel> projetarCroquisSalvosOffline(
  ConjuntoDadosCroqui? dataset,
) {
  if (dataset == null) return const [];
  if (dataset.croquisBaixados.isNotEmpty &&
      dataset.croquisBaixados.length >= dataset.picosBaixados.length) {
    return dataset.croquisBaixados.map(mapearCroquiParaCard).toList();
  }
  final metadadosPorId = <String, MetadadosIndice>{
    for (final meta in dataset.metadadosDisponiveis) meta.id: meta,
  };
  return dataset.picosBaixados.map((pico) {
    final meta = metadadosPorId[pico.id];
    if (meta != null) {
      return CardCroquiViewModel.deMetadados(meta, salvoOffline: true);
    }
    final stats = pico.estatisticas;
    final textoStats = stats != null
        ? '${stats.totalSetores} ${t.modalidades.setoresMinusculo} • ${stats.totalVias} ${t.modalidades.escaladasMinusculo}'
        : '';
    return CardCroquiViewModel(
      id: pico.id,
      titulo: pico.nome,
      localizacao: pico.local,
      textoEstatisticas: textoStats,
      caminhoMiniatura: pico.thumbnailUrl,
      salvoOffline: true,
      latitudePico: pico.latitude,
      longitudePico: pico.longitude,
    );
  }).toList();
}

/// Conta os croquis salvos offline de [dataset] sem instanciar cartões,
/// seguindo exatamente a mesma regra de [projetarCroquisSalvosOffline].
int contarCroquisSalvosOffline(ConjuntoDadosCroqui? dataset) {
  if (dataset == null) return 0;
  final porCroquis = dataset.croquisBaixados.length;
  final porPicos = dataset.picosBaixados.length;
  return porCroquis >= porPicos ? porCroquis : porPicos;
}
