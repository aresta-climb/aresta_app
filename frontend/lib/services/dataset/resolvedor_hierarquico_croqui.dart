// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../../aresta_api/proto/generated/croqui.pb.dart';
import '../../aresta_api/proto/generated/indice.pb.dart';
import '../../utils/construtor_caminho_trajeto.dart';
import '../editor_croqui.dart';
import '../firebase/app_logger.dart';
import '../http/servico_croqui_online.dart';
import '../http/sync_service.dart';
import 'armazenamento/gerenciador_arquivos_locais.dart';
import 'modelos/conjunto_dados_croqui.dart';
import 'normalizador_croqui.dart';
import 'sessao_online/gerenciador_sessao_online.dart';

/// Índice O(1) de hashes SHA-256 de mídias e thumbnails por `picoId` e caminho relativo.
class IndexadorSha256MidiaCroqui {
  final Map<String, Map<String, String>> _tabelaSha256PorPico = {};

  void limpar() => _tabelaSha256PorPico.clear();

  /// Pré-indexa os hashes SHA-256 das thumbnails globais anunciadas em [indice].
  void indexarThumbnailsDoIndice(Indice indice) {
    for (final resumo in indice.croquis) {
      if (resumo.hasChecksumSha256Thumbnail() &&
          resumo.checksumSha256Thumbnail.isNotEmpty) {
        final mapaPico = _tabelaSha256PorPico.putIfAbsent(resumo.id, () => {});
        final thumbHash = resumo.checksumSha256Thumbnail;
        mapaPico['thumbnails/${resumo.id}.webp'] = thumbHash;
        mapaPico['${resumo.id}.webp'] = thumbHash;
      }
    }
  }

