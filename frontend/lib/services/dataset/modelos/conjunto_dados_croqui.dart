// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'package:fixnum/fixnum.dart';
import '../../../aresta_api/proto/generated/croqui.pb.dart';
import '../../../aresta_api/proto/generated/indice.pb.dart';
import 'metadados_indice.dart';
import 'resumo_pico.dart';


/// Representa o conjunto de dados atual do catálogo de croquis.
///
/// Fornece acesso direto e fortemente tipado aos metadados do índice ([MetadadosIndice])
/// e aos croquis salvos offline ([Croqui]), além de manter compatibilidade com
/// estruturas intermediárias [ResumoPico].
class ConjuntoDadosCroqui {
  /// Lista de metadados de croquis disponíveis no índice catalogado.
  final List<MetadadosIndice> metadadosDisponiveis;

  /// Lista de croquis completos salvos localmente para acesso offline.
  final List<Croqui> croquisBaixados;

  /// Lista de todos os picos catalogados disponíveis no índice (legado/interoperabilidade).
  final List<ResumoPico> picosDisponiveis;

  /// Lista dos picos salvos no armazenamento local para acesso offline (legado/interoperabilidade).
  final List<ResumoPico> picosBaixados;

  ConjuntoDadosCroqui({
    List<MetadadosIndice>? metadadosDisponiveis,
    List<Croqui>? croquisBaixados,
    dynamic picosDisponiveis,
    dynamic picosBaixados,
    dynamic availablePicos,
    dynamic downloadedPicos,
  })  : metadadosDisponiveis = _resolverMetadadosDisponiveis(
          metadadosDisponiveis: metadadosDisponiveis,
          picosDisponiveis: picosDisponiveis ?? availablePicos,
        ),
        croquisBaixados = croquisBaixados ??
            _extrairCroquis(picosBaixados ?? downloadedPicos),
        picosDisponiveis = _resolverPicosDisponiveis(
          picosDisponiveis: picosDisponiveis ?? availablePicos,
          metadadosDisponiveis: metadadosDisponiveis,
        ),
        picosBaixados = _resolverPicosBaixados(
          picosBaixados: picosBaixados ?? downloadedPicos,
          croquisBaixados: croquisBaixados,
        );

  /// Construtor constante para conjuntos já estruturados.
  const ConjuntoDadosCroqui.puro({
    this.metadadosDisponiveis = const [],
    this.croquisBaixados = const [],
    this.picosDisponiveis = const [],
    this.picosBaixados = const [],
  });

  static List<Croqui> _extrairCroquis(dynamic lista) {
    if (lista is! Iterable) return const [];
    final resultado = <Croqui>[];
    for (final item in lista) {
      if (item is Croqui) {
        resultado.add(item);
      } else if (item is ResumoPico && item.croqui != null) {
        resultado.add(item.croqui!);
      }
    }
    return resultado;
  }

  static List<MetadadosIndice> _resolverMetadadosDisponiveis({
    List<MetadadosIndice>? metadadosDisponiveis,
    dynamic picosDisponiveis,
  }) {
    if (metadadosDisponiveis != null) {
      return metadadosDisponiveis;
    }
    if (picosDisponiveis is Iterable) {
      final resultado = <MetadadosIndice>[];
      for (final item in picosDisponiveis) {
        if (item is MetadadosIndice) {
          resultado.add(item);
        } else if (item is ResumoPico) {
          final bytes = item.tamanhoBytes ?? item.estatisticas?.tamanhoDownloadBytes;
          final temBytes = bytes != null && bytes > 0;
          resultado.add(MetadadosIndice(
            id: item.id,
            nome: item.nome,
            caminhoRelativo: item.url,
            checksumSha256Croqui: item.checksum,
            localizacao: item.latitude != null && item.longitude != null
                ? Coordenada(
                    latitude: (item.latitude! * 10000000).round(),
                    longitude: (item.longitude! * 10000000).round(),
                  )
                : null,
            precomputados: (item.estatisticas != null || temBytes)
                ? PrecomputadosResumoCroqui(
                    totalSetores: item.estatisticas?.totalSetores ?? 0,
                    totalEscaladas: item.estatisticas?.totalVias ?? 0,
                    totalBoulders: item.estatisticas?.totalBoulders ?? 0,
                    totalEsportivas: item.estatisticas?.totalEsportivas ?? 0,
                    totalMoveis: item.estatisticas?.totalMoveis ?? 0,
                    totalMultiplasEnfiadas:
                        item.estatisticas?.totalMultiplasEnfiadas ?? 0,
                    totalHighlines: item.estatisticas?.totalHighlines ?? 0,
                    tamanhoDownloadBytes: temBytes ? Int64(bytes) : null,
                  )
                : null,
          ));
        } else if (item is Map) {
          final mapa = Map<String, dynamic>.from(item);
          final num? lat = mapa['latitude'] as num?;
          final num? lon = mapa['longitude'] as num?;
          final stats = mapa['estatisticas'] as Map?;
          final bytesMapa = (mapa['tamanhoBytes'] as num?)?.toInt() ??
              (stats?['tamanhoDownloadBytes'] as num?)?.toInt();
          final temBytesMapa = bytesMapa != null && bytesMapa > 0;
          resultado.add(MetadadosIndice(
            id: mapa['id']?.toString() ?? '',
            nome: mapa['nome']?.toString() ?? '',
            caminhoRelativo: mapa['url']?.toString() ?? '',
            checksumSha256Croqui: mapa['checksum']?.toString() ?? '',
            localizacao: lat != null && lon != null
                ? Coordenada(
                    latitude: (lat.toDouble() * 10000000).round(),
                    longitude: (lon.toDouble() * 10000000).round(),
                  )
                : null,
            precomputados: (stats != null || temBytesMapa)
                ? PrecomputadosResumoCroqui(
                    totalSetores: (stats?['totalSetores'] as num?)?.toInt() ?? 0,
                    totalEscaladas: (stats?['totalVias'] as num?)?.toInt() ?? 0,
                    totalBoulders: (stats?['totalBoulders'] as num?)?.toInt() ?? 0,
                    totalEsportivas:
                        (stats?['totalEsportivas'] as num?)?.toInt() ?? 0,
                    totalMoveis: (stats?['totalMoveis'] as num?)?.toInt() ?? 0,
                    totalMultiplasEnfiadas:
                        (stats?['totalMultiplasEnfiadas'] as num?)?.toInt() ?? 0,
                    totalHighlines:
                        (stats?['totalHighlines'] as num?)?.toInt() ?? 0,
                    tamanhoDownloadBytes:
                        temBytesMapa ? Int64(bytesMapa) : null,
                  )
                : null,
          ));
        }
      }
      return resultado;
    }
    return const [];
  }

