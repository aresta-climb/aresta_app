// SPDX-FileCopyrightText: Copyright (C) 2026 Aresta Climb Contributors
// SPDX-License-Identifier: MPL-2.0

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:frontend/aresta_api/proto/generated/dinamico.pb.dart';
import 'package:frontend/constants/constantes_rede.dart';
import 'package:frontend/services/firebase/app_logger.dart';
import 'package:frontend/services/http/armazem_artefato_sha256.dart';
import 'package:frontend/services/http/buscador_indice_etag.dart';
import 'package:frontend/services/http/cliente_http_aresta.dart';
import 'package:frontend/services/http/sync_armazenamento.dart';
import 'package:frontend/services/http/sync_dinamico_service.dart';
import 'package:frontend/services/http/sync_rede.dart';
import '../../fakes/app_logger_fake.dart';
import '../../fakes/cliente_http_fake.dart';

Uint8List _criarPrevisaoBytes(String picoId, {String geradoEm = '2026-12-19T14:00:00Z', double tempC = 22.0}) {
  final previsao = PrevisaoPicoDetalhada(
    picoId: picoId,
    geradoEm: geradoEm,
    series: [
      SeriePrevisaoFonte(
        fonteId: 'open_meteo_ecmwf',
        nomeFonte: 'ECMWF',
        coletadoEm: geradoEm,
        rodadaModeloUtc: '2026-12-19T12:00:00Z',
        inicioUtc: '2026-12-19T12:00:00Z',
        passoHoras: 1,
        horizonteHoras: 24,
        resolucaoNativaHoras: 1,
        tempC: [tempC, double.nan],
        chuvaMm: [0.0, 1.5],
        codigoWmo: [0, -1],
      ),
    ],
  );
  return Uint8List.fromList(previsao.writeToBuffer());
}

Uint8List _criarIndiceBytes({
  String geradoEm = '2026-12-19T14:30:00Z',
  required Map<String, ({String caminhoRelativo, String sha256})> previsoesPorPico,
}) {
  final resumos = previsoesPorPico.entries.map((entry) {
    return ResumoDinamicoPico(
      picoId: entry.key,
      atualizadoEm: geradoEm,
      alertaInmetMaximo: NivelAlertaInmet_Enum.NENHUM,
      arquivos: [
        ArtefatoDinamicoPico(
          tipo: TipoArtefatoDinamico_Enum.PREVISAO,
          caminhoRelativo: entry.value.caminhoRelativo,
          checksumSha256: entry.value.sha256,
        ),
      ],
    );
  }).toList();

  final indice = IndiceDinamico(
    geradoEm: geradoEm,
    resumosPicos: resumos,
    saudeFontes: [
      SaudeFonteDinamica(
        fonteId: 'rainviewer',
        status: StatusSaudeFonteDinamica_Enum.OK,
        verificadoEm: geradoEm,
      ),
    ],
  );
  return Uint8List.fromList(indice.writeToBuffer());
}

Future<void> _criarPicoOficialBaixado(Directory dirDocs, String picoId) async {
  final dir = Directory('${dirDocs.path}/downloads/$picoId');
  await dir.create(recursive: true);
  await File('${dir.path}/compilado.binarypb').writeAsBytes([1, 2, 3]);
}

