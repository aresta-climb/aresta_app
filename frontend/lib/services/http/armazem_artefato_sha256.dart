// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';

import '../firebase/app_logger.dart';
import 'sync_armazenamento.dart';
import 'sync_rede.dart';

/// Camada de onde um artefato de pico foi resolvido.
enum OrigemLeituraArtefato {
  offline,
  cacheVolatil,
  redeCdn,
  salvaVidasCache,
}

/// Descritor de um artefato binário de pico endereçado por checksum SHA-256.
class EspecificacaoArtefatoSha256 {
  /// Identificador do pico associado ao artefato.
  final String picoId;

  /// Nome canônico do arquivo no disco (ex.: `s00.binarypb`, `comunidade.binarypb` ou `compilado.binarypb`).
  final String nomeArquivo;

  /// URL remota canônica do artefato (sem precisar pré-anexar `?v=`).
  final Uri urlRemota;

  /// Checksum SHA-256 esperado (64 chars hex ou vazio quando somente leitura local/fallback).
  final String checksumSha256;

  /// Diretório permanente offline do pico para este domínio (ex.: `<docs>/dinamico/picos/<id>`).
  final String diretorioOffline;

  /// Diretório de cache volátil temporário do pico (ex.: `<temp>/temp_cache/dinamico/<id>`).
  final String diretorioCacheVolatil;

  /// Define se falhas HTTP 4xx/5xx devem ser rebaixadas a aviso de servidor experimental.
  /// Para `dinamico.arestaclimb.com` permanece estritamente `false`.
  final bool tratarErrosComoExperimental;

  const EspecificacaoArtefatoSha256({
    required this.picoId,
    required this.nomeArquivo,
    required this.urlRemota,
    required this.checksumSha256,
    required this.diretorioOffline,
    required this.diretorioCacheVolatil,
    this.tratarErrosComoExperimental = false,
  });
}

/// Resultado de uma garantia offline atômica ([ArmazemArtefatoSha256.garantirOffline]).
class ResultadoGarantiaOffline {
  final bool sucesso;
  final bool jaEstavaAtualizado;
  final bool divergenciaIntegridade;
  final bool falhaConectividade;
  final String? caminhoFinal;

  const ResultadoGarantiaOffline({
    required this.sucesso,
    this.jaEstavaAtualizado = false,
    this.divergenciaIntegridade = false,
    this.falhaConectividade = false,
    this.caminhoFinal,
  });
}

/// Resultado de leitura em camadas ([ArmazemArtefatoSha256.obterComCacheOnline]).
class ResultadoLeituraArtefato {
  final Uint8List bytes;
  final OrigemLeituraArtefato origem;
  final String checksumEfetivo;

  const ResultadoLeituraArtefato({
    required this.bytes,
    required this.origem,
    required this.checksumEfetivo,
  });
}

/// Diagnóstico agregado de uma sincronização em lote ([ArmazemArtefatoSha256.sincronizarLoteOffline]).
class ResultadoLoteOffline {
  final List<String> atualizados;
  final List<String> jaAtualizados;
  final List<String> falhas;
  final bool teveDivergenciaIntegridade;
  final bool teveFalhaConectividade;

  const ResultadoLoteOffline({
    required this.atualizados,
    required this.jaAtualizados,
    required this.falhas,
    required this.teveDivergenciaIntegridade,
    required this.teveFalhaConectividade,
  });
}

/// Biblioteca compartilhada por composição para armazenamento offline atômico, cache volátil
/// endereçado por SHA-256 (`temp_cache`), expurgo de versões antigas e salva-vidas offline.
///
/// Todas as operações de disco são estritamente assíncronas (respeitando o orçamento de meio
/// frame do UI Isolate — Princípio IX) e utilizam arquivos `.tmp` exclusivos por operação para
/// eliminar corridas de escrita/renomeação entre chamadas concorrentes.
class ArmazemArtefatoSha256 {
  /// Limiar de bytes a partir do qual o SHA-256 executa em [Isolate.run] (Princípio IX).
  static const int limiarIsolateSha256Bytes = 64 * 1024;
  static int _sequenciaOperacaoTmp = 0;

