// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/indice.pb.dart';
import 'package:frontend/constants/constantes_rede.dart';
import 'package:http/http.dart' as http;

import '../../tool/sync_preload.dart';
import '../fakes/cliente_http_fake.dart';

void main() {
  late ClienteHttpFake clienteFake;
  late Directory tempDir;

  setUp(() {
    clienteFake = ClienteHttpFake();
    tempDir = Directory.systemTemp.createTempSync('sync_preload_test');
  });

  tearDown(() {
    tempDir.deleteSync(recursive: true);
  });

  test(
    'Deve falhar ao tentar baixar indice.binarypb se a rede falhar',
    () async {
      clienteFake.respostaPadrao = http.Response('Error', 500);

      final runner = SyncPreloadRunner(
        client: clienteFake,
        baseUrl: NetworkConstants.kDefaultOfficialServerUrl,
        outputDir: tempDir.path,
      );

      expect(() => runner.run(), throwsException);
    },
  );

  test(
    'Deve baixar indice.binarypb, salvar no disco e baixar thumbnails',
    () async {
      final fakeIndice = Indice(
        croquis: [
          ResumoCroqui(
            id: 'crag1',
            caminhoRelativo: 'crag1/compilado.binarypb',
            checksumSha256Croqui: 'hash1',
            checksumSha256Thumbnail: 'thumb1',
          ),
          ResumoCroqui(
            id: 'crag2',
            caminhoRelativo: 'crag2/compilado.binarypb',
            checksumSha256Croqui: 'hash2',
            checksumSha256Thumbnail: 'thumb2',
          ),
        ],
      );
      final bytes = fakeIndice.writeToBuffer();

      clienteFake.respostasPorUrl[
        '${NetworkConstants.kDefaultOfficialServerUrl}/indice.binarypb'
      ] = http.Response.bytes(bytes, 200, headers: {'etag': '123'});
      clienteFake.respostasPorUrl[
        '${NetworkConstants.kDefaultOfficialServerUrl}/thumbnails/crag1.webp'
      ] = http.Response.bytes([1, 2, 3], 200);
      clienteFake.respostasPorUrl[
        '${NetworkConstants.kDefaultOfficialServerUrl}/thumbnails/crag2.webp'
      ] = http.Response.bytes([4, 5, 6], 200);

      final runner = SyncPreloadRunner(
        client: clienteFake,
        baseUrl: NetworkConstants.kDefaultOfficialServerUrl,
        outputDir: tempDir.path,
      );

      await runner.run();

      final indiceFile = File('${tempDir.path}/indice.binarypb');
      expect(indiceFile.existsSync(), isTrue);

      final etagFile = File('${tempDir.path}/indice.etag');
      expect(etagFile.existsSync(), isTrue);
      expect(etagFile.readAsStringSync(), '123');

      final thumb1 = File('${tempDir.path}/thumbnails/crag1.webp');
      final thumb2 = File('${tempDir.path}/thumbnails/crag2.webp');
      expect(thumb1.existsSync(), isTrue);
      expect(thumb2.existsSync(), isTrue);
      expect(thumb1.readAsBytesSync(), [1, 2, 3]);
      expect(thumb2.readAsBytesSync(), [4, 5, 6]);
    },
  );

  test(
    'Deve mandar ETag se existir localmente e parar se retornar 304',
    () async {
      File('${tempDir.path}/indice.etag').writeAsStringSync('old_etag');

      clienteFake.manipulador = (req) async {
        if (req.url.toString() ==
                '${NetworkConstants.kDefaultOfficialServerUrl}/indice.binarypb' &&
            req.headers['If-None-Match'] == 'old_etag') {
          return http.Response('', 304);
        }
        return http.Response('Unexpected', 500);
      };

      final runner = SyncPreloadRunner(
        client: clienteFake,
        baseUrl: NetworkConstants.kDefaultOfficialServerUrl,
        outputDir: tempDir.path,
      );

      await runner.run();

      expect(
        clienteFake.contarRequisicoes(
          (r) =>
              r.url.toString() ==
                  '${NetworkConstants.kDefaultOfficialServerUrl}/indice.binarypb' &&
              r.headers['If-None-Match'] == 'old_etag',
        ),
        1,
      );
      expect(
        clienteFake.contarRequisicoes(
          (r) => r.url.path.contains('/thumbnails/'),
        ),
        0,
      );
    },
  );

  test(
    'Deve comparar hashes antigos com novos e apenas baixar thumbnails que mudaram',
    () async {
      final oldIndice = Indice(
        croquis: [
          ResumoCroqui(
            id: 'crag1',
            caminhoRelativo: 'crag1/compilado.binarypb',
            checksumSha256Croqui: 'hash1_old',
            checksumSha256Thumbnail: 'thumb1_old',
          ),
          ResumoCroqui(
            id: 'crag2',
            caminhoRelativo: 'crag2/compilado.binarypb',
            checksumSha256Croqui: 'hash2_same',
            checksumSha256Thumbnail: 'thumb2_same',
          ),
        ],
      );
      File(
        '${tempDir.path}/indice.binarypb',
      ).writeAsBytesSync(oldIndice.writeToBuffer());

      final thumbsDir = Directory('${tempDir.path}/thumbnails');
      thumbsDir.createSync(recursive: true);
      File('${thumbsDir.path}/crag1.webp').writeAsBytesSync([1, 1]);
      File('${thumbsDir.path}/crag2.webp').writeAsBytesSync([2, 2]);

      final newIndice = Indice(
        croquis: [
          ResumoCroqui(
            id: 'crag1',
            caminhoRelativo: 'crag1/compilado.binarypb',
            checksumSha256Croqui: 'hash1_new',
            checksumSha256Thumbnail: 'thumb1_new',
          ),
          ResumoCroqui(
            id: 'crag2',
            caminhoRelativo: 'crag2/compilado.binarypb',
            checksumSha256Croqui: 'hash2_same',
            checksumSha256Thumbnail: 'thumb2_same',
          ),
        ],
      );

      clienteFake.respostasPorUrl[
        '${NetworkConstants.kDefaultOfficialServerUrl}/indice.binarypb'
      ] = http.Response.bytes(
        newIndice.writeToBuffer(),
        200,
        headers: {'etag': 'new_etag'},
      );
      clienteFake.respostasPorUrl[
        '${NetworkConstants.kDefaultOfficialServerUrl}/thumbnails/crag1.webp'
      ] = http.Response.bytes([9, 9], 200);

      final runner = SyncPreloadRunner(
        client: clienteFake,
        baseUrl: NetworkConstants.kDefaultOfficialServerUrl,
        outputDir: tempDir.path,
      );

      await runner.run();

      expect(
        clienteFake.contarRequisicoes(
          (r) =>
              r.url.toString() ==
              '${NetworkConstants.kDefaultOfficialServerUrl}/thumbnails/crag1.webp',
        ),
        1,
      );
      expect(
        clienteFake.contarRequisicoes(
          (r) =>
              r.url.toString() ==
              '${NetworkConstants.kDefaultOfficialServerUrl}/thumbnails/crag2.webp',
        ),
        0,
      );

      expect(File('${tempDir.path}/thumbnails/crag1.webp').readAsBytesSync(), [
        9,
        9,
      ]);
      expect(File('${tempDir.path}/thumbnails/crag2.webp').readAsBytesSync(), [
        2,
        2,
      ]);
      expect(
        File('${tempDir.path}/indice.etag').readAsStringSync(),
        'new_etag',
      );
    },
  );

  test(
    'Deve baixar thumbnail se apenas o checksumSha256Thumbnail mudar (mesmo croqui)',
    () async {
      final oldIndice = Indice(
        croquis: [
          ResumoCroqui(
            id: 'crag1',
            caminhoRelativo: 'crag1/compilado.binarypb',
            checksumSha256Croqui: 'hash_croqui_same',
            checksumSha256Thumbnail: 'hash_thumb_old',
          ),
        ],
      );
      File('${tempDir.path}/indice.binarypb').writeAsBytesSync(oldIndice.writeToBuffer());

      final thumbsDir = Directory('${tempDir.path}/thumbnails');
      thumbsDir.createSync(recursive: true);
      File('${thumbsDir.path}/crag1.webp').writeAsBytesSync([1, 1]);

      final newIndice = Indice(
        croquis: [
          ResumoCroqui(
            id: 'crag1',
            caminhoRelativo: 'crag1/compilado.binarypb',
            checksumSha256Croqui: 'hash_croqui_same',
            checksumSha256Thumbnail: 'hash_thumb_new',
          ),
        ],
      );

      clienteFake.respostasPorUrl[
        '${NetworkConstants.kDefaultOfficialServerUrl}/indice.binarypb'
      ] = http.Response.bytes(
        newIndice.writeToBuffer(),
        200,
        headers: {'etag': 'new_etag'},
      );
      clienteFake.respostasPorUrl[
        '${NetworkConstants.kDefaultOfficialServerUrl}/thumbnails/crag1.webp'
      ] = http.Response.bytes([9, 9], 200);

      final runner = SyncPreloadRunner(
        client: clienteFake,
        baseUrl: NetworkConstants.kDefaultOfficialServerUrl,
        outputDir: tempDir.path,
      );

      await runner.run();

      expect(
        clienteFake.contarRequisicoes(
          (r) =>
              r.url.toString() ==
              '${NetworkConstants.kDefaultOfficialServerUrl}/thumbnails/crag1.webp',
        ),
        1,
      );
      expect(File('${tempDir.path}/thumbnails/crag1.webp').readAsBytesSync(), [9, 9]);
    },
  );

  test(
    'Deve falhar com Exception se o download da thumbnail não retornar 200',
    () async {
      final newIndice = Indice(
        croquis: [
          ResumoCroqui(
            id: 'crag1',
            caminhoRelativo: 'crag1/compilado.binarypb',
            checksumSha256Croqui: 'hash1',
            checksumSha256Thumbnail: 'thumb1',
          ),
        ],
      );

      clienteFake.respostasPorUrl[
        '${NetworkConstants.kDefaultOfficialServerUrl}/indice.binarypb'
      ] = http.Response.bytes(
        newIndice.writeToBuffer(),
        200,
        headers: {'etag': 'new_etag'},
      );
      clienteFake.respostasPorUrl[
        '${NetworkConstants.kDefaultOfficialServerUrl}/thumbnails/crag1.webp'
      ] = http.Response('Not Found', 404);

      final runner = SyncPreloadRunner(
        client: clienteFake,
        baseUrl: NetworkConstants.kDefaultOfficialServerUrl,
        outputDir: tempDir.path,
      );

      expect(() => runner.run(), throwsException);
    },
  );

  test(
    'Deve baixar catalogo.db quando versaoCatalogo estiver presente e mudar ou arquivo não existir',
    () async {
      final newIndice = Indice(
        versaoCatalogo: '8f5027d0f987d808',
        croquis: [],
      );

      clienteFake.respostasPorUrl[
        '${NetworkConstants.kDefaultOfficialServerUrl}/indice.binarypb'
      ] = http.Response.bytes(
        newIndice.writeToBuffer(),
        200,
        headers: {'etag': 'etag_cat'},
      );
      clienteFake.respostasPorUrl[
        '${NetworkConstants.kDefaultOfficialServerUrl}/catalogo.db'
      ] = http.Response.bytes([83, 81, 76, 51], 200);

      final runner = SyncPreloadRunner(
        client: clienteFake,
        baseUrl: NetworkConstants.kDefaultOfficialServerUrl,
        outputDir: tempDir.path,
      );

      await runner.run();

      final catalogoFile = File('${tempDir.path}/catalogo.db');
      expect(catalogoFile.existsSync(), isTrue);
      expect(catalogoFile.readAsBytesSync(), equals([83, 81, 76, 51]));
    },
  );

  test(
    'Não deve rebaixar catalogo.db se já existir e versaoCatalogo não mudou',
    () async {
      final oldIndice = Indice(versaoCatalogo: 'mesma_versao_1234');
      File('${tempDir.path}/indice.binarypb').writeAsBytesSync(oldIndice.writeToBuffer());
      File('${tempDir.path}/catalogo.db').writeAsBytesSync([1, 2, 3]);

      final newIndice = Indice(versaoCatalogo: 'mesma_versao_1234');
      clienteFake.respostasPorUrl[
        '${NetworkConstants.kDefaultOfficialServerUrl}/indice.binarypb'
      ] = http.Response.bytes(
        newIndice.writeToBuffer(),
        200,
        headers: {'etag': 'etag_2'},
      );

      final runner = SyncPreloadRunner(
        client: clienteFake,
        baseUrl: NetworkConstants.kDefaultOfficialServerUrl,
        outputDir: tempDir.path,
      );

      await runner.run();

      expect(
        clienteFake.contarRequisicoes(
          (r) =>
              r.url.toString() ==
              '${NetworkConstants.kDefaultOfficialServerUrl}/catalogo.db',
        ),
        0,
      );
      expect(File('${tempDir.path}/catalogo.db').readAsBytesSync(), equals([1, 2, 3]));
    },
  );

  test(
    'Deve lançar Exception se o download de catalogo.db retornar erro HTTP',
    () async {
      final newIndice = Indice(versaoCatalogo: 'nova_versao_9999');
      clienteFake.respostasPorUrl[
        '${NetworkConstants.kDefaultOfficialServerUrl}/indice.binarypb'
      ] = http.Response.bytes(newIndice.writeToBuffer(), 200);
      clienteFake.respostasPorUrl[
        '${NetworkConstants.kDefaultOfficialServerUrl}/catalogo.db'
      ] = http.Response('Server Error', 500);

      final runner = SyncPreloadRunner(
        client: clienteFake,
        baseUrl: NetworkConstants.kDefaultOfficialServerUrl,
        outputDir: tempDir.path,
      );

      expect(() => runner.run(), throwsException);
    },
  );
}
