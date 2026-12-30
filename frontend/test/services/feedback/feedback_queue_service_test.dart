// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/modelos/metadados_feedback.dart';
import 'package:frontend/services/feedback/compressor_imagem.dart';
import 'package:frontend/services/feedback/feedback_queue_service.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:workmanager/workmanager.dart';

import '../../fakes/app_logger_fake.dart';
import '../../fakes/path_provider_platform_fake.dart';
import '../../fakes/workmanager_fake.dart';

void main() {
  group('FeedbackQueueService', () {
    late Directory tempDir;
    late WorkmanagerFake workmanagerFake;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp(
        'feedback_test_support_dir',
      );
      workmanagerFake = WorkmanagerFake();
    });

    tearDown(() async {
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    });

    test(
      'adiciona feedback criando arquivos json e png individualmente e agenda backoff',
      () async {
        final service = FeedbackQueueService(
          getSupportDirectoryOverride: () async => tempDir,
          workmanager: workmanagerFake,
        );

        final screenshot = Uint8List.fromList([1, 2, 3, 4, 5]);
        final metadata = const FeedbackMetadata(
          os: 'ios',
          appVersion: '1.0.0',
          feedbackId: 'test-uuid',
          submittedAt: '16 de junho de 2026 às 21:00:00 (GMT-3)',
          submittedAtTimestamp: '2026-06-16T21:00:00.000-03:00',
          navigationTree: 'unknown',
          appInstanceId: 'unknown',
          osVersion: 'unknown',
          deviceModel: 'unknown',
          screenSize: 'unknown',
          deviceOrientation: 'unknown',
          isDarkMode: 'unknown',
          connectivity: 'unknown',
        );

        await service.enqueueFeedback(
          description: 'Test bug',
          screenshot: screenshot,
          metadata: metadata,
        );

        // Verifica se a pasta feedback_queue foi criada
        final queueDir = Directory('${tempDir.path}/feedback_queue');
        expect(queueDir.existsSync(), isTrue);

        final files = queueDir.listSync();
        expect(files.length, 2, reason: 'Deve haver um arquivo JSON e um PNG');

        // Localiza o JSON e o PNG
        File? jsonFile;
        File? pngFile;
        for (var file in files) {
          if (file.path.endsWith('.json')) jsonFile = file as File;
          if (file.path.endsWith('.png')) pngFile = file as File;
        }

        expect(jsonFile, isNotNull);
        expect(pngFile, isNotNull);

        // O UUID (nome base) deve ser o mesmo
        final basenameJson = jsonFile!.path
            .split(Platform.pathSeparator)
            .last
            .replaceAll('.json', '');
        final basenamePng = pngFile!.path
            .split(Platform.pathSeparator)
            .last
            .replaceAll('.png', '');
        expect(basenameJson, basenamePng);

        // Verifica conteúdo do PNG
        expect(pngFile.readAsBytesSync(), [1, 2, 3, 4, 5]);

        // Verifica conteúdo do JSON
        final jsonContent = jsonDecode(jsonFile.readAsStringSync());
        expect(jsonContent['metadata']['feedbackId'], basenameJson);
        expect(jsonContent['description'], 'Test bug');
        expect(jsonContent['metadata']['os'], 'ios');
        expect(jsonContent['metadata']['tipo_feedback'], 'app');
        expect(jsonContent['timestamp'], '2026-06-16T21:00:00.000-03:00');

        // Verifica registro do Workmanager com tarefa única canônica e ExistingWorkPolicy.replace
        expect(workmanagerFake.tarefasUnicasRegistradas, hasLength(1));
        final tarefa = workmanagerFake.tarefasUnicasRegistradas.single;
        expect(tarefa.nomeUnico, FeedbackQueueService.uniqueTaskName);
        expect(tarefa.nomeTarefa, 'send_feedback_task');
        expect(
          FeedbackQueueService.atrasoInicialContingencia,
          const Duration(minutes: 2),
        );
        expect(
          tarefa.atrasoInicial,
          FeedbackQueueService.atrasoInicialContingencia,
        );
        expect(tarefa.restricoes?.networkType, NetworkType.connected);
        expect(tarefa.politicaExistente, ExistingWorkPolicy.replace);
        expect(tarefa.politicaBackoff, BackoffPolicy.exponential);
        expect(tarefa.atrasoBackoff, const Duration(minutes: 1));
      },
    );

    test(
      'salva imagem como .webp quando CompressorImagem comprime com sucesso',
      () async {
        final bytesOriginais = Uint8List.fromList([1, 2, 3]);
        final bytesWebp = Uint8List.fromList([82, 73, 70, 70, 87, 69, 66, 80]); // RIFF...WEBP

        final compressorMock = CompressorImagem(
          compressaoNativaOverride: (bytes, {minHeight = 1920, minWidth = 1080, quality = 80}) async {
            return bytesWebp;
          },
        );

        final service = FeedbackQueueService(
          getSupportDirectoryOverride: () async => tempDir,
          compressorImagem: compressorMock,
          workmanager: workmanagerFake,
        );

        const metadata = FeedbackMetadata(
          os: 'android',
          appVersion: '1.0.0',
          feedbackId: 'test-webp-uuid',
          submittedAt: '16 de junho de 2026',
          submittedAtTimestamp: '2026-06-16T21:00:00.000-03:00',
          navigationTree: 'unknown',
          appInstanceId: 'unknown',
          osVersion: 'unknown',
          deviceModel: 'unknown',
          screenSize: 'unknown',
          deviceOrientation: 'unknown',
          isDarkMode: 'unknown',
          connectivity: 'unknown',
        );

        await service.enqueueFeedback(
          description: 'Feedback com WebP',
          screenshot: bytesOriginais,
          metadata: metadata,
        );

        final queueDir = Directory('${tempDir.path}/feedback_queue');
        final webpFile = File('${queueDir.path}/test-webp-uuid.webp');
        final jsonFile = File('${queueDir.path}/test-webp-uuid.json');

        expect(webpFile.existsSync(), isTrue);
        expect(webpFile.readAsBytesSync(), equals(bytesWebp));
        expect(jsonFile.existsSync(), isTrue);

        final jsonContent = jsonDecode(jsonFile.readAsStringSync());
        expect(jsonContent['formatoImagem'], 'webp');
      },
    );

    test(
      'registra erro no AppLogger e preserva arquivos locais quando Workmanager falha ao agendar',
      () async {
        final loggerFake = AppLoggerFake();
        AppLogger.instance = loggerFake;
        addTearDown(AppLogger.resetForTesting);

        final erroEsperado = StateError('falha simulada no agendamento nativo');
        workmanagerFake.erroAoRegistrar = erroEsperado;

        final bytesWebp = Uint8List.fromList([82, 73, 70, 70, 87, 69, 66, 80]);
        final service = FeedbackQueueService(
          getSupportDirectoryOverride: () async => tempDir,
          compressorImagem: CompressorImagem(
            compressaoNativaOverride: (
              bytes, {
              minHeight = 1920,
              minWidth = 1080,
              quality = 80,
            }) async => bytesWebp,
          ),
          workmanager: workmanagerFake,
        );

        const metadata = FeedbackMetadata(
          os: 'linux',
          appVersion: '1.0.0',
          feedbackId: 'test-erro-wm-uuid',
          submittedAt: '16 de junho de 2026',
          submittedAtTimestamp: '2026-06-16T21:00:00.000-03:00',
          navigationTree: 'unknown',
          appInstanceId: 'unknown',
          osVersion: 'unknown',
          deviceModel: 'unknown',
          screenSize: 'unknown',
          deviceOrientation: 'unknown',
          isDarkMode: 'unknown',
          connectivity: 'unknown',
        );

        await service.enqueueFeedback(
          description: 'Feedback mesmo com falha no Workmanager',
          screenshot: Uint8List.fromList([9, 8, 7]),
          metadata: metadata,
        );

        final queueDir = Directory('${tempDir.path}/feedback_queue');
        expect(File('${queueDir.path}/test-erro-wm-uuid.json').existsSync(), isTrue);
        expect(File('${queueDir.path}/test-erro-wm-uuid.webp').existsSync(), isTrue);

        expect(loggerFake.recordedErrors, hasLength(1));
        expect(
          loggerFake.recordedErrors.single['contextMessage'],
          '[FeedbackQueueService] Falha ao agendar envio no Workmanager',
        );
        expect(loggerFake.recordedErrors.single['error'], same(erroEsperado));
        expect(loggerFake.recordedErrors.single['stackTrace'], isA<StackTrace>());
      },
    );

    test(
      'cancelarAgendamento cancela tarefa única no Workmanager e registra logAviso se falhar',
      () async {
        final loggerFake = AppLoggerFake();
        AppLogger.instance = loggerFake;
        addTearDown(AppLogger.resetForTesting);

        final service = FeedbackQueueService(
          getSupportDirectoryOverride: () async => tempDir,
          workmanager: workmanagerFake,
        );

        await service.cancelarAgendamento();
        expect(
          workmanagerFake.nomesUnicosCancelados,
          [FeedbackQueueService.uniqueTaskName],
        );
        expect(loggerFake.recordedWarnings, isEmpty);

        workmanagerFake.erroAoCancelar = StateError('plugin indisponivel');
        await service.cancelarAgendamento();
        expect(loggerFake.recordedStructuredWarnings, hasLength(1));
        expect(
          loggerFake.recordedStructuredWarnings.single['acao'],
          'falha_cancelar_workmanager',
        );
      },
    );

    test(
      'usa getApplicationSupportDirectory padrão quando getSupportDirectoryOverride não é informado',
      () async {
        PathProviderPlatform.instance = PathProviderPlatformFake(tempDir.path);
        final service = FeedbackQueueService(workmanager: workmanagerFake);
        const metadata = FeedbackMetadata(
          os: 'android',
          appVersion: '1.0.0',
          feedbackId: 'uuid-support-padrao',
          submittedAt: '30 de dezembro de 2026',
          submittedAtTimestamp: '2026-12-30T00:00:00.000-03:00',
          navigationTree: 'Home',
          appInstanceId: 'inst',
          osVersion: '15',
          deviceModel: 'Pixel',
          screenSize: '400x800',
          deviceOrientation: 'portrait',
          isDarkMode: 'true',
          connectivity: 'wifi',
        );

        await service.enqueueFeedback(
          description: 'Teste support dir padrão',
          screenshot: Uint8List.fromList([1, 2]),
          metadata: metadata,
        );

        expect(
          File('${tempDir.path}/feedback_queue/uuid-support-padrao.json')
              .existsSync(),
          isTrue,
        );
      },
    );
  });
}
