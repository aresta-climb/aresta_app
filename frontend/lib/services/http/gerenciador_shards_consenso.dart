// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import '../../aresta_api/proto/generated/croqui.pb.dart';
import '../../aresta_api/proto/generated/dinamico.pb.dart';
import '../../utils/gerador_uid.dart';
import '../clima/decodificador_consenso_climatico.dart';
import '../firebase/app_logger.dart';
import 'armazem_artefato_sha256.dart';
import 'sync_armazenamento.dart';

/// Gerenciador de ciclo de vida, cache em 4 camadas, deduplicação de downloads,
/// travas por `shard_id` e salva-vidas offline dos shards de consenso climático ONNX (PMA-0068).
class GerenciadorShardsConsenso {
  static final RegExp _regexNomeArquivoShard = RegExp(r'^s(\d+)\.binarypb$');

  final Uri uriBase;
  final ArmazemArtefatoSha256 armazemArtefato;
  final SyncStorage storage;
  final Uri Function(Uri uriBase, String caminhoRelativo) resolverUriSegura;
  final Future<Set<String>> Function() listarPicosBaixadosOficiais;
  final FutureOr<String?> Function(String picoId)? resolverCroquiUidPorPicoId;
  final int limiteCacheShardsPorHash;

  final Map<int, Future<void>> _travasPorShard = {};
  final Map<int, ({String checksum, Map<String, ConsensoClimaPico> picosPorUid})>
  _cacheShardRam = {};
  final Map<String, ({int shardId, Map<String, ConsensoClimaPico> picosPorUid})>
  _cacheShardsPorHash = {};
  final Map<String, String> _croquiUidCachePorPicoId = {};

  GerenciadorShardsConsenso({
    required this.uriBase,
    required this.armazemArtefato,
    required this.storage,
    required this.resolverUriSegura,
    required this.listarPicosBaixadosOficiais,
    this.resolverCroquiUidPorPicoId,
    this.limiteCacheShardsPorHash = 8,
  });

  /// Quantidade atual de versões decodificadas retidas no cache limitado por SHA-256.
  int get tamanhoCacheShardsPorHash => _cacheShardsPorHash.length;

  /// Memoriza o vínculo oficial `picoId -> croquiUid` quando fornecido em `downloadCrag`.
  void memorizarCroquiUid(String picoId, String? croquiUid) {
    if (croquiUid != null && validarUid(croquiUid)) {
      _croquiUidCachePorPicoId[picoId] = croquiUid;
    }
  }

  /// Remove o cache local `picoId -> croquiUid` ao excluir o pico oficial.
  void esquecerCroquiUid(String picoId) {
    _croquiUidCachePorPicoId.remove(picoId);
  }

  /// Serializa operações concorrentes sobre o mesmo [shardId].
  Future<T> executarSerializadoPorShard<T>(
    int shardId,
    Future<T> Function() operacao,
  ) async {
    final anterior = _travasPorShard[shardId];
    final atual = Completer<void>();
    _travasPorShard[shardId] = atual.future;
    if (anterior != null) {
      await anterior;
    }
    try {
      return await operacao();
    } finally {
      if (identical(_travasPorShard[shardId], atual.future)) {
        _travasPorShard.remove(shardId);
      }
      atual.complete();
    }
  }

  /// Constrói a especificação de armazenamento compartilhado para um [MetadadoShardConsenso].
  EspecificacaoArtefatoSha256 criarSpecShardConsenso({
    required MetadadoShardConsenso shard,
    required Directory dirDocs,
    required Directory dirTemp,
  }) {
    final info = DecodificadorConsensoClimatico.extrairMetadadoShardSeguro(
      shard,
    );
    return EspecificacaoArtefatoSha256(
      picoId: 'shard_${info.shardId}',
      nomeArquivo: info.nomeArquivo,
      urlRemota: resolverUriSegura(uriBase, shard.caminhoRelativoVersionado),
      checksumSha256: info.checksumSha256,
      diretorioOffline: '${dirDocs.path}/dinamico/shards',
      diretorioCacheVolatil: '${dirTemp.path}/temp_cache/dinamico/shards',
      tratarErrosComoExperimental: false,
    );
  }