  /// Calcula SHA-256 fora do UI Isolate quando [bytes] atinge [limiarIsolateSha256Bytes].
  static Future<String> calcularSha256Seguro(Uint8List bytes) {
    if (bytes.length >= limiarIsolateSha256Bytes) {
      final copia = Uint8List.fromList(bytes);
      return Isolate.run(() => sha256.convert(copia).toString());
    }
    return Future<String>.value(sha256.convert(bytes).toString());
  }

  final SyncStorage _storage;
  final SyncNetwork _network;
  final Map<String, Future<ResultadoLeituraArtefato?>> _leiturasEmVoo = {};

  ArmazemArtefatoSha256({SyncStorage? storage, SyncNetwork? network})
      : _storage = storage ?? const SyncStorage(),
        _network = network ?? SyncNetwork();

  /// Anexa `?v=<checksumSha256>` quando o hash não estiver vazio e ainda não existir em [urlBase].
  static Uri urlComVersao(Uri urlBase, String checksumSha256) {
    if (checksumSha256.isEmpty || urlBase.queryParameters.containsKey('v')) return urlBase;
    return urlBase.replace(
      queryParameters: <String, String>{...urlBase.queryParameters, 'v': checksumSha256},
    );
  }

  static String _novoCaminhoTmp(String caminhoAlvo) =>
      '$caminhoAlvo.${++_sequenciaOperacaoTmp}.tmp';

  /// Garante presença íntegra do artefato em disco offline (offline → `temp_cache` → CDN com SHA-256).
  Future<ResultadoGarantiaOffline> garantirOffline(
    EspecificacaoArtefatoSha256 spec, {
    Future<bool> Function()? confirmarPosseAntesDoCommit,
  }) async {
    final caminhoFinal = '${spec.diretorioOffline}/${spec.nomeArquivo}';
    final jaIntegro = await _storage.verificarIntegridadeArquivoExistente(
      caminhoFinal,
      spec.checksumSha256,
    );
    if (jaIntegro) {
      return ResultadoGarantiaOffline(
        sucesso: true,
        jaEstavaAtualizado: true,
        caminhoFinal: caminhoFinal,
      );
    }

    final tmpPath = _novoCaminhoTmp(caminhoFinal);
    try {
      // Tenta promover diretamente a partir do cache volátil sem requisição HTTP.
      final caminhoCache =
          '${spec.diretorioCacheVolatil}/${spec.nomeArquivo}.${spec.checksumSha256}';
      final cacheValido = await _storage.verificarIntegridadeArquivoExistente(
        caminhoCache,
        spec.checksumSha256,
      );

      if (cacheValido) {
        final bytesCache = await File(caminhoCache).readAsBytes();
        if (confirmarPosseAntesDoCommit != null &&
            !(await confirmarPosseAntesDoCommit())) {
          return const ResultadoGarantiaOffline(sucesso: false);
        }
        await _storage.saveTmpFile(tmpPath, bytesCache);
        await _storage.applyAtomicFileUpdates(
          filesToDelete: const <String>[],
          filesToRename: <String, String>{tmpPath: caminhoFinal},
        );
        return ResultadoGarantiaOffline(
          sucesso: true,
          caminhoFinal: caminhoFinal,
        );
      }

      final urlVersao = urlComVersao(spec.urlRemota, spec.checksumSha256);
      final resultado = await _network.baixarArquivoComDiagnostico(
        urlVersao.toString(),
        tratarErrosComoExperimental: spec.tratarErrosComoExperimental,
      );

      switch (resultado) {
        case DownloadArquivoFalhaConectividade():
          return const ResultadoGarantiaOffline(
            sucesso: false,
            falhaConectividade: true,
          );
        case DownloadArquivoFalhaServidor(:final statusCode):
          return ResultadoGarantiaOffline(
            sucesso: false,
            divergenciaIntegridade: statusCode >= 400 && statusCode < 500,
          );
        case DownloadArquivoSucesso(:final bytes):
          final hashCalculado = await calcularSha256Seguro(bytes);
          if (spec.checksumSha256.isEmpty ||
              hashCalculado != spec.checksumSha256) {
            AppLogger.instance.logAviso(
              '[ArmazemArtefatoSha256] Divergência de SHA-256 em ${spec.urlRemota} (esperado=${spec.checksumSha256}, obtido=$hashCalculado).',
              origem: 'sync_artefatos', acao: 'divergencia_sha256',
            );
            return const ResultadoGarantiaOffline(
              sucesso: false, divergenciaIntegridade: true,
            );
          }
          if (confirmarPosseAntesDoCommit != null &&
              !(await confirmarPosseAntesDoCommit())) {
            return const ResultadoGarantiaOffline(sucesso: false);
          }
          await _storage.saveTmpFile(tmpPath, bytes);
          await _storage.applyAtomicFileUpdates(
            filesToDelete: const <String>[],
            filesToRename: <String, String>{tmpPath: caminhoFinal},
          );
          return ResultadoGarantiaOffline(
            sucesso: true,
            caminhoFinal: caminhoFinal,
          );
      }
    } catch (e, stackTrace) {
      await _storage.deleteFile(tmpPath);
      AppLogger.instance.logFalhaSyncOuDownload(
        '[ArmazemArtefatoSha256] Falha ao garantir artefato offline ${spec.picoId}/${spec.nomeArquivo}',
        error: e,
        stackTrace: stackTrace,
      );
      return ResultadoGarantiaOffline(
        sucesso: false,
        falhaConectividade: AppLogger.isFalhaConexaoOuTimeout(e),
      );
    }
  }

