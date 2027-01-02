// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import '../../aresta_api/openapi/generated/dart/clima_dinamico.dart';
import '../../aresta_api/proto/generated/dinamico.pb.dart';
import '../clima/decodificador_indice_dinamico.dart';
import '../firebase/app_logger.dart';
import 'armazem_artefato_sha256.dart';
import 'gerenciador_shards_consenso.dart';
import 'sync_armazenamento.dart';

/// Gerenciador de armazenamento em 4 camadas (`RAM -> offline -> temp_cache -> CDN`),
/// exclusão mútua por `picoId`, delegação de shards de consenso compartilhados e
/// expurgo seguro de artefatos órfãos para `SyncDinamicoService`.
class GerenciadorArtefatosDinamicosPico {
  /// Tipos de artefatos dinâmicos por pico consumidos por esta versão do aplicativo.
  static const Set<TipoArtefatoDinamico_Enum> tiposSuportados =
      <TipoArtefatoDinamico_Enum>{TipoArtefatoDinamico_Enum.COMUNIDADE};

  static final Map<TipoArtefatoDinamico_Enum, String>
  _nomeArquivoFallbackPorTipo = <TipoArtefatoDinamico_Enum, String>{
    TipoArtefatoDinamico_Enum.COMUNIDADE:
        rotaObterComunidadePico.split('/').last,
  };

  final Uri uriBase;
  final ArmazemArtefatoSha256 armazemArtefato;
  final SyncStorage storage;
  final Future<Directory> Function() obterDiretorioDocumentos;
  final Future<Directory> Function() obterDiretorioTemporario;
  late final GerenciadorShardsConsenso gerenciadorShards;

  final Map<String, Future<void>> _travasPorPico = {};
  final Map<String, ({String checksum, ComunidadePico comunidade})>
  _cacheComunidadeRam = {};

  GerenciadorArtefatosDinamicosPico({
    required this.uriBase,
    required this.armazemArtefato,
    required this.storage,
    required this.obterDiretorioDocumentos,
    required this.obterDiretorioTemporario,
    FutureOr<String?> Function(String picoId)? resolverCroquiUidPorPicoId,
  }) {
    gerenciadorShards = GerenciadorShardsConsenso(
      uriBase: uriBase,
      armazemArtefato: armazemArtefato,
      storage: storage,
      resolverUriSegura: resolverUriArtefatoSegura,
      listarPicosBaixadosOficiais: _listarPicosBaixadosOficiais,
      resolverCroquiUidPorPicoId: resolverCroquiUidPorPicoId,
    );
  }

  /// Resolve [caminhoRelativo] contra [uriBase] garantindo invariante anti-SSRF de mesma origem.
  static Uri resolverUriArtefatoSegura(Uri uriBase, String caminhoRelativo) {
    final baseNormalizada = uriBase.path.endsWith('/')
        ? uriBase
        : uriBase.replace(path: '${uriBase.path}/');
    final uriResolvida = baseNormalizada.resolve(caminhoRelativo);
    if (uriResolvida.origin != uriBase.origin) {
      throw FormatException(
        'URI de artefato dinâmico fora da origem autorizada: $uriResolvida',
      );
    }
    return uriResolvida;
  }

