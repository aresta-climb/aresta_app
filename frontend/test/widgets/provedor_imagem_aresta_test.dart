// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:frontend/aresta_api/proto/generated/indice.pb.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/services/firebase/remote_config.dart';
import 'package:frontend/services/repositorio_dataset.dart';

import 'package:frontend/services/editor_croqui.dart';
import 'package:frontend/services/http/cliente_http_aresta.dart';
import 'package:frontend/services/http/sync_service.dart';
import 'package:frontend/widgets/provedor_imagem_aresta.dart';
import 'package:frontend/widgets/imagem_arquivo_aresta.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import '../mocks/mock_app_logger.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class MockPathProviderPlatform extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  final String tempPath;
  MockPathProviderPlatform(this.tempPath);

  @override
  Future<String?> getApplicationDocumentsPath() async => tempPath;
  @override
  Future<String?> getTemporaryPath() async => tempPath;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory tempDownloadsDir;
  late Directory tempCacheDir;
  late MockPathProviderPlatform mockPlatform;
  late MockAppLogger mockLogger;

  setUp(() async {
    mockLogger = MockAppLogger();
    AppLogger.instance = mockLogger;
    tempDownloadsDir = await Directory.systemTemp.createTemp('downloads_img_test_');
    tempCacheDir = await Directory.systemTemp.createTemp('cache_img_test_');
    mockPlatform = MockPathProviderPlatform(tempDownloadsDir.path);
    PathProviderPlatform.instance = mockPlatform;
  });

  tearDown(() async {
    SyncService.baseUrlOverride = null;
    AppLogger.resetForTesting();
    try {
      if (await tempDownloadsDir.exists()) {
        await tempDownloadsDir.delete(recursive: true);
      }
      if (await tempCacheDir.exists()) {
        await tempCacheDir.delete(recursive: true);
      }
    } catch (_) {}
  });

  group('ProvedorImagemAresta', () {
    test('resolve para ImagemArquivoAresta se a imagem existir no diretório permanente /downloads', () async {
      final picoDir = Directory('${tempDownloadsDir.path}/pico_1');
      await picoDir.create(recursive: true);
      final imgFile = File('${picoDir.path}/mapa.webp');
      await imgFile.writeAsBytes([1, 2, 3]);

      final provedor = await ProvedorImagemAresta.resolver(
        picoId: 'pico_1',
        caminho: 'mapa.webp',
        checksumSha256: 'sha_local_1',
        caminhoDownloads: tempDownloadsDir.path,
        caminhoCacheVolatil: tempCacheDir.path,
      );

      expect(provedor, isA<ImagemArquivoAresta>());
      final imgAresta = provedor as ImagemArquivoAresta;
      expect(imgAresta.arquivo.path, equals(imgFile.path));
      expect(imgAresta.checksumSha256, equals('sha_local_1'));
    });

    test('resolve para ImagemArquivoAresta no /temp_cache se não estiver no /downloads', () async {
      final picoCacheDir = Directory('${tempCacheDir.path}/pico_1');
      await picoCacheDir.create(recursive: true);
      final imgFile = File('${picoCacheDir.path}/mapa.webp');
      await imgFile.writeAsBytes([1, 2, 3]);

      final provedor = await ProvedorImagemAresta.resolver(
        picoId: 'pico_1',
        caminho: 'mapa.webp',
        caminhoDownloads: tempDownloadsDir.path,
        caminhoCacheVolatil: tempCacheDir.path,
      );

      expect(provedor, isA<ImagemArquivoAresta>());
      expect((provedor as ImagemArquivoAresta).arquivo.path, equals(imgFile.path));
    });


    test('resolve para ImagemArquivoAresta com baseDir padrão e hash de cache-busting quando baixada da CDN', () async {
      final cliente = _ClienteHttpEspiao();
      final provedor = await ProvedorImagemAresta.resolver(
        picoId: 'pico_1',
        caminho: 'imagens/setor.webp',
        checksumSha256: 'abc123hash',
        baseUrl: 'https://cdn.arestaclimb.com',
        caminhoDownloads: tempDownloadsDir.path,
        caminhoCacheVolatil: tempCacheDir.path,
        clienteHttp: ClienteHttpAresta.paraTestes(cliente),
      );

      expect(provedor, isA<ImagemArquivoAresta>());
      expect(
        cliente.urlsRequisitadas.first.toString(),
        equals('https://cdn.arestaclimb.com/picos/pico_1/imagens/setor.webp?v=abc123hash'),
      );
    });

    test('prioriza SyncService.baseUrlOverride quando baseUrl não é informada explicitamente', () async {
      SyncService.baseUrlOverride = 'http://127.0.0.1:45678/';
      final cliente = _ClienteHttpEspiao();

      final provedor = await ProvedorImagemAresta.resolver(
        picoId: 'pico_smoke',
        caminho: 'mapas/setor_smoke.png',
        checksumSha256: 'sha_smoke_map',
        caminhoDownloads: tempDownloadsDir.path,
        caminhoCacheVolatil: tempCacheDir.path,
        clienteHttp: ClienteHttpAresta.paraTestes(cliente),
      );

      expect(provedor, isA<ImagemArquivoAresta>());
      expect(
        cliente.urlsRequisitadas.first.toString(),
        equals('http://127.0.0.1:45678/picos/pico_smoke/mapas/setor_smoke.png?v=sha_smoke_map'),
      );
    });

    test('preserva URLs já absolutas que comecem com http ou https', () async {
      final cliente = _ClienteHttpEspiao();
      final provedor = await ProvedorImagemAresta.resolver(
        picoId: 'pico_1',
        caminho: 'https://cdn.externa.com/fotos/via.jpg',
        checksumSha256: 'xyz789',
        caminhoDownloads: tempDownloadsDir.path,
        caminhoCacheVolatil: tempCacheDir.path,
        clienteHttp: ClienteHttpAresta.paraTestes(cliente),
      );

      expect(provedor, isA<ImagemArquivoAresta>());
      expect(
        cliente.urlsRequisitadas.first.toString(),
        equals('https://cdn.externa.com/fotos/via.jpg?v=xyz789'),
      );
    });

    test('resolve para ImagemArquivoAresta usando baseDir do Indice quando disponível no DatasetRepository', () async {
      final repo = DatasetRepository(editorDeCroqui: EditorDeCroqui());
      repo.indiceData.value = Indice()
        ..croquis.add(
          ResumoCroqui()
            ..id = 'pedra_grande'
            ..caminhoRelativo = 'picos/br_mg_igarape_pedra_grande/compilado.binarypb',
        );

      final cliente = _ClienteHttpEspiao();
      final provedor = await ProvedorImagemAresta.resolver(
        picoId: 'pedra_grande',
        caminho: 'imagens/setor.webp',
        checksumSha256: 'abc123hash',
        baseUrl: 'https://cdn.arestaclimb.com',
        caminhoDownloads: tempDownloadsDir.path,
        caminhoCacheVolatil: tempCacheDir.path,
        clienteHttp: ClienteHttpAresta.paraTestes(cliente),
      );

      expect(provedor, isA<ImagemArquivoAresta>());
      expect(
        cliente.urlsRequisitadas.first.toString(),
        equals('https://cdn.arestaclimb.com/picos/br_mg_igarape_pedra_grande/imagens/setor.webp?v=abc123hash'),
      );
    });

    test('retorna null se o picoId ou caminho for vazio', () async {
      expect(await ProvedorImagemAresta.resolver(picoId: '', caminho: 'foto.jpg'), isNull);
      expect(await ProvedorImagemAresta.resolver(picoId: 'pico_1', caminho: ''), isNull);
    });

    test('normaliza caminhos com barras iniciais corretamente', () async {
      final cliente = _ClienteHttpEspiao();
      final provedor = await ProvedorImagemAresta.resolver(
        picoId: 'pico_1',
        caminho: '/imagens/setor.webp',
        checksumSha256: 'hash123',
        baseUrl: 'https://cdn.arestaclimb.com',
        caminhoDownloads: tempDownloadsDir.path,
        caminhoCacheVolatil: tempCacheDir.path,
        clienteHttp: ClienteHttpAresta.paraTestes(cliente),
      );

      expect(provedor, isA<ImagemArquivoAresta>());
      expect(
        cliente.urlsRequisitadas.first.toString(),
        equals('https://cdn.arestaclimb.com/picos/pico_1/imagens/setor.webp?v=hash123'),
      );
    });

    test('adiciona &v=<hash> se a URL remota já possuir parâmetros de query', () async {
      final cliente = _ClienteHttpEspiao();
      final provedor = await ProvedorImagemAresta.resolver(
        picoId: 'pico_1',
        caminho: 'https://servidor.com/imagem.webp?token=abc',
        checksumSha256: 'xyz999',
        caminhoDownloads: tempDownloadsDir.path,
        caminhoCacheVolatil: tempCacheDir.path,
        clienteHttp: ClienteHttpAresta.paraTestes(cliente),
      );

      expect(provedor, isA<ImagemArquivoAresta>());
      expect(
        cliente.urlsRequisitadas.first.toString(),
        equals('https://servidor.com/imagem.webp?token=abc&v=xyz999'),
      );
    });

    test('auto-resolve checksumSha256 a partir do DatasetRepository para arquivo local', () async {
      final repo = DatasetRepository(editorDeCroqui: EditorDeCroqui());
      final croqui = Croqui()
        ..arquivosExternos.add(
          ArquivoExterno(
            caminho: 'mapa.webp',
            checksumSha256: 'sha_auto_local_999',
          ),
        );
      repo.indexarMidiasDoCroqui('pico_1', croqui);

      final picoDir = Directory('${tempDownloadsDir.path}/pico_1');
      await picoDir.create(recursive: true);
      final imgFile = File('${picoDir.path}/mapa.webp');
      await imgFile.writeAsBytes([1, 2, 3]);

      final provedor = await ProvedorImagemAresta.resolver(
        picoId: 'pico_1',
        caminho: 'mapa.webp',
        caminhoDownloads: tempDownloadsDir.path,
        caminhoCacheVolatil: tempCacheDir.path,
      );

      expect(provedor, isA<ImagemArquivoAresta>());
      final imgAresta = provedor as ImagemArquivoAresta;
      expect(imgAresta.checksumSha256, equals('sha_auto_local_999'));
    });

    test('auto-resolve checksumSha256 a partir do DatasetRepository para download da CDN', () async {
      final repo = DatasetRepository(editorDeCroqui: EditorDeCroqui());
      final croqui = Croqui()
        ..arquivosExternos.add(
          ArquivoExterno(
            caminho: 'fotos/via.jpg',
            checksumSha256: 'sha_auto_remote_888',
          ),
        );
      repo.indexarMidiasDoCroqui('pico_1', croqui);

      final cliente = _ClienteHttpEspiao();
      final provedor = await ProvedorImagemAresta.resolver(
        picoId: 'pico_1',
        caminho: 'fotos/via.jpg',
        baseUrl: 'https://cdn.arestaclimb.com',
        caminhoDownloads: tempDownloadsDir.path,
        caminhoCacheVolatil: tempCacheDir.path,
        clienteHttp: ClienteHttpAresta.paraTestes(cliente),
      );

      expect(provedor, isA<ImagemArquivoAresta>());
      expect(cliente.urlsRequisitadas.first.toString(), contains('?v=sha_auto_remote_888'));
    });

    test('TDD 3.3: auto-resolve checksumSha256 para download da CDN a partir de sessão online com fallback dinâmico', () async {
      final repo = DatasetRepository(editorDeCroqui: EditorDeCroqui());
      final croqui = Croqui()
        ..arquivosExternos.add(
          ArquivoExterno(
            caminho: 'mapas/mapa_online.webp',
            checksumSha256: 'sha_online_live_reload',
          ),
        );
      repo.gerenciadorSessaoOnline.registrarCroquiOnline('pico_online_teste', croqui);

      final cliente = _ClienteHttpEspiao();
      final provedor = await ProvedorImagemAresta.resolver(
        picoId: 'pico_online_teste',
        caminho: 'mapas/mapa_online.webp',
        baseUrl: 'https://cdn.arestaclimb.com',
        caminhoDownloads: tempDownloadsDir.path,
        caminhoCacheVolatil: tempCacheDir.path,
        datasetRepository: repo,
        clienteHttp: ClienteHttpAresta.paraTestes(cliente),
      );

      expect(provedor, isA<ImagemArquivoAresta>());
      expect(cliente.urlsRequisitadas.first.toString(), contains('?v=sha_online_live_reload'));
    });

    test('resolve usando caminhos padrão quando caminhoDownloads e caminhoCacheVolatil são nulos', () async {
      final editor = EditorDeCroqui.instance;
      final docsDownloads = editor.downloadsPath(tempDownloadsDir.path);
      final picoDir = Directory('$docsDownloads/pico_default');
      await picoDir.create(recursive: true);
      final img = File('${picoDir.path}/capa.webp');
      await img.writeAsBytes([1, 2, 3]);

      final provedor = await ProvedorImagemAresta.resolver(
        picoId: 'pico_default',
        caminho: 'capa.webp',
      );

      expect(provedor, isA<ImagemArquivoAresta>());
    });

    test('resolve arquivo local quando caminho é URL completa do servidor oficial', () async {
      final picoDir = Directory('${tempDownloadsDir.path}/pico_1');
      await picoDir.create(recursive: true);
      final img = File('${picoDir.path}/mapa_oficial.webp');
      await img.writeAsBytes([1, 2, 3]);

      final provedor = await ProvedorImagemAresta.resolver(
        picoId: 'pico_1',
        caminho: '${RemoteConfigService.instance.officialServerUrl}/mapa_oficial.webp',
        caminhoDownloads: tempDownloadsDir.path,
      );

      expect(provedor, isA<ImagemArquivoAresta>());
    });

    test('resolve para ImagemArquivoAresta no cache volátil padrão quando não está em downloads', () async {
      final cacheDir = Directory('${tempDownloadsDir.path}/temp_cache/pico_temp');
      await cacheDir.create(recursive: true);
      final img = File('${cacheDir.path}/foto_temp.webp');
      await img.writeAsBytes([1, 2, 3]);

      final provedor = await ProvedorImagemAresta.resolver(
        picoId: 'pico_temp',
        caminho: 'foto_temp.webp',
        caminhoDownloads: '${tempDownloadsDir.path}/downloads_vazios',
      );

      expect(provedor, isA<ImagemArquivoAresta>());
    });

    test('encontra arquivo em subpasta por busca recursiva', () async {
      final picoDir = Directory('${tempDownloadsDir.path}/pico_1/subpasta');
      await picoDir.create(recursive: true);
      final img = File('${picoDir.path}/foto_subpasta.webp');
      await img.writeAsBytes([1, 2, 3]);

      final provedor = await ProvedorImagemAresta.resolver(
        picoId: 'pico_1',
        caminho: 'foto_subpasta.webp',
        caminhoDownloads: tempDownloadsDir.path,
      );

      expect(provedor, isA<ImagemArquivoAresta>());
    });

    test('retorna ResizeImage quando larguraAlvo ou alturaAlvo for especificada para arquivo local', () async {
      final picoDir = Directory('${tempDownloadsDir.path}/pico_1');
      await picoDir.create(recursive: true);
      final imgFile = File('${picoDir.path}/mapa.webp');
      await imgFile.writeAsBytes([1, 2, 3]);

      final provedor = await ProvedorImagemAresta.resolver(
        picoId: 'pico_1',
        caminho: 'mapa.webp',
        caminhoDownloads: tempDownloadsDir.path,
        caminhoCacheVolatil: tempCacheDir.path,
        larguraAlvo: 300,
        alturaAlvo: 200,
      );

      expect(provedor, isA<ResizeImage>());
      final resize = provedor as ResizeImage;
      expect(resize.width, equals(300));
      expect(resize.height, equals(200));
      expect(resize.imageProvider, isA<ImagemArquivoAresta>());
    });

    test('retorna ResizeImage quando larguraAlvo for especificada para NetworkImage', () async {
      final provedor = await ProvedorImagemAresta.resolver(
        picoId: 'pico_1',
        caminho: 'imagens/setor.webp',
        baseUrl: 'https://cdn.arestaclimb.com',
        caminhoDownloads: tempDownloadsDir.path,
        caminhoCacheVolatil: tempCacheDir.path,
        larguraAlvo: 400,
      );

      expect(provedor, isA<ResizeImage>());
      final resize = provedor as ResizeImage;
      expect(resize.width, equals(400));
      expect(resize.height, isNull);
      expect(resize.imageProvider, isA<NetworkImage>());
    });

    test('TDD 2.3: utiliza timestamp de modificação como fallback dinâmico para arquivos locais sem hash explícito', () async {
      final picoDir = Directory('${tempDownloadsDir.path}/pico_1');
      await picoDir.create(recursive: true);
      final imgFile = File('${picoDir.path}/sem_hash.webp');
      await imgFile.writeAsBytes([1, 2, 3]);

      final provedor = await ProvedorImagemAresta.resolver(
        picoId: 'pico_1',
        caminho: 'sem_hash.webp',
        caminhoDownloads: tempDownloadsDir.path,
        caminhoCacheVolatil: tempCacheDir.path,
      );

      expect(provedor, isA<ImagemArquivoAresta>());
      final imgAresta = provedor as ImagemArquivoAresta;
      expect(imgAresta.checksumSha256, equals(imgFile.lastModifiedSync().millisecondsSinceEpoch.toString()));
    });

    test('TDD: dispara erro na telemetria e segue em frente com lastModifiedSync se checksumSha256 for nulo para arquivo local em /downloads', () async {
      final picoDir = Directory('${tempDownloadsDir.path}/pico_1');
      await picoDir.create(recursive: true);
      final imgFile = File('${picoDir.path}/sem_hash_downloads.webp');
      await imgFile.writeAsBytes([1, 2, 3]);

      final provedor = await ProvedorImagemAresta.resolver(
        picoId: 'pico_1',
        caminho: 'sem_hash_downloads.webp',
        caminhoDownloads: tempDownloadsDir.path,
        caminhoCacheVolatil: tempCacheDir.path,
      );

      expect(provedor, isA<ImagemArquivoAresta>());
      final imgAresta = provedor as ImagemArquivoAresta;
      expect(imgAresta.checksumSha256, equals(imgFile.lastModifiedSync().millisecondsSinceEpoch.toString()));

      // Verifica erro registrado na telemetria
      expect(mockLogger.recordedErrors, isNotEmpty);
      final erro = mockLogger.recordedErrors.first;
      expect(erro['contextMessage'], contains('Checksum SHA-256 ausente ou nulo'));
      expect(erro['contextMessage'], contains('pico_1'));
      expect(erro['contextMessage'], contains('sem_hash_downloads.webp'));
    });

    test('TDD: dispara erro na telemetria e segue em frente com lastModifiedSync se checksumSha256 for nulo para arquivo em /temp_cache', () async {
      final picoCacheDir = Directory('${tempCacheDir.path}/pico_1');
      await picoCacheDir.create(recursive: true);
      final imgFile = File('${picoCacheDir.path}/sem_hash_cache.webp');
      await imgFile.writeAsBytes([1, 2, 3]);

      final provedor = await ProvedorImagemAresta.resolver(
        picoId: 'pico_1',
        caminho: 'sem_hash_cache.webp',
        caminhoDownloads: tempDownloadsDir.path,
        caminhoCacheVolatil: tempCacheDir.path,
      );

      expect(provedor, isA<ImagemArquivoAresta>());
      final imgAresta = provedor as ImagemArquivoAresta;
      expect(imgAresta.checksumSha256, equals(imgFile.lastModifiedSync().millisecondsSinceEpoch.toString()));

      // Verifica erro registrado na telemetria
      expect(mockLogger.recordedErrors, isNotEmpty);
      final erro = mockLogger.recordedErrors.first;
      expect(erro['contextMessage'], contains('Checksum SHA-256 ausente ou nulo'));
      expect(erro['contextMessage'], contains('pico_1'));
      expect(erro['contextMessage'], contains('sem_hash_cache.webp'));
    });

    test('não dispara erro na telemetria se checksumSha256 estiver presente para arquivo local', () async {
      final picoDir = Directory('${tempDownloadsDir.path}/pico_1');
      await picoDir.create(recursive: true);
      final imgFile = File('${picoDir.path}/com_hash.webp');
      await imgFile.writeAsBytes([1, 2, 3]);

      final provedor = await ProvedorImagemAresta.resolver(
        picoId: 'pico_1',
        caminho: 'com_hash.webp',
        checksumSha256: 'hash_valido_999',
        caminhoDownloads: tempDownloadsDir.path,
        caminhoCacheVolatil: tempCacheDir.path,
      );

      expect(provedor, isA<ImagemArquivoAresta>());
      expect(mockLogger.recordedErrors, isEmpty);
    });

    group('Motor de Cache Volátil e Integridade (Tasks 2.1 - 2.5)', () {
      test('TDD 2.1: exige checksumSha256 para salvar em temp_cache; na ausência em croqui não baixado (online), emite logAviso e recorre a NetworkImage', () async {
        final repo = DatasetRepository(editorDeCroqui: EditorDeCroqui());
        final cliente = _ClienteHttpEspiao();
        final provedor = await ProvedorImagemAresta.resolver(
          picoId: 'pico_remoto_online',
          caminho: 'setor/foto.png',
          checksumSha256: null,
          baseUrl: 'https://cdn.arestaclimb.com',
          caminhoDownloads: tempDownloadsDir.path,
          caminhoCacheVolatil: tempCacheDir.path,
          datasetRepository: repo,
          clienteHttp: ClienteHttpAresta.paraTestes(cliente),
        );

        expect(provedor, isA<NetworkImage>());
        final netImg = provedor as NetworkImage;
        expect(netImg.url, contains('foto.png'));
        expect(netImg.url, isNot(contains('?v=')));

        // Verifica que NENHUM arquivo foi gravado no temp_cache
        final pastaPico = Directory('${tempCacheDir.path}/pico_remoto_online');
        expect(pastaPico.existsSync(), isFalse);
        expect(cliente.chamadas, equals(0));

        // Para croqui online (não baixado), registra apenas logAviso e NÃO logError
        expect(mockLogger.recordedErrors, isEmpty);
        expect(
          mockLogger.recordedWarnings.any(
            (w) => w.contains('ausente ou nulo') && w.contains('pico_remoto_online'),
          ),
          isTrue,
        );
      });

      test('TDD 2.1b: quando checksumSha256 está ausente em mídia remota de croqui baixado offline, emite logError na telemetria', () async {
        final repo = DatasetRepository(editorDeCroqui: EditorDeCroqui());
        repo.activeDataset.value = ConjuntoDadosCroqui(
          picosBaixados: [
            const ResumoPico(
              id: 'pico_baixado_offline',
              nome: 'Pico Baixado',
              local: 'MG',
              isDownloaded: true,
            ),
          ],
        );

        final cliente = _ClienteHttpEspiao();
        final provedor = await ProvedorImagemAresta.resolver(
          picoId: 'pico_baixado_offline',
          caminho: 'setor/foto_ausente.png',
          checksumSha256: null,
          baseUrl: 'https://cdn.arestaclimb.com',
          caminhoDownloads: tempDownloadsDir.path,
          caminhoCacheVolatil: tempCacheDir.path,
          datasetRepository: repo,
          clienteHttp: ClienteHttpAresta.paraTestes(cliente),
        );

        expect(provedor, isA<NetworkImage>());
        expect(
          mockLogger.recordedErrors.any(
            (e) =>
                e['contextMessage'].contains('ausente ou nulo') &&
                e['contextMessage'].contains('pico_baixado_offline'),
          ),
          isTrue,
        );
      });

      test('TDD 2.2: baixa imagem da CDN, persiste em temp_cache com <caminho>.<hash> e resolve localmente na segunda chamada', () async {
        final cliente = _ClienteHttpEspiao();
        const hash = 'hash_sha256_valido_123';

        // 1ª chamada: Baixa e salva no temp_cache
        final provedor1 = await ProvedorImagemAresta.resolver(
          picoId: 'pico_remoto',
          caminho: 'setor1/foto.png',
          checksumSha256: hash,
          baseUrl: 'https://cdn.arestaclimb.com',
          caminhoDownloads: tempDownloadsDir.path,
          caminhoCacheVolatil: tempCacheDir.path,
          clienteHttp: ClienteHttpAresta.paraTestes(cliente),
        );

        expect(provedor1, isA<ImagemArquivoAresta>());
        expect(cliente.chamadas, equals(1));

        final arquivoCache = File('${tempCacheDir.path}/pico_remoto/setor1/foto.png.$hash');
        expect(arquivoCache.existsSync(), isTrue);

        // 2ª chamada: Lê do temp_cache sem chamar a rede
        final provedor2 = await ProvedorImagemAresta.resolver(
          picoId: 'pico_remoto',
          caminho: 'setor1/foto.png',
          checksumSha256: hash,
          baseUrl: 'https://cdn.arestaclimb.com',
          caminhoDownloads: tempDownloadsDir.path,
          caminhoCacheVolatil: tempCacheDir.path,
          clienteHttp: ClienteHttpAresta.paraTestes(cliente),
        );

        expect(provedor2, isA<ImagemArquivoAresta>());
        expect(cliente.chamadas, equals(1), reason: 'Não deve disparar requisição HTTP adicional');
      });

      test('TDD 2.3: expurga arquivos com hashes anteriores da mesma mídia após salvar nova versão', () async {
        final pastaSetor = Directory('${tempCacheDir.path}/pico_remoto/setor1');
        await pastaSetor.create(recursive: true);

        final versaoAntiga = File('${pastaSetor.path}/foto.png.hash_antigo_000');
        await versaoAntiga.writeAsBytes([1, 2, 3]);

        final outraMidia = File('${pastaSetor.path}/outra.png.hash_outra_111');
        await outraMidia.writeAsBytes([4, 5, 6]);

        expect(versaoAntiga.existsSync(), isTrue);
        expect(outraMidia.existsSync(), isTrue);

        final cliente = _ClienteHttpEspiao();
        await ProvedorImagemAresta.resolver(
          picoId: 'pico_remoto',
          caminho: 'setor1/foto.png',
          checksumSha256: 'hash_novo_999',
          baseUrl: 'https://cdn.arestaclimb.com',
          caminhoDownloads: tempDownloadsDir.path,
          caminhoCacheVolatil: tempCacheDir.path,
          clienteHttp: ClienteHttpAresta.paraTestes(cliente),
        );

        final versaoNova = File('${pastaSetor.path}/foto.png.hash_novo_999');
        expect(versaoNova.existsSync(), isTrue);
        expect(versaoAntiga.existsSync(), isFalse, reason: 'Versão antiga deve ser expurgada');
        expect(outraMidia.existsSync(), isTrue, reason: 'Outras mídias não devem ser afetadas');
      });

      test('TDD 2.4: deduplica downloads concorrentes para a mesma mídia em paralelo', () async {
        final cliente = _ClienteHttpEspiao(atraso: const Duration(milliseconds: 30));
        const hash = 'hash_concorrente_888';

        final resultados = await Future.wait([
          ProvedorImagemAresta.resolver(
            picoId: 'pico_remoto',
            caminho: 'setor/concorrente.png',
            checksumSha256: hash,
            baseUrl: 'https://cdn.arestaclimb.com',
            caminhoDownloads: tempDownloadsDir.path,
            caminhoCacheVolatil: tempCacheDir.path,
            clienteHttp: ClienteHttpAresta.paraTestes(cliente),
          ),
          ProvedorImagemAresta.resolver(
            picoId: 'pico_remoto',
            caminho: 'setor/concorrente.png',
            checksumSha256: hash,
            baseUrl: 'https://cdn.arestaclimb.com',
            caminhoDownloads: tempDownloadsDir.path,
            caminhoCacheVolatil: tempCacheDir.path,
            clienteHttp: ClienteHttpAresta.paraTestes(cliente),
          ),
          ProvedorImagemAresta.resolver(
            picoId: 'pico_remoto',
            caminho: 'setor/concorrente.png',
            checksumSha256: hash,
            baseUrl: 'https://cdn.arestaclimb.com',
            caminhoDownloads: tempDownloadsDir.path,
            caminhoCacheVolatil: tempCacheDir.path,
            clienteHttp: ClienteHttpAresta.paraTestes(cliente),
          ),
        ]);

        expect(resultados.length, equals(3));
        for (final res in resultados) {
          expect(res, isA<ImagemArquivoAresta>());
        }
        expect(cliente.chamadas, equals(1), reason: 'Múltiplas chamadas simultâneas devem reutilizar a mesma Future');
      });

      test('TDD 2.5: resolve e cacheia miniatura global sob temp_cache/thumbnails/<picoId>.webp.<hash>', () async {
        final cliente = _ClienteHttpEspiao();
        const hashThumb = 'hash_thumb_777';

        final provedor = await ProvedorImagemAresta.resolver(
          picoId: 'pico_global',
          caminho: 'thumbnails/pico_global.webp',
          checksumSha256: hashThumb,
          baseUrl: 'https://cdn.arestaclimb.com',
          caminhoDownloads: tempDownloadsDir.path,
          caminhoCacheVolatil: tempCacheDir.path,
          clienteHttp: ClienteHttpAresta.paraTestes(cliente),
        );

        expect(provedor, isA<ImagemArquivoAresta>());
        expect(cliente.chamadas, equals(1));

        final arquivoThumb = File('${tempCacheDir.path}/thumbnails/pico_global.webp.$hashThumb');
        expect(arquivoThumb.existsSync(), isTrue);

        final provedor2 = await ProvedorImagemAresta.resolver(
          picoId: 'pico_global',
          caminho: 'thumbnails/pico_global.webp',
          checksumSha256: hashThumb,
          baseUrl: 'https://cdn.arestaclimb.com',
          caminhoDownloads: tempDownloadsDir.path,
          caminhoCacheVolatil: tempCacheDir.path,
          clienteHttp: ClienteHttpAresta.paraTestes(cliente),
        );
        expect(provedor2, isA<ImagemArquivoAresta>());
        expect(cliente.chamadas, equals(1));
      });

      test('resolve caminho relativo com prefixo ./ e normaliza busca em diretório', () async {
        final picoDir = Directory('${tempDownloadsDir.path}/pico_relativo');
        await picoDir.create(recursive: true);
        final img = File('${picoDir.path}/foto_ponto_barra.webp');
        await img.writeAsBytes([10, 20, 30]);

        final provedor = await ProvedorImagemAresta.resolver(
          picoId: 'pico_relativo',
          caminho: './foto_ponto_barra.webp',
          caminhoDownloads: tempDownloadsDir.path,
          caminhoCacheVolatil: tempCacheDir.path,
          checksumSha256: 'hash_relativo',
        );

        expect(provedor, isA<ImagemArquivoAresta>());
      });

      test('resolve miniatura em downloadsRoot quando nao existir na raiz de documentos', () async {
        final thumbDownloadsDir = Directory('${tempDownloadsDir.path}/thumbnails');
        await thumbDownloadsDir.create(recursive: true);
        final thumbFile = File('${thumbDownloadsDir.path}/pico_secundario.webp');
        await thumbFile.writeAsBytes([1, 2, 3, 4]);

        final provedor = await ProvedorImagemAresta.resolver(
          picoId: 'pico_secundario',
          caminho: 'thumbnails/pico_secundario.webp',
          caminhoDownloads: tempDownloadsDir.path,
          caminhoCacheVolatil: tempCacheDir.path,
          checksumSha256: 'hash_secundario',
        );

        expect(provedor, isA<ImagemArquivoAresta>());
      });

      test('quando o download remoto falha com SocketException, retorna null e emite logAviso sem chamar logError', () async {
        final clienteQuebrado = _ClienteHttpComExcecao();

        final provedor = await ProvedorImagemAresta.resolver(
          picoId: 'pico_erro_rede',
          caminho: 'foto_falha.webp',
          checksumSha256: 'hash_falha',
          baseUrl: 'https://cdn.arestaclimb.com',
          caminhoDownloads: tempDownloadsDir.path,
          caminhoCacheVolatil: tempCacheDir.path,
          clienteHttp: ClienteHttpAresta.paraTestes(clienteQuebrado),
        );

        expect(provedor, isNull);
        expect(mockLogger.recordedErrors, isEmpty);
        expect(mockLogger.recordedWarnings, isNotEmpty);
        expect(
          mockLogger.recordedWarnings.any((w) => w.contains('Falha de conexão') || w.contains('SocketException')),
          isTrue,
        );
      });

      test('quando o download remoto falha com TimeoutException, retorna null e emite logAviso sem chamar logError', () async {
        final clienteTimeout = _ClienteHttpComTimeout();

        final provedor = await ProvedorImagemAresta.resolver(
          picoId: 'pico_timeout',
          caminho: 'foto_timeout.webp',
          checksumSha256: 'hash_timeout',
          baseUrl: 'https://cdn.arestaclimb.com',
          caminhoDownloads: tempDownloadsDir.path,
          caminhoCacheVolatil: tempCacheDir.path,
          clienteHttp: ClienteHttpAresta.paraTestes(clienteTimeout),
        );

        expect(provedor, isNull);
        expect(mockLogger.recordedErrors, isEmpty);
        expect(mockLogger.recordedWarnings, isNotEmpty);
      });

      test('quando o download remoto retorna HTTP 404 ou 500, retorna null e emite logAviso sem chamar logError', () async {
        final cliente404 = _ClienteHttpComStatus(404);

        final provedor = await ProvedorImagemAresta.resolver(
          picoId: 'pico_404',
          caminho: 'foto_404.webp',
          checksumSha256: 'hash_404',
          baseUrl: 'https://cdn.arestaclimb.com',
          caminhoDownloads: tempDownloadsDir.path,
          caminhoCacheVolatil: tempCacheDir.path,
          clienteHttp: ClienteHttpAresta.paraTestes(cliente404),
        );

        expect(provedor, isNull);
        expect(mockLogger.recordedErrors, isEmpty);
        expect(mockLogger.recordedWarnings.any((w) => w.contains('HTTP 404')), isTrue);
      });

      test('quando o download remoto falha com erro não relacionado a rede, registra logError e retorna null', () async {
        final clienteErroGrave = _ClienteHttpComErroGrave();

        final provedor = await ProvedorImagemAresta.resolver(
          picoId: 'pico_erro_grave',
          caminho: 'foto_grave.webp',
          checksumSha256: 'hash_grave',
          baseUrl: 'https://cdn.arestaclimb.com',
          caminhoDownloads: tempDownloadsDir.path,
          caminhoCacheVolatil: tempCacheDir.path,
          clienteHttp: ClienteHttpAresta.paraTestes(clienteErroGrave),
        );

        expect(provedor, isNull);
        expect(mockLogger.recordedErrors, isNotEmpty);
      });

      test('reutiliza a mesma instância de ClienteHttpAresta em múltiplos downloads consecutivos sem nunca fechar o cliente subjacente', () async {
        final clienteEspiao = _ClienteHttpEspiao();
        final clienteAresta = ClienteHttpAresta.paraTestes(clienteEspiao);

        final p1 = await ProvedorImagemAresta.resolver(
          picoId: 'pico_reuso',
          caminho: 'setor/foto_1.webp',
          checksumSha256: 'hash_1',
          baseUrl: 'https://cdn.arestaclimb.com',
          caminhoDownloads: tempDownloadsDir.path,
          caminhoCacheVolatil: tempCacheDir.path,
          clienteHttp: clienteAresta,
        );
        final p2 = await ProvedorImagemAresta.resolver(
          picoId: 'pico_reuso',
          caminho: 'setor/foto_2.webp',
          checksumSha256: 'hash_2',
          baseUrl: 'https://cdn.arestaclimb.com',
          caminhoDownloads: tempDownloadsDir.path,
          caminhoCacheVolatil: tempCacheDir.path,
          clienteHttp: clienteAresta,
        );

        expect(p1, isA<ImagemArquivoAresta>());
        expect(p2, isA<ImagemArquivoAresta>());
        expect(clienteEspiao.chamadas, equals(2));
        expect(clienteEspiao.foiFechado, isFalse);
      });

      test('TDD: não reescreve imagens/thumbnail.webp para thumbnails/<picoId>.webp e resolve como mídia interna do croqui', () async {
        final picoDir = Directory('${tempDownloadsDir.path}/pico_com_capa/imagens');
        await picoDir.create(recursive: true);
        final capaFile = File('${picoDir.path}/thumbnail.webp');
        await capaFile.writeAsBytes([10, 20, 30, 40]);

        final provedorLocal = await ProvedorImagemAresta.resolver(
          picoId: 'pico_com_capa',
          caminho: 'imagens/thumbnail.webp',
          caminhoDownloads: tempDownloadsDir.path,
          caminhoCacheVolatil: tempCacheDir.path,
          checksumSha256: 'hash_capa_interna_1200',
        );

        expect(provedorLocal, isA<ImagemArquivoAresta>());
        final imgLocal = provedorLocal as ImagemArquivoAresta;
        expect(
          imgLocal.arquivo.path.replaceAll(r'\', '/'),
          endsWith('pico_com_capa/imagens/thumbnail.webp'),
        );
        expect(imgLocal.checksumSha256, equals('hash_capa_interna_1200'));

        final cliente = _ClienteHttpEspiao();
        final provedorRemoto = await ProvedorImagemAresta.resolver(
          picoId: 'pico_remoto_capa',
          caminho: 'imagens/thumbnail.webp',
          checksumSha256: 'hash_capa_remota_1200',
          baseUrl: 'https://cdn.arestaclimb.com',
          caminhoDownloads: tempDownloadsDir.path,
          caminhoCacheVolatil: tempCacheDir.path,
          clienteHttp: ClienteHttpAresta.paraTestes(cliente),
        );

        expect(provedorRemoto, isA<ImagemArquivoAresta>());
        expect(cliente.chamadas, equals(1));
        expect(
          cliente.urlsRequisitadas.first.path,
          equals('/picos/pico_remoto_capa/imagens/thumbnail.webp'),
        );
        expect(
          cliente.urlsRequisitadas.first.queryParameters['v'],
          equals('hash_capa_remota_1200'),
        );

        final arquivoSalvo = File(
          '${tempCacheDir.path}/pico_remoto_capa/imagens/thumbnail.webp.hash_capa_remota_1200',
        );
        expect(arquivoSalvo.existsSync(), isTrue);
      });

      test('TDD: resolve thumbnails/<picoId>.webp exclusivamente de \$downloadsRoot/thumbnails/ e ignora \$docsDir/thumbnails/ legado', () async {
        // Cria arquivo apenas na pasta legada $docsDir/thumbnails/ (onde docsDir = tempDownloadsDir.path)
        final legacyThumbDir = Directory('${tempDownloadsDir.path}/thumbnails');
        await legacyThumbDir.create(recursive: true);
        final legacyFile = File('${legacyThumbDir.path}/pico_isolado.webp');
        await legacyFile.writeAsBytes([1, 1, 1]);

        final cliente = _ClienteHttpEspiao();
        // Sem informar caminhoDownloads explícito, downloadsRoot = $docsDir/downloads
        final provedor = await ProvedorImagemAresta.resolver(
          picoId: 'pico_isolado',
          caminho: 'thumbnails/pico_isolado.webp',
          checksumSha256: 'hash_catalogo_600',
          baseUrl: 'https://cdn.arestaclimb.com',
          caminhoCacheVolatil: tempCacheDir.path,
          clienteHttp: ClienteHttpAresta.paraTestes(cliente),
        );

        expect(provedor, isA<ImagemArquivoAresta>());
        // Como não havia em $docsDir/downloads/thumbnails/, precisou baixar da CDN (ignorando $docsDir/thumbnails/)
        expect(cliente.chamadas, equals(1));
      });
    });

    group('preCarregarNoDisco', () {
      test('baixa imagem da CDN e grava atomicamente em temp_cache sem registrar no imageCache da RAM', () async {
        PaintingBinding.instance.imageCache.clear();
        PaintingBinding.instance.imageCache.clearLiveImages();
        final cliente = _ClienteHttpEspiao();
        const hashPre = 'hash_disco_123';

        final arquivo = await ProvedorImagemAresta.preCarregarNoDisco(
          picoId: 'pico_disco',
          caminho: 'mapas/mapa_2.webp',
          checksumSha256: hashPre,
          caminhoDownloads: tempDownloadsDir.path,
          caminhoCacheVolatil: tempCacheDir.path,
          clienteHttp: ClienteHttpAresta.paraTestes(cliente),
        );

        expect(arquivo, isNotNull);
        expect(arquivo!.existsSync(), isTrue);
        expect(arquivo.path.replaceAll(r'\', '/'), contains('pico_disco/mapas/mapa_2.webp.$hashPre'));
        expect(cliente.chamadas, equals(1));

        // Assegura que o ImageCache do Flutter na memória RAM permaneceu completamente vazio (0 bytes)
        expect(PaintingBinding.instance.imageCache.currentSizeBytes, equals(0));
        expect(PaintingBinding.instance.imageCache.currentSize, equals(0));
      });

      test('idempotência: retorna o arquivo de /downloads sem disparar requisição HTTP', () async {
        final cliente = _ClienteHttpEspiao();
        final dirPico = Directory('${tempDownloadsDir.path}/pico_disco/mapas');
        await dirPico.create(recursive: true);
        final arquivoLocal = File('${dirPico.path}/mapa_1.webp');
        await arquivoLocal.writeAsBytes([10, 20, 30]);

        final arquivo = await ProvedorImagemAresta.preCarregarNoDisco(
          picoId: 'pico_disco',
          caminho: 'mapas/mapa_1.webp',
          caminhoDownloads: tempDownloadsDir.path,
          caminhoCacheVolatil: tempCacheDir.path,
          clienteHttp: ClienteHttpAresta.paraTestes(cliente),
        );

        expect(arquivo, isNotNull);
        expect(arquivo!.existsSync(), isTrue);
        expect(arquivo.path, equals(arquivoLocal.path));
        expect(cliente.chamadas, equals(0));
      });

      test('idempotência: retorna o arquivo já existente em /temp_cache sem disparar requisição HTTP', () async {
        final cliente = _ClienteHttpEspiao();
        final dirCache = Directory('${tempCacheDir.path}/pico_disco/mapas');
        await dirCache.create(recursive: true);
        final arquivoCache = File('${dirCache.path}/mapa_cache.webp.hash_existente');
        await arquivoCache.writeAsBytes([40, 50, 60]);

        final arquivo = await ProvedorImagemAresta.preCarregarNoDisco(
          picoId: 'pico_disco',
          caminho: 'mapas/mapa_cache.webp',
          checksumSha256: 'hash_existente',
          caminhoDownloads: tempDownloadsDir.path,
          caminhoCacheVolatil: tempCacheDir.path,
          clienteHttp: ClienteHttpAresta.paraTestes(cliente),
        );

        expect(arquivo, isNotNull);
        expect(arquivo!.existsSync(), isTrue);
        expect(arquivo.path, equals(arquivoCache.path));
        expect(cliente.chamadas, equals(0));
      });

      test('deduplicação: requisições concorrentes para a mesma mídia executam apenas um download HTTP', () async {
        final cliente = _ClienteHttpEspiao(atraso: const Duration(milliseconds: 50));
        const hashConcorrente = 'hash_concorrente';

        final futuros = await Future.wait<File?>([
          ProvedorImagemAresta.preCarregarNoDisco(
            picoId: 'pico_disco',
            caminho: 'mapas/concorrente.webp',
            checksumSha256: hashConcorrente,
            caminhoDownloads: tempDownloadsDir.path,
            caminhoCacheVolatil: tempCacheDir.path,
            clienteHttp: ClienteHttpAresta.paraTestes(cliente),
          ),
          ProvedorImagemAresta.preCarregarNoDisco(
            picoId: 'pico_disco',
            caminho: 'mapas/concorrente.webp',
            checksumSha256: hashConcorrente,
            caminhoDownloads: tempDownloadsDir.path,
            caminhoCacheVolatil: tempCacheDir.path,
            clienteHttp: ClienteHttpAresta.paraTestes(cliente),
          ),
        ]);

        expect(futuros[0], isNotNull);
        expect(futuros[1], isNotNull);
        expect(futuros[0]!.path, equals(futuros[1]!.path));
        expect(cliente.chamadas, equals(1));
      });

      test('retorna null silenciosamente e registra aviso em caso de falha de conexão', () async {
        final cliente = _ClienteHttpComExcecao();

        final arquivo = await ProvedorImagemAresta.preCarregarNoDisco(
          picoId: 'pico_disco',
          caminho: 'mapas/offline.webp',
          checksumSha256: 'hash_offline',
          caminhoDownloads: tempDownloadsDir.path,
          caminhoCacheVolatil: tempCacheDir.path,
          clienteHttp: ClienteHttpAresta.paraTestes(cliente),
        );

        expect(arquivo, isNull);
        expect(mockLogger.recordedWarnings, isNotEmpty);
        expect(mockLogger.recordedErrors, isEmpty);
      });

      test('retorna null se picoId ou caminho forem vazios', () async {
        expect(await ProvedorImagemAresta.preCarregarNoDisco(picoId: '', caminho: 'mapa.webp'), isNull);
        expect(await ProvedorImagemAresta.preCarregarNoDisco(picoId: 'pico', caminho: '   '), isNull);
      });
    });

    group('Resolução Uniforme de Capa e Mídias de Croqui sem Redirecionamento', () {
      test(
        'ao resolver imagens/thumbnail.webp quando o arquivo local do pico não existe mesmo que a miniatura de catálogo exista, não redireciona para a miniatura e busca imagens/thumbnail.webp via cache volátil / CDN',
        () async {
          final thumbsDir = Directory('${tempDownloadsDir.path}/thumbnails');
          await thumbsDir.create(recursive: true);
          final thumbFile = File('${thumbsDir.path}/pico_prioriza.webp');
          await thumbFile.writeAsBytes([10, 20, 30, 40]);

          final clienteEspiao = _ClienteHttpEspiao();

          final provedor = await ProvedorImagemAresta.resolver(
            picoId: 'pico_prioriza',
            caminho: 'imagens/thumbnail.webp',
            checksumSha256: 'hash_capa_123',
            caminhoDownloads: tempDownloadsDir.path,
            caminhoCacheVolatil: tempCacheDir.path,
            clienteHttp: ClienteHttpAresta.paraTestes(clienteEspiao),
          );

          expect(provedor, isA<ImagemArquivoAresta>());
          final imgAresta = provedor as ImagemArquivoAresta;
          expect(imgAresta.arquivo.path, isNot(equals(thumbFile.path)));
          expect(imgAresta.arquivo.path, startsWith(tempCacheDir.path));
          expect(
            clienteEspiao.chamadas,
            equals(1),
            reason:
                'Deve buscar a capa real imagens/thumbnail.webp via CDN/cache volátil sem redirecionar para a miniatura de catálogo',
          );
        },
      );

      test(
        'ao resolver imagens/thumbnail.webp quando nem a capa local nem a miniatura de catálogo existem, faz download da CDN para temp_cache',
        () async {
          final clienteEspiao = _ClienteHttpEspiao();

          final provedor = await ProvedorImagemAresta.resolver(
            picoId: 'pico_sem_thumb_local',
            caminho: 'imagens/thumbnail.webp',
            checksumSha256: 'hash_capa_remota_456',
            caminhoDownloads: tempDownloadsDir.path,
            caminhoCacheVolatil: tempCacheDir.path,
            clienteHttp: ClienteHttpAresta.paraTestes(clienteEspiao),
          );

          expect(provedor, isA<ImagemArquivoAresta>());
          expect(clienteEspiao.chamadas, equals(1));
          final imgAresta = provedor as ImagemArquivoAresta;
          expect(imgAresta.arquivo.path, startsWith(tempCacheDir.path));
        },
      );

      test(
        'mantém prioridade do arquivo local permanente do pico se este já existir',
        () async {
          final picoDir = Directory('${tempDownloadsDir.path}/pico_offline');
          await picoDir.create(recursive: true);
          final capaFile = File('${picoDir.path}/imagens/thumbnail.webp');
          await capaFile.parent.create(recursive: true);
          await capaFile.writeAsBytes([99, 98, 97]);

          final thumbsDir = Directory('${tempDownloadsDir.path}/thumbnails');
          await thumbsDir.create(recursive: true);
          final thumbFile = File('${thumbsDir.path}/pico_offline.webp');
          await thumbFile.writeAsBytes([1, 2, 3]);

          final clienteEspiao = _ClienteHttpEspiao();

          final provedor = await ProvedorImagemAresta.resolver(
            picoId: 'pico_offline',
            caminho: 'imagens/thumbnail.webp',
            checksumSha256: 'hash_offline_789',
            caminhoDownloads: tempDownloadsDir.path,
            caminhoCacheVolatil: tempCacheDir.path,
            clienteHttp: ClienteHttpAresta.paraTestes(clienteEspiao),
          );

          expect(provedor, isA<ImagemArquivoAresta>());
          final imgAresta = provedor as ImagemArquivoAresta;
          expect(imgAresta.arquivo.path, equals(capaFile.path));
          expect(clienteEspiao.chamadas, equals(0));
        },
      );
    });

    group('Rastreamento da origem de resolução da imagem (obterUltimaOrigemImagem)', () {
      test('registra downloads, temp_cache e cdn_remoto conforme a camada que resolveu a imagem', () async {
        // 1. Camada downloads
        final picoDownloads = Directory('${tempDownloadsDir.path}/pico_origem');
        await picoDownloads.create(recursive: true);
        final arquivoDownloads = File('${picoDownloads.path}/mapa_local.webp');
        await arquivoDownloads.writeAsBytes([1, 2, 3]);

        await ProvedorImagemAresta.resolver(
          picoId: 'pico_origem',
          caminho: 'mapa_local.webp',
          checksumSha256: 'sha_dl',
          caminhoDownloads: tempDownloadsDir.path,
          caminhoCacheVolatil: tempCacheDir.path,
        );
        expect(
          ProvedorImagemAresta.obterUltimaOrigemImagem('mapa_local.webp', picoId: 'pico_origem'),
          equals('downloads'),
        );

        // 2. Camada cdn_remoto (primeira busca remota que grava no temp_cache)
        final cliente = _ClienteHttpEspiao();
        await ProvedorImagemAresta.resolver(
          picoId: 'pico_origem',
          caminho: 'setor/mapa_remoto.webp',
          checksumSha256: 'sha_cdn_123',
          baseUrl: 'https://cdn.arestaclimb.com',
          caminhoDownloads: tempDownloadsDir.path,
          caminhoCacheVolatil: tempCacheDir.path,
          clienteHttp: ClienteHttpAresta.paraTestes(cliente),
        );
        expect(
          ProvedorImagemAresta.obterUltimaOrigemImagem('setor/mapa_remoto.webp', picoId: 'pico_origem'),
          equals('cdn_remoto'),
        );

        // 3. Camada temp_cache (segunda busca da mesma imagem já persistida no cache volátil)
        await ProvedorImagemAresta.resolver(
          picoId: 'pico_origem',
          caminho: 'setor/mapa_remoto.webp',
          checksumSha256: 'sha_cdn_123',
          baseUrl: 'https://cdn.arestaclimb.com',
          caminhoDownloads: tempDownloadsDir.path,
          caminhoCacheVolatil: tempCacheDir.path,
          clienteHttp: ClienteHttpAresta.paraTestes(cliente),
        );
        expect(
          ProvedorImagemAresta.obterUltimaOrigemImagem('setor/mapa_remoto.webp', picoId: 'pico_origem'),
          equals('temp_cache'),
        );
      });
    });
  });
}

class _ClienteHttpComExcecao extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    throw const SocketException('Conexão recusada na rede de teste');
  }
}