  static List<ResumoPico> _resolverPicosDisponiveis({
    dynamic picosDisponiveis,
    List<MetadadosIndice>? metadadosDisponiveis,
  }) {
    if (picosDisponiveis != null) {
      return _normalizarLista(picosDisponiveis);
    }
    if (metadadosDisponiveis != null && metadadosDisponiveis.isNotEmpty) {
      return metadadosDisponiveis.map((m) => m.paraResumoPico()).toList();
    }
    return const [];
  }

  static List<ResumoPico> _resolverPicosBaixados({
    dynamic picosBaixados,
    List<Croqui>? croquisBaixados,
  }) {
    if (picosBaixados != null) {
      return _normalizarLista(picosBaixados);
    }
    if (croquisBaixados != null && croquisBaixados.isNotEmpty) {
      return croquisBaixados.map((c) => c.paraResumoPico()).toList();
    }
    return const [];
  }

  /// Converte elementos da lista para [ResumoPico] de forma simples e segura.
  static List<ResumoPico> _normalizarLista(dynamic lista) {
    if (lista is! Iterable) return const [];

    final resultado = <ResumoPico>[];
    for (final item in lista) {
      if (item is ResumoPico) {
        resultado.add(item);
      } else if (item is Croqui) {
        resultado.add(item.paraResumoPico());
      } else if (item is MetadadosIndice) {
        resultado.add(item.paraResumoPico());
      } else if (item is Map) {
        resultado.add(ResumoPico.deMapa(Map<String, dynamic>.from(item)));
      }
    }
    return resultado;
  }

  /// Apelido para manter compatibilidade com implementações legadas.
  List<ResumoPico> get availablePicos => picosDisponiveis;

  /// Apelido para manter compatibilidade com implementações legadas.
  List<ResumoPico> get downloadedPicos => picosBaixados;

  /// Cria uma cópia com campos atualizados opcionalmente.
  ConjuntoDadosCroqui copyWith({
    List<MetadadosIndice>? metadadosDisponiveis,
    List<Croqui>? croquisBaixados,
    List<ResumoPico>? picosDisponiveis,
    List<ResumoPico>? picosBaixados,
  }) {
    return ConjuntoDadosCroqui(
      metadadosDisponiveis: metadadosDisponiveis ?? this.metadadosDisponiveis,
      croquisBaixados: croquisBaixados ?? this.croquisBaixados,
      picosDisponiveis: picosDisponiveis ?? this.picosDisponiveis,
      picosBaixados: picosBaixados ?? this.picosBaixados,
    );
  }

  /// Indica se o conjunto de dados está completamente vazio.
  bool get isEmpty =>
      metadadosDisponiveis.isEmpty &&
      croquisBaixados.isEmpty &&
      picosDisponiveis.isEmpty &&
      picosBaixados.isEmpty;

  /// Indica se o conjunto de dados possui ao menos um elemento disponível ou baixado.
  bool get isNotEmpty => !isEmpty;

  /// Retorna uma instância vazia inicial do conjunto de dados.
  factory ConjuntoDadosCroqui.vazio() {
    return const ConjuntoDadosCroqui.puro();
  }
}

/// Typedef para compatibilidade com o nome antigo `TopoDataset`.
typedef TopoDataset = ConjuntoDadosCroqui;