  /// Sincroniza em lote deduplicado os shards necessários para [picosOficiais].
  ///
  /// Só expurga shards órfãos pós-rebalanceamento quando todos os UIDs oficiais foram
  /// resolvidos e o lote terminou sem falhas (`falhas.isEmpty`), preservando leitura
  /// offline de shards antigos em caso de queda de rede no meio do rebalanceamento.
  Future<ResultadoLoteOffline> sincronizarShardsPicosOficiais({
    required Set<String> picosOficiais,
    required Directory dirDocs,
    required Directory dirTemp,
    required IndiceDinamico? indiceAtual,
    required Map<int, MetadadoShardConsenso> shardsConsensoPorId,
    required Map<String, ResumoConsensoPicoMapa> consensosPorUid,
    required bool curtoCircuitoConectividade,
  }) async {
    const loteVazio = ResultadoLoteOffline(
      atualizados: <String>[],
      jaAtualizados: <String>[],
      falhas: <String>[],
      teveDivergenciaIntegridade: false,
      teveFalhaConectividade: false,
    );

    final specsShards = <EspecificacaoArtefatoSha256>[];
    final caminhosVistos = <String>{};
    var todosUidsResolvidos = true;

    for (final picoId in picosOficiais) {
      final uid = await resolverCroquiUidOficial(picoId, dirDocs: dirDocs);
      if (uid == null) {
        todosUidsResolvidos = false;
        continue;
      }
      final resumoConsenso = consensosPorUid[uid];
      final shard = resumoConsenso != null
          ? shardsConsensoPorId[resumoConsenso.shardId]
          : null;
      if (shard != null && caminhosVistos.add(shard.caminhoRelativoVersionado)) {
        specsShards.add(
          criarSpecShardConsenso(
            shard: shard,
            dirDocs: dirDocs,
            dirTemp: dirTemp,
          ),
        );
      }
    }

    ResultadoLoteOffline loteShards;
    if (specsShards.isEmpty) {
      loteShards = loteVazio;
    } else if (curtoCircuitoConectividade) {
      loteShards = ResultadoLoteOffline(
        atualizados: const <String>[],
        jaAtualizados: const <String>[],
        falhas: specsShards
            .map((s) => '${s.picoId}/${s.nomeArquivo}')
            .toList(growable: false),
        teveDivergenciaIntegridade: false,
        teveFalhaConectividade: true,
      );
    } else {
      loteShards = await armazemArtefato.sincronizarLoteOffline(
        specsShards,
        confirmarPosseAntesDoCommit: (spec) => existePicoOficialParaShard(
          _extrairShardIdDeChave(spec.picoId),
          consensosPorUid,
          dirDocs: dirDocs,
        ),
        envolverItem: (spec, executar) => executarSerializadoPorShard(
          _extrairShardIdDeChave(spec.picoId),
          executar,
        ),
      );
    }

    if (loteShards.atualizados.isNotEmpty) {
      invalidarCacheRamObsoleto(shardsConsensoPorId);
    }

    if (indiceAtual != null &&
        shardsConsensoPorId.isNotEmpty &&
        todosUidsResolvidos &&
        loteShards.falhas.isEmpty) {
      await purgarShardsOrfaosOffline(
        dirDocs: dirDocs,
        indiceAtual: indiceAtual,
        consensosPorUid: consensosPorUid,
      );
    }

    return loteShards;
  }

