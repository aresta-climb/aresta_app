// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

/// Testes do DatasetRepository: lógica de estado público, busca recursiva de
/// arquivos (testada via sistema de arquivos), e extração de capa markdown
/// (testada indiretamente via regex local equivalente).
library;

import 'dart:async';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import '../fakes/path_provider_platform_fake.dart';

import 'package:frontend/services/repositorio_dataset.dart';
import 'package:frontend/aresta_api/openapi/generated/dart/catalogo.dart';
import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/firebase/telemetria.dart';
import 'package:frontend/aresta_api/proto/generated/indice.pb.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/idioma/controlador_idioma_app.dart';
import 'package:frontend/services/dataset/modelos/metadados_indice.dart';
import 'package:protobuf/well_known_types/google/protobuf/timestamp.pb.dart';
import 'package:fixnum/fixnum.dart';
import '../fakes/telemetria_service_fake.dart';
import '../fakes/app_logger_fake.dart';
import '../fakes/asset_bundle_fake.dart';
import '../fakes/cliente_http_fake.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:frontend/constants/constantes_rede.dart';
import 'package:flutter/services.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/utils/construtor_caminho_trajeto.dart';
import 'package:frontend/services/http/sync_dinamico_service.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/services/http/sync_rede.dart';
import 'package:frontend/services/http/cliente_http_aresta.dart';
import 'package:http/http.dart' as http;
import 'package:sqflite_common_ffi/sqflite_common_ffi.dart';

({
  ClienteHttpFake cliente,
  int Function() chamadasIndice,
  List<Uri> urlsCroquiRequisitadas,
}) _criarClienteIndiceFake(
  Indice indiceRemoto, {
  Map<String, List<int>> croquisRemotosPorCaminho = const {},
  Completer<void>? bloqueadorIndice,
  bool simularOffline = false,
}) {
  var totalIndice = 0;
  final urlsCroqui = <Uri>[];
  final cliente = ClienteHttpFake(
    manipulador: (request) async {
      if (request.url.path.endsWith('indice.binarypb')) {
        totalIndice++;
        if (simularOffline) {
          throw const SocketException('Sem conexão simulada');
        }
        if (bloqueadorIndice != null) {
          await bloqueadorIndice.future;
        }
        return http.Response.bytes(
          indiceRemoto.writeToBuffer(),
          200,
          headers: {'etag': '"etag-getcroqui"'},
        );
      }
      if (simularOffline) {
        urlsCroqui.add(request.url);
        throw const SocketException('Sem conexão simulada');
      }
      for (final entry in croquisRemotosPorCaminho.entries) {
        if (request.url.path.endsWith(entry.key)) {
          urlsCroqui.add(request.url);
          return http.Response.bytes(
            entry.value,
            200,
            headers: {'etag': '"etag-croqui-cdn"'},
          );
        }
      }
      return http.Response.bytes(const [], 404);
    },
  );
  return (
    cliente: cliente,
    chamadasIndice: () => totalIndice,
    urlsCroquiRequisitadas: urlsCroqui,
  );
}

