// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../../../aresta_api/proto/generated/croqui.pb.dart';
import '../../../utils/construtor_caminho_trajeto.dart';
import '../../../utils/validador_caminho_confinado.dart';
import '../../firebase/app_logger.dart';
import '../../http/sync_service.dart';
import '../../repositorio_dataset.dart';
import '../modelos/metadados_indice.dart';

/// Resultado estruturado de uma operação de exclusão em lote de croquis offline (PMA-0063).
class ResultadoExclusaoLoteCroquis {
  /// Conjunto de identificadores cujas pastas foram efetivamente removidas (ou já estavam ausentes).
  final Set<String> idsExcluidos;

  /// Conjunto de identificadores ignorados por estarem com download ou commit de sincronização em voo.
  final Set<String> idsIgnoradosEmDownload;

  /// Conjunto de identificadores cuja remoção falhou por erro real de sistema de arquivos.
  final Set<String> idsComFalha;

  /// Cria o resumo imutável de exclusão em lote.
  const ResultadoExclusaoLoteCroquis({
    required this.idsExcluidos,
    required this.idsIgnoradosEmDownload,
    required this.idsComFalha,
  });

  /// Indica se ao menos um item foi excluído na operação.
  bool get teveExclusao => idsExcluidos.isNotEmpty;

  /// Indica se todos os itens solicitados foram excluídos sem bloqueios nem falhas de I/O.
  bool get sucessoTotal =>
      idsComFalha.isEmpty && idsIgnoradosEmDownload.isEmpty;
}

/// Coordenador modular de resolução leve de tamanho e exclusão individual/em lote
/// de croquis salvos offline (PMA-0063).
///
/// Reaproveita em `O(1)` os tamanhos pré-computados do índice em memória (somando apenas
/// os pacotes `*.binarypb` efetivados na subpasta opcional `traducoes/` quando `tamanhoBytes > 0`,
/// sem varrer fotos) e executa remoções em lote com notificação única coalescida.
abstract final class GerenciadorArmazenamentoLoteCroquis {
  /// Soma assincronamente apenas os arquivos `.binarypb` efetivados (ignorando `.tmp`)
  /// dentro de `$downloadsPath/<slug>/traducoes/` para cada `cragId`.
  static Future<Map<String, int>> medirBytesTraducoesLocaisEfetivadas(
    String downloadsPath,
    Iterable<String> cragIds,
  ) async {
    final resultado = <String, int>{};
    for (final id in cragIds) {
      try {
        final slug = ValidadorCaminhoConfinado.validarSlugPico(id);
        final pastaPico = ValidadorCaminhoConfinado.resolverCaminhoConfinado(
          downloadsPath,
          slug,
        );
        final dirTraducoes = Directory('$pastaPico/traducoes');
        if (!await dirTraducoes.exists()) {
          resultado[id] = 0;
          continue;
        }
        var soma = 0;
        await for (final entidade in dirTraducoes.list(followLinks: false)) {
          if (entidade is File &&
              entidade.path.toLowerCase().endsWith('.binarypb')) {
            soma += await entidade.length();
          }
        }
        resultado[id] = soma;
      } catch (e, stackTrace) {
        AppLogger.instance.logError(
          '[GerenciadorArmazenamentoLoteCroquis] Falha ao medir traduções locais de $id',
          error: e,
          stackTrace: stackTrace,
        );
        resultado[id] = 0;
      }
    }
    return resultado;
  }

  /// Resolve o tamanho total em bytes por croqui salvo em [dataset].
  ///
  /// Retorna estritamente `null` quando o índice não possui `tamanhoBytes > 0`
  /// (mesmo que exista pasta `traducoes/`), impedindo tamanhos parciais ou `0,0 MB` fabricados.
  static Future<Map<String, int?>> resolverTamanhoBytesCroquisSalvos({
    required ConjuntoDadosCroqui? dataset,
    required String downloadsPath,
  }) async {
    if (dataset == null) return const <String, int?>{};

    final basePorId = <String, int?>{};
    final metaPorId = <String, MetadadosIndice>{
      for (final m in dataset.metadadosDisponiveis) m.id: m,
    };

    for (final pico in dataset.picosBaixados) {
      final bytesPico =
          pico.tamanhoBytes ??
          pico.estatisticas?.tamanhoDownloadBytes ??
          metaPorId[pico.id]?.tamanhoDownloadBytes;
      basePorId[pico.id] = (bytesPico != null && bytesPico > 0)
          ? bytesPico
          : null;
    }

    final idsComBasePositiva = basePorId.entries
        .where((e) => e.value != null)
        .map((e) => e.key)
        .toList(growable: false);
    final traducoesPorId = idsComBasePositiva.isEmpty
        ? const <String, int>{}
        : await medirBytesTraducoesLocaisEfetivadas(
            downloadsPath,
            idsComBasePositiva,
          );

    return <String, int?>{
      for (final entry in basePorId.entries)
        entry.key: entry.value == null
            ? null
            : entry.value! + (traducoesPorId[entry.key] ?? 0),
    };
  }