  /// Garante em disco offline o shard de consenso correspondente a [picoId].
  Future<bool> garantirShardOfflinePico({
    required String picoId,
    String? croquiUid,
    required Directory dirDocs,
    required Directory dirTemp,
    required Map<int, MetadadoShardConsenso> shardsConsensoPorId,
    required Map<String, ResumoConsensoPicoMapa> consensosPorUid,
  }) async {
    memorizarCroquiUid(picoId, croquiUid);
    final uidEfetivo = await resolverCroquiUidOficial(picoId, dirDocs: dirDocs);
    final resumoConsenso =
        uidEfetivo != null ? consensosPorUid[uidEfetivo] : null;
    final shard = resumoConsenso != null
        ? shardsConsensoPorId[resumoConsenso.shardId]
        : null;
    if (shard == null) return true;

    final specShard = criarSpecShardConsenso(
      shard: shard,
      dirDocs: dirDocs,
      dirTemp: dirTemp,
    );
    final resShard = await executarSerializadoPorShard(
      shard.shardId,
      () => armazemArtefato.garantirOffline(
        specShard,
        confirmarPosseAntesDoCommit: () => existePicoOficialParaShard(
          shard.shardId,
          consensosPorUid,
          dirDocs: dirDocs,
        ),
      ),
    );
    return resShard.sucesso;
  }

  /// Lê e decodifica `ConsensoClimaPico` de [croquiUid] em 4 camadas com salva-vidas final
  /// sobre `<docs>/dinamico/shards/s*.binarypb` para boot sem índice ou rebalanceamento interrompido.
  Future<ConsensoClimaPico?> obterConsensoPico({
    required String croquiUid,
    required Directory dirDocs,
    required Directory dirTemp,
    required IndiceDinamico? indiceAtual,
    required Map<int, MetadadoShardConsenso> shardsConsensoPorId,
    required Map<String, ResumoConsensoPicoMapa> consensosPorUid,
  }) async {
    final resumo = consensosPorUid[croquiUid];
    if (indiceAtual != null && resumo == null) {
      return null;
    }

    final hashesComFalha = <String>{};
    final metadado =
        resumo != null ? shardsConsensoPorId[resumo.shardId] : null;
    if (metadado != null) {
      final info = DecodificadorConsensoClimatico.extrairMetadadoShardSeguro(
        metadado,
      );
      final emRam = _cacheShardRam[info.shardId];
      if (emRam != null && emRam.checksum == info.checksumSha256) {
        return emRam.picosPorUid[croquiUid];
      }

      ShardConsensoClima? decodificadoNaValidacao;
      final spec = criarSpecShardConsenso(
        shard: metadado,
        dirDocs: dirDocs,
        dirTemp: dirTemp,
      );
      final leitura = await armazemArtefato.obterComCacheOnline(
        spec,
        validarBytes: (bytes) async {
          final decodificado = await DecodificadorConsensoClimatico
              .decodificarShardEmSegundoPlano(bytes);
          if (decodificado.shardId != info.shardId) {
            throw FormatException(
              'ShardConsensoClima diverge do shard esperado (${info.shardId}): recebido ${decodificado.shardId}.',
            );
          }
          decodificadoNaValidacao = decodificado;
        },
      );

      if (leitura != null) {
        final mapaPicos = await _decodificarEIndexarShard(
          bytes: leitura.bytes,
          checksumEfetivo: leitura.checksumEfetivo,
          shardIdEsperado: info.shardId,
          preDecodificado: decodificadoNaValidacao,
        );
        if (mapaPicos == null) {
          hashesComFalha.add(leitura.checksumEfetivo);
        } else {
          if (leitura.checksumEfetivo == info.checksumSha256) {
            _cacheShardRam[info.shardId] = (
              checksum: leitura.checksumEfetivo,
              picosPorUid: mapaPicos,
            );
          }
          final encontrado = mapaPicos[croquiUid];
          if (encontrado != null) return encontrado;
        }
      }
    }

    return _buscarConsensoEmShardsOfflineLocais(
      croquiUid: croquiUid,
      dirDocs: dirDocs,
      hashesIgnorar: hashesComFalha,
    );
  }