void main() {
  late Directory dirDocs;
  late Directory dirTemp;
  late HttpServer server;
  late DateTime agoraSimulado;

  setUp(() async {
    AppLogger.instance = AppLoggerFake();
    dirDocs = await Directory.systemTemp.createTemp('aresta_dyn_docs_');
    dirTemp = await Directory.systemTemp.createTemp('aresta_dyn_temp_');
    agoraSimulado = DateTime.utc(2026, 12, 19, 14, 30);
  });

  tearDown(() async {
    if (await dirDocs.exists()) await dirDocs.delete(recursive: true);
    if (await dirTemp.exists()) await dirTemp.delete(recursive: true);
  });

  SyncDinamicoService criarServico({
    required Uri uriBase,
    Duration intervalo = const Duration(minutes: 10),
    Future<bool> Function()? redeDesabilitada,
  }) {
    final storage = const SyncStorage();
    final network = SyncNetwork(
      ClienteHttpAresta.instancia,
      Duration.zero,
    );
    return SyncDinamicoService(
      uriBase: uriBase,
      buscadorIndice: BuscadorIndiceEtag(
        client: ClienteHttpAresta.instancia,
        retryDelay: Duration.zero,
      ),
      armazemArtefato: ArmazemArtefatoSha256(
        storage: storage,
        network: network,
      ),
      storage: storage,
      obterDiretorioDocumentos: () async => dirDocs,
      obterDiretorioTemporario: () async => dirTemp,
      relogio: () => agoraSimulado,
      intervaloSincronizacao: intervalo,
      redeDesabilitada: redeDesabilitada,
    );
  }

  group('SyncDinamicoService', () {
    test(
      'sincroniza índice com ETag, baixa apenas picos oficiais de downloads/, ignora Modo Experimental e respeita TTL/304',
      () async {
        final prevCipo = _criarPrevisaoBytes('cipo');
        final shaCipo = sha256.convert(prevCipo).toString();
        final prevUrca = _criarPrevisaoBytes('urca');
        final shaUrca = sha256.convert(prevUrca).toString();
        final indiceBytes = _criarIndiceBytes(
          previsoesPorPico: {
            'cipo': (
              caminhoRelativo: 'v1/picos/cipo/previsao.binarypb',
              sha256: shaCipo,
            ),
            'urca': (
              caminhoRelativo: 'v1/picos/urca/previsao.binarypb',
              sha256: shaUrca,
            ),
          },
        );

        // Cria pico oficial "cipo" em downloads/, pasta thumbnails (deve ser ignorada)
        // e prévia em Modo Experimental "urca" (deve ser ignorada na descoberta oficial).
        await _criarPicoOficialBaixado(dirDocs, 'cipo');
        await Directory('${dirDocs.path}/downloads/thumbnails')
            .create(recursive: true);
        final dirExp =
            Directory('${dirDocs.path}/experimental_preview/downloads/urca');
        await dirExp.create(recursive: true);
        await File('${dirExp.path}/compilado.binarypb').writeAsBytes([9, 9]);

        var requisicoesIndice = 0;
        var requisicoesCipo = 0;
        var requisicoesUrca = 0;
        String? ultimoIfNoneMatch;

        server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((req) async {
          if (req.uri.path == '/v1/indice.binarypb') {
            requisicoesIndice++;
            ultimoIfNoneMatch = req.headers.value('if-none-match');
            if (ultimoIfNoneMatch == '"etag-v1"') {
              req.response
                ..statusCode = HttpStatus.notModified
                ..headers.set('etag', '"etag-v1"');
              await req.response.close();
              return;
            }
            req.response
              ..statusCode = HttpStatus.ok
              ..headers.set('etag', '"etag-v1"')
              ..add(indiceBytes);
            await req.response.close();
          } else if (req.uri.path == '/v1/picos/cipo/previsao.binarypb') {
            requisicoesCipo++;
            req.response
              ..statusCode = HttpStatus.ok
              ..add(prevCipo);
            await req.response.close();
          } else if (req.uri.path == '/v1/picos/urca/previsao.binarypb') {
            requisicoesUrca++;
            req.response
              ..statusCode = HttpStatus.ok
              ..add(prevUrca);
            await req.response.close();
          } else {
            req.response.statusCode = HttpStatus.notFound;
            await req.response.close();
          }
        });

        final servico = criarServico(
          uriBase: Uri.parse('http://127.0.0.1:${server.port}'),
        );
        addTearDown(servico.dispose);

        var notificacoes = 0;
        servico.addListener(() => notificacoes++);

        final res1 = await servico.sincronizar();
        expect(res1.sucesso, isTrue);
        expect(res1.indiceAtualizado, isTrue);
        expect(res1.artefatosAtualizados, equals(1));
        expect(servico.ultimaSincronizacaoEm, equals(agoraSimulado));
        expect(servico.uriBase.port, equals(server.port));
        expect(requisicoesIndice, equals(1));
        expect(requisicoesCipo, equals(1));
        expect(requisicoesUrca, equals(0));
        expect(notificacoes, equals(1));
        expect(servico.indiceAtual, isNotNull);
        expect(servico.etagAtual, equals('"etag-v1"'));
        expect(servico.resumosPorPico.keys, containsAll(['cipo', 'urca']));
        expect(
          await File('${dirDocs.path}/dinamico/indice.binarypb').exists(),
          isTrue,
        );
        expect(
          await File('${dirDocs.path}/dinamico/indice.binarypb.etag')
              .readAsString(),
          equals('"etag-v1"'),
        );
        expect(
          await File('${dirDocs.path}/dinamico/picos/cipo/previsao.binarypb')
              .exists(),
          isTrue,
        );
        expect(
          await File('${dirDocs.path}/dinamico/picos/urca/previsao.binarypb')
              .exists(),
          isFalse,
        );

        // Dentro da janela de TTL (10 min): chamada não forçada é no-op sem bater na rede
        agoraSimulado = agoraSimulado.add(const Duration(minutes: 5));
        final resTtl = await servico.sincronizar();
        expect(resTtl.sucesso, isTrue);
        expect(resTtl.ignoradoPorTtl, isTrue);
        expect(requisicoesIndice, equals(1));

        // Após vencer TTL (11 min): envia If-None-Match -> 304 -> Fase 2 verifica integridade sem baixar novamente
        agoraSimulado = agoraSimulado.add(const Duration(minutes: 6));
        final res304 = await servico.sincronizar();
        expect(res304.sucesso, isTrue);
        expect(res304.indiceAtualizado, isFalse);
        expect(ultimoIfNoneMatch, equals('"etag-v1"'));
        expect(requisicoesIndice, equals(2));
        expect(requisicoesCipo, equals(1));

        // Mesmo em HTTP 304, se um artefato offline oficial sumiu do disco, a Fase 2 o retoma!
        await File('${dirDocs.path}/dinamico/picos/cipo/previsao.binarypb')
            .delete();
        agoraSimulado = agoraSimulado.add(const Duration(minutes: 11));
        final res304Retomada = await servico.sincronizar();
        expect(res304Retomada.sucesso, isTrue);
        expect(res304Retomada.artefatosAtualizados, equals(1));
        expect(requisicoesIndice, equals(3));
        expect(requisicoesCipo, equals(2));
        expect(
          await File('${dirDocs.path}/dinamico/picos/cipo/previsao.binarypb')
              .exists(),
          isTrue,
        );
      },
    );

    test(
      'retenta 1x com forceBypassCache e sem If-None-Match quando há divergência de SHA-256 ou 404 na Fase 2',
      () async {
        final prevV1 = _criarPrevisaoBytes('cipo', tempC: 20.0);
        final shaV1 = sha256.convert(prevV1).toString();
        final prevV2 = _criarPrevisaoBytes('cipo', tempC: 26.0);
        final shaV2 = sha256.convert(prevV2).toString();

        final indiceV1 = _criarIndiceBytes(
          geradoEm: '2026-12-19T14:00:00Z',
          previsoesPorPico: {
            'cipo': (
              caminhoRelativo: 'v1/picos/cipo/previsao.binarypb',
              sha256: shaV1,
            ),
          },
        );
        final indiceV2 = _criarIndiceBytes(
          geradoEm: '2026-12-19T14:10:00Z',
          previsoesPorPico: {
            'cipo': (
              caminhoRelativo: 'v1/picos/cipo/previsao.binarypb',
              sha256: shaV2,
            ),
          },
        );

        await _criarPicoOficialBaixado(dirDocs, 'cipo');

        var chamadasIndice = 0;
        final ifNoneMatchRecebidos = <String?>[];
        final queriesBypassRecebidas = <bool>[];

        server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((req) async {
          if (req.uri.path == '/v1/indice.binarypb') {
            chamadasIndice++;
            ifNoneMatchRecebidos.add(req.headers.value('if-none-match'));
            queriesBypassRecebidas.add(req.uri.queryParameters.containsKey('t'));
            // 1ª chamada serve índice V1 (desatualizado em relação ao arquivo V2 no R2)
            // 2ª chamada (retry sem If-None-Match + forceBypassCache) serve índice V2
            req.response
              ..statusCode = HttpStatus.ok
              ..headers.set('etag', chamadasIndice == 1 ? '"e1"' : '"e2"')
              ..add(chamadasIndice == 1 ? indiceV1 : indiceV2);
            await req.response.close();
          } else if (req.uri.path == '/v1/picos/cipo/previsao.binarypb') {
            req.response
              ..statusCode = HttpStatus.ok
              ..add(prevV2);
            await req.response.close();
          }
        });

        final servico = criarServico(
          uriBase: Uri.parse('http://127.0.0.1:${server.port}'),
        );
        addTearDown(servico.dispose);

        final res = await servico.sincronizar();
        expect(res.sucesso, isTrue);
        expect(chamadasIndice, equals(2));
        expect(ifNoneMatchRecebidos, equals([null, null]));
        expect(queriesBypassRecebidas, equals([false, true]));

        final previsao = await servico.obterPrevisaoPico('cipo');
        expect(previsao, isNotNull);
        expect(previsao!.series.single.tempC.first, closeTo(26.0, 1e-4));
      },
    );

    test(
      'rejeita índice corrompido sem sobrescrever índice válido nem .etag anteriores em disco e memória',
      () async {
        final prevValida = _criarPrevisaoBytes('cipo');
        final shaValido = sha256.convert(prevValida).toString();
        final indiceValido = _criarIndiceBytes(
          geradoEm: '2026-12-19T14:00:00Z',
          previsoesPorPico: {
            'cipo': (
              caminhoRelativo: 'v1/picos/cipo/previsao.binarypb',
              sha256: shaValido,
            ),
          },
        );

        var servirCorrompido = false;
        server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((req) async {
          if (req.uri.path == '/v1/indice.binarypb') {
            req.response
              ..statusCode = HttpStatus.ok
              ..headers.set('etag', servirCorrompido ? '"etag-ruim"' : '"etag-bom"')
              ..add(
                servirCorrompido
                    ? utf8.encode('<html>portal cativo</html>')
                    : indiceValido,
              );
            await req.response.close();
          }
        });

        final servico = criarServico(
          uriBase: Uri.parse('http://127.0.0.1:${server.port}'),
        );
        addTearDown(servico.dispose);

        final resOk = await servico.sincronizar();
        expect(resOk.sucesso, isTrue);
        expect(
          servico.indiceAtual!.geradoEm,
          equals('2026-12-19T14:00:00Z'),
        );

        servirCorrompido = true;
        final resCorrompido = await servico.sincronizar(forcar: true);
        expect(resCorrompido.sucesso, isFalse);
        // Estado anterior permanece íntegro tanto em memória quanto em disco
        expect(
          servico.indiceAtual!.geradoEm,
          equals('2026-12-19T14:00:00Z'),
        );
        expect(
          await File('${dirDocs.path}/dinamico/indice.binarypb.etag')
              .readAsString(),
          equals('"etag-bom"'),
        );
      },
    );

    test(
      'coalesce chamadas concorrentes e enfileira rodada única de bypass quando forcar: true chega durante sync em voo',
      () async {
        final indiceBytes = _criarIndiceBytes(previsoesPorPico: const {});
        final liberarPrimeira = Completer<void>();
        var chamadas = 0;
        final teveBypass = <bool>[];

        server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((req) async {
          if (req.uri.path == '/v1/indice.binarypb') {
            chamadas++;
            teveBypass.add(req.uri.queryParameters.containsKey('t'));
            if (chamadas == 1) {
              await liberarPrimeira.future;
            }
            req.response
              ..statusCode = HttpStatus.ok
              ..headers.set('etag', '"e-$chamadas"')
              ..add(indiceBytes);
            await req.response.close();
          }
        });

        final servico = criarServico(
          uriBase: Uri.parse('http://127.0.0.1:${server.port}'),
        );
        addTearDown(servico.dispose);

        final f1 = servico.sincronizar();
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(servico.sincronizando, isTrue);

        // Chegam 2 chamadas forçadas concorrentes enquanto f1 está em voo
        final f2 = servico.sincronizar(forcar: true);
        final f3 = servico.sincronizar(forcar: true);
        // E 1 chamada não forçada (coalesce com a rodada em voo)
        final f4 = servico.sincronizar();

        liberarPrimeira.complete();
        final resultados = await Future.wait([f1, f2, f3, f4]);

        expect(resultados.every((r) => r.sucesso), isTrue);
        // Exatamente 2 rodadas: 1ª automática + 1 única forçada coalescida
        expect(chamadas, equals(2));
        expect(teveBypass, equals([false, true]));
      },
    );

    test(
      'serializa garantirArtefatosOfflinePico e removerArtefatosOfflinePico por picoId sem arquivos zumbis após exclusão',
      () async {
        final prevCipo = _criarPrevisaoBytes('cipo');
        final shaCipo = sha256.convert(prevCipo).toString();
        final indiceBytes = _criarIndiceBytes(
          previsoesPorPico: {
            'cipo': (
              caminhoRelativo: 'v1/picos/cipo/previsao.binarypb',
              sha256: shaCipo,
            ),
          },
        );
        await _criarPicoOficialBaixado(dirDocs, 'cipo');

        final downloadIniciado = Completer<void>();
        final liberarDownload = Completer<void>();

        server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((req) async {
          if (req.uri.path == '/v1/indice.binarypb') {
            req.response
              ..statusCode = HttpStatus.ok
              ..headers.set('etag', '"e1"')
              ..add(indiceBytes);
            await req.response.close();
          } else if (req.uri.path == '/v1/picos/cipo/previsao.binarypb') {
            if (!downloadIniciado.isCompleted) downloadIniciado.complete();
            await liberarDownload.future;
            req.response
              ..statusCode = HttpStatus.ok
              ..add(prevCipo);
            await req.response.close();
          }
        });

        final servico = criarServico(
          uriBase: Uri.parse('http://127.0.0.1:${server.port}'),
        );
        addTearDown(servico.dispose);

        // Hidrata índice sem downloads ainda, depois testa corrida download vs exclusão
        await Directory('${dirDocs.path}/downloads/cipo')
            .delete(recursive: true);
        await servico.sincronizar();

        // Re-cria o pico oficial e inicia garantirArtefatosOfflinePico
        await _criarPicoOficialBaixado(dirDocs, 'cipo');
        final futuroGarantir = servico.garantirArtefatosOfflinePico('cipo');
        await downloadIniciado.future;

        // Usuário exclui o croqui oficial enquanto o download dinâmico está em voo
        await Directory('${dirDocs.path}/downloads/cipo')
            .delete(recursive: true);
        final futuroRemover = servico.removerArtefatosOfflinePico('cipo');

        liberarDownload.complete();
        final okGarantir = await futuroGarantir;
        await futuroRemover;

        // Como a posse foi perdida antes do commit e a remoção foi serializada,
        // zero arquivos zumbis podem restar em <docs>/dinamico/picos/cipo/.
        expect(okGarantir, isFalse);
        expect(
          await Directory('${dirDocs.path}/dinamico/picos/cipo').exists(),
          isFalse,
        );
      },
    );

    test(
      'obterPrevisaoPico resolve 4 camadas (RAM, offline, temp_cache, CDN/salva-vidas) e protege cache contra portal cativo',
      () async {
        final prevV1 = _criarPrevisaoBytes('urca', tempC: 19.5);
        final shaV1 = sha256.convert(prevV1).toString();
        final prevV2 = _criarPrevisaoBytes('urca', tempC: 25.0);
        final shaV2 = sha256.convert(prevV2).toString();

        var responderPortalCativo = false;
        var hashAtual = shaV1;
        var bytesAtuais = prevV1;
        var requisicoesPrevisao = 0;

        server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((req) async {
          if (req.uri.path == '/v1/indice.binarypb') {
            final idx = _criarIndiceBytes(
              previsoesPorPico: {
                'urca': (
                  caminhoRelativo: 'v1/picos/urca/previsao.binarypb',
                  sha256: hashAtual,
                ),
              },
            );
            req.response
              ..statusCode = HttpStatus.ok
              ..headers.set('etag', '"etag-$hashAtual"')
              ..add(idx);
            await req.response.close();
          } else if (req.uri.path == '/v1/picos/urca/previsao.binarypb') {
            requisicoesPrevisao++;
            req.response.statusCode = HttpStatus.ok;
            req.response.add(
              responderPortalCativo
                  ? utf8.encode('<html>Login Wi-Fi</html>')
                  : bytesAtuais,
            );
            await req.response.close();
          }
        });

        final servico1 = criarServico(
          uriBase: Uri.parse('http://127.0.0.1:${server.port}'),
        );
        addTearDown(servico1.dispose);
        await servico1.sincronizar();

        // 1) Pico online (não está em downloads/): baixa da CDN e salva em temp_cache/dinamico/urca/
        final p1 = await servico1.obterPrevisaoPico('urca');
        expect(p1, isNotNull);
        expect(p1!.series.single.tempC.first, closeTo(19.5, 1e-4));
        expect(requisicoesPrevisao, equals(1));

        // 2) Segunda leitura acerta cache RAM (zero rede e zero disco)
        final pRam = await servico1.obterPrevisaoPico('urca');
        expect(pRam!.series.single.tempC.first, closeTo(19.5, 1e-4));
        expect(requisicoesPrevisao, equals(1));

        // 3) Novo serviço (RAM fria) hidrata índice do disco sob demanda e lê temp_cache sem rede!
        final servico2 = criarServico(
          uriBase: Uri.parse('http://127.0.0.1:${server.port}'),
        );
        addTearDown(servico2.dispose);
        final pCache = await servico2.obterPrevisaoPico('urca');
        expect(pCache, isNotNull);
        expect(pCache!.series.single.tempC.first, closeTo(19.5, 1e-4));
        expect(requisicoesPrevisao, equals(1));

        // 4) Novo hash publicado no índice, mas portal cativo devolve HTML 200:
        // validarBytes rejeita HTML, protege temp_cache e devolve salva-vidas (19.5 °C)!
        hashAtual = shaV2;
        bytesAtuais = prevV2;
        responderPortalCativo = true;
        await servico2.sincronizar(forcar: true);

        final pSalvaVidas = await servico2.obterPrevisaoPico('urca');
        expect(pSalvaVidas, isNotNull);
        expect(pSalvaVidas!.series.single.tempC.first, closeTo(19.5, 1e-4));
        expect(requisicoesPrevisao, equals(2));

        // 5) Rede se recupera: baixa V2 (25.0 °C) e expurga V1
        responderPortalCativo = false;
        final pV2 = await servico2.obterPrevisaoPico('urca');
        expect(pV2, isNotNull);
        expect(pV2!.series.single.tempC.first, closeTo(25.0, 1e-4));
        expect(requisicoesPrevisao, equals(3));
      },
    );

    test(
      'hidrata índice do disco em inicializar(), tolera arquivo corrompido em disco, aplica fallback sem índice e respeita guarda de rede',
      () async {
        // Índice corrompido em disco não derruba inicializar()
        final dirDinamico = Directory('${dirDocs.path}/dinamico');
        await dirDinamico.create(recursive: true);
        await File('${dirDinamico.path}/indice.binarypb')
            .writeAsBytes([0xFF, 0xFF, 0xFF]);
        await File('${dirDinamico.path}/indice.binarypb.etag')
            .writeAsString('"etag-corrompido"');

        server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((req) async {
          req.response.statusCode = HttpStatus.internalServerError;
          await req.response.close();
        });

        var redeOff = true;
        final servico = criarServico(
          uriBase: Uri.parse('http://127.0.0.1:${server.port}'),
          redeDesabilitada: () async => redeOff,
        );
        addTearDown(servico.dispose);

        await servico.inicializar();
        expect(servico.indiceAtual, isNull);

        // Sem índice carregado, fallback lê arquivo offline existente derivando nome de rotaObterPrevisaoPico
        final prevLocal = _criarPrevisaoBytes('cipo', tempC: 18.0);
        final dirPico = Directory('${dirDocs.path}/dinamico/picos/cipo');
        await dirPico.create(recursive: true);
        await File('${dirPico.path}/previsao.binarypb').writeAsBytes(prevLocal);

        final pOfflineSemIndice = await servico.obterPrevisaoPico('cipo');
        expect(pOfflineSemIndice, isNotNull);
        expect(
          pOfflineSemIndice!.series.single.tempC.first,
          closeTo(18.0, 1e-4),
        );

        // Com rede desabilitada, sincronizar() retorna imediatamente sem requisitar
        final resDesabilitada = await servico.sincronizar(forcar: true);
        expect(resDesabilitada.sucesso, isFalse);
        expect(resDesabilitada.ignoradoPorRedeDesabilitada, isTrue);

        // Rejeita picoId inseguro Fail-Fast nos métodos públicos
        expect(
          () => servico.obterPrevisaoPico('../segredo'),
          throwsFormatException,
        );
        expect(
          () => servico.garantirArtefatosOfflinePico('a/b'),
          throwsFormatException,
        );
        expect(
          () => servico.removerArtefatosOfflinePico(''),
          throwsFormatException,
        );
        expect(
          () => servico.obterArtefatoPico(
            'cipo',
            TipoArtefatoDinamico_Enum.INDEFINIDO,
          ),
          throwsArgumentError,
        );

        // Reativa rede e valida erro 500 do servidor
        redeOff = false;
        final res500 = await servico.sincronizar(forcar: true);
        expect(res500.sucesso, isFalse);

        // Previsão offline corrompida retorna null com log no Sentry sem lançar exceção
        await File('${dirPico.path}/previsao.binarypb')
            .writeAsBytes([0xFF, 0xFF, 0xFF]);
        final servicoLimpo = criarServico(
          uriBase: Uri.parse('http://127.0.0.1:${server.port}'),
        );
        addTearDown(servicoLimpo.dispose);
        expect(await servicoLimpo.obterPrevisaoPico('cipo'), isNull);

        // Proteção anti-SSRF rejeita caminhos que escapem da origem configurada
        final padrao = SyncDinamicoService();
        addTearDown(padrao.dispose);
        expect(padrao.uriBase.host, isNotEmpty);
        expect(
          () => SyncDinamicoService.resolverUriArtefatoSegura(
            padrao.uriBase,
            'https://evil.example/previsao.binarypb',
          ),
          throwsFormatException,
        );
        expect(
          () => SyncDinamicoService.resolverUriArtefatoSegura(
            padrao.uriBase,
            '//evil.example/previsao.binarypb',
          ),
          throwsFormatException,
        );
      },
    );

    test(
      'garantirArtefatosOfflinePico hidrata índice sob demanda, descobre layout legado <id>.binarypb e gerencia ETag em 304/200 sem ETag',
      () async {
        final prevLegado = _criarPrevisaoBytes('pico_legado', tempC: 23.0);
        final shaLegado = sha256.convert(prevLegado).toString();
        final indiceBytes = _criarIndiceBytes(
          previsoesPorPico: {
            'pico_legado': (
              caminhoRelativo: 'v1/picos/pico_legado/previsao.binarypb',
              sha256: shaLegado,
            ),
          },
        );

        // Layout legado: <docs>/downloads/<id>/<id>.binarypb
        final dirLegado = Directory('${dirDocs.path}/downloads/pico_legado');
        await dirLegado.create(recursive: true);
        await File('${dirLegado.path}/pico_legado.binarypb')
            .writeAsBytes([4, 5, 6]);

        var modoResposta = '200_com_etag';
        server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((req) async {
          if (req.uri.path == '/v1/indice.binarypb') {
            if (modoResposta == '304_novo_etag') {
              req.response
                ..statusCode = HttpStatus.notModified
                ..headers.set('etag', 'W/"etag-v1"');
              await req.response.close();
              return;
            }
            req.response.statusCode = HttpStatus.ok;
            if (modoResposta == '200_com_etag') {
              req.response.headers.set('etag', '"etag-v1"');
            }
            req.response.add(indiceBytes);
            await req.response.close();
          } else if (req.uri.path == '/v1/picos/pico_legado/previsao.binarypb') {
            req.response
              ..statusCode = HttpStatus.ok
              ..add(prevLegado);
            await req.response.close();
          }
        });

        // Serviço frio com relógio padrão: garantirArtefatosOfflinePico sincroniza sob demanda
        final storage = const SyncStorage();
        final servico = SyncDinamicoService(
          uriBase: Uri.parse('http://127.0.0.1:${server.port}'),
          buscadorIndice: BuscadorIndiceEtag(
            client: ClienteHttpAresta.instancia,
            retryDelay: Duration.zero,
          ),
          armazemArtefato: ArmazemArtefatoSha256(
            storage: storage,
            network: SyncNetwork(ClienteHttpAresta.instancia, Duration.zero),
          ),
          storage: storage,
          obterDiretorioDocumentos: () async => dirDocs,
          obterDiretorioTemporario: () async => dirTemp,
        );
        addTearDown(servico.dispose);

        final ok = await servico.garantirArtefatosOfflinePico('pico_legado');
        expect(ok, isTrue);
        expect(servico.ultimaSincronizacaoEm, isNotNull);
        expect(
          await File(
            '${dirDocs.path}/dinamico/picos/pico_legado/previsao.binarypb',
          ).exists(),
          isTrue,
        );

        // 304 com ETag normalizado distinto atualiza .etag em disco
        modoResposta = '304_novo_etag';
        await servico.sincronizar(forcar: true);
        expect(
          await File('${dirDocs.path}/dinamico/indice.binarypb.etag')
              .readAsString(),
          equals('W/"etag-v1"'),
        );

        // 200 sem cabeçalho ETag remove arquivo .etag obsoleto
        modoResposta = '200_sem_etag';
        await servico.sincronizar(forcar: true);
        expect(
          await File('${dirDocs.path}/dinamico/indice.binarypb.etag').exists(),
          isFalse,
        );
      },
    );

    test(
      'agendamento periódico dispara ticks consecutivos sem ser bloqueado pelo TTL mesmo com latência HTTP, respeita URL padrão via NetworkConstants e cancela pendentes em dispose',
      () async {
        expect(
          SyncDinamicoService().uriBase,
          equals(Uri.parse(NetworkConstants.urlPadraoClimaDinamico)),
        );

        final indiceBytes = _criarIndiceBytes(previsoesPorPico: const {});
        var chamadas = 0;
        final segundaChamadaRecebida = Completer<void>();

        server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((req) async {
          if (req.uri.path == '/v1/indice.binarypb') {
            chamadas++;
            // Simula latência HTTP: _ultimaSincronizacaoEm fica gravado após o início do timer
            agoraSimulado = agoraSimulado.add(const Duration(milliseconds: 15));
            await Future<void>.delayed(const Duration(milliseconds: 10));
            req.response
              ..statusCode = HttpStatus.ok
              ..headers.set('etag', '"e-$chamadas"')
              ..add(indiceBytes);
            await req.response.close();
            if (chamadas >= 2 && !segundaChamadaRecebida.isCompleted) {
              segundaChamadaRecebida.complete();
            }
          }
        });

        final servico = criarServico(
          uriBase: Uri.parse('http://127.0.0.1:${server.port}'),
          intervalo: const Duration(milliseconds: 50),
        );

        // Boot/retorno dispara sync #1; próximo tick periódico (50ms) NÃO é descartado pelo TTL!
        servico.aoRetornarAoPrimeiroPlano();
        await segundaChamadaRecebida.future.timeout(const Duration(seconds: 5));
        expect(chamadas, greaterThanOrEqualTo(2));

        // Cooldown TTL continua válido após drenar eventual ciclo periódico ainda em voo
        servico.pararAgendamentoPeriodico();
        await servico.sincronizar();
        final chamadasAntesTtl = chamadas;
        final resTtl = await servico.sincronizar();
        expect(resTtl.ignoradoPorTtl, isTrue);
        expect(chamadas, equals(chamadasAntesTtl));

        // Timer parado não gera novas requisições
        await Future<void>.delayed(const Duration(milliseconds: 90));
        expect(chamadas, equals(chamadasAntesTtl));

        servico.dispose();
      },
    );

    test(
      'dispose completa rodada forçada enfileirada sem pendurar Future e obterPrevisaoPico rejeita payload com picoId divergente',
      () async {
        final prevOutroPico = _criarPrevisaoBytes('outro_pico_errado');
        final shaOutro = sha256.convert(prevOutroPico).toString();
        final indiceBytes = _criarIndiceBytes(
          previsoesPorPico: {
            'serra_alvo': (
              caminhoRelativo: 'v1/picos/serra_alvo/previsao.binarypb',
              sha256: shaOutro,
            ),
          },
        );
        final bloqueioIndice = Completer<void>();
        var bloquearIndice = false;

        server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((req) async {
          if (req.uri.path == '/v1/indice.binarypb') {
            if (bloquearIndice) {
              await bloqueioIndice.future;
            }
            req.response
              ..statusCode = HttpStatus.ok
              ..headers.set('etag', '"e-pico-id"')
              ..add(indiceBytes);
            await req.response.close();
          } else if (req.uri.path == '/v1/picos/serra_alvo/previsao.binarypb') {
            req.response
              ..statusCode = HttpStatus.ok
              ..add(prevOutroPico);
            await req.response.close();
          }
        });

        final servico = criarServico(
          uriBase: Uri.parse('http://127.0.0.1:${server.port}'),
        );
        addTearDown(() {
          if (!bloqueioIndice.isCompleted) bloqueioIndice.complete();
        });

        // 1. Payload remoto com picoId trocado é rejeitado em validarBytes antes de gravar cache
        await servico.sincronizar(forcar: true);
        final prevRemotaErrada = await servico.obterPrevisaoPico('serra_alvo');
        expect(prevRemotaErrada, isNull);
        expect(
          Directory('${dirTemp.path}/temp_cache/dinamico/serra_alvo').existsSync(),
          isFalse,
        );

        // 2. Payload offline em disco com picoId trocado também é rejeitado com logError
        final loggerLocal = AppLogger.instance as AppLoggerFake;
        final arqOffErrado = File(
          '${dirDocs.path}/dinamico/picos/serra_alvo/previsao.binarypb',
        );
        await arqOffErrado.parent.create(recursive: true);
        await arqOffErrado.writeAsBytes(prevOutroPico);
        final prevOffErrada = await servico.obterPrevisaoPico('serra_alvo');
        expect(prevOffErrada, isNull);
        expect(
          loggerLocal.recordedErrors.any(
            (e) => e['contextMessage']
                .toString()
                .contains('Falha ao decodificar previsão local'),
          ),
          isTrue,
        );

        // 3. dispose() com rodada forçada enfileirada completa imediatamente com sucesso: false
        bloquearIndice = true;
        final servicoDispose = criarServico(
          uriBase: Uri.parse('http://127.0.0.1:${server.port}'),
        );
        final fAuto = servicoDispose.sincronizar(forcar: false);
        await Future<void>.delayed(const Duration(milliseconds: 25));
        final fForcada = servicoDispose.sincronizar(forcar: true);
        await Future<void>.delayed(const Duration(milliseconds: 15));
        servicoDispose.dispose();
        final resForcada = await fForcada.timeout(const Duration(seconds: 2));
        expect(resForcada.sucesso, isFalse);
        final resPosDispose = await servicoDispose.sincronizar(forcar: true);
        expect(resPosDispose.sucesso, isFalse);
        bloqueioIndice.complete();
        await fAuto;
      },
    );

    test(
      'sincronizar propaga teveFalhaConectividade apenas em queda de rede (Fase 1 e Fase 2), mantendo false em HTTP 500 do R2, e garantirArtefatosOfflinePico interrompe em conectividade',
      () async {
        // 1. Fase 1 offline (SocketException) -> teveFalhaConectividade == true
        final clienteOffline = ClienteHttpAresta.paraTestes(
          ClienteHttpFake.comRequisicao((_) async => throw const SocketException('Sem rede')),
        );
        const storage = SyncStorage();
        final servicoOffline = SyncDinamicoService(
          uriBase: Uri.parse('https://dinamico.arestaclimb.com'),
          buscadorIndice: BuscadorIndiceEtag(
            client: clienteOffline,
            retryDelay: Duration.zero,
          ),
          armazemArtefato: ArmazemArtefatoSha256(
            storage: storage,
            network: SyncNetwork(clienteOffline, Duration.zero),
          ),
          storage: storage,
          obterDiretorioDocumentos: () async => dirDocs,
          obterDiretorioTemporario: () async => dirTemp,
          relogio: () => agoraSimulado,
        );
        addTearDown(servicoOffline.dispose);

        final resFase1Offline = await servicoOffline.sincronizar(forcar: true);
        expect(resFase1Offline.sucesso, isFalse);
        expect(resFase1Offline.teveFalhaConectividade, isTrue);

        // 2. Fase 1 HTTP 500 do R2 -> teveFalhaConectividade == false (aparelho tem rede)
        var statusIndice = HttpStatus.internalServerError;
        var statusPrevisao = HttpStatus.serviceUnavailable;
        final prevCipo = _criarPrevisaoBytes('cipo');
        final shaCipo = sha256.convert(prevCipo).toString();
        final indiceBytes = _criarIndiceBytes(
          previsoesPorPico: {
            'cipo': (
              caminhoRelativo: 'v1/picos/cipo/previsao.binarypb',
              sha256: shaCipo,
            ),
          },
        );
        await _criarPicoOficialBaixado(dirDocs, 'cipo');

        server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((req) async {
          if (req.uri.path == '/v1/indice.binarypb') {
            req.response.statusCode = statusIndice;
            if (statusIndice == HttpStatus.ok) {
              req.response
                ..headers.set('etag', '"e-conn"')
                ..add(indiceBytes);
            }
            await req.response.close();
          } else if (req.uri.path == '/v1/picos/cipo/previsao.binarypb') {
            req.response.statusCode = statusPrevisao;
            await req.response.close();
          }
        });

        final servico = criarServico(
          uriBase: Uri.parse('http://127.0.0.1:${server.port}'),
        );
        addTearDown(servico.dispose);

        final res500 = await servico.sincronizar(forcar: true);
        expect(res500.sucesso, isFalse);
        expect(
          res500.teveFalhaConectividade,
          isFalse,
          reason:
              'Erro HTTP 500 do servidor R2 não deve ser classificado como falta de conectividade do dispositivo',
        );

        // 3. Fase 1 HTTP 200 mas Fase 2 sofre 503 (conectividade) -> teveFalhaConectividade == true
        statusIndice = HttpStatus.ok;
        statusPrevisao = HttpStatus.serviceUnavailable;
        final resFase2Offline = await servico.sincronizar(forcar: true);
        expect(resFase2Offline.sucesso, isFalse);
        expect(resFase2Offline.teveFalhaConectividade, isTrue);

        // 4. garantirArtefatosOfflinePico interrompe em falha de conectividade sem registrar logError
        final loggerLocal = AppLogger.instance as AppLoggerFake;
        loggerLocal.recordedErrors.clear();
        final okGarantir = await servico.garantirArtefatosOfflinePico('cipo');
        expect(okGarantir, isFalse);
        expect(loggerLocal.recordedErrors, isEmpty);
      },
    );

    test(
      'divergência de SHA-256 recuperada no bypass gera apenas logAviso, mas divergência persistente após bypass registra logError no Sentry',
      () async {
        await _criarPicoOficialBaixado(dirDocs, 'cipo');

        final prevValida = _criarPrevisaoBytes('cipo', tempC: 24.0);
        final shaValido = sha256.convert(prevValida).toString();
        final shaErrado = sha256.convert(utf8.encode('hash_inconsistente')).toString();

        final indiceStale = _criarIndiceBytes(
          previsoesPorPico: {
            'cipo': (
              caminhoRelativo: 'v1/picos/cipo/previsao.binarypb',
              sha256: shaErrado,
            ),
          },
        );
        final indiceFresco = _criarIndiceBytes(
          previsoesPorPico: {
            'cipo': (
              caminhoRelativo: 'v1/picos/cipo/previsao.binarypb',
              sha256: shaValido,
            ),
          },
        );

        var corrigirNoBypass = true;
        var chamadasIndice = 0;
        server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((req) async {
          if (req.uri.path == '/v1/indice.binarypb') {
            chamadasIndice++;
            final ehSegundaRodadaBypass =
                chamadasIndice > 1 && req.uri.queryParameters.containsKey('t');
            req.response
              ..statusCode = HttpStatus.ok
              ..headers.set(
                'etag',
                ehSegundaRodadaBypass ? '"e-bypass"' : '"e-stale"',
              )
              ..add(
                (ehSegundaRodadaBypass && corrigirNoBypass)
                    ? indiceFresco
                    : indiceStale,
              );
            await req.response.close();
          } else if (req.uri.path == '/v1/picos/cipo/previsao.binarypb') {
            req.response
              ..statusCode = HttpStatus.ok
              ..add(prevValida);
            await req.response.close();
          }
        });

        final loggerLocal = AppLogger.instance as AppLoggerFake;
        final servico = criarServico(
          uriBase: Uri.parse('http://127.0.0.1:${server.port}'),
        );
        addTearDown(servico.dispose);

        // 1. Recuperável via bypass -> zero logError no Sentry
        final resRecuperado = await servico.sincronizar(forcar: true);
        expect(resRecuperado.sucesso, isTrue);
        expect(chamadasIndice, equals(2));
        expect(loggerLocal.recordedErrors, isEmpty);

        // 2. Persistente mesmo após bypass -> DEVE enviar logError com StackTrace ao Sentry
        await File('${dirDocs.path}/dinamico/picos/cipo/previsao.binarypb')
            .delete();
        corrigirNoBypass = false;
        chamadasIndice = 0;
        loggerLocal.recordedErrors.clear();

        final resPersistente = await servico.sincronizar(forcar: true);
        expect(resPersistente.sucesso, isFalse);
        expect(resPersistente.teveFalhaConectividade, isFalse);
        expect(chamadasIndice, equals(2));
        expect(
          loggerLocal.recordedErrors.any(
            (e) => (e['contextMessage'] as String).contains(
              'Divergência de integridade persistente após bypass de cache',
            ),
          ),
          isTrue,
        );
      },
    );

    test(
      'supervisiona aoRetornarAoPrimeiroPlano e ticks de iniciarAgendamentoPeriodico contra falha inesperada de I/O local sem vazar erro na Zone',
      () async {
        final loggerLocal = AppLogger.instance as AppLoggerFake;
        loggerLocal.recordedErrors.clear();

        const storage = SyncStorage();
        final clienteOffline = ClienteHttpAresta.paraTestes(
          ClienteHttpFake.comRequisicao((_) async => throw const SocketException('Sem rede')),
        );
        final servicoDiscoFalho = SyncDinamicoService(
          uriBase: Uri.parse('https://dinamico.arestaclimb.com'),
          buscadorIndice: BuscadorIndiceEtag(
            client: clienteOffline,
            retryDelay: Duration.zero,
          ),
          armazemArtefato: ArmazemArtefatoSha256(
            storage: storage,
            network: SyncNetwork(clienteOffline, Duration.zero),
          ),
          storage: storage,
          obterDiretorioDocumentos: () async =>
              throw const FileSystemException('Diretório de documentos inacessível'),
          obterDiretorioTemporario: () async => dirTemp,
          intervaloSincronizacao: const Duration(milliseconds: 35),
          relogio: () => agoraSimulado,
        );
        addTearDown(servicoDiscoFalho.dispose);

        final errosZona = <Object>[];
        await runZonedGuarded(() async {
          servicoDiscoFalho.aoRetornarAoPrimeiroPlano();
          await Future<void>.delayed(const Duration(milliseconds: 90));
          servicoDiscoFalho.pararAgendamentoPeriodico();
        }, (erro, _) {
          errosZona.add(erro);
        });

        expect(errosZona, isEmpty);
        expect(loggerLocal.recordedErrors, isNotEmpty);
      },
    );

    Uint8List criarComunidadeBytes(
      String picoId, {
      String geradoEm = '2026-12-24T05:00:00Z',
      String comentarioTexto = 'Crux tecnico.',
    }) {
      return Uint8List.fromList(
        ComunidadePico(
          picoId: picoId,
          geradoEm: geradoEm,
          escaladas: [
            ComunidadeEscalada(
              escaladaUid: 'ESCALADAVALID1',
              votosGrau: [
                VotoGrauComunidade(
                  autorIdPublico: 'AUTORA00000001',
                  deltaGrau: 0,
                  criadoEm: geradoEm,
                ),
              ],
              comentarios: [
                ComentarioComunidade(
                  uid: 'com-001',
                  autorIdPublico: 'AUTORA00000001',
                  autorNomePublico: 'Alice',
                  texto: comentarioTexto,
                  criadoEm: geradoEm,
                ),
              ],
            ),
          ],
        ).writeToBuffer(),
      );
    }

    test(
      'sincroniza COMUNIDADE em 4 camadas e purga offline + temp_cache + RAM sem vestígios quando COMUNIDADE é omitido do índice (inclusive resumo nulo)',
      () async {
        await _criarPicoOficialBaixado(dirDocs, 'cipo');
        await _criarPicoOficialBaixado(dirDocs, 'lapinha');

        final prevCipo = _criarPrevisaoBytes('cipo');
        final shaPrevCipo = sha256.convert(prevCipo).toString();
        final comCipo = criarComunidadeBytes('cipo');
        final shaComCipo = sha256.convert(comCipo).toString();
        final comLapinha = criarComunidadeBytes('lapinha');
        final shaComLapinha = sha256.convert(comLapinha).toString();
        final comUrcaV1 = criarComunidadeBytes('urca', comentarioTexto: 'Beta V1');
        final shaComUrcaV1 = sha256.convert(comUrcaV1).toString();
        final comUrcaV2 = criarComunidadeBytes('urca', comentarioTexto: 'Beta V2');
        final shaComUrcaV2 = sha256.convert(comUrcaV2).toString();

        var publicarComunidade = true;
        var usarUrcaV2 = false;
        var reqComUrca = 0;

        server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((req) async {
          if (req.uri.path == '/v1/indice.binarypb') {
            final resumos = <ResumoDinamicoPico>[
              ResumoDinamicoPico(
                picoId: 'cipo',
                atualizadoEm: '2026-12-24T05:00:00Z',
                alertaInmetMaximo: NivelAlertaInmet_Enum.NENHUM,
                arquivos: [
                  ArtefatoDinamicoPico(
                    tipo: TipoArtefatoDinamico_Enum.PREVISAO,
                    caminhoRelativo: 'v1/picos/cipo/previsao.binarypb',
                    checksumSha256: shaPrevCipo,
                  ),
                  if (publicarComunidade)
                    ArtefatoDinamicoPico(
                      tipo: TipoArtefatoDinamico_Enum.COMUNIDADE,
                      caminhoRelativo: 'v1/picos/cipo/comunidade.binarypb',
                      checksumSha256: shaComCipo,
                    ),
                ],
              ),
              if (publicarComunidade)
                ResumoDinamicoPico(
                  picoId: 'lapinha',
                  atualizadoEm: '2026-12-24T05:00:00Z',
                  alertaInmetMaximo: NivelAlertaInmet_Enum.NENHUM,
                  arquivos: [
                    ArtefatoDinamicoPico(
                      tipo: TipoArtefatoDinamico_Enum.COMUNIDADE,
                      caminhoRelativo: 'v1/picos/lapinha/comunidade.binarypb',
                      checksumSha256: shaComLapinha,
                    ),
                  ],
                ),
              if (publicarComunidade)
                ResumoDinamicoPico(
                  picoId: 'urca',
                  atualizadoEm: '2026-12-24T05:00:00Z',
                  alertaInmetMaximo: NivelAlertaInmet_Enum.NENHUM,
                  arquivos: [
                    ArtefatoDinamicoPico(
                      tipo: TipoArtefatoDinamico_Enum.COMUNIDADE,
                      caminhoRelativo: 'v1/picos/urca/comunidade.binarypb',
                      checksumSha256: usarUrcaV2 ? shaComUrcaV2 : shaComUrcaV1,
                    ),
                  ],
                ),
            ];
            final idxBytes = IndiceDinamico(
              geradoEm: publicarComunidade
                  ? '2026-12-24T05:00:00Z'
                  : '2026-12-24T05:10:00Z',
              resumosPicos: resumos,
            ).writeToBuffer();
            req.response
              ..statusCode = HttpStatus.ok
              ..headers.set(
                'etag',
                !publicarComunidade
                    ? '"etag-com-off"'
                    : (usarUrcaV2 ? '"etag-com-v2"' : '"etag-com-on"'),
              )
              ..add(idxBytes);
            await req.response.close();
          } else if (req.uri.path == '/v1/picos/cipo/previsao.binarypb') {
            req.response
              ..statusCode = HttpStatus.ok
              ..add(prevCipo);
            await req.response.close();
          } else if (req.uri.path == '/v1/picos/cipo/comunidade.binarypb') {
            req.response
              ..statusCode = HttpStatus.ok
              ..add(comCipo);
            await req.response.close();
          } else if (req.uri.path == '/v1/picos/lapinha/comunidade.binarypb') {
            req.response
              ..statusCode = HttpStatus.ok
              ..add(comLapinha);
            await req.response.close();
          } else if (req.uri.path == '/v1/picos/urca/comunidade.binarypb') {
            reqComUrca++;
            req.response
              ..statusCode = HttpStatus.ok
              ..add(usarUrcaV2 ? comUrcaV2 : comUrcaV1);
            await req.response.close();
          } else {
            req.response.statusCode = HttpStatus.notFound;
            await req.response.close();
          }
        });

        final servico = criarServico(
          uriBase: Uri.parse('http://127.0.0.1:${server.port}'),
        );
        addTearDown(servico.dispose);

        // 1. Sync baixa PREVISAO + COMUNIDADE para picos oficiais (cipo e lapinha)
        final res1 = await servico.sincronizar(forcar: true);
        expect(res1.sucesso, isTrue);
        expect(
          await File('${dirDocs.path}/dinamico/picos/cipo/previsao.binarypb')
              .exists(),
          isTrue,
        );
        expect(
          await File('${dirDocs.path}/dinamico/picos/cipo/comunidade.binarypb')
              .exists(),
          isTrue,
        );
        expect(
          await File(
            '${dirDocs.path}/dinamico/picos/lapinha/comunidade.binarypb',
          ).exists(),
          isTrue,
        );

        // 2. Pico online (urca): baixa da CDN -> grava em temp_cache -> hit em RAM
        final u1 = await servico.obterComunidadePico('urca');
        expect(u1?.picoId, equals('urca'));
        expect(reqComUrca, equals(1));
        final uRam = await servico.obterComunidadePico('urca');
        expect(uRam?.picoId, equals('urca'));
        expect(reqComUrca, equals(1));
        expect(
          await Directory('${dirTemp.path}/temp_cache/dinamico/urca').exists(),
          isTrue,
        );

        // Leitura offline de cipo popula RAM também
        final c1 = await servico.obterComunidadePico('cipo');
        expect(c1?.escaladas.single.votosGrau.single.deltaGrau, equals(0));

        // 2b. Atualização de SHA-256 de urca invalida cache RAM e baixa V2
        usarUrcaV2 = true;
        expect((await servico.sincronizar(forcar: true)).sucesso, isTrue);
        final u2 = await servico.obterComunidadePico('urca');
        expect(u2?.escaladas.single.comentarios.single.texto, equals('Beta V2'));
        expect(reqComUrca, equals(2));

        // 3. Novo índice omite COMUNIDADE de cipo (mantendo PREVISAO) e omite lapinha/urca completamente
        final tmpOrfaoOffline = File(
          '${dirDocs.path}/dinamico/picos/cipo/comunidade.binarypb.orfao.tmp',
        );
        await tmpOrfaoOffline.writeAsBytes(const <int>[1, 2, 3], flush: true);
        publicarComunidade = false;
        final res2 = await servico.sincronizar(forcar: true);
        expect(res2.sucesso, isTrue);

        // cipo: previsao.binarypb preservada, comunidade.binarypb e .tmp órfão removidos!
        expect(
          await File('${dirDocs.path}/dinamico/picos/cipo/previsao.binarypb')
              .exists(),
          isTrue,
        );
        expect(await tmpOrfaoOffline.exists(), isFalse);
        expect(
          await File('${dirDocs.path}/dinamico/picos/cipo/comunidade.binarypb')
              .exists(),
          isFalse,
        );
        // lapinha (resumo == null no índice): comunidade.binarypb removida mesmo sem specs!
        expect(
          await File(
            '${dirDocs.path}/dinamico/picos/lapinha/comunidade.binarypb',
          ).exists(),
          isFalse,
        );
        expect(await servico.obterComunidadePico('cipo'), isNull);
        expect(await servico.obterComunidadePico('lapinha'), isNull);

        // urca (pico online com arquivo antigo em temp_cache): expurga temp_cache e retorna null sem salva-vidas!
        expect(
          await servico.obterArtefatoPico(
            'urca',
            TipoArtefatoDinamico_Enum.COMUNIDADE,
          ),
          isNull,
        );
        expect(await servico.obterComunidadePico('urca'), isNull);
        final arquivosTempUrca = Directory(
          '${dirTemp.path}/temp_cache/dinamico/urca',
        )
            .listSync()
            .where((e) => e.path.contains('comunidade.binarypb'))
            .toList();
        expect(arquivosTempUrca, isEmpty);

        // garantirArtefatosOfflinePico quando resumo == null limpa comunidade obsoleta deixada em disco
        final fantasma = File(
          '${dirDocs.path}/dinamico/picos/lapinha/comunidade.binarypb',
        );
        await fantasma.parent.create(recursive: true);
        await fantasma.writeAsBytes(comLapinha);
        expect(await servico.garantirArtefatosOfflinePico('lapinha'), isTrue);
        expect(await fantasma.exists(), isFalse);
      },
    );

    test(
      'obterComunidadePico suporta cold start offline sem índice e rejeita pico_id divergente em rede e disco com logError',
      () async {
        final comLocal = criarComunidadeBytes('cipo');
        final comOutroPico = criarComunidadeBytes('outro_pico');
        final shaOutro = sha256.convert(comOutroPico).toString();

        // 1. Cold start totalmente offline sem índice lê arquivo offline já persistido
        final arqOffCipo = File(
          '${dirDocs.path}/dinamico/picos/cipo/comunidade.binarypb',
        );
        await arqOffCipo.parent.create(recursive: true);
        await arqOffCipo.writeAsBytes(comLocal);

        server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((req) async {
          if (req.uri.path == '/v1/indice.binarypb') {
            final idxBytes = IndiceDinamico(
              geradoEm: '2026-12-24T05:00:00Z',
              resumosPicos: [
                ResumoDinamicoPico(
                  picoId: 'serra_alvo',
                  atualizadoEm: '2026-12-24T05:00:00Z',
                  alertaInmetMaximo: NivelAlertaInmet_Enum.NENHUM,
                  arquivos: [
                    ArtefatoDinamicoPico(
                      tipo: TipoArtefatoDinamico_Enum.COMUNIDADE,
                      caminhoRelativo: 'v1/picos/serra_alvo/comunidade.binarypb',
                      checksumSha256: shaOutro,
                    ),
                  ],
                ),
              ],
            ).writeToBuffer();
            req.response
              ..statusCode = HttpStatus.ok
              ..headers.set('etag', '"e-alvo"')
              ..add(idxBytes);
            await req.response.close();
          } else if (req.uri.path == '/v1/picos/serra_alvo/comunidade.binarypb') {
            req.response
              ..statusCode = HttpStatus.ok
              ..add(comOutroPico);
            await req.response.close();
          } else {
            req.response.statusCode = HttpStatus.notFound;
            await req.response.close();
          }
        });

        final servico = criarServico(
          uriBase: Uri.parse('http://127.0.0.1:${server.port}'),
        );
        addTearDown(servico.dispose);

        final lidaOffline = await servico.obterComunidadePico('cipo');
        expect(lidaOffline?.picoId, equals('cipo'));

        // 2. Payload remoto com pico_id divergente é barrado em validarBytes sem sujar temp_cache
        await servico.sincronizar(forcar: true);
        expect(await servico.obterComunidadePico('serra_alvo'), isNull);
        expect(
          Directory('${dirTemp.path}/temp_cache/dinamico/serra_alvo')
              .existsSync(),
          isFalse,
        );

        // 3. Payload offline em disco com pico_id divergente registra logError no Sentry
        final loggerLocal = AppLogger.instance as AppLoggerFake;
        final arqOffErrado = File(
          '${dirDocs.path}/dinamico/picos/serra_alvo/comunidade.binarypb',
        );
        await arqOffErrado.parent.create(recursive: true);
        await arqOffErrado.writeAsBytes(comOutroPico);
        expect(await servico.obterComunidadePico('serra_alvo'), isNull);
        expect(
          loggerLocal.recordedErrors.any(
            (e) => e['contextMessage']
                .toString()
                .contains('Falha ao decodificar comunidade local'),
          ),
          isTrue,
        );
      },
    );

    test(
      'aplica cooldown diferenciado pós-falha (30s conectividade preservando flag offline, 5min erro servidor), respeita forcar=true e envia fingerprint estável',
      () async {
        var agora = DateTime.utc(2026, 12, 25, 10, 0);
        var chamadasIndice = 0;
        var modo = 'offline'; // 'offline' | 'http500' | 'corrompido' | 'ok'

        final cliente = ClienteHttpAresta.paraTestes(
          ClienteHttpFake.comRequisicao((req) async {
            chamadasIndice++;
            if (modo == 'offline') {
              throw const SocketException('Sem sinal');
            }
            if (modo == 'http500') {
              return http.Response('erro', HttpStatus.internalServerError);
            }
            if (modo == 'corrompido') {
              return http.Response.bytes(
                const <int>[0xFF, 0xFF, 0xFF],
                HttpStatus.ok,
                headers: const {'etag': '"bad"'},
              );
            }
            return http.Response.bytes(
              _criarIndiceBytes(previsoesPorPico: const {}),
              HttpStatus.ok,
              headers: const {'etag': '"ok-v1"'},
            );
          }),
        );

        const storage = SyncStorage();
        final servico = SyncDinamicoService(
          uriBase: Uri.parse('https://dinamico.arestaclimb.com'),
          buscadorIndice: BuscadorIndiceEtag(
            client: cliente,
            retryDelay: Duration.zero,
          ),
          armazemArtefato: ArmazemArtefatoSha256(
            storage: storage,
            network: SyncNetwork(cliente, Duration.zero),
          ),
          storage: storage,
          obterDiretorioDocumentos: () async => dirDocs,
          obterDiretorioTemporario: () async => dirTemp,
          relogio: () => agora,
        );
        addTearDown(servico.dispose);

        // 1. Falha de conectividade -> cooldown curto de 30s mantendo teveFalhaConectividade == true
        final rOff1 = await servico.sincronizar();
        expect(rOff1.sucesso, isFalse);
        expect(rOff1.teveFalhaConectividade, isTrue);
        final chamadasPosOff1 = chamadasIndice;

        agora = agora.add(const Duration(seconds: 29));
        final rOffCooldown = await servico.sincronizar();
        expect(rOffCooldown.sucesso, isFalse);
        expect(rOffCooldown.ignoradoPorTtl, isTrue);
        expect(rOffCooldown.teveFalhaConectividade, isTrue);
        expect(chamadasIndice, equals(chamadasPosOff1));

        // Após 30s retoma automaticamente e agora encontra HTTP 500 -> cooldown longo de 5 min
        agora = agora.add(const Duration(seconds: 1));
        modo = 'http500';
        final r500 = await servico.sincronizar();
        expect(r500.sucesso, isFalse);
        expect(r500.teveFalhaConectividade, isFalse);
        final chamadasPos500 = chamadasIndice;
        expect(chamadasPos500, greaterThan(chamadasPosOff1));

        agora = agora.add(const Duration(minutes: 4, seconds: 59));
        final r500Cooldown = await servico.sincronizar();
        expect(r500Cooldown.sucesso, isFalse);
        expect(r500Cooldown.ignoradoPorTtl, isTrue);
        expect(r500Cooldown.teveFalhaConectividade, isFalse);
        expect(chamadasIndice, equals(chamadasPos500));

        // 2. forcar: true fura o cooldown de 5 min imediatamente; payload corrompido envia fingerprint estável
        final loggerLocal = AppLogger.instance as AppLoggerFake;
        loggerLocal.recordedErrors.clear();
        modo = 'corrompido';
        final rCorrompido = await servico.sincronizar(forcar: true);
        expect(rCorrompido.sucesso, isFalse);
        expect(
          loggerLocal.recordedErrors.last['fingerprint'],
          equals([
            'sync-dinamico',
            'InvalidProtocolBufferException',
            'dinamico.arestaclimb.com/v1/indice.binarypb',
            'sem-status',
          ]),
        );

        // 3. Após 5 min do erro de servidor, retoma automaticamente e limpa cooldown ao ter sucesso
        agora = agora.add(const Duration(minutes: 5));
        modo = 'ok';
        final rOk = await servico.sincronizar();
        expect(rOk.sucesso, isTrue);
        expect(servico.indiceAtual, isNotNull);
      },
    );
  });
}
