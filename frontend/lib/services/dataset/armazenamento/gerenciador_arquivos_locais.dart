// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';
import '../../../aresta_api/proto/generated/croqui.pb.dart';
import '../../../utils/validador_caminho_confinado.dart';
import '../../firebase/app_logger.dart';
import '../normalizador_croqui.dart';

/// Gerencia as operações de entrada/saída de arquivos no armazenamento permanente (`/downloads`).
///
/// Encapsula a manipulação física dos arquivos binários (`compilado.binarypb`), renomeações transparentes de arquivos
/// legados, desserialização Protobuf fora do UI Isolate (`Isolate.run`) e remoção de pastas de dados.
class GerenciadorArquivosLocais {
  final Set<String> _falhasCarregamentoReportadas = <String>{};

  /// Cria uma nova instância de [GerenciadorArquivosLocais].
  GerenciadorArquivosLocais();

  /// Consome e informa se a última tentativa de [carregarCroqui] para [picoId]
  /// já capturou e reportou uma exceção ao [AppLogger.logError], evitando duplo registro.
  bool consumirFalhaCarregamentoReportada(String picoId) =>
      _falhasCarregamentoReportadas.remove(picoId);

  /// Carrega e desserializa o [Croqui] completo fora do UI Isolate a partir do diretório de downloads local.
  ///
  /// Prioriza o caminho canônico `compilado.binarypb`. Caso localize o arquivo legado `<picoId>.binarypb`,
  /// executa uma migração transparente (*lazy rename*) no mesmo diretório antes de desserializar.
  Future<Croqui?> carregarCroqui(String downloadsPath, String picoId) async {
    _falhasCarregamentoReportadas.remove(picoId);
    try {
      final slug = ValidadorCaminhoConfinado.validarSlugPico(picoId);
      final pastaPico = ValidadorCaminhoConfinado.resolverCaminhoConfinado(
        downloadsPath,
        slug,
      );
      final canonicalFile = File('$pastaPico/compilado.binarypb');
      if (await canonicalFile.exists()) {
        final bytes = await canonicalFile.readAsBytes();
        return await _desserializarCroquiEmIsolate(bytes);
      }

      final legacyFile = File('$pastaPico/$slug.binarypb');
      if (await legacyFile.exists()) {
        await legacyFile.rename(canonicalFile.path);
        final bytes = await canonicalFile.readAsBytes();
        return await _desserializarCroquiEmIsolate(bytes);
      }
    } catch (e, stackTrace) {
      _falhasCarregamentoReportadas.add(picoId);
      AppLogger.instance.logError(
        'Erro ao carregar croqui local $picoId em $downloadsPath',
        error: e,
        stackTrace: stackTrace,
      );
    }
    return null;
  }

  static Future<Croqui> _desserializarCroquiEmIsolate(Uint8List bytes) async {
    final croqui = await Isolate.run(() => NormalizadorCroqui.deBuffer(bytes));
    // Marca a árvore desserializada no Expando do Isolate principal em O(N) leve sem realocar UIDs já normalizados.
    NormalizadorCroqui.normalizarCroqui(croqui);
    return croqui;
  }

  /// Verifica se o croqui do [picoId] está presente no diretório de downloads (canônico ou legado).
  Future<bool> verificarPicoBaixado(String downloadsPath, String picoId) async {
    try {
      final slug = ValidadorCaminhoConfinado.validarSlugPico(picoId);
      final pastaPico = ValidadorCaminhoConfinado.resolverCaminhoConfinado(
        downloadsPath,
        slug,
      );
      final canonicalFile = File('$pastaPico/compilado.binarypb');
      if (await canonicalFile.exists()) return true;

      final legacyFile = File('$pastaPico/$slug.binarypb');
      return await legacyFile.exists();
    } catch (_) {
      return false;
    }
  }

  /// Exclui a pasta do pico do armazenamento local retornando `true` quando o diretório existia e foi removido.
  Future<bool> excluirPico(String downloadsPath, String picoId) async {
    final res = await excluirPicoDetalhado(downloadsPath, picoId);
    return res.removeuFisicamente;
  }

  /// Exclui a pasta do pico distinguindo remoção física, diretório já ausente e falha real de I/O.
  Future<({bool removidoOuAusente, bool removeuFisicamente, bool teveErroIo})>
  excluirPicoDetalhado(String downloadsPath, String picoId) async {
    try {
      final slug = ValidadorCaminhoConfinado.validarSlugPico(picoId);
      final pastaPico = ValidadorCaminhoConfinado.resolverCaminhoConfinado(
        downloadsPath,
        slug,
      );
      final dir = Directory(pastaPico);
      if (await dir.exists()) {
        await dir.delete(recursive: true);
        AppLogger.instance.logInfo(
          '[GerenciadorArquivosLocais] Pasta do pico $slug excluída com sucesso.',
        );
        return (
          removidoOuAusente: true,
          removeuFisicamente: true,
          teveErroIo: false,
        );
      }
      return (
        removidoOuAusente: true,
        removeuFisicamente: false,
        teveErroIo: false,
      );
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        'Erro ao excluir pasta do pico $picoId',
        error: e,
        stackTrace: stackTrace,
      );
      return (
        removidoOuAusente: false,
        removeuFisicamente: false,
        teveErroIo: true,
      );
    }
  }
}
