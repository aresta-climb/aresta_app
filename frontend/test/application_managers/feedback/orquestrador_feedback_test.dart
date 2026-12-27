// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/application_managers/feedback/orquestrador_feedback.dart';
import 'package:frontend/services/feedback/feedback_network_service.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/services/firebase/validador_app.dart';
import 'package:frontend/services/http/cliente_http_aresta.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import '../../fakes/cliente_http_feedback_fake.dart';
import '../../fakes/firebase_app_check_fake.dart';
import '../../fakes/app_logger_fake.dart';
import '../../fakes/telemetria_service_fake.dart';

class _PathProviderTempFake extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  final String caminhoBase;
  _PathProviderTempFake(this.caminhoBase);

  @override
  Future<String?> getApplicationDocumentsPath() async => '$caminhoBase/docs';
  @override
  Future<String?> getApplicationSupportPath() async => caminhoBase;
  @override
  Future<String?> getTemporaryPath() async => '$caminhoBase/temp';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('FeedbackOrchestrator (Fila Persistente e Atestação App Check)', () {
    late ClienteHttpFeedbackFake clienteHttpFake;
    late FirebaseAppCheckFake appCheckFake;
    late TelemetriaServiceFake mockTelemetry;
    late AppLoggerFake mockLogger;
    late Directory tempDir;
    late Directory queueDir;

    setUp(() async {
      clienteHttpFake = ClienteHttpFeedbackFake();
      appCheckFake = FirebaseAppCheckFake(tokenParaRetornar: 'valid-token');
      AppCheckService.instance.debugAppCheck = appCheckFake;
      mockTelemetry = TelemetriaServiceFake();
      TelemetryService.instance = mockTelemetry;
      mockLogger = AppLoggerFake();
      AppLogger.instance = mockLogger;
      tempDir = await Directory.systemTemp.createTemp('worker_test');
      PathProviderPlatform.instance = _PathProviderTempFake(tempDir.path);
      queueDir = Directory('${tempDir.path}/feedback_queue');
      await queueDir.create();
    });

    tearDown(() async {
      AppCheckService.instance.debugAppCheck = null;
      TelemetryService.resetForTesting();
      AppLogger.resetForTesting();
      FeedbackOrchestrator.debugIsConfiguredOverride = null;
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    });

    File criarArquivosFeedback(
      String id, {
      bool isProcessing = false,
      Map<String, dynamic>? metadadosExtras,
    }) {
      File('${queueDir.path}/$id.png').writeAsBytesSync([1, 2, 3]);

      final ext = isProcessing ? '.json.processing' : '.json';
      final jsonFile = File('${queueDir.path}/$id$ext');
      jsonFile.writeAsStringSync(
        jsonEncode({
          'id': id,
          'description': 'bug $id',
          'metadata': {
            'os': 'android',
            'feedbackId': id,
            ...?metadadosExtras,
          },
          'timestamp': DateTime.now().toIso8601String(),
        }),
      );

      return jsonFile;
    }

    test(
      'isConfigured retorna true por padrão e respeita debugIsConfiguredOverride',
      () {
        expect(FeedbackOrchestrator.isConfigured, isTrue);

        FeedbackOrchestrator.debugIsConfiguredOverride = false;
        expect(FeedbackOrchestrator.isConfigured, isFalse);

        FeedbackOrchestrator.debugIsConfiguredOverride = true;
        expect(FeedbackOrchestrator.isConfigured, isTrue);

        FeedbackOrchestrator.debugIsConfiguredOverride = null;
        expect(FeedbackOrchestrator.isConfigured, isTrue);
      },
    );

    test(
      'processa fila com sucesso usando AppCheckService padrão e limpa arquivos da fila',
      () async {
        appCheckFake.tokenParaRetornar = 'test-app-check-jwt';
        criarArquivosFeedback('uuid-1');

        final result = await FeedbackOrchestrator.processFeedbackQueue(
          client: ClienteHttpAresta.paraTestes(clienteHttpFake),
          getSupportDirectoryOverride: () async => tempDir,
          dispatcher: 'connectivity_plus',
          isDebugModeOverride: false,
        );

        expect(result, isTrue);
        expect(queueDir.listSync(), isEmpty);
        expect(clienteHttpFake.requisicoesMultipart, hasLength(1));

        final request = clienteHttpFake.requisicoesMultipart.single;
        expect(request.headers['X-Firebase-AppCheck'], 'test-app-check-jwt');
        final metadata = jsonDecode(request.fields['metadata']!);
        expect(metadata['dispatcher'], 'connectivity_plus');
        expect(metadata['feedbackId'], 'uuid-1');
      },
    );

    test(
      'anexa indice_file e croqui_file a partir de downloads permanentes, formato legado ou temp_cache',
      () async {
        final docsDir = Directory('${tempDir.path}/documents')..createSync();
        final tempCacheRoot = Directory('${tempDir.path}/temp')..createSync();
        File('${docsDir.path}/indice.binarypb').writeAsBytesSync([1, 2, 3]);

        // 1. Caminho permanente compilado.binarypb
        Directory('${docsDir.path}/downloads/pico_perm')
            .createSync(recursive: true);
        File('${docsDir.path}/downloads/pico_perm/compilado.binarypb')
            .writeAsBytesSync([4, 5, 6]);
        criarArquivosFeedback(
          'uuid-perm',
          metadadosExtras: {'croqui_id': 'pico_perm'},
        );

        await FeedbackOrchestrator.processFeedbackQueue(
          client: ClienteHttpAresta.paraTestes(clienteHttpFake),
          getSupportDirectoryOverride: () async => tempDir,
          getDocumentsDirectoryOverride: () async => docsDir,
          getTemporaryDirectoryOverride: () async => tempCacheRoot,
          isDebugModeOverride: false,
        );

        expect(
          clienteHttpFake.requisicoesMultipart.last.files
              .map((f) => f.field)
              .toList(),
          containsAll(['screenshot', 'indice_file', 'croqui_file']),
        );

        // 2. Caminho legado <croquiId>.binarypb
        Directory('${docsDir.path}/downloads/pico_legado')
            .createSync(recursive: true);
        File('${docsDir.path}/downloads/pico_legado/pico_legado.binarypb')
            .writeAsBytesSync([7, 8]);
        criarArquivosFeedback(
          'uuid-legado',
          metadadosExtras: {'croquiId': 'pico_legado'},
        );

        await FeedbackOrchestrator.processFeedbackQueue(
          client: ClienteHttpAresta.paraTestes(clienteHttpFake),
          getSupportDirectoryOverride: () async => tempDir,
          getDocumentsDirectoryOverride: () async => docsDir,
          getTemporaryDirectoryOverride: () async => tempCacheRoot,
          isDebugModeOverride: false,
        );
        expect(
          clienteHttpFake.requisicoesMultipart.last.files
              .map((f) => f.field),
          contains('croqui_file'),
        );

        // 3. Caminho em temp_cache com hash esperado e sem hash
        Directory('${tempCacheRoot.path}/temp_cache/pico_hash')
            .createSync(recursive: true);
        File('${tempCacheRoot.path}/temp_cache/pico_hash/compilado.binarypb.abc')
            .writeAsBytesSync([9]);
        criarArquivosFeedback(
          'uuid-hash',
          metadadosExtras: {
            'croqui_id': 'pico_hash',
            'croqui_sha256_esperado': 'abc',
          },
        );

        await FeedbackOrchestrator.processFeedbackQueue(
          client: ClienteHttpAresta.paraTestes(clienteHttpFake),
          getSupportDirectoryOverride: () async => tempDir,
          getDocumentsDirectoryOverride: () async => docsDir,
          getTemporaryDirectoryOverride: () async => tempCacheRoot,
          isDebugModeOverride: false,
        );
        expect(
          clienteHttpFake.requisicoesMultipart.last.files
              .map((f) => f.field),
          contains('croqui_file'),
        );

        Directory('${tempCacheRoot.path}/temp_cache/pico_sem_hash')
            .createSync(recursive: true);
        File('${tempCacheRoot.path}/temp_cache/pico_sem_hash/compilado.binarypb')
            .writeAsBytesSync([10]);
        criarArquivosFeedback(
          'uuid-sem-hash',
          metadadosExtras: {'croqui_id': 'pico_sem_hash'},
        );

        await FeedbackOrchestrator.processFeedbackQueue(
          client: ClienteHttpAresta.paraTestes(clienteHttpFake),
          getSupportDirectoryOverride: () async => tempDir,
          getDocumentsDirectoryOverride: () async => docsDir,
          isDebugModeOverride: false,
        );
        expect(
          clienteHttpFake.requisicoesMultipart.last.files
              .map((f) => f.field),
          contains('croqui_file'),
        );
      },
    );

    test(
      'em modo debug executa mock local quando naoAtestado e envia para a rede quando há token registrado',
      () async {
        criarArquivosFeedback('uuid-dev');

        final result = await FeedbackOrchestrator.processFeedbackQueue(
          client: ClienteHttpAresta.paraTestes(clienteHttpFake),
          getSupportDirectoryOverride: () async => tempDir,
          obterResultadoTokenOverride: () async =>
              const ResultadoTokenAppCheck.naoAtestado(),
          dispatcher: 'manual_debug',
          isDebugModeOverride: true,
        );

        expect(result, isTrue);
        expect(clienteHttpFake.requisicoesMultipart, isEmpty);
        expect(queueDir.listSync(), isEmpty);
        expect(mockLogger.recordedErrors, isEmpty);

        criarArquivosFeedback('uuid-dev-com-token');
        final resultComToken = await FeedbackOrchestrator.processFeedbackQueue(
          client: ClienteHttpAresta.paraTestes(clienteHttpFake),
          getSupportDirectoryOverride: () async => tempDir,
          obterResultadoTokenOverride: () async =>
              const ResultadoTokenAppCheck.obtido('debug-jwt-cadastrado'),
          dispatcher: 'manual_debug',
          isDebugModeOverride: true,
        );
        expect(resultComToken, isTrue);
        expect(clienteHttpFake.requisicoesMultipart, hasLength(1));
      },
    );

    test(
      'em modo release com aparelho naoAtestado, faz curtocircuito sem upload, remove da fila, registra logAviso e telemetria bloqueado_atestacao sem rethrow',
      () async {
        criarArquivosFeedback(
          'uuid-lineage-sem-gms',
          metadadosExtras: {
            'tipo_feedback': 'croqui',
            'croqui_id': 'serra-do-cipo',
          },
        );

        final result = await FeedbackOrchestrator.processFeedbackQueue(
          client: ClienteHttpAresta.paraTestes(clienteHttpFake),
          getSupportDirectoryOverride: () async => tempDir,
          obterResultadoTokenOverride: () async =>
              const ResultadoTokenAppCheck.naoAtestado(),
          dispatcher: 'work_manager',
          isDebugModeOverride: false,
        );

        expect(result, isTrue);
        expect(clienteHttpFake.requisicoesMultipart, isEmpty);
        expect(queueDir.listSync(), isEmpty);
        expect(mockLogger.recordedErrors, isEmpty);
        expect(mockLogger.recordedWarnings, isNotEmpty);

        final params = mockTelemetry.recordedParams['acao_feedback']!;
        expect(params['acao'], 'despacho_feedback');
        expect(params['status'], 'bloqueado_atestacao');
        expect(params['dispatcher'], 'work_manager');
        expect(params['id_croqui'], 'serra-do-cipo');
      },
    );

    test(
      'em modo release com falhaRede na obtenção do token, destrava todas as tarefas pendentes para retentativa e propaga falha transitória sem logError',
      () async {
        criarArquivosFeedback('uuid-offline-1');

        final ok = await FeedbackOrchestrator.processarFilaSemPropagarErro(
          client: ClienteHttpAresta.paraTestes(clienteHttpFake),
          getSupportDirectoryOverride: () async => tempDir,
          obterResultadoTokenOverride: () async =>
              const ResultadoTokenAppCheck.falhaRede(),
          dispatcher: 'app_startup',
          isDebugModeOverride: false,
        );

        expect(ok, isFalse);
        expect(clienteHttpFake.requisicoesMultipart, isEmpty);
        expect(File('${queueDir.path}/uuid-offline-1.json').existsSync(), isTrue);
        expect(mockLogger.recordedErrors, isEmpty);
        expect(mockLogger.recordedWarnings, isNotEmpty);
      },
    );

    test(
      'ao receber HTTP 401 ou 403 da Edge Function, remove tarefa da fila sem retentar, registra logAviso e telemetria rejeitado_atestacao sem logError',
      () async {
        clienteHttpFake.statusCodePadrao = 403;
        clienteHttpFake.corpoRespostaPadrao = '{"error":"Invalid AppCheck JWT"}';
        criarArquivosFeedback('uuid-403');

        final result = await FeedbackOrchestrator.processarFilaSemPropagarErro(
          client: ClienteHttpAresta.paraTestes(clienteHttpFake),
          getSupportDirectoryOverride: () async => tempDir,
          dispatcher: 'work_manager',
          isDebugModeOverride: false,
        );

        expect(result, isTrue);
        expect(queueDir.listSync(), isEmpty);
        expect(mockLogger.recordedErrors, isEmpty);
        expect(mockLogger.recordedWarnings, isNotEmpty);
        expect(
          mockTelemetry.recordedParams['acao_feedback']!['status'],
          'rejeitado_atestacao',
        );
      },
    );

    test(
      'ao receber HTTP 400 ou 422 da Edge Function, remove tarefa malformada da fila para evitar loop infinito e registra logError de quebra de contrato',
      () async {
        clienteHttpFake.statusCodePadrao = 400;
        clienteHttpFake.corpoRespostaPadrao = '{"error":"Payload malformado"}';
        criarArquivosFeedback('uuid-400');

        final result = await FeedbackOrchestrator.processarFilaSemPropagarErro(
          client: ClienteHttpAresta.paraTestes(clienteHttpFake),
          getSupportDirectoryOverride: () async => tempDir,
          dispatcher: 'work_manager',
          isDebugModeOverride: false,
        );

        expect(result, isTrue);
        expect(queueDir.listSync(), isEmpty);
        expect(mockLogger.recordedErrors, hasLength(1));
        expect(
          mockTelemetry.recordedParams['acao_feedback']!['status'],
          'falha',
        );
      },
    );

    test(
      'ao receber HTTP 429 ou 503 (transitórios), preserva arquivo .json na fila, relança ExcecaoHttpFeedback e registra apenas logAviso em processarFilaSemPropagarErro',
      () async {
        clienteHttpFake.statusCodePadrao = 503;
        criarArquivosFeedback('uuid-503');

        final ok = await FeedbackOrchestrator.processarFilaSemPropagarErro(
          client: ClienteHttpAresta.paraTestes(clienteHttpFake),
          getSupportDirectoryOverride: () async => tempDir,
          dispatcher: 'connectivity_plus',
          isDebugModeOverride: false,
        );

        expect(ok, isFalse);
        expect(File('${queueDir.path}/uuid-503.json').existsSync(), isTrue);
        expect(File('${queueDir.path}/uuid-503.png').existsSync(), isTrue);
        expect(mockLogger.recordedWarnings, hasLength(1));
        expect(mockLogger.recordedErrors, isEmpty);
      },
    );

    test(
      'ao receber HTTP 500 (erro interno do servidor), preserva arquivo .json para retentativa e registra logError',
      () async {
        clienteHttpFake.statusCodePadrao = 500;
        criarArquivosFeedback('uuid-500');

        await expectLater(
          FeedbackOrchestrator.processFeedbackQueue(
            client: ClienteHttpAresta.paraTestes(clienteHttpFake),
            getSupportDirectoryOverride: () async => tempDir,
            dispatcher: 'work_manager',
            isDebugModeOverride: false,
          ),
          throwsA(
            isA<ExcecaoHttpFeedback>().having(
              (e) => e.codigoStatusHttp,
              'codigoStatusHttp',
              500,
            ),
          ),
        );

        expect(File('${queueDir.path}/uuid-500.json').existsSync(), isTrue);

        final resultadoSemPropagar =
            await FeedbackOrchestrator.processarFilaSemPropagarErro(
          client: ClienteHttpAresta.paraTestes(clienteHttpFake),
          getSupportDirectoryOverride: () async => tempDir,
          dispatcher: 'app_startup',
          isDebugModeOverride: false,
        );

        expect(resultadoSemPropagar, isFalse);
        expect(mockLogger.recordedErrors, hasLength(1));
      },
    );

    test(
      'recupera arquivos .processing travados há mais de 15 minutos, ignora recentes, limpa >30 dias e descarta formato legado sem feedbackId',
      () async {
        final oldProcessing = criarArquivosFeedback(
          'uuid-stuck',
          isProcessing: true,
        )..setLastModifiedSync(
            DateTime.now().subtract(const Duration(minutes: 20)),
          );

        final recentProcessing = criarArquivosFeedback(
          'uuid-busy',
          isProcessing: true,
        )..setLastModifiedSync(
            DateTime.now().subtract(const Duration(minutes: 2)),
          );

        final veryOldJson = criarArquivosFeedback('uuid-trash');
        final past35d = DateTime.now().subtract(const Duration(days: 35));
        veryOldJson.setLastModifiedSync(past35d);
        File('${queueDir.path}/uuid-trash.png').setLastModifiedSync(past35d);

        File('${queueDir.path}/uuid-sem-id.png').writeAsBytesSync([1]);
        File('${queueDir.path}/uuid-sem-id.json').writeAsStringSync(
          jsonEncode({
            'description': 'legado',
            'metadata': {'os': 'ios'},
          }),
        );

        expect(oldProcessing.existsSync(), isTrue);

        await FeedbackOrchestrator.processFeedbackQueue(
          client: ClienteHttpAresta.paraTestes(clienteHttpFake),
          getSupportDirectoryOverride: () async => tempDir,
          isDebugModeOverride: false,
        );

        expect(clienteHttpFake.requisicoesMultipart, hasLength(1));
        expect(recentProcessing.existsSync(), isTrue);
        expect(File('${queueDir.path}/uuid-stuck.json').existsSync(), isFalse);
        expect(veryOldJson.existsSync(), isFalse);
        expect(File('${queueDir.path}/uuid-sem-id.json').existsSync(), isFalse);
      },
    );

    test(
      ' captura ClientException de desconexão preservando fila e registrando apenas logAviso',
      () async {
        clienteHttpFake.erroSimulado =
            http.ClientException('Software caused connection abort');
        final jsonFile = criarArquivosFeedback('uuid-abort');

        final resultado =
            await FeedbackOrchestrator.processarFilaSemPropagarErro(
          client: ClienteHttpAresta.paraTestes(clienteHttpFake),
          getSupportDirectoryOverride: () async => tempDir,
          dispatcher: 'app_startup',
          isDebugModeOverride: false,
        );

        expect(resultado, isFalse);
        expect(mockLogger.recordedWarnings, hasLength(1));
        expect(mockLogger.recordedErrors, isEmpty);
        expect(jsonFile.existsSync(), isTrue);
      },
    );
  });
}