class _ClienteHttpComTimeout extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    throw TimeoutException('Tempo de conexão esgotado');
  }
}

class _ClienteHttpComStatus extends http.BaseClient {
  final int statusCode;
  _ClienteHttpComStatus(this.statusCode);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    return http.StreamedResponse(
      Stream.value([]),
      statusCode,
    );
  }
}

class _ClienteHttpComErroGrave extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    throw const FormatException('Dado corrompido');
  }
}

class _ClienteHttpEspiao extends http.BaseClient {
  final Duration atraso;
  int chamadas = 0;
  bool foiFechado = false;
  final List<Uri> urlsRequisitadas = [];

  _ClienteHttpEspiao({
    this.atraso = Duration.zero,
  });

  @override
  void close() {
    foiFechado = true;
    super.close();
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    chamadas++;
    urlsRequisitadas.add(request.url);
    if (atraso > Duration.zero) {
      await Future.delayed(atraso);
    }

    const bytes = <int>[
      137, 80, 78, 71, 13, 10, 26, 10, 0, 0, 0, 13, 73, 72, 68, 82, 0, 0, 0, 1, 0, 0, 0, 1, 8, 6, 0, 0, 0, 31, 21, 196, 137, 0, 0, 0, 10, 73, 68, 65, 84, 120, 156, 99, 0, 1, 0, 0, 5, 0, 1, 13, 10, 45, 180, 0, 0, 0, 0, 73, 69, 78, 68, 174, 66, 96, 130
    ];

    return http.StreamedResponse(
      Stream.value(bytes),
      200,
      contentLength: bytes.length,
      headers: {'content-type': 'image/png'},
    );
  }
}



