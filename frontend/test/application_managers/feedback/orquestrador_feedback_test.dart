// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/application_managers/feedback/orquestrador_feedback.dart';
import 'package:frontend/services/feedback/feedback_network_service.dart';
import 'package:frontend/services/feedback/feedback_queue_service.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/services/firebase/validador_app.dart';
import 'package:frontend/services/http/cliente_http_aresta.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../fakes/cliente_http_feedback_fake.dart';
import '../../fakes/firebase_app_check_fake.dart';
import '../../fakes/app_logger_fake.dart';
import '../../fakes/path_provider_platform_fake.dart';
import '../../fakes/telemetria_service_fake.dart';
import '../../fakes/workmanager_fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('FeedbackOrchestrator (Zero Perda Silenciosa, Force-Refresh e Telemetria)', () {
    late ClienteHttpFeedbackFake clienteHttpFake;
    late FirebaseAppCheckFake appCheckFake;
    late TelemetriaServiceFake mockTelemetry;
    late AppLoggerFake mockLogger;
    late WorkmanagerFake workmanagerFake;
    late Directory tempDir;
    late Directory queueDir;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      clienteHttpFake = ClienteHttpFeedbackFake();
      appCheckFake = FirebaseAppCheckFake(tokenParaRetornar: 'valid-token');
      AppCheckService.instance.limparCacheParaTestes();
      AppCheckService.instance.debugAppCheck = appCheckFake;
      mockTelemetry = TelemetriaServiceFake();
      TelemetryService.instance = mockTelemetry;
      mockLogger = AppLoggerFake();
      AppLogger.instance = mockLogger;
      workmanagerFake = WorkmanagerFake();
      tempDir = await Directory.systemTemp.createTemp('worker_test');
      PathProviderPlatform.instance = PathProviderPlatformFake(
        tempDir.path,
        caminhoDocumentos: '${tempDir.path}/docs',
        caminhoTemporario: '${tempDir.path}/temp',
      );
      queueDir = Directory('${tempDir.path}/feedback_queue');
      await queueDir.create();
    });

    tearDown(() async {
      AppCheckService.instance.limparCacheParaTestes();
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

    List<Map<String, dynamic>> eventosFilaRetida() => mockTelemetry
        .recordedEventEntries
        .where(
          (e) =>
              e['evento'] == 'acao_feedback' &&
              (e['parametros'] as Map<String, dynamic>)['acao'] ==
                  'fila_pendente_retida',
        )
        .map((e) => e['parametros'] as Map<String, dynamic>)
        .toList();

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
      'processa fila com sucesso em foreground, limpa arquivos, cancela WorkManager e NÃO emite fila_pendente_retida',
      () async {
        appCheckFake.tokenParaRetornar = 'test-app-check-jwt';
        criarArquivosFeedback('uuid-1');

        final result = await FeedbackOrchestrator.processFeedbackQueue(
          client: ClienteHttpAresta.paraTestes(clienteHttpFake),
          getSupportDirectoryOverride: () async => tempDir,
          dispatcher: 'foreground_imediato',
          isDebugModeOverride: false,
          workmanager: workmanagerFake,
        );

        expect(result, isTrue);
        expect(queueDir.listSync(), isEmpty);
        expect(clienteHttpFake.requisicoesMultipart, hasLength(1));
        expect(
          workmanagerFake.nomesUnicosCancelados,
          [FeedbackQueueService.uniqueTaskName],
        );
        expect(eventosFilaRetida(), isEmpty);

        final request = clienteHttpFake.requisicoesMultipart.single;
        expect(request.headers['X-Firebase-AppCheck'], 'test-app-check-jwt');
        final metadata = jsonDecode(request.fields['metadata']!);
        expect(metadata['dispatcher'], 'foreground_imediato');
        expect(metadata['feedbackId'], 'uuid-1');
      },
    );

    test(
      'quando despachado pelo work_manager com sucesso, não tenta cancelar o próprio agendamento e não emite fila_pendente_retida',
      () async {
        criarArquivosFeedback('uuid-wm');

        final result = await FeedbackOrchestrator.processFeedbackQueue(
          client: ClienteHttpAresta.paraTestes(clienteHttpFake),
          getSupportDirectoryOverride: () async => tempDir,
          dispatcher: 'work_manager',
          isDebugModeOverride: false,
          workmanager: workmanagerFake,
        );

        expect(result, isTrue);
        expect(queueDir.listSync(), isEmpty);
        expect(workmanagerFake.nomesUnicosCancelados, isEmpty);
        expect(eventosFilaRetida(), isEmpty);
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
          workmanager: workmanagerFake,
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
          isDebugModeOverride: false,
          workmanager: workmanagerFake,
        );
        expect(
          clienteHttpFake.requisicoesMultipart.last.files.map((f) => f.field),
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
          workmanager: workmanagerFake,
        );
        expect(
          clienteHttpFake.requisicoesMultipart.last.files.map((f) => f.field),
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
          workmanager: workmanagerFake,
        );
        expect(
          clienteHttpFake.requisicoesMultipart.last.files.map((f) => f.field),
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
          obterResultadoTokenOverride: ([_ = false]) async =>
              const ResultadoTokenAppCheck.naoAtestado(),
          dispatcher: 'manual_debug',
          isDebugModeOverride: true,
          workmanager: workmanagerFake,
        );

        expect(result, isTrue);
        expect(clienteHttpFake.requisicoesMultipart, isEmpty);
        expect(queueDir.listSync(), isEmpty);
        expect(mockLogger.recordedErrors, isEmpty);

        criarArquivosFeedback('uuid-dev-com-token');
        final resultComToken = await FeedbackOrchestrator.processFeedbackQueue(
          client: ClienteHttpAresta.paraTestes(clienteHttpFake),
          getSupportDirectoryOverride: () async => tempDir,
          obterResultadoTokenOverride: ([_ = false]) async =>
              const ResultadoTokenAppCheck.obtido('debug-jwt-cadastrado'),
          dispatcher: 'manual_debug',
          isDebugModeOverride: true,
          workmanager: workmanagerFake,
        );
        expect(resultComToken, isTrue);
        expect(clienteHttpFake.requisicoesMultipart, hasLength(1));
      },
    );

    test(
      'em modo release com naoAtestado ou erroInesperado, PRESERVA arquivos na fila sem descartar e emite fila_pendente_retida',
      () async {
        criarArquivosFeedback(
          'uuid-retido-atestacao',
          metadadosExtras: {
            'tipo_feedback': 'croqui',
            'croqui_id': 'serra-do-cipo',
          },
        );

        final result = await FeedbackOrchestrator.processFeedbackQueue(
          client: ClienteHttpAresta.paraTestes(clienteHttpFake),
          getSupportDirectoryOverride: () async => tempDir,
          obterResultadoTokenOverride: ([_ = false]) async =>
              const ResultadoTokenAppCheck.naoAtestado(
                motivo: 'dispositivo_nao_atestado',
              ),
          dispatcher: 'work_manager',
          isDebugModeOverride: false,
          workmanager: workmanagerFake,
        );

        expect(result, isTrue);
        expect(clienteHttpFake.requisicoesMultipart, isEmpty);
        // Zero perda silenciosa: arquivo .json e screenshot continuam preservados!
        expect(
          File('${queueDir.path}/uuid-retido-atestacao.json').existsSync(),
          isTrue,
        );
        expect(
          File('${queueDir.path}/uuid-retido-atestacao.png').existsSync(),
          isTrue,
        );
        expect(mockLogger.recordedErrors, isEmpty);
        expect(mockLogger.recordedWarnings, isNotEmpty);
        expect(eventosFilaRetida(), hasLength(1));
        expect(eventosFilaRetida().single['qtd_pendentes'], 1);
        expect(eventosFilaRetida().single['detalhe'], '1');
        expect(eventosFilaRetida().single['status'], 'bloqueado_atestacao');

        // Agora testa erroInesperado mantendo também preservado
        mockTelemetry.clear();
        final resultErro = await FeedbackOrchestrator.processFeedbackQueue(
          client: ClienteHttpAresta.paraTestes(clienteHttpFake),
          getSupportDirectoryOverride: () async => tempDir,
          obterResultadoTokenOverride: ([_ = false]) async =>
              const ResultadoTokenAppCheck.erroInesperado(
                motivo: 'token_vazio',
              ),
          dispatcher: 'app_resumed',
          isDebugModeOverride: false,
          workmanager: workmanagerFake,
        );

        expect(resultErro, isTrue);
        expect(
          File('${queueDir.path}/uuid-retido-atestacao.json').existsSync(),
          isTrue,
        );
        expect(eventosFilaRetida(), hasLength(1));
        expect(eventosFilaRetida().single['status'], 'erro_atestacao');
        expect(eventosFilaRetida().single['motivo_erro'], 'token_vazio');
      },
    );

    test(
      'em modo release com falhaRede na obtenção do token, destrava tarefas, emite fila_pendente_retida e propaga falha transitória sem logError',
      () async {
        criarArquivosFeedback('uuid-offline-1');

        final ok = await FeedbackOrchestrator.processarFilaSemPropagarErro(
          client: ClienteHttpAresta.paraTestes(clienteHttpFake),
          getSupportDirectoryOverride: () async => tempDir,
          obterResultadoTokenOverride: ([_ = false]) async =>
              const ResultadoTokenAppCheck.falhaRede(
                motivo: 'indisponibilidade_transitoria',
              ),
          dispatcher: 'app_startup',
          isDebugModeOverride: false,
          workmanager: workmanagerFake,
        );

        expect(ok, isFalse);
        expect(clienteHttpFake.requisicoesMultipart, isEmpty);
        expect(File('${queueDir.path}/uuid-offline-1.json').existsSync(), isTrue);
        expect(mockLogger.recordedErrors, isEmpty);
        expect(mockLogger.recordedWarnings, isNotEmpty);
        expect(eventosFilaRetida(), hasLength(1));
        expect(eventosFilaRetida().single['status'], 'falha_rede');
        expect(eventosFilaRetida().single['qtd_pendentes'], 1);
      },
    );

    test(
      'em HTTP 401/403 tenta renovação forçada do token e conclui envio com sucesso se novo token passar',
      () async {
        clienteHttpFake.filaRespostas.addAll(const [
          RespostaHttpSimulada(
            statusCode: 403,
            corpo: '{"error":"Expired token"}',
          ),
          RespostaHttpSimulada(statusCode: 200, corpo: '{"ok":true}'),
        ]);
        criarArquivosFeedback('uuid-403-recuperado');

        final chamadasForcar = <bool>[];
        final result = await FeedbackOrchestrator.processFeedbackQueue(
          client: ClienteHttpAresta.paraTestes(clienteHttpFake),
          getSupportDirectoryOverride: () async => tempDir,
          obterResultadoTokenOverride: ([forcar = false]) async {
            chamadasForcar.add(forcar);
            return ResultadoTokenAppCheck.obtido(
              forcar ? 'token-novo' : 'token-expirado',
            );
          },
          dispatcher: 'foreground_imediato',
          isDebugModeOverride: false,
          workmanager: workmanagerFake,
        );

        expect(result, isTrue);
        expect(chamadasForcar, [false, true]);
        expect(clienteHttpFake.requisicoesMultipart, hasLength(2));
        expect(
          clienteHttpFake.requisicoesMultipart.last.headers['X-Firebase-AppCheck'],
          'token-novo',
        );
        expect(queueDir.listSync(), isEmpty);
        expect(mockLogger.recordedErrors, isEmpty);
        expect(eventosFilaRetida(), isEmpty);
      },
    );

    test(
      'em HTTP 401/403 persistente após renovação forçada, PRESERVA arquivo na fila, reporta logError no Sentry e emite fila_pendente_retida',
      () async {
        clienteHttpFake.statusCodePadrao = 403;
        clienteHttpFake.corpoRespostaPadrao = '{"error":"Invalid AppCheck JWT"}';
        criarArquivosFeedback('uuid-403-persistente');

        final result = await FeedbackOrchestrator.processarFilaSemPropagarErro(
          client: ClienteHttpAresta.paraTestes(clienteHttpFake),
          getSupportDirectoryOverride: () async => tempDir,
          dispatcher: 'work_manager',
          isDebugModeOverride: false,
          workmanager: workmanagerFake,
        );

        expect(result, isTrue);
        expect(
          File('${queueDir.path}/uuid-403-persistente.json').existsSync(),
          isTrue,
        );
        expect(mockLogger.recordedErrors, hasLength(1));
        expect(eventosFilaRetida(), hasLength(1));
        expect(eventosFilaRetida().single['status'], 'rejeitado_atestacao');
        expect(
          eventosFilaRetida().single['motivo_erro'],
          contains('HTTP Status 403'),
        );
      },
    );

    test(
      'em HTTP 401/403 quando renovação forçada falha por rede ou naoAtestado ou retry retorna 503, preserva arquivo adequadamente',
      () async {
        // Caso A: renovação falha com falhaRede -> propaga SocketException (retry)
        clienteHttpFake.statusCodePadrao = 401;
        criarArquivosFeedback('uuid-401-rede');

        final okRede = await FeedbackOrchestrator.processarFilaSemPropagarErro(
          client: ClienteHttpAresta.paraTestes(clienteHttpFake),
          getSupportDirectoryOverride: () async => tempDir,
          obterResultadoTokenOverride: ([forcar = false]) async => forcar
              ? const ResultadoTokenAppCheck.falhaRede(motivo: 'sem_rede')
              : const ResultadoTokenAppCheck.obtido('tok-1'),
          dispatcher: 'work_manager',
          isDebugModeOverride: false,
          workmanager: workmanagerFake,
        );
        expect(okRede, isFalse);
        expect(File('${queueDir.path}/uuid-401-rede.json').existsSync(), isTrue);

        // Caso B: renovação retorna erroInesperado -> preserva na fila com logError sem rethrow
        mockLogger.recordedErrors.clear();
        final okErroRenovacao =
            await FeedbackOrchestrator.processarFilaSemPropagarErro(
              client: ClienteHttpAresta.paraTestes(clienteHttpFake),
              getSupportDirectoryOverride: () async => tempDir,
              obterResultadoTokenOverride: ([forcar = false]) async => forcar
                  ? const ResultadoTokenAppCheck.erroInesperado(
                      motivo: 'erro_renovacao',
                    )
                  : const ResultadoTokenAppCheck.obtido('tok-1'),
              dispatcher: 'work_manager',
              isDebugModeOverride: false,
              workmanager: workmanagerFake,
            );
        expect(okErroRenovacao, isTrue);
        expect(File('${queueDir.path}/uuid-401-rede.json').existsSync(), isTrue);
        expect(mockLogger.recordedErrors, hasLength(1));

        // Caso C: 1ª chamada retorna 403, renovação funciona, 2ª chamada retorna 503 -> propaga erro transitório
        final cliente403Depois503 = ClienteHttpFeedbackFake()
          ..filaRespostas.addAll(const [
            RespostaHttpSimulada(statusCode: 403, corpo: 'erro'),
            RespostaHttpSimulada(statusCode: 503, corpo: 'erro'),
          ]);
        mockLogger.recordedWarnings.clear();
        final ok503 = await FeedbackOrchestrator.processarFilaSemPropagarErro(
          client: ClienteHttpAresta.paraTestes(cliente403Depois503),
          getSupportDirectoryOverride: () async => tempDir,
          dispatcher: 'work_manager',
          isDebugModeOverride: false,
          workmanager: workmanagerFake,
        );
        expect(ok503, isFalse);
        expect(File('${queueDir.path}/uuid-401-rede.json').existsSync(), isTrue);
      },
    );

    test(
      'ao receber HTTP 400 ou 422 da Edge Function, PRESERVA tarefa na fila, reporta logError de contrato e emite fila_pendente_retida',
      () async {
        clienteHttpFake.statusCodePadrao = 400;
        clienteHttpFake.corpoRespostaPadrao = '{"error":"Payload malformado"}';
        criarArquivosFeedback('uuid-400');

        final result = await FeedbackOrchestrator.processarFilaSemPropagarErro(
          client: ClienteHttpAresta.paraTestes(clienteHttpFake),
          getSupportDirectoryOverride: () async => tempDir,
          dispatcher: 'work_manager',
          isDebugModeOverride: false,
          workmanager: workmanagerFake,
        );

        expect(result, isTrue);
        expect(File('${queueDir.path}/uuid-400.json').existsSync(), isTrue);
        expect(mockLogger.recordedErrors, hasLength(1));
        expect(eventosFilaRetida(), hasLength(1));
        expect(eventosFilaRetida().single['status'], 'erro_contrato');
        expect(eventosFilaRetida().single['qtd_pendentes'], 1);
      },
    );

    test(
      'ao receber HTTP 429 ou 503 (transitórios), preserva arquivo .json na fila, emite fila_pendente_retida e registra apenas logAviso em processarFilaSemPropagarErro',
      () async {
        clienteHttpFake.statusCodePadrao = 503;
        criarArquivosFeedback('uuid-503');

        final ok = await FeedbackOrchestrator.processarFilaSemPropagarErro(
          client: ClienteHttpAresta.paraTestes(clienteHttpFake),
          getSupportDirectoryOverride: () async => tempDir,
          dispatcher: 'connectivity_plus',
          isDebugModeOverride: false,
          workmanager: workmanagerFake,
        );

        expect(ok, isFalse);
        expect(File('${queueDir.path}/uuid-503.json').existsSync(), isTrue);
        expect(File('${queueDir.path}/uuid-503.png').existsSync(), isTrue);
        expect(mockLogger.recordedWarnings, hasLength(1));
        expect(mockLogger.recordedErrors, isEmpty);
        expect(eventosFilaRetida(), hasLength(1));
        expect(eventosFilaRetida().single['status'], 'falha_rede');
      },
    );

    test(
      'ao receber HTTP 500 (erro interno do servidor), preserva arquivo .json para retentativa, emite fila_pendente_retida e registra logError',
      () async {
        clienteHttpFake.statusCodePadrao = 500;
        criarArquivosFeedback('uuid-500');

        await expectLater(
          FeedbackOrchestrator.processFeedbackQueue(
            client: ClienteHttpAresta.paraTestes(clienteHttpFake),
            getSupportDirectoryOverride: () async => tempDir,
            dispatcher: 'work_manager',
            isDebugModeOverride: false,
            workmanager: workmanagerFake,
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
        expect(eventosFilaRetida(), hasLength(1));
        expect(eventosFilaRetida().single['status'], 'falha_envio');

        final resultadoSemPropagar =
            await FeedbackOrchestrator.processarFilaSemPropagarErro(
          client: ClienteHttpAresta.paraTestes(clienteHttpFake),
          getSupportDirectoryOverride: () async => tempDir,
          dispatcher: 'app_startup',
          isDebugModeOverride: false,
          workmanager: workmanagerFake,
        );

        expect(resultadoSemPropagar, isFalse);
        expect(mockLogger.recordedErrors, hasLength(1));
      },
    );

    test(
      'recupera arquivos .processing travados há mais de 15 minutos, ignora recentes, limpa >90 dias e descarta formato legado sem feedbackId',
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
        final past95d = DateTime.now().subtract(const Duration(days: 95));
        veryOldJson.setLastModifiedSync(past95d);
        File('${queueDir.path}/uuid-trash.png').setLastModifiedSync(past95d);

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
          workmanager: workmanagerFake,
        );

        expect(clienteHttpFake.requisicoesMultipart, hasLength(1));
        expect(recentProcessing.existsSync(), isTrue);
        expect(File('${queueDir.path}/uuid-stuck.json').existsSync(), isFalse);
        expect(veryOldJson.existsSync(), isFalse);
        expect(File('${queueDir.path}/uuid-sem-id.json').existsSync(), isFalse);
      },
    );

    test(
      'captura ClientException de desconexão preservando fila e registrando apenas logAviso',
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
          workmanager: workmanagerFake,
        );

        expect(resultado, isFalse);
        expect(mockLogger.recordedWarnings, hasLength(1));
        expect(mockLogger.recordedErrors, isEmpty);
        expect(jsonFile.existsSync(), isTrue);
      },
    );

    test(
      'captura TimeoutException no despacho registrando logError no Sentry em vez de esconder como logAviso',
      () async {
        clienteHttpFake.erroSimulado = TimeoutException('Timeout de 120s');
        final jsonFile = criarArquivosFeedback('uuid-timeout');

        final resultado =
            await FeedbackOrchestrator.processarFilaSemPropagarErro(
          client: ClienteHttpAresta.paraTestes(clienteHttpFake),
          getSupportDirectoryOverride: () async => tempDir,
          dispatcher: 'foreground_imediato',
          isDebugModeOverride: false,
          workmanager: workmanagerFake,
        );

        expect(resultado, isFalse);
        expect(mockLogger.recordedErrors, hasLength(1));
        expect(mockLogger.recordedWarnings, isEmpty);
        expect(jsonFile.existsSync(), isTrue);
      },
    );

    test(
      'quando novo disparo chega durante processamento em andamento, reexecuta drenagem automaticamente sem descartar o novo feedback',
      () async {
        final bloqueioPrimeiroEnvio = Completer<ResultadoTokenAppCheck>();
        var chamadasToken = 0;

        criarArquivosFeedback('uuid-antigo');

        final execucaoInicial = FeedbackOrchestrator.processFeedbackQueue(
          client: ClienteHttpAresta.paraTestes(clienteHttpFake),
          getSupportDirectoryOverride: () async => tempDir,
          obterResultadoTokenOverride: ([_ = false]) {
            chamadasToken++;
            if (chamadasToken == 1) {
              return bloqueioPrimeiroEnvio.future;
            }
            return Future.value(const ResultadoTokenAppCheck.obtido('tok-2'));
          },
          dispatcher: 'app_startup',
          isDebugModeOverride: false,
          workmanager: workmanagerFake,
        );

        // Enquanto app_startup aguarda token, usuário cria novo feedback e dispara foreground_imediato
        criarArquivosFeedback('uuid-novo');
        final disparoConcorrente = FeedbackOrchestrator.processFeedbackQueue(
          client: ClienteHttpAresta.paraTestes(clienteHttpFake),
          getSupportDirectoryOverride: () async => tempDir,
          obterResultadoTokenOverride: ([_ = false]) async =>
              const ResultadoTokenAppCheck.obtido('tok-2'),
          dispatcher: 'foreground_imediato',
          isDebugModeOverride: false,
          workmanager: workmanagerFake,
        );

        expect(await disparoConcorrente, isTrue);

        // Libera o primeiro ciclo -> deve drenar uuid-antigo e reexecutar automaticamente drenando uuid-novo!
        bloqueioPrimeiroEnvio.complete(
          const ResultadoTokenAppCheck.obtido('tok-1'),
        );
        expect(await execucaoInicial, isTrue);

        expect(queueDir.listSync(), isEmpty);
        expect(clienteHttpFake.requisicoesMultipart, hasLength(2));
        final idsEnviados = clienteHttpFake.requisicoesMultipart
            .map((r) => (jsonDecode(r.fields['metadata']!) as Map)['feedbackId'])
            .toSet();
        expect(idsEnviados, {'uuid-antigo', 'uuid-novo'});
      },
    );
  });
}