  Future<ResultadoLoteOffline> sincronizarLoteOffline(
    List<EspecificacaoArtefatoSha256> specs, {
    Future<bool> Function(EspecificacaoArtefatoSha256 spec)? confirmarPosseAntesDoCommit,
    Future<ResultadoGarantiaOffline> Function(
      EspecificacaoArtefatoSha256 spec,
      Future<ResultadoGarantiaOffline> Function() executar,
    )? envolverItem,
  }) async {
    final atualizados = <String>[], jaAtualizados = <String>[], falhas = <String>[];
    var teveDivergencia = false, teveConectividade = false;

    final resultados = await executarLoteComConcorrenciaLimitada(
      itens: specs,
      limiteConcorrencia: kLimiteConcorrenciaDownloads,
      deveAbortarFila: () => teveConectividade,
      executarItem: (spec) async {
        Future<ResultadoGarantiaOffline> tarefa() => garantirOffline(
              spec,
              confirmarPosseAntesDoCommit: confirmarPosseAntesDoCommit != null
                  ? () => confirmarPosseAntesDoCommit(spec)
                  : null,
            );
        final res = envolverItem != null
            ? await envolverItem(spec, tarefa)
            : await tarefa();
        if (res.divergenciaIntegridade) teveDivergencia = true;
        if (res.falhaConectividade) teveConectividade = true;
        return (spec: spec, resultado: res);
      },
    );

    final processados = <String>{};
    for (final entrada in resultados) {
      final chave = '${entrada.spec.picoId}/${entrada.spec.nomeArquivo}';
      processados.add(chave);
      if (entrada.resultado.sucesso) {
        if (entrada.resultado.jaEstavaAtualizado) {
          jaAtualizados.add(chave);
        } else {
          atualizados.add(chave);
        }
      } else {
        falhas.add(chave);
      }
    }
    for (final spec in specs) {
      final chave = '${spec.picoId}/${spec.nomeArquivo}';
      if (!processados.contains(chave)) {
        falhas.add(chave);
      }
    }

    return ResultadoLoteOffline(
      atualizados: List<String>.unmodifiable(atualizados),
      jaAtualizados: List<String>.unmodifiable(jaAtualizados),
      falhas: List<String>.unmodifiable(falhas),
      teveDivergenciaIntegridade: teveDivergencia,
      teveFalhaConectividade: teveConectividade,
    );
  }

