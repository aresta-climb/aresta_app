// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/aresta_api/proto/generated/indice.pb.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/services/http/cliente_http_aresta.dart';
import 'package:frontend/services/http/servico_download_segundo_plano.dart';
import 'package:frontend/services/http/sync_isolate.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/notificacoes/gerenciador_notificacao_download.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../fakes/app_logger_fake.dart';
import '../../fakes/cliente_http_fake.dart';
import '../../fakes/fabrica_servicos_reais_teste.dart';
import '../../fakes/path_provider_platform_fake.dart';
import '../../fakes/plugin_notificacoes_locais_fake.dart';
import '../../fakes/telemetria_service_fake.dart';
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;

  group('ServicoDownloadSegundoPlano (SyncService real + HttpServer local)', () {
    late Directory dirTemp;
    late HttpServer servidorLocal;
    late Map<String, List<int>> respostasServidor;
    late Map<String, int> contagemRequisicoesPorCaminho;
    late EditorDeCroqui editor;
    late DatasetRepository repositorio;
    late SyncService syncService;
    late GerenciadorNotificacaoDownload gerenciadorNotificacao;
    late PluginNotificacoesLocaisFake pluginNotificacao;
    late AppLoggerFake logger;

    setUp(() async {
      dirTemp = await Directory.systemTemp.createTemp('dl_bg_test_');
      PathProviderPlatform.instance = PathProviderPlatformFake(dirTemp.path);
      SharedPreferences.setMockInitialValues({});

      logger = AppLoggerFake();
      AppLogger.instance = logger;
      TelemetryService.instance = TelemetriaServiceFake();

      respostasServidor = {};
      contagemRequisicoesPorCaminho = {};
      servidorLocal = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      servidorLocal.listen((HttpRequest req) {
        final caminho = req.uri.path;
        contagemRequisicoesPorCaminho[caminho] =
            (contagemRequisicoesPorCaminho[caminho] ?? 0) + 1;
        for (final entrada in respostasServidor.entries) {
          if (caminho.endsWith(entrada.key)) {
            req.response.add(entrada.value);
            req.response.close();
            return;
          }
        }
        req.response.statusCode = 404;
        req.response.close();
      });

      final urlBase =
          'http://${servidorLocal.address.address}:${servidorLocal.port}/v4';
      editor = EditorDeCroqui()..editorUrl.value = urlBase;
      SyncService.baseUrlOverride = urlBase;
      repositorio = DatasetRepository(editorDeCroqui: editor);
      syncService = SyncService(datasetRepository: repositorio)
        ..executorIsolateDownload = (mainFunc, args) async {
          await downloadIsolateMain(args);
        };
      final notif = criarNotificacaoDownloadRealTeste();
      gerenciadorNotificacao = notif.gerenciador;
      pluginNotificacao = notif.plugin;
    });

    tearDown(() async {
      await syncService.tarefaMidiasEmSegundoPlano;
      SyncService.baseUrlOverride = null;
      await servidorLocal.close(force: true);
      if (await dirTemp.exists()) {
        await dirTemp.delete(recursive: true);
      }
    });

    (ResumoCroqui, List<int>) prepararPicoNoServidor({
      required String id,
      required String nome,
    }) {
      final croqui = Croqui(id: id, nome: nome);
      final croquiBytes = croqui.writeToBuffer();
      final croquiHash = sha256.convert(croquiBytes).toString();
      final resumo = ResumoCroqui(
        id: id,
        nome: nome,
        caminhoRelativo: '$id/compilado.binarypb',
        checksumSha256Croqui: croquiHash,
      );
      final indice = Indice(croquis: [resumo]);
      respostasServidor['indice.binarypb'] = indice.writeToBuffer();
      respostasServidor['$id/compilado.binarypb'] = croquiBytes;
      return (resumo, croquiBytes);
    }

    test(
      'executarDownload solicita permissoes, acompanha progresso real, persiste compilado.binarypb e notifica conclusao',
      () async {
        final (resumo, _) = prepararPicoNoServidor(
          id: 'crag_1',
          nome: 'Pedra Grande',
        );
        final servicoPadrao = ServicoDownloadSegundoPlano(
          syncService: syncService,
        );
        expect(servicoPadrao.gerenciadorNotificacao, isNotNull);

        final servico = ServicoDownloadSegundoPlano(
          syncService: syncService,
          gerenciadorNotificacao: gerenciadorNotificacao,
        );

        final sucesso = await servico.executarDownload(resumo);

        expect(sucesso, isTrue);
        expect(pluginNotificacao.androidFake!.chamadasSolicitarPermissao, equals(1));
        expect(pluginNotificacao.androidFake!.servicosIniciados, isNotEmpty);
        expect(
          pluginNotificacao.notificacoesExibidas.last.titulo,
          equals('Pedra Grande'),
        );
        expect(
          File('${dirTemp.path}/downloads/crag_1/compilado.binarypb')
              .existsSync(),
          isTrue,
        );
      },
    );

    test(
      'executarDownload notifica falha e registra apenas logAviso quando o download falha por falta de rede',
      () async {
        final resumo = ResumoCroqui(
          id: 'crag_offline',
          nome: '',
          caminhoRelativo: 'crag_offline/compilado.binarypb',
          checksumSha256Croqui: 'abc123',
        );
        await servidorLocal.close(force: true);
        final syncOffline = SyncService(
          datasetRepository: repositorio,
          client: ClienteHttpAresta.paraTestes(ClienteHttpFake(erroPadrao: const SocketException('Sem conexão com a internet'))),
        );
        final servico = ServicoDownloadSegundoPlano(
          syncService: syncOffline,
          gerenciadorNotificacao: gerenciadorNotificacao,
        );

        final sucesso = await servico.executarDownload(resumo);

        expect(sucesso, isFalse);
        expect(pluginNotificacao.notificacoesExibidas, isNotEmpty);
        expect(
          pluginNotificacao.notificacoesExibidas.last.titulo,
          equals('crag_offline'),
        );
        expect(logger.recordedErrors, isEmpty);
        expect(logger.recordedWarnings, isNotEmpty);
      },
    );

    test(
      'executarDownload registra erro do plugin de permissão via AppLogger e downloadCrag classifica falhas em antesDeIniciar',
      () async {
        final (resumo, _) = prepararPicoNoServidor(
          id: 'crag_erro_perm',
          nome: 'Pedra Falha',
        );
        pluginNotificacao.androidFake!.erroAoSolicitarPermissao = StateError(
          'Canal de permissao corrompido',
        );
        final servico = ServicoDownloadSegundoPlano(
          syncService: syncService,
          gerenciadorNotificacao: gerenciadorNotificacao,
        );
        expect(await servico.executarDownload(resumo), isTrue);
        expect(logger.recordedErrors, isNotEmpty);

        logger.recordedErrors.clear();
        expect(
          await syncService.downloadCrag(
            resumo,
            antesDeIniciar: () async =>
                throw const SocketException('Falha de rede na permissao'),
          ),
          isFalse,
        );
        expect(logger.recordedErrors, isEmpty);

        expect(
          await syncService.downloadCrag(
            resumo,
            antesDeIniciar: () async =>
                throw StateError('Canal de permissao corrompido'),
          ),
          isFalse,
        );
        expect(
          logger.recordedErrors.where((e) => e['fatal'] == true),
          isNotEmpty,
        );
      },
    );

    test(
      'coalescia acionamentos concorrentes do mesmo picoId durante solicitacao de permissao sem duplicar download nem causar errno=2 (Issue #41)',
      () async {
        final (resumo, _) = prepararPicoNoServidor(
          id: 'br_mg_betim_pedreira_dr_gravata',
          nome: 'Pedreira Dr. Gravatá',
        );
        final bloqueador = Completer<bool?>();
        pluginNotificacao.androidFake!.bloqueadorPermissao = bloqueador;

        final servico1 = ServicoDownloadSegundoPlano(
          syncService: syncService,
          gerenciadorNotificacao: gerenciadorNotificacao,
        );
        final servico2 = ServicoDownloadSegundoPlano(
          syncService: syncService,
          gerenciadorNotificacao: gerenciadorNotificacao,
        );

        // Primeiro clique fica aguardando resposta do diálogo nativo de permissão
        final f1 = servico1.executarDownload(resumo);
        await Future<void>.delayed(Duration.zero);

        // O pico já deve constar imediatamente em downloadingCrags mesmo durante o diálogo de permissão!
        expect(
          syncService.downloadingCrags.value
              .containsKey('br_mg_betim_pedreira_dr_gravata'),
          isTrue,
        );

        // Segundo clique concorrente chega enquanto o primeiro ainda aguarda permissão
        final f2 = servico2.executarDownload(resumo);
        await Future<void>.delayed(Duration.zero);

        bloqueador.complete(true);
        final resultados = await Future.wait([f1, f2]);

        expect(resultados, equals([true, true]));
        expect(logger.recordedErrors, isEmpty);
        expect(
          contagemRequisicoesPorCaminho[
              '/v4/br_mg_betim_pedreira_dr_gravata/compilado.binarypb'],
          equals(1),
        );
        expect(syncService.downloadingCrags.value, isEmpty);
      },
    );
  });
}
