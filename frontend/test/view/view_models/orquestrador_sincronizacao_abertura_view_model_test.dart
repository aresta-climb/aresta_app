// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/aresta_api/proto/generated/indice.pb.dart';
import 'package:frontend/services/avaliacao_loja/armazenamento_avaliacao_loja.dart';
import 'package:frontend/services/avaliacao_loja/orquestrador_avaliacao_loja.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/firebase/performance_telemetria.dart';
import 'package:frontend/services/firebase/registro_primeira_visita.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/services/http/sync_isolate.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/view/view_models/card_croqui_view_model.dart';
import 'package:frontend/view/view_models/orquestrador_sincronizacao_abertura_view_model.dart';
import 'package:frontend/view/view_models/pico_proximo_view_model.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../fakes/app_logger_fake.dart';
import '../../fakes/cliente_http_fake.dart';
import '../../fakes/fabrica_servicos_reais_teste.dart';
import '../../fakes/firebase_remote_config_fake.dart';
import '../../fakes/telemetria_service_fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory dirTemp;
  late DatasetRepository repo;
  late SyncService sync;
  late Future<void> Function() limparSync;
  late FirebaseRemoteConfigFake sdkRemoteConfig;
  late Future<http.Response> Function(http.BaseRequest req) manipuladorHttp;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    PackageInfo.setMockInitialValues(
      appName: 'Aresta',
      packageName: 'com.aresta.climb',
      version: '1.0.0',
      buildNumber: '10',
      buildSignature: '',
    );
    RegistroPrimeiraVisita.resetForTesting();
    ServicoPerformance.resetarParaTestes();
    TelemetryService.instance = TelemetriaServiceFake();
    AppLogger.instance = AppLoggerFake();

    final rcBundle = criarRemoteConfigRealTeste(softMinVersion: 0);
    sdkRemoteConfig = rcBundle.sdkFake;
    manipuladorHttp = (_) async => http.Response('', 304);

    final bundle = await criarSyncEDatasetReaisTeste(
      prefixoDir: 'orq_sync_abertura_',
      clienteHttp: ClienteHttpFake.comRequisicao((req) => manipuladorHttp(req)),
      remoteConfigService: rcBundle.servico,
    );
    dirTemp = bundle.dirTemp;
    repo = bundle.datasetRepo;
    sync = bundle.syncService;
    limparSync = bundle.limpar;
  });

  tearDown(() async {
    await limparSync();
    AppLogger.resetForTesting();
    TelemetryService.resetForTesting();
  });

  group('executarSincronizacaoManualDominio', () {
    test('classifica todos os desfechos de sincronização manual e expõe mensagens e flags', () async {
      sdkRemoteConfig.valoresRemotos['soft_min_version'] = 999;
      final rDesatualizada = await executarSincronizacaoManualDominio(repo, sync);
      expect(rDesatualizada.ehVersaoDesatualizada, isTrue);
      expect(rDesatualizada.mensagem, isNotEmpty);

      sdkRemoteConfig.valoresRemotos['soft_min_version'] = 0;
      var iniciou = false;
      manipuladorHttp = (_) async => throw const SocketException('Sem rede');
      final rOffline = await executarSincronizacaoManualDominio(
        repo,
        sync,
        aoIniciarVerificacao: () => iniciou = true,
      );
      expect(iniciou, isTrue);
      expect(rOffline.ehErro, isTrue);
      expect(rOffline.mensagem, isNotEmpty);

      manipuladorHttp = (_) async => http.Response('Erro interno', 500);
      final rErro = await executarSincronizacaoManualDominio(repo, sync);
      expect(rErro.ehErro, isTrue);
      expect(rErro.mensagem, isNotEmpty);

      // Falha parcial de download na Fase 2 para croqui já salvo localmente
      final dirPicoX = Directory('${dirTemp.path}/downloads/pico_x')
        ..createSync(recursive: true);
      File('${dirPicoX.path}/compilado.binarypb').writeAsBytesSync(
        Croqui(id: 'pico_x', nome: 'Pico X', picos: [Pico(nome: 'Pico X')])
            .writeToBuffer(),
      );
      final indiceComPicoX = Indice(
        croquis: [
          ResumoCroqui(
            id: 'pico_x',
            nome: 'Pico X',
            caminhoRelativo: 'picos/pico_x/compilado.binarypb',
            checksumSha256Croqui: 'a' * 64,
          ),
        ],
      );
      manipuladorHttp = (req) async {
        if (req.url.path.endsWith('indice.binarypb')) {
          return http.Response.bytes(indiceComPicoX.writeToBuffer(), 200);
        }
        return http.Response('Não encontrado', 404);
      };
      sync.executorIsolateDownload = (_, args) async {
        args.sendPort.send(
          DownloadIsolateResult(
            filesToDelete: const [],
            filesToRename: const {},
            error: 'Erro simulado',
          ),
        );
      };
      final rFalhas = await executarSincronizacaoManualDominio(repo, sync);
      expect(rFalhas.ehErro, isTrue);
      expect(rFalhas.mensagem, contains('Pico X'));
      sync.executorIsolateDownload = null;
      dirPicoX.deleteSync(recursive: true);

      // Catálogo atualizado (sem croquis baixados)
      manipuladorHttp = (req) async {
        if (req.url.path.endsWith('indice.binarypb')) {
          return http.Response.bytes(Indice(croquis: const []).writeToBuffer(), 200);
        }
        return http.Response('Não encontrado', 404);
      };
      final rCatAtualizado = await executarSincronizacaoManualDominio(repo, sync);
      expect(rCatAtualizado.ehErro, isFalse);
      expect(rCatAtualizado.ehNeutro, isFalse);
      expect(rCatAtualizado.mensagem, isNotEmpty);

      // Catálogo já atualizado (304 sem croquis baixados)
      manipuladorHttp = (_) async => http.Response('', 304);
      final rCatJaAtualizado = await executarSincronizacaoManualDominio(repo, sync);
      expect(rCatJaAtualizado.ehNeutro, isTrue);
      expect(rCatJaAtualizado.mensagem, isNotEmpty);

      // Com pico baixado + 304 (nenhuma atualização)
      repo.activeDataset.value = TopoDataset(
        availablePicos: [],
        downloadedPicos: [const ResumoPico(id: 'p1', nome: 'P1', local: 'MG')],
      );
      manipuladorHttp = (_) async => http.Response('', 304);
      final rNenhum = await executarSincronizacaoManualDominio(repo, sync);
      expect(rNenhum.ehNeutro, isTrue);
      expect(rNenhum.mensagem, isNotEmpty);

      // Com pico baixado + 200 (croquis atualizados)
      final dirP1 = Directory('${dirTemp.path}/downloads/p1')
        ..createSync(recursive: true);
      File('${dirP1.path}/compilado.binarypb').writeAsBytesSync(
        Croqui(id: 'p1', nome: 'P1', picos: [Pico(nome: 'P1')]).writeToBuffer(),
      );
      final indiceP1 = Indice(
        croquis: [
          ResumoCroqui(
            id: 'p1',
            nome: 'P1',
            caminhoRelativo: 'picos/p1/compilado.binarypb',
          ),
        ],
      );
      manipuladorHttp = (req) async {
        if (req.url.path.endsWith('indice.binarypb')) {
          return http.Response.bytes(indiceP1.writeToBuffer(), 200);
        }
        return http.Response('Não encontrado', 404);
      };
      sync.executorIsolateDownload = (_, args) async {
        args.sendPort.send(
          DownloadIsolateResult(
            filesToDelete: const [],
            filesToRename: const {},
          ),
        );
      };
      final rCroquis = await executarSincronizacaoManualDominio(repo, sync);
      expect(rCroquis.tipo, TipoResultadoSincronizacaoManual.croquisAtualizados);
      expect(rCroquis.mensagem, isNotEmpty);
      sync.executorIsolateDownload = null;

      // Sessão experimental expirada (HTTP 404 encerra modo experimental automaticamente)
      repo.editorDeCroqui.editorUrl.value = 'http://127.0.0.1:8080';
      repo.editorDeCroqui.isExperimentalMode.value = true;
      manipuladorHttp = (_) async => http.Response('Not found', 404);
      final rEncerrada = await executarSincronizacaoManualDominio(repo, sync);
      expect(rEncerrada.silenciosoPosEncerramento, isTrue);
      expect(rEncerrada.mensagem, isEmpty);
    });
  });

  group('resolverAberturaCroquiDominio e extrairIdentificadorAlvoCroqui', () {
    test('extrai identificador de todos os tipos suportados e resolve sucesso, erro offline e indisponibilidade online', () async {
      expect(
        extrairIdentificadorAlvoCroqui(
          const CardCroquiViewModel.deValores(
            id: 'c1',
            titulo: 'C1',
            textoEstatisticas: '',
            caminhoMiniatura: '',
            salvoOffline: false,
          ),
        ),
        'c1',
      );
      expect(
        extrairIdentificadorAlvoCroqui(
          PicoProximoViewModel.deMetadados(
            metadados: ResumoCroqui(id: 'p2', nome: 'P2'),
            distanciaKm: 10,
            estaBaixado: false,
          ),
        ),
        'p2',
      );
      expect(extrairIdentificadorAlvoCroqui(ResumoCroqui(id: 'm3')), 'm3');
      expect(
        extrairIdentificadorAlvoCroqui(
          const ResumoPico(id: 'r4', nome: 'R4', local: 'MG'),
        ),
        'r4',
      );
      expect(extrairIdentificadorAlvoCroqui({'id': 'map5'}), 'map5');
      expect(extrairIdentificadorAlvoCroqui('str6'), 'str6');
      expect(extrairIdentificadorAlvoCroqui(42), isEmpty);

      final rVazio = await resolverAberturaCroquiDominio(
        repo,
        '',
        origem: 'home',
      );
      expect(rVazio.status, StatusAberturaCroqui.entradaVazia);
      expect(rVazio.sucesso, isFalse);

      final rOnlineAusente = await resolverAberturaCroquiDominio(
        repo,
        'inexistente_online',
        origem: 'home',
      );
      expect(rOnlineAusente.status, StatusAberturaCroqui.indisponivelOnline);

      repo.activeDataset.value = TopoDataset(
        availablePicos: [],
        downloadedPicos: [
          const ResumoPico(
            id: 'corrompido_local',
            nome: 'Corrompido',
            local: 'MG',
            isDownloaded: true,
          ),
        ],
      );
      final rOfflineFalho = await resolverAberturaCroquiDominio(
        repo,
        'corrompido_local',
        origem: 'home',
      );
      expect(rOfflineFalho.status, StatusAberturaCroqui.erroIntegridadeOffline);

      final loggerFake = AppLogger.instance as AppLoggerFake;
      loggerFake.recordedErrors.clear();
      final rForcadoOfflineSemPicos = await resolverAberturaCroquiDominio(
        repo,
        'pico_sem_picos',
        origem: 'perfil_meus_croquis',
        croquiPrecarregado: Croqui(id: 'pico_sem_picos'),
        detalheModoAcessoForcado: 'offline',
      );
      expect(
        rForcadoOfflineSemPicos.status,
        StatusAberturaCroqui.erroIntegridadeOffline,
      );
      expect(loggerFake.recordedErrors, hasLength(1));
      expect(loggerFake.recordedErrors.single['stackTrace'], isNotNull);

      // Marcação prévia de falha local é limpa quando uma resolução bem-sucedida ocorre,
      // não suprimindo erro futuro de integridade para o mesmo id
      final pastaCorrompida = Directory('${dirTemp.path}/downloads/pico_ok')
        ..createSync(recursive: true);
      File('${pastaCorrompida.path}/compilado.binarypb')
          .writeAsBytesSync(<int>[0xFF, 0x00]);
      await repo.getCroqui('pico_ok');
      loggerFake.recordedErrors.clear();

      final croquiValido = Croqui(
        id: 'pico_ok',
        nome: 'Pico OK',
        picos: [Pico(nome: 'Pico OK')],
      );
      final rSucesso = await resolverAberturaCroquiDominio(
        repo,
        'pico_ok',
        origem: 'meus_croquis',
        croquiPrecarregado: croquiValido,
        detalheModoAcessoForcado: 'offline',
      );
      expect(rSucesso.sucesso, isTrue);
      expect(rSucesso.pico?.nome, 'Pico OK');
      await rSucesso.concluirTelemetriaPosNavegacao?.call();

      final rFalhaPosterior = await resolverAberturaCroquiDominio(
        repo,
        'pico_ok',
        origem: 'perfil_meus_croquis',
        croquiPrecarregado: Croqui(id: 'pico_ok'),
        detalheModoAcessoForcado: 'offline',
      );
      expect(
        rFalhaPosterior.status,
        StatusAberturaCroqui.erroIntegridadeOffline,
      );
      expect(loggerFake.recordedErrors, hasLength(1));

      final rPorFonte = await resolverAberturaCroquiPorFonte(
        repo,
        'inexistente_online',
        origem: 'explorar',
      );
      expect(rPorFonte.status, StatusAberturaCroqui.indisponivelOnline);
    });

    test('executarSincronizacaoServingDominio e adaptadores PorFonte cobrem todos os desfechos do serving', () async {
      sdkRemoteConfig.valoresRemotos['soft_min_version'] = 999;
      expect(
        (await executarSincronizacaoServingPorFonte(repo, sync))
            .ehVersaoDesatualizada,
        isTrue,
      );

      sdkRemoteConfig.valoresRemotos['soft_min_version'] = 0;
      repo.editorDeCroqui.editorUrl.value = 'http://127.0.0.1:8080';
      repo.editorDeCroqui.isExperimentalMode.value = true;
      manipuladorHttp = (_) async => http.Response('Not found', 404);
      expect(
        (await executarSincronizacaoServingDominio(repo, sync))
            .silenciosoPosEncerramento,
        isTrue,
      );

      manipuladorHttp = (_) async => throw const SocketException('Sem rede');
      final rOffline = await executarSincronizacaoServingDominio(repo, sync);
      expect(rOffline.ehErro, isTrue);
      expect(rOffline.mensagem, isNotEmpty);

      manipuladorHttp = (_) async => http.Response('Erro servidor', 500);
      final rErro = await executarSincronizacaoServingDominio(repo, sync);
      expect(rErro.ehErro, isTrue);
      expect(rErro.mensagem, isNotEmpty);

      // Falha parcial de download na Fase 2
      final dirPicoX = Directory('${dirTemp.path}/downloads/pico_x')
        ..createSync(recursive: true);
      File('${dirPicoX.path}/compilado.binarypb').writeAsBytesSync(
        Croqui(id: 'pico_x', nome: 'Pico X', picos: [Pico(nome: 'Pico X')])
            .writeToBuffer(),
      );
      final indiceComPicoX = Indice(
        croquis: [
          ResumoCroqui(
            id: 'pico_x',
            nome: 'Pico X',
            caminhoRelativo: 'picos/pico_x/compilado.binarypb',
            checksumSha256Croqui: 'b' * 64,
          ),
        ],
      );
      manipuladorHttp = (req) async {
        if (req.url.path.endsWith('indice.binarypb')) {
          return http.Response.bytes(indiceComPicoX.writeToBuffer(), 200);
        }
        return http.Response('Não encontrado', 404);
      };
      sync.executorIsolateDownload = (_, args) async {
        args.sendPort.send(
          DownloadIsolateResult(
            filesToDelete: const [],
            filesToRename: const {},
            error: 'Erro simulado',
          ),
        );
      };
      final rFalha = await executarSincronizacaoServingDominio(repo, sync);
      expect(rFalha.ehErro, isTrue);
      expect(rFalha.mensagem, contains('Pico X'));
      sync.executorIsolateDownload = null;
      dirPicoX.deleteSync(recursive: true);

      // Atualizado (200)
      manipuladorHttp = (req) async {
        if (req.url.path.endsWith('indice.binarypb')) {
          return http.Response.bytes(Indice(croquis: const []).writeToBuffer(), 200);
        }
        return http.Response('Não encontrado', 404);
      };
      final rAtualizado = await executarSincronizacaoServingDominio(repo, sync);
      expect(rAtualizado.ehErro, isFalse);
      expect(rAtualizado.ehNeutro, isFalse);
      expect(rAtualizado.mensagem, isNotEmpty);

      // Sem atualizações (304)
      manipuladorHttp = (_) async => http.Response('', 304);
      final rRecente = await executarSincronizacaoServingPorFonte(repo, sync);
      expect(rRecente.ehNeutro, isTrue);
      expect(rRecente.mensagem, isNotEmpty);

      expect(
        (await executarSincronizacaoManualPorFonte(repo, sync)).ehNeutro,
        isTrue,
      );
    });

    test('resolverAberturaCroquiDominio registra dia de uso de croqui no sucesso e atrito apenas em erroIntegridadeOffline', () async {
      SharedPreferences.setMockInitialValues({});
      final diaFixo = DateTime(2026, 12, 15, 11, 0);
      final armazenamento = ArmazenamentoAvaliacaoLoja(
        relogioLocal: () => diaFixo,
      );
      final orq = OrquestradorAvaliacaoLoja(
        armazenamento: armazenamento,
        relogioLocal: () => diaFixo,
        relogioUtc: () => diaFixo.toUtc(),
      );

      final croquiValido = Croqui(
        id: 'pico_ok',
        nome: 'Pico OK',
        picos: [Pico(nome: 'Pico OK')],
      );
      final resOk = await resolverAberturaCroquiDominio(
        repo,
        'pico_ok',
        origem: 'home',
        croquiPrecarregado: croquiValido,
        orquestradorAvaliacao: orq,
      );
      expect(resOk.sucesso, isTrue);
      await resOk.concluirTelemetriaPosNavegacao?.call();

      var estado = await armazenamento.carregarEstado();
      expect(estado.diasUsoCroqui, ['2026-12-15']);
      expect(estado.ultimoAtritoMs, isNull);

      // Indisponível online (sem conexão) não grava atrito
      final resOnlineIndisponivel = await resolverAberturaCroquiDominio(
        repo,
        'pico_nao_baixado_offline',
        origem: 'home',
        orquestradorAvaliacao: orq,
      );
      expect(
        resOnlineIndisponivel.status,
        StatusAberturaCroqui.indisponivelOnline,
      );
      estado = await armazenamento.carregarEstado();
      expect(estado.ultimoAtritoMs, isNull);

      // Erro definitivo de integridade offline grava atrito
      final resErroOffline = await resolverAberturaCroquiDominio(
        repo,
        'pico_corrompido',
        origem: 'meus_croquis',
        detalheModoAcessoForcado: 'offline',
        orquestradorAvaliacao: orq,
      );
      expect(resErroOffline.status, StatusAberturaCroqui.erroIntegridadeOffline);
      estado = await armazenamento.carregarEstado();
      expect(estado.ultimoAtritoMs, isNotNull);
    });
  });
}