  /// Resolve um artefato seguindo a hierarquia **offline → `temp_cache.<sha>` → CDN → salva-vidas**,
  /// coalescendo leituras concorrentes e validando SHA-256 + [validarBytes] antes de gravar/expurgar.
  Future<ResultadoLeituraArtefato?> obterComCacheOnline(
    EspecificacaoArtefatoSha256 spec, {
    FutureOr<void> Function(Uint8List bytes)? validarBytes,
  }) {
    final chaveVoo =
        '${spec.diretorioCacheVolatil}|${spec.nomeArquivo}|${spec.checksumSha256}';
    final emVoo = _leiturasEmVoo[chaveVoo];
    if (emVoo != null) return emVoo;

    late final Future<ResultadoLeituraArtefato?> leitura;
    leitura = _executarObterComCacheOnline(
      spec,
      validarBytes: validarBytes,
    ).whenComplete(() {
      if (identical(_leiturasEmVoo[chaveVoo], leitura)) {
        _leiturasEmVoo.remove(chaveVoo);
      }
    });
    _leiturasEmVoo[chaveVoo] = leitura;
    return leitura;
  }

  Future<ResultadoLeituraArtefato?> _executarObterComCacheOnline(
    EspecificacaoArtefatoSha256 spec, {
    FutureOr<void> Function(Uint8List bytes)? validarBytes,
  }) async {
    final caminhoOffline = '${spec.diretorioOffline}/${spec.nomeArquivo}';
    final arquivoOffline = File(caminhoOffline);
    final existeOffline = await arquivoOffline.exists();

    if (existeOffline) {
      if (spec.checksumSha256.isEmpty ||
          await _storage.verificarIntegridadeArquivoExistente(
            caminhoOffline,
            spec.checksumSha256,
          )) {
        final bytes = await arquivoOffline.readAsBytes();
        final hashReal = spec.checksumSha256.isNotEmpty
            ? spec.checksumSha256
            : await calcularSha256Seguro(bytes);
        return ResultadoLeituraArtefato(
          bytes: bytes,
          origem: OrigemLeituraArtefato.offline,
          checksumEfetivo: hashReal,
        );
      }
    }

    if (spec.checksumSha256.isNotEmpty) {
      final caminhoCache =
          '${spec.diretorioCacheVolatil}/${spec.nomeArquivo}.${spec.checksumSha256}';
      final arquivoCache = File(caminhoCache);
      if (await arquivoCache.exists()) {
        try {
          final bytes = await arquivoCache.readAsBytes();
          final hashCache = await calcularSha256Seguro(bytes);
          if (hashCache != spec.checksumSha256) {
            throw FormatException('SHA-256 divergente no cache volátil ($hashCache).');
          }
          if (validarBytes != null) await validarBytes(bytes);
          return ResultadoLeituraArtefato(
            bytes: bytes,
            origem: OrigemLeituraArtefato.cacheVolatil,
            checksumEfetivo: spec.checksumSha256,
          );
        } catch (e) {
          AppLogger.instance.logAviso(
            '[ArmazemArtefatoSha256] Cache volátil inválido para ${spec.picoId}/${spec.nomeArquivo}, prosseguindo com rede: $e',
            origem: 'sync_artefatos', acao: 'cache_volatil_invalido',
          );
        }
      }
    }

    if (spec.urlRemota.toString().isNotEmpty) {
      try {
        final urlVersao = urlComVersao(spec.urlRemota, spec.checksumSha256);
        final resultado = await _network.baixarArquivoComDiagnostico(
          urlVersao.toString(),
          tratarErrosComoExperimental: spec.tratarErrosComoExperimental,
        );
        if (resultado is DownloadArquivoSucesso) {
          final bytes = resultado.bytes;
          final hashReal = await calcularSha256Seguro(bytes);
          if (spec.checksumSha256.isNotEmpty &&
              hashReal != spec.checksumSha256) {
            AppLogger.instance.logAviso(
              '[ArmazemArtefatoSha256] Divergência de SHA-256 online em ${spec.urlRemota} '
              '(esperado=${spec.checksumSha256}, obtido=$hashReal).',
              origem: 'sync_artefatos',
              acao: 'divergencia_sha256',
            );
            throw FormatException(
              'Divergência de SHA-256 online em ${spec.urlRemota} '
              '(esperado=${spec.checksumSha256}, obtido=$hashReal).',
            );
          }
          if (validarBytes != null) {
            await validarBytes(bytes);
          }
          await salvarEmCacheVolatil(
            diretorioCache: spec.diretorioCacheVolatil,
            nomeArquivo: spec.nomeArquivo,
            bytes: bytes,
            checksumSha256: hashReal,
          );
          return ResultadoLeituraArtefato(
            bytes: bytes,
            origem: OrigemLeituraArtefato.redeCdn,
            checksumEfetivo: hashReal,
          );
        }
      } catch (e, stackTrace) {
        AppLogger.instance.logFalhaSyncOuDownload(
          '[ArmazemArtefatoSha256] Falha ao obter/validar artefato online ${spec.picoId}/${spec.nomeArquivo}',
          error: e,
          stackTrace: stackTrace,
        );
      }
    }

    final anterior = await carregarVersaoAnteriorDoCacheVolatil(
      diretorioCache: spec.diretorioCacheVolatil,
      nomeArquivo: spec.nomeArquivo,
      validarBytes: validarBytes,
    );
    if (anterior != null) {
      return ResultadoLeituraArtefato(
        bytes: anterior.bytes,
        origem: OrigemLeituraArtefato.salvaVidasCache,
        checksumEfetivo: anterior.hash,
      );
    }

    if (existeOffline) {
      final bytes = await arquivoOffline.readAsBytes();
      return ResultadoLeituraArtefato(
        bytes: bytes,
        origem: OrigemLeituraArtefato.offline,
        checksumEfetivo: await calcularSha256Seguro(bytes),
      );
    }
    return null;
  }