  /// Sincroniza em lote `COMUNIDADE` por pico e os shards de consenso deduplicados
  /// para todos os picos oficiais baixados em `<docs>/downloads/`.
  Future<ResultadoLoteOffline> sincronizarArtefatosPicosOficiais({
    required IndiceDinamico? indiceAtual,
    required Map<String, ResumoDinamicoPico> resumosPorPico,
    Map<int, MetadadoShardConsenso> shardsConsensoPorId = const {},
    Map<String, ResumoConsensoPicoMapa> consensosPorUid = const {},
  }) async {
    const loteVazio = ResultadoLoteOffline(
      atualizados: <String>[],
      jaAtualizados: <String>[],
      falhas: <String>[],
      teveDivergenciaIntegridade: false,
      teveFalhaConectividade: false,
    );
    final picosOficiais = await _listarPicosBaixadosOficiais();
    if (picosOficiais.isEmpty) return loteVazio;

    final dirDocs = await obterDiretorioDocumentos();
    final dirTemp = await obterDiretorioTemporario();
    if (indiceAtual != null) {
      for (final picoId in picosOficiais) {
        if (resumosPorPico[picoId]?.obterArtefato(
              TipoArtefatoDinamico_Enum.COMUNIDADE,
            ) ==
            null) {
          await purgarComunidadeObsoletaDoPico(
            picoId,
            dirDocs: dirDocs,
            dirTemp: dirTemp,
          );
        }
      }
    }

    final specsComunidade = <EspecificacaoArtefatoSha256>[
      for (final picoId in picosOficiais)
        if (resumosPorPico[picoId] case final resumo?)
          for (final artefato in resumo.arquivos)
            if (tiposSuportados.contains(artefato.tipo))
              criarSpecArtefato(
                picoId: picoId,
                artefato: artefato,
                dirDocs: dirDocs,
                dirTemp: dirTemp,
              ),
    ];

    final loteCom = specsComunidade.isEmpty
        ? loteVazio
        : await armazemArtefato.sincronizarLoteOffline(
            specsComunidade,
            confirmarPosseAntesDoCommit: (spec) =>
                _picoOficialAindaExiste(spec.picoId),
            envolverItem: (spec, executar) =>
                executarSerializadoPorPico(spec.picoId, executar),
          );

    final loteShards = await gerenciadorShards.sincronizarShardsPicosOficiais(
      picosOficiais: picosOficiais,
      dirDocs: dirDocs,
      dirTemp: dirTemp,
      indiceAtual: indiceAtual,
      shardsConsensoPorId: shardsConsensoPorId,
      consensosPorUid: consensosPorUid,
      curtoCircuitoConectividade: loteCom.teveFalhaConectividade,
    );

    return ResultadoLoteOffline(
      atualizados: List<String>.unmodifiable([
        ...loteCom.atualizados,
        ...loteShards.atualizados,
      ]),
      jaAtualizados: List<String>.unmodifiable([
        ...loteCom.jaAtualizados,
        ...loteShards.jaAtualizados,
      ]),
      falhas: List<String>.unmodifiable([
        ...loteCom.falhas,
        ...loteShards.falhas,
      ]),
      teveDivergenciaIntegridade:
          loteCom.teveDivergenciaIntegridade ||
          loteShards.teveDivergenciaIntegridade,
      teveFalhaConectividade:
          loteCom.teveFalhaConectividade || loteShards.teveFalhaConectividade,
    );
  }

  /// Garante em modo *best-effort* `COMUNIDADE` e o shard de consenso offline de [picoId].
  Future<bool> garantirArtefatosOfflinePico({
    required String picoId,
    String? croquiUid,
    required Map<String, ResumoDinamicoPico> resumosPorPico,
    Map<int, MetadadoShardConsenso> shardsConsensoPorId = const {},
    Map<String, ResumoConsensoPicoMapa> consensosPorUid = const {},
  }) async {
    final dirDocs = await obterDiretorioDocumentos();
    final dirTemp = await obterDiretorioTemporario();
    gerenciadorShards.memorizarCroquiUid(picoId, croquiUid);

    final resumo = resumosPorPico[picoId];
    if (resumo?.obterArtefato(TipoArtefatoDinamico_Enum.COMUNIDADE) == null) {
      await purgarComunidadeObsoletaDoPico(
        picoId,
        dirDocs: dirDocs,
        dirTemp: dirTemp,
      );
    }

    var todosOk = true;
    var teveConectividade = false;
    final artefatosSuportados =
        (resumo?.arquivos ?? const <ArtefatoDinamicoPico>[])
            .where((a) => tiposSuportados.contains(a.tipo))
            .toList(growable: false);
    if (artefatosSuportados.isNotEmpty) {
      await executarSerializadoPorPico(picoId, () async {
        for (final artefato in artefatosSuportados) {
          final spec = criarSpecArtefato(
            picoId: picoId,
            artefato: artefato,
            dirDocs: dirDocs,
            dirTemp: dirTemp,
          );
          final res = await armazemArtefato.garantirOffline(
            spec,
            confirmarPosseAntesDoCommit: () => _picoOficialAindaExiste(picoId),
          );
          if (!res.sucesso) {
            todosOk = false;
            if (res.falhaConectividade) {
              teveConectividade = true;
              break;
            }
          }
        }
      });
    }

    if (teveConectividade) return false;

    final shardOk = await gerenciadorShards.garantirShardOfflinePico(
      picoId: picoId,
      croquiUid: croquiUid,
      dirDocs: dirDocs,
      dirTemp: dirTemp,
      shardsConsensoPorId: shardsConsensoPorId,
      consensosPorUid: consensosPorUid,
    );
    return todosOk && shardOk;
  }

  /// Remove atomicamente `<docs>/dinamico/picos/<picoId>/`, limpa caches do pico e
  /// expurga shards órfãos em `<docs>/dinamico/shards/` preservando picos irmãos.
  Future<void> removerArtefatosOfflinePico(
    String picoId, {
    IndiceDinamico? indiceAtual,
    Map<String, ResumoConsensoPicoMapa> consensosPorUid = const {},
  }) async {
    final dirDocs = await obterDiretorioDocumentos();
    await executarSerializadoPorPico(picoId, () async {
      await armazemArtefato.removerOffline(
        '${dirDocs.path}/dinamico/picos/$picoId',
      );
      _cacheComunidadeRam.remove(picoId);
      gerenciadorShards.esquecerCroquiUid(picoId);
    });
    await gerenciadorShards.purgarShardsOrfaosOffline(
      dirDocs: dirDocs,
      indiceAtual: indiceAtual,
      consensosPorUid: consensosPorUid,
    );
  }

