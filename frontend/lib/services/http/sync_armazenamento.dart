// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import '../../aresta_api/proto/generated/indice.pb.dart';
import '../../aresta_api/proto/generated/croqui.pb.dart';
import '../../utils/validador_caminho_confinado.dart';
import '../dataset/normalizador_croqui.dart';
import '../firebase/app_logger.dart';

/// Gerencia o armazenamento local de arquivos para sincronização,
/// ocultando os detalhes de I/O do SyncService.
class SyncStorage {
  /// Cria uma instância de [SyncStorage].
  const SyncStorage();

  /// Lê o arquivo de índice mestre do armazenamento local.
  ///
  /// Retorna o objeto [Indice] populado se o arquivo existir,
  /// caso contrário, retorna nulo.
  Future<Indice?> readLocalIndice(String filePath) async {
    final file = File(filePath);
    if (await file.exists()) {
      try {
        final bytes = await file.readAsBytes();
        return Indice.fromBuffer(bytes);
      } catch (e, stackTrace) {
        AppLogger.instance.logError(
          '[SyncStorage] Erro ao carregar índice do disco em $filePath',
          error: e,
          stackTrace: stackTrace,
        );
        return null;
      }
    }
    return null;
  }

  static int _sequenciaTmpAtomica = 0;

  static Future<void> _escreverAtomicamente(
    String caminhoFinal,
    Future<void> Function(File arquivoTmp) gravar,
  ) async {
    final file = File(caminhoFinal);
    if (!await file.parent.exists()) {
      await file.parent.create(recursive: true);
    }
    final idTmp = ++_sequenciaTmpAtomica;
    final tmpFile = File('$caminhoFinal.$idTmp.tmp');
    try {
      await gravar(tmpFile);
      await tmpFile.rename(caminhoFinal);
    } catch (_) {
      if (await tmpFile.exists()) {
        await tmpFile.delete();
      }
      rethrow;
    }
  }

  /// Salva os bytes do índice atomicamente (`.tmp` exclusivo + `flush` + `rename`),
  /// criando a estrutura de diretórios caso necessário.
  Future<void> writeLocalIndice(String filePath, Uint8List bytes) async {
    await _escreverAtomicamente(
      filePath,
      (tmp) => tmp.writeAsBytes(bytes, flush: true),
    );
  }

  /// Lê o conteúdo do ETag em cache do arquivo local.
  ///
  /// Usado para cache condicional HTTP. Retorna nulo se o arquivo não existir.
  Future<String?> readETag(String etagPath) async {
    final file = File(etagPath);
    if (await file.exists()) {
      return await file.readAsString();
    }
    return null;
  }

  /// Grava o valor do ETag atomicamente (`.tmp` exclusivo + `flush` + `rename`),
  /// criando a estrutura de diretórios caso necessário.
  Future<void> writeETag(String etagPath, String etag) async {
    await _escreverAtomicamente(
      etagPath,
      (tmp) => tmp.writeAsString(etag, flush: true),
    );
  }

  /// Remove o arquivo local que armazena o ETag, se ele existir.
  Future<void> deleteETag(String etagPath) async {
    final file = File(etagPath);
    if (await file.exists()) {
      await file.delete();
    }
  }

  /// Lê um arquivo `.binarypb` de um Croqui específico.
  ///
  /// Retorna o objeto [Croqui] se o arquivo existir, nulo caso contrário.
  Future<Croqui?> readLocalCroqui(String croquiPath) async {
    final file = File(croquiPath);
    if (await file.exists()) {
      try {
        return NormalizadorCroqui.deBuffer(await file.readAsBytes());
      } catch (e, stackTrace) {
        AppLogger.instance.logError(
          '[SyncStorage] Erro ao ler croqui local (possível breaking change)',
          error: e,
          stackTrace: stackTrace,
        );
        return null;
      }
    }
    return null;
  }

  /// Salva bytes crus em um arquivo temporário.
  ///
  /// Garante que o diretório pai existe antes de iniciar a gravação.
  Future<void> saveTmpFile(String tmpPath, Uint8List bytes) async {
    final file = File(tmpPath);
    if (!await file.parent.exists()) {
      await file.parent.create(recursive: true);
    }
    await file.writeAsBytes(bytes);
  }

  /// Deleta um arquivo e retorna se a operação apagou um arquivo que existia.
  Future<bool> deleteFile(String path) async {
    final file = File(path);
    if (await file.exists()) {
      await file.delete();
      return true;
    }
    return false;
  }

  /// Renomeia um arquivo de [oldPath] para [newPath].
  ///
  /// Retorna verdadeiro se a renomeação for bem-sucedida.
  Future<bool> renameFile(String oldPath, String newPath) async {
    final file = File(oldPath);
    if (await file.exists()) {
      await file.rename(newPath);
      return true;
    }
    return false;
  }