  /// Indexa todos os arquivos externos de um [croqui] em suas variantes canônicas de caminho.
  void indexarMidiasDoCroqui(String picoId, Croqui croqui) {
    if (picoId.isEmpty) return;
    final mapaPico = _tabelaSha256PorPico.putIfAbsent(picoId, () => {});
    for (final ext in croqui.arquivosExternos) {
      if (ext.hasChecksumSha256() && ext.checksumSha256.isNotEmpty) {
        var limpo = ext.caminho.trim().replaceAll(r'\', '/');
        while (limpo.startsWith('./')) {
          limpo = limpo.substring(2);
        }
        while (limpo.startsWith('/')) {
          limpo = limpo.substring(1);
        }
        mapaPico[limpo] = ext.checksumSha256;
        mapaPico[ext.caminho] = ext.checksumSha256;
        mapaPico['./$limpo'] = ext.checksumSha256;
        mapaPico['/$limpo'] = ext.checksumSha256;
        final barraInvertida = limpo.replaceAll('/', r'\');
        mapaPico[barraInvertida] = ext.checksumSha256;
        mapaPico[r'.\' + barraInvertida] = ext.checksumSha256;

        final nomeArquivo = limpo.split('/').last;
        if (nomeArquivo.isNotEmpty) {
          mapaPico[nomeArquivo] = ext.checksumSha256;
        }
      }
    }
  }

  static String? _buscarEmMapaMidia(
    Map<String, String>? mapa,
    String caminhoLimpo,
  ) {
    if (mapa == null) return null;
    if (mapa.containsKey(caminhoLimpo)) return mapa[caminhoLimpo];
    final nomeArquivo = caminhoLimpo.split('/').last;
    return nomeArquivo.isNotEmpty ? mapa[nomeArquivo] : null;
  }

  /// Consulta em O(1) o hash SHA-256 de [caminho] para [picoId], com fallback para índice, sessão online e dataset.
  String? obterSha256DaMidia({
    required String picoId,
    required String caminho,
    required Indice? indiceAtual,
    required GerenciadorSessaoOnline gerenciadorSessaoOnline,
    required ConjuntoDadosCroqui? datasetAtivo,
  }) {
    if (picoId.isEmpty || caminho.isEmpty) return null;

    var caminhoLimpo = caminho.trim().replaceAll(r'\', '/');
    while (caminhoLimpo.startsWith('./')) {
      caminhoLimpo = caminhoLimpo.substring(2);
    }
    while (caminhoLimpo.startsWith('/')) {
      caminhoLimpo = caminhoLimpo.substring(1);
    }

    final hashPreIndexado = _buscarEmMapaMidia(
      _tabelaSha256PorPico[picoId],
      caminhoLimpo,
    );
    if (hashPreIndexado != null) {
      return hashPreIndexado;
    }

    if (indiceAtual != null) {
      for (final r in indiceAtual.croquis) {
        if (r.id == picoId &&
            r.hasChecksumSha256Thumbnail() &&
            r.checksumSha256Thumbnail.isNotEmpty) {
          final thumbHash = r.checksumSha256Thumbnail;
          final mapa = _tabelaSha256PorPico.putIfAbsent(picoId, () => {});
          mapa['thumbnails/$picoId.webp'] = thumbHash;
          mapa['$picoId.webp'] = thumbHash;

          if (caminhoLimpo.startsWith('thumbnails/') ||
              caminhoLimpo.contains('/thumbnails/') ||
              caminhoLimpo == '$picoId.webp' ||
              caminhoLimpo.endsWith('/$picoId.webp')) {
            return thumbHash;
          }
        }
      }
    }

    final croquiOnline = gerenciadorSessaoOnline.obterCroquiOnline(picoId);
    if (croquiOnline != null) {
      indexarMidiasDoCroqui(picoId, croquiOnline);
      final hashOnline = _buscarEmMapaMidia(
        _tabelaSha256PorPico[picoId],
        caminhoLimpo,
      );
      if (hashOnline != null) return hashOnline;
    }

    final picosBaixados = datasetAtivo?.picosBaixados;
    if (picosBaixados != null) {
      for (final picoData in picosBaixados) {
        if (picoData.id == picoId && picoData.croqui != null) {
          indexarMidiasDoCroqui(picoId, picoData.croqui!);
          return _buscarEmMapaMidia(_tabelaSha256PorPico[picoId], caminhoLimpo);
        }
      }
    }

    return null;
  }
}

/// Resolvedor de [Croqui] em 4 camadas (`memoria` -> `offline` -> `temp_cache` -> `cdn_online`).
class ResolvedorHierarquicoCroqui {
  final Map<String, String> _ultimaOrigemResolucaoPorPico = {};
  final Map<String, String> _croquiUidOficialPorPicoId = {};

  String? obterUltimaOrigemResolucao(String id) =>
      _ultimaOrigemResolucaoPorPico[id];

  /// Registra o mapeamento `picoId -> croquiUid` do catálogo oficial (ignorado no Modo Experimental).
  void registrarUidsOficiaisDoIndice(Indice indice) {
    for (final resumo in indice.croquis) {
      if (resumo.id.isNotEmpty && resumo.croquiUid.isNotEmpty) {
        _croquiUidOficialPorPicoId[resumo.id] = resumo.croquiUid;
      }
    }
  }

  /// Registra o `croquiUid` oficial de um [Croqui] carregado ou recém-baixado.
  void registrarUidOficialCroqui(String picoId, Croqui croqui) {
    if (picoId.isNotEmpty && croqui.uid.isNotEmpty) {
      _croquiUidOficialPorPicoId[picoId] = croqui.uid;
    }
  }

  /// Consulta em O(1) o `croquiUid` do catálogo oficial associado a [picoId].
  String? obterCroquiUidOficialPorPicoId(String picoId) =>
      _croquiUidOficialPorPicoId[picoId];

  /// Localiza o caminho relativo e o checksum SHA-256 de [id] no índice ou metadados disponíveis.
  static (String?, String?) obterCaminhoEChecksumDoIndice({
    required String id,
    required Indice? indiceAtual,
    required ConjuntoDadosCroqui? datasetAtivo,
  }) {
    String? caminhoRelativo;
    String? checksum;

    if (indiceAtual != null) {
      for (final r in indiceAtual.croquis) {
        if (r.id == id) {
          caminhoRelativo = r.caminhoRelativo;
          checksum = r.checksumSha256Croqui;
          break;
        }
      }
    }

    if (caminhoRelativo == null || caminhoRelativo.isEmpty) {
      final meta = datasetAtivo?.metadadosDisponiveis
          .where((m) => m.id == id)
          .firstOrNull;
      if (meta != null) {
        caminhoRelativo = meta.caminhoRelativo;
        checksum = meta.checksumSha256Croqui.isNotEmpty
            ? meta.checksumSha256Croqui
            : checksum;
      }
    }

    return (caminhoRelativo, checksum);
  }

  /// Recupera o [Croqui] completo de [id] respeitando a hierarquia estrita de 4 camadas.
  Future<Croqui?> obterCroqui({
    required String id,
    required bool indiceJaSincronizado,
    required Object proprietarioRepo,
    required EditorDeCroqui editorDeCroqui,
    required GerenciadorSessaoOnline gerenciadorSessaoOnline,
    required GerenciadorArquivosLocais gerenciadorArquivosLocais,
    required ServicoCroquiOnline servicoCroquiOnline,
    required IndexadorSha256MidiaCroqui indexadorMidias,
    required Indice? Function() obterIndiceAtual,
    required ConjuntoDadosCroqui? Function() obterDatasetAtivo,
    required void Function(String id, Croqui croqui)
    aoVincularCroquiBaixadoEmMemoria,
  }) async {
    final emMemoria = gerenciadorSessaoOnline.obterCroquiOnline(id);
    if (emMemoria != null) {
      _ultimaOrigemResolucaoPorPico[id] = 'memoria';
      indexadorMidias.indexarMidiasDoCroqui(id, emMemoria);
      return emMemoria;
    }

    final baixadoEmMemoria = obterDatasetAtivo()?.picosBaixados
        .where((p) => p.id == id && p.croqui != null)
        .firstOrNull
        ?.croqui;
    if (baixadoEmMemoria != null) {
      _ultimaOrigemResolucaoPorPico[id] = 'offline';
      indexadorMidias.indexarMidiasDoCroqui(id, baixadoEmMemoria);
      return baixadoEmMemoria;
    }

    final directory = await getApplicationDocumentsDirectory();
    final downloadsPath = editorDeCroqui.downloadsPath(directory.path);

    final localCroqui = await gerenciadorArquivosLocais.carregarCroqui(
      downloadsPath,
      id,
    );
    if (localCroqui != null) {
      _ultimaOrigemResolucaoPorPico[id] = 'offline';
      indexadorMidias.indexarMidiasDoCroqui(id, localCroqui);
      aoVincularCroquiBaixadoEmMemoria(id, localCroqui);
      return localCroqui;
    }

    var (caminhoRelativo, checksum) = obterCaminhoEChecksumDoIndice(
      id: id,
      indiceAtual: obterIndiceAtual(),
      datasetAtivo: obterDatasetAtivo(),
    );

    if (checksum != null && checksum.isNotEmpty) {
      final caminhoCache = await servicoCroquiOnline.obterDiretorioCache();
      final arquivoCache = File(
        '$caminhoCache/$id/compilado.binarypb.$checksum',
      );
      if (await arquivoCache.exists()) {
        try {
          final bytes = await arquivoCache.readAsBytes();
          final croquiCache = NormalizadorCroqui.deBuffer(bytes);
          _ultimaOrigemResolucaoPorPico[id] = 'temp_cache';
          gerenciadorSessaoOnline.registrarCroquiOnline(
            id,
            croquiCache,
            checksumSha256: checksum,
          );
          indexadorMidias.indexarMidiasDoCroqui(id, croquiCache);
          return croquiCache;
        } catch (e, stackTrace) {
          AppLogger.instance.logError(
            '[DatasetRepo] Erro ao carregar croqui do cache volátil para $id',
            error: e,
            stackTrace: stackTrace,
          );
        }
      }
    }

    final syncAtivo = SyncService.instance;
    var jaSincronizado = indiceJaSincronizado;
    final podeSincronizarIndice =
        !jaSincronizado &&
        syncAtivo != null &&
        identical(syncAtivo.datasetRepository, proprietarioRepo);

    if ((caminhoRelativo == null || caminhoRelativo.isEmpty) &&
        obterIndiceAtual() != null &&
        podeSincronizarIndice) {
      await syncAtivo.syncIndex();
      if (syncAtivo.syncStatus.value == SyncStatus.offline) {
        return null;
      }
      jaSincronizado = true;
      (caminhoRelativo, checksum) = obterCaminhoEChecksumDoIndice(
        id: id,
        indiceAtual: obterIndiceAtual(),
        datasetAtivo: obterDatasetAtivo(),
      );
    }

    if (caminhoRelativo != null && caminhoRelativo.isNotEmpty) {
      final queryParam = (checksum != null && checksum.isNotEmpty)
          ? '?v=$checksum'
          : '';
      final baseUrl =
          SyncService.baseUrlOverride ?? editorDeCroqui.activeBaseUrl;
      final url = '$baseUrl/$caminhoRelativo$queryParam';
      final croquiRemoto = await servicoCroquiOnline.carregarCroquiRemoto(
        url,
        picoId: id,
        checksumSha256: checksum,
      );
      if (croquiRemoto != null) {
        if (!jaSincronizado && podeSincronizarIndice) {
          unawaited(syncAtivo.syncIndex());
        }
        _ultimaOrigemResolucaoPorPico[id] = 'cdn_online';
        gerenciadorSessaoOnline.registrarCroquiOnline(
          id,
          croquiRemoto,
          etag: gerenciadorSessaoOnline.obterEtag(id),
          checksumSha256:
              gerenciadorSessaoOnline.obterChecksum(id) ?? checksum,
        );
        indexadorMidias.indexarMidiasDoCroqui(id, croquiRemoto);
        return croquiRemoto;
      }
    }

    return null;
  }

  /// Remove sessões online cujos checksums divergiram após atualização de [novoIndice] (exceto [picoAbertoId]).
  static void invalidarSessoesOnlineObsoletas({
    required GerenciadorSessaoOnline gerenciadorSessaoOnline,
    Indice? oldIndice,
    Indice? novoIndice,
    List<String>? picosAtualizados,
    String? picoAbertoId,
  }) {
    ConstrutorCaminhoTrajeto.limparCache();
    final idsParaRemover = <String>{...?picosAtualizados};

    if (novoIndice != null) {
      final mapaNovosChecksums = {
        for (final r in novoIndice.croquis) r.id: r.checksumSha256Croqui,
      };

      for (final id in gerenciadorSessaoOnline.croquisEmMemoria.keys) {
        final novoChecksum = mapaNovosChecksums[id];
        if (novoChecksum == null) {
          idsParaRemover.add(id);
        } else {
          final checksumMemoria = gerenciadorSessaoOnline.obterChecksum(id);
          if (checksumMemoria != null && checksumMemoria.isNotEmpty) {
            if (checksumMemoria != novoChecksum) {
              idsParaRemover.add(id);
            }
          } else if (oldIndice != null) {
            final oldResumo = oldIndice.croquis
                .where((c) => c.id == id)
                .firstOrNull;
            if (oldResumo != null &&
                oldResumo.checksumSha256Croqui != novoChecksum) {
              idsParaRemover.add(id);
            }
          }
        }
      }
    }

    for (final id in idsParaRemover) {
      if (id != picoAbertoId) {
        gerenciadorSessaoOnline.removerSessao(id);
      }
    }
  }

  /// Resolve a data local da última atualização conhecida de [cragId] a partir do índice ou dataset ativo.
  static DateTime? obterDataAtualizacaoCroqui({
    required String cragId,
    required Indice? indiceAtual,
    required ConjuntoDadosCroqui? datasetAtivo,
  }) {
    final croquis = indiceAtual?.croquis;
    if (croquis != null) {
      for (final resumo in croquis) {
        if (resumo.id == cragId && resumo.hasTimestampUpdate()) {
          return resumo.timestampUpdate.toDateTime().toLocal();
        }
      }
    }

    if (datasetAtivo != null) {
      for (final p in [
        ...datasetAtivo.picosDisponiveis,
        ...datasetAtivo.picosBaixados,
      ]) {
        if (p.id == cragId && p.dataUpdate != null) {
          final dt = DateTime.tryParse(p.dataUpdate.toString());
          if (dt != null) return dt.toLocal();
        }
      }
    }
    return null;
  }
}