  /// Executa a exclusão individual de [id] respeitando bloqueio de [downloadsEmAndamento].
  static Future<bool> executarExclusaoIndividual({
    required String id,
    required Set<String> downloadsEmAndamento,
    required String docsPath,
    required String downloadsPath,
    required Croqui? croquiEmMemoria,
    required GerenciadorArquivosLocais gerenciadorArquivosLocais,
    required GerenciadorPrioridadePicos gerenciadorPrioridade,
    required GerenciadorSessaoOnline gerenciadorSessaoOnline,
    required GerenciadorTraducaoCroqui gerenciadorTraducao,
    required Future<void> Function(String id)? removerArtefatosDinamicosPico,
    required Future<void> Function() atualizarDatasetAtivo,
  }) async {
    if (downloadsEmAndamento.contains(id)) {
      return false;
    }
    final localCroqui =
        croquiEmMemoria ??
        await gerenciadorArquivosLocais.carregarCroqui(downloadsPath, id);
    final sucesso = await gerenciadorArquivosLocais.excluirPico(
      downloadsPath,
      id,
    );
    if (!sucesso) return false;

    if (localCroqui != null) {
      gerenciadorSessaoOnline.registrarCroquiOnline(id, localCroqui);
    }
    gerenciadorTraducao.removerCachePico(id);
    await _limparDinamicoSeguro(id, removerArtefatosDinamicosPico);
    await gerenciadorPrioridade.removerPicosDaPrioridade(docsPath, {id});
    ConstrutorCaminhoTrajeto.limparCache();
    await atualizarDatasetAtivo();
    return true;
  }

  /// Executa a exclusão em lote coalescida de [idsSelecionados] 100% offline.
  ///
  /// Nunca desserializa binários do disco antes de apagar, ignora [downloadsEmAndamento],
  /// limpa passivamente o cache de traduções, atualiza `recent_picos.yaml` uma única vez
  /// e invoca [atualizarDatasetAtivo] no máximo uma vez ao final.
  static Future<ResultadoExclusaoLoteCroquis> executarExclusaoEmLote({
    required Set<String> idsSelecionados,
    required Set<String> downloadsEmAndamento,
    required String docsPath,
    required String downloadsPath,
    required Map<String, Croqui> croquisEmMemoria,
    required GerenciadorArquivosLocais gerenciadorArquivosLocais,
    required GerenciadorPrioridadePicos gerenciadorPrioridade,
    required GerenciadorSessaoOnline gerenciadorSessaoOnline,
    required GerenciadorTraducaoCroqui gerenciadorTraducao,
    required Future<void> Function(String id)? removerArtefatosDinamicosPico,
    required Future<void> Function() atualizarDatasetAtivo,
  }) async {
    final idsExcluidos = <String>{};
    final idsIgnorados = <String>{};
    final idsComFalha = <String>{};

    for (final id in idsSelecionados) {
      if (downloadsEmAndamento.contains(id)) {
        idsIgnorados.add(id);
        continue;
      }
      final res = await gerenciadorArquivosLocais.excluirPicoDetalhado(
        downloadsPath,
        id,
      );
      if (res.teveErroIo) {
        idsComFalha.add(id);
        continue;
      }
      idsExcluidos.add(id);
      final croquiMemoria = croquisEmMemoria[id];
      if (croquiMemoria != null) {
        gerenciadorSessaoOnline.registrarCroquiOnline(id, croquiMemoria);
      }
      gerenciadorTraducao.removerCachePico(id);
      await _limparDinamicoSeguro(id, removerArtefatosDinamicosPico);
    }

    if (idsExcluidos.isNotEmpty) {
      await gerenciadorPrioridade.removerPicosDaPrioridade(
        docsPath,
        idsExcluidos,
      );
      ConstrutorCaminhoTrajeto.limparCache();
      await atualizarDatasetAtivo();
    }

    return ResultadoExclusaoLoteCroquis(
      idsExcluidos: Set<String>.unmodifiable(idsExcluidos),
      idsIgnoradosEmDownload: Set<String>.unmodifiable(idsIgnorados),
      idsComFalha: Set<String>.unmodifiable(idsComFalha),
    );
  }