  /// Obtém bytes brutos de um artefato tipado por pico (`COMUNIDADE`).
  Future<ResultadoLeituraArtefato?> obterArtefatoPico({
    required String picoId,
    required TipoArtefatoDinamico_Enum tipo,
    required IndiceDinamico? indiceAtual,
    required Map<String, ResumoDinamicoPico> resumosPorPico,
    FutureOr<void> Function(Uint8List bytes)? validarBytes,
  }) async {
    final dirDocs = await obterDiretorioDocumentos();
    final dirTemp = await obterDiretorioTemporario();
    final artefato = resumosPorPico[picoId]?.obterArtefato(tipo);
    if (tipo == TipoArtefatoDinamico_Enum.COMUNIDADE &&
        indiceAtual != null &&
        artefato == null) {
      await purgarComunidadeObsoletaDoPico(
        picoId,
        dirDocs: dirDocs,
        dirTemp: dirTemp,
      );
      return null;
    }

    final spec = artefato != null
        ? criarSpecArtefato(
            picoId: picoId,
            artefato: artefato,
            dirDocs: dirDocs,
            dirTemp: dirTemp,
          )
        : EspecificacaoArtefatoSha256(
            picoId: picoId,
            nomeArquivo: _nomeArquivoFallbackPorTipo[tipo]!,
            urlRemota: Uri(),
            checksumSha256: '',
            diretorioOffline: '${dirDocs.path}/dinamico/picos/$picoId',
            diretorioCacheVolatil:
                '${dirTemp.path}/temp_cache/dinamico/$picoId',
            tratarErrosComoExperimental: false,
          );

    return armazemArtefato.obterComCacheOnline(
      spec,
      validarBytes: validarBytes,
    );
  }

  /// Lê e decodifica `ConsensoClimaPico` de [croquiUid] delegando ao [gerenciadorShards].
  Future<ConsensoClimaPico?> obterConsensoPico({
    required String croquiUid,
    required IndiceDinamico? indiceAtual,
    Map<int, MetadadoShardConsenso> shardsConsensoPorId = const {},
    Map<String, ResumoConsensoPicoMapa> consensosPorUid = const {},
  }) async {
    final dirDocs = await obterDiretorioDocumentos();
    final dirTemp = await obterDiretorioTemporario();
    return gerenciadorShards.obterConsensoPico(
      croquiUid: croquiUid,
      dirDocs: dirDocs,
      dirTemp: dirTemp,
      indiceAtual: indiceAtual,
      shardsConsensoPorId: shardsConsensoPorId,
      consensosPorUid: consensosPorUid,
    );
  }

