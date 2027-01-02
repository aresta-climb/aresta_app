// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import '../../aresta_api/proto/generated/croqui.pb.dart';
import '../../aresta_api/proto/generated/indice.pb.dart';
import '../../i18n/generated/strings.g.dart';
import '../../services/dataset/modelos/metadados_indice.dart';
import '../../services/repositorio_dataset.dart';
import '../../utils/formatador_tamanho.dart';
import 'projecao_croquis_salvos_view_model.dart';

export 'projecao_croquis_salvos_view_model.dart';

int? _normalizarTamanhoPositivo(int? valor) =>
    (valor != null && valor > 0) ? valor : null;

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

  /// Tamanho total conhecido do pacote offline em bytes (pré-computado + traduções locais), ou `null` quando desconhecido.
  int? get tamanhoBytes;

  /// Tamanho formatado para apresentação visual (`KB`, `MB` ou `GB` localizado), ou `null` quando desconhecido.
  String? get tamanhoFormatado => FormatadorTamanho.formatarBytesArmazenamento(
    tamanhoBytes,
    separadorDecimal: separadorDecimalArmazenamentoAtual(),
  );

  /// Nome legível do pico (alias para [titulo]).
  String get nome => titulo;

  /// Retorna uma instância atualizada com o estado [salvoOffline].
  CardCroquiViewModel comSalvoOffline(bool salvoOffline);

  /// Retorna uma instância atualizada com [novoTamanhoBytes] (mantendo `null` para valores `<= 0`).
  CardCroquiViewModel comTamanhoBytes(int? novoTamanhoBytes);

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
      case 'tamanhoBytes':
        return tamanhoBytes;
      case 'tamanhoFormatado':
        return tamanhoFormatado;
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
    int? tamanhoBytes,
  }) = _CardCroquiValores;

  /// Cria um [CardCroquiViewModel] diretamente sobre a mensagem Protobuf [ResumoCroqui].
  factory CardCroquiViewModel.deMetadados(
    ResumoCroqui metadados, {
    bool salvoOffline,
    String? textoDistancia,
    String? distanciaRotaKm,
    bool estatisticasDetalhadas,
    int? tamanhoBytes,
  }) = _CardCroquiMetadados;

  /// Cria um [CardCroquiViewModel] diretamente sobre a mensagem Protobuf [Croqui] completo.
  factory CardCroquiViewModel.deCroqui(
    Croqui croqui, {
    String? textoDistancia,
    String? distanciaRotaKm,
    int? tamanhoBytes,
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
    int? tamanhoBytes,
  }) = _CardCroquiValores;

  /// Cria um [CardCroquiViewModel] a partir de mapas legados ou mocks de teste.
  factory CardCroquiViewModel.deMapa(
    Map<String, dynamic> mapa, {
    bool salvoOffline,
    int? tamanhoBytes,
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

  @override
  final int? tamanhoBytes;

  _CardCroquiMetadados(
    this._metadados, {
    this.salvoOffline = false,
    this.textoDistancia,
    this.distanciaRotaKm,
    this.estatisticasDetalhadas = false,
    int? tamanhoBytes,
    bool tamanhoBytesExplicito = false,
  }) : tamanhoBytes =
           _normalizarTamanhoPositivo(tamanhoBytes) ??
           (tamanhoBytesExplicito
               ? null
               : _normalizarTamanhoPositivo(_metadados.tamanhoDownloadBytes)),
       super._();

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
  String get caminhoMiniatura => _metadados.checksumSha256Thumbnail.isNotEmpty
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
      modalidades.add('${p.totalBoulders} ${t.modalidades.bouldersMinusculo}');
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
      tamanhoBytes: tamanhoBytes,
      tamanhoBytesExplicito: true,
    );
  }

  @override
  CardCroquiViewModel comTamanhoBytes(int? novoTamanhoBytes) {
    final norm = _normalizarTamanhoPositivo(novoTamanhoBytes);
    if (tamanhoBytes == norm) return this;
    return _CardCroquiMetadados(
      _metadados,
      salvoOffline: salvoOffline,
      textoDistancia: textoDistancia,
      distanciaRotaKm: distanciaRotaKm,
      estatisticasDetalhadas: estatisticasDetalhadas,
      tamanhoBytes: norm,
      tamanhoBytesExplicito: true,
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

  @override
  final int? tamanhoBytes;

  _CardCroquiCroqui(
    this._croqui, {
    this.textoDistancia,
    this.distanciaRotaKm,
    int? tamanhoBytes,
  }) : tamanhoBytes = _normalizarTamanhoPositivo(tamanhoBytes),
       super._();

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
    if (_croqui.caminhoThumbnail.trim().isNotEmpty) {
      return _croqui.caminhoThumbnail.trim();
    }
    return '';
  }

  @override
  bool get salvoOffline => true;

  @override
  String? get caminhoCapa => null;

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
    if (_croqui.caminhoThumbnail.trim().isNotEmpty) {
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

  @override
  CardCroquiViewModel comTamanhoBytes(int? novoTamanhoBytes) {
    final norm = _normalizarTamanhoPositivo(novoTamanhoBytes);
    if (tamanhoBytes == norm) return this;
    return _CardCroquiCroqui(
      _croqui,
      textoDistancia: textoDistancia,
      distanciaRotaKm: distanciaRotaKm,
      tamanhoBytes: norm,
    );
  }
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

  final int? _tamanhoBytesBruto;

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
    int? tamanhoBytes,
  }) : _tamanhoBytesBruto = tamanhoBytes,
       super._();

  @override
  int? get tamanhoBytes => _normalizarTamanhoPositivo(_tamanhoBytesBruto);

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
      tamanhoBytes: tamanhoBytes,
    );
  }

  @override
  CardCroquiViewModel comTamanhoBytes(int? novoTamanhoBytes) {
    final norm = _normalizarTamanhoPositivo(novoTamanhoBytes);
    if (tamanhoBytes == norm) return this;
    return CardCroquiViewModel.deValores(
      id: id,
      titulo: titulo,
      localizacao: localizacao,
      descricao: descricao,
      textoEstatisticas: textoEstatisticas,
      caminhoMiniatura: caminhoMiniatura,
      salvoOffline: salvoOffline,
      textoDistancia: textoDistancia,
      distanciaRotaKm: distanciaRotaKm,
      caminhoCapa: caminhoCapa,
      checksumSha256: checksumSha256,
      latitudePico: latitudePico,
      longitudePico: longitudePico,
      tamanhoBytes: norm,
    );
  }
}

