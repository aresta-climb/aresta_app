// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

/// Este arquivo atua como o "Trabalhador" (Worker) responsável pela persistência local dos feedbacks.
/// Ele manipula a leitura, gravação, e sistema de travas (lock) no sistema de arquivos local.
library;

import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'tarefa_feedback.dart';
import '../firebase/app_logger.dart';

class FeedbackLocalRepository {
  /// Idade máxima de retenção (em dias) antes de o Garbage Collection remover
  /// arquivos pendentes da fila local para evitar crescimento ilimitado em disco.
  static const int diasRetencaoMaxima = 90;

  final Future<Directory> Function()? getSupportDirectoryOverride;

  FeedbackLocalRepository({this.getSupportDirectoryOverride});

  Future<Directory> getQueueDirectory() async {
    final Directory baseDir = getSupportDirectoryOverride != null
        ? await getSupportDirectoryOverride!()
        : await getApplicationSupportDirectory();
    return Directory(p.join(baseDir.path, 'feedback_queue'));
  }

  Future<void> performGarbageCollection() async {
    final queueDir = await getQueueDirectory();
    if (!queueDir.existsSync()) return;

    final now = DateTime.now();
    for (var fileEntity in queueDir.listSync()) {
      if (fileEntity is! File) continue;

      try {
        final lastModified = fileEntity.lastModifiedSync();
        final ageInMinutes = now.difference(lastModified).inMinutes;
        final ageInDays = now.difference(lastModified).inDays;

        // Garbage Collection: remove arquivos mais antigos que 90 dias com aviso auditável
        if (ageInDays >= diasRetencaoMaxima) {
          final ehArquivoMetadados =
              fileEntity.path.endsWith('.json') ||
              fileEntity.path.endsWith('.json.processing');
          try {
            fileEntity.deleteSync();
            if (ehArquivoMetadados) {
              AppLogger.instance.logAviso(
                '[FeedbackLocalRepository] Feedback expirado removido pelo GC após $diasRetencaoMaxima dias: ${p.basename(fileEntity.path)}',
                origem: 'feedback',
                acao: 'feedback_expirado_gc',
              );
            }
          } catch (_) {}
          continue;
        }

        // Crash Recovery: Destrava arquivos presos há mais de 15 min
        if (fileEntity.path.endsWith('.processing') && ageInMinutes >= 15) {
          final newPath = fileEntity.path.replaceAll('.processing', '');
          try {
            fileEntity.renameSync(newPath);
          } catch (_) {}
        }
      } catch (_) {
        // Ignora erros ao ler metadados do arquivo
      }
    }
  }

  Future<List<FeedbackTask>> lockAndGetPendingTasks() async {
    final queueDir = await getQueueDirectory();
    if (!queueDir.existsSync()) return [];

    final List<FeedbackTask> tasks = [];

    for (var fileEntity in queueDir.listSync()) {
      if (fileEntity is! File || !fileEntity.path.endsWith('.json')) continue;

      File processingFile;
      try {
        // RENAME ATÔMICO: Apenas 1 thread no universo conseguirá fazer isso sem erro.
        processingFile = fileEntity.renameSync('${fileEntity.path}.processing');
      } catch (_) {
        continue; // Outra thread pegou esse arquivo ou ele foi deletado. Pula pro próximo.
      }

      try {
        final jsonContent = jsonDecode(processingFile.readAsStringSync());

        // O usuário preferiu descartar sumariamente os feedbacks gerados
        // em versões anteriores à v0.0.24, que não possuíam id nos metadados.
        final feedbackId = jsonContent['metadata']?['feedbackId'];
        if (feedbackId == null) {
          try {
            processingFile.deleteSync();
            final oldId = jsonContent['id'];
            if (oldId != null) {
              final webpFile = File(p.join(queueDir.path, '$oldId.webp'));
              final pngFile = File(p.join(queueDir.path, '$oldId.png'));
              if (webpFile.existsSync()) webpFile.deleteSync();
              if (pngFile.existsSync()) pngFile.deleteSync();
            }
          } catch (_) {}
          continue; // Pula para o próximo arquivo
        }

        final webpFile = File(p.join(queueDir.path, '$feedbackId.webp'));
        final pngFile = File(p.join(queueDir.path, '$feedbackId.png'));
        final imageFile = webpFile.existsSync()
            ? webpFile
            : (pngFile.existsSync() ? pngFile : null);

        tasks.add(
          TarefaFeedback(
            arquivoProcessamento: processingFile,
            id: feedbackId,
            conteudoJson: jsonContent,
            arquivoScreenshot: imageFile,
          ),
        );
      } catch (e, stackTrace) {
        // Em caso de corrupção ou erro de parse, destrava para tentar novamente mais tarde
        AppLogger.instance.logError(
          'Erro ao processar feedback persistido em disco: ${processingFile.path}',
          error: e,
          stackTrace: stackTrace,
        );
        unlockTask(processingFile);
      }
    }

    return tasks;
  }

  void unlockTask(File processingFile) {
    try {
      if (processingFile.existsSync()) {
        processingFile.renameSync(
          processingFile.path.replaceAll('.processing', ''),
        );
      }
    } catch (_) {}
  }

  /// Conta quantos feedbacks aguardam envio (arquivos `.json` ou `.json.processing`)
  /// na fila persistente local.
  Future<int> contarPendentes() async {
    final queueDir = await getQueueDirectory();
    if (!queueDir.existsSync()) return 0;

    var total = 0;
    for (final fileEntity in queueDir.listSync()) {
      if (fileEntity is File &&
          (fileEntity.path.endsWith('.json') ||
              fileEntity.path.endsWith('.json.processing'))) {
        total++;
      }
    }
    return total;
  }

  void completeTask(FeedbackTask task) {
    try {
      if (task.processingFile.existsSync()) {
        task.processingFile.deleteSync();
      }
      if (task.arquivoScreenshot != null && task.arquivoScreenshot!.existsSync()) {
        task.arquivoScreenshot!.deleteSync();
      }
    } catch (_) {}
  }
}
