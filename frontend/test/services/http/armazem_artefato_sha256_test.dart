// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/http/armazem_artefato_sha256.dart';
import 'package:frontend/services/http/cliente_http_aresta.dart';
import 'package:frontend/services/http/sync_rede.dart';
import '../../fakes/app_logger_fake.dart';
import '../../fakes/cliente_http_fake.dart';

void main() {
  late HttpServer servidor;
  late String urlBase;
  late Directory tempDir;
  late Future<void> Function(HttpRequest request) tratador;
  late AppLoggerFake logger;

  String hashBytes(List<int> bytes) => sha256.convert(bytes).toString();

  setUp(() async {
    logger = AppLoggerFake();
    AppLogger.instance = logger;
    tempDir = await Directory.systemTemp.createTemp('armazem_sha256_test_');
    servidor = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    urlBase = 'http://127.0.0.1:${servidor.port}';
    tratador = (req) async {
      req.response.statusCode = 404;
      await req.response.close();
    };
    servidor.listen((req) async => tratador(req));
  });

  tearDown(() async {
    await servidor.close(force: true);
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('ArmazemArtefatoSha256 - garantirOffline', () {
    test(
      'reaproveita arquivo offline ja atualizado ou copia de temp_cache sem requisicao HTTP',
      () async {
        var requisicoes = 0;
        tratador = (req) async {
          requisicoes++;
          req.response.statusCode = 500;
          await req.response.close();
        };

        final bytes = Uint8List.fromList(utf8.encode('previsao-v1'));
        final sha = hashBytes(bytes);
        final dirOffline = '${tempDir.path}/offline/cipo';
        final dirCache = '${tempDir.path}/cache/cipo';
        await Directory(dirCache).create(recursive: true);
        await File('$dirCache/previsao.binarypb.$sha').writeAsBytes(bytes);

        final armazem = ArmazemArtefatoSha256(
          network: SyncNetwork(null, Duration.zero),
        );
        final spec = EspecificacaoArtefatoSha256(
          picoId: 'cipo',
          nomeArquivo: 'previsao.binarypb',
          urlRemota: Uri.parse('$urlBase/v1/picos/cipo/previsao.binarypb'),
          checksumSha256: sha,
          diretorioOffline: dirOffline,
          diretorioCacheVolatil: dirCache,
        );

        final resPromocao = await armazem.garantirOffline(spec);
        expect(resPromocao.sucesso, isTrue);
        expect(resPromocao.jaEstavaAtualizado, isFalse);
        expect(requisicoes, equals(0));
        expect(
          await File('$dirOffline/previsao.binarypb').readAsBytes(),
          equals(bytes),
        );

        // Segunda chamada encontra arquivo offline íntegro -> no-op
        final resJaAtual = await armazem.garantirOffline(spec);
        expect(resJaAtual.sucesso, isTrue);
        expect(resJaAtual.jaEstavaAtualizado, isTrue);
        expect(requisicoes, equals(0));
      },
    );

    test(
      'baixa da CDN com ?v=<sha>, valida SHA-256 em memoria, respeita confirmarPosseAntesDoCommit e sinaliza divergencia/conectividade',
      () async {
        final bytes = Uint8List.fromList(utf8.encode('previsao-remota'));
        final sha = hashBytes(bytes);
        String? queryRecebida;
        var modo = 'ok';

        tratador = (req) async {
          queryRecebida = req.uri.query;
          if (modo == 'ok') {
            req.response.statusCode = 200;
            req.response.add(bytes);
          } else if (modo == 'hash_errado') {
            req.response.statusCode = 200;
            req.response.add(utf8.encode('bytes-corrompidos'));
          } else if (modo == '400') {
            req.response.statusCode = 400;
          } else if (modo == '404') {
            req.response.statusCode = 404;
          } else if (modo == '500') {
            req.response.statusCode = 500;
          } else if (modo == '503') {
            req.response.statusCode = 503;
          }
          await req.response.close();
        };

        final armazem = ArmazemArtefatoSha256(
          network: SyncNetwork(null, Duration.zero),
        );
        final dirOffline = '${tempDir.path}/offline/lapinha';
        final spec = EspecificacaoArtefatoSha256(
          picoId: 'lapinha',
          nomeArquivo: 'previsao.binarypb',
          urlRemota: Uri.parse('$urlBase/v1/picos/lapinha/previsao.binarypb'),
          checksumSha256: sha,
          diretorioOffline: dirOffline,
          diretorioCacheVolatil: '${tempDir.path}/cache/lapinha',
        );

        // Divergência SHA-256 não grava arquivo nem .tmp
        modo = 'hash_errado';
        final resDiv = await armazem.garantirOffline(spec);
        expect(resDiv.sucesso, isFalse);
        expect(resDiv.divergenciaIntegridade, isTrue);
        expect(await Directory(dirOffline).exists(), isFalse);

        // HTTP 400 e 404 sinalizam divergência de integridade; HTTP 500 não
        modo = '400';
        final res400 = await armazem.garantirOffline(spec);
        expect(res400.sucesso, isFalse);
        expect(res400.divergenciaIntegridade, isTrue);

        modo = '404';
        final res404 = await armazem.garantirOffline(spec);
        expect(res404.sucesso, isFalse);
        expect(res404.divergenciaIntegridade, isTrue);

        modo = '500';
        final res500 = await armazem.garantirOffline(spec);
        expect(res500.sucesso, isFalse);
        expect(res500.divergenciaIntegridade, isFalse);
        expect(res500.falhaConectividade, isFalse);

        // HTTP 503 sinaliza falha de conectividade
        modo = '503';
        final res503 = await armazem.garantirOffline(spec);
        expect(res503.sucesso, isFalse);
        expect(res503.falhaConectividade, isTrue);

        // Posse cancelada antes do commit evita arquivo zumbi
        modo = 'ok';
        final resSemPosse = await armazem.garantirOffline(
          spec,
          confirmarPosseAntesDoCommit: () async => false,
        );
        expect(resSemPosse.sucesso, isFalse);
        expect(await File('$dirOffline/previsao.binarypb').exists(), isFalse);

        // Sucesso normal
        final resOk = await armazem.garantirOffline(
          spec,
          confirmarPosseAntesDoCommit: () async => true,
        );
        expect(resOk.sucesso, isTrue);
        expect(queryRecebida, equals('v=$sha'));
        expect(
          await File('$dirOffline/previsao.binarypb').readAsBytes(),
          equals(bytes),
        );

        // removerOffline apaga a pasta completa
        await armazem.removerOffline(dirOffline);
        expect(await Directory(dirOffline).exists(), isFalse);
      },
    );
  });

  group('ArmazemArtefatoSha256 - obterComCacheOnline e salva-vidas', () {
    test(
      'resolve hierarquia offline -> temp_cache -> CDN com expurgo atomico e coalescencia em voo',
      () async {
        final bytesV1 = Uint8List.fromList(utf8.encode('binario-v1'));
        final shaV1 = hashBytes(bytesV1);
        final bytesV2 = Uint8List.fromList(utf8.encode('binario-v2'));
        final shaV2 = hashBytes(bytesV2);
        var requisicoes = 0;
        var respostaAtual = bytesV1;

        tratador = (req) async {
          requisicoes++;
          await Future<void>.delayed(const Duration(milliseconds: 25));
          req.response.statusCode = 200;
          req.response.add(respostaAtual);
          await req.response.close();
        };

        final armazem = ArmazemArtefatoSha256(
          network: SyncNetwork(null, Duration.zero),
        );
        final dirOffline = '${tempDir.path}/off_online/bau';
        final dirCache = '${tempDir.path}/cache_online/bau';

        final specV1 = EspecificacaoArtefatoSha256(
          picoId: 'bau',
          nomeArquivo: 'previsao.binarypb',
          urlRemota: Uri.parse('$urlBase/v1/picos/bau/previsao.binarypb'),
          checksumSha256: shaV1,
          diretorioOffline: dirOffline,
          diretorioCacheVolatil: dirCache,
        );

        // Duas chamadas concorrentes coalescem em 1 única requisição HTTP
        final resultados = await Future.wait([
          armazem.obterComCacheOnline(specV1),
          armazem.obterComCacheOnline(specV1),
        ]);
        expect(requisicoes, equals(1));
        expect(resultados[0]!.origem, equals(OrigemLeituraArtefato.redeCdn));
        expect(resultados[0]!.bytes, equals(bytesV1));
        expect(resultados[1]!.bytes, equals(bytesV1));

        // Nova leitura com mesmo hash vem direto do temp_cache (0 HTTP)
        final resCache = await armazem.obterComCacheOnline(specV1);
        expect(requisicoes, equals(1));
        expect(resCache!.origem, equals(OrigemLeituraArtefato.cacheVolatil));

        // Nova versão expurga o hash anterior após rename atômico
        respostaAtual = bytesV2;
        final specV2 = EspecificacaoArtefatoSha256(
          picoId: 'bau',
          nomeArquivo: 'previsao.binarypb',
          urlRemota: Uri.parse('$urlBase/v1/picos/bau/previsao.binarypb'),
          checksumSha256: shaV2,
          diretorioOffline: dirOffline,
          diretorioCacheVolatil: dirCache,
        );
        final resV2 = await armazem.obterComCacheOnline(specV2);
        expect(resV2!.origem, equals(OrigemLeituraArtefato.redeCdn));
        expect(resV2.checksumEfetivo, equals(shaV2));
        expect(await File('$dirCache/previsao.binarypb.$shaV1').exists(), isFalse);
        expect(await File('$dirCache/previsao.binarypb.$shaV2').exists(), isTrue);

        // Existindo arquivo offline com o hash vigente, prioriza offline
        await Directory(dirOffline).create(recursive: true);
        await File('$dirOffline/previsao.binarypb').writeAsBytes(bytesV2);
        final resOffline = await armazem.obterComCacheOnline(specV2);
        expect(resOffline!.origem, equals(OrigemLeituraArtefato.offline));
      },
    );

    test(
      'protege salva-vidas contra portal cativo (validarBytes falha) e queda de rede',
      () async {
        final bytesValidos = Uint8List.fromList(utf8.encode('VALIDO_PROTO'));
        final shaValido = hashBytes(bytesValidos);
        final bytesPortal = Uint8List.fromList(utf8.encode('<html>Login Wi-Fi</html>'));
        final shaNovo = hashBytes(utf8.encode('NOVO_PROTO'));

        var retornarPortal = true;
        tratador = (req) async {
          if (retornarPortal) {
            req.response.statusCode = 200;
            req.response.add(bytesPortal);
          } else {
            req.response.statusCode = 503;
          }
          await req.response.close();
        };

        final dirCache = '${tempDir.path}/cache_portal/cipo';
        await Directory(dirCache).create(recursive: true);
        await File('$dirCache/previsao.binarypb.$shaValido').writeAsBytes(bytesValidos);

        final armazem = ArmazemArtefatoSha256(
          network: SyncNetwork(null, Duration.zero),
        );
        final spec = EspecificacaoArtefatoSha256(
          picoId: 'cipo',
          nomeArquivo: 'previsao.binarypb',
          urlRemota: Uri.parse('$urlBase/v1/picos/cipo/previsao.binarypb'),
          checksumSha256: shaNovo,
          diretorioOffline: '${tempDir.path}/off_portal/cipo',
          diretorioCacheVolatil: dirCache,
        );

        void validarProto(Uint8List b) {
          if (!utf8.decode(b, allowMalformed: true).startsWith('VALIDO')) {
            throw const FormatException('Portal cativo HTML rejeitado');
          }
        }

        // Portal cativo rejeitado por validarBytes -> preserva cache antigo e devolve salvaVidasCache
        final resPortal = await armazem.obterComCacheOnline(
          spec,
          validarBytes: validarProto,
        );
        expect(resPortal, isNotNull);
        expect(resPortal!.origem, equals(OrigemLeituraArtefato.salvaVidasCache));
        expect(resPortal.bytes, equals(bytesValidos));
        expect(resPortal.checksumEfetivo, equals(shaValido));
        expect(
          await File('$dirCache/previsao.binarypb.$shaValido').exists(),
          isTrue,
        );
        expect(logger.recordedErrors, isNotEmpty);

        // Falha de rede 503 -> também usa salvaVidasCache
        retornarPortal = false;
        final resOffline = await armazem.obterComCacheOnline(
          spec,
          validarBytes: validarProto,
        );
        expect(resOffline!.origem, equals(OrigemLeituraArtefato.salvaVidasCache));
        expect(resOffline.bytes, equals(bytesValidos));

        // Payload online com SHA-256 divergente (mesmo sendo payload sintaticamente válido!)
        // deve ser rejeitado antes de gravar/expurgar temp_cache, preservando salvaVidasCache e registrando aviso + erro.
        logger.recordedWarnings.clear();
        logger.recordedErrors.clear();
        final bytesStaleValidos = Uint8List.fromList(utf8.encode('VALIDO_STALE'));
        tratador = (req) async {
          req.response
            ..statusCode = 200
            ..add(bytesStaleValidos);
          await req.response.close();
        };
        final resShaDivergente = await armazem.obterComCacheOnline(
          spec,
          validarBytes: validarProto,
        );
        expect(resShaDivergente!.origem, equals(OrigemLeituraArtefato.salvaVidasCache));
        expect(resShaDivergente.bytes, equals(bytesValidos));
        expect(
          await File('$dirCache/previsao.binarypb.$shaValido').exists(),
          isTrue,
        );
        expect(
          logger.recordedWarnings.any((w) => w.contains('Divergência de SHA-256 online')),
          isTrue,
        );
        expect(logger.recordedErrors, isNotEmpty);

        // Payload online com SHA-256 correspondente mas rejeitado por validarBytes também preserva salvaVidasCache
        final bytesInvalidosComShaBate = Uint8List.fromList(utf8.encode('INVALIDO_PROTO'));
        final shaInvalido = hashBytes(bytesInvalidosComShaBate);
        tratador = (req) async {
          req.response
            ..statusCode = 200
            ..add(bytesInvalidosComShaBate);
          await req.response.close();
        };
        final resValidarFalha = await armazem.obterComCacheOnline(
          EspecificacaoArtefatoSha256(
            picoId: 'cipo',
            nomeArquivo: 'previsao.binarypb',
            urlRemota: Uri.parse('$urlBase/v1/picos/cipo/previsao.binarypb'),
            checksumSha256: shaInvalido,
            diretorioOffline: '${tempDir.path}/off_portal/cipo',
            diretorioCacheVolatil: dirCache,
          ),
          validarBytes: validarProto,
        );
        expect(resValidarFalha!.origem, equals(OrigemLeituraArtefato.salvaVidasCache));
        expect(resValidarFalha.bytes, equals(bytesValidos));

        // Cache volátil com SHA-256 íntegro mas rejeitado por validarBytes (ex.: shardId errado) cai para rede/salva-vidas
        await File('$dirCache/previsao.binarypb.$shaInvalido')
            .writeAsBytes(bytesInvalidosComShaBate);
        tratador = (req) async {
          req.response.statusCode = 503;
          await req.response.close();
        };
        final resCacheRejeitadoValidar = await armazem.obterComCacheOnline(
          EspecificacaoArtefatoSha256(
            picoId: 'cipo',
            nomeArquivo: 'previsao.binarypb',
            urlRemota: Uri.parse('$urlBase/v1/picos/cipo/previsao.binarypb'),
            checksumSha256: shaInvalido,
            diretorioOffline: '${tempDir.path}/off_portal/cipo',
            diretorioCacheVolatil: dirCache,
          ),
          validarBytes: validarProto,
        );
        expect(resCacheRejeitadoValidar!.origem, equals(OrigemLeituraArtefato.salvaVidasCache));
        expect(resCacheRejeitadoValidar.bytes, equals(bytesValidos));
      },
    );
  });

  group('ArmazemArtefatoSha256 - sincronizarLoteOffline e baixarParaTmpValidado', () {
    test(
      'executa lote offline com curto-circuito em falha de conectividade e retoma .tmp valido',
      () async {
        final bytes = Uint8List.fromList([1, 2, 3, 4]);
        final sha = hashBytes(bytes);

        var chamadas = 0;
        final clienteOffline = ClienteHttpAresta.paraTestes(
          ClienteHttpFake.comRequisicao((_) async {
            chamadas++;
            throw const SocketException('Sem sinal');
          }),
        );
        final armazem = ArmazemArtefatoSha256(
          network: SyncNetwork(clienteOffline, Duration.zero),
        );

        // Lote com 6 itens falha conectividade e aborta fila restante
        final specs = List.generate(
          6,
          (i) => EspecificacaoArtefatoSha256(
            picoId: 'p$i',
            nomeArquivo: 'previsao.binarypb',
            urlRemota: Uri.parse('$urlBase/v1/picos/p$i/previsao.binarypb'),
            checksumSha256: sha,
            diretorioOffline: '${tempDir.path}/lote/p$i',
            diretorioCacheVolatil: '${tempDir.path}/lote_cache/p$i',
          ),
        );

        final resLote = await armazem.sincronizarLoteOffline(specs);
        expect(resLote.teveFalhaConectividade, isTrue);
        expect(resLote.falhas, isNotEmpty);
        expect(chamadas, lessThan(18));

        // baixarParaTmpValidado retoma .tmp existente sem ir na rede
        final tmpPath = '${tempDir.path}/retomada/thumb.webp.tmp';
        await File(tmpPath).parent.create(recursive: true);
        await File(tmpPath).writeAsBytes(bytes);
        final chamadasAntes = chamadas;
        final resTmp = await armazem.baixarParaTmpValidado(
          fileUrl: '$urlBase/thumbnails/a.webp',
          tmpFilePath: tmpPath,
          expectedHash: sha,
        );
        expect(resTmp.sucesso, isTrue);
        expect(chamadas, equals(chamadasAntes));

        // baixarParaTmpValidado com query existente na URL anexa &v=<sha> e trata erro de I/O no disco
        final armazemReal = ArmazemArtefatoSha256(
          network: SyncNetwork(ClienteHttpAresta.instancia, Duration.zero),
        );
        String? urlRecebidaQuery;
        tratador = (req) async {
          urlRecebidaQuery = req.uri.toString();
          req.response
            ..statusCode = 200
            ..add(bytes);
          await req.response.close();
        };
        final resComQuery = await armazemReal.baixarParaTmpValidado(
          fileUrl: '$urlBase/thumbnails/a.webp?origem=teste',
          tmpFilePath: '${tempDir.path}/com_query/thumb.webp.tmp',
          expectedHash: sha,
        );
        expect(resComQuery.sucesso, isTrue);
        expect(urlRecebidaQuery, contains('origem=teste&v=$sha'));

        // Bloqueia caminho pai com arquivo regular para acionar catch de I/O em baixarParaTmpValidado e garantirOffline
        final bloqueioArquivo = File('${tempDir.path}/arquivo_bloqueador');
        await bloqueioArquivo.writeAsBytes([0]);
        final resIoTmp = await armazemReal.baixarParaTmpValidado(
          fileUrl: '$urlBase/thumbnails/a.webp',
          tmpFilePath: '${bloqueioArquivo.path}/impossivel.tmp',
          expectedHash: sha,
        );
        expect(resIoTmp.sucesso, isFalse);

        final specIoBloqueado = EspecificacaoArtefatoSha256(
          picoId: 'p_io',
          nomeArquivo: 'previsao.binarypb',
          urlRemota: Uri.parse('$urlBase/v1/picos/p_io/previsao.binarypb'),
          checksumSha256: sha,
          diretorioOffline: bloqueioArquivo.path,
          diretorioCacheVolatil: '${tempDir.path}/cache_io/p_io',
        );
        final resIoOffline = await armazemReal.garantirOffline(specIoBloqueado);
        expect(resIoOffline.sucesso, isFalse);

        // garantirOffline aborta promoção do cache volátil quando confirmarPosseAntesDoCommit retorna false
        final dirCachePosse = '${tempDir.path}/cache_posse/p1';
        await armazemReal.salvarEmCacheVolatil(
          diretorioCache: dirCachePosse,
          nomeArquivo: 'previsao.binarypb',
          bytes: bytes,
          checksumSha256: sha,
        );
        final resSemPosse = await armazemReal.garantirOffline(
          EspecificacaoArtefatoSha256(
            picoId: 'p1',
            nomeArquivo: 'previsao.binarypb',
            urlRemota: Uri.parse('$urlBase/v1/picos/p1/previsao.binarypb'),
            checksumSha256: sha,
            diretorioOffline: '${tempDir.path}/off_sem_posse/p1',
            diretorioCacheVolatil: dirCachePosse,
          ),
          confirmarPosseAntesDoCommit: () async => false,
        );
        expect(resSemPosse.sucesso, isFalse);

        // obterComCacheOnline: cache volátil corrompido (rejeitado por validarBytes) cai para rede;
        // e arquivo offline desatualizado serve de último salva-vidas quando rede e temp_cache falham.
        final dirOffFallback = '${tempDir.path}/off_fallback/p2';
        final dirCacheCorrupto = '${tempDir.path}/cache_corrupto/p2';
        final bytesAntigos = Uint8List.fromList([9, 8, 7]);
        await Directory(dirOffFallback).create(recursive: true);
        await File('$dirOffFallback/previsao.binarypb')
            .writeAsBytes(bytesAntigos);
        await armazemReal.salvarEmCacheVolatil(
          diretorioCache: dirCacheCorrupto,
          nomeArquivo: 'previsao.binarypb',
          bytes: Uint8List.fromList([0xFF]),
          checksumSha256: sha,
        );
        tratador = (req) async {
          req.response.statusCode = 500;
          await req.response.close();
        };
        final resFallbackOffline = await armazemReal.obterComCacheOnline(
          EspecificacaoArtefatoSha256(
            picoId: 'p2',
            nomeArquivo: 'previsao.binarypb',
            urlRemota: Uri.parse('$urlBase/v1/picos/p2/previsao.binarypb'),
            checksumSha256: sha,
            diretorioOffline: dirOffFallback,
            diretorioCacheVolatil: dirCacheCorrupto,
          ),
          validarBytes: (b) {
            if (b.length == 1 && b.first == 0xFF) {
              throw const FormatException('Cache corrompido');
            }
          },
        );
        expect(resFallbackOffline, isNotNull);
        expect(resFallbackOffline!.origem, equals(OrigemLeituraArtefato.offline));
        expect(resFallbackOffline.bytes, equals(bytesAntigos));

        // obterComCacheOnline sem checksum conhecido (modo offline sem índice)
        // lê o arquivo offline existente e calcula o SHA-256 efetivo.
        final resSemChecksum = await armazemReal.obterComCacheOnline(
          EspecificacaoArtefatoSha256(
            picoId: 'p2',
            nomeArquivo: 'previsao.binarypb',
            urlRemota: Uri.parse('$urlBase/v1/picos/p2/previsao.binarypb'),
            checksumSha256: '',
            diretorioOffline: dirOffFallback,
            diretorioCacheVolatil: dirCacheCorrupto,
          ),
        );
        expect(resSemChecksum, isNotNull);
        expect(resSemChecksum!.origem, equals(OrigemLeituraArtefato.offline));
        expect(resSemChecksum.checksumEfetivo, equals(hashBytes(bytesAntigos)));

        // sincronizarLoteOffline classifica itens já íntegros em jaAtualizados
        final dirOffLote = '${tempDir.path}/off_lote_ja_atualizado/p1';
        await Directory(dirOffLote).create(recursive: true);
        await File('$dirOffLote/previsao.binarypb').writeAsBytes(bytes);
        final resLoteMisto = await armazemReal.sincronizarLoteOffline(
          <EspecificacaoArtefatoSha256>[
            EspecificacaoArtefatoSha256(
              picoId: 'p1',
              nomeArquivo: 'previsao.binarypb',
              urlRemota: Uri.parse('$urlBase/v1/picos/p1/previsao.binarypb'),
              checksumSha256: sha,
              diretorioOffline: dirOffLote,
              diretorioCacheVolatil: '${tempDir.path}/cache_lote/p1',
            ),
          ],
        );
        expect(resLoteMisto.jaAtualizados, contains('p1/previsao.binarypb'));
        expect(resLoteMisto.atualizados, isEmpty);
        expect(resLoteMisto.falhas, isEmpty);

        // salvarEmCacheVolatil limpa .tmp órfão quando rename falha (destino é diretório)
        final dirCacheErro = Directory('${tempDir.path}/cache_erro_rename');
        await Directory('${dirCacheErro.path}/previsao.binarypb.$sha')
            .create(recursive: true);
        await expectLater(
          armazemReal.salvarEmCacheVolatil(
            diretorioCache: dirCacheErro.path,
            nomeArquivo: 'previsao.binarypb',
            bytes: bytes,
            checksumSha256: sha,
          ),
          throwsA(isA<FileSystemException>()),
        );
        expect(
          dirCacheErro.listSync().where((e) => e.path.endsWith('.tmp')),
          isEmpty,
        );

        // Expurgo tolera PathNotFoundException concorrente registrando logAviso (sem catch silencioso)
        final dirCacheConc = Directory('${tempDir.path}/cache_concorrente')
          ..createSync(recursive: true);
        final legadoConc = File('${dirCacheConc.path}/legado_obsoleto.bin');
        await legadoConc.writeAsBytes([1, 2]);
        await armazemReal.salvarEmCacheVolatil(
          diretorioCache: dirCacheConc.path,
          nomeArquivo: 'previsao.binarypb',
          bytes: bytes,
          checksumSha256: sha,
          deveExpurgarLegado: (name) {
            if (name == 'legado_obsoleto.bin' && legadoConc.existsSync()) {
              legadoConc.deleteSync();
              return true;
            }
            return false;
          },
        );
        expect(
          logger.recordedWarnings.any(
            (l) => l.contains('já removida concorrentemente'),
          ),
          isTrue,
        );
      },
    );

    test(
      'baixarParaTmpValidado deve registrar logs em portugues refletindo conectividade, status HTTP e divergencia de SHA-256 sem texto legado',
      () async {
        // 1. Falha de conectividade -> apenas logAviso em português (zero logError, sem "(null returned)")
        final clienteOffline = ClienteHttpAresta.paraTestes(
          ClienteHttpFake.comRequisicao((_) async => throw const SocketException('Sem rede')),
        );
        final armazemOffline = ArmazemArtefatoSha256(
          network: SyncNetwork(clienteOffline, Duration.zero),
        );
        final resOffline = await armazemOffline.baixarParaTmpValidado(
          fileUrl: '$urlBase/thumbnails/offline.webp',
          tmpFilePath: '${tempDir.path}/logs_pt/offline.webp.tmp',
          expectedHash: hashBytes([1, 2, 3]),
        );
        expect(resOffline.sucesso, isFalse);
        expect(resOffline.falhaConectividade, isTrue);
        expect(logger.recordedErrors, isEmpty);
        expect(
          logger.recordedWarnings.any(
            (w) => w.contains('Falha de conectividade ao baixar'),
          ),
          isTrue,
        );
        expect(
          logger.recordedWarnings.any((w) => w.contains('null returned')),
          isFalse,
        );

        // 2. Erro definitivo do servidor (HTTP 404) -> aviso contextual com status HTTP em português
        logger.recordedWarnings.clear();
        logger.recordedErrors.clear();
        tratador = (req) async {
          req.response.statusCode = 404;
          await req.response.close();
        };
        final armazemReal = ArmazemArtefatoSha256(
          network: SyncNetwork(ClienteHttpAresta.instancia, Duration.zero),
        );
        final res404 = await armazemReal.baixarParaTmpValidado(
          fileUrl: '$urlBase/thumbnails/ausente.webp',
          tmpFilePath: '${tempDir.path}/logs_pt/ausente.webp.tmp',
          expectedHash: hashBytes([4, 5, 6]),
        );
        expect(res404.sucesso, isFalse);
        expect(res404.divergenciaIntegridade, isTrue);
        expect(
          logger.recordedWarnings.any(
            (w) => w.contains('Falha ao baixar') && w.contains('HTTP 404'),
          ),
          isTrue,
        );
        expect(
          logger.recordedWarnings.any((w) => w.contains('null returned')),
          isFalse,
        );

        // 3. Divergência de SHA-256 -> logError em português
        logger.recordedWarnings.clear();
        logger.recordedErrors.clear();
        tratador = (req) async {
          req.response
            ..statusCode = 200
            ..add([9, 9, 9]);
          await req.response.close();
        };
        final resHash = await armazemReal.baixarParaTmpValidado(
          fileUrl: '$urlBase/thumbnails/corrompida.webp',
          tmpFilePath: '${tempDir.path}/logs_pt/corrompida.webp.tmp',
          expectedHash: hashBytes([1, 2, 3]),
        );
        expect(resHash.sucesso, isFalse);
        expect(resHash.divergenciaIntegridade, isTrue);
        expect(
          logger.recordedErrors.any(
            (e) => (e['contextMessage'] as String).contains(
              'Divergência de SHA-256',
            ),
          ),
          isTrue,
        );

        // 4. calcularSha256Seguro delega payloads >= 64 KiB para Isolate.run e mantém exatidão em ambos os limiares
        final pequeno = Uint8List.fromList(List<int>.filled(64, 7));
        final grande = Uint8List.fromList(
          List<int>.generate(
            ArmazemArtefatoSha256.limiarIsolateSha256Bytes,
            (i) => i % 251,
          ),
        );
        expect(
          await ArmazemArtefatoSha256.calcularSha256Seguro(pequeno),
          equals(hashBytes(pequeno)),
        );
        expect(
          await ArmazemArtefatoSha256.calcularSha256Seguro(grande),
          equals(hashBytes(grande)),
        );
      },
    );
  });
}