  /// Fachada de exclusão individual para [DatasetRepository].
  static Future<bool> excluirNoRepositorio({
    required DatasetRepository repositorio,
    required String id,
    required Set<String>? downloadsEmAndamento,
    required Future<void> Function() atualizarDatasetAtivo,
  }) async {
    final directory = await getApplicationDocumentsDirectory();
    final dinamico = repositorio.syncDinamicoService;
    return executarExclusaoIndividual(
      id: id,
      downloadsEmAndamento:
          downloadsEmAndamento ??
          SyncService.instance?.downloadingCrags.value.keys.toSet() ??
          const <String>{},
      docsPath: directory.path,
      downloadsPath: repositorio.editorDeCroqui.downloadsPath(directory.path),
      croquiEmMemoria: repositorio.activeDataset.value?.picosBaixados
          .where((p) => p.id == id && p.croqui != null)
          .firstOrNull
          ?.croqui,
      gerenciadorArquivosLocais: repositorio.gerenciadorArquivosLocais,
      gerenciadorPrioridade: repositorio.gerenciadorPrioridade,
      gerenciadorSessaoOnline: repositorio.gerenciadorSessaoOnline,
      gerenciadorTraducao: repositorio.gerenciadorTraducao,
      removerArtefatosDinamicosPico:
          (dinamico != null &&
              !repositorio.editorDeCroqui.isExperimentalMode.value)
          ? dinamico.removerArtefatosOfflinePico
          : null,
      atualizarDatasetAtivo: atualizarDatasetAtivo,
    );
  }

  /// Fachada de medição leve de espaço ocupado para [DatasetRepository].
  static Future<Map<String, int?>> obterTamanhoNoRepositorio(
    DatasetRepository repositorio,
  ) async {
    final directory = await getApplicationDocumentsDirectory();
    return resolverTamanhoBytesCroquisSalvos(
      dataset: repositorio.activeDataset.value,
      downloadsPath: repositorio.editorDeCroqui.downloadsPath(directory.path),
    );
  }

  /// Fachada de exclusão em lote coalescida para [DatasetRepository].
  static Future<ResultadoExclusaoLoteCroquis> excluirLoteNoRepositorio({
    required DatasetRepository repositorio,
    required Set<String> idsSelecionados,
    required Set<String>? downloadsEmAndamento,
    required Future<void> Function() atualizarDatasetAtivo,
  }) async {
    final directory = await getApplicationDocumentsDirectory();
    final dinamico = repositorio.syncDinamicoService;
    return executarExclusaoEmLote(
      idsSelecionados: idsSelecionados,
      downloadsEmAndamento:
          downloadsEmAndamento ??
          SyncService.instance?.downloadingCrags.value.keys.toSet() ??
          const <String>{},
      docsPath: directory.path,
      downloadsPath: repositorio.editorDeCroqui.downloadsPath(directory.path),
      croquisEmMemoria: <String, Croqui>{
        for (final p
            in repositorio.activeDataset.value?.picosBaixados ??
                const <ResumoPico>[])
          if (p.croqui != null) p.id: p.croqui!,
      },
      gerenciadorArquivosLocais: repositorio.gerenciadorArquivosLocais,
      gerenciadorPrioridade: repositorio.gerenciadorPrioridade,
      gerenciadorSessaoOnline: repositorio.gerenciadorSessaoOnline,
      gerenciadorTraducao: repositorio.gerenciadorTraducao,
      removerArtefatosDinamicosPico:
          (dinamico != null &&
              !repositorio.editorDeCroqui.isExperimentalMode.value)
          ? dinamico.removerArtefatosOfflinePico
          : null,
      atualizarDatasetAtivo: atualizarDatasetAtivo,
    );
  }

  static Future<void> _limparDinamicoSeguro(
    String id,
    Future<void> Function(String id)? removerArtefatosDinamicosPico,
  ) async {
    if (removerArtefatosDinamicosPico == null) return;
    try {
      await removerArtefatosDinamicosPico(id);
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        '[DatasetRepo] Falha ao remover artefatos dinâmicos offline do pico $id',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }
}