  /// Grava atomicamente (`.tmp` + `flush` + `rename`) em `<nomeArquivo>.<sha256>` e expurga obsoletos.
  Future<void> salvarEmCacheVolatil({
    required String diretorioCache,
    required String nomeArquivo,
    required Uint8List bytes,
    required String checksumSha256,
    bool Function(String fileName)? deveExpurgarLegado,
  }) async {
    final dir = Directory(diretorioCache);
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    final nomeFinal = '$nomeArquivo.$checksumSha256';
    final caminhoFinal = '${dir.path}/$nomeFinal';
    final tmpFile = File(_novoCaminhoTmp(caminhoFinal));
    try {
      await tmpFile.writeAsBytes(bytes, flush: true);
      await tmpFile.rename(caminhoFinal);
    } catch (_) {
      if (await tmpFile.exists()) {
        await tmpFile.delete();
      }
      rethrow;
    }

    await _expurgarVersoesAntigasAsync(
      dir,
      nomeArquivo,
      nomeFinal,
      deveExpurgarLegado: deveExpurgarLegado,
    );
  }

  Future<void> _expurgarVersoesAntigasAsync(
    Directory dir,
    String nomeArquivo,
    String nomeArquivoSalvo, {
    bool Function(String fileName)? deveExpurgarLegado,
  }) async {
    final prefixo = '$nomeArquivo.';
    await for (final entity in dir.list()) {
      if (entity is! File) continue;
      final fileName = entity.path.replaceAll(r'\', '/').split('/').last;
      if (fileName == nomeArquivoSalvo || fileName.endsWith('.tmp')) {
        continue;
      }
      if (fileName.startsWith(prefixo) ||
          fileName == nomeArquivo ||
          (deveExpurgarLegado != null && deveExpurgarLegado(fileName))) {
        try {
          await entity.delete();
        } on PathNotFoundException {
          AppLogger.instance.logAviso(
            '[ArmazemArtefatoSha256] Versão antiga $fileName já removida concorrentemente.',
            origem: 'sync_artefatos', acao: 'versao_antiga_ja_removida',
          );
        }
      }
    }
  }

  /// Procura versão anterior íntegra `<nomeArquivo>.<hash>` em [diretorioCache] como salva-vidas.
  Future<({Uint8List bytes, String hash})?> carregarVersaoAnteriorDoCacheVolatil({
    required String diretorioCache,
    required String nomeArquivo,
    FutureOr<void> Function(Uint8List bytes)? validarBytes,
  }) async {
    final dir = Directory(diretorioCache);
    if (!await dir.exists()) return null;

    final prefixo = '$nomeArquivo.';
    await for (final entity in dir.list()) {
      if (entity is! File) continue;
      final fileName = entity.path.replaceAll(r'\', '/').split('/').last;
      if (!fileName.startsWith(prefixo) || fileName.endsWith('.tmp')) {
        continue;
      }
      try {
        final bytes = await entity.readAsBytes();
        if (validarBytes != null) {
          await validarBytes(bytes);
        }
        return (bytes: bytes, hash: fileName.substring(prefixo.length));
      } catch (e) {
        AppLogger.instance.logAviso(
          '[ArmazemArtefatoSha256] Cache anterior corrompido ignorado ($fileName): $e',
          origem: 'sync_artefatos', acao: 'cache_anterior_corrompido',
        );
      }
    }
    return null;
  }

  /// Baixa [fileUrl] para [tmpFilePath] retomando `.tmp` íntegro após validar SHA-256 em memória.
  Future<({bool sucesso, bool divergenciaIntegridade, bool falhaConectividade})>
      baixarParaTmpValidado({
    required String fileUrl,
    required String tmpFilePath,
    required String expectedHash,
    bool? tratarErrosComoExperimental,
  }) async {
    try {
      final isTmpValid = await _storage.validateExistingTmpFile(
        tmpFilePath,
        expectedHash,
      );
      if (isTmpValid) {
        AppLogger.instance.logInfo(
          '[ArmazemArtefatoSha256] Arquivo .tmp existente retomado para $fileUrl (SHA-256 validado).',
        );
        return (
          sucesso: true,
          divergenciaIntegridade: false,
          falhaConectividade: false,
        );
      }

      final cacheBustingUrl = fileUrl.contains('?')
          ? '$fileUrl&v=$expectedHash'
          : '$fileUrl?v=$expectedHash';

      AppLogger.instance.logInfo(
        '[ArmazemArtefatoSha256] Baixando arquivo para .tmp: $cacheBustingUrl',
      );
      final resultado = await _network.baixarArquivoComDiagnostico(
        cacheBustingUrl,
        tratarErrosComoExperimental: tratarErrosComoExperimental,
      );

      switch (resultado) {
        case DownloadArquivoFalhaConectividade():
          AppLogger.instance.logAviso(
            '[ArmazemArtefatoSha256] Falha de conectividade ao baixar $fileUrl',
            origem: 'sync_artefatos', acao: 'falha_conectividade_download',
          );
          return (
            sucesso: false, divergenciaIntegridade: false,
            falhaConectividade: true,
          );
        case DownloadArquivoFalhaServidor(:final statusCode):
          AppLogger.instance.logAviso(
            '[ArmazemArtefatoSha256] Falha ao baixar $fileUrl (HTTP $statusCode)',
            origem: 'sync_artefatos', acao: 'falha_http_download',
          );
          return (
            sucesso: false,
            divergenciaIntegridade: statusCode >= 400 && statusCode < 500,
            falhaConectividade: false,
          );
        case DownloadArquivoSucesso(:final bytes):
          final hashCalculado = await calcularSha256Seguro(bytes);
          if (expectedHash.isEmpty || hashCalculado != expectedHash) {
            AppLogger.instance.logError(
              '[ArmazemArtefatoSha256] Divergência de SHA-256 ao baixar $fileUrl.',
              stackTrace: StackTrace.current,
            );
            return (
              sucesso: false,
              divergenciaIntegridade: true,
              falhaConectividade: false,
            );
          }

          await _storage.saveTmpFile(tmpFilePath, bytes);
          return (
            sucesso: true,
            divergenciaIntegridade: false,
            falhaConectividade: false,
          );
      }
    } catch (e, stackTrace) {
      AppLogger.instance.logFalhaSyncOuDownload(
        '[ArmazemArtefatoSha256] Exceção ao baixar arquivo $fileUrl',
        error: e,
        stackTrace: stackTrace,
      );
      return (
        sucesso: false,
        divergenciaIntegridade: false,
        falhaConectividade: AppLogger.isFalhaConexaoOuTimeout(e),
      );
    }
  }

  /// Remove assincronamente o diretório offline de um pico se existir.
  Future<void> removerOffline(String diretorioOffline) async {
    final dir = Directory(diretorioOffline);
    if (await dir.exists()) await dir.delete(recursive: true);
  }
}
