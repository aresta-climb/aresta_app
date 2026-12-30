// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

/// Este arquivo atua como o 'Trabalhador' (Worker) da Fila.
/// Fornece uma API simplificada para adicionar novos feedbacks à fila de persistência local.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:workmanager/workmanager.dart';

import '../../data/modelos/metadados_feedback.dart';
import '../firebase/app_logger.dart';
import 'compressor_imagem.dart';

/// Serviço responsável por gerenciar a persistência local (fila) de feedbacks
/// antes deles serem despachados pelo `FeedbackOrchestrator`.
///
/// **Arquitetura (File-System Queue):**
/// Ao invés de usar `SharedPreferences` que é propenso a falhas de concorrência e
/// corrupção, este serviço grava cada feedback como um conjunto de arquivos individuais
/// (`.json` e `.webp`/`.png`) num diretório isolado gerado via `getApplicationSupportDirectory()`.
/// O Sistema Operacional garante que este diretório não seja apagado aleatoriamente para
/// liberar cache.
class FeedbackQueueService {
  /// Override opcional para injeção de dependência do diretório base em testes unitários.
  final Future<Directory> Function()? getSupportDirectoryOverride;

  /// Compressor de imagens nativo com suporte a WebP e fallback automático para PNG.
  final CompressorImagem compressorImagem;

  /// Instância opcional do [Workmanager] para injeção da fronteira nativa em testes.
  final Workmanager? workmanager;

  /// Nome da pasta dedicada exclusivamente para a fila de feedbacks.
  static const String queueDirectoryName = 'feedback_queue';

  /// Nome da tarefa registrada no Workmanager para despachar o feedback.
  static const String sendTaskName = 'send_feedback_task';

  /// Identificador único canônico da tarefa de contingência no Workmanager,
  /// permitindo substituição idempotente e cancelamento quando a fila esvazia em primeiro plano.
  static const String uniqueTaskName = 'send_feedback_queue_task';

  /// Atraso inicial da tarefa de contingência no Workmanager.
  ///
  /// Mantido acima do timeout de primeiro plano do App Check e do upload HTTP para evitar
  /// que o WorkManager suba uma segunda `FlutterEngine` colidindo com a entrega imediata
  /// (e evitando que o teardown dessa engine secundária limpe o contexto nativo do Sentry).
  static const Duration atrasoInicialContingencia = Duration(minutes: 2);

  /// Construtor que aceita injeção de dependências de fronteira para testes.
  FeedbackQueueService({
    this.getSupportDirectoryOverride,
    this.workmanager,
    CompressorImagem? compressorImagem,
  }) : compressorImagem = compressorImagem ?? const CompressorImagem();

  /// Retorna o diretório base da fila, criando-o se não existir.
  Future<Directory> _getQueueDirectory() async {
    final Directory baseDir = getSupportDirectoryOverride != null
        ? await getSupportDirectoryOverride!()
        : await getApplicationSupportDirectory();

    final queueDir = Directory(p.join(baseDir.path, queueDirectoryName));
    if (!queueDir.existsSync()) {
      await queueDir.create(recursive: true);
    }
    return queueDir;
  }

  /// Salva um novo feedback localmente e agenda o seu envio no background.
  ///
  /// 1. Gera um UUID único para esta ocorrência de feedback.
  /// 2. Comprime a imagem ([screenshot]) para `.webp` (ou `.png` em fallback gracioso).
  /// 3. Salva os metadados como `UUID.json` no mesmo diretório.
  /// 4. Dispara/Agenda uma task `send_feedback_task` no Workmanager.
  ///
  /// O Workmanager é agendado com a política nativa de **Backoff Exponencial**.
  /// Caso haja falhas de rede no envio, o sistema tentará novamente em 10s, 20s, 40s
  /// até atingir o limite do SO (aprox. 5 horas), e continuará indefinidamente.
  Future<void> enqueueFeedback({
    required String description,
    required Uint8List screenshot,
    required FeedbackMetadata metadata,
  }) async {
    final uuid = metadata.feedbackId;
    final queueDir = await _getQueueDirectory();

    // 1. Comprimir e salvar a imagem (.webp ou .png) sem bloquear o UI Isolate
    final resultado = await compressorImagem.comprimirParaWebp(screenshot);
    final File imageFile = File(p.join(queueDir.path, '$uuid.${resultado.extensao}'));
    await imageFile.writeAsBytes(resultado.bytes);

    // 2. Criar e salvar o arquivo .json atômico correspondente
    final Map<String, dynamic> feedbackData = {
      'description': description,
      'metadata': metadata.toJson(),
      'timestamp': metadata.submittedAtTimestamp,
      'formatoImagem': resultado.formato,
    };

    final File jsonFile = File(p.join(queueDir.path, '$uuid.json'));
    await jsonFile.writeAsString(jsonEncode(feedbackData));

    // 3. Agendar o envio via Workmanager com tarefa única e Backoff Exponencial
    try {
      final agendador = workmanager ?? Workmanager();
      await agendador.registerOneOffTask(
        uniqueTaskName,
        sendTaskName,
        initialDelay: atrasoInicialContingencia,
        constraints: Constraints(networkType: NetworkType.connected),
        existingWorkPolicy: ExistingWorkPolicy.replace,
        backoffPolicy: BackoffPolicy.exponential,
        backoffPolicyDelay: const Duration(minutes: 1),
      );
    } catch (e, stackTrace) {
      AppLogger.instance.logError(
        '[FeedbackQueueService] Falha ao agendar envio no Workmanager',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Cancela a tarefa de contingência pendente no Workmanager quando a fila local
  /// já foi esvaziada em primeiro plano, evitando inicialização redundante em segundo plano.
  Future<void> cancelarAgendamento() async {
    try {
      final agendador = workmanager ?? Workmanager();
      await agendador.cancelByUniqueName(uniqueTaskName);
    } catch (e) {
      AppLogger.instance.logAviso(
        '[FeedbackQueueService] Falha ao cancelar tarefa redundante no Workmanager: $e',
        origem: 'feedback',
        acao: 'falha_cancelar_workmanager',
      );
    }
  }
}