  /// Remove entradas obsoletas de [_cacheShardRam] e [_cacheShardsPorHash] cujos checksums mudaram.
  void invalidarCacheRamObsoleto(
    Map<int, MetadadoShardConsenso> shardsConsensoPorId,
  ) {
    final hashesAtivos = <String>{};
    for (final metadado in shardsConsensoPorId.values) {
      hashesAtivos.add(
        DecodificadorConsensoClimatico.extrairMetadadoShardSeguro(
          metadado,
        ).checksumSha256,
      );
    }
    _cacheShardRam.removeWhere((shardId, entrada) {
      final metadado = shardsConsensoPorId[shardId];
      if (metadado == null) return true;
      final info = DecodificadorConsensoClimatico.extrairMetadadoShardSeguro(
        metadado,
      );
      return info.checksumSha256 != entrada.checksum;
    });
    _cacheShardsPorHash.removeWhere((hash, _) => !hashesAtivos.contains(hash));
  }

  /// Resolve o `croquiUid` oficial de [picoId] via callback, cache em memória ou
  /// fallback assíncrono em [Isolate.run] lendo `Croqui.uid` em `<docs>/downloads/<picoId>/`.
  Future<String?> resolverCroquiUidOficial(
    String picoId, {
    required Directory dirDocs,
  }) async {
    final viaCallback = await resolverCroquiUidPorPicoId?.call(picoId);
    if (viaCallback != null && validarUid(viaCallback)) {
      _croquiUidCachePorPicoId[picoId] = viaCallback;
      return viaCallback;
    }
    final emCache = _croquiUidCachePorPicoId[picoId];
    if (emCache != null) return emCache;

    final arquivoCompilado = File(
      '${dirDocs.path}/downloads/$picoId/compilado.binarypb',
    );
    final arquivoLegado = File(
      '${dirDocs.path}/downloads/$picoId/$picoId.binarypb',
    );
    final alvo = await arquivoCompilado.exists()
        ? arquivoCompilado
        : (await arquivoLegado.exists() ? arquivoLegado : null);
    if (alvo == null) return null;

    try {
      final bytes = Uint8List.fromList(await alvo.readAsBytes());
      final uidDisco = await Isolate.run(() => Croqui.fromBuffer(bytes).uid);
      if (validarUid(uidDisco)) {
        _croquiUidCachePorPicoId[picoId] = uidDisco;
        return uidDisco;
      }
    } catch (e) {
      AppLogger.instance.logAviso(
        '[GerenciadorShardsConsenso] Não foi possível extrair croqui_uid local de $picoId: $e',
        origem: 'sync_dinamico',
        acao: 'croqui_uid_local_indisponivel',
      );
    }
    return null;
  }

  /// Verifica se existe ao menos um pico oficial baixado cujo consenso aponta para [shardId].
  Future<bool> existePicoOficialParaShard(
    int shardId,
    Map<String, ResumoConsensoPicoMapa> consensosPorUid, {
    required Directory dirDocs,
  }) async {
    final picos = await listarPicosBaixadosOficiais();
    for (final picoId in picos) {
      final uid = await resolverCroquiUidOficial(picoId, dirDocs: dirDocs);
      if (uid != null && consensosPorUid[uid]?.shardId == shardId) {
        return true;
      }
    }
    return false;
  }