  /// Lê e decodifica `ComunidadePico` de [picoId] em 4 camadas.
  Future<ComunidadePico?> obterComunidadePico({
    required String picoId,
    required IndiceDinamico? indiceAtual,
    required Map<String, ResumoDinamicoPico> resumosPorPico,
  }) async {
    final artefatoDeclarado = resumosPorPico[picoId]?.obterArtefato(
      TipoArtefatoDinamico_Enum.COMUNIDADE,
    );
    if (indiceAtual != null && artefatoDeclarado == null) {
      final dirDocs = await obterDiretorioDocumentos();
      final dirTemp = await obterDiretorioTemporario();
      await purgarComunidadeObsoletaDoPico(
        picoId,
        dirDocs: dirDocs,
        dirTemp: dirTemp,
      );
      return null;
    }

    final emRam = _cacheComunidadeRam[picoId];
    if (emRam != null &&
        (artefatoDeclarado == null ||
            emRam.checksum == artefatoDeclarado.checksumSha256)) {
      return emRam.comunidade;
    }

    ComunidadePico? decodificadaDuranteValidacao;
    final leitura = await obterArtefatoPico(
      picoId: picoId,
      tipo: TipoArtefatoDinamico_Enum.COMUNIDADE,
      indiceAtual: indiceAtual,
      resumosPorPico: resumosPorPico,
      validarBytes: (bytes) async {
        final decodificada = await DecodificadorIndiceDinamico
            .decodificarComunidadeEmSegundoPlano(bytes);
        if (decodificada.picoId != picoId) {
          throw FormatException(
            'ComunidadePico diverge do pico "$picoId": recebido "${decodificada.picoId}".',
          );
        }
        decodificadaDuranteValidacao = decodificada;
      },
    );
    if (leitura == null) return null;

    try {
      final comunidade =
          decodificadaDuranteValidacao ??
          await DecodificadorIndiceDinamico.decodificarComunidadeEmSegundoPlano(
            leitura.bytes,
          );
      if (comunidade.picoId != picoId) {
        throw FormatException(
          'ComunidadePico local diverge do pico "$picoId": recebido "${comunidade.picoId}".',
        );
      }
      _cacheComunidadeRam[picoId] = (
        checksum: leitura.checksumEfetivo,
        comunidade: comunidade,
      );
      return comunidade;
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        '[SyncDinamicoService] Falha ao decodificar comunidade local de "$picoId"',
        error: e,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  /// Invalida entradas obsoletas em RAM de `COMUNIDADE` e `ShardConsensoClima`.
  void invalidarCacheRamObsoleto(
    Map<String, ResumoDinamicoPico> resumosPorPico, {
    Map<int, MetadadoShardConsenso> shardsConsensoPorId = const {},
  }) {
    _cacheComunidadeRam.removeWhere((picoId, entrada) {
      final artefato = resumosPorPico[picoId]?.obterArtefato(
        TipoArtefatoDinamico_Enum.COMUNIDADE,
      );
      return artefato == null || artefato.checksumSha256 != entrada.checksum;
    });
    gerenciadorShards.invalidarCacheRamObsoleto(shardsConsensoPorId);
  }

  EspecificacaoArtefatoSha256 criarSpecArtefato({
    required String picoId,
    required ArtefatoDinamicoPico artefato,
    required Directory dirDocs,
    required Directory dirTemp,
  }) {
    final nomeArquivo = DecodificadorIndiceDinamico.extrairNomeArquivoSeguro(
      artefato.caminhoRelativo,
    );
    return EspecificacaoArtefatoSha256(
      picoId: picoId,
      nomeArquivo: nomeArquivo,
      urlRemota: resolverUriArtefatoSegura(uriBase, artefato.caminhoRelativo),
      checksumSha256: artefato.checksumSha256,
      diretorioOffline: '${dirDocs.path}/dinamico/picos/$picoId',
      diretorioCacheVolatil: '${dirTemp.path}/temp_cache/dinamico/$picoId',
      tratarErrosComoExperimental: false,
    );
  }

  Future<Set<String>> _listarPicosBaixadosOficiais() async {
    final dirDocs = await obterDiretorioDocumentos();
    final dirDownloads = Directory('${dirDocs.path}/downloads');
    if (!await dirDownloads.exists()) return const <String>{};

    final picos = <String>{};
    await for (final entity in dirDownloads.list()) {
      if (entity is! Directory) continue;
      final nome = entity.path.replaceAll(r'\', '/').split('/').last;
      if (nome == 'thumbnails' ||
          !DecodificadorIndiceDinamico.regexPicoIdValido.hasMatch(nome)) {
        continue;
      }
      if (await File('${entity.path}/compilado.binarypb').exists() ||
          await File('${entity.path}/$nome.binarypb').exists()) {
        picos.add(nome);
      }
    }
    return picos;
  }

  Future<bool> _picoOficialAindaExiste(String picoId) async {
    final dirDocs = await obterDiretorioDocumentos();
    final dirPico = Directory('${dirDocs.path}/downloads/$picoId');
    return await File('${dirPico.path}/compilado.binarypb').exists() ||
        await File('${dirPico.path}/$picoId.binarypb').exists();
  }

  Future<T> executarSerializadoPorPico<T>(
    String picoId,
    Future<T> Function() operacao,
  ) async {
    final anterior = _travasPorPico[picoId];
    final atual = Completer<void>();
    _travasPorPico[picoId] = atual.future;
    if (anterior != null) {
      await anterior;
    }
    try {
      return await operacao();
    } finally {
      if (identical(_travasPorPico[picoId], atual.future)) {
        _travasPorPico.remove(picoId);
      }
      atual.complete();
    }
  }

  Future<void> purgarComunidadeObsoletaDoPico(
    String picoId, {
    required Directory dirDocs,
    required Directory dirTemp,
  }) {
    final nomeComunidade =
        _nomeArquivoFallbackPorTipo[TipoArtefatoDinamico_Enum.COMUNIDADE]!;
    return executarSerializadoPorPico(picoId, () async {
      final prefixo = '$nomeComunidade.';
      for (final diretorio in [
        Directory('${dirDocs.path}/dinamico/picos/$picoId'),
        Directory('${dirTemp.path}/temp_cache/dinamico/$picoId'),
      ]) {
        if (!await diretorio.exists()) continue;
        await for (final entity in diretorio.list()) {
          if (entity is! File) continue;
          final fileName = entity.path.replaceAll(r'\', '/').split('/').last;
          if (fileName == nomeComunidade || fileName.startsWith(prefixo)) {
            await storage.deleteFile(entity.path);
          }
        }
      }
      _cacheComunidadeRam.remove(picoId);
    });
  }
}
