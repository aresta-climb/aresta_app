// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/aresta_api/proto/generated/croqui.pb.dart';
import 'package:frontend/aresta_api/proto/generated/indice.pb.dart';
import 'package:frontend/aresta_api/proto/generated/traducao_croqui.pb.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/http/sync_isolate.dart';

void main() {
  late HttpServer localServer;
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('sync_isolate_test_');
    localServer = await HttpServer.bind('127.0.0.1', 0);
  });

  tearDown(() async {
    await localServer.close(force: true);
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('SyncIsolate - Tratamento de Timeout e Falhas de Rede', () {
    test(
      'downloadIsolateMain deve retornar erro e não travar quando o download do arquivo principal sofrer timeout',
      () async {
        // Servidor que nunca responde à requisição
        localServer.listen((request) async {
          // Não responde a requisição propositalmente para simular hang/timeout
          await Future.delayed(const Duration(seconds: 2));
          request.response.statusCode = 200;
          await request.response.close();
        });

        final resumo = ResumoCroqui()
          ..id = 'pico_timeout'
          ..nome = 'Pico Timeout'
          ..caminhoRelativo = 'picos/pico_timeout/pico_timeout.binarypb'
          ..checksumSha256Croqui = 'SOME_HASH';

        final receivePort = ReceivePort();
        final args = DownloadIsolateArgs(
          newResumoBytes: resumo.writeToBuffer(),
          downloadsDirPath: tempDir.path,
          baseUrl: 'http://${localServer.address.address}:${localServer.port}',
          sendPort: receivePort.sendPort,
          timeoutDuration: const Duration(milliseconds: 150),
        );

        final resultCompleter = Completer<DownloadIsolateResult>();
        final List<double> progressList = [];

        receivePort.listen((msg) {
          if (msg is double) {
            progressList.add(msg);
          } else if (msg is DownloadIsolateResult) {
            resultCompleter.complete(msg);
            receivePort.close();
          }
        });

        await downloadIsolateMain(args);

        final result = await resultCompleter.future.timeout(
          const Duration(seconds: 2),
        );

        expect(result.error, isNotNull);
        expect(result.error, contains('Falha ao baixar binarypb'));
        expect(result.error, contains('Exceção ao baixar'));
        expect(
          AppLogger.isFalhaConexaoOuTimeout(result.error!),
          isTrue,
          reason:
              'A mensagem de erro do binarypb deve preservar a exceção de rede/timeout para ser classificada como falha de conexão',
        );
      },
    );

    test(
      'downloadIsolateMain deve retornar erro sem travar quando o download de imagem externa sofrer timeout ou falhar',
      () async {
        final croqui = Croqui()
          ..id = 'pico_img_timeout'
          ..nome = 'Pico Img Timeout'
          ..arquivosExternos.add(
            ArquivoExterno()
              ..caminho = 'foto1.jpg'
              ..checksumSha256 = 'IMG_HASH',
          );
        final croquiBytes = croqui.writeToBuffer();
        final croquiHash = sha256.convert(croquiBytes).toString();

        localServer.listen((request) async {
          if (request.uri.path.endsWith('pico_img_timeout.binarypb')) {
            request.response.headers.contentType = ContentType.binary;
            request.response.statusCode = 200;
            request.response.add(croquiBytes);
            await request.response.close();
          } else if (request.uri.path.contains('foto1.jpg')) {
            // Simula timeout no download da foto
            await Future.delayed(const Duration(seconds: 2));
            request.response.statusCode = 200;
            request.response.add(utf8.encode('image-bytes'));
            await request.response.close();
          }
        });

        final resumo = ResumoCroqui()
          ..id = 'pico_img_timeout'
          ..nome = 'Pico Img Timeout'
          ..caminhoRelativo = 'picos/pico_img_timeout/pico_img_timeout.binarypb'
          ..checksumSha256Croqui = croquiHash;

        final receivePort = ReceivePort();
        final args = DownloadIsolateArgs(
          newResumoBytes: resumo.writeToBuffer(),
          downloadsDirPath: tempDir.path,
          baseUrl: 'http://${localServer.address.address}:${localServer.port}',
          sendPort: receivePort.sendPort,
          timeoutDuration: const Duration(milliseconds: 150),
        );

        final resultCompleter = Completer<DownloadIsolateResult>();
        final List<double> progressList = [];

        receivePort.listen((msg) {
          if (msg is double) {
            progressList.add(msg);
          } else if (msg is DownloadIsolateResult) {
            resultCompleter.complete(msg);
            receivePort.close();
          }
        });

        await downloadIsolateMain(args);

        final result = await resultCompleter.future.timeout(
          const Duration(seconds: 2),
        );

        expect(result.error, isNotNull);
        expect(result.error, contains('Falha em downloads de imagens'));
        expect(progressList, contains(0.05));
      },
    );

    test(
      'downloadIsolateMain deve recuperar com sucesso na segunda tentativa após receber HTTP 504 transitório',
      () async {
        final imgBytes = utf8.encode('image-bytes-sucesso');
        final imgHash = sha256.convert(imgBytes).toString();

        final croqui = Croqui()
          ..id = 'pico_retry_504'
          ..nome = 'Pico Retry 504'
          ..arquivosExternos.add(
            ArquivoExterno()
              ..caminho = 'foto_504.jpg'
              ..checksumSha256 = imgHash,
          );
        final croquiBytes = croqui.writeToBuffer();
        final croquiHash = sha256.convert(croquiBytes).toString();

        int requisicoesFoto = 0;

        localServer.listen((request) async {
          if (request.uri.path.endsWith('pico_retry_504.binarypb')) {
            request.response.headers.contentType = ContentType.binary;
            request.response.statusCode = 200;
            request.response.add(croquiBytes);
            await request.response.close();
          } else if (request.uri.path.contains('foto_504.jpg')) {
            requisicoesFoto++;
            if (requisicoesFoto == 1) {
              // 1ª tentativa falha com 504 Gateway Timeout
              request.response.statusCode = 504;
              request.response.write('Gateway Timeout');
              await request.response.close();
            } else {
              // 2ª tentativa responde 200 OK
              request.response.statusCode = 200;
              request.response.add(imgBytes);
              await request.response.close();
            }
          }
        });

        final resumo = ResumoCroqui()
          ..id = 'pico_retry_504'
          ..nome = 'Pico Retry 504'
          ..caminhoRelativo = 'picos/pico_retry_504/pico_retry_504.binarypb'
          ..checksumSha256Croqui = croquiHash;

        final receivePort = ReceivePort();
        final args = DownloadIsolateArgs(
          newResumoBytes: resumo.writeToBuffer(),
          downloadsDirPath: tempDir.path,
          baseUrl: 'http://${localServer.address.address}:${localServer.port}',
          sendPort: receivePort.sendPort,
          timeoutDuration: const Duration(seconds: 1),
        );

        final resultCompleter = Completer<DownloadIsolateResult>();

        receivePort.listen((msg) {
          if (msg is DownloadIsolateResult) {
            resultCompleter.complete(msg);
            receivePort.close();
          }
        });

        await downloadIsolateMain(args);

        final result = await resultCompleter.future.timeout(
          const Duration(seconds: 5),
        );

        expect(result.error, isNull,
            reason: 'O download deve se recuperar do HTTP 504 na segunda tentativa');
        expect(requisicoesFoto, equals(2),
            reason: 'Deve ter realizado exatamente 2 tentativas');
        expect(result.newPicoDataBytes, isNotNull);
      },
    );

    test(
      'downloadIsolateMain deve preencher rastreamentoPilha no DownloadIsolateResult quando esgotar todas as tentativas de falha',
      () async {
        final croqui = Croqui()
          ..id = 'pico_falha_persistente'
          ..nome = 'Pico Falha Persistente'
          ..arquivosExternos.add(
            ArquivoExterno()
              ..caminho = 'foto_invalida.jpg'
              ..checksumSha256 = 'HASH_INEXISTENTE',
          );
        final croquiBytes = croqui.writeToBuffer();
        final croquiHash = sha256.convert(croquiBytes).toString();

        localServer.listen((request) async {
          if (request.uri.path.endsWith('pico_falha_persistente.binarypb')) {
            request.response.headers.contentType = ContentType.binary;
            request.response.statusCode = 200;
            request.response.add(croquiBytes);
            await request.response.close();
          } else if (request.uri.path.contains('foto_invalida.jpg')) {
            // Falha persistente com 504 em todas as requisições
            request.response.statusCode = 504;
            request.response.write('Gateway Timeout Persistente');
            await request.response.close();
          }
        });

        final resumo = ResumoCroqui()
          ..id = 'pico_falha_persistente'
          ..nome = 'Pico Falha Persistente'
          ..caminhoRelativo = 'picos/pico_falha_persistente/pico_falha_persistente.binarypb'
          ..checksumSha256Croqui = croquiHash;

        final receivePort = ReceivePort();
        final args = DownloadIsolateArgs(
          newResumoBytes: resumo.writeToBuffer(),
          downloadsDirPath: tempDir.path,
          baseUrl: 'http://${localServer.address.address}:${localServer.port}',
          sendPort: receivePort.sendPort,
          timeoutDuration: const Duration(milliseconds: 200),
        );

        final resultCompleter = Completer<DownloadIsolateResult>();

        receivePort.listen((msg) {
          if (msg is DownloadIsolateResult) {
            resultCompleter.complete(msg);
            receivePort.close();
          }
        });

        await downloadIsolateMain(args);

        final result = await resultCompleter.future.timeout(
          const Duration(seconds: 5),
        );

        expect(result.error, isNotNull);
        expect(result.rastreamentoPilha, isNotNull,
            reason: 'O resultado com erro deve conter a rastreamentoPilha do isolate');
        expect(result.rastreamentoPilha, contains('sync_isolate.dart'));
      },
    );

    test(
      'downloadIsolateMain deve reaproveitar mídia presente em temp_cache sem realizar requisição HTTP',
      () async {
        final tempCacheDir = Directory('${tempDir.path}/temp_cache')..createSync(recursive: true);
        final downloadsDir = Directory('${tempDir.path}/downloads')..createSync(recursive: true);

        final conteudoFoto = utf8.encode('bytes_da_imagem_ja_em_cache');
        final hashFoto = sha256.convert(conteudoFoto).toString();

        // Cria o arquivo já em temp_cache com a convenção <caminho>.<hash>
        final arquivoCache = File('${tempCacheDir.path}/pico_cache/foto1.jpg.$hashFoto');
        arquivoCache.parent.createSync(recursive: true);
        arquivoCache.writeAsBytesSync(conteudoFoto);

        final croqui = Croqui()
          ..id = 'pico_cache'
          ..nome = 'Pico do Cache'
          ..arquivosExternos.add(
            ArquivoExterno()
              ..caminho = 'foto1.jpg'
              ..checksumSha256 = hashFoto,
          );
        final croquiBytes = croqui.writeToBuffer();
        final croquiHash = sha256.convert(croquiBytes).toString();

        int requisicoesFoto = 0;

        localServer.listen((request) async {
          if (request.uri.path.endsWith('pico_cache.binarypb')) {
            request.response.headers.contentType = ContentType.binary;
            request.response.statusCode = 200;
            request.response.add(croquiBytes);
            await request.response.close();
          } else if (request.uri.path.contains('foto1.jpg')) {
            requisicoesFoto++;
            request.response.headers.contentType = ContentType.binary;
            request.response.statusCode = 200;
            request.response.add(conteudoFoto);
            await request.response.close();
          }
        });

        final resumo = ResumoCroqui()
          ..id = 'pico_cache'
          ..nome = 'Pico do Cache'
          ..caminhoRelativo = 'picos/pico_cache/pico_cache.binarypb'
          ..checksumSha256Croqui = croquiHash;

        final receivePort = ReceivePort();
        final args = DownloadIsolateArgs(
          newResumoBytes: resumo.writeToBuffer(),
          downloadsDirPath: downloadsDir.path,
          baseUrl: 'http://${localServer.address.address}:${localServer.port}',
          sendPort: receivePort.sendPort,
          tempCacheDirPath: tempCacheDir.path,
        );

        final resultCompleter = Completer<DownloadIsolateResult>();

        receivePort.listen((msg) {
          if (msg is DownloadIsolateResult) {
            resultCompleter.complete(msg);
            receivePort.close();
          }
        });

        await downloadIsolateMain(args);

        final result = await resultCompleter.future.timeout(
          const Duration(seconds: 5),
        );

        expect(result.error, isNull);
        // O arquivo foi copiado diretamente do temp_cache para o .tmp
        expect(
          result.filesToRename,
          containsPair(
            '${downloadsDir.path}/pico_cache/foto1.jpg.tmp',
            '${downloadsDir.path}/pico_cache/foto1.jpg',
          ),
        );
        final tmpFile = File('${downloadsDir.path}/pico_cache/foto1.jpg.tmp');
        expect(tmpFile.existsSync(), isTrue);
        expect(tmpFile.readAsBytesSync(), equals(conteudoFoto));

        // Nenhuma requisição de rede deve ter sido realizada para a foto que já estava no temp_cache
        expect(requisicoesFoto, equals(0));
      },
    );

    test(
      'downloadIsolateMain deve salvar como compilado.binarypb e agendar deleção de arquivo legado se existir',
      () async {
        final downloadsDir = Directory('${tempDir.path}/downloads')..createSync(recursive: true);
        final picoDir = Directory('${downloadsDir.path}/pico_canonico')..createSync(recursive: true);

        // Cria o arquivo legado existente no disco
        final arquivoLegado = File('${picoDir.path}/pico_canonico.binarypb');
        arquivoLegado.writeAsBytesSync([1, 2, 3]);

        final croqui = Croqui()
          ..id = 'pico_canonico'
          ..nome = 'Pico Canônico';
        final croquiBytes = croqui.writeToBuffer();
        final croquiHash = sha256.convert(croquiBytes).toString();

        localServer.listen((request) async {
          if (request.uri.path.endsWith('compilado.binarypb')) {
            request.response.headers.contentType = ContentType.binary;
            request.response.statusCode = 200;
            request.response.add(croquiBytes);
            await request.response.close();
          }
        });

        final resumo = ResumoCroqui()
          ..id = 'pico_canonico'
          ..nome = 'Pico Canônico'
          ..caminhoRelativo = 'picos/pico_canonico/compilado.binarypb'
          ..checksumSha256Croqui = croquiHash;

        final receivePort = ReceivePort();
        final args = DownloadIsolateArgs(
          newResumoBytes: resumo.writeToBuffer(),
          downloadsDirPath: downloadsDir.path,
          baseUrl: 'http://${localServer.address.address}:${localServer.port}',
          sendPort: receivePort.sendPort,
        );

        final resultCompleter = Completer<DownloadIsolateResult>();

        receivePort.listen((msg) {
          if (msg is DownloadIsolateResult) {
            resultCompleter.complete(msg);
            receivePort.close();
          }
        });

        await downloadIsolateMain(args);

        final result = await resultCompleter.future.timeout(
          const Duration(seconds: 5),
        );

        expect(result.error, isNull);
        // filesToRename deve apontar para compilado.binarypb
        expect(
          result.filesToRename,
          containsPair(
            '${downloadsDir.path}/pico_canonico/compilado.binarypb.tmp',
            '${downloadsDir.path}/pico_canonico/compilado.binarypb',
          ),
        );
        // filesToDelete deve conter o arquivo legado
        expect(
          result.filesToDelete,
          contains('${downloadsDir.path}/pico_canonico/pico_canonico.binarypb'),
        );
      },
    );

    test(
      'downloadIsolateMain deve respeitar limite maximo de 4 downloads simultaneos de midias externas',
      () async {
        final downloadsDir = Directory('${tempDir.path}/downloads')
          ..createSync(recursive: true);

        final croqui = Croqui()
          ..id = 'pico_concorrencia'
          ..nome = 'Pico Concorrencia';
        final conteudosPorNome = <String, List<int>>{};

        for (int i = 0; i < 10; i++) {
          final nome = 'foto_$i.webp';
          final bytes = utf8.encode('conteudo_foto_$i');
          conteudosPorNome[nome] = bytes;
          croqui.arquivosExternos.add(
            ArquivoExterno()
              ..caminho = nome
              ..checksumSha256 = sha256.convert(bytes).toString(),
          );
        }

        final croquiBytes = croqui.writeToBuffer();
        final croquiHash = sha256.convert(croquiBytes).toString();

        int fotosEmVoo = 0;
        int picoFotosEmVoo = 0;

        localServer.listen((request) async {
          if (request.uri.path.endsWith('compilado.binarypb')) {
            request.response.statusCode = 200;
            request.response.add(croquiBytes);
            await request.response.close();
            return;
          }
          final segmento = request.uri.pathSegments.last;
          fotosEmVoo++;
          if (fotosEmVoo > picoFotosEmVoo) {
            picoFotosEmVoo = fotosEmVoo;
          }
          await Future<void>.delayed(const Duration(milliseconds: 25));
          fotosEmVoo--;
          request.response.statusCode = 200;
          request.response.add(conteudosPorNome[segmento]!);
          await request.response.close();
        });

        final resumo = ResumoCroqui()
          ..id = 'pico_concorrencia'
          ..nome = 'Pico Concorrencia'
          ..caminhoRelativo = 'picos/pico_concorrencia/compilado.binarypb'
          ..checksumSha256Croqui = croquiHash;

        final receivePort = ReceivePort();
        final resultCompleter = Completer<DownloadIsolateResult>();
        receivePort.listen((msg) {
          if (msg is DownloadIsolateResult) {
            resultCompleter.complete(msg);
            receivePort.close();
          }
        });

        await downloadIsolateMain(
          DownloadIsolateArgs(
            newResumoBytes: resumo.writeToBuffer(),
            downloadsDirPath: downloadsDir.path,
            baseUrl: 'http://${localServer.address.address}:${localServer.port}',
            sendPort: receivePort.sendPort,
          ),
        );

        final result = await resultCompleter.future.timeout(
          const Duration(seconds: 5),
        );
        expect(result.error, isNull);
        expect(picoFotosEmVoo, equals(4));
        expect(result.filesToRename.length, equals(11)); // 1 binarypb + 10 fotos
      },
    );

    test(
      'downloadIsolateMain deve rejeitar SHA-256 divergente ou HTTP 404 sem gravar .tmp invalido e marcando teveDivergenciaIntegridade',
      () async {
        final downloadsDir = Directory('${tempDir.path}/downloads')
          ..createSync(recursive: true);

        final croqui = Croqui()
          ..id = 'pico_hash_errado'
          ..nome = 'Pico Hash Errado'
          ..arquivosExternos.add(
            ArquivoExterno()
              ..caminho = 'foto_adulterada.webp'
              ..checksumSha256 = 'hash_esperado_diferente',
          );
        final croquiBytes = croqui.writeToBuffer();
        final croquiHash = sha256.convert(croquiBytes).toString();

        int statusFoto = 200;
        localServer.listen((request) async {
          if (request.uri.path.endsWith('compilado.binarypb')) {
            request.response.statusCode = 200;
            request.response.add(croquiBytes);
            await request.response.close();
          } else {
            request.response.statusCode = statusFoto;
            if (statusFoto == 200) {
              request.response.add(utf8.encode('bytes_adulterados'));
            }
            await request.response.close();
          }
        });

        final resumo = ResumoCroqui()
          ..id = 'pico_hash_errado'
          ..nome = 'Pico Hash Errado'
          ..caminhoRelativo = 'picos/pico_hash_errado/compilado.binarypb'
          ..checksumSha256Croqui = croquiHash;

        Future<DownloadIsolateResult> executar() async {
          final receivePort = ReceivePort();
          final completer = Completer<DownloadIsolateResult>();
          receivePort.listen((msg) {
            if (msg is DownloadIsolateResult) {
              completer.complete(msg);
              receivePort.close();
            }
          });
          await downloadIsolateMain(
            DownloadIsolateArgs(
              newResumoBytes: resumo.writeToBuffer(),
              downloadsDirPath: downloadsDir.path,
              baseUrl:
                  'http://${localServer.address.address}:${localServer.port}',
              sendPort: receivePort.sendPort,
            ),
          );
          return completer.future.timeout(const Duration(seconds: 5));
        }

        final resHash = await executar();
        expect(resHash.error, isNotNull);
        expect(resHash.teveDivergenciaIntegridade, isTrue);
        expect(resHash.teveFalhaConectividade, isFalse);
        expect(
          File(
            '${downloadsDir.path}/pico_hash_errado/foto_adulterada.webp.tmp',
          ).existsSync(),
          isFalse,
        );

        statusFoto = 404;
        final res404 = await executar();
        expect(res404.error, isNotNull);
        expect(res404.teveDivergenciaIntegridade, isTrue);
        expect(res404.teveFalhaConectividade, isFalse);
      },
    );

    test(
      'downloadIsolateMain deve abortar fila restante em queda de conectividade preservando .tmp validos e marcando teveFalhaConectividade',
      () async {
        final downloadsDir = Directory('${tempDir.path}/downloads')
          ..createSync(recursive: true);

        final croqui = Croqui()
          ..id = 'pico_curto_circuito'
          ..nome = 'Pico Curto Circuito';
        final bytesFoto0 = utf8.encode('foto_0_valida');

        for (int i = 0; i < 12; i++) {
          final bytes = i == 0 ? bytesFoto0 : utf8.encode('foto_$i');
          croqui.arquivosExternos.add(
            ArquivoExterno()
              ..caminho = 'foto_$i.webp'
              ..checksumSha256 = sha256.convert(bytes).toString(),
          );
        }

        final croquiBytes = croqui.writeToBuffer();
        final croquiHash = sha256.convert(croquiBytes).toString();
        final fotosSolicitadas = <String>{};

        localServer.listen((request) async {
          if (request.uri.path.endsWith('compilado.binarypb')) {
            request.response.statusCode = 200;
            request.response.add(croquiBytes);
            await request.response.close();
            return;
          }
          final nome = request.uri.pathSegments.last;
          fotosSolicitadas.add(nome);
          if (nome == 'foto_0.webp') {
            request.response.statusCode = 200;
            request.response.add(bytesFoto0);
            await request.response.close();
          } else {
            // Simula queda de conectividade / timeout nas demais fotos em voo
            await Future<void>.delayed(const Duration(milliseconds: 250));
            request.response.statusCode = 503;
            await request.response.close();
          }
        });

        final resumo = ResumoCroqui()
          ..id = 'pico_curto_circuito'
          ..nome = 'Pico Curto Circuito'
          ..caminhoRelativo = 'picos/pico_curto_circuito/compilado.binarypb'
          ..checksumSha256Croqui = croquiHash;

        final receivePort = ReceivePort();
        final completer = Completer<DownloadIsolateResult>();
        receivePort.listen((msg) {
          if (msg is DownloadIsolateResult) {
            completer.complete(msg);
            receivePort.close();
          }
        });

        await downloadIsolateMain(
          DownloadIsolateArgs(
            newResumoBytes: resumo.writeToBuffer(),
            downloadsDirPath: downloadsDir.path,
            baseUrl: 'http://${localServer.address.address}:${localServer.port}',
            sendPort: receivePort.sendPort,
            timeoutDuration: const Duration(milliseconds: 60),
          ),
        );

        final res = await completer.future.timeout(const Duration(seconds: 5));
        expect(res.error, isNotNull);
        expect(res.teveFalhaConectividade, isTrue);
        expect(res.teveDivergenciaIntegridade, isFalse);
        // Com limite 4 e falha de rede nos workers iniciais, nao deve disparar todas as 12 fotos
        expect(fotosSolicitadas.length, lessThan(8));
        // A foto_0 que ja havia concluido permanece salva como .tmp para retomada futura
        expect(
          File(
            '${downloadsDir.path}/pico_curto_circuito/foto_0.webp.tmp',
          ).existsSync(),
          isTrue,
        );
      },
    );

    test(
      'downloadIsolateMain nao deve deletar midia real existente quando hash divergir e o download falhar',
      () async {
        final downloadsDir = Directory('${tempDir.path}/downloads')
          ..createSync(recursive: true);
        final picoDir = Directory('${downloadsDir.path}/pico_preserva_midia')
          ..createSync(recursive: true);

        // Simula cenário em que o arquivo compilado antigo está ilegível (ou não lista a mídia)
        // mas já existe uma foto real gravada em disco de versão anterior
        final compiladoAntigo = File('${picoDir.path}/compilado.binarypb');
        await compiladoAntigo.writeAsBytes([255, 255, 255, 255]);
        final midiaRealAntiga = File('${picoDir.path}/foto_capa.webp');
        final bytesMidiaAntiga = utf8.encode('bytes_midia_v1_intacta');
        await midiaRealAntiga.writeAsBytes(bytesMidiaAntiga);

        final croquiV2 = Croqui()
          ..id = 'pico_preserva_midia'
          ..nome = 'Pico Preserva Mídia'
          ..arquivosExternos.add(
            ArquivoExterno()
              ..caminho = 'foto_capa.webp'
              ..checksumSha256 = sha256
                  .convert(utf8.encode('bytes_midia_v2_nova'))
                  .toString(),
          );
        final croquiV2Bytes = croquiV2.writeToBuffer();
        final croquiV2Hash = sha256.convert(croquiV2Bytes).toString();

        localServer.listen((request) async {
          if (request.uri.path.endsWith('compilado.binarypb')) {
            request.response.statusCode = 200;
            request.response.add(croquiV2Bytes);
            await request.response.close();
            return;
          }
          // Simula falha de rede ao baixar a nova mídia
          request.response.statusCode = 503;
          await request.response.close();
        });

        final resumo = ResumoCroqui()
          ..id = 'pico_preserva_midia'
          ..nome = 'Pico Preserva Mídia'
          ..caminhoRelativo = 'picos/pico_preserva_midia/compilado.binarypb'
          ..checksumSha256Croqui = croquiV2Hash;

        final receivePort = ReceivePort();
        final completer = Completer<DownloadIsolateResult>();
        receivePort.listen((msg) {
          if (msg is DownloadIsolateResult) {
            completer.complete(msg);
            receivePort.close();
          }
        });

        await downloadIsolateMain(
          DownloadIsolateArgs(
            newResumoBytes: resumo.writeToBuffer(),
            downloadsDirPath: downloadsDir.path,
            baseUrl: 'http://${localServer.address.address}:${localServer.port}',
            sendPort: receivePort.sendPort,
            timeoutDuration: const Duration(milliseconds: 200),
          ),
        );

        final res = await completer.future.timeout(const Duration(seconds: 5));
        expect(res.error, isNotNull);
        expect(res.teveFalhaConectividade, isTrue);
        expect(
          await midiaRealAntiga.exists(),
          isTrue,
          reason:
              'Mídia real pré-existente em downloads/<picoId>/ jamais deve ser deletada antes do commit atômico',
        );
        expect(await midiaRealAntiga.readAsBytes(), equals(bytesMidiaAntiga));
        expect(await compiladoAntigo.exists(), isTrue);
      },
    );

    test(
      'downloadIsolateMain aborta imediatamente sem gravar fora de downloads/ quando picoId ou ArquivoExterno contém path traversal (../)',
      () async {
        final downloadsDir = Directory('${tempDir.path}/downloads')
          ..createSync(recursive: true);
        final sentinelaExterna = File('${tempDir.path}/alvo_protegido.webp')
          ..writeAsStringSync('intacto');

        final bytesMaliciosos = [9, 9, 9];
        final hashMalicioso = sha256.convert(bytesMaliciosos).toString();
        final croquiComTraversal = Croqui()
          ..id = 'pico_traversal'
          ..arquivosExternos.add(
            ArquivoExterno()
              ..caminho = '../../alvo_protegido.webp'
              ..checksumSha256 = hashMalicioso,
          );
        final croquiBytes = croquiComTraversal.writeToBuffer();
        final croquiHash = sha256.convert(croquiBytes).toString();

        localServer.listen((request) async {
          request.response.statusCode = 200;
          if (request.uri.path.endsWith('.binarypb')) {
            request.response.add(croquiBytes);
          } else {
            request.response.add(bytesMaliciosos);
          }
          await request.response.close();
        });

        final resumoMidiaTraversal = ResumoCroqui()
          ..id = 'pico_traversal'
          ..caminhoRelativo = 'picos/pico_traversal/compilado.binarypb'
          ..checksumSha256Croqui = croquiHash;

        final rp1 = ReceivePort();
        final c1 = Completer<DownloadIsolateResult>();
        rp1.listen((m) {
          if (m is DownloadIsolateResult) {
            c1.complete(m);
            rp1.close();
          }
        });
        await downloadIsolateMain(
          DownloadIsolateArgs(
            newResumoBytes: resumoMidiaTraversal.writeToBuffer(),
            downloadsDirPath: downloadsDir.path,
            baseUrl: 'http://${localServer.address.address}:${localServer.port}',
            sendPort: rp1.sendPort,
          ),
        );
        final res1 = await c1.future.timeout(const Duration(seconds: 5));
        expect(res1.error, isNotNull);
        expect(res1.filesToRename, isEmpty);
        expect(sentinelaExterna.readAsStringSync(), equals('intacto'));

        final resumoSlugTraversal = ResumoCroqui()
          ..id = '../shared_prefs'
          ..caminhoRelativo = 'picos/x/compilado.binarypb'
          ..checksumSha256Croqui = croquiHash;
        final rp2 = ReceivePort();
        final c2 = Completer<DownloadIsolateResult>();
        rp2.listen((m) {
          if (m is DownloadIsolateResult) {
            c2.complete(m);
            rp2.close();
          }
        });
        await downloadIsolateMain(
          DownloadIsolateArgs(
            newResumoBytes: resumoSlugTraversal.writeToBuffer(),
            downloadsDirPath: downloadsDir.path,
            baseUrl: 'http://${localServer.address.address}:${localServer.port}',
            sendPort: rp2.sendPort,
          ),
        );
        final res2 = await c2.future.timeout(const Duration(seconds: 5));
        expect(res2.error, isNotNull);
        expect(res2.filesToRename, isEmpty);
      },
    );

    test(
      'downloadIsolateMain promove thumbnail do temp_cache, degrada com aviso quando cópia do temp_cache falha, anexa &v= em URL com query e preserva rastreamentoPilha em binarypb ilegível',
      () async {
        final downloadsDir = Directory('${tempDir.path}/downloads')
          ..createSync(recursive: true);
        final tempCacheDir = Directory('${tempDir.path}/temp_cache')
          ..createSync(recursive: true);

        const picoId = 'pico_cache_thumb';
        final bytesThumb = utf8.encode('webp_thumb_bytes');
        final hashThumb = sha256.convert(bytesThumb).toString();
        final bytesMapa = utf8.encode('png_mapa_bytes');
        final hashMapa = sha256.convert(bytesMapa).toString();

        // 1. Preenche thumbnail e mapa no temp_cache
        File('${tempCacheDir.path}/thumbnails/$picoId.webp.$hashThumb')
          ..createSync(recursive: true)
          ..writeAsBytesSync(bytesThumb);
        File('${tempCacheDir.path}/$picoId/mapa.png.$hashMapa')
          ..createSync(recursive: true)
          ..writeAsBytesSync(bytesMapa);

        // Bloqueia o tmpPath de mapa.png com um diretório para forçar falha de I/O na cópia do temp_cache e fallback HTTP
        final bloqueioTmp = Directory('${downloadsDir.path}/$picoId/mapa.png.tmp')
          ..createSync(recursive: true);

        final croqui = Croqui()
          ..id = picoId
          ..nome = 'Pico Cache Thumb'
          ..arquivosExternos.addAll([
            ArquivoExterno()
              ..caminho = 'thumbnails/capa.webp'
              ..checksumSha256 = hashThumb,
            ArquivoExterno()
              ..caminho = 'mapa.png'
              ..checksumSha256 = hashMapa,
          ]);
        final croquiBytes = croqui.writeToBuffer();
        final croquiHash = sha256.convert(croquiBytes).toString();

        Uri? uriBinarypbRecebida;
        var servirBinarypbCorrompido = false;
        final bytesProtobufInvalido = <int>[0xFF, 0xFF, 0xFF, 0xFF];
        final hashProtobufInvalido =
            sha256.convert(bytesProtobufInvalido).toString();

        localServer.listen((request) async {
          if (request.uri.path.contains('compilado.binarypb')) {
            uriBinarypbRecebida = request.uri;
            request.response.statusCode = 200;
            request.response.add(
              servirBinarypbCorrompido ? bytesProtobufInvalido : croquiBytes,
            );
            await request.response.close();
            return;
          }
          if (request.uri.path.endsWith('mapa.png')) {
            if (bloqueioTmp.existsSync()) {
              bloqueioTmp.deleteSync(recursive: true);
            }
            request.response.statusCode = 200;
            request.response.add(bytesMapa);
            await request.response.close();
            return;
          }
          request.response.statusCode = 404;
          await request.response.close();
        });

        final resumo = ResumoCroqui()
          ..id = picoId
          ..caminhoRelativo = 'picos/$picoId/compilado.binarypb?token=1'
          ..checksumSha256Croqui = croquiHash;

        final rp1 = ReceivePort();
        final c1 = Completer<DownloadIsolateResult>();
        rp1.listen((m) {
          if (m is DownloadIsolateResult) {
            c1.complete(m);
            rp1.close();
          }
        });

        await downloadIsolateMain(
          DownloadIsolateArgs(
            newResumoBytes: resumo.writeToBuffer(),
            downloadsDirPath: downloadsDir.path,
            baseUrl: 'http://${localServer.address.address}:${localServer.port}',
            sendPort: rp1.sendPort,
            tempCacheDirPath: tempCacheDir.path,
          ),
        );

        final res1 = await c1.future.timeout(const Duration(seconds: 5));
        expect(res1.error, isNull);
        expect(uriBinarypbRecebida?.queryParameters['token'], equals('1'));
        expect(uriBinarypbRecebida?.queryParameters['v'], equals(croquiHash));
        expect(res1.filesToRename, hasLength(3));

        // 2. Binarypb com SHA-256 válido mas Protobuf ilegível preserva exceção e rastreamentoPilha reais
        servirBinarypbCorrompido = true;
        final resumoCorrompido = ResumoCroqui()
          ..id = 'pico_proto_invalido'
          ..caminhoRelativo = 'picos/pico_proto_invalido/compilado.binarypb'
          ..checksumSha256Croqui = hashProtobufInvalido;

        final rp2 = ReceivePort();
        final c2 = Completer<DownloadIsolateResult>();
        rp2.listen((m) {
          if (m is DownloadIsolateResult) {
            c2.complete(m);
            rp2.close();
          }
        });

        await downloadIsolateMain(
          DownloadIsolateArgs(
            newResumoBytes: resumoCorrompido.writeToBuffer(),
            downloadsDirPath: downloadsDir.path,
            baseUrl: 'http://${localServer.address.address}:${localServer.port}',
            sendPort: rp2.sendPort,
          ),
        );

        final res2 = await c2.future.timeout(const Duration(seconds: 5));
        expect(res2.error, contains('Falha ao ler dados do croqui baixado em'));
        expect(res2.error, contains('InvalidProtocolBufferException'));
        expect(res2.rastreamentoPilha, isNotNull);
        expect(res2.rastreamentoPilha, contains('NormalizadorCroqui.deBuffer'));
        expect(res2.teveDivergenciaIntegridade, isTrue);
      },
    );

    test(
      'downloadIsolateMain na faxina de recuperacao remove traducoes/*.binarypb orfas preservando compilado.binarypb e traducoes ativas',
      () async {
        final downloadsDir = Directory('${tempDir.path}/downloads')
          ..createSync(recursive: true);
        final picoDir = Directory('${downloadsDir.path}/pico_trad_orfao')
          ..createSync(recursive: true);
        final traducoesDir = Directory('${picoDir.path}/traducoes')
          ..createSync(recursive: true);

        // Cria tradução órfã e tradução válida pré-existente sem compilado.binarypb (aciona ramo else de recuperação)
        final orfaoFile = File('${traducoesDir.path}/fr.binarypb')
          ..writeAsBytesSync(utf8.encode('orfao_fr'));
        final bytesEn = PacoteTraducaoCroqui(
          croquiUid: 'CrqTrad0000001',
          idioma: 'en',
          idiomaOriginal: 'pt-BR',
        ).writeToBuffer();
        final hashEn = sha256.convert(bytesEn).toString();
        final enFile = File('${traducoesDir.path}/en.binarypb')
          ..writeAsBytesSync(bytesEn);

        final croqui = Croqui()
          ..id = 'pico_trad_orfao'
          ..uid = 'CrqTrad0000001'
          ..nome = 'Pico Traducao'
          ..idiomaOriginal = 'pt'
          ..arquivosExternos.add(
            ArquivoExterno()
              ..caminho = 'traducoes/en.binarypb'
              ..checksumSha256 = hashEn,
          );
        final croquiBytes = croqui.writeToBuffer();
        final croquiHash = sha256.convert(croquiBytes).toString();

        localServer.listen((request) async {
          if (request.uri.path.endsWith('compilado.binarypb')) {
            request.response.statusCode = 200;
            request.response.add(croquiBytes);
          } else if (request.uri.path.endsWith('traducoes/en.binarypb')) {
            request.response.statusCode = 200;
            request.response.add(bytesEn);
          } else {
            request.response.statusCode = 404;
          }
          await request.response.close();
        });

        final resumo = ResumoCroqui()
          ..id = 'pico_trad_orfao'
          ..nome = 'Pico Traducao'
          ..caminhoRelativo = 'picos/pico_trad_orfao/compilado.binarypb'
          ..checksumSha256Croqui = croquiHash;

        final receivePort = ReceivePort();
        final completer = Completer<DownloadIsolateResult>();
        receivePort.listen((msg) {
          if (msg is DownloadIsolateResult) {
            completer.complete(msg);
            receivePort.close();
          }
        });

        await downloadIsolateMain(
          DownloadIsolateArgs(
            newResumoBytes: resumo.writeToBuffer(),
            downloadsDirPath: downloadsDir.path,
            baseUrl: 'http://${localServer.address.address}:${localServer.port}',
            sendPort: receivePort.sendPort,
          ),
        );

        final res = await completer.future.timeout(const Duration(seconds: 5));
        expect(res.error, isNull);
        final paraDeletarNorm = res.filesToDelete
            .map((p) => p.replaceAll('\\', '/'))
            .toList();
        expect(
          paraDeletarNorm,
          contains(orfaoFile.path.replaceAll('\\', '/')),
        );
        expect(
          paraDeletarNorm,
          isNot(contains(enFile.path.replaceAll('\\', '/'))),
        );
        expect(
          paraDeletarNorm.any((p) => p.endsWith('/compilado.binarypb')),
          isFalse,
        );
      },
    );
  });
}