/// Implementação para mapas legados em testes.
class _CardCroquiMapa extends CardCroquiViewModel {
  final Map<String, dynamic> _mapa;

  @override
  final bool salvoOffline;

  @override
  final int? tamanhoBytes;

  _CardCroquiMapa(
    this._mapa, {
    bool salvoOffline = false,
    int? tamanhoBytes,
    bool tamanhoBytesExplicito = false,
  }) : salvoOffline =
           salvoOffline ||
           (_mapa['isDownloaded'] == true) ||
           (_mapa['salvoOffline'] == true),
       tamanhoBytes =
           _normalizarTamanhoPositivo(tamanhoBytes) ??
           (tamanhoBytesExplicito
               ? null
               : _normalizarTamanhoPositivo(
                   (_mapa['tamanhoBytes'] as num?)?.toInt(),
                 )),
       super._();

  @override
  CardCroquiViewModel comSalvoOffline(bool novoSalvoOffline) {
    if (salvoOffline == novoSalvoOffline) return this;
    return _CardCroquiMapa(
      _mapa,
      salvoOffline: novoSalvoOffline,
      tamanhoBytes: tamanhoBytes,
      tamanhoBytesExplicito: true,
    );
  }

  @override
  CardCroquiViewModel comTamanhoBytes(int? novoTamanhoBytes) {
    final norm = _normalizarTamanhoPositivo(novoTamanhoBytes);
    if (tamanhoBytes == norm) return this;
    return _CardCroquiMapa(
      _mapa,
      salvoOffline: salvoOffline,
      tamanhoBytes: norm,
      tamanhoBytesExplicito: true,
    );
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