  /// Verifica se um arquivo `.tmp` existente é válido baseado num hash SHA-256 esperado.
  ///
  /// Se [expectedSha256Hash] for vazio ou se o hash do arquivo não bater, o arquivo é deletado
  /// e o método retorna `false`. Se o hash bater perfeitamente, retorna `true`.
  Future<bool> validateExistingTmpFile(
    String tmpPath,
    String expectedSha256Hash,
  ) async {
    final file = File(tmpPath);
    if (!await file.exists()) return false;

    if (expectedSha256Hash.isEmpty) {
      await file.delete();
      return false;
    }

    final stream = file.openRead();
    final hashResult = await sha256.bind(stream).first;
    if (hashResult.toString() == expectedSha256Hash) {
      return true;
    } else {
      await file.delete();
      return false;
    }
  }

  /// Verifica de forma estritamente somente-leitura se o arquivo em [caminhoArquivo]
  /// existe em disco e possui hash SHA-256 igual a [expectedSha256Hash].
  ///
  /// Diferentemente de [validateExistingTmpFile], este método **nunca** exclui o arquivo
  /// quando o hash diverge ou está vazio, preservando mídias reais já persistidas até
  /// a conclusão do commit atômico da nova versão.
  Future<bool> verificarIntegridadeArquivoExistente(
    String caminhoArquivo,
    String expectedSha256Hash,
  ) async {
    final file = File(caminhoArquivo);
    if (!await file.exists() || expectedSha256Hash.isEmpty) {
      return false;
    }

    final hashResult = await sha256.bind(file.openRead()).first;
    return hashResult.toString() == expectedSha256Hash;
  }

  /// Verifica se o caminho corresponde ao manifesto binário principal de um croqui offline.
  static bool _ehArquivoCompiladoCroqui(String caminho) {
    final normalizado = caminho.replaceAll(r'\', '/');
    return normalizado.endsWith('/compilado.binarypb') ||
        normalizado == 'compilado.binarypb';
  }

  /// Aplica a promoção atômica dos arquivos temporários (`.tmp`) e a remoção de arquivos
  /// obsoletos sob política *Fail-Fast*.
  ///
  /// Garante quatro invariantes para proteger croquis salvos offline:
  /// 1. **Pré-validação Fail-Fast**: valida a existência de todos os `.tmp` antes de alterar
  ///    qualquer destino; na ausência de qualquer `.tmp`, registra erro via [AppLogger] e
  ///    lança [FileSystemException] preservando integralmente os arquivos anteriores.
  /// 2. **Ordenação segura**: promove mídias e arquivos auxiliares antes de
  ///    `compilado.binarypb`.
  /// 3. **Substituição direta sem deleção prévia**: promove diretamente via `File.rename`
  ///    sobre o destino, eliminando a janela não-atômica de `delete + rename`.
  /// 4. **Limpeza protegida**: executa [filesToDelete] somente após todas as promoções e
  ///    jamais exclui caminhos recém-promovidos.
  ///
  /// [filesToRename] mapeia o caminho temporário (chave) para o caminho final (valor).
  Future<void> applyAtomicFileUpdates({
    required List<String> filesToDelete,
    required Map<String, String> filesToRename,
    String? diretorioRaizConfinado,
  }) async {
    if (diretorioRaizConfinado != null && diretorioRaizConfinado.isNotEmpty) {
      for (final entry in filesToRename.entries) {
        ValidadorCaminhoConfinado.garantirDentroDaRaiz(
          diretorioRaizConfinado,
          entry.key,
        );
        ValidadorCaminhoConfinado.garantirDentroDaRaiz(
          diretorioRaizConfinado,
          entry.value,
        );
      }
      for (final deletePath in filesToDelete) {
        ValidadorCaminhoConfinado.garantirDentroDaRaiz(
          diretorioRaizConfinado,
          deletePath,
        );
      }
    }
    // 1. Pré-validação Fail-Fast: todos os .tmp precisam existir antes de tocar nos destinos
    for (final tmpPath in filesToRename.keys) {
      if (!await File(tmpPath).exists()) {
        final erro = FileSystemException(
          'Arquivo temporário ausente antes do commit atômico',
          tmpPath,
        );
        AppLogger.instance.logError(
          '[SyncStorage] Abortando commit atômico: arquivo temporário ausente ($tmpPath)',
          error: erro,
          stackTrace: StackTrace.current,
        );
        throw erro;
      }
    }

    // 2. Promove mídias/auxiliares primeiro e compilado.binarypb por último via rename direto
    final entradasOrdenadas = <MapEntry<String, String>>[
      ...filesToRename.entries.where((e) => !_ehArquivoCompiladoCroqui(e.value)),
      ...filesToRename.entries.where((e) => _ehArquivoCompiladoCroqui(e.value)),
    ];

    final destinosPromovidos = <String>{};
    for (final entry in entradasOrdenadas) {
      final tmpFile = File(entry.key);
      final finalFile = File(entry.value);
      await tmpFile.rename(finalFile.path);
      destinosPromovidos.add(finalFile.path.replaceAll(r'\', '/'));
    }

    // 3. Deleta os arquivos obsoletos somente após todas as promoções concluírem
    for (final path in filesToDelete) {
      if (destinosPromovidos.contains(path.replaceAll(r'\', '/'))) {
        continue;
      }
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
        AppLogger.instance.logInfo('Deleted old file: $path');
      }
    }
  }
}