void main() {
  late EditorDeCroqui editor;
  late DatasetRepository repo;
  late Directory tempDir;
  late TelemetriaServiceFake mockTelemetry;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tempDir = await Directory.systemTemp.createTemp('dataset_test');
    PathProviderPlatform.instance = PathProviderPlatformFake(
      tempDir.path,
      caminhoTemporario: '${tempDir.path}/temp_cache',
    );

    editor = EditorDeCroqui();
    repo = DatasetRepository(editorDeCroqui: editor);
    mockTelemetry = TelemetriaServiceFake();
    TelemetryService.instance = mockTelemetry;
  });

  tearDown(() async {
    await tempDir.delete(recursive: true);
  });

  // ---------------------------------------------------------------------------
  // Estado público do DatasetRepository
  // ---------------------------------------------------------------------------

  group('Estado do DatasetRepository', () {
    test('loadEmpty deve criar dataset com listas vazias', () {
      repo.loadEmpty();
      expect(repo.activeDataset.value, isNotNull);
      expect(repo.activeDataset.value!.availablePicos, isEmpty);
      expect(repo.activeDataset.value!.downloadedPicos, isEmpty);
    });

    test('loadEmpty deve invalidar cache de traçados de ConstrutorCaminhoTrajeto', () {
      final p1 = ConstrutorCaminhoTrajeto.obterCaminho(
        chaveCache: 'mapa#1',
        caminhoSvg: 'M 0 0 L 10 10',
        estilo: LinhaTrajeto_EstiloTraco.SOLIDO,
      );
      repo.loadEmpty();
      final p2 = ConstrutorCaminhoTrajeto.obterCaminho(
        chaveCache: 'mapa#1',
        caminhoSvg: 'M 0 0 L 10 10',
        estilo: LinhaTrajeto_EstiloTraco.SOLIDO,
      );
      expect(identical(p1, p2), isFalse);
    });

    test('triggerHomeReset deve incrementar homeResetTrigger', () {
      final before = repo.homeResetTrigger.value;
      repo.triggerHomeReset();
      expect(repo.homeResetTrigger.value, before + 1);
    });

    test('triggerHomeReset múltiplo incrementa corretamente', () {
      final before = repo.homeResetTrigger.value;
      repo.triggerHomeReset();
      repo.triggerHomeReset();
      repo.triggerHomeReset();
      expect(repo.homeResetTrigger.value, before + 3);
    });

    test('activeDataset começa como null', () {
      final freshEditor = EditorDeCroqui();
      final freshRepo = DatasetRepository(editorDeCroqui: freshEditor);
      expect(freshRepo.activeDataset.value, isNull);
    });

    test('activeDataset notifica ouvintes ao ser atualizado', () {
      bool notified = false;
      repo.activeDataset.addListener(() => notified = true);
      repo.loadEmpty();
      expect(notified, isTrue);
    });

    test(
      'init deve descompactar indice.binarypb e thumbnails do preload quando o indice local nao existe',
      () async {
        final fakeIndice = Indice(
          croquis: [
            ResumoCroqui(
              id: 'crag1',
              caminhoRelativo: 'crag1/compilado.binarypb',
            ),
          ],
        );
        final indiceBytes = fakeIndice.writeToBuffer();

        final bundleFake = AssetBundleFake(
          binariosIniciais: {
            'assets/preload/indice.binarypb': indiceBytes,
            'assets/preload/thumbnails/crag1.webp': [1, 2, 3],
          },
        );

        repo.assetBundle = bundleFake;
        SharedPreferences.setMockInitialValues({});
        await repo.init();

        final docsPath = tempDir.path;
        final localIndiceFile = File(editor.indicePath(docsPath));
        expect(localIndiceFile.existsSync(), isTrue);

        final thumbFile = File('$docsPath/downloads/thumbnails/crag1.webp');
        expect(thumbFile.existsSync(), isTrue);

        // Deve ter carregado na memoria
        expect(repo.activeDataset.value!.availablePicos.length, 1);
      },
    );

    test(
      'updateDatasetAfterDownload deve atualizar isDownloaded flag no availablePicos e preencher data',
      () async {
        repo.activeDataset.value = TopoDataset(
          availablePicos: [
            {'id': 'pico_1', 'isDownloaded': false},
          ],
          downloadedPicos: [],
        );

        final picoDir = Directory(
          '${editor.downloadsPath(tempDir.path)}/pico_1',
        );
        await picoDir.create(recursive: true);
        final picoFile = File('${picoDir.path}/pico_1.binarypb');

        final dummyPico = Pico()..nome = 'Pico Teste';
        final dummyCroqui = Croqui()..picos.add(dummyPico);
        await picoFile.writeAsBytes(dummyCroqui.writeToBuffer());

        final p1 = ConstrutorCaminhoTrajeto.obterCaminho(
          chaveCache: 'mapa#download',
          caminhoSvg: 'M 0 0 L 10 10',
          estilo: LinhaTrajeto_EstiloTraco.SOLIDO,
        );

        await repo.updateDatasetAfterDownload('pico_1');

        final p2 = ConstrutorCaminhoTrajeto.obterCaminho(
          chaveCache: 'mapa#download',
          caminhoSvg: 'M 0 0 L 10 10',
          estilo: LinhaTrajeto_EstiloTraco.SOLIDO,
        );
        expect(identical(p1, p2), isFalse);

        final updatedAvailable = repo.activeDataset.value!.availablePicos;
        expect(updatedAvailable.first['isDownloaded'], isTrue);

        final downloaded = repo.activeDataset.value!.downloadedPicos;
        expect(downloaded.length, 1);
        expect(downloaded.first['data'], isNotNull);
        expect((downloaded.first['data'] as Map)['pico'], isA<Pico>());
        expect((downloaded.first['data'] as Map)['croqui'], isA<Croqui>());
      },
    );

    test(
      'loadIndiceToMemory mapeia metadados essenciais do ResumoCroqui sem campo descricao removido',
      () async {
        final indice = Indice(
          croquis: [
            ResumoCroqui(
              id: 'pico_desc',
              nome: 'Nome',
              caminhoRelativo: 'pico_desc.zip',
            ),
          ],
        );
        repo.indiceData.value = indice;
        await repo.loadIndiceToMemory(indice);

        final available = repo.activeDataset.value!.availablePicos;
        expect(available.length, 1);
        expect(available.first['nome'], 'Nome');
        expect(available.first['descricao'], isEmpty);
      },
    );

    test(
      'loadIndiceToMemory mapeia estatísticas pré-computadas',
      () async {
        final precomputados = PrecomputadosResumoCroqui(
          totalEscaladas: 50,
          totalSetores: 5,
          totalEsportivas: 30,
          totalBoulders: 20,
        );

        final indice = Indice(
          croquis: [
            ResumoCroqui(
              id: 'pico_stats',
              nome: 'Nome Stats',
              caminhoRelativo: 'pico_stats.zip',
              precomputados: precomputados,
            ),
          ],
        );
        repo.indiceData.value = indice;
        await repo.loadIndiceToMemory(indice);

        final available = repo.activeDataset.value!.availablePicos;
        expect(available.length, 1);
        final stats = available.first['estatisticas'];
        expect(stats, isNotNull);
        expect(stats['totalVias'], 50);
        expect(stats['totalSetores'], 5);
        expect(stats['totalEsportivas'], 30);
        expect(stats['totalBoulders'], 20);
        expect(stats['totalMoveis'], 0);
      },
    );

    test(
      'loadIndiceToMemory mapeia thumbnailUrl com a rota canônica thumbnails/<picoId>.webp apenas quando checksumSha256Thumbnail está preenchido',
      () async {
        final indice = Indice(
          croquis: [
            ResumoCroqui(
              id: 'br_mg_caete_pedra_filha',
              nome: 'Pedra da Filha',
              caminhoRelativo: 'picos/br_mg_caete_pedra_filha/br_mg_caete_pedra_filha.binarypb',
              checksumSha256Thumbnail: 'hash_thumb_pedra_filha',
            ),
            ResumoCroqui(
              id: 'br_mg_betim_sem_thumb',
              nome: 'Pico Sem Thumb',
              caminhoRelativo: 'picos/br_mg_betim_sem_thumb/compilado.binarypb',
            ),
          ],
        );
        repo.indiceData.value = indice;
        await repo.loadIndiceToMemory(indice);

        final available = repo.activeDataset.value!.availablePicos;
        expect(available.length, 2);
        final picoComThumb = available.firstWhere((p) => p.id == 'br_mg_caete_pedra_filha');
        final picoSemThumb = available.firstWhere((p) => p.id == 'br_mg_betim_sem_thumb');
        final baseUrl = repo.editorDeCroqui.activeBaseUrl;
        expect(picoComThumb['thumbnailUrl'], equals('$baseUrl/thumbnails/br_mg_caete_pedra_filha.webp'));
        expect(picoSemThumb['thumbnailUrl'], isEmpty);
      },
    );

    test(
      'loadIndiceToMemory constrói url com parâmetro mandatório de versão ?v=<checksumSha256Croqui>',
      () async {
        final indice = Indice(
          croquis: [
            ResumoCroqui(
              id: 'pico_versao',
              nome: 'Pico Versão',
              caminhoRelativo: 'picos/pico_versao/compilado.binarypb',
              checksumSha256Croqui: 'hash_abc123',
            ),
          ],
        );
        repo.indiceData.value = indice;
        await repo.loadIndiceToMemory(indice);

        final available = repo.activeDataset.value!.availablePicos;
        expect(available.length, 1);
        final pico = available.first;
        final baseUrl = repo.editorDeCroqui.activeBaseUrl;
        expect(
          pico['url'],
          equals('$baseUrl/picos/pico_versao/compilado.binarypb?v=hash_abc123'),
        );
        expect(pico['checksum'], equals('hash_abc123'));
      },
    );

    test(
      'loadIndiceToMemory mapeia tamanho_download_bytes e tamanhoFormatado corretamente',
      () async {
        final precomputados = PrecomputadosResumoCroqui(
          totalEscaladas: 10,
          totalSetores: 2,
          tamanhoDownloadBytes: Int64(19293798),
        );

        final indice = Indice(
          croquis: [
            ResumoCroqui(
              id: 'pico_com_tamanho',
              nome: 'Pico Com Tamanho',
              caminhoRelativo: 'pico_com_tamanho.zip',
              precomputados: precomputados,
            ),
          ],
        );
        repo.indiceData.value = indice;
        await repo.loadIndiceToMemory(indice);

        final available = repo.activeDataset.value!.availablePicos;
        expect(available.length, 1);
        final item = available.first;
        expect(item['tamanhoBytes'], 19293798);
        expect(item['tamanhoFormatado'], '18.4 MB');
        expect(item['estatisticas']['tamanhoDownloadBytes'], 19293798);
      },
    );

    test(
      'loadIndiceToMemory marca pico baixado com isDownloaded=true sem ler compilado.binarypb na inicializacao, carregando sob demanda em getCroqui',
      () async {
        // Simula um pico já baixado no disco antes de carregar o índice
        final picoDir = Directory(
          '${editor.downloadsPath(tempDir.path)}/pico_boot',
        );
        await picoDir.create(recursive: true);
        final picoFile = File('${picoDir.path}/pico_boot.binarypb');

        final dummyPico = Pico()..nome = 'Pico de Boot Teste';
        final dummyCroqui = Croqui()
          ..id = 'pico_boot'
          ..picos.add(dummyPico);
        await picoFile.writeAsBytes(dummyCroqui.writeToBuffer());

        final indice = Indice(
          croquis: [
            ResumoCroqui(
              id: 'pico_boot',
              nome: 'Nome do Indice',
              caminhoRelativo: 'pico_boot.zip',
            ),
          ],
        );

        await repo.loadIndiceToMemory(indice);

        final downloaded = repo.activeDataset.value!.downloadedPicos;
        expect(downloaded.length, 1);
        expect(downloaded.first.isDownloaded, isTrue);
        expect(downloaded.first.nome, equals('Nome do Indice'));
        expect(
          downloaded.first.croqui,
          isNull,
          reason: 'Não deve ler nem desserializar compilado.binarypb no cold start',
        );
        expect(downloaded.first.pico, isNull);

        // Carrega sob demanda quando o usuário abre o croqui
        final croquiSobDemanda = await repo.getCroqui('pico_boot');
        expect(croquiSobDemanda, isNotNull);
        expect(croquiSobDemanda!.picos.first.nome, equals('Pico de Boot Teste'));

        final downloadedAposGet = repo.activeDataset.value!.downloadedPicos;
        expect(downloadedAposGet.first.croqui, isNotNull);
        expect(downloadedAposGet.first.pico?.nome, equals('Pico de Boot Teste'));
      },
    );
  });

  // ---------------------------------------------------------------------------
  // Operações de Deleção
  // ---------------------------------------------------------------------------
  group('Deleção de Crag', () {
    test('deleteCrag remove o diretório do pico corretamente', () async {
      final picoId = 'pico_para_deletar';
      final picoDir = Directory(
        '${editor.downloadsPath(tempDir.path)}/$picoId',
      );
      await picoDir.create(recursive: true);

      // Cria arquivo de teste dentro
      final testFile = File('${picoDir.path}/test_file.txt');
      await testFile.writeAsString('conteudo_teste');

      expect(picoDir.existsSync(), isTrue);

      final result = await repo.deleteCrag(picoId);

      expect(result, isTrue);
      expect(picoDir.existsSync(), isFalse);
    });

    test('deleteCrag preserva croqui no GerenciadorSessaoOnline ao excluir do disco permanente', () async {
      final picoId = 'pico_para_preservar';
      final picoDir = Directory(
        '${editor.downloadsPath(tempDir.path)}/$picoId',
      );
      await picoDir.create(recursive: true);

      final croqui = Croqui(id: picoId, nome: 'Pico Preservado');
      final croquiFile = File('${picoDir.path}/$picoId.binarypb');
      await croquiFile.writeAsBytes(croqui.writeToBuffer());

      final result = await repo.deleteCrag(picoId);

      expect(result, isTrue);
      expect(picoDir.existsSync(), isFalse);
      expect(
        repo.gerenciadorSessaoOnline.obterCroquiOnline(picoId)?.nome,
        equals('Pico Preservado'),
      );
    });
  });

  // ---------------------------------------------------------------------------
  // Consulta de Croqui (Hierarquia Estrita de 4 Etapas: RAM -> Downloads -> Temp Cache -> Rede)
  // ---------------------------------------------------------------------------
  group('getCroqui (Hierarquia Estrita de 4 Etapas)', () {
    late ClienteHttpFake clienteHttpOnlineFake;
    late GerenciadorSessaoOnline sessaoHierarquica;
    late ServicoCroquiOnline servicoOnlineReal;
    late DatasetRepository repoHierarquico;

    setUp(() {
      clienteHttpOnlineFake = ClienteHttpFake();
      sessaoHierarquica = GerenciadorSessaoOnline();
      servicoOnlineReal = ServicoCroquiOnline(
        client: ClienteHttpAresta.paraTestes(clienteHttpOnlineFake),
        sessaoOnline: sessaoHierarquica,
        caminhoCacheVolatil: '${tempDir.path}/temp_cache',
      );
      repoHierarquico = DatasetRepository(
        editorDeCroqui: editor,
        gerenciadorSessaoOnline: sessaoHierarquica,
        servicoCroquiOnline: servicoOnlineReal,
      );
    });

    tearDown(() {
      servicoOnlineReal.dispose();
    });

    test('Etapa 1: Retorna croqui da RAM mesmo se houver versões em /downloads e temp_cache', () async {
      final picoId = 'pico_etapa1';
      final croquiRam = Croqui(id: picoId, nome: 'Croqui da RAM');
      repoHierarquico.gerenciadorSessaoOnline.registrarCroquiOnline(picoId, croquiRam);

      // Cria também no downloads com nome diferente para provar prioridade da RAM
      final picoDir = Directory('${editor.downloadsPath(tempDir.path)}/$picoId')..createSync(recursive: true);
      final croquiDownloads = Croqui(id: picoId, nome: 'Croqui de Downloads');
      File('${picoDir.path}/compilado.binarypb').writeAsBytesSync(croquiDownloads.writeToBuffer());

      final resultado = await repoHierarquico.getCroqui(picoId);

      expect(resultado, isNotNull);
      expect(resultado!.nome, equals('Croqui da RAM'));
      expect(clienteHttpOnlineFake.requisicoes, isEmpty);
    });

    test('Etapa 2: Retorna croqui de /downloads se não estiver na RAM, sem consultar rede', () async {
      final picoId = 'pico_etapa2';
      final picoDir = Directory('${editor.downloadsPath(tempDir.path)}/$picoId')..createSync(recursive: true);
      final croquiDownloads = Croqui(id: picoId, nome: 'Croqui de Downloads');
      File('${picoDir.path}/compilado.binarypb').writeAsBytesSync(croquiDownloads.writeToBuffer());

      final resultado = await repoHierarquico.getCroqui(picoId);

      expect(resultado, isNotNull);
      expect(resultado!.nome, equals('Croqui de Downloads'));
      expect(clienteHttpOnlineFake.requisicoes, isEmpty);
    });

    test('Etapa 3: Retorna croqui do temp_cache se não estiver na RAM nem em /downloads, sem chamar rede', () async {
      final picoId = 'pico_etapa3';
      final checksum = 'sha256_etapa3';

      // Configura índice com o checksum
      repoHierarquico.indiceData.value = Indice(
        croquis: [
          ResumoCroqui(
            id: picoId,
            nome: 'Pico Etapa 3',
            caminhoRelativo: 'picos/$picoId/compilado.binarypb',
            checksumSha256Croqui: checksum,
          ),
        ],
      );

      // Cria o arquivo no temp_cache
      final tempCacheDir = Directory('${tempDir.path}/temp_cache/$picoId')..createSync(recursive: true);
      final croquiTemp = Croqui(id: picoId, nome: 'Croqui do Temp Cache');
      File('${tempCacheDir.path}/compilado.binarypb.$checksum').writeAsBytesSync(croquiTemp.writeToBuffer());

      final resultado = await repoHierarquico.getCroqui(picoId);

      expect(resultado, isNotNull);
      expect(resultado!.nome, equals('Croqui do Temp Cache'));
      expect(repoHierarquico.gerenciadorSessaoOnline.obterCroquiOnline(picoId)?.nome, equals('Croqui do Temp Cache'));
      expect(clienteHttpOnlineFake.requisicoes, isEmpty);
    });

    test('Etapa 4: Busca via ServicoCroquiOnline com ?v=<checksum> quando não estiver em RAM, downloads nem temp_cache', () async {
      final picoId = 'pico_etapa4';
      final checksum = 'sha256_etapa4';

      repoHierarquico.indiceData.value = Indice(
        croquis: [
          ResumoCroqui(
            id: picoId,
            nome: 'Pico Etapa 4',
            caminhoRelativo: 'picos/$picoId/compilado.binarypb',
            checksumSha256Croqui: checksum,
          ),
        ],
      );

      final croquiRede = Croqui(id: picoId, nome: 'Croqui da Rede');
      final expectedUrl = '${editor.activeBaseUrl}/picos/$picoId/compilado.binarypb?v=$checksum';

      clienteHttpOnlineFake.respostasPorUrl[expectedUrl] =
          http.Response.bytes(croquiRede.writeToBuffer(), 200);

      final resultado = await repoHierarquico.getCroqui(picoId);

      expect(resultado, isNotNull);
      expect(resultado!.nome, equals('Croqui da Rede'));
      expect(
        repoHierarquico.gerenciadorSessaoOnline.obterCroquiOnline(picoId)?.nome,
        equals('Croqui da Rede'),
      );
      expect(
        clienteHttpOnlineFake.requisicoes.map((r) => r.url.toString()),
        [expectedUrl],
      );
    });

    test('Etapa 4 (fallback): Busca via metadadosDisponiveis de activeDataset quando indiceData não contém o resumo', () async {
      final picoId = 'pico_fallback_meta';
      final checksum = 'sha256_fallback';
      final caminhoRelativo = 'picos/$picoId/compilado.binarypb';

      repoHierarquico.indiceData.value = Indice(croquis: []);
      repoHierarquico.activeDataset.value = ConjuntoDadosCroqui(
        metadadosDisponiveis: [
          MetadadosIndice(
            id: picoId,
            nome: 'Pico Fallback Meta',
            caminhoRelativo: caminhoRelativo,
            checksumSha256Croqui: checksum,
          ),
        ],
        croquisBaixados: const [],
        picosDisponiveis: const [],
        picosBaixados: const [],
      );

      final croquiRede = Croqui(id: picoId, nome: 'Croqui Fallback Meta');
      final expectedUrl = '${editor.activeBaseUrl}/$caminhoRelativo?v=$checksum';

      clienteHttpOnlineFake.respostasPorUrl[expectedUrl] =
          http.Response.bytes(croquiRede.writeToBuffer(), 200);

      final resultado = await repoHierarquico.getCroqui(picoId);

      expect(resultado, isNotNull);
      expect(resultado!.nome, equals('Croqui Fallback Meta'));
      expect(
        clienteHttpOnlineFake.requisicoes.map((r) => r.url.toString()),
        [expectedUrl],
      );
    });

    test('Construtor padrão compartilha a mesma instância de GerenciadorSessaoOnline com ServicoCroquiOnline', () {
      final repoPadrao = DatasetRepository(editorDeCroqui: editor);
      expect(
        identical(
          repoPadrao.gerenciadorSessaoOnline,
          repoPadrao.servicoCroquiOnline.sessaoOnline,
        ),
        isTrue,
        reason: 'ServicoCroquiOnline deve compartilhar a mesma sessão online do repositório',
      );
    });

    test('Retorna null se o croqui não for encontrado em nenhuma etapa e rede falhar', () async {
      final picoId = 'pico_inexistente';

      final resultado = await repoHierarquico.getCroqui(picoId);

      expect(resultado, isNull);
    });

    test(
      'Etapa 4 baixa compilado.binarypb imediatamente em 1 RTT com ?v=<checksum_local> sem aguardar syncIndex, dispara syncIndex silencioso em background e preserva o SHA-256 real calculado em memória',
      () async {
        const picoId = 'pico_otimista_1rtt';
        const checksumAntigo = 'sha256_antigo_local';
        final croquiRede = Croqui(id: picoId, nome: 'Croqui Fresco da CDN');
        final bytesRede = croquiRede.writeToBuffer();
        final hashReal = sha256.convert(bytesRede).toString();

        // Servidor remoto retorna índice atualizado (bloqueado até liberarmos para provar 1 RTT sem await syncIndex)
        // e responde imediatamente ao download de compilado.binarypb
        final bloqueadorIndice = Completer<void>();
        final indiceRemoto = Indice(
          croquis: [
            ResumoCroqui(
              id: picoId,
              nome: 'Pico Sync CDN Atualizado',
              caminhoRelativo: 'picos/$picoId/compilado.binarypb',
              checksumSha256Croqui: hashReal,
            ),
          ],
        );
        final fakeHttpClient = _criarClienteIndiceFake(
          indiceRemoto,
          croquisRemotosPorCaminho: {
            'picos/$picoId/compilado.binarypb': bytesRede,
          },
          bloqueadorIndice: bloqueadorIndice,
        );
        final clienteHttp = ClienteHttpAresta.paraTestes(fakeHttpClient.cliente);
        final repoOtimista = DatasetRepository(
          editorDeCroqui: editor,
          gerenciadorSessaoOnline: repo.gerenciadorSessaoOnline,
          servicoCroquiOnline: ServicoCroquiOnline(
            client: clienteHttp,
            sessaoOnline: repo.gerenciadorSessaoOnline,
          ),
        );

        // Índice local em memória está com checksum antigo
        repoOtimista.indiceData.value = Indice(
          croquis: [
            ResumoCroqui(
              id: picoId,
              nome: 'Pico Sync CDN',
              caminhoRelativo: 'picos/$picoId/compilado.binarypb',
              checksumSha256Croqui: checksumAntigo,
            ),
          ],
        );

        final syncServiceAtivo = SyncService(
          datasetRepository: repoOtimista,
          client: clienteHttp,
          network: SyncNetwork(clienteHttp, Duration.zero),
        );
        addTearDown(() async {
          if (!bloqueadorIndice.isCompleted) {
            bloqueadorIndice.complete();
          }
          await syncServiceAtivo.tarefaMidiasEmSegundoPlano;
        });

        // 1. getCroqui deve concluir em 1 RTT ANTES de syncIndex terminar (bloqueadorIndice ainda pendente)
        final resultado = await repoOtimista.getCroqui(picoId).timeout(
          const Duration(milliseconds: 500),
          onTimeout: () {
            if (!bloqueadorIndice.isCompleted) {
              bloqueadorIndice.complete();
            }
            fail(
              'getCroqui bloqueou aguardando syncIndex em vez de baixar compilado.binarypb em 1 RTT',
            );
          },
        );
        expect(resultado?.nome, equals('Croqui Fresco da CDN'));
        expect(
          fakeHttpClient.urlsCroquiRequisitadas.single.queryParameters['v'],
          equals(checksumAntigo),
          reason:
              'Deve usar o checksum local imediatamente na query string sem aguardar syncIndex',
        );
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(
          fakeHttpClient.chamadasIndice(),
          equals(1),
          reason: 'Deve ter disparado syncIndex silenciosamente em background',
        );
        expect(
          repoOtimista.gerenciadorSessaoOnline.obterChecksum(picoId),
          equals(hashReal),
          reason:
              'Não deve sobrescrever o SHA-256 real calculado em memória pelo ServicoCroquiOnline com o checksum antigo do índice local',
        );

        // Libera o syncIndex em background e aguarda a propagação
        bloqueadorIndice.complete();
        await Future<void>.delayed(const Duration(milliseconds: 50));
        await syncServiceAtivo.tarefaMidiasEmSegundoPlano;
        expect(
          repoOtimista.indiceData.value?.croquis.single.checksumSha256Croqui,
          equals(hashReal),
        );

        // 2. Com indiceJaSincronizado=true, não deve disparar novo syncIndex
        repoOtimista.gerenciadorSessaoOnline.removerSessao(picoId);
        final cacheRoot =
            await repoOtimista.servicoCroquiOnline.obterDiretorioCache();
        final dirCachePico = Directory('$cacheRoot/$picoId');
        if (dirCachePico.existsSync()) {
          dirCachePico.deleteSync(recursive: true);
        }

        final resultadoSemReSync = await repoOtimista.getCroqui(
          picoId,
          indiceJaSincronizado: true,
        );
        expect(resultadoSemReSync?.nome, equals('Croqui Fresco da CDN'));
        expect(
          fakeHttpClient.chamadasIndice(),
          equals(1),
          reason:
              'Não deve chamar syncIndex novamente quando indiceJaSincronizado=true',
        );
      },
    );

    test(
      'Etapa 4 aguarda syncIndex como fallback quando o pico ainda não consta no índice local e baixa da CDN em seguida',
      () async {
        const picoId = 'pico_novo_ausente_localmente';
        final croquiRede = Croqui(id: picoId, nome: 'Pico Descoberto no Sync');
        final bytesRede = croquiRede.writeToBuffer();
        final hashReal = sha256.convert(bytesRede).toString();

        final indiceRemoto = Indice(
          croquis: [
            ResumoCroqui(
              id: picoId,
              nome: 'Pico Descoberto no Sync',
              caminhoRelativo: 'picos/$picoId/compilado.binarypb',
              checksumSha256Croqui: hashReal,
            ),
          ],
        );
        final fakeHttpClient = _criarClienteIndiceFake(
          indiceRemoto,
          croquisRemotosPorCaminho: {
            'picos/$picoId/compilado.binarypb': bytesRede,
          },
        );
        final clienteHttp = ClienteHttpAresta.paraTestes(fakeHttpClient.cliente);
        final repoFallback = DatasetRepository(
          editorDeCroqui: editor,
          gerenciadorSessaoOnline: repo.gerenciadorSessaoOnline,
          servicoCroquiOnline: ServicoCroquiOnline(
            client: clienteHttp,
            sessaoOnline: repo.gerenciadorSessaoOnline,
          ),
        );
        // Índice local inicialmente vazio (não conhece picoId)
        repoFallback.indiceData.value = Indice(croquis: []);

        final syncServiceAtivo = SyncService(
          datasetRepository: repoFallback,
          client: clienteHttp,
          network: SyncNetwork(clienteHttp, Duration.zero),
        );
        addTearDown(() async {
          await syncServiceAtivo.tarefaMidiasEmSegundoPlano;
        });

        final resultado = await repoFallback.getCroqui(picoId);

        expect(resultado?.nome, equals('Pico Descoberto no Sync'));
        expect(fakeHttpClient.chamadasIndice(), equals(1));
        expect(
          fakeHttpClient.urlsCroquiRequisitadas.single.queryParameters['v'],
          equals(hashReal),
        );
      },
    );

    test(
      'Etapa 4 não dispara syncIndex em background quando carregarCroquiRemoto falha offline e faz curto-circuito quando syncIndex de fallback resulta em SyncStatus.offline',
      () async {
        const picoPresenteNoIndice = 'pico_offline_sem_sync_bg';
        const picoAusenteEmMemoria = 'pico_ausente_mem_offline';

        // Persistimos no disco um indice.binarypb contendo picoAusenteEmMemoria,
        // mas deixamos indiceData em memória sem ele para exercitar o fallback de syncIndex offline.
        final indiceNoDisco = Indice(
          croquis: [
            ResumoCroqui(
              id: picoAusenteEmMemoria,
              nome: 'Pico No Disco',
              caminhoRelativo: 'picos/$picoAusenteEmMemoria/compilado.binarypb',
              checksumSha256Croqui: 'sha_disco_1',
            ),
          ],
        );
        final indiceFile = File(editor.indicePath(tempDir.path));
        await indiceFile.parent.create(recursive: true);
        await indiceFile.writeAsBytes(indiceNoDisco.writeToBuffer());

        final fakeOfflineHttp = _criarClienteIndiceFake(
          Indice(),
          simularOffline: true,
        );
        final clienteHttp = ClienteHttpAresta.paraTestes(fakeOfflineHttp.cliente);
        final repoOffline = DatasetRepository(
          editorDeCroqui: editor,
          gerenciadorSessaoOnline: repo.gerenciadorSessaoOnline,
          servicoCroquiOnline: ServicoCroquiOnline(
            client: clienteHttp,
            sessaoOnline: repo.gerenciadorSessaoOnline,
          ),
        );
        repoOffline.indiceData.value = Indice(
          croquis: [
            ResumoCroqui(
              id: picoPresenteNoIndice,
              nome: 'Pico Presente No Indice',
              caminhoRelativo: 'picos/$picoPresenteNoIndice/compilado.binarypb',
              checksumSha256Croqui: 'sha_local_1',
            ),
          ],
        );

        final syncServiceAtivo = SyncService(
          datasetRepository: repoOffline,
          client: clienteHttp,
          network: SyncNetwork(clienteHttp, Duration.zero),
        );
        addTearDown(() async {
          await syncServiceAtivo.tarefaMidiasEmSegundoPlano;
        });

        // Caso A: pico já consta no índice local em memória, mas carregarCroquiRemoto falha offline ->
        // NÃO deve disparar syncIndex em background!
        final resPresente = await repoOffline.getCroqui(picoPresenteNoIndice);
        expect(resPresente, isNull);
        final chamadasCroquiAposCasoA =
            fakeOfflineHttp.urlsCroquiRequisitadas.length;
        expect(chamadasCroquiAposCasoA, greaterThan(0));
        expect(
          fakeOfflineHttp.chamadasIndice(),
          equals(0),
          reason:
              'Quando carregarCroquiRemoto falha offline, não deve disparar syncIndex em background',
        );

        // Caso B: pico não consta no índice em memória -> chama syncIndex de fallback ->
        // syncIndex falha com SyncStatus.offline (e carrega indiceNoDisco) ->
        // getCroqui deve fazer curto-circuito imediato sem chamar carregarCroquiRemoto!
        final resAusente = await repoOffline.getCroqui(picoAusenteEmMemoria);
        expect(resAusente, isNull);
        expect(syncServiceAtivo.syncStatus.value, equals(SyncStatus.offline));
        expect(
          fakeOfflineHttp.urlsCroquiRequisitadas.length,
          equals(chamadasCroquiAposCasoA),
          reason:
              'Quando syncIndex de fallback resulta em SyncStatus.offline, não deve tentar carregarCroquiRemoto',
        );
      },
    );
  });

  // ---------------------------------------------------------------------------
  // Pré-bundling (Unpack Assets)
  // ---------------------------------------------------------------------------
  group('_unpackPreloadedAssets', () {
    late AppLoggerFake mockLogger;

    setUp(() {
      mockLogger = AppLoggerFake();
      AppLogger.instance = mockLogger;
    });

    test(
      'deve logar erro se falhar ao carregar o indice do bundle (ex: pasta não existe)',
      () async {
        repo.assetBundle = AssetBundleFake(
          chavesComErroIniciais: {'assets/preload/indice.binarypb'},
        );

        // Chamamos init que por sua vez chama _unpackPreloadedAssets na ausência de diretórios
        await repo.init();

        expect(mockLogger.recordedErrors.isNotEmpty, isTrue);
        expect(
          mockLogger.recordedErrors.any(
            (e) => e['contextMessage'].contains('Preload de indice.binarypb'),
          ),
          isTrue,
        );
      },
    );

    test(
      'deve logar erro se falhar ao carregar uma thumbnail específica',
      () async {
        final mockIndice = Indice()
          ..croquis.add(
            ResumoCroqui()
              ..id = 'pico_sem_thumb'
              ..caminhoRelativo = 'picos/pico_sem_thumb.binarypb',
          );
        final indiceBytes = mockIndice.writeToBuffer();

        repo.assetBundle = AssetBundleFake(
          binariosIniciais: {'assets/preload/indice.binarypb': indiceBytes},
          chavesComErroIniciais: {
            'assets/preload/thumbnails/pico_sem_thumb.webp',
          },
        );

        await repo.init();

        // O índice foi carregado com sucesso, mas a thumbnail falhou
        expect(mockLogger.recordedErrors.isNotEmpty, isTrue);
        expect(
          mockLogger.recordedErrors.any(
            (e) => e['contextMessage'].contains(
              'Erro ao carregar thumbnail pico_sem_thumb',
            ),
          ),
          isTrue,
        );
      },
    );

    test(
      'deve definir a cached_data_version para evitar tela de migração na primeira instalação',
      () async {
        SharedPreferences.setMockInitialValues({});
        final mockIndice = Indice();
        repo.assetBundle = AssetBundleFake(
          binariosIniciais: {
            'assets/preload/indice.binarypb': mockIndice.writeToBuffer(),
          },
        );

        await repo.init();

        final prefs = await SharedPreferences.getInstance();
        expect(
          prefs.getInt('cached_data_version'),
          equals(NetworkConstants.kDataVersion),
        );
      },
    );

    test(
      'init deve extrair catalogo.db do preload mesmo quando indice.binarypb ja existir no disco',
      () async {
        final indiceExistente = Indice(
          croquis: [
            ResumoCroqui(id: 'pico_existente', nome: 'Pico Existente'),
          ],
        );
        final indiceFile = File(editor.indicePath(tempDir.path));
        await indiceFile.parent.create(recursive: true);
        await indiceFile.writeAsBytes(indiceExistente.writeToBuffer());

        final catalogoFile = File(editor.catalogoPath(tempDir.path));
        expect(catalogoFile.existsSync(), isFalse);

        repo.assetBundle = AssetBundleFake(
          binariosIniciais: {
            'assets/preload/catalogo.db': [83, 81, 76, 51],
          },
        );
        await repo.init();

        expect(catalogoFile.existsSync(), isTrue);
        expect(catalogoFile.readAsBytesSync(), equals([83, 81, 76, 51]));
      },
    );
  });

  group('Tabela de Dispersão de Hashes de Mídia', () {
    test('obterSha256DaMidia resolve thumbnail indexada do Indice', () async {
      final indice = Indice()
        ..croquis.add(
          ResumoCroqui()
            ..id = 'pico_ouro_preto'
            ..checksumSha256Thumbnail = 'hash_thumb_123',
        );

      await repo.loadIndiceToMemory(indice);

      expect(
        repo.obterSha256DaMidia('pico_ouro_preto', 'thumbnails/pico_ouro_preto.webp'),
        equals('hash_thumb_123'),
      );
      expect(
        repo.obterSha256DaMidia('pico_ouro_preto', 'pico_ouro_preto.webp'),
        equals('hash_thumb_123'),
      );
    });

    test('obterSha256DaMidia resolve arquivo externo indexado do Croqui', () {
      final croqui = Croqui()
        ..arquivosExternos.add(
          ArquivoExterno(
            caminho: 'setores/principal/mapa.webp',
            checksumSha256: 'sha_mapa_xyz',
          ),
        );

      repo.indexarMidiasDoCroqui('pico_ouro_preto', croqui);

      expect(
        repo.obterSha256DaMidia('pico_ouro_preto', 'setores/principal/mapa.webp'),
        equals('sha_mapa_xyz'),
      );
      expect(
        repo.obterSha256DaMidia('pico_ouro_preto', '/setores/principal/mapa.webp'),
        equals('sha_mapa_xyz'),
      );
    });

    test('obterSha256DaMidia retorna null para pico ou mídia inexistente', () {
      expect(repo.obterSha256DaMidia('pico_fantasma', 'mapa.webp'), isNull);
      expect(repo.obterSha256DaMidia('pico_ouro_preto', 'arquivo_inexistente.jpg'), isNull);
    });

    test('obterSha256DaMidia resolve mídia a partir do GerenciadorSessaoOnline se não indexada previamente', () {
      final croqui = Croqui()
        ..arquivosExternos.add(
          ArquivoExterno(
            caminho: 'croqui_online.webp',
            checksumSha256: 'sha_online_999',
          ),
        );
      repo.gerenciadorSessaoOnline.registrarCroquiOnline('pico_online_1', croqui);

      expect(
        repo.obterSha256DaMidia('pico_online_1', 'croqui_online.webp'),
        equals('sha_online_999'),
      );
    });

    test('TDD 1.3: obterSha256DaMidia deve resolver mídia de croqui online mesmo quando índice já indexou thumbnail do pico', () async {
      final indice = Indice()
        ..croquis.add(
          ResumoCroqui()
            ..id = 'pico_com_thumb'
            ..checksumSha256Thumbnail = 'hash_thumb_123',
        );
      await repo.loadIndiceToMemory(indice);

      expect(
        repo.obterSha256DaMidia('pico_com_thumb', 'thumbnails/pico_com_thumb.webp'),
        equals('hash_thumb_123'),
      );

      final croquiOnline = Croqui()
        ..arquivosExternos.add(
          ArquivoExterno(
            caminho: 'imagens/mapa_setor.webp',
            checksumSha256: 'hash_mapa_456',
          ),
        );
      repo.gerenciadorSessaoOnline.registrarCroquiOnline('pico_com_thumb', croquiOnline);

      expect(
        repo.obterSha256DaMidia('pico_com_thumb', 'imagens/mapa_setor.webp'),
        equals('hash_mapa_456'),
      );
    });

    test('TDD: loadIndiceToMemory e obterSha256DaMidia não colidem hash de thumbnails/<id>.webp do Indice com imagens/thumbnail.webp de arquivosExternos', () async {
      final indice = Indice()
        ..croquis.add(
          ResumoCroqui()
            ..id = 'pico_capa_vs_thumb'
            ..checksumSha256Thumbnail = 'hash_catalogo_600x600',
        );
      await repo.loadIndiceToMemory(indice);

      // Antes de indexar o croqui, imagens/thumbnail.webp não deve receber o hash do catálogo
      expect(
        repo.obterSha256DaMidia('pico_capa_vs_thumb', 'imagens/thumbnail.webp'),
        isNull,
      );

      final croquiOnline = Croqui()
        ..arquivosExternos.add(
          ArquivoExterno(
            caminho: 'imagens/thumbnail.webp',
            checksumSha256: 'hash_capa_interna_1200x1200',
          ),
        );
      repo.gerenciadorSessaoOnline.registrarCroquiOnline('pico_capa_vs_thumb', croquiOnline);

      expect(
        repo.obterSha256DaMidia('pico_capa_vs_thumb', 'thumbnails/pico_capa_vs_thumb.webp'),
        equals('hash_catalogo_600x600'),
      );
      expect(
        repo.obterSha256DaMidia('pico_capa_vs_thumb', 'imagens/thumbnail.webp'),
        equals('hash_capa_interna_1200x1200'),
      );
    });

    test('TDD 1.3: obterSha256DaMidia e indexarMidiasDoCroqui devem normalizar caminhos com ./ e barras invertidas', () {
      final croqui = Croqui()
        ..arquivosExternos.addAll([
          ArquivoExterno(
            caminho: r'.\imagens\setor_1.webp',
            checksumSha256: 'hash_normalizado_1',
          ),
          ArquivoExterno(
            caminho: './mapas/geral.webp',
            checksumSha256: 'hash_normalizado_2',
          ),
        ]);

      repo.indexarMidiasDoCroqui('pico_normalizacao', croqui);

      expect(repo.obterSha256DaMidia('pico_normalizacao', 'imagens/setor_1.webp'), equals('hash_normalizado_1'));
      expect(repo.obterSha256DaMidia('pico_normalizacao', r'.\imagens\setor_1.webp'), equals('hash_normalizado_1'));
      expect(repo.obterSha256DaMidia('pico_normalizacao', r'imagens\setor_1.webp'), equals('hash_normalizado_1'));
      expect(repo.obterSha256DaMidia('pico_normalizacao', './imagens/setor_1.webp'), equals('hash_normalizado_1'));
      expect(repo.obterSha256DaMidia('pico_normalizacao', 'mapas/geral.webp'), equals('hash_normalizado_2'));
      expect(repo.obterSha256DaMidia('pico_normalizacao', r'.\mapas\geral.webp'), equals('hash_normalizado_2'));
    });

    test('isPicoDownloaded retorna true apenas para picos presentes em picosBaixados', () {
      expect(repo.isPicoDownloaded('pico_qualquer'), isFalse);

      repo.activeDataset.value = ConjuntoDadosCroqui(
        picosDisponiveis: [
          {'id': 'pico_1', 'nome': 'Pico 1'},
          {'id': 'pico_2', 'nome': 'Pico 2'},
        ],
        picosBaixados: [
          {'id': 'pico_1', 'nome': 'Pico 1'},
        ],
      );

      expect(repo.isPicoDownloaded('pico_1'), isTrue);
      expect(repo.isPicoDownloaded('pico_2'), isFalse);
    });

    test('updateDatasetAfterDownload preserva e atualiza o croqui no GerenciadorSessaoOnline', () async {
      const picoId = 'pico_1';
      final croquiBaixado = Croqui(id: picoId)..nome = 'Pico Baixado Atualizado';
      final downloadsDir = Directory('${editor.downloadsPath(tempDir.path)}/$picoId');
      await downloadsDir.create(recursive: true);
      final arquivoCompilado = File('${downloadsDir.path}/compilado.binarypb');
      await arquivoCompilado.writeAsBytes(croquiBaixado.writeToBuffer());

      repo.activeDataset.value = ConjuntoDadosCroqui(
        picosDisponiveis: [
          {'id': picoId, 'nome': 'Pico 1'},
        ],
        picosBaixados: [],
      );

      repo.gerenciadorSessaoOnline.registrarCroquiOnline(
        picoId,
        Croqui(id: picoId)..nome = 'Versao Antiga Online',
        etag: 'etag_123',
      );
      expect(repo.gerenciadorSessaoOnline.obterCroquiOnline(picoId), isNotNull);

      await repo.updateDatasetAfterDownload(picoId);

      // Não deve ter sido apagado, mas sim atualizado com a versão baixada no armazenamento local
      final croquiMemoria = repo.gerenciadorSessaoOnline.obterCroquiOnline(picoId);
      expect(croquiMemoria, isNotNull);
      expect(croquiMemoria?.nome, equals('Pico Baixado Atualizado'));
    });

    test('notificarAtualizacaoSessaoOnline re-indexa mídias e atualiza activeDataset', () {
      final croqui = Croqui(id: 'pico_online_1')
        ..arquivosExternos.add(
          ArquivoExterno(
            caminho: 'mapa_novo.webp',
            checksumSha256: 'sha_novo_123',
          ),
        );
      repo.gerenciadorSessaoOnline.registrarCroquiOnline('pico_online_1', croqui);
      repo.activeDataset.value = ConjuntoDadosCroqui(
        picosDisponiveis: [
          {'id': 'pico_online_1', 'nome': 'Pico Online 1'},
        ],
        picosBaixados: [],
      );

      bool activeDatasetNotificou = false;
      repo.activeDataset.addListener(() {
        activeDatasetNotificou = true;
      });

      repo.notificarAtualizacaoSessaoOnline('pico_online_1');

      expect(activeDatasetNotificou, isTrue);
      expect(
        repo.obterSha256DaMidia('pico_online_1', 'mapa_novo.webp'),
        equals('sha_novo_123'),
      );
    });

    test('notificarCroquiOnlineAtualizadoNaUI notifica notificadorCroquiAtualizado', () {
      String? nomeNotificado;
      repo.notificadorCroquiAtualizado.addListener(() {
        nomeNotificado = repo.notificadorCroquiAtualizado.value;
      });

      repo.notificarCroquiOnlineAtualizadoNaUI('Pedra do Baú');

      expect(nomeNotificado, equals('Pedra do Baú'));
    });

    group('DatasetRepository - Invalidação de Croquis e Trajetos Obsoletos', () {
      test('deve limpar o cache estático de caminhos em ConstrutorCaminhoTrajeto', () {
        const chave = 'mapa_teste#linha_1';
        final caminho1 = ConstrutorCaminhoTrajeto.obterCaminho(
          chaveCache: chave,
          caminhoSvg: 'M 0 0 L 100 100',
          estilo: LinhaTrajeto_EstiloTraco.SOLIDO,
        );

        // Confirma que estava no cache
        final mesmoCaminho = ConstrutorCaminhoTrajeto.obterCaminho(
          chaveCache: chave,
          caminhoSvg: 'M 0 0 L 100 100',
          estilo: LinhaTrajeto_EstiloTraco.SOLIDO,
        );
        expect(identical(caminho1, mesmoCaminho), isTrue);

        repo.invalidarCroquisObsoletos();

        // Após invalidar, o cache deve ter sido limpo
        final caminhoAposLimpeza = ConstrutorCaminhoTrajeto.obterCaminho(
          chaveCache: chave,
          caminhoSvg: 'M 0 0 L 100 100',
          estilo: LinhaTrajeto_EstiloTraco.SOLIDO,
        );
        expect(identical(caminho1, caminhoAposLimpeza), isFalse);
      });

      test('deve remover da sessão online os picos com checksum divergente no novo índice quando fechados', () {
        final croquiDesatualizado = Croqui(id: 'pico_desatualizado');
        final croquiInalterado = Croqui(id: 'pico_inalterado');

        repo.gerenciadorSessaoOnline.registrarCroquiOnline(
          'pico_desatualizado',
          croquiDesatualizado,
          checksumSha256: 'sha_antigo_123',
        );
        repo.gerenciadorSessaoOnline.registrarCroquiOnline(
          'pico_inalterado',
          croquiInalterado,
          checksumSha256: 'sha_constante_456',
        );

        final novoIndice = Indice()
          ..croquis.addAll([
            ResumoCroqui(
              id: 'pico_desatualizado',
              checksumSha256Croqui: 'sha_novo_999',
            ),
            ResumoCroqui(
              id: 'pico_inalterado',
              checksumSha256Croqui: 'sha_constante_456',
            ),
          ]);

        repo.invalidarCroquisObsoletos(novoIndice: novoIndice);

        expect(repo.gerenciadorSessaoOnline.obterCroquiOnline('pico_desatualizado'), isNull);
        expect(repo.gerenciadorSessaoOnline.obterCroquiOnline('pico_inalterado'), isNotNull);
      });

      test('deve remover da sessão online os picos listados em picosAtualizados', () {
        final croqui = Croqui(id: 'pico_disco');
        repo.gerenciadorSessaoOnline.registrarCroquiOnline('pico_disco', croqui);

        repo.invalidarCroquisObsoletos(picosAtualizados: ['pico_disco']);

        expect(repo.gerenciadorSessaoOnline.obterCroquiOnline('pico_disco'), isNull);
      });

      test('não deve remover da sessão online o pico que estiver atualmente aberto (picoAbertoId)', () {
        final croqui = Croqui(id: 'pico_em_uso');
        repo.gerenciadorSessaoOnline.registrarCroquiOnline(
          'pico_em_uso',
          croqui,
          checksumSha256: 'sha_antigo',
        );

        final novoIndice = Indice()
          ..croquis.add(
            ResumoCroqui(
              id: 'pico_em_uso',
              checksumSha256Croqui: 'sha_novo',
            ),
          );

        repo.invalidarCroquisObsoletos(
          novoIndice: novoIndice,
          picosAtualizados: ['pico_em_uso'],
          picoAbertoId: 'pico_em_uso',
        );

        expect(repo.gerenciadorSessaoOnline.obterCroquiOnline('pico_em_uso'), isNotNull);
      });
    });

    group('obterDataAtualizacaoCroqui', () {
      test('retorna DateTime a partir do resumo em indiceData', () {
        final timestampProto = Timestamp.fromDateTime(DateTime.utc(2026, 9, 18, 1, 54, 49));
        final indice = Indice()
          ..croquis.add(
            ResumoCroqui()
              ..id = 'pico_18_set'
              ..timestampUpdate = timestampProto,
          );
        repo.indiceData.value = indice;

        final data = repo.obterDataAtualizacaoCroqui('pico_18_set');
        expect(data, isNotNull);
        expect(data?.toUtc().year, 2026);
        expect(data?.toUtc().month, 9);
        expect(data?.toUtc().day, 18);
      });

      test('retorna DateTime a partir de activeDataset (picosDisponiveis)', () {
        repo.indiceData.value = null;
        repo.activeDataset.value = ConjuntoDadosCroqui(
          picosDisponiveis: [
            {
              'id': 'pico_ativo',
              'dataUpdate': '2026-09-18T01:54:49.000Z',
            },
          ],
          picosBaixados: [],
        );

        final data = repo.obterDataAtualizacaoCroqui('pico_ativo');
        expect(data, isNotNull);
        expect(data?.toUtc().year, 2026);
        expect(data?.toUtc().month, 9);
        expect(data?.toUtc().day, 18);
      });

      test('retorna null se o pico não for encontrado', () {
        repo.indiceData.value = Indice();
        repo.activeDataset.value = ConjuntoDadosCroqui.vazio();

        expect(repo.obterDataAtualizacaoCroqui('pico_inexistente'), isNull);
      });
    });

    group('Isolamento Modo Experimental vs Modo Oficial', () {
      test(
        'alternar entre Modo Oficial e Modo Experimental deve limpar gerenciadorSessaoOnline e tabela de hashes',
        () async {
          final croquiExperimental = Croqui(id: 'pico_exp_1', nome: 'Pico Experimental')
            ..arquivosExternos.add(
              ArquivoExterno(
                caminho: 'imagens/exp.webp',
                checksumSha256: 'sha_exp_111',
              ),
            );
          editor.isExperimentalMode.value = true;
          repo.gerenciadorSessaoOnline.registrarCroquiOnline(
            'pico_exp_1',
            croquiExperimental,
            etag: 'etag_exp',
            checksumSha256: 'sha_croqui_exp',
          );
          repo.indexarMidiasDoCroqui('pico_exp_1', croquiExperimental);

          expect(
            repo.gerenciadorSessaoOnline.obterCroquiOnline('pico_exp_1'),
            isNotNull,
          );
          expect(
            repo.obterSha256DaMidia('pico_exp_1', 'imagens/exp.webp'),
            equals('sha_exp_111'),
          );

          // Alterna de volta para Modo Oficial
          editor.isExperimentalMode.value = false;

          expect(
            repo.gerenciadorSessaoOnline.obterCroquiOnline('pico_exp_1'),
            isNull,
          );
          expect(
            repo.obterSha256DaMidia('pico_exp_1', 'imagens/exp.webp'),
            isNull,
          );
        },
      );

      test(
        'nukeExperimentalData deve fechar o catalogo.db experimental aberto pelo DatasetRepository antes de apagar o diretorio experimental',
        () async {
          editor.isExperimentalMode.value = true;
          final expDir = Directory('${tempDir.path}/editor/experimental')
            ..createSync(recursive: true);
          final arquivoCatalogoExp = File('${expDir.path}/catalogo.db')
            ..writeAsBytesSync([1, 2, 3, 4]);

          expect(editor.aoAntesDeLimparDadosExperimentais, isNotNull);

          await editor.nukeExperimentalData();

          expect(arquivoCatalogoExp.existsSync(), isFalse);
          expect(expDir.existsSync(), isFalse);
          expect(editor.isExperimentalMode.value, isFalse);
        },
      );
    });

    group('updatePriorityAfterNavigation (Reordenação em Memória)', () {
      test(
        'reordena picosBaixados e croquisBaixados em memória preservando instâncias já carregadas sem reler disco',
        () async {
          final croquiA = Croqui(
            id: 'pico_a',
            nome: 'Pico A',
            picos: [Pico(nome: 'Pico A')],
          );
          final croquiB = Croqui(
            id: 'pico_b',
            nome: 'Pico B',
            picos: [Pico(nome: 'Pico B')],
          );

          final resumoA = ResumoPico(
            id: 'pico_a',
            nome: 'Pico A',
            local: 'MG',
            isDownloaded: true,
            croqui: croquiA,
            pico: croquiA.picos.first,
          );
          final resumoB = ResumoPico(
            id: 'pico_b',
            nome: 'Pico B',
            local: 'MG',
            isDownloaded: true,
            croqui: croquiB,
            pico: croquiB.picos.first,
          );

          repo.activeDataset.value = ConjuntoDadosCroqui(
            picosDisponiveis: [
              const ResumoPico(id: 'pico_a', nome: 'Pico A', local: 'MG'),
              const ResumoPico(id: 'pico_b', nome: 'Pico B', local: 'MG'),
            ],
            picosBaixados: [resumoA, resumoB],
            croquisBaixados: [croquiA, croquiB],
          );

          await repo.updatePriorityAfterNavigation('pico_b');

          final picosBaixados = repo.activeDataset.value!.picosBaixados;
          final croquisBaixados = repo.activeDataset.value!.croquisBaixados;

          expect(picosBaixados.map((p) => p.id).toList(), equals(['pico_b', 'pico_a']));
          expect(croquisBaixados.map((c) => c.id).toList(), equals(['pico_b', 'pico_a']));
          expect(identical(picosBaixados[0].croqui, croquiB), isTrue);
          expect(identical(picosBaixados[1].croqui, croquiA), isTrue);

          final prioridades =
              await repo.gerenciadorPrioridade.obterListaPrioridade(tempDir.path);
          expect(prioridades.first, equals('pico_b'));
        },
      );

      test(
        'não reconstrói picosBaixados nem emite notificação redundante ao abrir croqui online ou já no topo',
        () async {
          final croquiA = Croqui(
            id: 'pico_a',
            nome: 'Pico A',
            picos: [Pico(nome: 'Pico A')],
          );
          final resumoA = ResumoPico(
            id: 'pico_a',
            nome: 'Pico A',
            local: 'MG',
            isDownloaded: true,
            croqui: croquiA,
            pico: croquiA.picos.first,
          );

          repo.activeDataset.value = ConjuntoDadosCroqui(
            picosDisponiveis: [
              const ResumoPico(id: 'pico_a', nome: 'Pico A', local: 'MG'),
              const ResumoPico(id: 'pico_online', nome: 'Pico Online', local: 'SP'),
            ],
            picosBaixados: [resumoA],
            croquisBaixados: [croquiA],
          );

          int notificacoes = 0;
          repo.activeDataset.addListener(() => notificacoes++);

          await repo.updatePriorityAfterNavigation('pico_online');
          expect(notificacoes, equals(0));
          expect(repo.activeDataset.value!.picosBaixados.length, equals(1));

          // Exercita resolverUrlDiretorioOnline do GerenciadorTraducaoCroqui para croqui não baixado
          repo.indiceData.value = Indice(
            croquis: [
              ResumoCroqui(
                id: 'pico_online',
                caminhoRelativo: 'picos/pico_online/compilado.binarypb',
              ),
            ],
          );
          await ControladorIdiomaApp.instancia.definirIdioma(IdiomaApp.ingles);
          addTearDown(
            ControladorIdiomaApp.instancia.restaurarPadraoEmMemoria,
          );
          await repo.gerenciadorTraducao.garantirCarregado(
            'pico_online',
            Croqui(
              id: 'pico_online',
              arquivosExternos: [
                ArquivoExterno(
                  caminho: 'traducoes/en.binarypb',
                  checksumSha256: 'a' * 64,
                ),
              ],
              picos: [Pico(nome: 'Pico Online')],
            )..ensurePrecomputados().idiomasTraducaoDisponiveis.add('en'),
          );
          expect(identical(repo.activeDataset.value!.picosBaixados.first.croqui, croquiA), isTrue);

          await repo.updatePriorityAfterNavigation('pico_a');
          expect(notificacoes, equals(0));
        },
      );

      test(
        'loadIndiceToMemory, updateDatasetAfterDownload e deleteCrag reaproveitam instâncias de Croqui já em memória para picos inalterados',
        () async {
          final downloadsPath = editor.downloadsPath(tempDir.path);
          final dirPico1 = Directory('$downloadsPath/pico_1')..createSync(recursive: true);
          final dirPico2 = Directory('$downloadsPath/pico_2')..createSync(recursive: true);

          final croqui1Disco = Croqui(
            id: 'pico_1',
            nome: 'Pico 1',
            picos: [Pico(nome: 'Pico 1')],
          );
          final croqui2Disco = Croqui(
            id: 'pico_2',
            nome: 'Pico 2',
            picos: [Pico(nome: 'Pico 2')],
          );
          File('${dirPico1.path}/compilado.binarypb')
              .writeAsBytesSync(croqui1Disco.writeToBuffer());

          final indice = Indice(
            croquis: [
              ResumoCroqui(
                id: 'pico_1',
                nome: 'Pico 1',
                caminhoRelativo: 'picos/pico_1/compilado.binarypb',
                checksumSha256Croqui: 'sha_pico_1_v1',
              ),
              ResumoCroqui(
                id: 'pico_2',
                nome: 'Pico 2',
                caminhoRelativo: 'picos/pico_2/compilado.binarypb',
                checksumSha256Croqui: 'sha_pico_2_v1',
              ),
            ],
          );

          await repo.loadIndiceToMemory(indice);
          expect(
            repo.activeDataset.value!.picosBaixados
                .firstWhere((p) => p.id == 'pico_1')
                .croqui,
            isNull,
            reason: 'No cold start, pico_1 não deve ser desserializado antecipadamente',
          );

          // Abre pico_1 sob demanda para carregá-lo em memória
          final croqui1EmMemoria = await repo.getCroqui('pico_1');
          expect(croqui1EmMemoria, isNotNull);
          expect(
            identical(
              repo.activeDataset.value!.picosBaixados
                  .firstWhere((p) => p.id == 'pico_1')
                  .croqui,
              croqui1EmMemoria,
            ),
            isTrue,
          );

          // 1. Recarregar o mesmo índice com mesmo checksum deve reaproveitar a instância em memória
          await repo.loadIndiceToMemory(indice);
          final croqui1AposReloadIndice = repo.activeDataset.value!.picosBaixados
              .firstWhere((p) => p.id == 'pico_1')
              .croqui;
          expect(
            identical(croqui1AposReloadIndice, croqui1EmMemoria),
            isTrue,
            reason: 'loadIndiceToMemory deve reaproveitar Croqui em memória quando o checksum não mudou',
          );

          // 1b. Fase 1 de syncIndex com checksum novo deve preservar Croqui em memória para evitar flash de loading antes da Fase 2
          final indiceComChecksumNovo = Indice(
            croquis: [
              ResumoCroqui(
                id: 'pico_1',
                nome: 'Pico 1',
                caminhoRelativo: 'picos/pico_1/compilado.binarypb',
                checksumSha256Croqui: 'sha_pico_1_v2_novo',
              ),
              ResumoCroqui(
                id: 'pico_2',
                nome: 'Pico 2',
                caminhoRelativo: 'picos/pico_2/compilado.binarypb',
                checksumSha256Croqui: 'sha_pico_2_v1',
              ),
            ],
          );
          await repo.loadIndiceToMemory(indiceComChecksumNovo);
          final resumoPico1Fase1 = repo.activeDataset.value!.picosBaixados
              .firstWhere((p) => p.id == 'pico_1');
          expect(
            identical(resumoPico1Fase1.croqui, croqui1EmMemoria),
            isTrue,
            reason:
                'loadIndiceToMemory deve preservar o Croqui em memória mesmo quando o checksum do índice muda na Fase 1 do syncIndex',
          );
          expect(resumoPico1Fase1.checksum, equals('sha_pico_1_v2_novo'));

          // 2. Concluir download de pico_2 deve reaproveitar a instância de pico_1 em memória
          File('${dirPico2.path}/compilado.binarypb')
              .writeAsBytesSync(croqui2Disco.writeToBuffer());
          await repo.updateDatasetAfterDownload('pico_2');

          final croqui1AposDownloadPico2 = repo.activeDataset.value!.picosBaixados
              .firstWhere((p) => p.id == 'pico_1')
              .croqui;
          expect(
            identical(croqui1AposDownloadPico2, croqui1EmMemoria),
            isTrue,
            reason: 'updateDatasetAfterDownload deve reaproveitar Croqui de outros picos já em memória',
          );

          // 3. Excluir pico_2 deve reaproveitar a instância de pico_1 em memória
          await repo.deleteCrag('pico_2');
          final croqui1AposExclusaoPico2 = repo.activeDataset.value!.picosBaixados
              .firstWhere((p) => p.id == 'pico_1')
              .croqui;
          expect(
            identical(croqui1AposExclusaoPico2, croqui1EmMemoria),
            isTrue,
            reason: 'deleteCrag deve reaproveitar Croqui dos demais picos já em memória',
          );
        },
      );
      test(
        'obterUltimaOrigemResolucao registra corretamente memoria, offline, temp_cache e cdn_online em getCroqui',
        () async {
          final croquiBase = Croqui(
            id: 'pico_origem',
            nome: 'Pico Origem',
            picos: [Pico(nome: 'Pico Origem')],
          );

          // 1. Resolução via memória RAM
          repo.gerenciadorSessaoOnline.registrarCroquiOnline('pico_mem', croquiBase);
          await repo.getCroqui('pico_mem');
          expect(repo.obterUltimaOrigemResolucao('pico_mem'), equals('memoria'));

          // 2. Resolução via armazenamento permanente (/downloads)
          final downloadsPath = editor.downloadsPath(tempDir.path);
          final dirOffline = Directory('$downloadsPath/pico_off')..createSync(recursive: true);
          File('${dirOffline.path}/compilado.binarypb')
              .writeAsBytesSync(croquiBase.writeToBuffer());
          await repo.getCroqui('pico_off');
          expect(repo.obterUltimaOrigemResolucao('pico_off'), equals('offline'));

          // 3. Resolução via cache volátil (/temp_cache)
          repo.indiceData.value = Indice(
            croquis: [
              ResumoCroqui(
                id: 'pico_cache',
                nome: 'Pico Cache',
                caminhoRelativo: 'picos/pico_cache/compilado.binarypb',
                checksumSha256Croqui: 'hash_cache_1',
              ),
              ResumoCroqui(
                id: 'pico_cdn',
                nome: 'Pico CDN',
                caminhoRelativo: 'picos/pico_cdn/compilado.binarypb',
                checksumSha256Croqui: 'hash_cdn_1',
              ),
            ],
          );
          final cacheRoot = await repo.servicoCroquiOnline.obterDiretorioCache();
          final dirCache = Directory('$cacheRoot/pico_cache')..createSync(recursive: true);
          File('${dirCache.path}/compilado.binarypb.hash_cache_1')
              .writeAsBytesSync(croquiBase.writeToBuffer());
          await repo.getCroqui('pico_cache');
          expect(repo.obterUltimaOrigemResolucao('pico_cache'), equals('temp_cache'));

          // 4. Resolução via CDN online
          final clienteCdnFake = ClienteHttpFake(
            manipulador: (_) async =>
                http.Response.bytes(croquiBase.writeToBuffer(), 200),
          );
          final sessaoCdn = GerenciadorSessaoOnline();
          final servicoOnlineCdn = ServicoCroquiOnline(
            client: ClienteHttpAresta.paraTestes(clienteCdnFake),
            sessaoOnline: sessaoCdn,
            caminhoCacheVolatil: cacheRoot,
          );
          addTearDown(servicoOnlineCdn.dispose);
          final repoComOnlineReal = DatasetRepository(
            editorDeCroqui: editor,
            gerenciadorSessaoOnline: sessaoCdn,
            servicoCroquiOnline: servicoOnlineCdn,
          );
          repoComOnlineReal.indiceData.value = repo.indiceData.value;
          await repoComOnlineReal.getCroqui('pico_cdn', indiceJaSincronizado: true);
          expect(
            repoComOnlineReal.obterUltimaOrigemResolucao('pico_cdn'),
            equals('cdn_online'),
          );
        },
      );

      test(
        'cobre casos de borda: DatasetRepository.instance, callbacks padrão, obterSha256DaMidia em picosBaixados, invalidarCroquisObsoletos, updatePicoMetadata e erros de I/O',
        () async {
          sqfliteFfiInit();
          databaseFactory = databaseFactoryFfi;

          // 1. DatasetRepository.instance e provedorCaminhoBanco padrão
          expect(DatasetRepository.instance, same(repo));
          final versaoCat = await repo.repositorioCatalogo.obterVersaoCatalogo();
          expect(versaoCat, isEmpty);
          await repo.repositorioCatalogo.fechar();

          // 2. Callbacks padrão de servicoCroquiOnline (verificarPicoBaixado e verificarLiveReloadAtivo)
          repo.gerenciadorSessaoOnline.registrarCroquiOnline(
            'pico_poll',
            Croqui(id: 'pico_poll'),
          );
          await repo.servicoCroquiOnline.verificarAtualizacaoEtag(
            'pico_poll',
            'https://serving.arestaclimb.com/v4/picos/pico_poll/compilado.binarypb',
          );
          repo.gerenciadorSessaoOnline.removerSessao('pico_poll');

          // 3. indexarMidiasDoCroqui com barra inicial '/' e busca pelo nome do arquivo
          final croquiBarra = Croqui(
            id: 'pico_barra',
            nome: 'Pico Barra',
            picos: [Pico(nome: 'Pico Barra')],
            arquivosExternos: [
              ArquivoExterno(
                caminho: '/subpasta/foto_barra.webp',
                checksumSha256: 'hash_barra_1',
              ),
            ],
          );
          repo.indexarMidiasDoCroqui('pico_barra', croquiBarra);
          expect(
            repo.obterSha256DaMidia('pico_barra', 'outra/foto_barra.webp'),
            equals('hash_barra_1'),
          );

          // 4. obterSha256DaMidia via fallback de picosBaixados e getCroqui via baixadoEmMemoria
          final croquiBaixadoMem = Croqui(
            id: 'pico_baixado_mem',
            nome: 'Pico Baixado Mem',
            picos: [Pico(nome: 'Pico Baixado Mem')],
            arquivosExternos: [
              ArquivoExterno(
                caminho: 'imagens/setor_mem.webp',
                checksumSha256: 'hash_setor_mem',
              ),
            ],
          );
          repo.activeDataset.value = ConjuntoDadosCroqui(
            metadadosDisponiveis: const [],
            croquisBaixados: [croquiBaixadoMem],
            picosDisponiveis: const [],
            picosBaixados: [
              ResumoPico(
                id: 'pico_baixado_mem',
                nome: 'Pico Baixado Mem',
                local: 'MG',
                isDownloaded: true,
                croqui: croquiBaixadoMem,
              ),
            ],
          );
          expect(
            repo.obterSha256DaMidia('pico_baixado_mem', 'imagens/setor_mem.webp'),
            equals('hash_setor_mem'),
          );
          final resMemBaixado = await repo.getCroqui('pico_baixado_mem');
          expect(resMemBaixado?.nome, equals('Pico Baixado Mem'));
          expect(
            repo.obterUltimaOrigemResolucao('pico_baixado_mem'),
            equals('offline'),
          );

          // 5. getCroqui com arquivo corrompido no temp_cache registra erro e retorna null
          repo.indiceData.value = Indice(
            croquis: [
              ResumoCroqui(
                id: 'pico_cache_corrompido',
                nome: 'Pico Cache Corrompido',
                caminhoRelativo: '',
                checksumSha256Croqui: 'hash_corrompido',
              ),
            ],
          );
          final cacheRoot = await repo.servicoCroquiOnline.obterDiretorioCache();
          final dirCorrompido =
              Directory('$cacheRoot/pico_cache_corrompido')
                ..createSync(recursive: true);
          File('${dirCorrompido.path}/compilado.binarypb.hash_corrompido')
              .writeAsBytesSync([255, 255, 255, 255]);
          final resCorrompido = await repo.getCroqui('pico_cache_corrompido');
          expect(resCorrompido, isNull);

          // 6. invalidarCroquisObsoletos: pico removido do novoIndice e comparação via oldIndice sem checksum em memória
          repo.gerenciadorSessaoOnline.registrarCroquiOnline(
            'pico_removido',
            Croqui(id: 'pico_removido'),
          );
          repo.gerenciadorSessaoOnline.registrarCroquiOnline(
            'pico_sem_hash_mem',
            Croqui(id: 'pico_sem_hash_mem'),
          );
          repo.invalidarCroquisObsoletos(
            oldIndice: Indice(
              croquis: [
                ResumoCroqui(
                  id: 'pico_sem_hash_mem',
                  checksumSha256Croqui: 'hash_antigo',
                ),
              ],
            ),
            novoIndice: Indice(
              croquis: [
                ResumoCroqui(
                  id: 'pico_sem_hash_mem',
                  checksumSha256Croqui: 'hash_novo',
                ),
              ],
            ),
          );
          expect(
            repo.gerenciadorSessaoOnline.obterCroquiOnline('pico_removido'),
            isNull,
          );
          expect(
            repo.gerenciadorSessaoOnline.obterCroquiOnline('pico_sem_hash_mem'),
            isNull,
          );

          // 7. updatePicoMetadata atualiza activeDataset e sessão online
          await repo.updatePicoMetadata(
            'pico_update_meta',
            const ResumoPico(
              id: 'pico_update_meta',
              nome: 'Pico Update Meta',
              local: 'MG',
              isDownloaded: false,
            ),
            tempDir.path,
            parsedPico: Croqui(
              id: 'pico_update_meta',
              nome: 'Pico Update Meta',
              picos: [Pico(nome: 'Pico Update Meta')],
            ),
          );
          expect(
            repo.gerenciadorSessaoOnline
                .obterCroquiOnline('pico_update_meta')
                ?.nome,
            equals('Pico Update Meta'),
          );
          expect(
            repo.activeDataset.value!.picosBaixados
                .any((p) => p.id == 'pico_update_meta'),
            isTrue,
          );

          // 8. Tratamento de erro em init (índice corrompido) e em loadIndiceToMemory (falha no PathProvider)
          final indiceFile = File(editor.indicePath(tempDir.path))
            ..createSync(recursive: true)
            ..writeAsBytesSync([255, 255, 255, 255]);
          expect(indiceFile.existsSync(), isTrue);
          await repo.init();
          expect(repo.activeDataset.value?.picosDisponiveis, isEmpty);

          repo.activeDataset.value = null;
          PathProviderPlatform.instance = PathProviderPlatformFake(
      '',
      erroDocumentos: Exception('Falha simulada no diretório de documentos'),
    );
          await repo.loadIndiceToMemory(Indice());
          expect(repo.activeDataset.value?.picosDisponiveis, isEmpty);
          PathProviderPlatform.instance = PathProviderPlatformFake(
      tempDir.path,
      caminhoTemporario: '${tempDir.path}/temp_cache',
    );
        },
      );

      test(
        'calculadoraDistanciaEstrada atualiza reativamente após aplicarDelta no catálogo e reseta em loadEmpty',
        () async {
          sqfliteFfiInit();
          final repoComCatalogo = DatasetRepository(
            editorDeCroqui: editor,
            repositorioCatalogo: RepositorioCatalogo(
              provedorCaminhoBanco: () async => '${tempDir.path}/catalogo.db',
              fabricaBanco: databaseFactoryFfi,
            ),
          );
          addTearDown(repoComCatalogo.repositorioCatalogo.fechar);

          expect(repoComCatalogo.calculadoraDistanciaEstrada.value.possuiMalha, isFalse);

          await repoComCatalogo.repositorioCatalogo.aplicarDelta(
            const RespostaSyncCatalogo(
              acao: 'apply_delta',
              versaoAtual: 'v_malha_repo',
              upserts: UpsertsSyncCatalogo(
                croquis: [
                  CatalogoCroqui(
                    croquiUid: 'uid_igarape',
                    idSlug: 'br_mg_igarape_pedra_grande',
                    nome: 'Pedra Grande',
                    cidade: 'Igarapé',
                    estado: 'MG',
                  ),
                ],
                entidades: [],
                nosEstrada: [
                  CatalogoNoEstrada(
                    noOsmId: 9001,
                    latitudeE7: -200010000,
                    longitudeE7: -440010000,
                  ),
                ],
                distanciasEstrada: [
                  CatalogoDistanciaEstrada(
                    croquiUid: 'uid_igarape',
                    noOsmId: 9001,
                    distanciaMetros: 42000,
                  ),
                ],
              ),
              deletes: DeletesSyncCatalogo(croquis: [], entidades: []),
            ),
          );

          await Future<void>.delayed(const Duration(milliseconds: 50));
          expect(repoComCatalogo.calculadoraDistanciaEstrada.value.possuiMalha, isTrue);

          // Sob a blindagem de integridade (PEA-0018), bytes inválidos são rejeitados
          // preservando o catalogo.db anterior e sua malha viária intactos
          await expectLater(
            repoComCatalogo.repositorioCatalogo.substituirBancoCompleto(
              Uint8List.fromList([1, 2, 3]),
            ),
            throwsA(isA<FormatException>()),
          );
          await Future<void>.delayed(const Duration(milliseconds: 50));
          expect(repoComCatalogo.calculadoraDistanciaEstrada.value.possuiMalha, isTrue);

          // Quando substituído por um catalogo.db SQLite íntegro sem malha viária, reverte para calculadora vazia
          final caminhoCatalogoVazio = '${tempDir.path}/catalogo_vazio_valido.db';
          final repoVazio = RepositorioCatalogo(
            provedorCaminhoBanco: () async => caminhoCatalogoVazio,
            fabricaBanco: databaseFactoryFfi,
          );
          await repoVazio.aplicarDelta(
            const RespostaSyncCatalogo(
              acao: 'apply_delta',
              versaoAtual: 'v_vazio',
              upserts: UpsertsSyncCatalogo(croquis: [], entidades: []),
              deletes: DeletesSyncCatalogo(croquis: [], entidades: []),
            ),
          );
          await repoVazio.fechar();
          await repoComCatalogo.repositorioCatalogo.substituirBancoCompleto(
            File(caminhoCatalogoVazio).readAsBytesSync(),
          );
          await Future<void>.delayed(const Duration(milliseconds: 50));
          expect(repoComCatalogo.calculadoraDistanciaEstrada.value.possuiMalha, isFalse);

          repoComCatalogo.loadEmpty();
          expect(repoComCatalogo.calculadoraDistanciaEstrada.value.possuiMalha, isFalse);
        },
      );

      test(
        'deleteCrag remove artefatos dinâmicos oficiais e preserva <docs>/dinamico/ intacto quando executado em Modo Experimental',
        () async {
          const picoId = 'pico_delete_dinamico';
          final editorIsolado = EditorDeCroqui();
          final syncDinamico = SyncDinamicoService(
            obterDiretorioDocumentos: () async => tempDir,
            obterDiretorioTemporario: () async =>
                Directory('${tempDir.path}/tmp')..createSync(recursive: true),
          );
          addTearDown(syncDinamico.dispose);

          final repoComDinamico = DatasetRepository(
            editorDeCroqui: editorIsolado,
            syncDinamicoService: syncDinamico,
          );
          addTearDown(() async {
            await Future<void>.delayed(const Duration(milliseconds: 40));
            await repoComDinamico.repositorioCatalogo.fechar();
          });

          // Cria artefato dinâmico oficial + croqui oficial + croqui experimental
          final arqDinamico = File(
            '${tempDir.path}/dinamico/picos/$picoId/previsao.binarypb',
          );
          await arqDinamico.parent.create(recursive: true);
          await arqDinamico.writeAsBytes([1, 2, 3]);

          final dirOficial = Directory('${tempDir.path}/downloads/$picoId');
          await dirOficial.create(recursive: true);
          await File('${dirOficial.path}/compilado.binarypb')
              .writeAsBytes(Croqui(id: picoId, nome: 'Oficial').writeToBuffer());

          // 1. Exclusão em Modo Experimental NÃO pode apagar artefato dinâmico oficial!
          editorIsolado.isExperimentalMode.value = true;
          final dirExp = Directory(
            '${editorIsolado.downloadsPath(tempDir.path)}/$picoId',
          );
          await dirExp.create(recursive: true);
          await File('${dirExp.path}/compilado.binarypb')
              .writeAsBytes(Croqui(id: picoId, nome: 'Preview').writeToBuffer());

          expect(await repoComDinamico.deleteCrag(picoId), isTrue);
          expect(await arqDinamico.exists(), isTrue);

          // 2. Exclusão no catálogo oficial remove <docs>/dinamico/picos/<picoId>/!
          editorIsolado.isExperimentalMode.value = false;
          expect(await repoComDinamico.deleteCrag(picoId), isTrue);
          expect(
            await Directory('${tempDir.path}/dinamico/picos/$picoId').exists(),
            isFalse,
          );

          // 3. Falha inesperada ao remover artefatos dinâmicos registra logError sem quebrar deleteCrag
          final loggerAnterior = AppLogger.instance;
          final loggerLocal = AppLoggerFake();
          AppLogger.instance = loggerLocal;
          addTearDown(() => AppLogger.instance = loggerAnterior);
          final syncDinamicoComFalhaIo = SyncDinamicoService(
            obterDiretorioDocumentos: () async =>
                throw const FileSystemException('Falha simulada ao ler docs'),
            obterDiretorioTemporario: () async => tempDir,
          );
          addTearDown(syncDinamicoComFalhaIo.dispose);
          final repoComFalhaDinamica = DatasetRepository(
            editorDeCroqui: editorIsolado,
            syncDinamicoService: syncDinamicoComFalhaIo,
          );
          addTearDown(() async {
            await Future<void>.delayed(const Duration(milliseconds: 40));
            await repoComFalhaDinamica.repositorioCatalogo.fechar();
          });
          await dirOficial.create(recursive: true);
          await File('${dirOficial.path}/compilado.binarypb')
              .writeAsBytes(Croqui(id: picoId, nome: 'Oficial').writeToBuffer());
          expect(await repoComFalhaDinamica.deleteCrag(picoId), isTrue);
          expect(
            loggerLocal.recordedErrors.any(
              (e) =>
                  e['contextMessage'].toString().contains(
                    'Falha ao remover artefatos dinâmicos offline',
                  ),
            ),
            isTrue,
          );

          await Future<void>.delayed(const Duration(milliseconds: 40));
          await repoComDinamico.repositorioCatalogo.fechar();
          await repoComFalhaDinamica.repositorioCatalogo.fechar();
        },
      );

      test(
        'updateDatasetAfterDownload projeta imediatamente croqui recém-baixado mesmo com picosDisponiveis vazio e serializa contra loadIndiceToMemory concorrente',
        () async {
          const picoId = 'br_mg_santa_luzia_santuario';
          final croqui = Croqui(
            id: picoId,
            nome: 'Santuário da Serra',
            picos: [Pico(nome: 'Santuário da Serra', estado: 'MG')],
          );

          // 1. Mesmo com activeDataset vazio (picosDisponiveis vazio), updateDatasetAfterDownload
          // deve expor o croqui recém-baixado imediatamente em picosBaixados e croquisBaixados.
          repo.loadEmpty();
          final downloadsPath = editor.downloadsPath(tempDir.path);
          final dirPico = Directory('$downloadsPath/$picoId');
          await dirPico.create(recursive: true);
          await File(
            '${dirPico.path}/compilado.binarypb',
          ).writeAsBytes(croqui.writeToBuffer());

          await repo.updateDatasetAfterDownload(picoId);
          expect(repo.isPicoDownloaded(picoId), isTrue);
          expect(
            repo.activeDataset.value!.picosBaixados.map((p) => p.id),
            contains(picoId),
          );
          expect(
            repo.activeDataset.value!.croquisBaixados.map((c) => c.id),
            contains(picoId),
          );

          // 2. Execução concorrente de loadIndiceToMemory e updateDatasetAfterDownload
          // não deve permitir sobrescrita tardia de picosBaixados com snapshot obsoleto.
          final indice = Indice(
            croquis: [
              ResumoCroqui(
                id: picoId,
                nome: 'Santuário da Serra',
                caminhoRelativo: '$picoId/compilado.binarypb',
              ),
            ],
          );
          await Future.wait([
            repo.loadIndiceToMemory(indice),
            repo.updateDatasetAfterDownload(picoId),
          ]);
          expect(repo.isPicoDownloaded(picoId), isTrue);
          expect(
            repo.activeDataset.value!.picosBaixados.map((p) => p.id),
            contains(picoId),
          );
        },
      );

      test(
        'obterTamanhoBytesCroquisSalvos, excluirCroquisEmLote (1 notificação coalescida), bloqueio de deleteCrag em download ativo e preservação de ordem em updatePicoMetadata',
        () async {
          final syncLocal = SyncService(datasetRepository: repo);
          final downloadsPath = editor.downloadsPath(tempDir.path);
          for (final id in const ['pico_a', 'pico_b', 'pico_c', 'pico_exp']) {
            final dirPico = Directory('$downloadsPath/$id')
              ..createSync(recursive: true);
            File('${dirPico.path}/compilado.binarypb').writeAsBytesSync(
              Croqui(
                id: id,
                nome: 'Nome $id',
                picos: [Pico(nome: 'Nome $id', estado: 'MG')],
              ).writeToBuffer(),
            );
          }
          final tradA = Directory('$downloadsPath/pico_a/traducoes')
            ..createSync(recursive: true);
          File('${tradA.path}/en.binarypb')
              .writeAsBytesSync(List<int>.filled(300, 7));

          await repo.gerenciadorPrioridade.atualizarPrioridade(
            tempDir.path,
            'pico_b',
          );
          await repo.gerenciadorPrioridade.atualizarPrioridade(
            tempDir.path,
            'pico_a',
          );

          final indice = Indice(
            croquis: [
              ResumoCroqui(
                id: 'pico_a',
                nome: 'Pico A',
                caminhoRelativo: 'pico_a/compilado.binarypb',
                precomputados: PrecomputadosResumoCroqui(
                  tamanhoDownloadBytes: Int64(5000),
                ),
              ),
              ResumoCroqui(
                id: 'pico_b',
                nome: 'Pico B',
                caminhoRelativo: 'pico_b/compilado.binarypb',
                precomputados: PrecomputadosResumoCroqui(
                  tamanhoDownloadBytes: Int64(8000),
                ),
              ),
              ResumoCroqui(
                id: 'pico_c',
                nome: 'Pico C',
                caminhoRelativo: 'pico_c/compilado.binarypb',
                precomputados: PrecomputadosResumoCroqui(
                  tamanhoDownloadBytes: Int64(12000),
                ),
              ),
              ResumoCroqui(
                id: 'pico_exp',
                nome: 'Pico Experimental Sem Tamanho',
                caminhoRelativo: 'pico_exp/compilado.binarypb',
              ),
            ],
          );
          await repo.loadIndiceToMemory(indice);

          // 1. Tamanhos: base do índice + traducoes/*.binarypb para pico_a; null para pico_exp
          final tamanhos = await repo.obterTamanhoBytesCroquisSalvos();
          expect(tamanhos['pico_a'], equals(5300));
          expect(tamanhos['pico_b'], equals(8000));
          expect(tamanhos['pico_c'], equals(12000));
          expect(tamanhos['pico_exp'], isNull);

          // 2. updatePicoMetadata preserva a ordem de picosBaixados (pico_a, pico_b, ...) em croquisBaixados
          await repo.updatePicoMetadata(
            'pico_b',
            repo.activeDataset.value!.picosBaixados
                .firstWhere((p) => p.id == 'pico_b'),
            tempDir.path,
            parsedPico: Croqui(id: 'pico_b', nome: 'Pico B'),
          );
          await repo.updatePicoMetadata(
            'pico_a',
            repo.activeDataset.value!.picosBaixados
                .firstWhere((p) => p.id == 'pico_a'),
            tempDir.path,
            parsedPico: Croqui(id: 'pico_a', nome: 'Pico A'),
          );
          expect(
            repo.activeDataset.value!.croquisBaixados.map((c) => c.id).toList(),
            equals(['pico_a', 'pico_b']),
          );

          // 3. deleteCrag individual bloqueia quando o pico está em downloadingCrags
          syncLocal.downloadingCrags.value = const {'pico_c': 0.5};
          expect(await repo.deleteCrag('pico_c'), isFalse);
          expect(await Directory('$downloadsPath/pico_c').exists(), isTrue);

          // 4. excluirCroquisEmLote remove pico_a e pico_b ignorando pico_c em download com 1 única notificação
          var notificacoesDataset = 0;
          void contar() => notificacoesDataset++;
          repo.activeDataset.addListener(contar);
          addTearDown(() => repo.activeDataset.removeListener(contar));

          final resultadoLote = await repo.excluirCroquisEmLote(
            const {'pico_a', 'pico_b', 'pico_c'},
          );
          expect(resultadoLote.idsExcluidos, equals({'pico_a', 'pico_b'}));
          expect(resultadoLote.idsIgnoradosEmDownload, equals({'pico_c'}));
          expect(notificacoesDataset, equals(1));
          expect(
            repo.activeDataset.value!.picosBaixados.map((p) => p.id).toList(),
            equals(['pico_c', 'pico_exp']),
          );

          // 5. excluirCroquisEmLote com SyncDinamicoService real remove também dinamico/picos/<id>
          final dinamicoReal = SyncDinamicoService(
            obterDiretorioDocumentos: () async => tempDir,
            obterDiretorioTemporario: () async => tempDir,
          );
          addTearDown(dinamicoReal.dispose);
          final repoComDinamico = DatasetRepository(
            editorDeCroqui: editor,
            syncDinamicoService: dinamicoReal,
          );
          addTearDown(repoComDinamico.repositorioCatalogo.fechar);
          await repoComDinamico.loadIndiceToMemory(indice);
          final pastaDinamicaExp = Directory(
            '${tempDir.path}/dinamico/picos/pico_exp',
          )..createSync(recursive: true);
          File('${pastaDinamicaExp.path}/previsao.binarypb')
              .writeAsBytesSync(const [9]);
          syncLocal.downloadingCrags.value = const {};
          final resDin = await repoComDinamico.excluirCroquisEmLote(
            const {'pico_exp'},
          );
          expect(resDin.idsExcluidos, equals({'pico_exp'}));
          expect(await pastaDinamicaExp.exists(), isFalse);
        },
      );
    });
  });
}