  /// Remove de `<docs>/dinamico/shards/` apenas os shards que não pertencem a nenhum pico
  /// oficial restante, preservando shards compartilhados por picos irmãos sob trava por `shardId`.
  Future<void> purgarShardsOrfaosOffline({
    required Directory dirDocs,
    required IndiceDinamico? indiceAtual,
    required Map<String, ResumoConsensoPicoMapa> consensosPorUid,
  }) async {
    final dirShards = Directory('${dirDocs.path}/dinamico/shards');
    if (!await dirShards.exists()) return;

    final picosRestantes = await listarPicosBaixadosOficiais();
    final shardsEmUso = <int>{};
    if (picosRestantes.isNotEmpty) {
      if (indiceAtual == null || consensosPorUid.isEmpty) return;
      for (final picoId in picosRestantes) {
        final uid = await resolverCroquiUidOficial(picoId, dirDocs: dirDocs);
        if (uid == null) return;
        final resumo = consensosPorUid[uid];
        if (resumo != null) shardsEmUso.add(resumo.shardId);
      }
    }

    final candidatos = <({int shardId, String caminho})>[];
    await for (final entity in dirShards.list()) {
      if (entity is! File) continue;
      final nome = entity.path.replaceAll(r'\', '/').split('/').last;
      final match = _regexNomeArquivoShard.firstMatch(nome);
      if (match == null) continue;
      final shardId = int.parse(match.group(1)!);
      if (!shardsEmUso.contains(shardId)) {
        candidatos.add((shardId: shardId, caminho: entity.path));
      }
    }

    for (final item in candidatos) {
      await executarSerializadoPorShard(item.shardId, () async {
        final restantesAgora = await listarPicosBaixadosOficiais();
        if (restantesAgora.isNotEmpty &&
            await existePicoOficialParaShard(
              item.shardId,
              consensosPorUid,
              dirDocs: dirDocs,
            )) {
          return;
        }
        await storage.deleteFile(item.caminho);
        _cacheShardRam.remove(item.shardId);
        _cacheShardsPorHash.removeWhere((_, v) => v.shardId == item.shardId);
      });
    }
  }

  Future<Map<String, ConsensoClimaPico>?> _decodificarEIndexarShard({
    required Uint8List bytes,
    required String checksumEfetivo,
    int? shardIdEsperado,
    ShardConsensoClima? preDecodificado,
  }) async {
    final emCacheHash = _cacheShardsPorHash[checksumEfetivo];
    if (emCacheHash != null &&
        (shardIdEsperado == null || emCacheHash.shardId == shardIdEsperado)) {
      return emCacheHash.picosPorUid;
    }
    try {
      final shard =
          preDecodificado ??
          await DecodificadorConsensoClimatico.decodificarShardEmSegundoPlano(
            bytes,
          );
      if (shardIdEsperado != null && shard.shardId != shardIdEsperado) {
        throw FormatException(
          'ShardConsensoClima local diverge do shard $shardIdEsperado: recebido ${shard.shardId}.',
        );
      }
      final mapa = Map<String, ConsensoClimaPico>.unmodifiable({
        for (final pico in shard.picos) pico.croquiUid: pico,
      });
      if (!_cacheShardsPorHash.containsKey(checksumEfetivo) &&
          _cacheShardsPorHash.length >= limiteCacheShardsPorHash) {
        _cacheShardsPorHash.remove(_cacheShardsPorHash.keys.first);
      }
      _cacheShardsPorHash[checksumEfetivo] = (
        shardId: shard.shardId,
        picosPorUid: mapa,
      );
      return mapa;
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        '[GerenciadorShardsConsenso] Falha ao decodificar shard de consenso local (shard=$shardIdEsperado)',
        error: e,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  Future<ConsensoClimaPico?> _buscarConsensoEmShardsOfflineLocais({
    required String croquiUid,
    required Directory dirDocs,
    required Set<String> hashesIgnorar,
  }) async {
    final dirShards = Directory('${dirDocs.path}/dinamico/shards');
    if (!await dirShards.exists()) return null;

    ConsensoClimaPico? maisRecente;
    DateTime? timestampMaisRecente;

    await for (final entity in dirShards.list()) {
      if (entity is! File) continue;
      final nome = entity.path.replaceAll(r'\', '/').split('/').last;
      if (!_regexNomeArquivoShard.hasMatch(nome)) continue;
      final bytes = await entity.readAsBytes();
      final hash = await ArmazemArtefatoSha256.calcularSha256Seguro(bytes);
      if (hashesIgnorar.contains(hash)) continue;
      final mapa = await _decodificarEIndexarShard(
        bytes: bytes,
        checksumEfetivo: hash,
      );
      final candidato = mapa?[croquiUid];
      if (candidato == null) continue;
      final ts = DateTime.parse(candidato.geradoEm).toUtc();
      if (timestampMaisRecente == null || ts.isAfter(timestampMaisRecente)) {
        maisRecente = candidato;
        timestampMaisRecente = ts;
      }
    }
    return maisRecente;
  }

  static int _extrairShardIdDeChave(String chaveSpec) =>
      int.parse(chaveSpec.substring('shard_'.length));
}
